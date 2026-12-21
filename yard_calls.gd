extends RefCounted
## Small, dry calls for the yard. One syllable per breath, repeated at
## different strengths, pitches and intervals. A pet gets a softer answer.

const RATE=12000
const PREFIX="yard/"
const IDS=["bun","red","chick","drake","bun_soft","red_soft","chick_soft","drake_soft","whistle","scatter","peck","egg"]
const SPAN=[.127,.105,.152,.214,.247,.162,.127,.137,.226,.606,.156,.36]
const TONES=[
# F0 on attack, crest, release, first and second vocal resonances in Hz
	[344.,527.,194.,899.,1705.],
	[416.,657.,240.,1065.,1894.],
	[1069.,1474.,1234.,1510.,2930.],
	[182.,279.,148.,1102.,1686.],
	[308.,377.,238.,586.,1220.],
	[356.,469.,312.,791.,1577.],
	[1066.,1444.,958.,1460.,2735.],
	[188.,256.,167.,1074.,1534.],
	[782.,1011.,936.,1100.,2360.]
]
# Strike time, pitch ratio and relative level for each breath. The second hen
# tends to interrupt herself. The drake takes a quiet last breath.
const SONG=[
	[[0.,1.,0.],[.198,.91,-1.]],
	[[0.,.94,-2.],[.154,1.04,0.],[.324,.96,-4.]],
	[[0.,.98,-1.5],[.19,1.07,0.]],
	[[0.,1.,0.],[.28,.88,-3.]],
	[[0.,1.,0.],[.326,.92,-5.]],
	[[0.,.95,-2.],[.206,1.08,0.]],
	[[0.,.91,-2.],[.153,1.06,0.],[.346,1.13,-3.]],
	[[0.,1.04,0.],[.19,.96,-1.],[.375,.88,-4.]]
]
const LEVEL=[-14.,-15.,-18.,-13.,-15.,-15.,-18.,-14.,-19.,-13.,-17.,-14.]

const CUES={"greet":0,"pet":4,"whistle":8,"scatter":9,"peck":10,"egg":11}
var _yard:Yard

func hush():
	if is_instance_valid(_yard):_yard.stop()

func play(g,bird:int,what:String):
	if not CUES.has(what) or bird<0 or bird>3 or not is_instance_valid(g):return
	var sound=g.get("sounds")
	if not is_instance_valid(sound) or not sound.is_inside_tree() or sound.muted or not sound.enabled:
		hush()
		return
	if not is_instance_valid(_yard) or _yard.get_parent()!=sound:
		hush()
		_yard=sound.get_node_or_null("YardCalls")
		if not _yard:
			_yard=Yard.new()
			_yard.name="YardCalls"
			_yard.audio=sound
			sound.add_child(_yard)
	_yard.trigger(CUES[what],bird)

