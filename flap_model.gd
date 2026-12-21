extends Control
## A tide flap is top-hinged. The outgoing river can open it, the rising
## sea cannot. The spacer prevents seating until physically withdrawn.
signal finished(result:Dictionary)
var game
var review=false
const FONT=preload("res://NotoFarm.ttf")
const WATER=preload("res://flap_model_water.gd")
const HANDLE=Vector2(380,298)
const FLOAT=Vector2(1090,438)
const PUSH=Vector2(749,362)
const WOOD=Vector2(862,486)
const HINGE=Vector2(706,252)
const EXIT=Rect2(1081,23,160,66)
const NEXT=Rect2(943,661,264,86)
const ALT=Rect2(747,661,172,86)
const INK=Color("153a39")
const HONEY=Color("ffd183")
const MILK=Color("fff3d7")
const MINT=Color("9df5d1")
const DARK=Color("47271f")
const NO_ID=-501
var phase="lift"
var choice=-1
var trials=1
var pushes=0
var day=1
var _stage=0.
var _time=0.
var _wiggle=2.
var _target=""
var _hover=""
var _pointer=NO_ID
var _origin=Vector2.ZERO
var _preview=0.
var _done=false
var _water
var _front
var _lift=0.
var _tide=0.
var _pull=0.
var _angle=.265
var _velocity=0.
var _drain=0.
var _spilled=0.
var _out=0.
var _in=0.
var _leak=0.
var _jet=0.
var _downstream=0.
var _upstream=0.
var _splash=0.
var _knock=0.
var _mobile=false

func _ready():
	size=Vector2(1280,800)
	mouse_filter=MOUSE_FILTER_STOP
	clip_contents=true
	focus_mode=FOCUS_ALL
	_mobile=DisplayServer.is_touchscreen_available() or game and game.get("mobile_ui")==true
	if game and game.get("day")!=null:day=int(game.day)
	if review:
		var saved={}
		if game and game.get("story") is Dictionary:
			var tides=game.story.get("tides")
			if tides is Dictionary and tides.get("model") is Dictionary:saved=tides.model
		choice=clampi(int(saved.get("choice",0)),0,1)
		day=maxi(int(saved.get("day",day)),1)
		trials=maxi(int(saved.get("trials",1)),1)
		pushes=maxi(int(saved.get("pushes",0)),0)
		phase="done"
		_lift=1.
		_tide=1.
		_drain=1.
		_spilled=1.
		_pull=1.
		_angle=0.
		_downstream=480.
	_disc=GradientTexture2D.new()
	_disc.gradient=Gradient.new()
	_disc.gradient.offsets=PackedFloat32Array([.925,1.])
	_disc.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	_disc.fill=GradientTexture2D.FILL_RADIAL
	_disc.fill_from=Vector2(.5,.5)
	_disc.fill_to=Vector2(1.,.5)
	# Bake the intricate bench once to avoid thousands of static line draws
	# on phones. The three fluid surfaces and both controls remain live.
	var backdrop=SubViewport.new()
	backdrop.size=Vector2i(1280,800)
	backdrop.disable_3d=true
	backdrop.render_target_update_mode=SubViewport.UPDATE_ONCE
	backdrop.handle_input_locally=false
	add_child(backdrop)
	var scenery=Control.new()
	scenery.size=size
	scenery.draw.connect(_draw_bench.bind(scenery))
	backdrop.add_child(scenery)
	var surface=TextureRect.new()
	surface.size=size
	surface.texture=backdrop.get_texture()
	surface.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(surface)
	_water=WATER.new()
	add_child(_water)
	var light=WATER.bench_light()
	add_child(light)
	_front=Control.new()
	_front.size=size
	_front.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(_front)
	_front.draw.connect(_paint)
	_refresh()

func _sound(label,volume=-16.,pitch=1.):
	if game and game.get("sounds"):game.sounds.play(label,volume,pitch)

func _clear():
	_target=""
	_pointer=NO_ID
	_preview=0.
	_hover=""

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		_clear()

func _set_phase(label):
	_clear()
	phase=label
	_stage=0.

func _finish(keep):
	if _done:return
	_done=true
	_clear()
	set_process_input(false)
	set_process(false)
	var result={}
	if keep and not review and phase=="done":
		result={"choice":choice,"day":day,"trials":trials,"pushes":pushes}
	finished.emit(result)

func _handle():
	return HANDLE-Vector2(0,_lift*112.)

func _float_handle():
	return FLOAT-Vector2(0,_tide*154.)

func _wood():
	return WOOD+Vector2(166.*_pull,-36.*_pull*_pull)

