extends RefCounted
## Bakery sounds belong to the world, not to a 3D camera hovering over the town.
## The listener is at the player's feet. Rotating the camera changes left/right.

var _room:Street
var _near_window:=false
var _basket:=Vector2.ZERO
var _right:=Vector2.RIGHT

func _pan(delta:Vector2)->float:
	return clampf(-delta.dot(_right)/sqrt(4.+delta.length_squared()),-1.,1.)

func setup(g):
	if is_instance_valid(_room):
		if _room.get_parent()==g:return
		_room.stop()
		_room.queue_free()
	_room=Street.new()
	_room.audio=g.sounds
	g.add_child(_room)

func tick(g,dt:float,mode:String,relative:Vector2):
	if not is_instance_valid(_room):return
	if not _room.live():
		_room.stop()
		return
	_near_window=relative.length_squared()<=196.
	if not _near_window:
		_room.away()
		return
	_right=Vector2.RIGHT
	if is_instance_valid(g.get("cam")) and g.cam.is_inside_tree():
		var right:Vector3=g.cam.global_basis.x
		_right=Vector2(right.x,right.z)
	# The bread basket hangs a little to the left of the door.
	_basket=relative-Vector2(-1.26,.4)
	if mode not in ["skillet","ready"]:
		_room.away()
		return
	_room.listen(minf(dt,.15),mode,relative.length(),_pan(relative))

func effect(_g,id:String):
	if is_instance_valid(_room) and id in ["bell","door","paper","stove"]:
		if id=="paper" and _near_window:
			_room.hand(id,_pan(_basket),-15.*smoothstep(1.8,11.,_basket.length()))
		else:_room.hand(id)

func hush():
	_near_window=false
	if is_instance_valid(_room):_room.stop()

class Street extends Node:
	const KEYS=["bell","stove","door","paper"]
	const PREFIX="oven40/"
	const FX={"door":-14.,"paper":-12.,"stove":-13.5,"bell":-15.}
	var audio
	var voices:Array[AudioStreamPlayer2D]=[]
	var rng:=RandomNumberGenerator.new()
	var focus:=0
	var mode:=""
	var ring:=0.
	var move:=0.
	var _warm:=0
	var _patch:Patch
	var _active:=false
	var _bell_gap:=0.
	var _work_gap:=0.

	func _ready():
		rng.seed=4048
		# One distant chime, one close sound and a separate interaction slot.
		for i in 3:
			var voice:=AudioStreamPlayer2D.new()
			voice.max_distance=8192.
			voice.attenuation=0.
			voice.panning_strength=2.1
			add_child(voice)
			voices.append(voice)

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
		if focus!=0:stop()

	func _exit_tree():stop()

	func away():
		if mode=="":return
		voices[0].stop()
		voices[1].stop()
		mode=""

	func stop():
		away()
		if _active:voices[2].stop()
		_active=false

	func _process(dt):
		_bell_gap=maxf(0.,_bell_gap-dt)
		_work_gap=maxf(0.,_work_gap-dt)
		if not _active and _warm>=KEYS.size():return
		if not live():
			if _active:stop()
			return
		if _warm>=KEYS.size():
			if mode=="" and not voices[2].playing:_active=false
			return
		var id:String=KEYS[_warm]
		if not audio.clips.has(PREFIX+id):
			if not _patch:_patch=Patch.new(id)
			var clip:=_patch.render(Time.get_ticks_usec()+670)
			if not clip:return
			audio.clips[PREFIX+id]=clip
		_patch=null
		_warm+=1

	func _place(i:int,pan:float,db:float):
		var view:=get_viewport()
		var rect:=view.get_visible_rect()
		voices[i].global_position=view.canvas_transform.affine_inverse()*(rect.position+rect.size*Vector2(.5+.32*pan,.5))
		voices[i].volume_db=db+4.-1.7*pan*pan

	func _play(i:int,id:String,pitch:float):
		voices[i].stream=audio.clips[PREFIX+id]
		voices[i].pitch_scale=pitch
		voices[i].play()
		_active=true

	func hand(id:String,pan:=0.,attenuation:=0.):
		if not live():return
		_place(2,pan,FX[id]+attenuation)
		if not audio.clips.has(PREFIX+id):
			# Input on the very first frame still gets the attack of the gesture.
			voices[2].stream=Patch.new(id,1440).render(0)
			voices[2].pitch_scale=1.
			voices[2].play()
			_active=true
		else:_play(2,id,rng.randf_range(.98,1.02))

	func listen(dt:float,next:String,dist:float,pan:float):
		if mode!=next:
			away()
			mode=next
			ring=.12 if dist>=5. else 4.5
			move=.09
		# The bell carries across the bridge. Paper and the pan are only
		# audible near the open window. Reposition even during the decay.
		ring-=dt
		if ring<=0. and _bell_gap<=0. and dist<12. and audio.clips.has(PREFIX+"bell"):
			_play(0,"bell",1. if mode=="ready" else 1.12246)
			ring=rng.randf_range(14.,19.)
			_bell_gap=4.
		if voices[0].playing:
			_place(0,pan,-16.+linear_to_db(maxf(.0001,1.-smoothstep(1.,14.,dist))))
		if dist<6.7:move-=dt
		var pan_hot:=mode=="skillet"
		var id:="stove" if pan_hot else "paper"
		if move<=0. and _work_gap<=0. and dist<6.7 and audio.clips.has(PREFIX+id):
			_play(1,id,rng.randf_range(.92,1.06))
			_work_gap=1.75
			move=rng.randf_range(4.2,5.6) if pan_hot else rng.randf_range(6.5,9.5)
		if voices[1].playing:
			_place(1,pan,-14.+linear_to_db(maxf(.0001,1.-smoothstep(1.4,9.8 if pan_hot else 7.,dist))))

