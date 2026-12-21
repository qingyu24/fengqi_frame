extends AudioStreamPlayer
# Wind and shallow surf share one short seamless, band-limited noise loop.
static var tide
func start(sounds):
	if not sounds.enabled or sounds.muted:return
	if not tide:
		var rng=RandomNumberGenerator.new()
		rng.seed=752
		var rate=11025
		var n=7*rate
		var raw=PackedByteArray()
		raw.resize(2*n)
		var a=0.
		var b=0.
		for j in n:
			var t=float(j)/n*TAU
			var swell=.64+.18*sin(2.*t)+.143*sin(3.*t)+.037*cos(11.*t)
			a=lerpf(a,rng.randf_range(-1.,1.),.115)
			b=lerpf(b,a,.038)
			raw.encode_s16(2*j,roundi((a*.72+b*1.3)*swell*minf(1.,mini(j,n-1-j)/64.)*25775.))
		tide=AudioStreamWAV.new()
		tide.mix_rate=rate
		tide.format=AudioStreamWAV.FORMAT_16_BITS
		tide.data=raw
		tide.loop_mode=AudioStreamWAV.LOOP_FORWARD
		tide.loop_end=n
	stream=tide
	volume_db=-48.
	play()
	create_tween().tween_property(self,"volume_db",-17.,.5)

func finish():
	if not playing:return
	reparent(get_tree().current_scene)
	var fade=create_tween()
	fade.tween_property(self,"volume_db",-51.,.32)
	fade.tween_callback(queue_free)
