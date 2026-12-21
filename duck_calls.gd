extends Node

# One shared PCM bank. Panning follows the screen, independent of the working
# camera's zoom. Two short calls can overlap a reunion and its optional score.
const RATE=16000
const PREFIX="reedbank/"
const BANK=["lost","low","high","low_whistle","high_whistle","whistle","answer","mother","paddle","reunion","cadence"]
const SIGNALS=["low","high","low_whistle","high_whistle"]
# Mix gain in dB, minimum gap, fractional change of pitch.
const CUES={
	"low":[-14.,.14,0.],"high":[-15.,.14,0.],
	"low_whistle":[-13.,.14,0.],"high_whistle":[-14.,.14,0.],
	"lost":[-18.,1.6,.041],"whistle":[-14.,.49,.016],
	"answer":[-15.,.51,.054],"mother":[-13.,.94,.043],
	"paddle":[-13.,.31,.11],"reunion":[-15.,2.3,0.]
}
var _audio
var _voices:Array[AudioStreamPlayer2D]=[]
var _cooldown={}
var _elapsed=0.
var _focus=0
var _speaking=false
var _turn=0
var _slot=0
var _whistle_end:=0.
var _reply:=Vector2.ZERO
var _patch:Patch
var _score:Patch
var _score_db=0.

func build(g):
	silence()
	_audio=g.get("sounds") if is_instance_valid(g) else null
	if _voices.is_empty():
		for i in 4:
			var v:=AudioStreamPlayer2D.new()
			v.attenuation=0.
			v.max_distance=8192.
			v.panning_strength=2.4
			add_child(v)
			_voices.append(v)
	_slot=0
	_patch=null
	set_process(true)

func _live()->bool:
	return _focus==0 and is_inside_tree() and is_instance_valid(_audio) and _audio.enabled and not _audio.muted and preload("res://sound.gd").mixer_ready()

func silence():
	for voice in _voices:voice.stop()
	_speaking=false
	_whistle_end=0.
	_reply=Vector2.ZERO
	_score=null
	_cooldown.clear()

func _notification(what):
	match what:
		NOTIFICATION_APPLICATION_PAUSED:_focus|=1
		NOTIFICATION_APPLICATION_FOCUS_OUT:_focus|=2
		NOTIFICATION_WM_WINDOW_FOCUS_OUT:_focus|=4
		NOTIFICATION_APPLICATION_RESUMED:_focus&=~1
		NOTIFICATION_APPLICATION_FOCUS_IN:_focus&=~2
		NOTIFICATION_WM_WINDOW_FOCUS_IN:_focus&=~4
		_:return
	if _focus!=0 and _speaking:silence()

func _exit_tree():
	silence()

func _process(dt):
	_elapsed+=dt
	if not _live():
		if _speaking:silence()
		return
	if _reply.y>0. and _elapsed>=_whistle_end:
		var reply:=_reply
		_reply=Vector2.ZERO
		play("answer",reply.x,reply.y)
	if _speaking and not _audio.music:
		_score=null
		if _voices[3].playing:_voices[3].stop()
	if _score:
		# A save can reopen directly on the family. Let the instrumental
		# response follow their first call instead of blocking that frame.
		var wave:=_score.render(Time.get_ticks_usec()+1900)
		if wave:
			_audio.clips[PREFIX+"cadence"]=wave
			_score=null
			_emit(_voices[3],"cadence",0.,_score_db,1.)
		return
	# Keep cold synthesis off the frame that creates the 3D actors.
	while _slot<BANK.size():
		var id:String=BANK[_slot]
		if _audio.clips.has(PREFIX+id):
			_patch=null
			_slot+=1
			continue
		var deadline:=Time.get_ticks_usec()+700
		if not _patch:_patch=Patch.new(id)
		var clip:=_patch.render(deadline)
		if clip:_audio.clips[PREFIX+id]=clip
		return

func _emit(v:AudioStreamPlayer2D,id:String,pan:float,gain:float,pitch:float):
	if not _audio.clips.has(PREFIX+id):
		var patch:=_patch if _patch and _patch.name==id else Patch.new(id)
		_audio.clips[PREFIX+id]=patch.render(0)
	var view:=get_viewport().get_visible_rect()
	v.global_position=get_viewport().canvas_transform.affine_inverse()*(view.position+view.size*Vector2(.5+.34*pan,.5))
	v.stream=_audio.clips[PREFIX+id]
	v.pitch_scale=pitch
	v.volume_db=gain+4.5-1.4*pan*pan
	v.play()
	_speaking=true

