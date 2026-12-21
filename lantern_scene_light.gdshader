shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never,fog_disabled;
uniform float t;
varying vec2 p;
void vertex(){
	p=VERTEX.xz;
}
void fragment(){
	float w=sin(p.y*32.+t*2.43+sin(p.y*5.-t*1.6)*1.66);
	float h=sin(p.y*46.+p.x*2.48+t*2.51)*.5+w;
	float x=abs(UV.x-.5+.081*h+.061*sin(7.4*p.y+t*.69));
	float v=(1.-UV.y)*smoothstep(0.,.261,UV.y);
	float a=max(0.,.93-x*2.);
	vec3 c=COLOR.rgb;
	if(!OUTPUT_IS_SRGB){c=pow(c,vec3(2.2));}
	ALBEDO=c;
	ALPHA=v*a*(a+.36)*(.36+.47*smoothstep(-.1,.81,h));
}
