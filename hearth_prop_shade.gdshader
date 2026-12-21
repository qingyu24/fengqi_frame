shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
void fragment(){
	ALBEDO=OUTPUT_IS_SRGB?vec3(.184,.054,.04):vec3(.027,.008,.003);
	ALPHA=COLOR.a;
}
