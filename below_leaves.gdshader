shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, cull_back, fog_disabled, shadows_disabled;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;

// A flat print of the actual pose only where solid scenery sits in front.
// Test the entire body's near side, not the current vertex, so the brim
// and the back of the head cannot print over each other.
varying flat float front;
void vertex() {
	front=-(MODELVIEW_MATRIX*vec4(0.,1.19,0.,1.)).z-1.32;
}
void fragment(){
	float z=textureLod(scene_depth,SCREEN_UV,0.).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	z=z*2.-1.;
	#endif
	vec4 view=INV_PROJECTION_MATRIX*vec4(0.,0.,z,1.);
	float behind=front+view.z/view.w;
	if(behind<.04)discard;
	ALBEDO=mix(vec3(.96,.48,.069),vec3(1.,.73,.233),smoothstep(0.,1.26,behind));
	ALPHA=.86;
}
