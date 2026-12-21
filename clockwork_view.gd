extends "res://conversation_page.gd"
const Book=preload("res://clockwork_book.gd")
const Model=preload("res://clockwork_model.gd")
const OCEAN=Color("0a343d")
const LIGHT=Color("fff3ce")
const SUN=Color("ffc567")
const MINT=Color("88d8c6")
const RED=Color("a4412d")
const TEAL=Color("106257")
const KEY=Vector2(892,506)
const VIEW=Rect2(44,92,689,617)
var h
var stand
var current={}
var rows=[]
var index=0
var day
var home
var heard=false
var kept=false
var info=""
var freezing=false
var stage
var toy
var scene
var clock=0.
var starting=Vector2.ZERO
var starting_center=KEY
var was_idle=false
var camera
var prev_pos=Vector2.ZERO
var moved=false
var rot=.0
var goal=.0
var angle=.0
var ticket=.0
var damp=0.
var base_color
var catalog=false
var candidates={}
var journal=""


func open(room):
	h=room
	g=room.game
	b=g.book
	day=g.day
	size=Vector2(1280,800)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	stand=h.music_stand
	home=stand.home
	rows=stand.rows.duplicate(true)
	_stage()
	pick(0)

func _stage():
	scene=SubViewport.new()
	scene.size=Vector2i(536,480) if g.compact or g.light_mode else Vector2i(864,774)
	scene.own_world_3d=true
	scene.transparent_bg=true
	scene.gui_disable_input=true
	scene.msaa_3d=Viewport.MSAA_DISABLED if g.light_mode else Viewport.MSAA_2X
	scene.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(scene)
	stage=Node3D.new()
	scene.add_child(stage)
	camera=Camera3D.new()
	stage.add_child(camera)
	camera.position=Vector3(1.06,1.97,4.81)
	camera.look_at(Vector3(.06,.422,0.))
	camera.fov=32.7
	camera.current=true
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("15454d")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ffe6d3")
	env.ambient_light_energy=.45
	env.tonemap_exposure=.84 if RenderingServer.get_current_rendering_method()=="gl_compatibility" else .96
	env.tonemap_white=3.6
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	camera.environment=env
	for spec in [[Vector3(-2.2,4.2,3.),"ffe6c0",1.26],[Vector3(2.8,3.,-2.4),"bcefff",1.54],[Vector3(2.,.44,2.),"ffdfb2",.45]]:
		var sun=DirectionalLight3D.new()
		stage.add_child(sun)
		sun.position=spec[0]
		sun.look_at(Vector3.ZERO)
		sun.light_color=Color(spec[1])
		sun.light_energy=spec[2]
		if spec[2]==1.26 and not g.compact and not g.light_mode:
			sun.shadow_enabled=true
			sun.directional_shadow_max_distance=9.
			sun.shadow_bias=.027

func pick(k):
	index=posmod(k,rows.size())
	current=rows[index]
	stand.select(current)
	heard=stand.left>0.
	info=""
	kept=false
	if is_instance_valid(toy):toy.free()
	toy=Model.new()
	stage.add_child(toy)
	toy.build(current,g.compact or g.light_mode)
	rot=0.
	goal=0.
	angle=0.
	ticket=0.
	was_idle=false
	scene.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	base_color=Color(Book.Line.KNOTS[current.cloth])
	rebuild()

func rebuild():
	if catalog:
		zones={"back":Rect2(59,51,161,67)}
		for j in Book.ORDER.size():
			zones["who"+str(Book.ORDER[j])]=Rect2(67+(j%3)*386,164+(j/3)*234,368,215)
		queue_redraw()
		return
	zones={"back":Rect2(49,31,153,62),"key":Rect2(805,421,380,175),"take":Rect2(812,643,371,82)}
	if rows.size()>1:
		zones.prev=Rect2(61,693,88,71)
		zones.next=Rect2(625,693,88,71)
	if home:zones.index=Rect2(468,31,233,62)
	zones.view=VIEW
	queue_redraw()

func back():
	if not live:return
	if catalog:
		catalog=false
		scene.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		was_idle=false
		rebuild()
		return
	dispose()
	if not home or stand.selected!=current.who:stand.stop()
	h.music_ui=null
	h._close_panel()
	if kept and not home:h._say("八音盒放到卧室书桌上了。回家就能听。")
	queue_free()

func wind(amount):
	if freezing or amount<=0.:return
	if not heard or stand.left<=0.:info=""
	heard=true
	ticket=1.
	stand.wind(amount)

