extends RefCounted
# Indigo work mat and the ochre kiln wall, both painted at authored scale.
const SURFACE="""
shader_type canvas_item;
render_mode unshaded;
uniform float age=0.;
uniform float wall=0.;
uniform float trace=0.;
float hash2(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.1321,.1699,.1931));
	v+=dot(v,v.yzx+23.17);
	return fract((v.x+v.z)*v.y);
}
float cloud(vec2 p) {
	vec2 q=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash2(q),hash2(q+vec2(1.,0.)),f.x),mix(hash2(q+vec2(0.,1.)),hash2(q+1.),f.x),f.y);
}
float band(float a,float target,float width) {
	return 1.-smoothstep(width,width+.76,abs(a-target));
}
vec3 linen(vec2 p,float grain,float mottled) {
	// Warm cabinet edges under hand-stitched cloth
	float d=640.-abs(p.x-640.);
	float f=cloud(vec2(p.x*.15,p.y*.007));
	float wood=sin(p.x*.72+f*3.+sin(p.y*.031))*.5+.5;
	vec3 result=mix(vec3(.365,.151,.072),vec3(.858,.524,.275),f*.53+.33*wood+.196*mottled);
	float weave=.022*sin(p.x*2.3+p.y*.135)*cos(p.y*2.5);
	float j=mod(floor(p.y/25.),2.);
	vec2 q=vec2(mod(p.x+32.*j,64.)-32.,mod(p.y,25.)-38.);
	float a=mod(length(q),7.);
	float ripple=(band(a,3.,.7)*.064+.011)*(1.-smoothstep(172.,502.,d));
	float edge=d-36.-.9*sin(p.y*.039);
	vec3 mat=mix(vec3(.044,.174,.247),vec3(.1,.397,.431),.52*mottled+.32*cloud(p*.019));
	mat+=weave+ripple;
	mat*=.86+.1*sin(p.x*.019+f*.3)+.09*sin(p.x*.033+p.y*.006);
	mat+=.055*band(edge,6.,5.);
	mat*=1.-.56*band(edge,13.,1.);
	mat=mix(mat,vec3(.955,.717,.365),.84*(.93*band(edge,14.,.9)+.77*band(edge,27.,.66)));
	float hem=band(edge,20.,1.8)*(1.-smoothstep(3.8,4.6,abs(mod(p.y,15.)-7.5)));
	mat=mix(mat,vec3(.991,.784,.501),hem*.82);
	result*=.32+.68*smoothstep(-.5,23.,-edge);
	result=mix(result,mat,smoothstep(-.75,.75,edge));
	result+=.09*grain+.1*band(edge,1.,.9);
	return result;
}
vec3 bricks(vec2 p,float grain,float mottled) {
	vec2 q=p+vec2(67.,8.);
	q+=vec2(5.*mottled,2.*cloud(q*.02))+.6*grain;
	vec2 s=vec2(211.,81.);
	q.x+=mod(floor(q.y/s.y),2.)*s.x*.5;
	float t=hash2(floor(q/s));
	vec2 z=mod(q,s)-s*.5;
	vec2 edge=abs(z)-s*.5+11.;
	float gap=length(max(vec2(0.),edge))+min(max(edge.x,edge.y),0.)-6.+grain*1.7;
	float clouding=cloud(q*.066);
	float grit=grain*.12+.105*clouding;
	vec3 body=mix(vec3(.405,.237,.193),vec3(.755,.432,.283),t*.8+.2*mottled)+grit;
	float bevel=smoothstep(-9.,-.2,gap);
	body+=bevel*mix(vec3(.24,.131,.064),vec3(-.173),smoothstep(-32.,17.,z.y));
	vec3 joint=vec3(.176,.106,.089)+.109*mottled+.051*grain;
	vec3 result=mix(body,joint,smoothstep(-.98,.57,gap));
	float a=p.y-352.+(mottled-.5)*3.+grain;
	result=mix(result,result*vec3(.55,.72,.86),smoothstep(-11.,15.,a+.042*p.x-27.));
	result+=.075*band(a,0.,26.);
	result*=1.-.27*band(a,5.,6.);
	result=mix(result,vec3(.076,.236,.436),band(a,0.,8.)*.88);
	result=mix(result,vec3(.30,.79,.974),band(a,0.,4.3)*(.87+.13*grain));
	result+=vec3(.33,.28,.21)*band(a,-1.,.76);
	result+=vec3(.34,.22,.11)*band(a,0.,2.)*trace;
	return result;
}
void fragment() {
	vec2 p=UV*vec2(1280.,800.);
	float grain=hash2(floor(p))-.5;
	float mottled=cloud(p*.007);
	vec3 c=vec3(0.);
	if(wall<1.)c=linen(p,grain,mottled);
	if(wall>0.)c=mix(c,bricks(p,grain,mottled),wall);
	float glow=sin(p.x*.012+p.y*.007+age*.06);
	float spots=cloud(p*.009+vec2(sin(age*.51)*.072,cos(age*.48)*.045));
	c*=.83+.17*mottled+.17*smoothstep(.176,.918,spots);
	c+=vec3(.094,.073,.037)*smoothstep(.22,.64,glow+spots*.48);
	c*=1.-.43*smoothstep(.51,1.29,length(vec2(1.67,1.76)*(UV-vec2(.49,.46))));
	c=mix(c,vec3(.041,.161,.159),.78*(1.-smoothstep(12.,162.,p.y)));
	c=mix(c,vec3(.041,.161,.159),.85*smoothstep(567.,718.,p.y));
	COLOR=vec4(c,1.);
}
"""
const GLAZE="""
shader_type canvas_item;
render_mode unshaded;
uniform float glimmer=0.;
uniform float hover=0.;
void fragment(){
	vec2 p=(UV-.5)*2.;
	float r=length(p);
	float shine=1.-smoothstep(.0,.194,abs(p.x+p.y*.62-glimmer));
	float reflection=1.-smoothstep(.0,.04,abs(p.x+p.y*.62-glimmer-.21));
	float lip=smoothstep(.54,.81,r)*(1.-smoothstep(.88,.98,r));
	vec2 q=floor(UV*463.);
	float b=fract(dot(q,vec2(.246,.473))*dot(q+2.,vec2(.131,.056)));
	vec3 base=COLOR.rgb+.023*(b-.5);
	base+=vec3(.959,1.,1.)*(.12+.21*hover)*(shine+.48*reflection)*(.18+.82*lip);
	base+=lip*(p.x+p.y*.58)*.092;
	base+=.078*hover;
	COLOR=vec4(base,1.);
}
"""
static func material(code):
	var shader=Shader.new()
	shader.code=code
	var mat=ShaderMaterial.new()
	mat.shader=shader
	return mat
