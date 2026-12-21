shader_type spatial;
render_mode unshaded, fog_disabled;
uniform vec3 tint:source_color;
uniform float t;
uniform vec2 boat;
uniform float rising;
uniform float underway;
varying vec2 p;

float hash(vec2 a) {
	vec3 r = fract(a.xyx * vec3(.1013,.1027,.0973));
	r += dot(r, r.yzx + 33.33);
	return fract((r.x + r.y)*r.z);
}
float grain(vec2 a) {
	vec2 i=floor(a), f=fract(a);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment() {
	float w=grain(p*vec2(.88,5.)+vec2(t*.34,-t*.72));
	float v=grain(p*vec2(2.3,10.)-vec2(t*.46,-t*.659));
	float r=w*.64+v*.36;
	float dist=max(0.,CAMERA_POSITION_WORLD.z-p.y);
	float dx=p.x-CAMERA_POSITION_WORLD.x;
	float rippled=dx-.22*dist+(r-.5)*(.6+.66*dist);
	float shimmer=pow(max(0.,1.-abs(rippled)/(dist*.15+.35)),2.);
	vec3 dark=vec3(.003,.009,.057);
	vec3 light=vec3(.024,.069,.219);
	vec3 color=mix(dark,light,clamp(r*.44+dist*.014,0.,1.));
	color+=.26*vec3(.05,.12,.13)*smoothstep(.52,.9,r);
	color+=shimmer*mix(tint,vec3(1.,.88,.8),.38)*(.084+.717*smoothstep(.56,.8,v));
	color+=vec3(.32,.7,.9)*smoothstep(.83,.929,r);
	vec2 rel=p-boat;
	float streak=abs(rel.x+(w-.5)*(.7+abs(rel.y)*.51));
	float shine=exp(-1.8*streak-.41*abs(rel.y-.36));
	color+=shine*tint*(.35+smoothstep(.46,.86,v));
	float ring=abs(length(rel*vec2(1.,.85))-.91-.022*sin(t*3.)-.048*w);
	float stern=abs(abs(rel.x)-.553-.303*rel.y+.05*sin(rel.y*5.-t*5.)+.05*w);
	float wake=(1.-smoothstep(.0,.12,stern))*smoothstep(.23,.64,rel.y)*(1.-smoothstep(.3,5.,rel.y));
	color+=mix(tint,vec3(.93,.96,1.),.55)*(.21*(1.-smoothstep(.0,.071,ring))+underway*wake*(.27+v*.48));
	color+=tint*.16*rising;
	if(OUTPUT_IS_SRGB){color=pow(color,vec3(.4545));}
	ALBEDO=color;
}
