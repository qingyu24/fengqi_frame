shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform vec2 drift = vec2(0.0,1.0);
uniform float daylight=1.0;
float hash(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.173,.109,.319));
	q+=dot(q,q.yzx+31.);
	return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p){
	vec2 a=floor(p),b=fract(p);
	b=b*b*(3.-2.*b);
	return mix(mix(hash(a),hash(a+vec2(1.,0.)),b.x),mix(hash(a+vec2(0.,1.)),hash(a+1.),b.x),b.y);
}
void fragment(){
	vec2 p=(UV-.5)*vec2(8.46,5.17);
	vec2 c=abs(p)-vec2(2.34,.92);
	float d=length(max(c,vec2(.0)))+min(max(c.x,c.y),0.)-.965;
	float n=noise2(p*2.8);
	float grains=noise2(36.*p);
	d+=n*.19+.073*sin(p.x*3.26+p.y*4.)+sin(p.y*9.+p.x*2.)*.035;
	float edge=d+.058*sin(TIME*2.16+p.y*5.+p.x)+sin(p.x*4.2-TIME)*.045;
	if(edge>.31)discard;
	float foam=1.-smoothstep(.012,.049,abs(edge-.25+.04*n));
	float line=1.-smoothstep(.006,.05,abs(d+.11+.105*sin(TIME*2.+p.x*.76)));
	vec2 flow=p*vec2(4.,5.)-drift*TIME*.77;
	float lens=sin(flow.y*1.55+1.63*sin(flow.x*.69+.85*TIME))+sin(flow.x*1.71+sin(1.48*flow.y-TIME));
	float caustic=pow(1.-clamp(abs(lens)*1.65,0.,1.),3.);
	vec3 dune=mix(vec3(.80,.469,.21),vec3(1.,.82,.46),n*.7+.33*grains);
	float puddle=smoothstep(-.92,-.08,d+noise2(p*1.52)*.29-.17);
	vec3 shore=mix(vec3(.22,.584,.48),vec3(.061,.398,.38),smoothstep(-.22,.28,d));
	vec3 sand=mix(dune,shore,puddle);
	sand+=vec3(.195,.211,.16)*caustic*(.29+.71*puddle);
	sand+=vec3(.38,.51,.41)*line*(.42+.58*grains);
	sand=mix(sand,vec3(.81,.96,.87),foam);
	if(OUTPUT_IS_SRGB)sand=pow(sand,vec3(.45))*.737;
	ALBEDO=sand;
	EMISSION=sand*(.07+.19*(1.-daylight));
	ROUGHNESS=.82;
}
