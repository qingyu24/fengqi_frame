extends Control
# The nursery is part of the orchard. The camera projects both sockets
# and the fruit from the same transforms used during normal exploration.
signal finished(result)
const FONT=preload("res://NotoFarm.ttf")
const INK=Color("153f35f5")
const PAPER=Color("fff0c9")
const GOLD=Color("ffce7d")
const TEAL=Color("13644d")
const EXIT=Rect2(1074,24,167,61)
const NEXT=Rect2(895,655,311,78)
const BIRD=Rect2(55,642,340,86)
const GRIP=Vector2(640,346)
var game
var visit=false
var rig
var district
var bed
var phase="choose"
var side=-1
var saved=[]
var clock=0.
var closing=false
var previous
var picked=[]
var step=0
var finger=-1
var origin=Vector2.ZERO
var pointer=Vector2.ZERO
var drag=false
var held=""
var focus=0
var message=""
var mt=0.
var flown=0.
var magnify=0.
var from=Vector3.ZERO
var focus_tree=Vector3.ZERO
var total=0
var offered=false
var shared=false
var pantry=0

func _ready():
	size=Vector2(1280,800)
	mouse_filter=Control.MOUSE_FILTER_STOP
	district=game.bay.parts.D
	bed=district.deeds
	previous=game.cam
	rig=Camera3D.new()
	rig.environment=previous.environment
	rig.fov=40.
	game.add_child(rig)
	rig.current=true
	for obj in [game.hero,game.cursor]+game.get_tree().get_nodes_in_group("shore_cover"):
		if obj is Node3D and obj.visible:
			saved.append(obj)
			obj.hide()
	for n in game.bay.residents.all:
		if n.actor.visible:
			saved.append(n.actor)
			n.actor.hide()
	bed.update(district)
	bed.event=true
	if visit:
		var tree=game.book.GARDEN.tree(game)
		side=int(tree.choice)
		offered=tree.has("birds")
		shared=tree.has("last_fruit")
		pantry=game.sellable("orange")
		total=2+side
		phase="guest" if offered else "fruit"
		magnify=1.
		focus_tree=bed.socket(side)+Vector3(0,.406 if side==1 and not offered else .112,0)
		_camera()
	else:
		_camera()
		bed.branch.show()
		bed.sprig.show()
		bed.seedling.hide()
		for e in bed.bands:e.hide()
		for f in bed.fruit:f.hide()
		bed.bird.hide()
		_move_tip(GRIP)

func _restore():
	if not rig:return
	if is_instance_valid(previous):previous.current=true
	if is_instance_valid(rig):rig.queue_free()
	rig=null
	for obj in saved:
		if is_instance_valid(obj):obj.show()
	if is_instance_valid(district):
		bed.event=false
		bed.seedling.show()
		bed.branch.rotation=Vector3.ZERO
		for f in bed.fruit:f.scale=Vector3.ONE
		bed.update(district)

func _exit_tree():
	_restore()

func _camera():
	var p=Vector3(0,1.051,5.018).lerp(focus_tree+Vector3(0,.239,0),magnify)
	var offset=Vector3(0,2.236,4.456).lerp(Vector3(.045,1.03,3.993),magnify)
	rig.position=district.position+p+offset
	rig.look_at(district.position+p)

func socket(i):
	return rig.unproject_position(district.position+bed.socket(i))
func fruit_pos(i):
	return rig.unproject_position(bed.fruit[i].global_position)
func guest():
	return rig.unproject_position(bed.bird.global_position+Vector3(0,.56,0))
func tie(i,right=false):
	var toward=1 if i==0 else -1
	return socket(side)+Vector2(toward*(105. if right else -105.),22.-i*47)
func _move_tip(p):
	var v=rig.project_ray_normal(p)
	var at=rig.project_ray_origin(p)
	var plane=Plane(Vector3.BACK,district.position.z+5.455)
	var put=plane.intersects_ray(at,v)
	if put!=null:bed.branch.global_position=put-Vector3(0,.24,0)
	bed.branch.rotation.z=-.213 if finger<0 else -.04
func _choose(i):
	side=i
	focus_tree=bed.socket(i)
	from=bed.branch.position
	phase="sink"
	clock=0.
	mt=0.
	bed.branch.rotation.z=0
	game.sounds.play("seed")
func _bind():
	bed.bands[step].show()
	game.sounds.play("hoe",-15.,1.3)
	step+=1
	if step==2:
		phase="grow"
		bed.seedling.show()
		bed.seedling.scale=Vector3.ONE*.03
		clock=0.
		game.sounds.play("water",-15.)
func _pluck(i):
	if i in picked or i>=total:return
	picked.append(i)
	game.sounds.play("coin",-14.,1.+.14*i)
	if picked.size()==total:
		phase="basket"
		clock=0.
func _end(action):
	if closing:return
	closing=true
	set_process_input(false)
	set_process(false)
	_restore()
	var result={"day":game.day,"choice":side,"action":action,"count":picked.size()}
	if action=="leave" and not picked.is_empty():
		for i in total:
			if i not in picked:result.last_fruit=i
	finished.emit({} if action=="" else result)
