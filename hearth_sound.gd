extends Node
## The farm owns the decoded PCM cache. The hearth owns only its players, so
## a recipe change, focus loss or scene teardown cannot mute the farm voices.

const RATE=16000
const PREFIX="hearth/"
# gain in dB, shortest repeat interval, pitch spread
const CUES={
	"paper":[-14.,.105,.058],
	"chop":[-14.,.076,.068],
	"knead":[-14.,.131,.056],
	"stir":[-17.,.173,.067],
	"pour":[-14.,.413,.032],
	"oven":[-14.,.413,.028],
	"bell":[-16.,.520,0.],
	"done":[-14.,.930,0.]
}
const CACHE=["paper","chop","knead","stir","pour","oven","bell","fire","pot","done"]
const VARIATION=[.15,-.78,.51,-.29,.96,-.55,.37]
var _sounds
var _voices:Array[AudioStreamPlayer]=[]
var _fire:AudioStreamPlayer
var _pot:AudioStreamPlayer
var _note:AudioStreamPlayer
var _warm=0
var _patch:Patch
var _time=0.
var _rest={}
var _count=0
var _focus=0
var _active=false
var _flame=0.
var _boil=0.
var _music=false
var _baking=false

func setup(game):
	silence()
	_sounds=game.get("sounds") if is_instance_valid(game) else null
	if _voices.is_empty():
		_fire=_player()
		_pot=_player()
		_note=_player()
		for i in 3:_voices.append(_player())
	_warm=0
	_patch=null
	set_process(true)

func _player()->AudioStreamPlayer:
	var voice:=AudioStreamPlayer.new()
	add_child(voice)
	return voice

func _live()->bool:
	return _focus==0 and is_inside_tree() and is_instance_valid(_sounds) and _sounds.enabled and not _sounds.muted and preload("res://sound.gd").mixer_ready()

func _process(_dt):
	if not _live():
		if _active:silence()
		return
	if _music and not _sounds.music:
		_note.stop()
		_music=false
	# The longer loops are costly on a cold start. Advance the current
	# patch in slices while the player chooses ingredients. Cache hits,
	# including re-entering the kitchen, do not allocate or synthesize.
	while _warm<CACHE.size():
		var id:String=CACHE[_warm]
		if _sounds.clips.has(PREFIX+id):
			_patch=null
			_warm+=1
			continue
		var deadline:=Time.get_ticks_usec()+1000
		if not _patch:_patch=Patch.new(id)
		var clip:=_patch.render_until(deadline)
		if clip:
			_sounds.clips[PREFIX+id]=clip
			_patch=null
			_warm+=1
		break

func cue(id:String):
	if not _live():return
	if _baking and id=="pour":id="oven"
	if id=="done" and not _sounds.music:id="bell"
	if not CUES.has(id) or _time<_rest.get(id,0.):return
	var voice:AudioStreamPlayer
	if id=="bell" or id=="done":
		voice=_note
		if id=="bell" and _sounds.music and _music and voice.playing:return
		_music=id=="done"
	else:
		for v in _voices:
			if not v.playing:
				voice=v
				break
		if voice==null:return
	var data:Array=CUES[id]
	_count=(_count+1)%VARIATION.size()
	var offset:float=VARIATION[_count]
	voice.stream=_clip(id)
	voice.pitch_scale=1.+offset*float(data[2])
	voice.volume_db=float(data[0])+.66*offset
	voice.play()
	_active=true
	_rest[id]=_time+float(data[1])

func step(dt:float,state:Dictionary):
	_time+=maxf(0.,dt)
	if not _live():
		if _active:silence()
		return
	var hot:bool=state.get("phase","")=="cook"
	_baking=int(state.get("recipe",0)) in [0,4,5]
	if not hot and _flame==0. and _boil==0.:return
	var heat:=clampf(float(state.get("heat",0.)),0.,1.)
	var glide:=1.-exp(-clampf(dt,0.,.12)*13.)
	_flame=lerpf(_flame,.18+.82*heat if hot else 0.,glide)
	_boil=lerpf(_boil,smoothstep(.16,.91,heat) if hot and not _baking else 0.,glide)
	_flame=_level(_fire,"fire",_flame,-25.,.84+.22*heat)
	_boil=_level(_pot,"pot",_boil,-21.,.66+.47*heat)

func _level(voice:AudioStreamPlayer,id:String,amount:float,db:float,speed:float)->float:
	if amount<.004:
		if voice.playing:voice.stop()
		return 0.
	voice.volume_db=db+linear_to_db(amount)
	voice.pitch_scale=lerpf(voice.pitch_scale,speed,.12)
	if not voice.playing:
		# Accommodate a direct arrival at a hot stove. Fade in when ready.
		if not _sounds.clips.has(PREFIX+id):return 0.
		voice.stream=_clip(id)
		voice.play()
		_active=true
	return amount