func _hit(p):
	if EXIT.has_point(p):return "exit"
	if phase in ["lift","tide","jam","done"] and NEXT.has_point(p):return "next"
	if phase=="lift" and (p.distance_to(_handle())<65. or Rect2(335,233,96,229).has_point(p)):return "lift"
	if phase=="tide" and Rect2(1032,240,123,266).has_point(p):return "tide"
	if phase=="jam":
		if Rect2(770,450,155,86).has_point(p):return "pull"
		if Rect2(644,223,170,292).has_point(p):return "push"
		if ALT.has_point(p):return "alt"
	if phase=="done":
		if ALT.has_point(p):return "alt"
		if _wood().distance_to(p)<57.:return "replace"
	return ""

func _act(action):
	if action=="exit":
		_finish(false)
		return
	if action=="next":action={"lift":"lift","tide":"tide","jam":"pull","done":"keep"}.get(phase,"")
	if action=="alt":action="replay" if phase=="done" else "push"
	match action:
		"lift","tide":
			if phase!=action:return
			_set_phase("drain" if action=="lift" else "rising")
			_sound("water",-11.,.90 if action=="lift" else 1.14)
		"push":
			if phase!="jam" or _wiggle<.37:return
			if choice<0:choice=0
			pushes+=1
			_wiggle=0.
			_velocity=-.93
			_sound("hoe",-12.,1.21)
		"pull":
			if phase!="jam":return
			if choice<0:choice=1
			_set_phase("closing")
			_sound("seed",-11.,.84)
		"replace":
			if phase!="done":return
			trials+=1
			_wiggle=2.
			_set_phase("wedge")
			_sound("hoe",-16.,.89)
		"replay":
			if phase!="done":return
			trials+=1
			_set_phase("lift")
			_wiggle=2.
			_angle=.265
			_velocity=0.
			_lift=0.
			_tide=0.
			_pull=0.
			_drain=0.
			_spilled=0.
			_jet=0.
			_downstream=0.
			_upstream=0.
		"keep":_finish(true)

func _move(p):
	var diff=p-_origin
	match _target:
		"tide":_preview=-diff.y/154.
		"lift":_preview=-diff.y/112.
		"pull":_preview=diff.x/166.
		"replace":_preview=-diff.x/166.
	_preview=clampf(_preview,0.,1.)

func _input(e):
	if _done or not is_visible_in_tree():return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if e.echo or not e.pressed:return
		if e.keycode==KEY_ESCAPE:_finish(false)
		elif _pointer==NO_ID:
			if e.keycode in [KEY_SPACE,KEY_E,KEY_ENTER,KEY_KP_ENTER]:_act("next")
			elif e.keycode in [KEY_UP,KEY_W] and phase in ["lift","tide"]:_act("next")
			elif e.keycode in [KEY_RIGHT,KEY_D] and phase=="jam":_act("pull")
			elif e.keycode in [KEY_LEFT,KEY_A] and phase=="jam":_act("push")
			elif e.keycode in [KEY_LEFT,KEY_A] and phase=="done":_act("replace")
			elif e.keycode==KEY_R and phase=="done":_act("replay")
		return
	if not (e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag):return
	get_viewport().set_input_as_handled()
	if e.device==InputEvent.DEVICE_ID_EMULATION:return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
	var p=get_global_transform_with_canvas().affine_inverse()*e.position
	var id=-1 if e is InputEventMouse else e.index
	if e is InputEventMouseMotion or e is InputEventScreenDrag:
		if id==_pointer:_move(p)
		elif id==-1 and _pointer==NO_ID:_hover=_hit(p)
		return
	if e.canceled:
		if id==_pointer:_clear()
	elif e.pressed and _pointer==NO_ID:
		_target=_hit(p)
		_origin=p
		_pointer=id
	elif not e.pressed and id==_pointer:
		_move(p)
		var action=_target
		var ok=_preview>.48 or (p.distance_to(_origin)<22. and action==_hit(p))
		_clear()
		if ok:_act(action)

