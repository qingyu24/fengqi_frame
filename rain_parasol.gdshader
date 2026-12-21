shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never, specular_schlick_ggx;
uniform vec4 cloth:source_color=vec4(.036,.52,.65,1.);
uniform float offset=0.;
uniform float pattern=0.;
uniform vec3 guest_head=vec3(0.,-100.,0.);
uniform vec3 head=vec3(0.);
varying vec2 screen_delta;
varying vec3 guest_delta;

void vertex() {
	guest_delta=(MODELVIEW_MATRIX*vec4(VERTEX-guest_head,0.)).xyz;
	screen_delta=(MODELVIEW_MATRIX*vec4(VERTEX-head,0.)).xy;
}

void fragment(){
	float r=UV.y;
	float u=fract(UV.x)-.5;
	float arc=abs(u);
	float alt=mod(floor(UV.x),2.);
	float s=sin(3.14159*(u+.5));
	float piping=smoothstep(.460,.489,arc);
	float ribbon=1.-smoothstep(.041,.049,abs(r-.926));
	float hem=smoothstep(.978,.988,r);
	vec3 ivory=vec3(1.,.868,.58);
	vec3 sun=vec3(1.,.503,.064);
	vec3 glaze=mix(cloth.rgb,ivory,.02+alt*.144);
	glaze*=.82+.18*s;
	glaze=mix(glaze,ivory,.09*(1.-r));
	glaze=mix(glaze,cloth.rgb*.52,.84*piping);
	glaze=mix(glaze,ivory,ribbon);
	glaze=mix(glaze,sun,hem);
	vec2 daisy=vec2(u*.92,(r-.685)*1.42);
	float a=atan(daisy.y,daisy.x+.0001);
	float d=length(daisy);
	float stamp=1.-smoothstep(.124,.142,d-.026*cos(6.*a));
	float button=1.-smoothstep(.043,.063,d);
	vec3 emblem=ivory;
	vec3 centre=sun;
	if (pattern>.5 && pattern<1.5){
		stamp=1.-smoothstep(.102,.132,d-.043*sin(5.*a));
		button=1.-smoothstep(.047,.06,d);
		emblem=mix(sun,ivory,.5);
	}
	if (pattern>1.5){
		float fruit=length(daisy-vec2(0.,.023));
		stamp=1.-smoothstep(.104,.128,fruit);
		button=1.-smoothstep(.071,.09,fruit);
		centre=vec3(1.,.186,.023);
		float stem=1.-smoothstep(.023,.052,length((daisy+vec2(-.038,.116))*vec2(.65,1.)));
		glaze=mix(glaze,vec3(.219,.54,.061),stem);
	}
	float dots=1.-smoothstep(.015,.034,length(vec2(arc-.25,(r-.81)*1.2)));
	glaze=mix(glaze,emblem,max(stamp,dots));
	glaze=mix(glaze,centre,button);
	float shimmer=fract((TIME+offset)*.44+floor(UV.x)*.38);
	vec2 drops=vec2((u-.29*sign(sin(floor(UV.x)+offset+.1)))*.71,r-.24-.68*shimmer*shimmer);
	float drop=1.-smoothstep(.015,.032,length(drops));
	glaze=mix(glaze,vec3(.86,.985,1.),.72*drop);
	float safe=smoothstep(.212,.61,length(screen_delta));
	safe*=mix(1.,smoothstep(.28,.665,length(guest_delta.xy)),smoothstep(-.36,.1,guest_delta.z));
	float printed=max(max(max(piping,ribbon),hem),max(stamp,drop));
	float thick=.772+.122*alt;
	ALPHA=mix(.07,.993*mix(thick,1.,printed),safe);
	ALBEDO=glaze;
	if(!FRONT_FACING){NORMAL=-NORMAL; ALPHA*=.26;}
	ROUGHNESS=.5;
	SPECULAR=.22;
	EMISSION=.09*glaze;
}
