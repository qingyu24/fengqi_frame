extends Control
## Four perforated sleeves project the same marks onto the quay. Light, flag
## and chime carry identical information. No sound or colour is required.
signal finished(result:Dictionary)
const ART=preload("res://signal_lamps_art.gd")
const EXIT=Rect2(1088,23,154,62)
const NEXT=Rect2(900,636,293,84)
const IDLE=-2
var game
var practice=false
var guide_boat=false
var tune=[]
var beat=0
var played=0
var echo_hint=false
var phase="hang"
var fixed=[false,false,false,false]
var heat=[0.,0.,0.,0.]
var flash=[0.,0.,0.,0.]
var reject=[0.,0.,0.,0.]
var order=[2,0,3,1]
var day=1
var first=-1
var done_count=0
var misses=0
var time=0.
var walk=0.
var ring=0.
var flag=-1
var tip=""
var help_time=0.
var tip_pos=Vector2.ZERO
var idle=0.
var key=false
var drag=false
var hover=-1
var focus=0
var over=-1
var select=-1
var _origin=Vector2.ZERO
var _held=""
var _finger=IDLE
var _closed=false
var _art=ART.new()
var _scene
var _age=0.

func _ready():
	size=Vector2(1280,800)
	clip_contents=true
	mouse_filter=MOUSE_FILTER_STOP
	if is_instance_valid(game) and game.get("day")!=null:day=int(game.day)
	if practice:
		order=[[3,1,2,0],[2,3,1,0],[1,0,3,2],[0,3,1,2],[1,2,0,3],[3,2,0,1]][day%6].duplicate()
		_art.weather=day%3
	if guide_boat:
		var rng=RandomNumberGenerator.new()
		rng.seed=day*7919+31
		for i in 3+day%3:
			var next=rng.randi_range(0,3)
			if i>0 and next==tune[-1]:next=(next+1+rng.randi_range(0,2))%4
			tune.append(next)
		for i in 4:fixed[i]=true
		listen()
	var v=SubViewport.new()
	v.size=Vector2i(1280,800)
	v.disable_3d=true
	v.gui_disable_input=true
	v.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(v)
	var scene=Control.new()
	scene.size=size
	scene.draw.connect(_art.bake.bind(scene))
	v.add_child(scene)
	var background=TextureRect.new()
	background.size=size
	background.texture=v.get_texture()
	background.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(background)
	_scene=Control.new()
	_scene.size=size
	_scene.draw.connect(_art.paint.bind(_scene,self))
	_scene.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(_scene)

func socket(i):
	return ART.POSTS[i]
func grip(i):
	return Vector2(141.+180.*order.find(i),668.)
func assist():
	return idle>2.8 or misses>1

func _sound(id,volume,pitch):
	if is_instance_valid(game) and game.get("sounds")!=null:game.sounds.play(id,volume,pitch)
func _response(i):
	flag=i
	ring=1.
	flash[i]=1.
	_sound("plucked",-10.,[1.,1.2599,1.4983,2.][i])
	_sound("ding",-20.,[.667,.84,1.,1.334][i])
func listen():
	phase="watch"
	played=beat
	_age=0.
	flag=-1
	help_time=0.
	idle=0.
func answer(i):
	if phase!="echo":return
	if tune[beat]!=i:
		misses+=1
		reject[i]=1.
		echo_hint=true
		help_time=2.
		_sound("foot",-16.,.76)
		return
	if first==-1:first=i
	_response(i)
	beat+=1
	help_time=0.
	idle=0.
	echo_hint=false
	if beat==tune.size():
		phase="land"
		_age=0.
func light_hint():
	return phase=="echo" and (echo_hint or idle>5.5)
func _relay(dt):
	walk=move_toward(walk,6.7*beat/tune.size(),dt*1.92)
	if phase=="watch":
		if played<tune.size() and _age>.75+.95*(played-beat):
			_response(tune[played])
			played+=1
		elif played==tune.size() and _age>1.+.95*(played-beat):
			flag=-1
			phase="echo"
			idle=0.
			_forget()
	elif phase=="land" and walk>=6.65:phase="done"
func _process(dt):
	if _closed:return
	dt=minf(.1,dt)
	time+=dt
	_age+=dt
	idle+=dt
	help_time=maxf(0.,help_time-dt)
	ring=maxf(0.,ring-1.65*dt)
	for i in 4:
		flash[i]=maxf(0.,flash[i]-1.26*dt)
		reject[i]=maxf(0.,reject[i]-1.82*dt)
		if fixed[i]:heat[i]=minf(1.,heat[i]+2.5*dt)
	if guide_boat:_relay(dt)
	elif phase!="hang":
		walk+=dt
		if phase=="reply":
			if flag<3 and _age>.35+.57*(flag+1):_response(flag+1)
			if _age>=2.8:
				phase="done"
				_age=0.
	_scene.queue_redraw()