func _process(dt):
	if _done or not is_visible_in_tree():return
	dt=minf(dt,.08)
	_time+=dt
	_stage+=dt
	_wiggle+=dt
	if phase=="drain" and _stage>=1.24:_set_phase("tide")
	if phase=="rising" and _stage>=1.57:_set_phase("jam")
	if phase=="closing" and _stage>=1.04:
		_set_phase("done")
		_sound("ding",-16.,1.17)
	if phase=="wedge" and _stage>=.8:_set_phase("jam")
	_lift=_preview if phase=="lift" and _target=="lift" else move_toward(_lift,0. if phase=="lift" else 1.,dt*3.1)
	_tide=_preview if phase=="tide" and _target=="tide" else move_toward(_tide,0. if phase in ["lift","drain","tide"] else 1.,dt*1.82)
	var prev=_pull
	if _target=="pull":_pull=_preview
	elif _target=="replace":_pull=1.-_preview
	else:_pull=move_toward(_pull,1. if phase in ["closing","done"] else 0.,dt*2.84)
	if prev<.46 and _pull>=.46:_sound("hoe",-12.,.71)
	var target_lift=smoothstep(.0,.89,_lift)
	_drain=move_toward(_drain,target_lift,dt*1.62)
	var wedge=.265*(1.-smoothstep(.26,.55,_pull))
	var pressure=_drain*(1.-smoothstep(.07,.65,_tide))
	var prev_angle=_angle
	# Damped hinge with a hard stop on the jamb or spacer.
	var destination=maxf(wedge,.77*pressure)
	for i in 4:
		var h=dt*.25
		_velocity+=((destination-_angle)*113.-_velocity*14.)*h
		_angle+=_velocity*h
		if _angle<wedge-.018 or _angle<0.:
			_angle=maxf(wedge-.018,0.)
			_velocity=absf(_velocity)*.37
	# The water does not stop shaking at the instant the door shuts.
	if prev_angle>.295 and _angle<=.295 and _tide>.8:
		_sound("hoe",-13.,1.09)
		_sound("water",-14.,1.04)
		_splash=1.
	if prev_angle>.04 and _angle<=.04 and _tide>.8:
		_sound("foot",-8.,.77)
		_splash=1.
	_splash=maxf(0.,_splash-dt*1.46)
	_out=pressure
	_in=smoothstep(.44,.91,_tide)*smoothstep(.018,.23,_angle)
	_leak=move_toward(_leak,_in,dt*2.28)
	_knock-=dt
	if _knock<0. and maxf(_in,_out)>.7:
		_sound("water",-23. if _in>.7 else -27.,.74+sin(_time*6.)*.11)
		_knock=.39+sin(_time*3.)*.09
	_spilled=move_toward(_spilled,_in,dt*1.43 if _in>.05 else dt*.59)
	_jet=move_toward(_jet,545. if _in>.05 else 0.,dt*(541. if _in>.05 else 748.))
	_downstream+=dt*_out*240.
	_upstream+=dt*_in*286.
	_refresh()

func _levels():
	return Vector4(342.+_drain*34.-_spilled*57.,435.-_drain*53.-_spilled*63.,438.-154.*_tide,_jet)

func _refresh():
	_water.update_water(_levels(),Vector4(_out,_in,_spilled,_leak),_time)
	_front.queue_redraw()

# The bench and the miniature landscape are retained CanvasItem geometry.
# Only water, mechanical parts and captions are redrawn as the model runs.
var _disc
var _pen
func _box(x,y,w,h,c):
	_pen.draw_rect(Rect2(x,y,w,h),Color(c))

func _poly(arr,c):
	_pen.draw_colored_polygon(PackedVector2Array(arr),Color(c))

func _line(x,y,a,b,c,w=2.):
	_pen.draw_line(Vector2(x,y),Vector2(a,b),Color(c),w,x!=a and y!=b)

func _dot(x,y,r,c):
	var d=r*1.03
	_pen.draw_texture_rect(_disc,Rect2(x-d,y-d,2.*d,2.*d),false,Color(c))

func _ring(x,y,r,c,w=2.):
	_pen.draw_arc(Vector2(x,y),r,0,TAU,40,Color(c),w,true)

func _label(x,y,caption,px=24,c=MILK,width=340):
	_pen.draw_string(FONT,Vector2(x-width*.5,y),caption,HORIZONTAL_ALIGNMENT_CENTER,width,px,Color(c))

func _pill(x,y,w,h,r,c):
	_box(x+r,y,w-r*2,h,c)
	_box(x,y+r,r,h-r*2,c)
	_box(x+w-r,y+r,r,h-r*2,c)
	for i in [x+r,x+w-r]:
		for j in [y+r,y+h-r]:_dot(i,j,r,c)

func _stud(x,y,s=1.):
	_dot(x+1,y+2,s*7,"532b21")
	_dot(x,y,s*6,"ffc76c")
	_dot(x+.8,y+1,s*4.8,"bd7236")
	_line(x-2.7*s,y+2*s,x+2.7*s,y-2*s,"55261e",1.7*s)

func _timber(x,y,w,h,c,detail=false):
	_box(x,y,w,h,c)
	_line(x,y+1,x+w,y+1,"ffd49381",2)
	_line(x,y+h-1,x+w,y+h-1,"2b100c80",2)
	var freq=32 if detail else 6
	for i in freq:
		var path=PackedVector2Array()
		for k in 51 if detail else 12:
			var u=k/(50. if detail else 11.)
			var v=sin((u*7.+i*.13)+x*.64)*1.9+sin(u*25.+y*.67+i*.5)*.7
			if detail:v+=sin(u*59.+y*4.+i*.9)*.6+sin(u*13.+i*.71)*.88
			path.append(Vector2(x+u*w,y+4.+(h-8.)*(i+.5)/freq+v))
		_pen.draw_polyline(path,Color("411a0c30") if i%4 else Color("ffca7c2a"),1.12,detail)

