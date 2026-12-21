extends Control

# The entire quay and the light under the surface share a single full-screen quad.
const TIDE="""
shader_type canvas_item;
render_mode unshaded;
uniform float tide = 0.;
float h(vec2 x){
    vec3 a=fract(x.xyx*vec3(.147,.153,.172));
    a+=dot(a,a.zxy+33.31);
    return fract((a.x+a.z)*a.y);
}
float n(vec2 x){
    vec2 f=fract(x),a=floor(x);
    f=f*f*(3.-2.*f);
    return mix(mix(h(a),h(a+vec2(1.,0.)),f.x),mix(h(a+vec2(0.,1.)),h(a+1.),f.x),f.y);
}
vec3 plank(vec2 p) {
    float i=floor(p.y/79.);
    p.x+=i*219.;
    vec2 v=vec2(p.x,mod(p.y,79.));
    vec2 d=vec2(mod(p.x,530.),v.y);
    vec2 w=(d-vec2(107.,34.))/vec2(37.,14.);
    float knot=exp(-dot(w,w));
    float fiber=v.y+w.y*knot*31.+4.*sin(v.x*.015+i*.14)+2.*sin(v.x*.024+v.y*.05);
    float grain=n(vec2(v.x*.013,fiber*.74))-.5;
    float streak=n(vec2(v.x*.003,fiber*.124))-.5;
    float light=.61+.66*streak+.27*grain+.23*(h(vec2(i,floor(v.x/530.)))-.5)-knot*.58;
    vec3 col=mix(vec3(.385,.144,.102),vec3(.995,.691,.341),light);
    col+=.085*(h(floor(p))-.5)+.08*smoothstep(.5,.97,n(p*.083));
    float seam=min(v.y,min(d.x,530.-d.x))+.85*grain;
    col*=.28+.72*smoothstep(1.,5.,seam);
    col+=vec3(.31,.209,.136)*(1.-smoothstep(0.,2.,abs(v.y-5.)));
    vec2 nail=vec2(min(abs(d.x-18.),abs(d.x-512.)),abs(v.y-40.)-20.);
    float dist=length(nail);
    col*=.38+.62*smoothstep(4.,8.,dist);
    col=mix(col,vec3(.997,.714,.419),.66*(1.-smoothstep(2.,4.,length(nail+vec2(1.1,1.4)))));
    return col;
}
void fragment(){
    vec2 p=UV*vec2(1280.,800.);
    float edge=abs(p.x-640.)-531.-.077*p.y;
    float bottom=p.y-618.+sin(p.x*.035)*.84;
    float dx=max(edge,bottom);
    vec3 col;
    if(dx>=0.) {
        vec2 w=bottom>=0.?vec2(p.x+121.,bottom):vec2(p.y,edge);
        col=plank(w);
        col+=vec3(.226,.139,.08)*(1.-smoothstep(0.,13.,dx));
        col*=.84+.14*smoothstep(0.,1.,sin(p.x*.02+p.y*.014));
    } else {
        vec2 q=p*vec2(.012,.023);
        float t=tide*.62;
        float swell=n(q*.38+vec2(t*.17,-t*.3));
        float ripple=n(q*vec2(.5,.72)+vec2(.0,1.)*(swell-.15*t));
        float sparkle=n(q*vec2(.94,1.75)+vec2(t*.45,t*.86)+vec2(ripple,swell)*1.47);
        float stria=n(q*vec2(.66,4.)+vec2(-t*.13,.53*t)+vec2(1.,1.)*swell*3.16);
        float glint=sparkle*.5+ripple*.15+.35*stria;
        float horizon=clamp(.76-p.y*.00145+.62*(swell-.5),0.,1.);
        vec3 base=mix(vec3(.047,.245,.298),vec3(.157,.689,.636),horizon);
        base+=vec3(.07,.105,.087)*(ripple-.5);
        base+=vec3(.106,.142,.117)*smoothstep(.51,.66,glint);
        base+=vec3(.088,.133,.123)*smoothstep(.647,.744,glint);
        base+=.06*(sparkle-.5)+.018*(h(floor(p))-.5);
        float ray=clamp(1.-abs(p.x-880.+.44*p.y)*.00192-UV.y*1.53,0.,1.);
        float path=pow(ray,1.53);
        col=mix(base,vec3(1.,.652,.296),path*(.7+.55*(swell-.5)));
        col+=path*(.43+.67*smoothstep(.46,.71,stria)) * vec3(.62,.45,.21);
        col+=vec3(1.,.885,.65)*smoothstep(.65,.78,glint)*(.12+path*2.);
        float tide_edge=dx+28.*ripple+9.*sin(p.x*.031+t+p.y*.027)+15.*stria;
        float foam=(1.-smoothstep(.5,7.,abs(tide_edge-2.)))*.38;
        foam+=.21*(1.-smoothstep(.5,3.,abs(tide_edge+14.)));
        col*=.6+.4*smoothstep(-16.,34.,-tide_edge);
        col=mix(col,vec3(.753,.912,.816),foam*smoothstep(.29,.63,stria));
        col*=.58+.42*smoothstep(0.,11.,-dx);
    }
    float corners=length((p-vec2(640.,360.))/vec2(850.,563.));
    col*=1.-.38*smoothstep(.66,1.18,corners);
    col*=1.-.4*smoothstep(634.,795.,p.y);
    COLOR=vec4(col,1.);
}
"""
const CREAM=Color("ffedcb")
const LIGHT=Color("fac972")
const RED=Color("c94924")
const LEAF=[Color("48613c"),Color("6b8e3a"),Color("88ae41"),Color("b2be48")]
const PILES=[Vector2(116,132),Vector2(1164,132),Vector2(73,595),Vector2(1207,595)]
var shader_mat=ShaderMaterial.new()
var glitter:Control
var clock=0.
var _seed=RandomNumberGenerator.new()