class Yard extends Node:
	# Let a bird answer over the sound of grain. All four share a peck track
	# so a flock arriving together doesn't generate a stack of identical hits.
	const VARIATION=[.23,-.91,.66,-.31,.92,-.58,.09]
	const TUNE=[.97,1.04,1.11,.89]
	var audio
	var players:Array[AudioStreamPlayer]=[]
	var _focus:=0
	var _turn:=0
	var _bird:=-1
	var _beat:=0
	var _elapsed:=0.
	var _speed:=1.
	var _pitch:=1.
	var _gap:=0.
	var _pet:=false
	var _whistle:=0.
	var _hand:=0.
	var _priority:=0
	var _peck:=0.

	func _ready():
		for i in 3:
			var player:=AudioStreamPlayer.new()
			if not audio.voices.is_empty():player.bus=audio.voices[0].bus
			add_child(player)
			players.append(player)
		set_process(false)

	func _live()->bool:
		return _focus==0 and is_inside_tree() and is_instance_valid(audio) and audio.enabled and not audio.muted and preload("res://sound.gd").mixer_ready()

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
		for player in players:player.stop()
		_bird=-1
		_gap=0.
		_hand=0.
		_peck=0.
		_whistle=0.
		set_process(false)

	func _emit(slot:int,id:int,tune:float,level:float):
		var key:String=PREFIX+IDS[id]
		if not audio.clips.has(key):audio.clips[key]=Voice.make(id)
		var p:=players[slot]
		p.stream=audio.clips[key]
		p.volume_db=LEVEL[id]+level
		p.pitch_scale=tune
		p.play()

	func trigger(id:int,bird:int):
		if not _live():
			stop()
			return
		var v:float=VARIATION[_turn]
		if id<8:
			if _gap>0. and (id==0 or _pet):return
			_pet=id==4
			_bird=id+bird
			_beat=0
			_elapsed=-_whistle
			_gap=_whistle+.43
			_speed=1.+.057*v
			_pitch=1.-.043*v
			_sing()
		elif id==10:
			if _peck>0.:return
			_peck=.17
			_emit(2,id,TUNE[bird]*(1.+.094*v),v-.9)
		else:
			if _hand>0. and id<=_priority:return
			_priority=id
			_hand=.21
			if id==8:
				_bird=-1
				_gap=0.
				_whistle=.27
				_emit(1,id,1.+.025*v+.033*(bird-1.5),v*.6)
			else:_emit(1,id,1.+.074*v,v*.7)
		_turn=(_turn+1)%VARIATION.size()
		set_process(true)

	func _sing():
		if _bird<0:return
		var beat:Array=SONG[_bird][_beat]
		var due:float=beat[0]*_speed
		if _elapsed<due:return
		_elapsed=minf(_elapsed,due+.016)
		_emit(0,_bird,_pitch*beat[1],beat[2])
		_beat+=1
		if _beat>=SONG[_bird].size():_bird=-1

	func _process(dt):
		if not _live():
			stop()
			return
		_elapsed+=dt
		_whistle=maxf(0.,_whistle-dt)
		_gap=maxf(0.,_gap-dt)
		_hand=maxf(0.,_hand-dt)
		_peck=maxf(0.,_peck-dt)
		_sing()
		if _bird>=0 or _gap+_whistle+_hand+_peck>0.:return
		for player in players:
			if player.playing:return
		set_process(false)

