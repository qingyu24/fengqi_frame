shader_type spatial;
#include "res://sightline.gdshaderinc"
uniform vec3 paint : source_color;
uniform bool palette=false;
uniform float glow=0.;
void vertex(){
	if (palette && !OUTPUT_IS_SRGB) {
		COLOR.rgb=mix(pow((COLOR.rgb+vec3(.055))/1.055,vec3(2.4)),COLOR.rgb/12.92,lessThanEqual(COLOR.rgb,vec3(.04045)));
	}
}
void fragment(){
	if(lane_hide(CAMERA_POSITION_WORLD,VERTEX,FRAGCOORD.xy)) discard;
	ALBEDO=palette?COLOR.rgb:paint;
	EMISSION=glow*paint;
	ROUGHNESS=.86;
	SPECULAR=.22;
}