func _roof(x,y,s):
	_pen.draw_set_transform(Vector2(x,y),0,Vector2.ONE*s)
	_box(-40,-54,80,55,"b98b52")
	_box(-40,-54,54,55,"ffe6b2")
	_box(-30,-43,32,31,"764533")
	for i in 3:_box(-27+i*10,-40,7,26,"f6af43")
	_box(-48,-26,85,4,"7e4a32")
	_box(40,-53,4,53,"704637")
	_box(2,-89,16,34,"b45b3e")
	_poly([Vector2(-50,-51),Vector2(-15,-85),Vector2(21,-51)],"b55c32")
	_poly([Vector2(-15,-85),Vector2(17,-85),Vector2(51,-51),Vector2(18,-51)],"663e33")
	for i in 4:_line(-12+8*i,-84,21+8*i,-52,"985b3b",3)
	_line(-50,-51,-15,-85,"f5bb67",5)
	_line(-15,-85,20,-51,"773a27",5)
	_line(-48,-51,50,-51,"5b392a",5)
	_pen.draw_set_transform(Vector2.ZERO)

func _draw_bench(layer):
	_pen=layer
	var rng=RandomNumberGenerator.new()
	rng.seed=71824
	_box(0,0,1280,800,"351919")
	for i in 9:
		var y=95*i-18
		_timber(-6,y,1296,93,["884630","985331","a56139","934f31"][i%4],true)
		for k in 3:
			var x=rng.randi_range(0,1280)
			var cy=y+rng.randi_range(24,72)
			_pen.draw_set_transform(Vector2(x,cy),rng.randf_range(-.09,.09),Vector2(3.5,1))
			for j in 4:_ring(0,0,2+j*3,"42160b41",.83)
			_pen.draw_set_transform(Vector2.ZERO)
	# Ruler, pine shavings and the end of a hand plane
	_pen.draw_set_transform(Vector2(16,132),.204)
	_box(0,6,57,385,"23101060")
	_timber(0,0,57,385,"df984b",true)
	for i in 52:_line(0,7*i+4,22 if i%5==0 else 11,7*i+4,"663422",1.7)
	_pen.draw_set_transform(Vector2(1277,185),.23)
	_pill(-27,0,64,320,21,"3d211d")
	_pill(-27,0,61,314,20,"b66d36")
	_pill(-18,13,45,283,16,"8e472a")
	_box(-16,83,41,64,"391e1c")
	_box(-13,91,39,27,"9b9c8b")
	_box(-13,91,39,3,"ffe9b0")
	_pill(-9,116,31,78,12,"562e23")
	_stud(7,159)
	_pen.draw_set_transform(Vector2.ZERO)
	for i in 66:
		var x=rng.randi_range(10,1270)
		var y=rng.randi_range(81,639)
		_line(x+1,y+1,x+7,y+3,"34211754",5)
		_line(x,y,x+7,y+2,"fcca82a9",3)
	# Cabinet depth, top and inner sky.
	for i in 5:_pill(62+i*5,198+i*5,1156-i*10,415-i*5,29,"30161025")
	_poly([Vector2(90,215),Vector2(125,173),Vector2(1194,173),Vector2(1194,547),Vector2(1152,582),Vector2(90,582)],"62331f")
	_poly([Vector2(84,214),Vector2(124,165),Vector2(1196,165),Vector2(1160,218)],"ed9e56")
	_poly([Vector2(1160,216),Vector2(1196,165),Vector2(1196,543),Vector2(1160,584)],"7b4025")
	_timber(129,171,1054,25,"bd7238")
	_box(111,197,1055,321,"ffe1a1")
	for j in 37:_box(111,197+j*3,1055,3,Color("9ad5ce").lerp(Color("ffdc92"),j/37.))
	_dot(938,244,36,"fff2bc")
	for i in 12:
		var x=rng.randi_range(148,1120)
		var y=rng.randi_range(210,248)
		_pill(x-26,y,55,5,2,"fff2d2ba")
		_pill(x-15,y-5,19,6,3,"fff2d2aa")
	for row in 2:
		for i in 12:
			var x=164+i*84+row*18
			if x>895:break
			var y=259+row*32+rng.randi_range(-17,20)
			var ridge=Vector2(x,y)
			_poly([Vector2(maxi(110,x-107),325),ridge,Vector2(x+117,325)],["87ba99","559e83"][row])
			_poly([Vector2(x-29,325),ridge,Vector2(x+117,325)],["609582","377f73"][row])
	# A shelving coastline and the carved banks of the relief.
	for i in 24:
		var e=i/23.
		_box(112,315+i*8,1054,8,Color("869c64").lerp(Color("a47841"),e))
		_box(846,294+i*10,320,10,Color("e2d190").lerp(Color("936d57"),e))
	_poly([Vector2(812,294),Vector2(1138,294),Vector2(1138,303),Vector2(840,337)],"f0d58b")
	for i in 16:
		var x=780+i*22.
		var y=291.+sin(i*1.3)*6.
		_line(x,y,x+24,y-1,"fff2ba",2)
	for i in 380:
		var x=rng.randi_range(114,1148)
		var y=rng.randi_range(318,504)
		_line(x,y,x+3.+i%15,y,"ffdb883b" if i%2 else "76391d2f",1.+i%3)
	for i in 55:
		var x=rng.randi_range(121,706)
		var y=rng.randi_range(271,314)
		_dot(x,y+4,13,"39745c")
		_dot(x-3,y,11,["72ad65","8bb85b","a8bf5b"][i%3])
		_line(x,y,x,y+27,"68472b",3)
		_dot(x-7,y-3,4.6,"acca63")
	for i in 36:
		var x=127+i*18
		var y=311+rng.randf_range(-3.,8.)
		_dot(x,y,15,"588350")
		_dot(x+3,y,11,["8caa54","b3b751","9eb558"][i%3])
	for i in 15:
		var x=427+i*17
		var y=331+sin(i*.5)*4.
		_line(x,y,x+12,y-2,"f2d994",2.)
	for i in 5:
		# Woodcut ripples on the sea side
		_line(868+i*12,329+i*21,978+i*17,328+i*21,"ffeda759",2.3)
	_roof(282,318,.8)
	_roof(202,319,1.13)
	_box(133,318,178,90,"875235")
	for j in 10:
		for i in 5:
			var x=133+i*34+(j%2)*8
			_box(x,318+j*9,32,7,["db9a5c","bd7846","c58655"][(i+j)%3])
	_line(130,318,315,318,"684336",4)
	_line(130,316,315,316,"ffcd85",2)
	for i in 4:
		var x=433+i*41
		_box(x,286,8,51,"9f6134")
		_box(x+2,284,5,44,"ffcf81")
		_line(x,310,x+32,326,"73402a",4)
	_timber(425,291,165,13,"bb783f")
	for i in 8:
		var x=611+i*6.
		var y=345-i%3*6
		_line(x,367,x-4,y-22,"47683b",2)
		_line(x,362,x+6,y-13,"629442",3)
		_line(x-4,y-20,x-5,y-29,"ac6731",5)
	# A moored late ferry, in silhouette against the evening sea.
	_line(986,292,986,220,"623a29",3)
	_poly([Vector2(982,226),Vector2(942,268),Vector2(982,272)],"fff4c9")
	_poly([Vector2(991,234),Vector2(1020,269),Vector2(991,272)],"d76439")
	_poly([Vector2(937,279),Vector2(1034,276),Vector2(1013,293),Vector2(954,293)],"71452c")
	_line(937,279,1034,276,"e89b46",4)
	for x in [123,636,1139]:
		_poly([Vector2(x,240),Vector2(x+14,228),Vector2(x+14,349),Vector2(x,361)],"fffad616")
		_line(x,300,x,387,"ffffc028",2.)
	for i in 250:
		var x=rng.randi_range(121,1157)
		var y=rng.randi_range(499,517)
		_dot(x,y,rng.randf_range(1.,10.),["7e8c71","bc9b72","f4bc7d","4a6253"][i%4])
	for i in 14:
		var x=881+i*11
		var y=470+sin(i*1.83)*11
		_line(x,508,x+8,y,"7c9c5c",4)
		_line(x,510,x-9,y+9,"87b972",3)
	# Horizontal wooden sill, gilded fastening plates and feet.
	for x in [125,1052]:
		_pill(x,555,90,43,11,"49271e")
		_timber(x,578,90,12,"9b502c")
	_timber(82,510,1099,73,"784027",true)
	_timber(82,516,1099,60,"b16737",true)
	for x in [82,1152]:
		_box(x,207,30,375,"603421")
		_box(x+2,211,24,358,"b86630")
		_line(x+5,220,x+5,554,"e29f55",3)
		for y in [205,496]:
			_box(x-3,y,36,64,"75452d")
			_box(x-2,y+2,34,60,"d09446")
			for d in [17,45]:_stud(x+15,y+d,1.2)
	for x in [301,545,897]:_stud(x,547,1.47)

