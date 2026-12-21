extends Control
# All of this happens in the same 3D scene. The line ends in the player's
# hand and the foot of the sampling bottle touches the selected surface.
signal finished(result:Dictionary)
const FONT=preload("res://NotoFarm.ttf")
const DARK=Color("143c38f4")
const IVORY=Color("fff5d8")
const GOLD=Color("ffd07a")
const MINT=Color("9be4c8")
const EXIT=Rect2(1081,29,158,67)
const PRESS=Rect2(792,645,301,91)
const SOURCES={"river":"河水","rain":"檐下雨水","well":"井水","pick":"七号橘"}
const NONE=-500
var game
var kind
var spot
var at=Vector3.ZERO
var place
var t=0.
var depth=0.
var pouring=false
var level=0.
var phase="start"
var timer=0.
var finger=NONE
var hint=""
const POSE=preload("res://bank_actor.gd")
var line
var dipper
var camera
var heading
var tool
var saved=[]
var released=false
var goal
var precision=0
var crop=[]
var chosen=[]
var green=[]
var hero_was_visible=true
var jar
var current=-1
var start_fruit=Vector3.ZERO
var miss=0
var view_from
var look

func _ready():
	size=Vector2(1280,800)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var g=game
	place=spot.get("name","") if kind=="river" else "下湾旧园"
	camera=g.cam.transform
	heading=g.body.transform
	tool=[g.hoe.visible,g.can.visible,g.attributes.dof_blur_amount]
	g.hoe.visible=false
	g.can.visible=false
	g.attributes.dof_blur_amount=0.
	for i in g.pilot.get_bone_count():
		saved.append([g.pilot.get_bone_pose_rotation(i),g.pilot.get_bone_pose_position(i),g.pilot.get_bone_pose_scale(i)])
	jar=g.group(g)
	var h=g.hero.position
	if kind=="river":
		at=Vector3(spot.landing.x,-.261,spot.landing.y)
		var walk=g.bay.xz(h)
		for j in range(8,23):
			var p=walk.move_toward(spot.landing,j*.142)
			if g.bay.coast.wet(p):
				p=p.move_toward(spot.landing,.56)
				if g.bay.coast.wet(p):at=Vector3(p.x,-.261,p.y)
				break
	elif kind=="pick":
		hero_was_visible=g.hero.visible
		g.hero.visible=false
		at=g.book.visit.position+Vector3(0,2.336,-3.327)
		crop=g.book.visit.lowland.clusters
		green=[g.day%5,(g.day+2)%5]
		for i in green:
			crop[i].visible=false
			var unripe=g.group(jar,crop[i].global_position)
			g.ball(unripe,0,0,0,.39,.377,.39,"#80aa44")
			g.leaf_spray(unripe,Vector3(0,.159,0),.256,"^467532",2)
			g.batch(unripe)
	else:at=g.book.visit.position+preload("res://lowland_props.gd").SPOTS[kind]
	var d=at-h
	g.body.rotation.y=atan2(d.x,d.z)
	look=h.lerp(at,.5)+Vector3.UP*(.38 if kind=="river" else .32)
	var axis=Vector3(d.z,0,-d.x).normalized()
	if axis.z<0:axis=-axis
	if kind=="pick":
		look=at+Vector3(0,.06,.25)
		view_from=look+Vector3(.02,.861,5.264)
		hint="挑三颗金黄的。青色的再留一天。"
	else:
		if kind=="river":view_from=look+axis*6.12+Vector3.UP*5.33
		else:
			# Keep the hat to one side and both the bottle and water in view.
			var out=1. if d.x>.025 or (d.x>=-.025 and kind=="well") else -1.
			var side=Vector3(out*absf(d.z),0.,-out*signf(d.z)*d.x).normalized()
			var offset=side*4.93+Vector3.UP*5.04
			offset.z=maxf(offset.z,.82)
			view_from=look+offset
			if d.z>=0:view_from=look+Vector3(-out*4.79,5.13,2.34)
		hint={"river":"按住放瓶。越过第一道刻线再松手。","rain":"桶底有落叶。接到刻线就收瓶。","well":"放慢手里的绳，过了刻线再收。" }[kind]
		line=g.tube(jar,0,0,0,.02,1,"e7c189")
		dipper=g.group(jar)
		g.ball(dipper,0,.118,0,.324,.35,.324,"207982")
		g.tube(dipper,0,.126,0,.34,.095,"7ac6b5")
		g.tube(dipper,0,.296,0,.163,.142,"236065")
		g.tube(dipper,0,.329,0,.216,.068,"ffb34a")
		g.tube(dipper,0,.37,0,.135,.02,"214444")
		g.ball(dipper,-.063,.215,.128,.057,.071,.034,"d5f5e3")
		g.batch(dipper)
		goal={"river":.655,"rain":.585,"well":.69}[kind]
	_frame(0.)

