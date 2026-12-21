shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pattern : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 tone : source_color;
uniform vec3 trim : source_color;
varying vec3 local;
void vertex(){
	local=VERTEX;
}
float fleck(vec3 a) {
	vec3 p=fract(a*.1031);
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
void fragment() {
	float y=UV2.y;
	float area=UV2.x;
	vec3 base=tone;
	float metallic=0.;
	if (area<.55) {
		base=texture(pattern,UV).rgb;
		if(y<.093){base=mix(trim,tone,.49);}
		if(y<.051){base=mix(vec3(.49,.237,.118),tone,.17);}
	}else if(area<1.62) {
		base=mix(trim,tone,smoothstep(.977,.994,y));
		metallic=.16;
	}else if(area<2.5) {
		base=mix(tone,vec3(1.,.913,.762),.61)*(.581+.419*smoothstep(.14,.95,y));
	}else{
		base=mix(trim,tone,.2+.32*sin(y*3.14159));
		if(abs(y-.117)<.015||abs(y-.883)<.015){base=vec3(.992,.614,.192);metallic=.25;}
	}
	float grit=fleck(floor(local*172.));
	float stripe=sin(local.y*82.+.671*sin(local.x*12.+local.z*8.));
	base*=.975+.039*grit+.013*stripe;
	base*=1.-.19*smoothstep(.983,1.,grit);
	vec3 n=normalize(NORMAL);
	if(dot(n,VIEW)<0.){n=-n;}
	NORMAL=n;
	float rim=pow(1.-max(0.,dot(n,VIEW)),3.);
	ALBEDO=max(base,vec3(.001));
	METALLIC=metallic;
	ROUGHNESS=.245+.045*grit;
	SPECULAR=.483;
	// A broad window and a second, narrower reflection under the glaze.
	float glint=exp(-pow(abs(n.x+.552)*12.,2.))*smoothstep(.28,.64,n.z);
	glint*=smoothstep(.13,.538,local.y)*(1.-smoothstep(.846,.962,local.y));
	EMISSION=vec3(1.,.861,.738)*(rim*.097+glint*.135)+base*.087;
}
