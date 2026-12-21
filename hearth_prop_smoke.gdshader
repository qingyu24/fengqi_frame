shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
// Soft steam wisps are batched on a single quad anchored just above
// the food. Stop their movement with the rest of the cookery clock.
uniform float t;
uniform float hot;
uniform float spice;
void fragment(){
	float y=1.-UV.y;
	float x=UV.x-.5;
	float a=0.;
	for(int i=0;i<4;i++){
		float j=float(i);
		float u=fract(.31*t+.271*j);
		float root=(j-1.5)*.203;
		float drift=.058*sin(t*2.5+j*2.+y*6.)+.049*sin(t*.91+j*.7+y*13.);
		float v=x-(root+drift*(.6+y)+y*.05);
		float d=length(vec2(v*mix(17.,9.,y),(y-u)*3.1));
		a+=exp2(-d*d*2.5)*sin(3.14159*u);
	}
	float edge=smoothstep(0.,.12,y)*(1.-smoothstep(.68,1.,y));
	ALBEDO=mix(vec3(1.,.966,.85),vec3(1.,.76,.34),spice);
	ALPHA=a*edge*hot*.39;
}
