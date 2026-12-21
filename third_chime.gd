extends Control
## In the old score, the third bell is only struck after checking all five roofs.
signal finished(result:Dictionary)
const BAY=preload("res://third_chime_harbor.gd")
const BRONZE=preload("res://third_chime_bronze.gd")
const MUSIC=preload("res://third_chime_music.gd")
const EXIT=Rect2(1094,21,150,65)
const NEXT=Rect2(988,690,247,76)
const REPLAY=Rect2(805,690,165,76)
const BERTH=[Vector2(171,268),Vector2(362,372),Vector2(195,474),Vector2(929,301),Vector2(1080,443)]
const IDLE=-7
const REG=preload("res://river_registry.gd")
const NAMES=REG.SHIPS
const ORIGINAL=Rect2(436,21,202,65)
var debut=[]
var beat_times=[]
var preview=false
const LESSON=Rect2(884,21,191,65)
var signed=0
var supper=-1
var calls=[]
var changed=false
var lesson=""
var length_now=2
var step=0
var cursor=-1
var delay=0.
var assist=false
var last_voice=-1

func speaker(i):
	return REG.NAMES[i] if signed & (1<<i) else NAMES[i]+"号"

func _teach():
	replay=false
	_play_time=-1.
	cursor=step-1
	delay=.28
	lesson="listen"
	assist=false
	speech=0.

func _lesson_button():
	if lesson!="":
		lesson=""
		_play_time=-1.
		speech=0.
		return
	length_now=2
	step=0
	_teach()

func _demonstrate(dt):
	delay-=dt
	if delay>0.:return
	cursor+=1
	if cursor>=length_now:
		lesson="answer"
		idle=0.
		return
	var n=calls[cursor]
	_tone(n)
	since[n]=0.
	delay=.87

func _answer(i):
	if lesson!="answer":return
	idle=0.
	if calls[step]!=i:
		assist=true
		_hint("陆笙","从「"+NAMES[calls[step]]+"」接上就好。",2.)
		return
	assist=false
	speech=0.
	_tone(i)
	since[i]=0.
	step+=1
	if step==length_now:lesson="clear"

func _again():
	if lesson=="":
		_play()
		return
	if lesson=="clear":
		length_now=length_now+1 if length_now<5 else 2
		step=0
	_teach()

func guided(i):
	return lesson=="answer" and (assist or idle>=3.) and calls[step]==i

func _reply(i):
	last_voice=i
	_hint(speaker(i)+"    /    "+REG.STOPS[i],LINES[i],3.)

const LINES=[
	"头一回听见了。我们都在。",
	"等小的穿好鞋。好，齐了。",
	"芦苇滩还有人吗？我也看过了。",
	"我抬着灯呢。你们看这里。",
	"最后一根缆系好了。人也齐了。"]
var game
var choice=0
var practice=false
var phase="call"
var count=0
var first=-1
var selected=-1
var checked=[false,false,false,false,false]
var ages=[9.,9.,9.,9.,9.]
var since=[9.,9.,9.,9.,9.]
var message=""
var talker=""
var speech=0.
var clock=0.
var tension=0.
var partner=0.
var flash=0.
var struck=-1.
var twilight=0.
var idle=0.
var age=0.
var drag=false
var pointer=Vector2.ZERO
var key=false
var replay=false
var tune=[]
var played=-1
var looper=0.
var _keys=[KEY_A,KEY_S,KEY_D,KEY_F,KEY_G]
var _finger=IDLE
var _start
var _held=""
var _done=false
var _paused=false
var _tap=false
var _song=[]
var _music
var _rig
var _ink
var _sky
var _screen
var _tap_age=0.
var _flick=-1
var _marked=-1
var _play_time=-1.

func boat(i):
	return BERTH[i]
func note(i):
	return Vector2(103+i*147,690)
func grip():
	return Vector2(638,463) if choice==0 else Vector2(877,473)
func goal():
	return Vector2(692,568) if choice==0 else Vector2(877,323)