func play(cue:String,pan:float=0.0,level:float=1.0):
	if not CUES.has(cue) or not _live() or _elapsed<_cooldown.get(cue,0.):return
	if not is_finite(level) or not is_finite(pan) or level<.001:return
	level=minf(1.,level)
	pan=clampf(pan,-1.,1.)
	# Solving a phrase and whistling its last note happen on the same
	# input event. Give the player time to hear their own note first.
	if cue=="answer" and _elapsed<_whistle_end:
		_reply=Vector2(pan,level)
		return
	if cue=="high_whistle" or cue=="low_whistle":_whistle_end=_elapsed+.28
	var settings:Array=CUES[cue]
	var db:=linear_to_db(level)
	if cue=="reunion":
		_emit(_voices[2],cue,pan,settings[0]+db,1.)
		if _audio.music:
			if _audio.clips.has(PREFIX+"cadence"):
				_emit(_voices[3],"cadence",0.,-16.+db,1.)
			else:
				_score_db=-16.+db
				_score=_patch if _patch and _patch.name=="cadence" else Patch.new("cadence")
	else:
		var v:=_voices[0] if not _voices[0].playing else _voices[1]
		if v.playing:
			# Player input should always be audible over the ambient pair.
			if cue!="whistle" and not cue in SIGNALS:return
			v=_voices[0]
		_turn=(_turn+1)%7
		var variation:float=0. if cue in SIGNALS else [-.76,.48,.03,-.37,.84,-.55,.31][_turn]
		_emit(v,cue,pan,settings[0]+db+variation*.57,1.+variation*settings[2])
	_cooldown[cue]=_elapsed+settings[1]