func act(id):
	if not live:return
	if id.begins_with("who"):
		var i=int(id.substr(3))
		for j in rows.size():
			if rows[j].who==i:
				back()
				pick(j)
				return
		var item=candidates.get(str(i),{})
		var ready=not item.is_empty() and g.day>item.day
		var place=Book.place(i) if ready else "面包房"
		if not ready and not item.is_empty():
			journal=Book.name_of(i)+"今天收到了面包。明天再去"+Book.place(i)+"看看。"
			return
		var target=g.bay.doors[Book.STOPS[i]] if ready else g.bay.loaves.point
		g.bay.mark_point(target)
		journal="已标出"+place+("。出门后跟着路标走。" if ready else "窗下的挂篮。在人来前挂好面包，路过的人会自己来取。")
		return
	match id:
		"index":
			catalog=true
			journal="点已收藏的曲子来听。想去找回礼，点那个人的卡片标路。"
			candidates=Book.ledger(g)
			scene.render_target_update_mode=SubViewport.UPDATE_DISABLED
			rebuild()
		"back":back()
		"key":
			angle+=TAU
			wind(1.)
		"prev","next":pick(index+(1 if id=="next" else -1))
		"take":
			if kept or (home and stand.selected==current.who):
				back()
				return
			if not home and not heard:
				act("key")
				return
			if not Book.store(h,current,day):
				info="这次没存好，再试一次吧。"
				return
			kept=true
			stand.reload()
			info="已摆上书桌。" if home else "已经收好。回卧室看看吧。"
			g.sounds.play("seed",-24.,1.21)
			rebuild()

func _notification(what):
	super._notification(what)
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		freezing=true
		finger=-2
		pressed=""
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:freezing=false

func _process(dt):
	if freezing or not live:return
	dt=minf(.1,dt)
	clock+=dt
	ticket=maxf(0.,ticket-3.*dt)
	rot=lerpf(rot,goal,1.-exp(-dt*15.))
	damp=lerpf(damp,angle,1.-exp(-dt*9.))
	var idle=not stand.started and absf(rot-goal)<.0008 and absf(angle-damp)<.0008
	if not catalog and not (idle and was_idle):
		toy.rotation.y=rot
		toy.pose(stand.seconds,stand.power,damp)
		scene.render_target_update_mode=SubViewport.UPDATE_ONCE if idle else SubViewport.UPDATE_ALWAYS
		was_idle=idle
	queue_redraw()

func _drag(pos):
	var delta=pos-prev_pos
	if starting.distance_to(pos)>9.:moved=true
	if pressed=="view" and moved:goal+=delta.x*.009
	if pressed in ["key","model_key"] and moved:
		var last=prev_pos-starting_center
		var now=pos-starting_center
		var d=last.angle_to(now) if last.length()>18. and now.length()>18. and last.length()<108. and now.length()<108. else (delta.x-delta.y)*.021
		d=clampf(d,-1.18,1.18)
		angle+=d
		wind(absf(d)/TAU)
	prev_pos=pos

# Project the moving key. A fixed hit box would stay put as the player
# rotates the diorama, leaving an invisible button above the little boat.
func key_at():
	var pos=toy.key.to_global(Vector3(.303,0.,0.))
	return VIEW.position+camera.unproject_position(pos)*VIEW.size/Vector2(scene.size)

func hit(at):
	if not catalog and is_instance_valid(toy) and VIEW.has_point(at):
		var pos=key_at()
		if pos.distance_to(at)<54. and absf(pos.x-VIEW.get_center().x)>151.:return "model_key"
	return super.hit(at)

func _input(e):
	if not live or freezing or not is_visible_in_tree():return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if not e.pressed or e.echo:return
		if catalog:
			if e.keycode in [KEY_ESCAPE,KEY_B]:back()
			elif e.keycode in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6]:act("who"+str(Book.ORDER[e.keycode-KEY_1]))
			return
		match e.keycode:
			KEY_ESCAPE:back()
			KEY_B:
				if home:act("index")
			KEY_SPACE:act("key")
			KEY_ENTER,KEY_KP_ENTER:act("take")
			KEY_RIGHT:goal+=PI*.25
			KEY_LEFT:goal-=PI*.25
			KEY_A,KEY_PAGEUP:
				if rows.size()>1:act("prev")
			KEY_D,KEY_PAGEDOWN:
				if rows.size()>1:act("next")
		return
	if not (e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventMouseMotion or e is InputEventScreenDrag):return
	get_viewport().set_input_as_handled()
	if e.device==InputEvent.DEVICE_ID_EMULATION:return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
	var id=e.index if e is InputEventScreenDrag or e is InputEventScreenTouch else -1
	var pt=get_global_transform_with_canvas().affine_inverse()*e.position
	if e is InputEventScreenDrag or e is InputEventMouseMotion:
		if finger==id:_drag(pt)
		return
	if e.pressed:
		if finger!=-2:return
		starting=pt
		prev_pos=pt
		moved=false
		pressed=hit(pt)
		starting_center=key_at() if pressed=="model_key" else KEY
		finger=id
	elif finger==id:
		var click=not e.canceled and not moved and pressed==hit(pt) and pt.distance_to(starting)<26.
		var action=pressed
		pressed=""
		finger=-2
		if click:act("key" if action=="model_key" else action)

