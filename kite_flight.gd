extends Control
## Wind carries the sail between streamers. Tapping one is an alternative
## to manually steering. No timer, no missed targets and no lost progress.
signal finished(result:Dictionary)
const COVE=preload("res://kite_cove.gd")
const SILK=preload("res://kite_silk.gd")
const HUD=preload("res://kite_wind.gd")
const PEOPLE=preload("res://town.gd").PEOPLE
const EXIT=Rect2(1087,23,157,65)
const NEXT=Rect2(927,658,301,81)
const STICK=Vector2(158,663)
const OUT=Vector2(1124,657)
const REEL=Vector2(948,690)
const FLAGS=[Vector2(312,338),Vector2(942,259),Vector2(634,181)]
const BLOOM=[Vector2(442,197),Vector2(831,463)]
const IDLE=-12
var game
var variant=0
var companion=2
var phase="fly"
var passed=0
var buds=[false,false]
var clock=0.
var center=Vector2(638,482)
var velocity=Vector2.ZERO
var roll=0.
var gust=0.
var current=0.
var peak=0.
var score=1
var hint=""
var duration=0.
var joy=.0
var sparkle=Vector2.ZERO
var stage=0
var speech=""
var spoke=0.
var wind=1
var flip=1
var axis=Vector2.ZERO
var manual=Vector2.ZERO
var keys={}
var fingers={}
var pointer=IDLE
var keyboard=false
var aim=""
var destination=Vector2.ZERO
var closed=false
var paused=false
var _sky
var _sail
var _hud
var _buzz=0.
var _still=0.
var _tune=0
var _time=0.
func _ready():
	size=Vector2(1280,800)
	clip_contents=true
	mouse_filter=Control.MOUSE_FILTER_STOP
	variant=clampi(variant,0,1)
	companion=clampi(companion,0,11)
	if is_instance_valid(game) and game.get("day")!=null:
		stage=posmod(int(game.day)+companion+variant,6)
		flip=-1 if stage%2 else 1
		wind=1 if stage<3 else -1
	var base=SubViewportContainer.new()
	base.size=size
	base.stretch=true
	base.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(base)
	var port=SubViewport.new()
	port.own_world_3d=true
	port.size=Vector2i(size)
	port.msaa_3d=Viewport.MSAA_DISABLED if OS.has_feature("mobile") else Viewport.MSAA_2X
	base.add_child(port)
	port.gui_disable_input=true
	_sky=COVE.new()
	port.add_child(_sky)
	_sky.build()
	_sail=SILK.new()
	_sky.add_child(_sail)
	_sail.init(_sky.cam,variant)
	_hud=HUD.new()
	_hud.size=size
	_hud.mouse_filter=MOUSE_FILTER_IGNORE
	_hud.v=self
	add_child(_hud)
	_say("你握着线，我给你看风。" if variant==0 else "江里那条鱼，这回能看见海了。",3.4)
	_show(.016)
func _sound(id,db=-13.,pitch=1.):
	if is_instance_valid(game) and game.get("sounds")!=null:game.sounds.play(id,db,pitch)
func _say(s,secs=2.3):
	speech=PEOPLE[companion][0]+"    "+s
	spoke=secs
func _tell(s,sec=2.3):
	hint=s
	duration=sec
func _finish(success):
	if closed:return
	closed=true
	_reset()
	set_process(false)
	set_process_input(false)
	if success and phase=="done":finished.emit({"variant":variant,"stars":score,"height":int(round(peak))})
	else:finished.emit({})
func _reset():
	fingers.clear()
	keys.clear()
	pointer=IDLE
	axis=Vector2.ZERO
	manual=Vector2.ZERO
	aim=""
func _mirror(pos):
	return Vector2(640+(pos.x-640)*flip,pos.y)
func flag_screen():
	var i=mini(2,passed)
	return _mirror(FLAGS[i]+Vector2(27.*cos(clock*.72+stage+2*i),19.*sin(clock*.94+stage*.61+i*1.71)))
func flower(i):
	return _mirror(BLOOM[i]+Vector2(17.*sin(clock*1.17+stage*i),13.*cos(clock*.85+stage+i)))