class Voice:
	static func make(id:int)->AudioStreamWAV:
		var rng:=RandomNumberGenerator.new()
		rng.seed=3773+id
		var n:=roundi(RATE*float(SPAN[id]))
		var pcm:=PackedByteArray()
		pcm.resize(n*2)
		var low:=0.
		var hiss:=0.
		var deep:=0.
		var phase:=0.
		if id<9:
			var duck:=id==3 or id==7
			var cluck:=id==0 or id==1
			var peep:=id==2 or id==6
			var whistle:=id==8
			var glide:float=.215 if duck else (.135 if cluck else .39)
			var rough:=.492 if duck else (.19 if cluck else .131)
			var a:float=TONES[id][0]
			var b:float=TONES[id][1]
			var c:float=TONES[id][2]
			var f1:=1.785*cos(TAU*float(TONES[id][3])/RATE)
			var f2:=1.694*cos(TAU*float(TONES[id][4])/RATE)
			var p1:=0.
			var p2:=0.
			var prev:=0.
			var q1:=0.
			var q2:=0.
			for i in n:
				var k:=i/float(n-1)
				var t:=i/float(RATE)
				hiss+=.66*(rng.randf_range(-1.,1.)-hiss)
				low+=.098*(hiss-low)
				deep+=.047*(low-deep)
				var breath:=hiss-low
				var hz:=a+(b-a)*smoothstep(0.,glide,k)+(c-b)*smoothstep(glide,.97,k)
				var y:float
				if peep or whistle:
					var air:=.081 if peep else .105
					phase+=TAU*hz/RATE*(1.+.046*low+.014*sin(68.*t))
					y=(.22*sin(phase)+.044*sin(phase*2.+.92*sin(37.*t)) if peep else .264*sin(phase))+air*breath
					y*=(.78+.21*sin(108.*t) if peep else .92+.074*sin(52.*t))*smoothstep(0.,.16,k)*(1.-smoothstep(.54,1.,k))
				else:
					# A turbulent reed excites two damped resonances in the beak.
					phase+=TAU*hz/RATE*(1.+rough*(low+.17*sin(161.*t)))
					var pulse:=maxf(0.,cos(phase))
					var pulse4:=pulse*pulse*pulse*pulse
					var reed:=pulse4*pulse4
					if duck:reed*=reed*reed
					var buzz:=reed-prev
					prev=reed
					if duck:buzz+=.031*sin(.5*phase)+.062*sin(phase*4.+low)
					var drive:=(buzz+.093*breath)*(.93+deep+.14*sin(130.*t))
					var v:=f1*p1-.79656*p2+drive
					var w:=f2*q1-.71741*q2+drive
					p2=p1
					p1=v
					q2=q1
					q1=w
					if duck:y=.143*v+.227*w+.031*breath
					else:y=.176*v+.104*w+.147*sin(phase)+.061*breath
					if cluck:
						var start:=exp(-153.*t)
						y+=start*(.47*hiss+.28*sin(phase*.67))
						y*=smoothstep(0.,.033,k)*(1.-smoothstep(.143,.854,k))
					else:
						if not duck:y*=.83+.273*cos(129.*t+sin(44.*t))
						y*=smoothstep(0.,.143,k)*(1.-smoothstep(.5,1.,k))
				pcm.encode_s16(i*2,roundi(clampf(y,-.97,.97)*32767.))
		else:
			var scatter:=id==9
			var peck:=id==10
			var tick:=0.
			var freq:=0.
			var gain:=0.
			for i in n:
				var t:=float(i)/RATE
				hiss+=.66*(rng.randf_range(-1.,1.)-hiss)
				low+=.24*(hiss-low)
				deep+=.069*(low-deep)
				var crisp:=hiss-low
				var y:=0.
				if scatter:
					var fling:=smoothstep(0.,.068,t)*(1.-smoothstep(.071,.211,t))
					y=(.27*low+.095*crisp)*fling
					# First the hand moves, then the last grains hit the ground.
					var land:=smoothstep(.315,.397,t)*(1.-smoothstep(.518,.58,t))
					y+=(.135*low+.063*crisp)*land
					if rng.randf()<.024*land:
						tick=rng.randf_range(.084,.287)
						phase=0.
						freq=TAU*rng.randf_range(491.,1884.)/RATE
					phase+=freq
					y+=tick*(sin(phase)+.71*crisp)
					tick*=.956
				elif peck:
					var h:=maxf(0.,t-.008)
					var j:=maxf(0.,t-.066)
					var thump:=.36*sin(TAU*173.*h)+.203*sin(TAU*317.*h)+.146*sin(TAU*848.*h)
					var crunch:=.157*sin(TAU*496.*j)+.18*hiss
					y=(.094*crisp+.134*low)*exp(-18.*t)
					y+=minf(1.,h*803.)*(thump+.23*hiss+.21*low)*exp(-53.*h)
					y+=minf(1.,j*1840.)*crunch*exp(-99.*j)
				else:
					var straw:=smoothstep(0.,.057,t)*(1.-smoothstep(.08,.2,t))
					straw+=.7*smoothstep(.15,.197,t)*(1.-smoothstep(.212,.34,t))
					if rng.randf()<.015:gain=rng.randf_range(.26,1.)
					gain*=.983
					y=straw*(.063*crisp+.196*low+.24*deep+.25*gain*hiss)
					var h:=maxf(0.,t-.184)
					var j:=maxf(0.,t-.254)
					var palm:=.279*sin(TAU*238.*h)+.168*sin(TAU*583.*h)
					var shell:=.174*sin(TAU*956.*h)+.093*sin(TAU*1423.*h)
					y+=minf(1.,h*820.)*(palm*exp(-53.*h)+shell*exp(-39.*h))
					y+=.163*sin(TAU*933.*j)*exp(-55.*j)
				y*=minf(1.,i/19.)*minf(1.,(n-i-1)/97.)
				pcm.encode_s16(i*2,roundi(clampf(y,-.97,.97)*32767.))
		var wave:=AudioStreamWAV.new()
		wave.mix_rate=RATE
		wave.format=AudioStreamWAV.FORMAT_16_BITS
		wave.data=pcm
		return wave