func _button(k,title,primary=false):
	var r=zones[k]
	var c=TEAL if primary else Color("21565e")
	if pressed==k:c=c.lightened(.16)
	_card(r.position.x,r.position.y+5,r.size.x,r.size.y,c.darkened(.42),19)
	_card(r.position.x,r.position.y,r.size.x,r.size.y,c,19,Color("a1dbb690"),2)
	_text(r.position.x,r.get_center().y,r.size.x,title,26 if primary else 24,LIGHT,true,true)

func _dial():
	var a=KEY
	var t=damp-.83*stand.seconds
	_dot(a.x,a.y+5,77,Color("be9b6a"))
	_dot(a.x,a.y,77,OCEAN)
	_dot(a.x,a.y,71,Color("1b5451"))
	for j in 28:
		var dir=Vector2.UP.rotated(TAU*j/28.)
		draw_line(a+dir*60.,a+dir*66.,Color("c8aa70") if j%7==0 else Color("669688"),2.,true)
	if stand.left>0.:draw_arc(a,71.,-PI*.5,TAU*stand.left/14.-PI*.5,86,SUN,7.,true)
	for sign_ in [-1,1]:
		var pivot=a+Vector2(21.*sign_,0).rotated(t)
		draw_arc(pivot+Vector2(0,3),17.,0,TAU,40,Color("915020"),8.,true)
		draw_arc(pivot,17.,0,TAU,40,SUN.lightened(ticket*.38),7.,true)
	_dot(a.x,a.y,12,Color("da8932"))
	_dot(a.x,a.y-2,9,LIGHT)
	_dot(a.x,a.y-2,5,Color("b46127"))

func _draw():
	if not live or not toy:return
	if catalog:
		_catalog()
		return
	var i=current.who
	var tint=Color("205458").lerp(base_color,.095)
	draw_rect(Rect2(0,0,1280,800),Color("0d2f39"))
	for n in 24:
		draw_circle(Vector2(381,416),660.-n*24.6,Color("103643").lerp(tint,float(n)/23.))
	# Gold inlay and a pool of light behind the stage.
	for r in [313.,320.]:
		draw_arc(Vector2(380,404),r,-PI*1.044,.044*PI,122,Color("eac67c6f"),1.8,true)
	for n in 28:
		var a=.39+n*2.4
		var p=Vector2(380,397)+Vector2(sin(a),cos(a))*(240.+52.*sin(n*7.))*Vector2(1.23,.97)
		var t=.6+.32*sin(clock*1.5+n*.63)
		var h=t*(4.+n%6)
		var col=Color(1.,.87,.59,t*.9)
		if n%3==0:
			draw_line(p-Vector2(0,h),p+Vector2(0,h),col,2.,true)
			draw_line(p-Vector2(h*.68,0),p+Vector2(h*.68,0),col,2.,true)
		else:draw_circle(p,h*.35,col,true,-1,true)
	for k in 10:
		draw_set_transform(Vector2(379,604),0.,Vector2(1.,.29))
		draw_circle(Vector2.ZERO,262.-k*9.,Color("04232b27"))
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(scene.get_texture(),VIEW,false)
	if not heard and not moved and stand.left<=0. and absf(rot)<.3:
		var glint=key_at()+Vector2(13,-13)
		var radius=4.+6.*pow(.5+.5*cos(clock*3.2),3.)
		_stroke(glint.x-radius*.63,glint.y,glint.x+radius*.63,glint.y,1.6,LIGHT)
		_stroke(glint.x,glint.y-radius,glint.x,glint.y+radius,2.1,LIGHT)
	_button("back","回到卧室" if home else "回到邮局" if h.room_id=="post" else "返回")
	var collection="卧室收藏" if home else Book.place(i)
	if home:_button("index","曲目册    "+str(rows.size())+" / 6")
	else:_text(463,63,243,collection+"    /    八音盒",22,Color("c7e6d9"),true)
	var sub="拖动小景可以转一圈" if g.mobile_ui else "拖动旋转    ·    空格上弦"
	if rows.size()>1:
		_button("prev","‹")
		_button("next","›")
		sub="%d  /  %d     ·     %s"%[index+1,rows.size(),sub]
	_text(151,730,467,sub,22,Color("e4f3e1"),true)
	_card(757,43,474,725,Color("09232e9e"),33)
	_card(754,32,474,725,Color("ffefd1"),33,Color("e9bb75"),3)
	_card(766,44,450,701,Color.TRANSPARENT,25,Color("ceac78"),1)
	_text(807,101,315,Book.name_of(i)+"   ·   第 %d 天的%s布签"%[current.day,Book.Line.STITCHES[current.cloth]],21,RED,false,true)
	_text(805,168,392,Book.TITLES[i],43,TEAL,false,true)
	_stroke(808,218,1173,218,1.6,Color("dbb985"))
	for j in 4:_text(810,259+j*39,380,Book.WORDS[i][j],24,Color("443925"))
	_dial()
	var running=stand.left>0.
	_text(985,482,204,"正在演奏" if running else "转动发条",27,TEAL,true,true)
	if running:
		for k in 21:
			var height=3.+absf(16.*sin(clock*4.2+k*5.7)*cos(clock*3.7+k*.21))*stand.power
			_stroke(1007+k*8.,530-height,1007+k*8.,530+height,4.,TEAL if k%4 else RED)
	else:_text(979,527,212,"转一圈，或点一下",20,Color("705135"),true)
	var line=info if info!="" else Book.CLOTH_LINES[current.cloth]
	if not stand.audible() and info=="":line="音乐已静音，仍可以转动发条。"
	_text(790,610,404,line,20,RED,true)
	var title="摆到书桌上" if home else ("带回卧室" if heard else "上弦听听")
	if kept or (home and stand.selected==i):title="回到卧室" if home else "收好，继续逛逛"
	_button("take",title,true)