func eddy():
	return _mirror(Vector2(686+109.*sin(clock*.8+stage*1.43),345.+51.*cos(clock*.98)))
func draft():
	return _mirror(Vector2(516.+53.*sin(clock*.75+stage),375.))
func _aim(p):
	if phase!="fly" or pointer!=IDLE:return
	aim="sky"
	destination=p.clamp(Vector2(131,133),Vector2(1149,536))
	if p.distance_to(flag_screen())<87.:aim="flag"
	else:
		for i in 2:
			if not buds[i] and p.distance_to(flower(i))<59.:aim=str(i)
	if aim=="flag":_tell("随风靠近彩带，推摇杆可接手。",1.3)
	_sound("plucked",-18.,.96)
func _mark(p):
	sparkle=p
	joy=1.
func _catch():
	if center.distance_to(flag_screen())<51.:
		_mark(flag_screen())
		passed+=1
		aim=""
		velocity*=.23
		_sound("ding",-11.,[1.,1.18,1.49][passed-1])
		_tell(["挑过了第一支彩带。","还差一支，顺着风往高处走。","三支彩带都捎回来了。"][passed-1])
		if passed==3:
			phase="done"
			_reset()
			_time=.27
			_tune=4
			_say("刚才那一下，连灯塔都在脚底。",6.)
		return
	for i in 2:
		if not buds[i] and center.distance_to(flower(i))<44.:
			_mark(flower(i))
			_sound("coin",-12.,.84+.14*i)
			buds[i]=true
			score+=1
			if aim==str(i):aim=""
			_tell("风花   %d / 2    ·    轻轻挂在尾带上。"%(score-1))
func height():
	return (622.-center.y)*.103
func _flight(dt):
	manual=axis
	for k in keys:
		if k in [KEY_LEFT,KEY_A]:manual.x-=1.
		if k in [KEY_RIGHT,KEY_D]:manual.x+=1.
		if k in [KEY_UP,KEY_W,KEY_SPACE]:manual.y-=1.
		if k in [KEY_DOWN,KEY_S,KEY_X]:manual.y+=1.
	for f in fingers.values():
		if f=="out":manual.y-=1.
		if f=="reel":manual.y+=1.
	manual=manual.limit_length()
	if manual.length()>.075:aim=""
	var speed=218. if variant==0 else 204.
	var wish=manual*speed
	if aim!="":
		if aim=="flag":destination=flag_screen()
		elif aim!="sky":destination=flower(int(aim))
		var gap=destination-center
		wish=(gap*4.12).limit_length(speed*1.05)
		if gap.length()<13.:aim=""
	var effort=clampf(wish.length()/97.,0.,1.)
	_still=0. if effort>.0 else _still+dt
	var breeze=Vector2(wind*31.+24.*sin(clock*1.74+stage),12.*cos(clock*1.2))
	var up=1.-smoothstep(45.,87.,absf(center.x-draft().x))
	up*=1.-smoothstep(77.,136.,absf(center.y-draft().y))
	var spin=(1.-smoothstep(35.,107.,center.distance_to(eddy())))
	gust=lerpf(gust,spin,1.-exp(-dt*5.4))
	current=lerpf(current,up,1.-exp(-dt*5.7))
	if _buzz<=0 and (spin>.61 or up>.72) and effort>.0:
		_buzz=3.
		_sound("water",-17.,.84 if spin>.61 else 1.6)
		_tell("这里风乱，按收线从下方绕开。" if spin>.61 else "暖风正好，放线能多升一截。",1.43)
	var air=breeze+Vector2(0.,-148.*up)+Vector2(cos(clock*5.3)*106.,98.)*gust
	var assisted=.54 if aim!="" else 1.
	var drag=clampf(1.-.34*gust*assisted,.5,1.)
	var target=wish*drag+air*effort*assisted
	target+=Vector2(cos(clock*1.15)*17.,sin(clock*1.84)*15.)*(1.-effort)
	velocity=velocity.lerp(target,1.-exp(-dt*5.7))
	center=(center+velocity*dt).clamp(Vector2(131,132),Vector2(1149,537))
	peak=maxf(peak,height())
	_catch()