func _place(i):
	if phase!="hang" or select<0 or i<0:return
	if fixed[i]:
		tip="那一盏已经亮了。"
		help_time=1.4
		return
	if select!=i:
		misses+=1
		reject[i]=1.
		_sound("foot",-16.,.8)
		help_time=2.2
		tip="试试挂到「"+ART.NAMES[select]+"」的架子上。"
		return
	if first<0:first=i
	fixed[i]=true
	done_count+=1
	_response(i)
	select=-1
	help_time=0.
	if done_count==4:
		flag=-1
		phase="reply"
		_age=0.
	else:
		for j in 4:
			if not fixed[order[j]]:
				focus=j
				break
func _pick(i):
	if fixed[i] or phase!="hang":return
	help_time=0.
	select=i
	idle=0.
	_sound("seed",-19.,.85)
func _finish(ok):
	if _closed:return
	_closed=true
	set_process(false)
	set_process_input(false)
	var result={}
	if ok and phase=="done":
		result={"day":day,"quality":maxi(1,3-misses),"misses":misses,"practice":practice,"first":first,"weather":_art.weather}
		if guide_boat:result.guided=true
	finished.emit(result)

func _sleeve(p):
	for i in 4:
		if not fixed[i] and grip(i).distance_to(p)<79.:return i
	return -1
func _stand(p):
	for i in 4:
		if socket(i).distance_to(p)<87 or Rect2(socket(i)+Vector2(-59,46),Vector2(118,60)).has_point(p):return i
	return -1
func _forget(clear=true):
	_held=""
	_finger=IDLE
	if clear:select=-1
	drag=false
	hover=-1
	over=-1
func _down(id,p):
	if _finger!=IDLE:return
	key=false
	_finger=id
	_origin=p
	var i=_sleeve(p)
	if EXIT.has_point(p):_held="leave"
	elif phase=="done" and NEXT.has_point(p):_held="done"
	elif phase=="echo" and NEXT.has_point(p):_held="again"
	elif phase=="hang" and i!=-1:
		_pick(i)
		_held="sleeve"
	elif _stand(p)>=0:_held="stand"
	elif phase=="hang":select=-1
func _move(id,p):
	if _finger!=id:
		if _finger==IDLE and id==-1:hover=_sleeve(p)
		return
	if _held!="sleeve":return
	if p.distance_to(_origin)>15.:drag=true
	tip_pos=p.clamp(Vector2(50,65),Vector2(1230,733))
	over=_stand(p)
func _up(id,p):
	if _finger!=id:return
	var i=_stand(p)
	if _held=="leave" and EXIT.has_point(p):_finish(false);return
	if _held=="done" and NEXT.has_point(p):_finish(true);return
	if _held=="again" and NEXT.has_point(p):listen()
	if _held=="stand" and i>=0 and _stand(_origin)==i:
		if phase=="echo":answer(i)
		elif phase=="done":_response(i)
		elif select<0:
			tip="先取下方的灯，再挂上来。"
			help_time=2.
		else:_place(i)
	if _held=="sleeve":
		if i>=0:_place(i)
		elif drag and _sleeve(p)!=select:select=-1
	_forget(false)
func _key(k):
	if k==KEY_ESCAPE:_finish(false);return
	if _finger!=IDLE:return
	key=true
	var go=k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_E]
	if phase=="done":
		if go:_finish(true)
		elif k>=KEY_1 and k<=KEY_4:_response(k-KEY_1)
		return
	if phase=="echo":
		if k==KEY_R:listen()
		elif k>=KEY_1 and k<=KEY_4:answer(k-KEY_1)
		elif k in [KEY_LEFT,KEY_RIGHT,KEY_TAB]:focus=posmod(focus+(-1 if k==KEY_LEFT else 1),4)
		elif go:answer(focus)
		return
	if phase!="hang":return
	if k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_TAB]:
		var d=-1 if k in [KEY_LEFT,KEY_UP] else 1
		for j in 4:
			focus=posmod(focus+d,4)
			if not fixed[order[focus] if select<0 else focus]:break
	elif k==KEY_BACKSPACE:select=-1
	elif go or k>=KEY_1 and k<=KEY_4:
		if not go:focus=k-KEY_1
		if select<0:_pick(order[focus])
		else:_place(focus)
func _input(e):
	if _closed or not is_visible_in_tree():return
	if e is InputEventKey:
		if e.pressed and not e.echo:_key(e.keycode)
	elif e is InputEventScreenTouch:
		if e.canceled:
			if _finger==e.index:_forget()
		elif e.pressed:_down(e.index,e.position)
		else:_up(e.index,e.position)
	elif e is InputEventScreenDrag:_move(e.index,e.position)
	elif e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed:_down(-1,e.position)
			else:_up(-1,e.position)
	elif e is InputEventMouseMotion:_move(-1,e.position)
	else:return
	get_viewport().set_input_as_handled()
func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:_forget()
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():_finish(false)
