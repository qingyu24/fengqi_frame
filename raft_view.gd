extends RefCounted
const EXIT=Rect2(1042,39,190,74)
const DARK=Color("133f38ee")
const IVORY=Color("fff4d4")
const HONEY=Color("ffd574")
var active=false
var leaving=false
var elapsed=0.
var blend=0.
var start
var focus
var original_near
var yaw=0.
var turn=0.
var target=Vector2.ZERO
var pointer=-9
var down=Vector2.ZERO
var drag=false
var initial_turn=0.
var hot=Rect2()
var bee
var wings=[]
var visit=-1.
var error=false

func available(g):
	var b=g.bay
	var a=b.water_post.garden.raft
	return is_instance_valid(a) and a.visible and not (g.locked or g.photo or g.overview or g.tour or b.guiding() or b.on_way() or b.ducks.focused() or g.furrow.running) and g.hero.position.distance_to(a.position)<4.9

func badge(g,u):
	hot=Rect2()
	if not available(g):return
	var a=g.bay.water_post.garden.raft
	if g.cam.is_position_behind(a.position):return
	var pos=g.cam.label_at(a.position+Vector3.UP*.33)
	if not Rect2(240,160,735,508).has_point(pos):return
	var w=clampf(g.cam.label_at(a.position+Vector3.RIGHT).distance_to(g.cam.label_at(a.position)),54.,154.)
	var x=pos.x+w+8
	var y=pos.y-18
	hot=Rect2(pos.x-w,pos.y-26,2*w+139,65)
	u.pill(x,y,124,48,DARK,23,HONEY)
	u.text(x+62,y+32,"看菜箱",21,IVORY)

func enter(g):
	if active or not available(g):return
	g.release_controls()
	g.task=null
	g.dst=g.hero.position
	g.mouse_farming=false
	active=true
	leaving=false
	start=g.cam.transform
	original_near=g.cam.near
	focus=g.attributes.dof_blur_amount
	elapsed=0.
	blend=0.
	yaw=0.
	turn=0.
	visit=-1.
	error=false
	pointer=-9
	hot=Rect2()
	g.sounds.play("water",-21.,1.14)

func leave():
	leaving=true
	pointer=-9

func flower(g,row):
	return g.day-int(row.day)>=2 and g.day-int(row.day)<g.CROP[row.seed][2]

func build_bee(g):
	bee=g.group(g)
	bee.scale=Vector3.ONE*.76
	g.ball(bee,0,0,0,.165,.121,.128,"f7aa21")
	for x in [-.038,.017]:g.ball(bee,x,0,0,.034,.125,.133,"582e22")
	g.ball(bee,.071,0,.015,.109,.115,.115,"ffc247")
	for s in [-1,1]:
		g.ball(bee,.091,.012,.062*s+.015,.025,.028,.021,"37241e")
		g.rod(bee,Vector3(.078,.042,s*.022),Vector3(.105,.085,s*.046),.006,"523322")
		g.ball(bee,.105,.085,s*.046,.018,.018,.018,"523322")
		var pivot=g.group(bee,Vector3(0,.046,0))
		g.ball(pivot,-.02,0,s*.062,.078,.021,.144,"e1fff5")
		wings.append(pivot)

func step(g,dt):
	var p=g.bay.water_post
	var d=p.garden
	var rows=d.rows(p.record(g))
	if rows.is_empty() or not is_instance_valid(d.raft):leaving=true
	blend=clampf(blend+dt*(-2.6 if leaving else 1.9),0.,1.)
	var f=smoothstep(0.,1.,blend)
	g.cam.near=lerpf(original_near,1.84,smoothstep(.7,1.,f))
	g.attributes.dof_blur_amount=lerpf(focus,0.,f)
	if leaving and blend<=0.:
		g.cam.transform=start
		if is_instance_valid(bee):bee.hide()
		active=false
		g.release_controls()
		return
	if rows.is_empty() or not is_instance_valid(d.raft):return
	elapsed+=dt
	d.bob(dt)
	var a=d.raft
	var row=rows.back()
	yaw=lerpf(yaw,turn,1.-exp(-dt*9.))
	var center=Vector3(9.51,.235,2.42)
	var eye=center+Vector3(sin(yaw)*3.16,1.79,cos(yaw)*3.16)
	var final=Transform3D(Basis.IDENTITY,eye).looking_at(center)
	g.cam.transform=start.interpolate_with(final,f)
	var h=.14+.37*clampf(float(g.day-row.day)/g.CROP[row.seed][2],0.,1.)
	var tip=a.to_global(Vector3((rows.size()-2)*.56+.098,.425+h,.149))
	target=g.cam.label_at(tip)
	if flower(g,row):
		if not is_instance_valid(bee):build_bee(g)
		bee.visible=blend>.55
		var drift=Vector3(-.31+.09*sin(elapsed*2.4),.192+.049*cos(elapsed*3.8),.15*sin(elapsed*2.))
		if visit>=0.:
			visit+=dt
			drift=drift.lerp(Vector3(-.06,.02,.087),smoothstep(0.,.47,visit)*(1.-smoothstep(1.31,2.,visit)))
		bee.position=tip+drift
		for i in 2:wings[i].rotation.x=(1.-2.*i)*(.64+.62*sin(elapsed*58.))

