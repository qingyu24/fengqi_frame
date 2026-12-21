extends RefCounted
## Each cylinder has eight measures. Three pegs on the left are the broken
## chord, the rest are the melody in MIDI pitches. Zero leaves a tooth free.
const NOTES={
	# 叶舟 · 信到水上. Two quiet strokes of the oar per measure.
	0:[
		[62,69,76, 78,0,76,74,0,81],
		[61,69,73, 76,0,73,0,0,76],
		[59,66,74, 78,0,81,83,0,81],
		[55,62,71, 79,78,76,74,0,0],
		[66,69,74, 81,0,78,86,0,85],
		[59,66,74, 83,0,81,78,0,0],
		[57,64,73, 76,0,81,79,76,73],
		[62,69,78, 74,0,0,0,0,0]],
	# 赵伯 · 刨花木马. A rocking waltz with a turn on the second beat.
	1:[
		[53,65,69, 72,77,81,0,79,77],
		[57,65,72, 76,0,77,0,72,0],
		[58,65,74, 74,77,82,0,81,79],
		[60,64,70, 76,0,0,72,74,76],
		[53,65,69, 77,0,81,84,0,81],
		[58,65,74, 82,0,79,77,74,0],
		[60,67,70, 76,79,84,82,79,76],
		[53,65,69, 77,0,0,72,0,0]],
	# 许婆 · 橘子熟了. A call in the treetop, a lower answer.
	2:[
		[55,62,71, 79,0,81,83,0,81,79,0],
		[64,67,74, 76,0,74,0,0,71,74,0],
		[60,67,76, 79,81,0,83,86,0,83,0],
		[62,69,78, 81,0,79,76,74,0,0,0],
		[59,67,74, 71,74,0,76,79,0,81,83],
		[60,67,76, 84,0,0,83,79,0,76,0],
		[62,69,74, 74,76,0,79,81,0,86,81],
		[55,62,71, 79,0,0,0,74,0,0,0]],
	# 唐杏 · 第一步. Stop, make two small steps, then another.
	5:[
		[60,67,72, 76,79,0,0,76,79,0,0],
		[59,67,74, 74,0,0,76,79,0,0,0],
		[57,64,72, 81,84,0,0,81,84,0,0],
		[53,65,69, 79,77,0,76,0,0,0,0],
		[60,67,72, 76,79,0,81,84,0,83,0],
		[62,69,77, 81,0,77,0,0,74,77,0],
		[55,67,71, 79,0,76,74,0,79,0,83],
		[60,64,67, 84,0,0,0,72,0,0,0]],
	# 吴芹 · 还亮着的窗. Leave space after the long suspensions.
	8:[
		[57,64,72, 76,0,0,71,72,0,0,0],
		[53,60,69, 69,0,0,0,0,67,69,0],
		[60,67,76, 72,0,0,74,76,0,79,0],
		[55,62,71, 74,0,0,0,0,0,0,0],
		[57,64,72, 81,0,0,79,76,0,0,72],
		[53,60,69, 77,0,0,76,74,0,72,0],
		[52,64,71, 71,0,72,0,76,0,68,0],
		[57,64,72, 69,0,0,0,0,0,0,0]],
	# 程汐 · 潮水转弯. The low wheel turns, the tune runs upstream.
	11:[
		[52,59,66, 71,76,78,79,0,78],
		[50,62,69, 76,74,0,69,0,0],
		[55,62,71, 71,74,79,83,0,81],
		[57,64,73, 78,76,0,73,0,0],
		[52,59,67, 76,79,83,86,0,83],
		[57,64,73, 85,81,0,76,0,78],
		[50,62,69, 79,78,74,69,0,74],
		[52,59,67, 76,0,0,71,0,0]]
}
const TEETH={
	0:[0,1,-1,2,1,-1],1:[0,-1,1,-1,2,-1],
	2:[0,-1,1,-1,2,-1,1,-1],5:[0,-1,1,-1,0,-1,2,-1],
	8:[0,1,2,-1,-1,1,2,-1],11:[0,1,2,1,2,1]
}
const SWAY={0:.07,1:.105,2:.08,5:.16,8:.02,11:-.035}
const SHAPE=[0.,-1.35,.35,-1.2,1.,-.5,.23,-1.45]
# 12 full-speed seconds plus two seconds coasting add up to 13.25.
# Keep the last blank peg in reach without striking the first peg twice.
const TURN=13.35