func _frame(dt):
	var g=game
	var weight=smoothstep(0.,.43,t)
	g.cam.transform=camera.interpolate_with(Transform3D(Basis.looking_at(look-view_from),view_from),weight)
	if kind=="pick":
		if current!=-1:
			var f=crop[current]
			var k=clampf(timer/.46,0.,1.)
			f.global_position=start_fruit.lerp(g.hero.position+Vector3.UP*.8,k)+Vector3.UP*sin(PI*k)*.5
			f.scale=Vector3.ONE*(1.-.44*k)
			if k>=1.:
				f.visible=false
				f.global_position=start_fruit
				f.scale=Vector3.ONE
				current=-1
				if chosen.size()==3:phase="full";timer=0.
		return
	var k=smoothstep(0.,1.,depth)
	var lean=sin(t*2.7)*.014
	var tilt=.075+.25*k
	g._pose(g.chest,tilt,0.,lean)
	g._pose(g.head,-.18-tilt*.18,.08)
	POSE.pose_hand(g,g.pilot,0,Vector3(-.177,.24+.117*(1.-k),.311+.12*k),Vector3(-.44,.46,-.22))
	POSE.pose_hand(g,g.pilot,1,Vector3(.128,.326+lean+.069*sin(5.*k),.355),Vector3(-.66,-.4,.18))
	var hand=g.pilot.global_transform*g.pilot.get_bone_global_pose(g.arms[0][2])
	var start=hand.origin
	var finish=at+Vector3(0.,-.187+.027*sin(6.1*t),0.)
	var hang=start+g.body.basis.z*.412+Vector3.UP*.074
	var arc=2.2 if kind=="river" else 2.84
	dipper.position=hang.lerp(finish,k)+Vector3.UP*k*(1.-k)*arc
	dipper.rotation.z=.1*cos(4.*t)+sin(PI*k)*.24
	dipper.rotation.x=-.23*k
	var tip=dipper.position+Vector3.UP*.311
	var delta=tip-start
	line.position=tip.lerp(start,.5)
	line.scale.y=delta.length()
	line.quaternion=Quaternion(Vector3.UP,delta.normalized())

func _process(dt):
	if released:return
	dt=minf(dt,.06)
	t+=dt
	timer+=dt
	if kind!="pick":
		if phase=="full" or not pouring:depth=maxf(0.,depth-2.36*dt)
		else:
			var before=depth
			depth=minf(1.,depth+1.83*dt)
			if before<1. and depth>=1.:game.sounds.play("water",-18.,1.32)
			if depth>=1.:
				var old=level
				level=minf(1.,level+dt*(.28 if level>=goal-.08 else .74))
				if old<goal and level>=goal:game.sounds.play("plucked",-13.,1.8)
				if level>=1.:_take()
		if not pouring and phase!="full":level=maxf(0.,level-dt*2.6)
	_frame(dt)
	if phase=="full" and timer>.8:
		_finish({"source":place,"quality":precision if kind!="pick" else (3 if miss==0 else 2),"day":game.day})
		return
	queue_redraw()

func _take():
	if not pouring:return
	pouring=false
	if level>=goal:
		phase="full"
		precision=3 if level<goal+.188 else 2
		timer=0.
		game.sounds.play("water",-15.,.81)
	else:
		hint="这点水不够装一碟。再试一次。"
		level=0.

func fruit_point(i):
	return game.cam.label_at(crop[i].global_position)
func ripe():
	for i in crop.size():
		if i not in chosen and i not in green:return i
	return -1
func _pick(p):
	if current!=-1 or t<.42 or phase=="full":return
	var dist=63.
	var j=-1
	for i in 5:
		var r=fruit_point(i).distance_to(p)
		if i not in chosen and r<dist:dist=r;j=i
	if j<0:return
	if j in green:
		hint="这颗还是青的。把它留在枝上。"
		miss+=1
		return
	chosen.append(j)
	timer=0.
	current=j
	start_fruit=crop[j].global_position
	game.sounds.play("seed",-13.,1.+.21*chosen.size())
	hint="枝条轻了点。"
	if chosen.size()==3:hint="三只够做一罐酱了。"

func _press(id,p,down,cancel):
	if down and not cancel:
		if finger!=NONE or phase=="full":return
		if EXIT.has_point(p):_finish({});return
		if kind=="pick":_pick(p);return
		if PRESS.grow(18.).has_point(p) or Rect2(64,121,1120,482).has_point(p):
			finger=id
			pouring=true
			level=0.
	elif id==finger:
		finger=NONE
		if cancel:pouring=false;level=0.
		else:_take()