func _ready():
	size=Vector2(1280,800)
	clip_contents=true
	mouse_filter=Control.MOUSE_FILTER_STOP
	_sky=BAY.new()
	_sky.size=size
	_sky.mouse_filter=MOUSE_FILTER_IGNORE
	_sky.setup(self)
	add_child(_sky)
	_screen=SubViewportContainer.new()
	_screen.position=Vector2(364,0)
	_screen.size=Vector2(552,596)
	_screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_screen.stretch=true
	add_child(_screen)
	var port=SubViewport.new()
	port.own_world_3d=true
	port.transparent_bg=true
	port.size=Vector2i(552,596)
	port.msaa_3d=Viewport.MSAA_DISABLED if OS.has_feature("mobile") else Viewport.MSAA_2X
	_screen.add_child(port)
	port.gui_disable_input=true
	_rig=BRONZE.new()
	port.add_child(_rig)
	_rig.construct()
	_ink=Control.new()
	_ink.size=size
	_ink.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(_ink)
	_ink.draw.connect(_sky.overlay.bind(_ink))
	_music=MUSIC.new()
	add_child(_music)
	_music.start(_audio())
	if is_instance_valid(game) and game.get("story") is Dictionary:
		var data=game.story
		var choices=data.get("choices",[])
		signed=REG.labels(data.get("register",{}).get("bowls",{}),choices[15] if choices.size()>15 else 1)
		var meal=data.get("pier_supper",{})
		if int(meal.get("day",-9)) in [int(game.day),int(game.day)-1]:
			supper=int(meal.get("dish",-1))
	if practice:
		calls=[0,1,2,3,4]
		phase="done"
		checked.fill(true)
		twilight=1.
		count=5
		tune=[0,2,3,4,2,1,0]
		_song=[.35,.42,.71,.42,.33,.55,.45]
		tension=1. if choice==1 else 0.
		if is_instance_valid(game) and game.get("story") is Dictionary:
			var ledger=game.story.get("commons",{})
			var old=ledger.get("chime",{})
			var original=game.story.get("register",{}).get("drawer",{})
			calls=REG.sequence({"order":old.get("calls",old.get("notes",[]))},REG.sequence(original,calls))
			var source=old.get("notes",[])
			var timing=old.get("rhythm",[])
			if source is Array and source.size() in range(1,13):
				for k in source.size():
					debut.append(clampi(int(source[k]),0,4))
					beat_times.append(clampf(float(timing[k]),.19,1.12) if timing is Array and k<timing.size() else .43)
			old=ledger.get("melody",old)
			var score=old.get("notes",[])
			var rhythm=old.get("rhythm",[])
			if score is Array and not score.is_empty() and score.size()<=12:
				tune.clear()
				_song.clear()
				for i in score.size():
					tune.append(clampi(int(score[i]),0,4))
					_song.append(clampf(float(rhythm[i]),.19,1.12) if rhythm is Array and i<rhythm.size() else .43)
	_rig.pose(self)

func _audio():
	return game!=null and is_instance_valid(game) and game.get("sounds")!=null and game.sounds.enabled and not game.sounds.muted

func _hint(person,line,t=1.8):
	talker=person
	message=line
	speech=t

func _tone(i,live=false):
	ages[i]=0.
	if _audio():_music.chime(i)
	if live:
		changed=true
		speech=0.
		replay=false
		if _play_time<0.:
			tune.clear()
			_song.clear()
		var dt=.41 if _play_time<0. else clampf(clock-_play_time,.19,1.12)
		_play_time=clock
		tune.append(i)
		_song.append(dt)
		if tune.size()>12:
			tune.pop_front()
			_song.pop_front()

func _select(i):
	if lesson!="":_answer(i);return
	var asked=_marked==i and selected==i and phase=="call"
	_marked=-1
	if asked:
		_match(i)
		return
	_tone(i,phase=="done")
	if phase=="done":
		since[i]=0.
		return
	if phase!="call":return
	if checked[i]:
		selected=-1
		since[i]=0.
		_reply(i)
		return
	selected=i
	idle=0.
	speech=0.

