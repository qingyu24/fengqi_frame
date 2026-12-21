extends Node
var clips={}
var voices=[]
var chirp=1.2
# When a Mac output device stops issuing mix callbacks, play() queues
# requests indefinitely. Leave offline rendering and other drivers alone.
static var guard_mix=OS.get_name()=="macOS" and DisplayServer.get_name()!="headless" and not OS.get_cmdline_args().has("--write-movie") and not OS.has_feature("movie")
static func mixer_ready():
	if not guard_mix:return true
	return AudioServer.get_time_since_last_mix()<.45

var muted=false
var enabled=true
var random=RandomNumberGenerator.new()
func _ready():
	random.seed=712
	for j in 5:
		var voice=AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)
	make("plucked",1.52,293.665,0.,.001,3.3)
	make("foot",.117,106.,-230.,.48,27.)
	make("hoe",.227,187.,-550.,.44,17.)
	make("seed",.169,441.,931.,.018,21.)
	make("water",.493,907.,-940.,.48,6.)
	make("coin",.43,1108.,0.,.0,9.)
	make("ding",.55,659.,0.,.0,7.)
	make("bird",.253,2131.,1860.,0.,6.)

func make(id,secs,freq,glide,noise,decay):
	var stream=AudioStreamWAV.new()
	stream.mix_rate=22050
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	var buf=PackedByteArray()
	var size=int(secs*22050)
	buf.resize(2*size)
	var h=0.
	var phase=0.
	for i in size:
		var t=i/22050.
		var env=minf(t*220,1.)*exp(-decay*t)*minf(1.,(secs-t)*90.)
		h=lerpf(h,random.randf_range(-1.,1.),.57 if id=="water" else .19)
		phase+=TAU*(freq+t*glide+(sin(t*46.)*291 if id=="bird" else 0.))/22050.
		var y=.34*sin(phase)+.083*sin(phase*2.)
		if id=="glass_sun":y=.31*sin(phase)+.155*sin(2.01*phase)*exp(-t*5.)+.18*sin(4.14*phase)*exp(-t*10.)
		if id=="glass_sea":y=.31*sin(phase)+.081*sin(3.003*phase)*exp(-t*4.)+.1*sin(5.7*phase)*exp(-t*13.)
		if id=="water":y=.042*sin(phase+sin(t*70.)*2.)
		if id=="bird":y*=.53+.46*sin(t*65.)
		if id=="crackle":
			y=0.
			h*=.22+.78*pow(maxf(0.,sin(t*118.)*cos(t*146.)),4.)
		if id=="crunch":
			y*=.12
			h*=.51+.36*sin(t*87.)+.12*sin(t*37.)
		if id=="turnover":y*=.41
		buf.encode_s16(i*2,clampi(int((h*noise+y)*env*30767),-32767,32767))
	stream.data=buf
	clips[id]=stream

func play(id,db=-14.,pitch=1.):
	if muted or not enabled or not mixer_ready():return
	if id=="crackle" and not clips.has(id):make(id,.23,178.,-190.,.87,16.)
	if id=="turnover" and not clips.has(id):make(id,.19,214.,-320.,.24,25.)
	if id=="crunch" and not clips.has(id):make(id,.24,390.,-1100.,.73,19.)
	if id=="glass_sea" and not clips.has(id):make(id,1.78,440.,.0,.0,2.86)
	if id=="glass_sun" and not clips.has(id):make(id,1.4,293.665,.0,.0,3.25)
	for a in voices:
		if not a.playing:
			a.stream=clips[id]
			a.volume_db=db
			a.pitch_scale=pitch
			a.play()
			break

func tick(dt,contact,time_of_day,gait=1.):
	phrase(dt,time_of_day)
	chirp-=dt
	if contact:
		play("foot",lerpf(-30.,-22.,gait),random.randf_range(.92,1.08))
	if chirp<0 and time_of_day<18:
		play("bird",-29.,random.randf_range(.76,1.09))
		chirp=random.randf_range(5.,11.)

# A quiet, syncopated waltz. The farm clock changes the rhythm and voicing.
var music=true
var beat=0
var countdown=1.3
const HARMONY=[
	[50,57,66,69],[47,54,62,66],[43,50,59,62],[45,52,61,64],
	[50,57,66,69],[49,57,64,69],[47,54,62,66],[43,50,59,62],
	[42,49,57,61],[43,50,59,62],[47,54,62,66],[45,52,61,64],
	[43,50,59,62],[45,52,61,64],[50,57,62,66],[50,57,62,66]]
const MELODY=[
	[74,0,73,69,0,66],[71,0,0,66,0,0],[67,0,69,71,74,0],[73,0,0,69,0,0],
	[66,69,74,0,76,0],[73,0,0,69,0,64],[66,0,71,69,0,66],[67,0,0,0,62,0],
	[69,0,66,64,0,61],[62,0,0,67,69,0],[71,0,0,74,0,66],[69,0,0,0,0,0],
	[67,0,71,74,0,79],[76,0,73,69,0,64],[66,0,0,62,0,0],[0,0,0,0,0,0]]
func phrase(dt,hour):
	if not music or muted or not enabled:return
	countdown-=dt
	if countdown>0:return
	var night=hour>=18
	var part=(beat/6)%16
	var pos=beat%6
	var chord=HARMONY[part]
	var melody=MELODY[part][pos]
	if pos in [0,2,4,5]:
		var note=chord[[0,0,2,0,1,3][pos]]
		play("plucked",-25. if pos==0 else -29.,pow(2.,(note-62)/12.))
	if melody:play("plucked",-21.,pow(2.,(melody-62-(12 if night else 0))/12.))
	countdown+=(.37 if night else .307)+(.022 if pos%2==0 else -.022)
	beat=(beat+1)%96
	if beat==0:countdown+=10.