func _ready():
	size=Vector2(1280,800)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var surface=ColorRect.new()
	surface.size=size
	surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shader_mat.shader=Shader.new()
	shader_mat.shader.code=TIDE
	surface.material=shader_mat
	add_child(surface)
	glitter=Control.new()
	glitter.size=size
	glitter.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(glitter)
	glitter.draw.connect(_ripples)
	var deck=Control.new()
	deck.size=size
	deck.mouse_filter=Control.MOUSE_FILTER_IGNORE
	deck.draw.connect(_deck.bind(deck))
	add_child(deck)
	
func step(t):
	clock=t
	shader_mat.set_shader_parameter("tide",t)
	glitter.queue_redraw()

func _ripples():
	var c=glitter
	for j in 84:
		var p=Vector2(883+sin(j*4.753+clock*.34)*(57.+j*3.3),11+j*13%182)
		var a=sin(clock*1.78+j*6.15)
		if a<-.65:continue
		c.draw_line(p,p+Vector2(6.+(j*17)%28,0),Color(CREAM,.49+.35*a),1.4+j%4*.63,true)
		if a>.91 and j%4==0:
			c.draw_line(p-Vector2(0,6),p+Vector2(0,6),Color(CREAM,.61),2.,true)
	for j in 6:
		var u=fposmod(clock*36.+j*99,1850.)-820.
		var p=Vector2(u+122.,490+sin(.007*u)*33.+71.*sin(j*4.2)+23.*sin(j*7.))
		if p.x<100 or p.x>1130:continue
		c.draw_set_transform(p,cos(u*.007)*.21+sin(.2*j+clock*3.)*.051,Vector2(1.,.9))
		var wiggle=3.6*sin(5.*clock+j*2.)
		var color=Color("063e4d88")
		c.draw_colored_polygon(PackedVector2Array([Vector2(-35,wiggle-8),Vector2(-25,wiggle-1),Vector2(-4,-7),Vector2(10,-7),Vector2(22,-3),Vector2(25,1),Vector2(20,5),Vector2(3,7),Vector2(-9,6),Vector2(-25,wiggle+2),Vector2(-38,wiggle+11),Vector2(-32,wiggle)]),color)
		c.draw_line(Vector2(0,-5),Vector2(14,-3),Color("98e0bd45"),2.,true)
	c.draw_set_transform(Vector2.ZERO)
	for j in 40:
		var y=161.+fposmod(37*j+clock*8.,423.)
		var side=-1 if j%2 else 1
		var p=Vector2(640+side*(488.+.06*y+24.*sin(j*1.15+clock*.74)),y)
		c.draw_arc(p,2.+j%4,0.,TAU*.86,16,Color("d3ffe582"),1.4,true)
		c.draw_circle(p+Vector2(-1,-2),.95,Color("fffce6a0"))

func _deck(c):
	_seed.seed=3078
	_coil(c,Vector2(140,690),80.)
	_coil(c,Vector2(1235,287),49.)
	for p in PILES:_pile(c,p)
	_star(c,Vector2(1188,660),36.,.32)
	_star(c,Vector2(1131,690),19.,-.25)
	_shell(c,Vector2(1216,499),20.,-.68)
	_shell(c,Vector2(263,639),21.,.17)
	_shell(c,Vector2(295,648),11.,-.76)
	_branch(c,Vector2(-21,517),-.86,1.)
	_branch(c,Vector2(1319,367),2.2,.78)
	_branch(c,Vector2(1293,57),2.74,.88)
	_branch(c,Vector2(16,50),.58,.815)