func _plate(x,label,c):
	_pill(x-75,525,150,45,9,"512a21")
	_pill(x-74,523,148,44,8,"d99a4a")
	_pill(x-71,526,142,38,6,"204341")
	_label(x,554,label,23,c,140)

func _glow(x,y,r,key):
	var selected=_hover==key or _target==key
	_ring(x,y,r+4.+3.*sin(_time*4.),"ffffd5" if selected else "ffeb94cf",4)
	_ring(x,y,r+8.+3.*sin(_time*4.),"ffc45070",4)

func _arrow(x,y,angle,c,s=1.):
	_pen.draw_set_transform(Vector2(x,y),angle,Vector2.ONE*s)
	_line(-9,-11,2,0,"25353566",6)
	_line(-9,11,2,0,"25353566",6)
	_line(-9,-12,2,-1,c,4.7)
	_line(-9,10,2,-1,c,4.7)
	_pen.draw_set_transform(Vector2.ZERO)

func _flow():
	var direction=1. if _out>_in else -1.
	var amp=maxf(_out,_in)
	if amp<.02:return
	var travel=_downstream if direction>0 else _upstream
	for i in 58:
		var f=fposmod(travel*(.7+.13*(i%5))+i*41.,574.)
		var x=360.+f if direction>0 else 756.-f
		var y=453.+sin(i*1.77+_time*4.)*4.+i%7*7.
		if direction<0.:y=482.-f*.108+sin(i*1.83+_time*4.)*6.+(i%7-3)*4.
		var a=amp*smoothstep(0.,55.,f)*(1.-smoothstep(448.,574.,f))
		if direction<0.:a*=1.-smoothstep(_jet-10.,_jet+20.,f)
		if a<.015:continue
		_line(x,y,x+direction*(7.+i%4*4.),y+(2. if direction<0. else 0.),Color(.72,.98,1.,a*.64),2.)
		if i%3==0:_ring(x,y-6.,2.+i%4,Color(.86,.99,1.,a*.78),1.4)
	for i in 5:
		var f=fposmod(travel*.63+i*112.,560.)
		var a=amp*smoothstep(0.,48.,f)*(1.-smoothstep(472.,560.,f))
		if direction<0.:a*=1.-smoothstep(_jet-10.,_jet+20.,f)
		if a>.15:_arrow(375.+f if direction>0 else 743.-f,473. if direction>0 else 481.-f*.109,0 if direction>0 else PI+.109,Color(.97,.99,.86,a),.85)

