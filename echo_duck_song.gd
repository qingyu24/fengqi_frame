extends RefCounted

# Two original one-shot sources in the farm's existing sound bank. Use its
# mixer, mute switch and voice cap, including on focus loss and on exit.
const RATE=22050
static func _clip(is_bell):
	var clip=AudioStreamWAV.new()
	clip.mix_rate=RATE
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.stereo=not is_bell
	var buffer=PackedByteArray()
	var samples=int(RATE*(.751 if is_bell else .266))
	var stride=2 if is_bell else 4
	buffer.resize(samples*stride)
	var angle=0.
	for i in samples:
		var t=i/float(RATE)
		var env=minf(1.,t*169.)*minf(1.,(samples-i)*.003)
		if is_bell:
			# A copper shell rings slightly sharp of its own upper octaves.
			var a=t*TAU*864.
			var y=.275*sin(a)*exp(-5.37*t)+.166*sin(a*2.34)*exp(-8.12*t)+.082*sin(a*3.78)*exp(-11.89*t)+.097*sin(a*5.09)*exp(-31.*t)
			buffer.encode_s16(i*stride,int(y*env*32111.))
		else:
			# The duck is on the left bank. Emphasise a short rising breath,
			# a lower tail, and a second, faint reflection on the far bank.
			var pitch=936.+365.*sin(t*21.2)+37.*sin(t*94.)
			angle+=TAU*pitch/RATE
			var y=(.256*sin(angle)+.16*sin(2*angle+.343)+.096*sin(3*angle))*(1.-smoothstep(.092,.196,t))*(.831+.141*sin(117.*t))
			var echo=buffer.decode_s16((i-2300)*stride)*.146 if i>2300 else 0.
			buffer.encode_s16(i*stride,int(y*env*30033.))
			buffer.encode_s16(i*stride+2,int(y*env*18487.+echo))
	clip.data=buffer
	return clip

static func sound(c,bell,db,pitch):
	var audio=c.game.get("sounds")
	if audio==null:return
	if not audio.get("clips") is Dictionary:
		c._sfx("ding" if bell else "bird",db,pitch)
		return
	if audio.muted or not audio.enabled:return
	var id="echo_brass" if bell else "echo_duck"
	if not audio.clips.has(id):audio.clips[id]=_clip(bell)
	c._sfx(id,db,pitch)
