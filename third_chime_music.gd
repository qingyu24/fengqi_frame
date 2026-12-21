extends Node

# One pitched tube sample transposed over an open pentatonic scale, and a
# longer, deliberately inharmonic casting with two beating nominal modes.
const RATE=22050
const LENGTH=RATE*6
const PITCH=[1.,1.122462,1.259921,1.498307,1.681793]
var lead
var chorus=[]
var _tone
var _bronze
var _buf=PackedByteArray()
var _at=0
var _next=0

func _voice():
	var player=AudioStreamPlayer.new()
	add_child(player)
	return player

func _clip(b):
	var wav=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=RATE
	wav.data=b
	return wav

func start(enabled):
	set_process(false)
	if not enabled:return
	for i in 6:chorus.append(_voice())
	lead=_voice()
	var b=PackedByteArray()
	b.resize(RATE*3)
	for i in int(RATE*1.5):
		var t=i/float(RATE)
		var w=t*TAU*391.995
		var amp=(.45*sin(w)+.16*sin(2.005*w)*exp(-1.4*t)+.054*sin(4.03*w)*exp(-6.*t)+.044*sin(7.1*w)*exp(-25.*t))
		amp*=exp(-3.5*t)*minf(1.,104.*t)*minf(1.,(1.5-t)*9.)
		b.encode_s16(2*i,int(amp*32760.))
	_tone=_clip(b)
	_buf.resize(LENGTH*2)
	set_process(true)

func _process(_delta):
	var end=mini(_at+2880,LENGTH)
	for i in range(_at,end):
		var t=i/float(RATE)
		var w=t*TAU*195.9977
		var hum=(.126*sin(.5*w)+.079*sin(.503*w))*exp(-.58*t)
		var main=(.186*sin(w)+.148*sin(1.006*w))*exp(-.72*t)
		var fifth=(.094*sin(w*1.499)+.068*sin(w*2.003)*exp(-.44*t)+.048*sin(w*2.5104)*exp(-.83*t))*exp(-.89*t)
		var partial=(.062*sin(w*3.377)+.041*sin(w*4.138)+.048*sin(w*5.521)+.034*sin(w*7.13))*exp(-3.03*t)
		var head=(sin(w*13.731)+sin(w*6.11))*exp(-29.*t)*.07
		var signal_value=hum+main+fifth+partial+head
		if i>4703:signal_value+=.138*float(_buf.decode_s16(2*(i-4703)))/32767.
		if i>8271:signal_value+=.09*float(_buf.decode_s16(2*(i-8271)))/32767.
		signal_value*=minf(1.,t*196.)*minf(1.,(6.-t)*1.8)
		_buf.encode_s16(i*2,int(clampf(signal_value,-1.,1.)*32767.))
	_at=end
	if end==LENGTH:
		_bronze=_clip(_buf)
		_buf.clear()
		set_process(false)

func strike():
	if not lead:return
	if not _bronze:
		while not _bronze:_process(.05)
	lead.volume_db=-9.
	lead.stream=_bronze
	lead.play()
func chime(i):
	if not lead:return
	var p=chorus[_next]
	_next=(_next+1)%chorus.size()
	p.volume_db=-15.6
	p.pitch_scale=PITCH[i]
	p.stream=_tone
	p.play()
func silence():
	if not lead:return
	lead.stop()
	for c in chorus:c.stop()