func _accept():
	match phase:
		"done":_end("plant")
		"basket":_end("take")
		"guest":_end("gift")
		"offer":_end("leave")

func _cancel():
	finger=-1
	held=""
	drag=false
	if phase=="choose" and rig:_move_tip(GRIP)

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:_cancel()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():_end("")

func _key(e):
	var k=e.keycode
	if k==KEY_ESCAPE:_end("");return
	var go=k in [KEY_E,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
	match phase:
		"choose":
			if k in [KEY_LEFT,KEY_1,KEY_A]:focus=0
			elif k in [KEY_RIGHT,KEY_2,KEY_D]:focus=1
			elif go:_choose(focus)
		"bind":
			if go or k==[KEY_RIGHT,KEY_LEFT][step]:_bind()
		"fruit":
			if k==KEY_B and _can_leave():phase="offer"
			elif k>=KEY_1 and k<=KEY_3:_pluck(k-KEY_1)
			elif go:
				for i in total:
					if i not in picked:_pluck(i);return
		"offer":
			if k==KEY_B:phase="fruit"
			elif go:_accept()
		_:
			if go:_accept()

func _hit(p):
	if EXIT.has_point(p):return "cancel"
	if phase in ["done","guest","offer","basket"] and NEXT.has_point(p):return "accept"
	if phase=="fruit":
		if _can_leave() and BIRD.has_point(p):return "offer"
		for i in total:
			if i not in picked and p.distance_to(fruit_pos(i))<74:return str(i)
	if phase=="offer" and BIRD.has_point(p):return "back"
	if phase=="guest" and p.distance_to(guest())<116:return "pat"
	if phase=="choose":
		if Rect2(484,154,311,319).has_point(p):return "cut"
		for i in 2:
			if socket(i).distance_to(p)<116. or Rect2(58+625*i,569,536,163).has_point(p):return str(i)
	if phase=="bind" and (p.distance_to(tie(step))<99. or p.distance_to(socket(side))<128.):return "tie"
	return ""

func _input(e):
	if closing or not is_visible_in_tree() or not rig:return
	if e is InputEventKey and e.pressed:
		get_viewport().set_input_as_handled()
		if not e.echo and finger<0:_key(e)
		return
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouseButton or e is InputEventMouseMotion):return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
	get_viewport().set_input_as_handled()
	var id=e.index if e is InputEventScreenTouch or e is InputEventScreenDrag else 99
	if finger>=0 and finger!=id:return
	var p=e.position
	if e is InputEventScreenTouch and e.canceled:_cancel();return
	if e is InputEventScreenDrag or e is InputEventMouseMotion:
		if finger!=id:return
		pointer=p
		drag=drag or p.distance_to(origin)>16.
		if held=="cut" and phase=="choose":_move_tip(p)
		return
	if e.pressed:
		held=_hit(p)
		if held=="":return
		finger=id
		origin=p
		pointer=p
		drag=false
	elif finger==id:
		var target=_hit(p)
		if held=="cut" and phase=="choose":
			if target in ["0","1"]:_choose(int(target))
			else:message="把小枝下端靠近一个白圈，或轻点一座苗床。";mt=2.6
		elif held=="tie" and phase=="bind":
			if not drag or p.distance_to(tie(step,true))<112.:_bind()
			else:message="沿着箭头把布条拉到对面。";mt=1.8
		elif held==target:
			match target:
				"cancel":_end("")
				"accept":_accept()
				"offer":phase="offer"
				"back":phase="fruit"
				"pat":flown=1.;game.sounds.play("bird")
				"0","1","2":
					if phase=="choose":_choose(int(target))
					elif phase=="fruit":_pluck(int(target))
		_cancel()

func _process(dt):
	if closing:return
	clock+=dt
	mt-=dt
	match phase:
		"sink":
			var u=smoothstep(0.,.63,clock)
			bed.branch.position=from.lerp(focus_tree,u)
			magnify=u
			_camera()
			if u>=1.:phase="bind";clock=0.
		"grow":
			bed.seedling.scale=Vector3.ONE*(.035+.367*smoothstep(0.,.77,clock))
			if clock>=.92:
				phase="done"
				game.sounds.play("ding")
		"basket","fruit","offer":
			for i in picked:
				var f=bed.fruit[i]
				f.scale=Vector3.ONE*maxf(.01,f.scale.x-dt*5.5)
				if f.scale.x<.02:f.hide()
		"guest":
			flown=maxf(0.,flown-dt)
			bed.bird.position.y=.349+.219*sin(flown*PI)
			bed.bird.rotation.y=(1.-2.*side)*(.86+.26*sin(clock*2.6))
	queue_redraw()

func card(r,color=INK):
	var s=StyleBoxFlat.new()
	s.bg_color=color
	s.set_corner_radius_all(23)
	draw_style_box(s,r)
