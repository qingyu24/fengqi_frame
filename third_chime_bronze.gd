extends "res://wind_chimes_bronze.gd"

# The third bell is cast with the same lathe as the bells in the workshop.
# Its bronze sound bow, clapper and knotted lanyard are independent meshes.
const VERDIGRIS=Color("448579")
const DEEP=Color("1b433d")
const BRASS=Color("d38a42")
const GILT=Color("ffce74")
const RUSSET=Color("a33122")
const LACQUER=Color("d64d2d")
const ENAMEL=Color("72d2bc")
var drum
var ball
var strap

func construct():
	var eye=Camera3D.new()
	eye.projection=Camera3D.PROJECTION_ORTHOGONAL
	eye.size=5.96
	eye.position.z=9.
	add_child(eye)
	mat=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float warmth=0.0;
uniform float shimmer=0.0;
varying vec3 p;
void vertex(){ p=VERTEX; }
void fragment(){
	vec3 n=normalize(NORMAL),rgb=COLOR.rgb;
	float grain=sin(72.0*p.z+24.0*p.y)*sin(83.0*p.x+22.0*p.y);
	float tarnish=sin(21.0*p.y+57.0*p.x+sin(39.0*p.z))*sin(29.0*p.z+35.0*p.x);
	vec3 amber=vec3(1.,.76,.37);
	vec3 sky=vec3(.21,.63,.65);
	float l=max(dot(n,normalize(vec3(-.75,.62,.57))),-.53);
	float sheen=pow(max(dot(n,normalize(vec3(-.62,.22,.90))),0.),22.);
	float silk=pow(max(dot(n,normalize(vec3(.74,-.025,.64))),0.),16.);
	float rim=pow(1.-abs(n.z),2.);
	vec3 metal=rgb*(.69+.45*l+grain*.055+tarnish*.065);
	metal+=amber*(.22*sheen+rim*.51)*(.54+rgb*.8);
	metal+=sky*(.17*silk+.075*rim+.048)*(.7+rgb*.6);
	metal+=vec3(1.,.35,.12)*(.12+.11*n.y)*max(-n.x,0.);
	metal+=amber*warmth*(.058+.28*rim+.5*sheen);
	metal+=vec3(1.,.74,.34)*shimmer*max(rgb.r-rgb.g*.48,0.);
	metal=clamp(metal,vec3(.01),vec3(1.));
	ALBEDO=OUTPUT_IS_SRGB?metal:pow(metal,vec3(2.2));
}
"""
	drum=Node3D.new()
	add_child(drum)
	drum.position=Vector3(0,2.78,0)
	# Hanging pin, forged crown and octagonal shoulder bosses.
	_turn([[.03,-.31],[.206,-.22],[.136,.44],[.35,.55],[.49,.7]],BRASS)
	for j in 8:
		var a=TAU*j/8.
		var d=Vector3(sin(a),0,cos(a))
		_diamond(d*.316+Vector3.DOWN*.429,d,.195,.421,GOLD,(Vector3.DOWN+d*.46).normalized())
		_diamond(d*.391+Vector3.DOWN*.442,d,.095,.24,DEEP,(Vector3.DOWN+d*.57).normalized())
	for z in [.047,.129,.181,.513]:_band(z,.217 if z<.4 else .384,.036,GILT)
	_turn([[.18,.38],[.79,.59],[.99,.744],[1.133,.962],[1.209,1.128],[1.222,1.47],[1.281,2.07],[1.365,2.514],[1.434,2.67],[1.51,2.77],[1.64,2.926],[1.676,3.054],[1.78,3.11],[1.765,3.184],[1.615,3.194]],VERDIGRIS)
	_turn([[1.618,3.194],[1.391,2.901],[1.243,2.636],[.865,1.266],[.02,1.13]],Color("271f1c"))
	_turn([[1.417,2.612],[1.53,2.783],[1.66,2.913],[1.693,3.045]],DEEP)
	_turn([[1.213,1.13],[1.237,1.356]],Color("285249"))
	_turn([[1.761,3.119],[1.805,3.152],[1.766,3.198],[1.613,3.212]],BRASS)
	for strip in [
		[.468,.452,.041],[.577,.764,.032],[.758,1.011,.041],[.835,1.089,.015],
		[1.123,1.22,.031],[1.375,1.246,.031],[1.463,1.229,.017],[2.52,1.391,.032],
		[2.605,1.422,.022],[2.71,1.489,.038],[3.004,1.694,.032],[3.061,1.722,.046],[3.2,1.775,.018]]:
		_band(strip[0],strip[1],strip[2],GILT if strip[2]<.033 else GOLD)
	for i in 64:
		var a=TAU*i/64.
		var d=Vector3(sin(a),0,cos(a))
		_gem(d*1.251+Vector3.DOWN*1.244,.05 if i%2==0 else .024,GILT if i%2==0 else ENAMEL)
		_diamond(d*1.635+Vector3.DOWN*2.86,d,.045,.106,GILT if i%2==0 else BRASS,Vector3.UP-d*.8)
		if i%2==0:
			_diamond(d*1.167+Vector3.DOWN*.975,d,.086,.125,GOLD,Vector3.UP-d*.61)
	# Bands of lotus petals wrap around the skirt.
	for i in 24:
		var a=TAU*i/24.
		var d=Vector3(sin(a),0,cos(a))
		if d.z>.64 and absf(d.x)<.43:continue
		var tip=d*1.358+Vector3.DOWN*2.119
		_diamond(tip,d,.128,.354,BRASS,Vector3.UP-d*.165)
		_diamond(tip+d*.061,d,.079,.225,DEEP,Vector3.UP-d*.165)
		_diamond(tip+d*.084,d,.061,.142,ENAMEL,Vector3.UP-d*.165)
		_gem(d*1.277+Vector3.DOWN*1.611,.062,GOLD)
		_gem(d*1.292+Vector3.DOWN*1.779,.029,GILT)
	# Jade tide wheel; the eight rays echo the old weather vane.
	var center=Vector3(0,-1.971,1.324)
	for i in 56:
		var dir=Vector3(sin(TAU*i/56.),cos(TAU*i/56.),0)
		var p=center+dir*.527
		p.z-=.14*dir.y*.527+.093*dir.x*dir.x
		_diamond(p,Vector3.BACK,.038,.038,GOLD)
	for i in 16:
		var dir=Vector3(sin(TAU*i/16.),cos(TAU*i/16.),0)
		var radius=.214 if i%2==0 else .139
		var p=center+dir*(radius+.074)
		p.z+=.034-.14*dir.y*radius
		var up=dir+Vector3.FORWARD*dir.y*.14
		_diamond(p,Vector3.BACK,.092,radius,GILT if i%2==0 else BRASS,up)
		_diamond(p+Vector3.BACK*.059,Vector3.BACK,.045,radius*.52,DEEP,up)
	_diamond(center+Vector3.BACK*.10,Vector3.BACK,.176,.176,GILT)
	_diamond(center+Vector3.BACK*.181,Vector3.BACK,.123,.123,ENAMEL)
	_flush(drum)
	ball=Node3D.new()
	drum.add_child(ball)
	ball.position=Vector3(0,-1.,0)
	_turn([[.079,1.115],[.099,1.83],[.238,2.002],[.293,2.209],[.293,2.366],[.213,2.475],[.107,2.526],[.093,2.67]],BRASS)
	_band(2.38,.301,.024,GILT)
	_band(2.498,.171,.02,GILT)
	_band(2.578,.126,.028,DEEP)
	_flush(ball)
	strap=Node3D.new()
	ball.add_child(strap)
	strap.position=Vector3(0,-2.498,0)
	for i in 17:
		var h=.05+.044*i
		_turn([[.061,h],[.067,h+.025],[.059,h+.049]],RUSSET if i%2==0 else LACQUER)
	_turn([[.043,.641],[.121,.791],[.106,.943],[.061,1.003],[.127,1.164],[.142,1.314],[.088,1.338],[0.,1.338]],LACQUER)
	for i in 10:
		var d=Vector3(sin(TAU*i/10.),0,cos(TAU*i/10.))
		_diamond(d*.126+Vector3.DOWN*1.194,d,.026,.124,Color("ec7b42"),Vector3.UP-d*.14)
	for z in [.681,.736,.916,1.01]:_band(z,.117,.024,GILT)
	_band(1.252,.139,.019,BRASS)
	_flush(strap)

func pose(v):
	var t=v.clock
	var elapsed=v.struck
	var attack=v.tension
	var sway=sin(t*1.52)*.009
	var release=0.
	if elapsed>=0.:
		release=sin(5.6*elapsed)*exp(-elapsed*.97)
	var pull=attack if v.choice==0 else v.partner
	drum.rotation=Vector3(-.159-pull*.105,sin(.84*t)*.048+release*.123,sway+release*.145)
	ball.rotation.z=pull*.222-.462*exp(-maxf(elapsed,0.)*.92)*sin(8.8*maxf(0.,elapsed))-.84*sway
	strap.rotation.z=-ball.rotation.z*1.42+release*.27+.07*sin(t*2.)
	strap.scale.y=1.+.55*pull
	mat.set_shader_parameter("warmth",v.twilight*.76+pull*.3)
	mat.set_shader_parameter("shimmer",v.flash*.92)