func _match(i):
	if phase=="done":
		if lesson!="":_answer(i);return
		replay=false
		_tone(i)
		since[i]=0.
		_reply(i)
		return
	if phase!="call":return
	if _marked==i and selected==i:
		_hint("陆笙","轻点下方「"+NAMES[i]+"」的音管。")
		return
	if selected<0:
		if checked[i]:_select(i)
		else:
			selected=i
			_marked=i
			_hint(NAMES[i]+"号","敲响下面的同纹音管，等他们回话。")
		return
	_marked=-1
	if selected!=i:
		_hint("陆笙","再往远处找找。「"+NAMES[selected]+"」号还没回话。")
		idle=4.
		return
	_tone(i)
	since[i]=0.
	checked[i]=true
	if first<0:first=i
	selected=-1
	count+=1
	calls.append(i)
	_reply(i)
	tune.append(i)
	_song.append(.43)
	if count==5:
		phase="wait"
		age=0.

func _play(original=false):
	if phase!="done" or lesson!="" or tune.is_empty() or (original and debut.is_empty()):return
	speech=0.
	if replay and preview==original:replay=false;return
	preview=original
	replay=true
	played=-1
	looper=0.
	_play_time=-1.

func _strike():
	if phase!="pull":return
	phase="lift"
	tension=1.
	age=0.
	_tap=false
	speech=0.
	if choice==0:partner=0.

func _process(dt):
	if _done or _paused or not _rig:return
	dt=minf(dt,.1)
	clock+=dt
	age+=dt
	idle+=dt
	for i in 5:
		ages[i]+=dt
		since[i]+=dt
	speech=maxf(0.,speech-dt)
	flash=maxf(0.,flash-1.13*dt)
	if struck>=0.:
		struck+=dt
		twilight=smoothstep(.17,3.78,struck)
	if phase=="wait" and age>=.96:
		phase="pull"
		speech=0.
		age=0.
	elif phase=="pull":
		if _tap:
			_tap_age+=dt
			tension=smoothstep(0.,.53,_tap_age)
			if tension>=1.:_strike()
		elif _held!="rope":tension=move_toward(tension,0.,dt*3.)
	elif phase=="lift":
		if choice==1:partner=smoothstep(.24,1.07,age)
		if age>=(.106 if choice==0 else 1.18):
			phase="echo"
			age=0.
			struck=0.
			flash=1.
			if _audio():_music.strike()
	elif phase=="echo":
		if choice==0:tension=move_toward(tension,0.,5.4*dt)
		else:partner=move_toward(partner,0.,5.4*dt)
		if age>=4.34:
			phase="done"
			age=0.
	elif phase=="done" and lesson=="listen":_demonstrate(dt)
	elif phase=="done" and replay:
		looper-=dt
		if looper<=0.:
			played+=1
			var score=debut if preview else tune
			var rhythm=beat_times if preview else _song
			if played>=score.size():replay=false
			else:
				var n=score[played]
				_tone(n)
				since[n]=0.
				looper=.8 if played>=rhythm.size()-1 else rhythm[played+1]
	_rig.pose(self)
	_sky.queue_redraw()
	_ink.queue_redraw()

func _finish(ok):
	if _done:return
	_done=true
	set_process_input(false)
	set_process(false)
	_music.silence()
	var r={}
	if ok and phase=="done":
		r={"choice":choice,"day":int(game.day) if is_instance_valid(game) else 1,"practice":practice,"first":first,"changed":changed,"calls":calls.duplicate(),"notes":tune.duplicate(),"rhythm":_song.duplicate()}
	finished.emit(r)

func _release(clear=true):
	_held=""
	_finger=IDLE
	drag=false
	_flick=-1
	if clear:
		selected=-1
		_marked=-1
		_tap=false
		if phase=="pull":tension=0.

func _over_note(p):
	for i in 5:
		if absf(p.x-note(i).x)<70. and absf(p.y-note(i).y)<85.:return i
	return -1
func _over_boat(p):
	for i in 5:
		if p.distance_to(boat(i))<68. or Rect2(boat(i)+Vector2(-75,0),Vector2(150,108)).has_point(p):return i
	return -1

