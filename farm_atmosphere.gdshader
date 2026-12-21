shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform float brightness = 1.0;
uniform float opacity = 1.0;
uniform bool lantern = false;

void fragment() {
	vec3 pigment = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		pigment = pow(pigment,vec3(2.2));
	}
	float a=COLOR.a;
	if(lantern){
		float r=length(UV-vec2(.5))*2.;
		float glow=max(0.,1.-r);
		float heart=1.-smoothstep(.056,.169,r);
		pigment=mix(vec3(1.,.535,.061),vec3(1.,.964,.541),glow);
		a=.53*glow*glow+heart;
		pigment*=1.+heart*2.;
	}
	ALBEDO=pigment*brightness;
	ALPHA=clamp(a*opacity,0.,1.);
}