var _deck:Deck
var _who:=0
var _cloth:=0
var _step:=0
var _until:=0.
var _running:=false
var _audible:=false
var _catch:=0.

func setup(parent:Node):
	if is_instance_valid(_deck):
		if _deck.get_parent()==parent:return
		hush()
		_deck.queue_free()
	_deck=Deck.new()
	parent.add_child(_deck)

func begin(who:int,cloth:int):
	hush()
	_who=who if NOTES.has(who) else 0
	_cloth=clampi(cloth,0,2)

func tick(dt:float,power:float,audible:bool):
	if not is_instance_valid(_deck):return
	dt=clampf(dt,0.,.15)
	power=clampf(power,0.,1.)
	_catch=maxf(0.,_catch-dt)
	var live:=audible and _deck.live()
	if not live and _audible:_deck.stop()
	_audible=live
	if power<=.00001:
		if _running and live:_deck.ratchet(true)
		_running=false
		_step=0
		_until=0.
		return
	_running=true
	# The flywheel keeps the tempo fairly steady until the last two seconds.
	_until-=dt*(.25+.75*power)
	if _until>0.:return
	var width:int=TEETH[_who].size()
	var beat:=_step%width
	if live:_strike(_step/width,beat,power)
	var lift:float=SWAY[_who]
	_until+=TURN/(8.*width)*(1.+(lift if beat%2==0 else -lift))
	_step=(_step+1)%(8*width)

func _strike(bar:int,beat:int,power:float):
	var keys:Array=NOTES[_who][bar]
	var note:int=keys[3+beat]
	var under:int=TEETH[_who][beat]
	var level:float=SHAPE[bar]-3.8*(1.-power)
	if note>0:
		var accent:=.6 if beat==0 else (-1.65 if beat%2 else -.45)
		_deck.tine(note,level+accent-13.)
	if under>=0 and keys[under]!=note and (bar!=7 or beat<4):
		_deck.tine(keys[under],level-18.1-(1.6 if under else 0.))
	# Embroidery picks out a small countermelody on the rim of the cylinder.
	if _cloth==0 and beat==0 and (bar==3 or bar==7):_deck.tine(keys[1]+12,level-23.)
	elif _cloth==1 and beat==3 and (bar==1 or bar==5):_deck.tine(keys[2]+12,level-22.)
	elif _cloth==2 and beat==1 and (bar==0 or bar==4):_deck.tine(keys[1]+12,level-21.)

func click():
	if _audible and is_instance_valid(_deck) and _deck.live() and _catch<=0.:
		_catch=.16
		_deck.ratchet(false)

func hush():
	if is_instance_valid(_deck):_deck.stop()
	_running=false
	_audible=false
	_step=0
	_until=0.
	_catch=0.

# Sample bank shared by all six boxes. Only three short WAVs are retained.
class Deck extends Node:
	static var high:AudioStreamWAV
	static var low:AudioStreamWAV
	static var pawl:AudioStreamWAV
	var _voices:Array[AudioStreamPlayer]=[]
	var _next:=0
	var _focus:=0
	var _winding:=0
	var _making:Sample
	var _short:AudioStreamWAV

	func _ready():
		for i in 13:
			var player:=AudioStreamPlayer.new()
			add_child(player)
			_voices.append(player)
		if not pawl:pawl=Sample.new(2).render(0)
		if not high:_short=Sample.new(0,1824).render(0)
		set_process(not low)

	func _process(_dt):
		if not _making:_making=Sample.new(0 if not high else 1)
		var clip:=_making.render(Time.get_ticks_usec()+680)
		if not clip:return
		if _making.kind==0:
			high=clip
			_short=null
		else:low=clip
		_making=null
		if low:set_process(false)

	func live()->bool:
		return _focus==0 and is_inside_tree() and preload("res://sound.gd").mixer_ready()

	func _notification(what):
		match what:
			NOTIFICATION_APPLICATION_PAUSED:_focus|=1
			NOTIFICATION_APPLICATION_FOCUS_OUT:_focus|=2
			NOTIFICATION_WM_WINDOW_FOCUS_OUT:_focus|=4
			NOTIFICATION_APPLICATION_RESUMED:_focus&=~1
			NOTIFICATION_APPLICATION_FOCUS_IN:_focus&=~2
			NOTIFICATION_WM_WINDOW_FOCUS_IN:_focus&=~4
			_:return
		if _focus!=0:stop()

	func _exit_tree():stop()

	func stop():
		for voice in _voices:voice.stop()

	func ratchet(lock:bool):
		var p:=_voices.back() as AudioStreamPlayer
		p.stream=pawl
		p.volume_db=-17. if lock else -19.
		p.pitch_scale=.66 if lock else 1.+.036*sin(_winding*1.73)
		_winding+=1
		p.play()

	func tine(midi:int,level:float):
		var bass:=midi<69 and low!=null
		var p:=_voices[_next]
		_next=(_next+1)%12
		p.stream=low if bass else (high if high else _short)
		p.pitch_scale=pow(2.,(midi-(62. if bass else 79.))/12.)
		p.volume_db=level
		p.play()