const Atlas=preload("res://paired_pages.gd")
const WHEN={0:"上午十点前，邮局门前",1:"清早，在长凳旁做工",2:"下午四点，送来了橘糖",5:"傍晚，收拾出诊的药箱",8:"下午四点后，核对账目",11:"下午三点后，来画水路图"}
func _catalog():
	draw_rect(Rect2(0,0,1280,800),Color("0d3238"))
	_card(32,27,1216,748,Color("15494b"),36,Color("b4a982"),2)
	_button("back","回八音盒")
	_text(245,83,790,"街坊的曲目册",37,LIGHT,true,true)
	_text(938,88,265,"卧室收藏   %d / 6"%rows.size(),23,SUN,true,true)
	for id in Book.ORDER:
		var k="who"+str(id)
		var r=zones[k]
		var x=r.position.x
		var y=r.position.y
		var item=candidates.get(str(id),{})
		var got=item.get("got",0)>0
		var ready=not item.is_empty() and not got
		var color=Color("fff1d4") if got else Color("e4efdc") if ready else Color("d5e1cd")
		_card(x,y+6,368,215,Color("0a3639"),21)
		_card(x,y,368,215,color if pressed!=k else color.darkened(.12),21,SUN if stand.selected==id else Color("f3edda"),4)
		var n=Atlas.FACES[id]
		var tex=Atlas.ATLAS[n/6]
		var cell=tex.get_size()/Vector2(3,2)
		var pos=Vector2(n%3,(n%6)/3)+Vector2(Atlas.HEAD_X[n]-.32,.014)
		_card(x+18,y+22,112,112,Color("fffefa"),9)
		draw_texture_rect_region(tex,Rect2(x+23,y+27,102,102),Rect2(pos*cell,cell*.64))
		_text(x+148,y+44,195,Book.name_of(id),25,TEAL,false,true)
		_text(x+148,y+83,201,Book.TITLES[id] if got else "等一份回礼" if ready else "烤炉街",25,OCEAN,false,true)
		var status="书桌上" if stand.selected==id else "第 %d 天带回"%item.got if got else ("明天去取" if item.day==g.day else "可去领取") if ready else "留一份面包"
		_text(x+148,y+121,196,status,20,RED)
		_stroke(x+23,y+151,x+345,y+151,1.4,Color("bea674"))
		var action="听这首曲子" if got else Book.place(id)+"的圆桌" if ready else WHEN[id]
		_text(x+24,y+181,318,action+"    ›",21,TEAL,true,true)
	_text(81,695,1118,journal,24,LIGHT,true,true)