func _sluice():
	# Oak slab sliding in two brass channels. A rack lifts with the handle.
	for x in [345,404]:
		_box(x-5,200,22,316,"5b3827")
		_box(x-2,198,14,318,"c58c4b")
		_box(x,198,5,318,"f6c56a")
		for y in [219,319,497]:_stud(x+5,y,.79)
	var y=_handle().y
	_box(371,y-55,18,80,"503328")
	for i in 8:_line(372,y-53+i*9,388,y-53+i*9,"e6ae5e",4)
	for j in 7:
		var top=y+2.+j*30.8
		_box(356,top,48,31.1,"683220")
		_timber(359,top+1,38,28,"b56b35" if j%2 else "a45a31")
		_line(361,top+3,396,top+3,"ffbb64",1.8)
	_box(354,y+204,52,13,"6c4027")
	_box(354,y+206,52,7,"edad54")
	for x in [362,398]:_stud(x,y+211,.67)
	_box(329,y-7,102,19,"49261f")
	_pill(322,y-12,116,20,9,"bb4c28")
	_pill(329,y-10,102,6,3,"ffb263")
	for x in [331,429]:_stud(x,y-2,1.43)
	_dot(381,y+1,21,DARK)
	_dot(380,y-2,19,"eda647")
	_dot(380,y-2,14,"953b21")
	_line(371,y+2,380,y-7,"fff0c2",4)
	_line(389,y+2,380,y-7,"fff0c2",4)
	if phase=="lift":
		_glow(380,y-2,37,"lift")
		for i in 2:_arrow(380,y-58.-i*18.-sin(_time*4.)*5.,-PI/2,HONEY,.87)

func _gauge():
	_box(1078,235,24,270,"57352c")
	_box(1082,239,16,262,"bb813f")
	_box(1085,239,9,262,"ffcd82")
	_box(1087,239,6,262,"553325")
	for y in [244,490]:_stud(1090,y,1.52)
	for i in 21:
		var y=261.+i*11.
		_line(1102,y,1127 if i%5==2 else 1116,y,"52382c",2)
	_line(1048,284,1078,284,"bb5135",4)
	_line(1048,438,1078,438,"ffebb1",4)
	var y=_float_handle().y
	_dot(1092,y+4,28,"5c3224")
	_dot(1090,y,27,"d15130")
	_dot(1086,y-3,21,"fa7044")
	_box(1063,y-5,54,12,"fff1c2")
	_line(1077,y-14,1087,y-18,"ffc87c",3)
	_pill(1052,y+20,76,7,3,"65392b")
	_pill(1052,y+19,76,4,2,"ffbb6c")
	if phase=="tide":
		_glow(1090,y,36,"tide")
		for i in 2:_arrow(1090,y-60.-i*19.-sin(_time*4.)*5.,-PI/2,HONEY,.89)

