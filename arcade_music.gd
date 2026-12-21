extends Node
# A short original mallet / plucked string palette generated once per visit.
var muted=false
var voices=[]
var notes={}
var sequence=[]
var time=0.
func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	for i in 6:
		var v=AudioStreamPlayer.new()
		add_child(v)
		voices.append(v)
	notes["key"]=_note(440.,.445,.99)
	notes["click"]=_note(306.,.105,.44)
	notes["oops"]=_note(245.,.211,.32)
func _note(frequency,seconds,body):
	var data=PackedByteArray()
	var n=int(seconds*22050)
	data.resize(n*2)
	for i in n:
		var t=float(i)/22050.
		var h=t/seconds
		var a=t*frequency*TAU*(body+(.5*(1.-body))*exp(-h*8.))
		var y=(.51*sin(a)+.176*sin(2.01*a)+.16*sin(4.03*a)*exp(-h*12.))
		var env=minf(1.,t*270.)*exp(-h*5.3)*minf(1.,(1.-h)*12.)
		data.encode_s16(i*2,int(y*env*29000.))
	var clip=AudioStreamWAV.new()
	clip.mix_rate=22050
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.data=data
	return clip
func _play(sound,pitch,db=-13.):
	if muted:return
	for v in voices:
		if not v.playing:
			v.stream=notes[sound]
			v.pitch_scale=pow(2.,float(pitch)/12.)
			v.volume_db=db
			v.play()
			return
func _process(dt):
	time+=dt
	while not sequence.is_empty() and sequence.front()[0]<=time:
		var action=sequence.pop_front()
		_play("key",action[1])
func tap():_play("click",7.,-16.)
func miss():_play("oops",0.,-15.)
func good(chain):
	var h=[0,3,5,7,10,12,15,17,19][mini(chain,9)-1]
	_play("key",h)
	if not muted and chain>=3 and sequence.is_empty():sequence.append([time+.064,h-5])
func chord(won=true):
	sequence=[]
	if muted:return
	var tune=[0,5,8,12,17,15,17] if won else [2,0,-3,-5]
	for i in tune.size():sequence.append([time+.106*i,tune[i]])
