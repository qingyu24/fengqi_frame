extends Node
## Three rain instruments, tuned to the farm waltz. Pitches run D E F# A B.
## All synthesis uses local state. Players are owned by this node, PCM by sound.gd.
const RATE=16000
const KEYS=["rain35/copper","rain35/bamboo","rain35/china","rain35/veil","rain35/eaves"]
const PITCH=[.793700526,.890898718,1.,1.189207115,1.334839854]
const LEVEL=[-15.5,-14.,-16.5]
const DRIZZLE=3
const EAVES=4
const POLYPHONY=18
var _sounds
var _room:Array[AudioStreamPlayer]=[]
var _keys:Array[AudioStreamPlayer]=[]
var _pick=0
var _focus=0
var _wet=false
var _near=false
var _active=false
var _gain=[0.,0.]
var _duck=0.
var _attack={}
var _patch:Patch
var _loading=0

func setup(game):
	silence()
	_sounds=game.get("sounds") if is_instance_valid(game) else null
	_loading=0
	_attack.clear()
	_patch=null
	if _room.is_empty():
		for i in 2:_room.append(_new_voice())
	set_process(true)

func _new_voice()->AudioStreamPlayer:
	var player:=AudioStreamPlayer.new()
	add_child(player)
	return player

func _live()->bool:
	return _focus==0 and is_inside_tree() and is_instance_valid(_sounds) and _sounds.enabled and not _sounds.muted and preload("res://sound.gd").mixer_ready()

func set_rain(wet:bool,close:bool):
	_wet=wet
	_near=close

func tap(kind:int,pitch:int,accent:float=1.):
	if not _live() or kind<0 or kind>=3 or pitch<0 or pitch>=PITCH.size():return
	if not is_finite(accent) or accent<.001:return
	var key:String=KEYS[kind]
	# A player can strike during the first second of a cold load. In that
	# case sample only its attack, tapering off like a damped instrument.
	var clip:AudioStreamWAV=_sounds.clips.get(key)
	if not clip:
		if not _attack.has(kind):_attack[kind]=Patch.new(kind,1472).render(0)
		clip=_attack[kind]
	var v:=_voice()
	v.stream=clip
	v.pitch_scale=PITCH[pitch]
	v.volume_db=LEVEL[kind]+linear_to_db(minf(1.3,accent))
	v.play()
	_duck=1. if _wet else 0.
	_active=true

func _voice()->AudioStreamPlayer:
	for j in _keys.size():
		var i:int=(_pick+j)%_keys.size()
		if not _keys[i].playing:
			_pick=(i+1)%_keys.size()
			return _keys[i]
	if _keys.size()<POLYPHONY:
		_keys.append(_new_voice())
		return _keys.back()
	var v:=_keys[_pick]
	_pick=(_pick+1)%_keys.size()
	return v

func _process(dt:float):
	if not _live():
		if _active:_stop()
		return
	# Warm only three short resonances on a sunny day. On wet days the bed
	# fades up as soon as it is ready and the independent droplets follow.
	if _loading<(KEYS.size() if _wet else DRIZZLE):
		var key:String=KEYS[_loading]
		if not _sounds.clips.has(key):
			var deadline:=Time.get_ticks_usec()+680
			if not _patch:_patch=Patch.new(_loading)
			var wave:=_patch.render(deadline)
			if wave:_sounds.clips[key]=wave
		if _sounds.clips.has(key):
			_patch=null
			_attack.erase(_loading)
			_loading+=1
	if not _wet and _gain[0]==0. and _gain[1]==0.:return
	_duck*=exp(-dt*2.)
	# A soft bed outside. Under the eaves the diffuse hiss recedes and
	# individual splashes are closer. Keep them behind played notes.
	var smooth:=1.-exp(-dt*(3.4 if _wet else 6.))
	_fade(0,(.052 if _near else .081)*(1.-.22*_duck),smooth)
	_fade(1,(.096 if _near else .051)*(1.-.46*_duck),smooth)