# Each breath has a curved pitch envelope and its own turbulence. The
# duckling's reply recalls the player's whistle a little over an octave up.
class Patch:
	enum {PEEP,QUACK,WHISTLE,WATER,DROP,KEY}
	var rng:=RandomNumberGenerator.new()
	var name:String
	var mix:=PackedFloat32Array()
	var pcm:=PackedByteArray()
	var layers:Array=[]
	var layer:=0
	var cursor:=0
	var phase:=0.
	var air:=0.
	var low:=0.

	func _line(kind:int,start:float,span:float,gain:float,f0:float,f1:float,arch:=0.):
		var base:=roundi(start*RATE)
		var n:=roundi(span*RATE)
		layers.append([kind,base,n,gain,f0,f1,arch])
		mix.resize(maxi(mix.size(),base+n))
	func _init(id:String):
		name=id
		rng.seed=421+id.hash()
		match id:
			"low","high":
				var f:=1174.66 if id=="low" else 1760.
				_line(PEEP,0.,.235,.354,f*.927,f*.948,f*.072)
			"low_whistle","high_whistle":
				var f:=587.33 if id=="low_whistle" else 880.
				_line(WHISTLE,0.,.269,.32,f*.954,f*.979,f*.037)
			"lost":
				_line(PEEP,0.,.17,.27,1370,1450,343)
				_line(PEEP,.26,.235,.33,1218,1640,251)
				_line(PEEP,.562,.169,.092,1370,1470,221)
			"answer":
				_line(PEEP,0.,.136,.34,1410,1531,381)
				_line(PEEP,.177,.175,.37,1667,1180,309)
				_line(PEEP,.39,.092,.195,1380,1230,194)
			"whistle":
				_line(WHISTLE,0.,.173,.315,654,811,122)
				_line(WHISTLE,.221,.262,.35,879,600,103)
			"mother":
				_line(QUACK,0.,.229,.37,306,213,47)
				_line(QUACK,.31,.166,.296,280,209,33)
			"paddle":
				_line(WATER,0.,.239,.92,.17,.38)
				_line(WATER,.151,.208,.69,.21,.42)
				for i in 13:
					var f:=rng.randf_range(294.,1072.)
					_line(DROP,(i+rng.randf())*.024,rng.randf_range(.034,.073),rng.randf_range(.054,.176),f,f*rng.randf_range(1.45,1.94))
			"reunion":
				_line(QUACK,0.,.193,.36,308,215,58)
				_line(PEEP,.199,.117,.24,1438,1665,189)
				_line(PEEP,.351,.146,.26,1701,1198,220)
				_line(QUACK,.55,.157,.262,271,216,33)
				_line(PEEP,.669,.138,.181,1429,1291,213)
				_line(PEEP,.77,.132,.14,1630,1328,250)
				_line(WATER,.855,.309,.76,.13,.44)
			"cadence":
				# D major, matching the farm waltz, with a little rolled final chord.
				_line(KEY,0.,.742,.23,293.665,4.9)
				_line(KEY,.159,.674,.25,440.,5.2)
				_line(KEY,.315,.77,.31,587.33,5.8)
				_line(KEY,.555,.698,.24,739.99,5.7)
				_line(KEY,.709,.781,.244,659.255,5.8)
				_line(KEY,.901,1.238,.17,293.665,3.8)
				_line(KEY,.938,1.126,.132,440.,4.1)
				_line(KEY,.975,1.226,.298,587.33,4.2)
		pcm.resize(2*mix.size())

	func _chunk(p:Array):
		var kind:int=p[0]
		var base:int=p[1]
		var n:int=p[2]
		var gain:float=p[3]
		var f0:float=p[4]
		var f1:float=p[5]
		var arch:float=p[6]
		var end:=mini(n,cursor+256)
		for i:int in range(cursor,end):
			var t:=float(i)/RATE
			var k:=float(i)/n
			var env:=minf((n-i-1)/128.,1.)
			var y:=0.
			if kind==KEY:
				phase+=TAU*f0/RATE
				y=(sin(phase)+.28*sin(phase*2.003)*exp(-9.*t)+.105*sin(phase*4.06)*exp(-23.*t))*exp(-f1*t)
				env*=smoothstep(0.,.007,t)*(1.-smoothstep(.79,1.,k))
			elif kind==DROP:
				phase+=TAU*lerpf(f0,f1,k)/RATE
				y=sin(phase)*exp(-6.*k)
				env*=minf(t*1100.,1.)
			else:
				var noise:=rng.randf_range(-1.,1.)
				air=lerpf(air,noise,.47)
				low=lerpf(low,air,.083)
				var breath:=air-low
				if kind==WATER:
					y=lerpf(low,air,f1)*exp(-4.75*k)
					env*=smoothstep(0.,f0,k)
				else:
					var lift:=sin(PI*pow(k,.76))
					var hz:=lerpf(f0,f1,k)+arch*lift
					var vibrato:=sin(42.*t+3.*k)
					var rough:=.108 if kind==QUACK else .014
					phase+=TAU*hz*(1.+.013*vibrato+rough*low)/RATE
					env*=smoothstep(0.,.14,k)*(1.-smoothstep(.49,1.,k))
					match kind:
						PEEP:
							y=(sin(phase)+.206*sin(phase*2.+.6)+.043*sin(phase*3.))*(.88+.112*sin(92.*t))+.137*breath
						WHISTLE:
							y=sin(phase)+.072*sin(2.*phase)+(.22-.139*lift)*breath
						QUACK:
							var throaty:=.5*sin(phase)+.49*sin(phase*2.)+.35*sin(phase*3.+.65)
							var nasal:=.44*sin(phase*4.+.23)+.286*sin(phase*5.)+.119*sin(phase*6.)
							y=(throaty+nasal*lift)*(.739+.139*sin(129.*t)+.23*low)+.27*breath
			mix[base+i]+=gain*y*env
		cursor=end
		if cursor==n:
			layer+=1
			cursor=0
			phase=0.
			air=0.
			low=0.

	func render(deadline:int)->AudioStreamWAV:
		while deadline==0 or Time.get_ticks_usec()<deadline:
			if layer<layers.size():
				_chunk(layers[layer])
			else:
				var end:=mini(mix.size(),cursor+512)
				for i:int in range(cursor,end):
					pcm.encode_s16(i*2,roundi(clampf(mix[i],-.97,.97)*32767.))
				cursor=end
				if cursor==mix.size():
					var wave:=AudioStreamWAV.new()
					wave.format=AudioStreamWAV.FORMAT_16_BITS
					wave.mix_rate=RATE
					wave.data=pcm
					return wave
		return null
