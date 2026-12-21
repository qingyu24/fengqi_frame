shader_type spatial;
render_mode unshaded;
uniform float heat=.4;
uniform float t=0.;
uniform float base=.453;
void vertex(){
	float y=max(VERTEX.y-base,0.);
	float wave=sin(VERTEX.x*18.2+t*13.7-.74)*.16+cos(VERTEX.z*6.2-t*17.2)*.119;
	VERTEX.x+=wave*y*.51+.027*sin(y*17.+t*8.+VERTEX.x*8.)*smoothstep(.0,.128,y);
	VERTEX.y+=y*(-1.+(.12+heat*1.164)*(1.+wave));
}
void fragment(){
	vec3 v=COLOR.rgb;
	if(!OUTPUT_IS_SRGB)v=pow(v,vec3(2.2));
	float f=.52+.77*heat+.052*sin(t*14.);
	ALBEDO=v*f+vec3(.23,.066,.003)*pow(heat,4.);
}