# Modal resonances of a hanging bell, a spring latch and a shallow iron pan.
# Filtered noise bursts give the spatula its scrape and the paper its folds.
class Patch:
	const HZ=16000
	const SPAN={"door":.81,"bell":1.46,"stove":1.31,"paper":.68}
	var name:String
	var _random:=RandomNumberGenerator.new()
	var _pcm:=PackedByteArray()
	var _pos:=0
	var _size:int
	var _low:=0.
	var _mid:=0.
	var _crackle:=0.
	var _body:=0.
	var _air:=0.

	func _init(id:String,n:=0):
		name=id
		_random.seed=149
		_size=n if n>0 else int(SPAN[id]*HZ)
		_pcm.resize(2*_size)

	func _bell(t:float)->float:
		if t<=0. or t>1.45:return 0.
		var x:=t*TAU
		var hum:=(.13*sin(x*293.66)+.205*sin(x*587.33)+.053*sin(x*591.3))*exp(-3.85*t)
		var rim:=(.09*sin(x*706.4)+.095*sin(x*876.5)+.097*sin(x*1176.4))*exp(-7.8*t)
		var shine:=(.091*sin(x*1592.)+.102*sin(x*2474.7)+.079*sin(x*3499.))*exp(-21.*t)
		return minf(1.,t*730.)*(hum+rim+shine)

	func _latch(t:float)->float:
		if t<=0.:return 0.
		var x:=t*TAU
		var spring:=(.18*sin(x*880.)+.068*sin(x*886.)+.095*sin(x*1756.))*exp(-6.4*t)
		var brass:=(.12*sin(x*2135.)+.088*sin(x*3183.)+.09*sin(x*4290.))*exp(-18.*t)
		return minf(1.,t*900.)*(spring+brass)

	func _tap(t:float)->float:
		if t<=0. or t>.36:return 0.
		var x:=t*TAU
		var base:=(.176*sin(x*218.)+.154*sin(x*479.)+.12*sin(x*725.7))*exp(-43.*t)
		var ring:=(.127*sin(x*1143.)+.109*sin(x*1713.)+.098*sin(x*2738.1)+.087*sin(x*4631.))*exp(-24.*t)
		return minf(1.,t*1910.)*(base+ring)

	func _noise(t:float,pan:bool)->float:
		var n:=_random.randf_range(-1.,1.)
		_low+=.113*(n-_low)
		_mid+=.58*(n-_mid)
		_air+=.039*(n-_air)
		var crisp:=_mid-_low
		if _random.randf()<(.017 if pan else .014):_crackle=_random.randf_range(.15,1.)
		_crackle*=.916 if pan else .972
		if pan:
			var scrape:=smoothstep(.027,.087,t)*(1.-smoothstep(.114,.227,t))
			var fizz:=smoothstep(.31,.53,t)*(1.-smoothstep(.69,1.31,t))
			var knock:=maxf(0.,1.-t*54.)+.6*maxf(0.,1.-absf(t-.182)*55.)+.64*maxf(0.,1.-absf(t-.431)*49.)
			return .34*knock*n+(.231*scrape+.064*fizz+.74*_crackle*fizz)*crisp+.066*_mid*fizz
		var bend:=smoothstep(0.,.059,t)*(1.-smoothstep(.062,.215,t))
		var fold:=smoothstep(.125,.252,t)*(1.-smoothstep(.26,.46,t))
		var pinch:=smoothstep(.415,.493,t)*(1.-smoothstep(.51,.68,t))
		var wave:=.63+.37*cos(t*125.+1.1*sin(t*71.))
		var y:=(.097*crisp+.186*(_low-_air)+.46*_crackle*_mid)*wave*(bend+.85*fold+.74*pinch)
		_body+=.27*(y-_body)
		return y+1.67*_body

	func render(deadline:int)->AudioStreamWAV:
		while _pos<_size:
			var t:=_pos/float(HZ)
			var y:=0.
			match name:
				"bell":
					var hit:=maxf(0.,1.-t*57.)+.47*maxf(0.,1.-absf(t-.318)*66.)
					y=_bell(t)+.56*_bell((t-.318)*1.4983)+hit*.115*_random.randf_range(-1.,1.)
				"door":
					var clack:=0.
					if t<.258:
						var knock:=maxf(0.,1.-t*18.)+.53*maxf(0.,1.-absf(t-.156)*22.)
						clack=(.19*sin(t*TAU*194.)+.13*sin(t*TAU*233.)+.134*_random.randf_range(-1.,1.))*knock
					y=clack+_latch(t-.042)+.42*_latch((t-.185)*.965)
				"stove":
					y=.87*_tap(t)+.65*_tap((t-.182)*1.12)+.96*_tap((t-.431)*.89)+_noise(t,true)
				"paper":
					y=_noise(t,false)
			y*=minf(1.,_pos/10.)*minf(1.,(_size-_pos)/290.)
			_pcm.encode_s16(_pos*2,clampi(roundi(y*31999.),-32767,32767))
			_pos+=1
			if deadline and _pos%128==0 and Time.get_ticks_usec()>=deadline:return null
		var wav:=AudioStreamWAV.new()
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate=HZ
		wav.data=_pcm
		return wav