func _fade(index:int,target:float,smooth:float):
	var key:String=KEYS[index+DRIZZLE]
	if not _sounds.clips.has(key):return
	var p:=_room[index]
	var level:=lerpf(_gain[index],target if _wet else 0.,smooth)
	if level<.00028 and not _wet:
		if p.playing:p.stop()
		_gain[index]=0.
		return
	_gain[index]=level
	p.volume_db=linear_to_db(maxf(.00001,level))
	if not p.playing:
		p.stream=_sounds.clips[key]
		p.play()
		_active=true

func _stop():
	for v in _keys:v.stop()
	for v in _room:v.stop()
	_active=false
	_pick=0
	_duck=0.
	_gain=[0.,0.]

func silence():
	_stop()
	_wet=false
	_near=false

func _notification(what):
	match what:
		NOTIFICATION_APPLICATION_PAUSED:_focus|=1
		NOTIFICATION_APPLICATION_FOCUS_OUT:_focus|=2
		NOTIFICATION_WM_WINDOW_FOCUS_OUT:_focus|=4
		NOTIFICATION_APPLICATION_RESUMED:_focus&=~1
		NOTIFICATION_APPLICATION_FOCUS_IN:_focus&=~2
		NOTIFICATION_WM_WINDOW_FOCUS_IN:_focus&=~4
		_:return
	if _focus!=0 and _active:_stop()

func _exit_tree():
	silence()

