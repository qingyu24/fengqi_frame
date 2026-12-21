shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform vec4 swim; // Tail phase, dash intensity, twilight, ray.
varying vec3 paint;
varying float glint;

void vertex() {
	float flex=1.0-smoothstep(-0.56,0.19,VERTEX.x);
	float phase=swim.x+VERTEX.x*6.2;
	VERTEX.z+=sin(phase)*flex*flex*(0.115+swim.y*0.093);
	float span=smoothstep(.12,.43,abs(VERTEX.z));
	VERTEX.y+=sin(phase*.81+abs(VERTEX.z)*6.)*span*mix(.034,.136,swim.w);
	// Project the model onto the opaque bay skin along each viewing ray.
	// A thin depth interval preserves front/back ordering without another
	// reflection texture or any change to the island's terrain depth test.
	vec3 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 ray=mix(INV_VIEW_MATRIX[3].xyz-wp,INV_VIEW_MATRIX[2].xyz,PROJECTION_MATRIX[3][3]);
	float height=wp.y-MODEL_MATRIX[3].y;
	float projected=clamp(.019+.088*height,.005,.036);
	wp+=ray*((projected-height)/max(ray.y,.01));
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(wp,1.);
	vec3 n=normalize(mat3(MODEL_MATRIX)*NORMAL);
	float face=max(0.,dot(n,normalize(ray)));
	float sky=clamp(n.y*.56+.44,0.,1.);
	float mask=pow(1.-face,2.);
	vec3 ink=COLOR.rgb*(.524+.418*sky+.10*swim.y);
	ink=mix(ink,vec3(.024,.334,.407),.32-.19*swim.y);
	ink=ink*mix(vec3(1.),vec3(.79,.87,1.10),swim.z);
	paint=mix(ink,vec3(.062,.197,.25),mask*.62);
	paint+=vec3(.32,.92,.95)*swim.z*(.105*sky+.56*mask);
	glint=.5+.5*sin(wp.x*13.+sin(wp.z*5.+TIME*.64)+TIME*2.);
}
void fragment(){
	vec3 c=paint+(1.-swim.z)*vec3(.08,.13,.12)*smoothstep(.73,1.,glint);
	ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
}
