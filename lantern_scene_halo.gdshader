shader_type spatial;
render_mode unshaded,cull_disabled,blend_add,depth_draw_never,fog_disabled;
uniform float t;
void vertex(){
	vec4 pos=MODELVIEW_MATRIX*vec4(VERTEX,1.);
	pos.xy += UV;
	pos.z += length(UV)*.354;
	POSITION=PROJECTION_MATRIX*pos;
}
void fragment(){
	vec3 c=COLOR.rgb;
	if(!OUTPUT_IS_SRGB){c=pow(c,vec3(2.2));}
	vec2 q=(UV2-.5)*2.;
	float s=dot(q,q);
	float outer=max(0.,1.-s);
	ALBEDO=c;
	ALPHA=outer*outer*(.193+.341*exp(-5.*s))*(.91+.09*sin(t*3.+COLOR.g*57.));
}