func _down(id,p):
	if _finger!=IDLE:return
	key=false
	_finger=id
	_start=p
	pointer=p
	if EXIT.has_point(p):_held="exit";return
	var i=_over_note(p)
	if phase=="done":
		if lesson=="" and not debut.is_empty() and ORIGINAL.has_point(p):_held="original";return
		if LESSON.has_point(p):_held="lesson";return
		if NEXT.has_point(p):_held="end";return
		if REPLAY.has_point(p):_held="replay";return
	if phase=="pull":
		if not _tap and p.distance_to(grip())<79.:
			_held="rope"
			speech=0.
		return
	if phase!="done" and phase!="call":return
	if i>=0:
		_held="note"
		_flick=i
		_select(i)
	elif lesson=="" and _over_boat(p)>=0:_held="boat"
	else:selected=-1

func _move(id,p):
	if _finger!=id:return
	pointer=p
	drag=drag or pointer.distance_to(_start)>14.
	if _held=="rope" and phase=="pull":
		var delta=goal()-grip()
		tension=clampf((p-_start).dot(delta)/delta.length_squared(),0.,1.)
	elif _held=="note" and phase=="done" and lesson=="":
		var n=_over_note(p)
		if n>=0 and n!=_flick:_select(n)
		_flick=n

func _up(id,p):
	if id!=_finger:return
	_move(id,p)
	var i=_over_boat(p)
	match _held:
		"exit":
			if EXIT.has_point(p):_finish(false)
		"end":
			if NEXT.has_point(p):_finish(true)
		"original":
			if ORIGINAL.has_point(p):_play(true)
		"lesson":
			if LESSON.has_point(p):_lesson_button()
		"replay":
			if REPLAY.has_point(p):_again()
		"rope":
			if tension>=.66:_strike()
			elif not drag and p.distance_to(grip())<79.:_tap=true;_tap_age=0.
			else:_hint("陆笙","握稳绳结，拉过亮圈再松开。")
		"note":
			if phase=="call" and i>=0 and _flick==selected:_match(i)
		"boat":
			if i>=0 and i==_over_boat(_start):_match(i)
	_release(false)

func _key(k):
	if k==KEY_ESCAPE and lesson!="":_lesson_button();return
	if k==KEY_ESCAPE:_finish(false);return
	if _finger!=IDLE:return
	key=true
	var ok=k in [KEY_ENTER,KEY_SPACE,KEY_E,KEY_KP_ENTER]
	var i=_keys.find(k)
	if k>=KEY_1 and k<=KEY_5:i=k-KEY_1
	if phase=="call":
		if ok and selected>=0:_marked=-1;_match(selected)
		elif i>=0:
			if i==selected:_marked=-1;_match(i)
			else:_select(i)
	elif phase=="pull" and ok:
		if not _tap:_tap=true;_tap_age=0.
	elif phase=="done":
		if i>=0:_select(i)
		elif k==KEY_R:_again()
		elif k==KEY_O:_play(true)
		elif k==KEY_T:_lesson_button()
		elif ok:_finish(true)

func _input(e):
	if _done or not is_visible_in_tree():return
	if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if not e.echo:_key(KEY_ESCAPE)
		return
	if not (e is InputEventKey or e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouseButton or e is InputEventMouseMotion):return
	get_viewport().set_input_as_handled()
	if _paused:
		if (e is InputEventKey or e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:_paused=false
		return
	if e is InputEventKey:
		if e.pressed and not e.echo:_key(e.keycode)
		return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
	var id=e.index if e is InputEventScreenTouch or e is InputEventScreenDrag else -1
	var p=get_global_transform_with_canvas().affine_inverse()*e.position
	if e is InputEventMouseMotion or e is InputEventScreenDrag:_move(id,p)
	elif e.canceled:
		if id==_finger:_release()
	elif e.pressed:_down(id,p)
	else:_up(id,p)

func _notification(what):
	if _done or not is_node_ready():return
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		_release()
		_music.silence()
		_paused=what==NOTIFICATION_APPLICATION_PAUSED
		_ink.queue_redraw()
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST:_key(KEY_ESCAPE)