func _pile(c,p):
	c.draw_set_transform(p)
	c.draw_circle(Vector2(-13,31),68,Color("112f2583"),true,-1.,true)
	c.draw_circle(Vector2(-11,23),64,Color("16372e8a"),true,-1.,true)
	for j in range(27,0,-4):
		c.draw_circle(Vector2(0,j),59.,Color("66312a") if j>15 else Color("99502b"),true,-1.,true)
	for y in [30,20,10]:
		c.draw_arc(Vector2(0,y),60.,0.,PI,45,Color("632f24"),12.,true)
		c.draw_arc(Vector2(0,y),60.,0.,PI,45,Color("d78a46"),8.,true)
		for j in 16:
			var a=Vector2.from_angle(j*.189+.043)
			c.draw_line(a*56+Vector2(0,y),a.rotated(.052)*64+Vector2(0,y),Color("efb657"),4.,true)
	c.draw_circle(Vector2.ZERO,60,Color("572d23"),true,-1.,true)
	c.draw_circle(Vector2.ZERO,57,Color("cf7c40"),true,-1.,true)
	c.draw_circle(Vector2.ZERO,51,Color("eda859"),true,-1.,true)
	c.draw_arc(Vector2.ZERO,53.,PI*1.13,PI*1.88,28,Color("ffcb73"),4.,true)
	var center=Vector2(_seed.randf_range(-6,6),_seed.randf_range(-7,7))
	for j in range(6,51,6):
		var points=PackedVector2Array()
		for i in 34:
			var a=i*TAU/33.
			points.append(center*(1.-j/55.)+Vector2.from_angle(a)*(j+sin(a*4.+j*.1)*1.14+.41*sin(a*7.-.14*j)))
		c.draw_polyline(points,Color("b75f3097"),2.,true)
	for i in 4:
		var a=_seed.randf()*TAU
		c.draw_line(Vector2.from_angle(a)*58.,Vector2.from_angle(a+.055)*(22.+i*9.),Color("733824"),2.1,true)
	c.draw_circle(Vector2(1,2),8.,Color("7f3c27"),true,-1.,true)
	c.draw_circle(Vector2.ZERO,6.,Color("493938"),true,-1.,true)
	c.draw_arc(Vector2.ZERO,4.,PI,TAU,12,Color("ffe2a1"),2.,true)
	c.draw_set_transform(Vector2.ZERO)

func _coil(c,p,r):
	c.draw_set_transform(p,-.43,Vector2(1,.82))
	for j in range(6):
		var radius=r-j*r*.12
		c.draw_arc(Vector2(0,4.),radius,.09,TAU+.05,48,Color("522b21"),12.,true)
		c.draw_arc(Vector2.ZERO,radius,0.,TAU,48,Color("cd803e"),8.,true)
		c.draw_arc(Vector2.ZERO,radius-2,0.,TAU,48,Color("e8a94e"),4.,true)
		for i in int(radius*.79):
			var a=Vector2.from_angle(i*8./radius)
			c.draw_line(a*(radius+3),a.rotated(.056)*(radius-3),Color("ffc863"),3.,true)
	c.draw_set_transform(Vector2.ZERO)

func _star(c,p,r,angle):
	c.draw_set_transform(p,angle,Vector2.ONE*r)
	var ring=PackedVector2Array()
	for j in 10:ring.append(Vector2.from_angle(j*PI/5.)*(1. if j%2==0 else .43))
	c.draw_colored_polygon(ring,Color("cb4825"))
	for j in 5:
		var a=Vector2.from_angle(j*TAU/5)
		c.draw_line(Vector2.ZERO,a*.85,Color("ed6e37"),.25,true)
		c.draw_circle(a*.88,.11,Color("ef7d41"))
		for k in 3:c.draw_circle(a*(.19+k*.22),.06,Color("ffc16e"))
	c.draw_set_transform(Vector2.ZERO)

func _shell(c,p,r,angle):
	c.draw_set_transform(p,angle,Vector2.ONE*r)
	c.draw_arc(Vector2.ZERO,.65,PI*.224,PI*.776,14,Color("934931"),.62,true)
	for j in 10:
		var a=Vector2.from_angle(PI*(.243+.059*j))
		c.draw_line(Vector2.ZERO,a,Color("ebac79"),.213,true)
		c.draw_line(Vector2.ZERO,a*.94,Color("fedca1"),.126,true)
		c.draw_circle(a*.96,.09,Color("fff0c9"))
	c.draw_set_transform(Vector2.ZERO)

func _branch(c,p,angle,scale_factor):
	c.draw_set_transform(p,angle,Vector2.ONE*scale_factor)
	c.draw_line(Vector2.ZERO,Vector2(167,0),Color("654b27"),6.,true)
	for i in range(12):
		var a=(.35+.97*_seed.randf())*(1. if i%2 else -1.)
		var d=Vector2.from_angle(a)
		var start=Vector2(i*13.,0.)
		var finish=start+d*(74.-i*2.7)
		var across=d.orthogonal()*(19.-.61*i)
		var m=start.lerp(finish,.47)
		var shape=PackedVector2Array([start,m+across*.84,m.lerp(finish,.4)+across*.76,finish,m.lerp(finish,.46)-across*.78,m-across])
		c.draw_colored_polygon(shape,LEAF[i%4])
		c.draw_colored_polygon(PackedVector2Array([start,m-across,m.lerp(finish,.46)-across*.78,finish]),Color("1d492a74"))
		c.draw_line(start,finish,Color("cdd56da9"),1.45,true)
	for j in 3:
		var q=Vector2(78+j*24,21*sin(j*1.68))
		c.draw_circle(q,12.,Color("bc351d"),true,-1.,true)
		c.draw_circle(q+Vector2(2,-3),10.,Color("f36924"),true,-1.,true)
		c.draw_circle(q+Vector2(5,-6),3.,Color("ffdb73"))
	c.draw_set_transform(Vector2.ZERO)
