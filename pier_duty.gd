extends Control
# One tap on a post starts a short walk on the deck. The same controls
# remain available during the fight. Only the caller commits the result.
signal finished(result:Dictionary)
const ART=preload("res://pier_duty_art.gd")
const WEAR=preload("res://wardrobe_parts.gd")
const EXIT=Rect2(1080,26,158,64)
const NEXT=Rect2(897,640,291,80)
const STICK=Vector2(158,672)
const ACTION=Vector2(1119,672)
const DODGE=Vector2(905,688)
const POSTS=[243.,640.,1037.]
const OFF=-10
var game
var choice=0
var practice=false
var day=1
var phase="walk"
var x=65.
var ferryman=145.
var face=1
var glide=0.
var speed=0.
var feet=0.
var compass=0.
var target=-1.
var lit=0
var health=3
var cleared=0
var charge=0.
var flames=0
var low=.46
var high=.78
var cool=0.
var dodge_dir=1
var dodge=0.
var step_cool=0.
var suffer=0.
var armor=0.
var wave=0.
var shine=[0.,0.,0.]
var bell=0.
var burst=0.
var burst_pos=Vector2.ZERO
var tip=""
var hint_clock=0.
var elapsed=0.
var clock=0.
var respawn=0.
var danger=0.
var approach=1.
var line_x=0.
var side=1
var saved=0
var hits=0
var evaded=0
var tight=0
var retries=0
var score=3
var keyboard=false
var look={}
var _closed=false
var _art=ART.new()
var _layer
var _check=false
var _keys={}
var _fingers={}
var _stick_id=OFF
var _charge_id=OFF
var _step_cycle=0.
var _pressure=0.
var _strike_heard=false
var _episode=0
var _rise=0.
var salute=0.
var _replied=0

func _ready():
	size=Vector2(1280,800)
	clip_contents=true
	mouse_filter=MOUSE_FILTER_STOP
	var config={}
	var gender="女"
	if is_instance_valid(game):
		if game.get("day")!=null:day=int(game.day)
		if game.get("profile") is Dictionary:gender=game.profile.get("gender","女")
		if game.get("outfit") is Dictionary:config=game.outfit
	look=WEAR.normalize(config,gender)
	_art.weather=day%3 if practice else 0
	var v=SubViewport.new()
	v.size=Vector2i(1280,800)
	v.disable_3d=true
	v.gui_disable_input=true
	v.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(v)
	var scenery=Control.new()
	scenery.size=size
	scenery.draw.connect(_art.landscape.bind(scenery))
	v.add_child(scenery)
	var sea=TextureRect.new()
	sea.size=size
	sea.texture=v.get_texture()
	sea.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(sea)
	_layer=Control.new()
	_layer.size=size
	_layer.draw.connect(_art.scene.bind(_layer,self))
	_layer.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(_layer)

func post(i):
	return Vector2(POSTS[clampi(i,0,2)],316.)
func _play(id,vol=-16.,pitch=1.):
	if is_instance_valid(game) and game.get("sounds")!=null:game.sounds.play(id,vol,pitch)
func _say(s,duration=1.1):
	tip=s
	hint_clock=duration
func _enter(n):
	phase=n
	clock=0.
	hint_clock=0.
	target=-1.
	speed=0.
	_charge_id=OFF
func _finish(ok):
	if _closed:return
	_closed=true
	_clear_input()
	set_process(false)
	set_process_input(false)
	var result={}
	if ok and phase=="done":
		result={"choice":choice,"day":day,"quality":score,"parries":cleared,"dodges":evaded,"misses":retries+hits}
	finished.emit(result)

func _clear_input():
	_keys.clear()
	_fingers.clear()
	_stick_id=OFF
	compass=0.
	speed=0.
	target=-1.
	if pressing():_cancel_charge()
func _cancel_charge():
	_charge_id=OFF
	charge=0.
	_check=false
func _notification(what):
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:_clear_input()
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():_finish(false)

func pressing():
	return _charge_id!=OFF
func in_band():
	return phase=="wick" and pressing() and charge>=low and charge<=high
