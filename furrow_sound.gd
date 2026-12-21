extends RefCounted
## A wooden tap, a seed rattle, a drop and the snap of a stalk. The seventh
## note leans into the next row. Reversing the stroke makes a soft downward brush.
const CLIPS={-2:"furrow/wood",-1:"furrow/seed",0:"furrow/drop",2:"furrow/stalk"}
const SCALE=[62,64,66,69,71,74,76,78,81,83]
const START={-2:0,-1:1,0:2,2:3}
const BACK="furrow/back"
var _pair:Pair

func _channel(g)->bool:
	if not is_instance_valid(g):return false
	var sound=g.get("sounds")
	if not is_instance_valid(sound) or not sound.is_inside_tree() or not sound.enabled or sound.muted:
		if is_instance_valid(_pair):_pair.clear()
		return false
	if not is_instance_valid(_pair) or _pair.get_parent()!=sound:
		if is_instance_valid(_pair):_pair.clear()
		_pair=sound.get_node_or_null("FieldTouch")
		if not _pair:
			_pair=Pair.new()
			_pair.name="FieldTouch"
			_pair.audio=sound
			sound.add_child(_pair)
	return _pair.live()

func mark(g,mode:int,count:int,undo:bool):
	if not CLIPS.has(mode) or count<0 or count>35 or (not undo and not count):return
	if _channel(g):_pair.mark(mode,count,undo)

func finish(g,mode:int,count:int):
	if not CLIPS.has(mode) or count<=0 or count>35:return
	if _channel(g):_pair.finish(mode,count)

class Pair extends Node:
	# Two reusable slots independent of footsteps, tools and the farm waltz.
	const GAP=.088
	const FINAL=[62,69,74]
	var audio
	var players:Array[AudioStreamPlayer]=[]
	var focus:=0
	var _next:=0
	var _delay:=0.
	var _busy:=0.
	var _pending:=false
	var _mode:=0
	var _n:=0
	var _undo:=false
	var _end:=-1

	func _ready():
		for i in 2:
			var p:=AudioStreamPlayer.new()
			if not audio.voices.is_empty():p.bus=audio.voices[0].bus
			add_child(p)
			players.append(p)
		set_process(false)

	func live()->bool:
		return focus==0 and is_inside_tree() and is_instance_valid(audio) and audio.enabled and not audio.muted and preload("res://sound.gd").mixer_ready()

	func _notification(what):
		match what:
			NOTIFICATION_APPLICATION_PAUSED:focus|=1
			NOTIFICATION_APPLICATION_FOCUS_OUT:focus|=2
			NOTIFICATION_WM_WINDOW_FOCUS_OUT:focus|=4
			NOTIFICATION_APPLICATION_RESUMED:focus&=~1
			NOTIFICATION_APPLICATION_FOCUS_IN:focus&=~2
			NOTIFICATION_WM_WINDOW_FOCUS_IN:focus&=~4
			_:return
		if focus!=0:clear()

	func _exit_tree():clear()

	func clear():
		for player in players:player.stop()
		_pending=false
		_delay=0.
		_busy=0.
		_end=-1
		set_process(false)

	func mark(mode:int,n:int,undo:bool):
		# If a drag crosses five plots in one frame, only its endpoint waits.
		_pending=true
		_end=-1
		_mode=mode
		_n=n
		_undo=undo
		_busy=minf(1.,_busy+.18)
		if _delay<=0.:_play()
		set_process(true)

	func finish(mode:int,n:int):
		_pending=false
		_mode=mode
		_end=0 if n>=7 else (1 if n>1 else 2)
		# Leave space for the last real tool strike.
		_delay=.072
		set_process(true)

	func _process(dt:float):
		if not live():
			clear()
			return
		_busy=maxf(0.,_busy-dt*1.35)
		_delay=maxf(0.,_delay-dt)
		if _delay>0.:return
		if _pending or _end>=0:_play()
		elif not players[0].playing and not players[1].playing:
			_busy=0.
			set_process(false)

	func _play():
		var id:String=CLIPS[_mode]
		var level:float
		var key:int
		if _end>=0:
			key=FINAL[_end]
			level=-17. if _end==2 else -19.
			_end+=1
			if _end==3:_end=-1
			_delay=.117
		else:
			if _undo:id=BACK
			var i:=(_n-1)%7 if _n>0 else 0
			key=SCALE[i+START[_mode]] if not _undo else SCALE[i]
			level=(-19. if _undo else -17.8)-4.*_busy
			_delay=GAP
			_pending=false
		if not audio.clips.has(id):audio.clips[id]=_make(id)
		var p:=players[_next]
		_next=1-_next
		p.stream=audio.clips[id]
		p.pitch_scale=pow(2.,(key-69.)/12.)
		p.volume_db=level
		p.play()

	# Short deterministic mono samples. One per timbre per farm (under 22 KiB).
	static func _make(id:String)->AudioStreamWAV:
		const RATE=16000
		const FRAMES=2080
		var pcm:=PackedByteArray()
		pcm.resize(2*FRAMES)
		var rng:=RandomNumberGenerator.new()
		rng.seed=4265
		var air:=0.
		var earth:=0.
		for i in FRAMES:
			var t:=i/float(RATE)
			var x:=TAU*440.*t
			air+=.57*(rng.randf_range(-1.,1.)-air)
			earth+=.145*(air-earth)
			var crisp:=air-earth
			var y:=0.
			match id:
				"furrow/wood":
					y=(.324*sin(x)+.196*sin(x*.5))*exp(-32.*t)
					y+=(.108*sin(x*2.73)+.61*earth)*exp(-52.*t)
				"furrow/seed":
					var bounce:=maxf(t-.038,0.)
					y=(.24*sin(x)+.125*sin(x*3.91)+.28*crisp)*exp(-63.*t)
					if bounce>0.:
						y+=(.276*sin(TAU*441.*bounce)+.22*crisp)*exp(-51.*bounce)
				"furrow/drop":
					var slide:=x-5.15*(1.-exp(-220.*t))
					y=(.346*sin(slide)+.093*sin(2.022*slide))*exp(-28.*t)+.12*air*exp(-65.*t)
				"furrow/stalk":
					y=(.302*sin(x)+.137*sin(x*2.006)+.081*sin(x*3.012))*exp(-22.*t)
					y+=(.101*sin(x*5.04)+.32*crisp)*exp(-67.*t)
				"furrow/back":
					y=(.283*sin(x*(1.-t*2.25))+.112*air+.174*earth)*exp(-33.*t)
			y*=minf(1.,i/42.)*minf(1.,(FRAMES-i-1)/400.)
			pcm.encode_s16(2*i,clampi(roundi(31600.*y),-32767,32767))
		var wave:=AudioStreamWAV.new()
		wave.format=AudioStreamWAV.FORMAT_16_BITS
		wave.mix_rate=RATE
		wave.data=pcm
		return wave