func _show(dt):
	var p=center if phase=="fly" else center.lerp(Vector2(638,341),1.-exp(-dt*3.2))
	if phase=="done":
		center=p
		p+=Vector2(16.*sin(clock*1.34),13.*cos(clock*2.))
	_sky.frame(dt,clock,p,float(passed)/3.)
	_sail.pose(dt,clock,p,velocity,current+gust)
	_hud.queue_redraw()
func _process(delta):
	if closed or paused:return
	var dt=clampf(delta,0.,.065)
	clock+=dt
	joy=maxf(0.,joy-dt*1.13)
	_buzz-=dt
	spoke-=dt
	duration-=dt
	if phase=="fly":_flight(dt)
	else:
		velocity=velocity.lerp(Vector2.ZERO,1.-exp(-dt*5.))
		_time-=dt
		if _time<=0. and _tune>0:
			_tune-=1
			_time=.26
			_sound("plucked",-12.,[2.,1.5,1.25,1.][ _tune ])
	_show(dt)
func _where(p):
	if EXIT.has_point(p):return "exit"
	if phase=="done":return "next" if NEXT.has_point(p) else ""
	if p.distance_to(STICK)<116.:return "stick"
	if p.distance_to(OUT)<91.:return "out"
	if p.distance_to(REEL)<71.:return "reel"
	if p.y<=590. and p.y>=93.:return "sky"
	return ""
func _drag(p):
	axis=((p-STICK)/68.).limit_length()
	if axis.length()<.158:axis=Vector2.ZERO
func _down(id,p):
	if id in fingers:return
	var role=_where(p)
	if role in ["exit","next","sky"] and not fingers.is_empty():return
	if "exit" in fingers.values() or "next" in fingers.values():return
	if role=="" or role in fingers.values():return
	fingers[id]=role
	if role=="stick":
		pointer=id
		_drag(p)
		aim=""
	elif role in ["out","reel"]:
		aim=""
		_sound("seed",-19.,.71 if role=="out" else .58)
func _release(id,p,cancel):
	if not fingers.has(id):return
	var role=fingers[id]
	fingers.erase(id)
	if pointer==id:
		pointer=IDLE
		axis=Vector2.ZERO
	if cancel or role!=_where(p):return
	if role=="sky":_aim(p)
	elif role=="exit":_finish(false)
	elif role=="next":_finish(true)
func _key(e):
	if e.echo:return
	if e.pressed:
		if e.keycode==KEY_ESCAPE:_finish(false)
		elif phase=="done":
			if e.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_E,KEY_SPACE]:_finish(true)
		elif e.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_E]:_aim(flag_screen())
		elif e.keycode in [KEY_1,KEY_2]:_aim(flower(e.keycode-KEY_1))
		else:keys[e.keycode]=true
	else:keys.erase(e.keycode)
func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_PAUSED]:
		paused=true
		_reset()
		velocity=Vector2.ZERO
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_UNPAUSED]:paused=false
func _input(e):
	if closed or not is_visible_in_tree():return
	if paused:
		if (e is InputEventKey or e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed and not (e is InputEventKey and e.echo):paused=false
		else:return
	if e is InputEventKey:
		keyboard=true
		_key(e)
	elif e is InputEventScreenTouch or e is InputEventMouseButton:
		if e is InputEventMouseButton and (e.button_index!=MOUSE_BUTTON_LEFT or e.device==InputEvent.DEVICE_ID_EMULATION):return
		keyboard=false
		var id=-1 if e is InputEventMouseButton else e.index
		var p=get_global_transform_with_canvas().affine_inverse()*e.position
		if e.pressed and not e.canceled:_down(id,p)
		else:_release(id,p,e.canceled)
	elif e is InputEventScreenDrag or e is InputEventMouseMotion:
		var id=-1 if e is InputEventMouseMotion else e.index
		if id==pointer:_drag(get_global_transform_with_canvas().affine_inverse()*e.position)
	else:return
	get_viewport().set_input_as_handled()
