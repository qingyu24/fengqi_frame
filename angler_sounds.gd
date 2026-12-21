extends RefCounted

# One-shot sounds share the farm's existing voice pool and mute switch.
const PREFIX="angler/"
const RATE=16000
const LEVEL={"cast":-17.,"splash":-16.,"nibble":-18.,"bite":-14.,"hook":-17.,"rush":-17.,"escape":-16.,"land":-17.}
var _rest=0.
var _tooth=0

# Pulses: onset, duration, initial and final Hz, amplitude, damping.
# Air/water: onset, duration, gain, attack, damping, filter coefficient.
const PATCHES={
	"cast":[.229,[
		[0.,.05,481,267,.20,59],[.042,.14,549,1273,.053,15]],
		[[.008,.211,.72,.078,11,.38]]],
	"splash":[.268,[
		[0.,.093,214,85,.42,35],[.027,.055,562,1130,.23,56],
		[.078,.056,944,1516,.14,60],[.154,.062,621,1173,.095,48]],
		[[0.,.261,.57,.004,16,.46]]],
	"nibble":[.099,[
		[0.,.087,391,1122,.39,45],[.005,.049,842,1604,.13,71]],
		[[0.,.025,.26,.002,96,.64]]],
	# A distinct rising fifth in a single voice so the second chime never
	# competes with the hook sound for another player.
	"bite":[.350,[
		[0.,.136,880,880,.38,19],[0.,.067,2265,2254,.124,39],
		[.092,.25,1318.51,1318.51,.41,14],[.092,.141,2757,2749,.103,31]],
		[[0.,.070,.25,.003,38,.33]]],
	"hook":[.141,[
		[0.,.076,236,124,.34,35],[.005,.118,499,1389,.17,24],
		[.009,.046,1720,1018,.13,71]],
		[[0.,.125,.48,.005,32,.69]]],
	"rush":[.323,[
		[.025,.204,181,74,.21,13],[.086,.12,807,1224,.070,26],
		[.194,.085,616,1144,.11,41]],
		[[0.,.244,.80,.038,12,.24],[.104,.215,.52,.013,15,.66]]],
	"escape":[.272,[
		[0.,.122,589,343,.31,22],[.087,.168,293,144,.31,15],
		[.174,.078,468,723,.11,37]],
		[[0.,.090,.32,.002,27,.72],[.093,.17,.45,.019,20,.35]]],
	"land":[.304,[
		[0.,.11,276,92,.43,29],[.035,.07,765,1714,.13,40],
		[.105,.069,539,1431,.16,51],[.191,.068,1147,1799,.09,55]],
		[[0.,.269,.70,.008,12,.53],[.137,.145,.48,.004,30,.34]]],
	"reel":[.043,[
		[0.,.027,1686,1271,.29,131],[0.,.029,421,310,.28,125],
		[.012,.022,2447,1864,.136,176]],
		[[0.,.024,.36,.001,145,.76]]]
}

func prepare(game):
	if game==null or game.get("sounds")==null:return
	var s=game.sounds
	if s is Node and s.is_inside_tree():
		if not s.get_tree().process_frame.is_connected(_warm.bind(s)):_warm(s)
	else:
		for id in PATCHES:_add(s.clips,id)

# Build one sound per frame. If the player acts before the cache is warm,
# cue() can synthesize the requested sound immediately.
func _warm(s):
	if not is_instance_valid(s) or not s.is_inside_tree():return
	for id in PATCHES:
		if not s.clips.has(PREFIX+id):
			_add(s.clips,id)
			s.get_tree().process_frame.connect(_warm.bind(s),CONNECT_ONE_SHOT)
			return

func _add(clips:Dictionary,id:String):
	var key=PREFIX+id
	if clips.has(key):return
	var patch=PATCHES[id]
	var seconds:float=patch[0]
	var noise:=RandomNumberGenerator.new()
	noise.seed=2302+id.hash()
	var size:=ceili(RATE*seconds)
	var mix:=PackedFloat32Array()
	mix.resize(size)
	for p in patch[1]:
		var offset:=roundi(RATE*p[0])
		var n:=mini(size-offset,roundi(RATE*p[1]))
		var hz:float=p[2]
		var slope:float=(p[3]-p[2])/(2.*p[1])
		var gain:float=p[4]
		var damping:float=p[5]
		for i:int in n:
			var t:=float(i)/RATE
			var env:=minf(1.,t*950.)*exp(-damping*t)
			mix[offset+i]+=gain*env*sin(TAU*t*(hz+slope*t))*minf(1.,(n-i-1)/96.)
	for b in patch[2]:
		var offset:=roundi(RATE*b[0])
		var n:=mini(size-offset,roundi(RATE*b[1]))
		var gain:float=b[2]
		var attack:float=b[3]
		var damping:float=b[4]
		var cutoff:float=b[5]
		var lo:=0.
		var hi:=0.
		for i:int in n:
			var t:=float(i)/RATE
			hi=lerpf(hi,noise.randf_range(-1.,1.),cutoff)
			lo=lerpf(lo,hi,.072)
			mix[offset+i]+=(hi-lo)*gain*minf(1.,t/attack)*exp(-damping*t)*minf(1.,(n-i-1)/110.)
	var pcm:=PackedByteArray()
	pcm.resize(2*size)
	for i:int in size:pcm.encode_s16(2*i,roundi(32767.*clampf(mix[i],-.98,.98)))
	var wave:=AudioStreamWAV.new()
	wave.mix_rate=RATE
	wave.format=AudioStreamWAV.FORMAT_16_BITS
	wave.data=pcm
	clips[key]=wave

func cue(game,event):
	if event not in LEVEL:return
	if event in ["cast","hook","land","escape"]:_rest=.076
	if game==null or game.get("sounds")==null:return
	var s=game.sounds
	if not s.enabled or s.muted:return
	if not s.clips.has(PREFIX+event):_add(s.clips,event)
	s.play(PREFIX+event,LEVEL[event])

func tick(game,dt,reeling:bool,stress:float):
	_rest=maxf(0.,_rest-dt)
	if not reeling or _rest>0.:return
	var pull=clampf(stress,0.,1.)
	_rest=lerpf(.148,.075,pull)
	if game==null or game.get("sounds")==null:return
	var s=game.sounds
	if not s.enabled or s.muted:return
	# Keep two idle players available for a splash, the music or a reward.
	var free_voices=0
	for voice in s.voices:
		if not voice.playing:free_voices+=1
		if free_voices>=3:break
	if free_voices<3:return
	if not s.clips.has(PREFIX+"reel"):_add(s.clips,"reel")
	_tooth=(_tooth+1)%4
	s.play(PREFIX+"reel",lerpf(-23.,-18.,pull),.88+.38*pull+.018*_tooth)
