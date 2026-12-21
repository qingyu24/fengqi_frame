shader_type spatial;
render_mode cull_disabled;
uniform vec3 soil : source_color;
uniform vec3 moss : source_color;
uniform float floor_id;
uniform bool altar;
varying vec2 xy;
void vertex(){
	xy=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
}
float hash(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*vec3(.1231,.1032,.1331));
	q+=dot(q,q.yzx+33.3);
	return fract((q.x+q.y)*q.z);
}
float grain(vec2 p) {
	vec2 g=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(g),hash(g+vec2(1.,0.)),f.x),mix(hash(g+vec2(0.,1.)),hash(g+1.),f.x),f.y);
}
void fragment(){
	vec2 p=xy+floor_id*17.5;
	float fine=grain(p*11.);
	float strata=grain(p*.73)*.53+grain(p*2.7)*.32+fine*.15;
	float a=abs(xy.x+xy.y*.55-1.63);
	float trail=1.-smoothstep(.87,3.7,a+strata*2.);
	float edge=max(abs(xy.x)/10.,abs(xy.y)/7.55);
	float bloom=smoothstep(.49,.78,strata)*smoothstep(.34,1.1,edge);
	vec3 base=mix(soil,moss,bloom);
	base*=.61+strata*.66+fine*.091;
	base+=soil*trail*.22;
	base*=1.-smoothstep(.61,1.,edge)*.59;
	if(altar) {
		vec2 u=xy-vec2(.2,-1.62);
		float r=length(u);
		float radial=abs(fract(atan(u.y,u.x)*1.91)-.5);
		float ring=min(abs(r-3.76),abs(r-3.40));
		float seal=(1.-smoothstep(.009,.036,ring))+(1.-smoothstep(.012,.031,radial))*step(3.43,r)*step(r,3.75);
		base+=moss*seal*.22;
	}
	ALBEDO=base;
	ROUGHNESS=.91;
}