# A split steel tongue rings above the wood case. Short steel modes speak
# first. The difference between the two fundamentals carries the decay.
class Sample:
	const RATE=16000
	var kind:int
	var frames:int
	var cursor:=0
	var rng:=RandomNumberGenerator.new()
	var dry:=PackedFloat32Array()
	var pcm:=PackedByteArray()
	var air:=0.

	func _init(id:int,limit:=0):
		kind=id
		frames=limit if limit else (1760 if kind==2 else (19360 if kind==0 else 23968))
		rng.seed=4177+kind
		dry.resize(frames)
		pcm.resize(4*frames)

	func _pawl(t:float)->float:
		var y:=0.
		var s:=t-.039
		var phase:=t*TAU
		air+=.53*(rng.randf_range(-1.,1.)-air)
		y=(.18*sin(phase*628.)+.169*sin(phase*1805.)+.296*air)*exp(-167.*t)
		if s>0.:
			var x:=s*TAU
			y+=(.21*sin(x*393.)+.16*sin(x*1198.)+.127*sin(x*2399.)+.23*air)*exp(-111.*s)
		return y

	func _pluck(t:float)->float:
		var bass:=kind==1
		var x:=TAU*(293.66477 if bass else 783.99087)*t
		var ring:=.37*sin(x)+.119*sin(1.0038*x+.24)
		var y:=ring*exp(-(4.4 if bass else 5.7)*t)
		if t<.73:y+=.079*sin(2.009*x)*exp(-11.2*t)
		if t<.42:
			y+=(.089*sin(3.075*x)+.096*sin(6.241*x))*exp(-23.*t)
			if bass:y+=.077*sin(9.81*x)*exp(-33.*t)
		if t<.067:
			air+=.47*(rng.randf_range(-1.,1.)-air)
			y+=(.146*air+.112*sin(197.*TAU*t)+.068*sin(x*4.72))*exp(-92.*t)
		return y

	func render(deadline:int)->AudioStreamWAV:
		while cursor<frames:
			var i:=cursor
			var t:=i/float(RATE)
			var y:=_pawl(t) if kind==2 else _pluck(t)
			y*=minf(1.,t*930.)*minf(1.,(frames-i-1)/318.)
			dry[i]=y
			# Left and right hear slightly different reflections inside the box.
			var l:=y*(.87 if kind==0 else .98)
			var r:=y*(.98 if kind==0 else .89)
			if i>=211:l+=.144*dry[i-211]
			if i>=317:r+=.173*dry[i-317]
			if i>=655:r+=.097*dry[i-655]
			if i>=839:l+=.085*dry[i-839]
			var fade:=minf(1.,(frames-i-1)/160.)
			pcm.encode_s16(4*i,clampi(roundi(l*fade*31500.),-32767,32767))
			pcm.encode_s16(4*i+2,clampi(roundi(r*fade*31500.),-32767,32767))
			cursor+=1
			if deadline and cursor%96==0 and Time.get_ticks_usec()>=deadline:return null
		var wave:=AudioStreamWAV.new()
		wave.format=AudioStreamWAV.FORMAT_16_BITS
		wave.stereo=true
		wave.mix_rate=RATE
		wave.data=pcm
		return wave
