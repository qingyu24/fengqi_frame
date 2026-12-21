shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;

varying flat vec4 params;
void vertex(){
	params=INSTANCE_CUSTOM;
}
void fragment(){
	vec2 p=UV*2.-1.;
	float r=length(p);
	vec3 tint=vec3(.845,1.,.955);
	float alpha;
	if(params.x<.15) {
		// Diffuse pool under a swimming fish.
		tint=vec3(.019,.201,.261);
		alpha=(1.-smoothstep(.21,.99,r));
	}else if(params.x<.50){
		// Taper the two arms of the wake behind the moving head.
		float t=clamp(.5-.5*p.x,0.,1.);
		float edge=abs(p.y)-(.11+.77*sqrt(t));
		alpha=(1.-smoothstep(.013,.089,abs(edge)))*smoothstep(0.,.23,t)*(1.-smoothstep(.25,.97,t));
	}else if(params.x<.82){
		// Broken concentric reflections on an expanding wavefront.
		float band=abs(r-.82-.015*sin(p.x*8.+params.z*6.));
		float dash=sin(p.x*8.+p.y*4.+params.z*6.);
		alpha=(1.-smoothstep(.012,.046+params.w,band))*(.25+.75*smoothstep(-.65,.23,dash));
		tint=mix(vec3(.42,.928,.942),vec3(1.,1.,.89),.62+.33*dash);
	}else{
		alpha=(1.-smoothstep(.67,1.,r));
		tint=mix(vec3(.38,.839,.925),vec3(.951,1.,1.),smoothstep(-.55,.53,p.y));
	}
	ALBEDO=OUTPUT_IS_SRGB?tint:pow(tint,vec3(2.2));
	ALPHA=params.y*alpha;
}