func _door():
	_box(667,242,35,274,"633526")
	_box(670,242,17,274,"a16436")
	_box(674,242,5,274,"cd8940")
	_box(689,247,12,269,"483022")
	for y in [286,454,502]:_stud(679,y)
	# The lodged branch is behind the flap but in front of the sill.
	var b=_wood()
	_pen.draw_set_transform(b,.06-.26*_pull)
	_poly([Vector2(-155,1),Vector2(-112,-9),Vector2(-75,-6),Vector2(-64,-11),Vector2(9,-12),Vector2(11,16),Vector2(-149,13)],"4a251e")
	_poly([Vector2(-153,2),Vector2(-110,-8),Vector2(-62,-5),Vector2(-2,-11),Vector2(8,8),Vector2(-147,9)],"de7734")
	_line(-151,3,-94,-5,"ffd682",3)
	_line(-100,7,-16,2,"883724",3)
	_line(-45,-6,-58,-27,"5c3024",13)
	_line(-44,-7,-58,-27,"dc7a39",8)
	_dot(-58,-27,4,"ffd18b")
	_line(-118,2,-70,-2,"efa55c",2)
	_line(-105,3,-36,-2,"602513",1.4)
	_line(-65,2,-27,-4,"ffc165",2)
	_dot(-83,1,4,"a14921")
	_dot(-83,1,2,"55281a")
	for x in [-21,-14,-7]:_line(x,-12,x-3,14,"fff2ad",4)
	_ring(9,0,18,"662f20",11)
	_ring(9,0,18,"ffb93c",7)
	_ring(8,-2,18,"ffe07d",2)
	_pen.draw_set_transform(Vector2.ZERO)
	if _splash>0.:
		var progress=1.-_splash
		for i in 20:
			var x=728+sin(i*1.73)*progress*134.
			var y=488.-progress*(159.+i*5.)+progress*progress*254.
			if y<504:_dot(x,y,1.+i%3,Color(1.,.99,.88,_splash*.94))
	# Top hinge, iron shoes, plank grain and brass pins.
	_pen.draw_set_transform(HINGE,-_angle)
	_box(-14,0,37,263,"482922")
	_box(-13,0,29,258,"b86532")
	for i in 7:
		var x=-10+i*4
		var path=PackedVector2Array()
		for k in 25:path.append(Vector2(x+1.2*sin(k*.75+i*.34),8+k*10))
		_pen.draw_polyline(path,Color("713219") if i%3 else Color("e9984b"),1.34,true)
	_line(-12,5,-12,255,"ffc67b",3)
	for y in [43,115,209,245]:
		_box(-16,y-8,40,21,"55332c")
		_box(-16,y-8,38,17,"b87d40")
		_line(-16,y-7,22,y-7,"f8c56e",3)
		_stud(3,y)
	_pen.draw_set_transform(Vector2.ZERO)
	_pill(653,218,94,56,12,"562d21")
	_pill(654,216,92,53,12,"95522a")
	_stud(669,234)
	_stud(669,251)
	_dot(706,252,30,"532f24")
	_dot(706,250,26,"ce8a3e")
	_ring(706,250,22,"ffda84",3)
	_dot(706,250,16,"613822")
	_stud(706,249,1.8)
	if phase=="jam":
		_glow(b.x+9,b.y,28,"pull")
		for i in 2:_arrow(b.x+56.+i*19.+sin(_time*4.)*5.,b.y,0,HONEY,.87)
		if _wiggle<1.36:
			var x=729.+sin(_time*35.)*1.5
			_ring(x,479,35,"ffdc8c",3)
			_line(x,477,750,476,"fffac4",3)
			_line(x,470,x,483,"fffac4",3)
			_line(750,470,750,483,"fffac4",3)
			_line(729,444,789,402,"fff5ce",2)
			_pill(783,375,144,46,12,INK)
			_label(855,407,"一指宽",24,HONEY)
		else:
			_arrow(780+4.*sin(_time*4.),365,PI,MILK,1.05)
			_arrow(797+4.*sin(_time*4.),365,PI,MILK,1.05)
	elif phase=="done":_arrow(b.x-38.-sin(_time*4.)*4.,b.y,PI,HONEY,.84)