class Patch:
	const LENGTH=[1.065,.558,1.154,2.83,4.73]
	const HZ=[369.99442,184.99721,739.98885]
	var id:int
	var rng:=RandomNumberGenerator.new()
	var frames:int
	var cursor:=0
	var dry:=PackedFloat32Array()
	var pcm:=PackedByteArray()
	var air:=0.
	var rair:=0.
	var bass:=0.
	var rbass:=0.
	var body:=0.
	var drop:=0.
	var drop_end:=0
	var start:=0
	var volume:=0.
	var pan:=0.
	var freq:=0.
	var chirp:=0.
	var phase:=0.

	func _init(kind:int,limit:=0):
		id=kind
		rng.seed=46021+241*kind
		frames=limit if limit>0 else roundi(LENGTH[kind]*RATE)
		pcm.resize(4*frames)
		if id<DRIZZLE:dry.resize(frames)
		if id==EAVES:drop=47

	func _write(i:int,a:float,b:float):
		pcm.encode_s16(4*i,roundi(clampf(a,-.983,.983)*32767.))
		pcm.encode_s16(4*i+2,roundi(clampf(b,-.983,.983)*32767.))

	func _note(stop:int):
		var hz:float=HZ[id]
		var l:float=[1.,.945,.79][id]
		var r:float=[.79,.945,1.][id]
		for i:int in range(cursor,stop):
			var t:=float(i)/RATE
			var x:=t*TAU*hz
			var y:=0.
			match id:
				0:
					# Two slightly split modes on a spun copper vessel.
					y=(.38*sin(x)+.125*sin(1.0061*x+.23))*exp(-5.6*t)
					y+=.088*sin(2.011*x)*exp(-11.*t)+.14*sin(2.72*x)*exp(-9.6*t)
					y+=.08*sin(4.429*x)*exp(-19.*t)+.049*sin(7.066*x)*exp(-41.*t)
				1:
					# Air in a short tube, followed by the sharp wooden node.
					var bore:=x+.49*(1.-exp(-87.*t))
					y=(.48*sin(bore)+.27*sin(2.005*bore+.18))*exp(-13.*t)
					y+=.213*sin(3.02*bore)*exp(-22.*t)+.071*sin(5.07*bore)*exp(-42.*t)
					y+=.117*sin(8.31*x)*exp(-63.*t)
				2:
					# A thin rim rings on after the porcelain wall is damped.
					y=(.439*sin(x)+.065*sin(1.0029*x))*exp(-5.1*t)
					y+=.135*sin(2.614*x)*exp(-11.8*t)+.062*sin(4.87*x)*exp(-19.3*t)
					y+=.043*sin(3.013*x)*exp(-23.*t)
			if i<1400:
				var noise:=rng.randf_range(-1.,1.)
				air=lerpf(air,noise,.71)
				bass=lerpf(bass,air,.154)
				# A short bubble chirp and a tiny spray on the front of the note.
				y+=(.119*sin(TAU*(741.+6700.*t)*t)+.158*(air-bass))*exp(-65.*t)
			dry[i]=y*smoothstep(0.,.0019,t)*(1.-smoothstep(.68,1.,t/LENGTH[id]))
			# Unequal early reflections keep overlapping attacks distinct.
			var a:=l*dry[i]
			var b:=r*dry[i]
			if i>=227:a+=dry[i-227]*.169
			if i>=337:b+=dry[i-337]*.164
			if i>=617:a+=dry[i-617]*.091
			if i>=949:b+=dry[i-949]*.089
			if i>=1541:a+=dry[i-1541]*.046
			if i>=2117:b+=dry[i-2117]*.042
			var fade:=minf(1.,(frames-i-1)/530.)
			_write(i,a*fade,b*fade)

	func _drizzle(stop:int):
		for i:int in range(cursor,stop):
			# Decorrelated rain on leaves with a softer, shared low band.
			var n:=rng.randf_range(-1.,1.)
			var m:=rng.randf_range(-1.,1.)
			air=lerpf(air,n,.534)
			rair=lerpf(rair,m,.534)
			bass=lerpf(bass,air,.098)
			rbass=lerpf(rbass,rair,.098)
			body=lerpf(body,(bass+rbass)*.5,.032)
			var k:=TAU*i/frames
			var envelope:=(1.+.058*sin(k)+.061*cos(3.*k)+.032*sin(13.*k))
			envelope*=minf(1.,mini(i,frames-1-i)/22.)
			var a:=.136*air+.167*bass+.312*body
			var b:=.136*rair+.167*rbass+.312*body
			_write(i,a*envelope,b*envelope)

	func _eaves(stop:int):
		for i:int in range(cursor,stop):
			if i==drop:
				start=i
				drop_end=start+rng.randi_range(245,1120)
				drop=i+rng.randi_range(264,3060)
				freq=rng.randf_range(581.,2380.)
				chirp=rng.randf_range(.17,.83)
				volume=.029+.197*pow(rng.randf(),2.8)
				pan=rng.randf_range(-.67,.67)
				phase=0.
			if i>=drop_end:continue
			var u:=float(i-start)/(drop_end-start)
			phase+=TAU*freq*(1.+chirp*u)/RATE
			air=lerpf(air,rng.randf_range(-1.,1.),.74)
			var y:=(sin(phase)*.78+.84*air)*volume*exp(-7.*u)
			y*=minf(1.,(i-start)*.13)*minf(1.,(frames-i-1)*.03)
			_write(i,y*(1.-pan),y*(1.+pan))

	func render(deadline:int)->AudioStreamWAV:
		while cursor<frames:
			var stop:=mini(frames,cursor+128)
			if id==DRIZZLE:_drizzle(stop)
			elif id==EAVES:_eaves(stop)
			else:_note(stop)
			cursor=stop
			if deadline>0 and Time.get_ticks_usec()>=deadline:return null
		var wave:=AudioStreamWAV.new()
		wave.format=AudioStreamWAV.FORMAT_16_BITS
		wave.mix_rate=RATE
		wave.stereo=true
		wave.data=pcm
		if id>=DRIZZLE:
			wave.loop_mode=AudioStreamWAV.LOOP_FORWARD
			wave.loop_end=frames
		return wave