func remaining():
	return (1 if lit==0 and not practice else 2)-saved
func direction():
	return clampf(compass+float(_keys.has(KEY_RIGHT) or _keys.has(KEY_D))-float(_keys.has(KEY_LEFT) or _keys.has(KEY_A)),-1.,1.)
func enemy():
	# The dive is committed to a fixed point. Moving after the red foam
	# appears leaves the creature open for a brief counter from behind.
	var progress=clampf(1.-danger/approach,0.,1.)
	var z=clampf((progress-.50)*2.,0.,1.)
	var u=smoothstep(0.,1.,z)
	var dx=side*(177.-148.*u)
	var dy=sin(PI*clampf(progress*1.42,0.,1.))*66.
	if danger<0.:
		dx=side*(29.+danger*127.)
		dy=-sin(danger*PI*2.)*11.
	return Vector2(line_x+dx,441.-dy+6.*sin(elapsed*5.))
func close_enough():
	return absf(enemy().x-x)<=176.
func vulnerable():
	return phase=="duel" and respawn<=0. and danger<=approach*.40 and danger>=-.46
func can_ring():
	return vulnerable() and close_enough() and cool<=0. and suffer<=0. and dodge<=.08

func _move_to(pos):
	if phase not in ["duel","walk"]:return
	if _stick_id!=OFF:return
	var spot=post(lit)
	var next=spot.x-56.
	if phase=="walk" and (pos.distance_to(spot)<=104. or pos.distance_to(spot+Vector2.UP*112.)<41.):
		target=next
	elif pos.y>=240 and pos.y<582:
		target=clampf(pos.x,52.,next if phase=="walk" else spot.x+155.)
	elif phase=="walk":
		_say("先到亮着标记的灯下。")
func _walk(dt):
	var axis=direction()
	var center=post(lit).x
	if absf(axis)>.08:target=-1.
	if target>=0.:
		var delta=target-x
		axis=signf(delta)*minf(absf(delta)/41.+.22,1.)
		if absf(delta)<=5.:axis=0.;target=-1.;speed=0.
	var cap=315. if phase=="duel" else 286.
	speed=move_toward(speed,cap*axis,dt*(2250. if absf(axis)>.09 else 2560.))
	if dodge>0.:speed=dodge_dir*449.
	if suffer>0.:speed=0.
	var prev=x
	x+=speed*dt
	if phase=="duel":x=clampf(x,center-157.,center+157.)
	if phase=="walk":
		x=clampf(x,47.,center-56.)
		ferryman=move_toward(ferryman,x+112.,388.*dt)
		if x>=center-61.:
			x=center-56.
			_begin()
	glide=move_toward(glide,minf(1.,absf(x-prev)/(maxf(.001,dt)*178.)),7.*dt)
	if absf(x-prev)>.01:
		face=1 if x>prev else -1
		feet+=absf(x-prev)*.048
		_step_cycle+=absf(x-prev)
		if _step_cycle>=68.:
			_step_cycle-=68.
			_play("foot",-20.,.93+sin(feet)*.13)
	elif phase=="duel":face=1 if enemy().x>x else -1

func _begin():
	face=1
	saved=0
	flames=0
	charge=0.
	cool=0.
	suffer=0.
	step_cool=0.
	ferryman=post(lit).x+56.
	if choice==1:
		_enter("wick")
		_band()
	else:
		_enter("duel")
		respawn=.45
		danger=2.
		_seed()
	_play("seed",-20.)
func _band():
	# Salted cotton must be squeezed first on the second and third lamp.
	# A dry wick ignites at a higher pressure. Missing widens the next zone.
	var prep=remaining()==2
	low=(.31 if prep else [.49,.58,.64][lit])+.045*sin(day*.94+lit*3.+flames) if practice else (.31 if prep else [.47,.56,.62][lit])
	low-=minf(.09,_episode*.035)
	high=minf(.963,low+(.254 if prep else [.33,.28,.25][lit])+minf(.15,_episode*.05))
	_rise=(.62 if prep else .69+.044*lit)*(1.09 if practice else 1.)
	_pressure=0.
	_check=false