func pollen(g):
	var p=g.bay.water_post
	var d=p.garden
	var r=p.record(g)
	if not d.waiting(r):return
	var row=r.crates.back()
	if not flower(g,row) or row.get("bee",false):return
	var next=r.duplicate(true)
	next.crates.back().bee=true
	error=not d.store(g,r,next)
	if not error:
		visit=0.
		g.sounds.play("ding",-16.,1.33)

func input(g,e):
	if leaving or e.device==InputEvent.DEVICE_ID_EMULATION:return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE,KEY_BACKSPACE:leave()
			KEY_LEFT,KEY_A:turn=maxf(-.58,turn-.19)
			KEY_RIGHT,KEY_D:turn=minf(.58,turn+.19)
			KEY_SPACE,KEY_ENTER:if blend>=1.:pollen(g)
		return
	var finger=e is InputEventScreenTouch or e is InputEventScreenDrag
	if not finger and not (e is InputEventMouseButton or e is InputEventMouseMotion):return
	var id=e.index if finger else -1
	if e is InputEventScreenDrag or e is InputEventMouseMotion:
		if pointer==id:
			if e.position.distance_to(down)>12:drag=true
			if drag:turn=clampf(initial_turn-(e.position.x-down.x)*.003,-.58,.58)
		return
	if not finger and e.button_index!=MOUSE_BUTTON_LEFT:return
	if e.pressed and pointer==-9:
		pointer=id
		down=e.position
		initial_turn=turn
		drag=false
	elif not e.pressed and pointer==id:
		pointer=-9
		if e.canceled or drag or down.distance_to(e.position)>30:return
		if EXIT.has_point(down) and EXIT.has_point(e.position):leave()
		elif blend>=1. and e.position.distance_to(target)<81.:pollen(g)

func paint(g,u):
	if leaving or blend<.96:return
	var p=g.bay.water_post
	var d=p.garden
	var list=d.rows(p.record(g))
	if list.is_empty():return
	var row=list.back()
	var days=d.left(g,p.record(g))
	var name=g.CROP[row.seed][0]
	var msg="还有 "+str(days)+" 天成熟，开花时再来看看"
	var stage="新苗"
	if days==0:
		stage="成熟"
		msg="三只菜箱都种满了，回家点木牌可以重读来信" if list.size()==3 and row.picked else ("纸袋已收好，回家点木牌可以寄下一包种子" if row.picked else ("纸袋在家里的木牌下" if row.sent else "叶舟下次送信会带回收成"))
	elif flower(g,row):
		stage="花期"
		msg="轻点花心，邀蜜蜂来授粉"
		if error:msg="暂时没存好，轻点花心再试一次"
		if row.get("bee",false):msg="蜜蜂来过了，"+str(days)+" 天后多收一份"+name
		else:u.draw_arc(target,42.+4.*sin(elapsed*4.),0.,TAU,48,HONEY,3.,true)
		if visit>.36 and visit<1.54:
			for j in 12:
				var v=target+Vector2.from_angle(j*TAU/12.)*65.*(visit-.36)-Vector2(0,31*(visit-.36))
				u.dot(v.x,v.y,3.8*(1.54-visit),HONEY)
	u.pill(48,39,313,74,DARK,34)
	u.text(204,86,"东桥   /   "+name+"   ·   "+stage,24,IVORY)
	u.pill(1042,39,190,74,IVORY,35)
	u.text(1137,86,"回到桥上",25,DARK)
	u.pill(296,660,688,101,DARK,34)
	u.text(640,702,msg,24,HONEY)
	u.text(640,739,"左右拖动，换个角度看",19,IVORY)