func label(x,y,line,px=23,col=PAPER):
	draw_string(FONT,Vector2(x-420,y+px*.324),line,HORIZONTAL_ALIGNMENT_CENTER,840,px,col)
func ring(p,r):
	draw_arc(p,r+6,0,TAU,48,INK,4.,true)
	draw_arc(p,r+6,0,TAU,48,GOLD,2.,true)
	draw_arc(p,r,0,TAU,48,Color.WHITE,3.,true)

func _can_leave():
	return picked.is_empty() or picked.size()==total-1

func _jam():
	var now=pantry+picked.size()
	card(Rect2(765,642,464,86))
	for i in 3:
		var p=Vector2(803+i*43,685)
		draw_circle(p,17,Color("ffe6b4") if i<now else Color("567269"),true,-1,true)
		if i<now:
			draw_circle(p,15,Color("ff9123"),true,-1,true)
			draw_circle(p+Vector2(-5,-5),4,Color("ffcf65"))
			draw_line(p+Vector2(0,-14),p+Vector2(9,-20),Color("9ecc59"),6,true)
	label(1065,685,"够熬一罐橘子酱" if now>=3 else "熬酱还差 %d 颗"%(3-now),22,GOLD)

func _draw():
	if not rig:return
	card(Rect2(43,24,369,61))
	label(226,53,"下湾旧园    /    七号"+("树" if visit else "枝"),24)
	card(EXIT)
	label(1157,55,"先离开",21)
	if phase=="choose":
		for i in 2:
			ring(socket(i),48+2.4*sin(clock*4.))
			var x=58+i*625
			card(Rect2(x,569,536,154))
			label(x+268,601,["背风坡","水边高畦"][i],29,GOLD)
			label(x+268,649,["两晚结两颗，年年挡得住风。","三晚结三颗，遇雨提早一晚。"][i],22)
			label(x+268,692,"第 %d 日可摘   ·   留果换%s种"%[game.book.GARDEN.next_date(game.day,i),["草莓","番茄"][i]],20,GOLD)
			if focus==i and not game.mobile_ui:draw_circle(Vector2(x+147,601),7,GOLD)
		card(Rect2(306,103,668,61))
		label(640,133,message if mt>0 else "把七号枝拖到一边的白圈，或轻点苗床。",22)
		return
	if phase=="sink":return
	if phase=="bind":
		var p=tie(step)
		var q=tie(step,true)
		var point=pointer if finger>=0 and held=="tie" else p
		draw_dashed_line(p,q,INK,6.,12.)
		draw_dashed_line(p,q,PAPER,3.,12.)
		ring(q,29.)
		if point!=p:
			draw_line(p,point,Color("913620"),18.,true)
			draw_line(p,point,PAPER,10.,true)
		draw_circle(point,31,TEAL)
		draw_circle(point,22,GOLD)
		label(point.x,point.y,"→" if step==0 else "←",23,INK)
		card(Rect2(184,640,912,87))
		label(640,683,message if mt>0 else ("把布条向右绕过切口。也能轻点圆扣。" if step==0 else "再从另一边绕回来，把枝条固定好。"),25)
		return
	if phase=="grow":return
	if phase=="fruit":
		for i in total:
			if i not in picked:ring(fruit_pos(i),62.+3*sin(clock*4.+i))
		card(Rect2(428,24,424,61))
		label(640,54,"轻点橘子采摘    %d / %d"%[picked.size(),total],23)
		_jam()
		if _can_leave():
			card(BIRD)
			label(225,683,("留果给白鹭" if picked.is_empty() else "留最后一颗")+"  "+("" if game.mobile_ui else "[B]"),23)
		else:
			card(Rect2(55,642,566,86))
			label(338,683,"再摘一颗，就能把最后一颗留给白鹭。",22)
		return
	var line=""
	var caption=""
	var seed=["草莓种","番茄种"][side]
	match phase:
		"guest":
			line=("草叶间，白鹭留下一粒%s。"%seed) if shared else ("枝上还有一颗橘子，草里落了两粒%s。"%seed)
			caption="捡起种子" if shared else "捡起种子和橘子"
		"basket":
			line="摘了 %d 颗。"%total+("够回家熬一罐橘子酱了。" if pantry+total>=3 else "再凑一颗，就够熬一罐酱了。")
			caption="收进背包"
		"offer":
			card(BIRD)
			label(225,683,"继续摘果",23)
			card(Rect2(293,529,694,72))
			var terms="明天收 1 颗橘子和 2 粒%s。"%seed
			if not picked.is_empty():terms="今天带走 %d 颗橘子，明天捡 1 粒%s。"%[picked.size(),seed]
			label(640,564,terms,24)
			card(NEXT,GOLD)
			label(1050,694,"今晚留在树上",25,INK)
			return
		"done":
			line="枝条接上了。地牌背后还留着许婆刻的七字。"
			caption="系好枝牌"
	card(Rect2(55,624,1170,134))
	label(470,689,line,25)
	card(NEXT,GOLD)
	label(1050,694,caption,25,INK)