func _squeeze(id):
	if phase!="wick" or pressing():return
	_charge_id=id
	charge=0.
	_pressure=0.
	_check=false
	hint_clock=0.
	_play("hoe",-23.,1.34)
func _release(id):
	if _charge_id!=id:return
	var good=in_band()
	var m=charge
	_cancel_charge()
	if phase!="wick":return
	if good:
		saved+=1
		flames+=1
		if absf(m-(low+high)*.5)<.085:tight+=1
		_episode=0
		if remaining()<=0:
			_light()
		else:
			_play("water",-14.,1.47)
			wave=1.
			cool=.44
			_band()
			_say("棉芯干了。再压一次风箱。",1.25)
	else:
		cool=.32
		retries+=1
		_episode+=1
		_play("water",-15.,.78)
		_say("火太急，早一点松手。" if m>high else "再按久一点，等指针进亮格。",1.4)
		_band()

func _seed():
	var roll=day if practice else 0
	side=1 if (lit+saved+roll)%2==0 else -1
	line_x=clampf(x,150.,1130.)
	if line_x+side*169.>1240. or line_x+side*169.<40.:side*=-1
	approach=[1.81,1.51,1.36][lit]+minf(.76,_episode*.16)
	if practice:approach*=.87+.035*(day%3)
	danger=approach
	_strike_heard=false
	_play("water",-19.,.65+lit*.13)
func _bell():
	if phase!="duel" or dodge>.08 or suffer>0. or cool>0. or respawn>0.:return
	var hit=can_ring()
	var dx=enemy().x-x
	face=1 if dx>0 else -1
	bell=1.
	if hit:
		burst_pos=enemy()
		burst=1.
		cool=.35
		cleared+=1
		saved+=1
		_episode=0
		_play("plucked",-9.,1.07+.12*lit+.07*saved)
		if remaining()<=0:_light()
		else:
			respawn=.74
			_say("潮影散了。另一只在靠近。",.78)
	else:
		cool=.39
		_play("plucked",-21.,.625)
		_say("再靠近一点。" if not close_enough() else "先等它扑下来。",.55)
func _evade():
	if phase!="duel" or step_cool>0. or suffer>0. or dodge>0.:return
	var axis=direction()
	dodge_dir=(1 if axis>0 else -1) if absf(axis)>.1 else (-side)
	dodge=.27
	step_cool=.78
	armor=.45
	target=-1.
	wave=1.
	_play("foot",-13.,1.22)
func _attack(dt):
	if respawn>0.:
		respawn=maxf(0.,respawn-dt)
		if respawn<=0.:_seed()
		return
	danger-=dt
	if danger<approach*.40 and not _strike_heard:
		_strike_heard=true
		hint_clock=0.
		_play("seed",-13.,1.4)
	if danger<=0. and danger+dt>0.:
		if absf(x-line_x)<78. and armor<=0.:
			health-=1
			hits+=1
			suffer=.38
			_episode+=1
			_play("hoe",-11.,.54)
			if health<=0:
				_enter("recover")
				health=0
				return
			_say("被浪打湿了。避开红圈就好。",.84)
		else:
			evaded+=1
			_say("躲开了，回身摇铃！",.5)
			_play("water",-16.,1.32)
	if danger<=-.55:
		respawn=.35
		_episode=mini(6,_episode+1)
func _light():
	_enter("flare")
	shine[lit]=.01
	wave=1.
	_play("ding",-13.,[1.,1.2599,1.4983][lit])
	health=mini(3,health+1)
	_episode=0
	lit+=1
	dodge=0.
	glide=0.
	face=1