func _button(rect,key,title,primary):
	var x=rect.position.x
	var y=rect.position.y+(3 if _target==key else 0)
	var w=rect.size.x
	var h=rect.size.y
	_pill(x,y+5,w,h,17,"a86935" if primary else "0d2525")
	_pill(x,y,w,h,17,("ffe6ad" if _hover==key else "ffcb78") if primary else ("437773" if _hover==key else "2e5d57"))
	_line(x+17,y+2,x+w-17,y+2,"ffe3a7" if primary else "588a7e",2)
	_label(x+w*.5,y+h*.5+10,title,28 if primary else 25,INK if primary else MILK,w-6)

func _captions():
	_pill(36,27,1019,66,17,"46261f")
	_pill(36,23,1019,66,17,INK)
	_label(180,67,"赵伯的木作台",30,MILK,272)
	_line(320,38,320,75,"487268",2)
	for i in 3:
		var lit=i==0 or (i==1 and phase!="lift") or (i==2 and phase in ["jam","closing","done","wedge"])
		var x=353+i*235
		_dot(x,57,7,HONEY if lit else "678277")
		_label(x+102,65,["18:12  末船","18:16  开内闸","18:21  窑墙水印"][i],22,MILK if lit else "a6bbae",210)
	_button(EXIT,"exit","离开",false)
	_plate(207,"内河 · 淡水",MINT)
	_plate(380,"内闸",MILK)
	_plate(706,"外拍门",HONEY)
	_plate(1034,"海口 · 潮水","aee5ff")
	_pill(36,631,1208,153,24,"49271d")
	_pill(36,626,1208,152,24,"102b2a")
	_pill(38,628,1204,147,23,INK)
	_line(69,629,1211,629,"7a9d81",2)
	var prompt=""
	var sub=""
	var main=""
	var extra=""
	match phase:
		"lift":
			prompt="末船已过。河水快漫上窑台了。"
			sub="往上提红把手，看看淡水往哪儿走。"
			main="提起内闸"
		"drain":
			prompt="河水往海里走，顶开了外拍门。"
			sub="留心外门底下那截漂木。"
		"tide":
			prompt="河水退了。可那晚，海上正起潮。"
			sub="把右侧浮标向上推，模拟涨潮。"
			main="推高海潮"
		"rising","wedge":
			prompt="潮头到了，外拍门该合拢了。"
			sub="看门脚，水花变了方向。"
		"jam":
			prompt="外门还留着一指宽的缝。"
			sub="往左试推门，或拉金环把漂木往右拔。" if _wiggle>1.36 else "推不动。漂木抵住了门脚，潮水还在往里冲。"
			main="拔出漂木"
			extra="试推门"
		"closing":
			prompt="门脚落了座。"
			sub="听，缝里的水声停了。"
		"done":
			prompt="开内闸是排洪。外门卡住，才倒灌。"
			sub="点漂木再卡一次，看看水流。" if not review else "第 %d 天  ·  %s  ·  轻点漂木可重现"%[day,"先试推门" if choice==0 else "先拔漂木"]
			main="收好记录" if not review else "结束复看"
			extra="再试一次"
	if not _mobile and phase in ["lift","tide","jam","done"]:
		var keys={"lift":"↑  提闸","tide":"↑  涨潮","jam":"←  试推    →  拔木","done":"R  重试    空格  确认"}
		_pill(917,110,267,40,14,"4a2a21")
		_label(1050,137,keys[phase],19,MILK,245)
	_label(390,693,prompt,32,MILK,676)
	_label(390,744,sub,23,MINT,692)
	if extra!="":_button(ALT,"alt",extra,false)
	if main!="":_button(NEXT,"next",main,true)
	else:
		for i in 3:_dot(1045+i*24,705,5.+2.*sin(_time*7.-i),HONEY)

func _waterline():
	if phase in ["jam","done","wedge","closing"] or _spilled>.84:
		# Reproduce the blue line the player matched on the kiln wall.
		_line(132,320,309,320,"195585",4)
		_line(132,318,309,318,"92e2ff",1.6)
		_dot(304,320,5,"76d8ff")
		_line(304,320,287,275,"e3fffd",1.8)
		_pill(208,239,121,41,12,"174760")
		_label(268,268,"窑墙水印",23,"e5f7ff",119)

func _paint():
	_pen=_front
	var levels=_levels()
	for i in 8:
		var x=135.+fposmod(i*83.+_downstream*.18,497.)
		var y=(levels.x if x<380 else levels.y)+4.*sin(_time*2.+i)
		_line(x,y,x+15.+i*2,y,"fffee4a2",2.4)
	for i in 9:
		var x=742.+fposmod(i*88.-_upstream*.14,358.)
		_line(x,levels.z+sin(_time+i)*3.,x+24.,levels.z+sin(_time+i)*3.,"ffffeebf",2.6)
	_flow()
	_waterline()
	_sluice()
	_door()
	_gauge()
	_captions()
