// Camera-space anchors. Positive depth, radius measured at the subject.
global uniform vec4 lane_eye;
global uniform vec4 lane_walker;
global uniform vec4 lane_friend;
global uniform vec4 lane_turn;

float lane_gap(vec3 v, vec4 at) {
	if (at.w<=0.0 || at.z+v.z<0.14) return 0.;
	vec2 delta = v.xy*at.z-at.xy;
	return (1.-smoothstep(.53,1.,dot(delta,delta)/(at.w*at.w)))*smoothstep(.14,.54,at.z+v.z);
}
bool lane_hide(vec3 eye, vec3 v, vec2 pixel) {
	vec3 offset=eye-lane_eye.xyz;
	if (lane_eye.w==0. || dot(offset,offset)>.001) return false;
	v.xy/=max(.01,-v.z);
	float cut=max(lane_gap(v,lane_walker),max(lane_gap(v,lane_friend),lane_gap(v,lane_turn)));
	if (lane_turn.w>0.) cut=max(cut,lane_gap(v,mix(lane_walker,lane_turn,.5)));
	if (cut<=0.) return false;
	return cut>fract(52.982*fract(dot(floor(pixel),vec2(.06711056,.00583715))));
}