func _process(dt):
	if _closed:return
	dt=minf(.065,dt)
	elapsed+=dt
	clock+=dt
	step_cool=maxf(0.,step_cool-dt)
	hint_clock=maxf(0.,hint_clock-dt)
	dodge=maxf(0.,dodge-dt)
	cool=maxf(0.,cool-dt)
	suffer=maxf(0.,suffer-dt)
	armor=maxf(0.,armor-dt)
	bell=maxf(0.,bell-2.5*dt)
	wave=maxf(0.,wave-2.31*dt)
	burst=maxf(0.,burst-1.9*dt)
	if lit==3:
		salute+=dt
		if _replied<3 and salute>=.16+.47*_replied:
			_play("plucked",-18.,[1.,1.26,1.49][_replied])
			_replied+=1
	for j in lit:shine[j]=minf(1.,shine[j]+dt*1.9)
	match phase:
		"walk":_walk(dt)
		"duel":
			_walk(dt)
			_attack(dt)
		"wick":
			glide=move_toward(glide,0.,dt*5.)
			if pressing():
				_pressure+=dt
				charge=_pressure*_rise+.013*sin(_pressure*9.+lit)*_pressure
				if in_band() and not _check:
					_play("seed",-14.,1.75)
					_check=true
				if charge>=1.:_release(_charge_id)
		"flare":
			if clock>.92:
				if lit==3:
					score=clampi(3-int((hits+retries+1)/2),1,3)
					_enter("done")
					_clear_input()
					_play("plucked",-13.,1.498)
				else:_enter("walk")
		"recover":
			if clock>1.55:
				health=3
				_enter("duel")
				respawn=.58
				armor=.71
				_seed()
	_layer.queue_redraw()
func _go(id):
	match phase:
		"walk":target=post(lit).x-56.
		"duel":_bell()
		"wick":_squeeze(id)
func _axis(p):
	var u=(p.x-STICK.x)/80.
	compass=0. if absf(u)<.15 else clampf(u,-1.,1.)
	target=-1.
func _down(id,p):
	if _fingers.has(id):return
	_fingers[id]=""
	if EXIT.has_point(p):_fingers[id]="exit"
	elif phase=="done":
		if NEXT.has_point(p):_fingers[id]="next"
	elif p.distance_to(STICK)<125. and _stick_id==OFF and phase in ["walk","duel"]:
		_stick_id=id
		_axis(p)
	elif p.distance_to(ACTION)<92.:
		_fingers[id]="act"
		_go(id)
	elif p.distance_to(DODGE)<69. and choice==0:_evade()
	elif phase=="duel" and p.distance_to(enemy())<=86. and close_enough():_bell()
	elif phase=="wick" and p.distance_to(post(lit))<=93.:_squeeze(id)
	else:_move_to(p)
func _up(id,p,cancel=false):
	if not _fingers.has(id):return
	var action=_fingers[id]
	_fingers.erase(id)
	if id==_stick_id:
		compass=0.
		_stick_id=OFF
		speed=0.
	if cancel:
		if id==_charge_id:_cancel_charge()
		return
	if id==_charge_id:_release(id)
	if action=="exit" and EXIT.has_point(p):_finish(false)
	elif action=="next" and phase=="done" and NEXT.has_point(p):_finish(true)
func _key(e):
	var k=e.keycode
	var id=-100-int(k)
	if not e.pressed:
		_keys.erase(k)
		_release(id)
		return
	if e.echo or _keys.has(k):return
	_keys[k]=true
	keyboard=true
	if k==KEY_ESCAPE:_finish(false);return
	if k in [KEY_SPACE,KEY_E,KEY_ENTER,KEY_KP_ENTER]:
		if phase=="done":_finish(true)
		else:_go(id)
	elif k in [KEY_X,KEY_SHIFT]:_evade()
func _input(e):
	if _closed or not is_visible_in_tree():return
	if e is InputEventKey:_key(e)
	elif e is InputEventScreenTouch:
		keyboard=false
		if e.pressed and not e.canceled:_down(e.index,e.position)
		else:_up(e.index,e.position,e.canceled)
	elif e is InputEventScreenDrag:
		if e.index==_stick_id:_axis(e.position)
	elif e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:
			keyboard=false
			if e.pressed:_down(-1,e.position)
			else:_up(-1,e.position)
	elif e is InputEventMouseMotion:
		if _stick_id==-1:_axis(e.position)
	else:return
	get_viewport().set_input_as_handled()