func _input(e):
	if released:return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if e.echo:return
		if e.keycode==KEY_ESCAPE and e.pressed:_finish({});return
		if e.keycode in [KEY_E,KEY_SPACE,KEY_ENTER]:
			if kind=="pick":
				if e.pressed and ripe()>=0:_pick(fruit_point(ripe()))
			else:_press(-2,PRESS.get_center(),e.pressed,false)
	elif e is InputEventScreenTouch or e is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if e.device==InputEvent.DEVICE_ID_EMULATION:return
		if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
		_press(-1 if e is InputEventMouseButton else e.index,get_global_transform_with_canvas().affine_inverse()*e.position,e.pressed,e.canceled)

func _notification(what):
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		if phase!="full":pouring=false;level=0.;finger=NONE

func _restore():
	if released or not is_instance_valid(jar):return
	released=true
	jar.hide()
	jar.queue_free()
	if not is_instance_valid(game) or not is_instance_valid(game.hero):return
	if current!=-1:
		crop[current].global_position=start_fruit
		crop[current].scale=Vector3.ONE
	if kind=="pick":game.hero.visible=hero_was_visible
	for f in crop:f.visible=true
	game.cam.transform=camera
	game.attributes.dof_blur_amount=tool[2]
	game.body.transform=heading
	game.hoe.visible=tool[0]
	game.can.visible=tool[1]
	for i in saved.size():
		game.pilot.set_bone_pose_rotation(i,saved[i][0])
		game.pilot.set_bone_pose_position(i,saved[i][1])
		game.pilot.set_bone_pose_scale(i,saved[i][2])

func _exit_tree():_restore()
func _finish(r):
	if released:return
	_restore()
	finished.emit(r)

func _box(rect,col,bend=22):
	var s=StyleBoxFlat.new()
	s.bg_color=col
	s.set_corner_radius_all(bend)
	draw_style_box(s,rect)

func _txt(p,txt,sz,col,center=false):
	if center:p.x-=FONT.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*.5
	draw_string(FONT,p,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

func _draw():
	if released:return
	_box(Rect2(44,29,337,67),DARK)
	_txt(Vector2(72,72),place+"    /    "+SOURCES[kind],24,IVORY)
	_box(EXIT,DARK)
	_txt(Vector2(1160,71),"×   放下",23,IVORY,true)
	if kind=="pick":
		_box(Rect2(210,655,860,81),DARK,35)
		_txt(Vector2(271,704),hint,25,IVORY)
		for i in 3:
			draw_circle(Vector2(872+i*52,697),17,Color("f89b37") if i<chosen.size() else Color("638177"))
			draw_arc(Vector2(872+i*52,697),17,0,TAU,28,IVORY,1.4,true)
		for i in range(5):
			if i in chosen or i in green:continue
			var p=fruit_point(i)
			if t>3.:draw_arc(p,43+3.*cos(t*4.),.4,2.66,24,Color(GOLD,.72),3,true)
		return
	if depth>.93:
		var p=game.cam.label_at(at)
		for j in 2:
			var v=fmod(t*1.2+j*.5,1.)
			draw_set_transform(p,0.,Vector2(1.,.52))
			draw_arc(Vector2.ZERO,22+v*68,.15,TAU-.18,54,Color(IVORY,.8*(1.-v)),2.5,true)
			draw_set_transform(Vector2.ZERO)
	_box(Rect2(156,619,964,142),DARK,36)
	var msg=hint
	if pouring:msg="瓶里还有气泡……" if depth<1. else ("松手提瓶，水够了。" if level>=goal else "等水涨过第一道刻线。")
	if phase=="full":msg="瓶塞压好了。"+("水里连气泡都很少。" if precision==3 else "")
	_txt(Vector2(205,678),msg,24,IVORY)
	var x=208.
	_box(Rect2(x,708,500,18),Color("50746b"),8)
	if level>0.:_box(Rect2(x,708,500*level,18),Color("6bd6d1"),8)
	_box(Rect2(x+goal*500,708,94,18),Color(GOLD,.75),6)
	for z in [goal,goal+.188]:
		draw_line(Vector2(x+500*z,699),Vector2(x+500*z,734),IVORY,3)
	_box(PRESS,MINT if level<goal else GOLD,23)
	_txt(Vector2(942,700),"收好" if phase=="full" else ("松手提瓶" if level>=goal else "按住取水"),27,DARK,true)
