shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// One draw surface per moving part. UV.x selects the finish of a vertex.
uniform float glaze = 1.0;
uniform float simmer = 0.0;
uniform float chop = 0.0;
varying vec3 object_position;
float grain(vec3 p){
	vec3 v=fract(p*.1031);
	v+=dot(v,v.yzx+33.33);
	return fract((v.x + v.y) * v.z);
}
void vertex() {
	object_position=VERTEX;
	if(UV.y>.5){
		float f=smoothstep(UV.y-1.,UV.y,chop);
		float sign_z=mod(floor(UV.y+.5),2.)>.5?1.:-1.;
		VERTEX.x-=.139*f;
		VERTEX.y+=.147*sin(f*3.141593);
		VERTEX.z+=.157*sign_z*f;
	}
	if (UV.x>2.5 && UV.x<3.5) {
		VERTEX.y+=simmer*(.007*cos(VERTEX.x*9.+TIME*2.6)+.005*sin(VERTEX.z*13.-TIME*3.));
	}
}
void fragment(){
	vec3 col=COLOR.rgb;
	float finish=UV.x;
	float gloss=.35;
	float roughness=.61;
	float metal=0.;
	float angle=clamp(dot(NORMAL,VIEW),0.,1.);
	float edge=(1.-angle)*(1.-angle);
	if (finish>.5 && finish<1.5) {
		// A warm, fine-grain crust, baked from pale dough.
		float n=grain(floor(object_position*137.));
		float toast=grain(floor(object_position*49.+n*.42));
		col=mix(vec3(1.,.846,.655),col,glaze);
		col*=.947+.083*n+.037*toast;
		col*=1.-.22*step(.92,n)*step(.61,toast);
		roughness=.43;
		gloss=.41;
	} else if(finish>1.5 && finish<3.5) {
		roughness=finish<2.5?.31:.235;
		gloss=.51;
		col+=edge*vec3(.068,.045,.024);
	} else if (finish>3.5 && finish<4.5) {
		metal=.67;
		roughness=.29;
		gloss=.58;
	} else if (finish>4.5) {
		gloss=.24;
		roughness=.46;
	}
	ALBEDO=OUTPUT_IS_SRGB?col*.894:pow(max(col,vec3(.0)),vec3(2.2));
	SPECULAR=gloss;
	ROUGHNESS=roughness;
	METALLIC=metal;
}