func silence():
	for v in _voices:v.stop()
	if _fire:_fire.stop()
	if _pot:_pot.stop()
	if _note:_note.stop()
	_music=false
	_active=false
	_flame=0.
	_boil=0.
	_rest.clear()

func _notification(what):
	match what:
		NOTIFICATION_APPLICATION_PAUSED:_focus|=1
		NOTIFICATION_APPLICATION_FOCUS_OUT:_focus|=2
		NOTIFICATION_WM_WINDOW_FOCUS_OUT:_focus|=4
		NOTIFICATION_APPLICATION_RESUMED:_focus&=~1
		NOTIFICATION_APPLICATION_FOCUS_IN:_focus&=~2
		NOTIFICATION_WM_WINDOW_FOCUS_IN:_focus&=~4
		_:return
	if _focus!=0 and _active:silence()

func _exit_tree():
	silence()

func _clip(id:String)->AudioStreamWAV:
	var key:=PREFIX+id
	if not _sounds.clips.has(key):
		# A one-shot on the very first frame takes precedence over preload.
		var patch:Patch=_patch if _patch and _patch.name==id else Patch.new(id)
		_sounds.clips[key]=patch.render_until(0)
	return _sounds.clips[key]

# No sample files. Damped resonances supply the board, the pot and the
# instruments; filtered noise supplies the flour, paper and hot coals.
class Patch:
	var rng:=RandomNumberGenerator.new()
	var mix:=PackedFloat32Array()

	var name:String
	var layers=[]
	var cursor=0
	var layer=0
	var lowpass=0.
	var highpass=0.
	var pcm:=PackedByteArray()

	func tone(at:float,span:float,start:float,end:float,gain:float,decay:float,attack:=.001):
		var k:=roundi(at*RATE)
		layers.append([false,k,mini(roundi(span*RATE),mix.size()-k),gain,start,(end-start)/span*.5,attack,decay,60.])

	func air(at:float,span:float,gain:float,low:float,high:float,attack:float,decay:float,tail:=.012):
		var k:=roundi(at*RATE)
		layers.append([true,k,mini(roundi(span*RATE),mix.size()-k),gain,low,high,attack,decay,tail*RATE])

	func _slice(p:Array):
		var base:int=p[1]
		var n:int=p[2]
		var gain:float=p[3]
		var a:float=p[4]
		var b:float=p[5]
		var attack:float=p[6]
		var decay:float=p[7]
		var fade:float=p[8]
		var stop:=mini(n,cursor+320)
		if p[0]:
			for i:int in range(cursor,stop):
				lowpass=lerpf(lowpass,rng.randf_range(-1.,1.),b)
				highpass=lerpf(highpass,lowpass,a)
				var t:=float(i)/RATE
				mix[base+i]+=(lowpass-highpass)*gain*minf(1.,t/attack)*exp(-decay*t)*minf(1.,(n-i-1)/fade)
		else:
			for i:int in range(cursor,stop):
				var t:=float(i)/RATE
				mix[base+i]+=gain*sin(TAU*t*(a+b*t))*minf(1.,t/attack)*exp(-decay*t)*minf(1.,(n-i-1)/fade)
		cursor=stop
		if cursor>=n:
			layer+=1
			cursor=0
			lowpass=0.
			highpass=0.

	func bubbles(start:float,duration:float,n:int,gain:float):
		for i in n:
			var t:=start+duration*(i+rng.randf())/n
			var f:=rng.randf_range(270.,1150.)
			var amp:=gain*rng.randf_range(.25,1.)
			tone(t,rng.randf_range(.028,.065),f,f*rng.randf_range(1.23,1.8),amp,rng.randf_range(47.,93.))
			air(t,.029,amp,.08,.64,.0008,85.)

	func mallet(at:float,hz:float,gain:float):
		tone(at,.6,hz,hz,gain,6.7,.004)
		tone(at,.33,hz*2.,hz*1.998,gain*.24,14.,.003)
		tone(at,.15,hz*3.96,hz*3.96,gain*.088,28.)

	func _init(id:String):
		name=id
		rng.seed=193+id.hash()
		match id:
			"paper":
				mix.resize(roundi(.285*RATE))
				air(0.,.14,.28,.31,.69,.043,13.,.044)
				air(.063,.154,.24,.41,.92,.043,13.,.06)
				air(.155,.123,.33,.084,.48,.015,24.,.047)
				for t in [.037,.061,.082,.095,.107,.119,.163,.187]:
					air(t,.024,.32,.28,.82,.0012,81.)
				tone(.09,.074,291.,146.,.059,46.)
				tone(.161,.083,418.,267.,.102,48.)
				tone(.184,.063,220.,132.,.076,43.)
			"chop":
				# The fibres break just before the knife touches the board.
				mix.resize(roundi(.201*RATE))
				air(0.,.066,.51,.19,.79,.023,43.)
				for t in [.013,.022,.026,.041]:
					air(t,.019,.41,.16,.9,.0006,105.)
				air(.047,.047,.59,.105,.87,.0007,78.)
				tone(.046,.109,214.,182.,.29,49.)
				tone(.046,.097,411.,402.,.183,45.)
				tone(.047,.072,738.,732.,.22,62.)
				tone(.047,.077,1322.,1320.,.174,73.)
				tone(.047,.143,3187.,3187.,.072,32.)
				air(.111,.071,.12,.091,.77,.015,38.)
			"knead":
				mix.resize(roundi(.346*RATE))
				air(0.,.213,.43,.078,.51,.023,12.,.087)
				tone(.027,.173,178.,72.,.31,25.,.009)
				tone(.034,.095,357.,283.,.119,39.,.004)
				air(.029,.171,.64,.038,.268,.003,26.)
				tone(.149,.098,211.,304.,.122,32.,.009)
				tone(.158,.05,408.,523.,.097,48.,.006)
				for t in [.122,.14,.169,.178,.184,.215]:
					air(t,.056,.24,.087,.53,.0014,49.)
				air(.185,.154,.28,.14,.67,.019,16.,.056)
			"stir":
				mix.resize(roundi(.29*RATE))
				air(0.,.235,.52,.052,.34,.032,7.,.073)
				air(.052,.17,.28,.28,.74,.031,8.,.045)
				bubbles(.028,.153,6,.16)
				tone(.125,.12,506.,480.,.17,31.)
				tone(.126,.152,1288.,1288.,.075,18.)
			"pour":
				mix.resize(roundi(.565*RATE))
				air(0.,.463,.46,.054,.412,.072,1.91,.14)
				air(.062,.401,.28,.19,.672,.129,2.1,.173)
				bubbles(.042,.409,29,.216)
				tone(.465,.081,602.,1129.,.152,48.)
				tone(.514,.049,784.,1230.,.071,64.)
			"oven":
				# The tray slides on two metal runners, then settles.
				mix.resize(roundi(.548*RATE))
				air(.072,.272,.42,.154,.67,.071,2.31,.085)
				air(.088,.241,.68,.05,.33,.067,3.11,.048)
				for t in [.107,.161,.201,.245]:
					tone(t,.081,644.,655.,.058,47.)
					tone(t,.071,1108.,1098.,.049,58.)
				air(.333,.101,.41,.11,.69,.0015,42.)
				tone(.333,.139,189.,174.,.268,32.)
				tone(.333,.21,587.,587.,.145,24.)
				tone(.334,.143,1211.,1210.,.106,41.)
				tone(.338,.138,2323.,2323.,.062,53.)
				tone(.389,.132,296.,278.,.098,56.)
			"bell":
				mix.resize(roundi(.62*RATE))
				air(0.,.042,.24,.21,.94,.001,77.)
				tone(0.,.612,880.,880.,.25,7.)
				tone(0.,.398,1753.,1753.,.108,11.)
				tone(.001,.192,2387.,2387.,.058,25.)
				tone(.043,.539,1320.,1320.,.128,9.)
			"done":
				# A rising figure in D to answer the farm's waltz.
				mix.resize(roundi(1.24*RATE))
				mallet(.0,293.66,.22)
				mallet(.028,440.,.14)
				mallet(.133,587.33,.219)
				mallet(.255,739.99,.18)
				mallet(.456,880.,.21)
				mallet(.474,293.66,.16)
				mallet(.611,1174.66,.102)
			"fire":
				mix.resize(roundi(1.83*RATE))
				air(0.,1.83,.49,.022,.118,.051,0.,.061)
				air(0.,1.83,.071,.12,.47,.022,0.,.027)
				for i in 29:
					var t:=rng.randf_range(.008,1.77)
					air(t,.036,rng.randf_range(.115,.41),.16,.73,.0005,140.)
					tone(t,.031,rng.randf_range(485.,2413.),397.,.102,142.)
			"pot":
				mix.resize(roundi(1.457*RATE))
				air(0.,1.457,.138,.071,.48,.053,0.,.043)
				bubbles(.002,1.39,48,.139)
				bubbles(.117,.37,13,.092)
				bubbles(.751,.16,6,.108)
		pcm.resize(mix.size()*2)

	func render_until(deadline:int)->AudioStreamWAV:
		while layer<layers.size():
			_slice(layers[layer])
			if deadline and Time.get_ticks_usec()>=deadline:return null
		while cursor<mix.size():
			var stop:=mini(mix.size(),cursor+640)
			for i:int in range(cursor,stop):
				pcm.encode_s16(2*i,roundi(32767.*clampf(mix[i],-.985,.985)))
			cursor=stop
			if deadline and Time.get_ticks_usec()>=deadline:return null
		var clip:=AudioStreamWAV.new()
		clip.mix_rate=RATE
		clip.format=AudioStreamWAV.FORMAT_16_BITS
		clip.data=pcm
		if name in ["fire","pot"]:
			clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
			clip.loop_end=mix.size()
		return clip
