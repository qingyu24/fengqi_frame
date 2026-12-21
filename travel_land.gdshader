shader_type spatial;
render_mode diffuse_burley, specular_disabled;
uniform vec3 ground : source_color = vec3(.42,.66,.23);
uniform vec3 road : source_color = vec3(.84,.66,.36);
uniform vec2 origin = vec2(0.0);
uniform bool ocean = false;
uniform float bend = 0.;
varying vec3 pos;
float hash(vec2 uv){
	uv=fract(uv*vec2(123.34,456.21));
	uv+=dot(uv,uv+45.32);
	return fract(uv.x*uv.y);
}
float noise(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 p=pos.xz-origin;
	float a=noise(p*.75);
	float b=noise(p*3.5);
	float grain=noise(p*13.);
	if(ocean){
		// Fixed in world metres. Caustics, cloud patches and short sun glints
		// keep their apparent scale when the bank camera changes direction.
		float wave=noise(vec2(2.1,5.7)*p+vec2(TIME*.34,TIME*.62));
		float crest=noise(p*vec2(1.15,6.8)+vec2(-TIME*.23,TIME*.32)+b*.84);
		float calm=smoothstep(.12,.91,.77*a+.23*b);
		vec3 deep=vec3(.012,.165,.221);
		vec3 jade=vec3(.066,.354,.347);
		vec3 water=mix(deep,jade,calm);
		float shimmer=smoothstep(.79,.89,wave)*smoothstep(.43,.75,crest);
		float fleck=smoothstep(.845,.96,crest)*smoothstep(.48,.8,b);
		ALBEDO=water*(.94+.08*wave+.047*crest)+vec3(.026,.046,.047)*smoothstep(.53,.82,crest);
		ALBEDO+=vec3(.82,.94,.72)*(shimmer*.32+fleck*.18);
		ROUGHNESS=.83;
	}else{
		float path=min(abs(p.y-.31-bend*sin(p.x*.636)+.22*sin(p.x*1.5)),abs(p.x+.24*sin(p.y*1.7)));
		path+=(b-.5)*.44+(grain-.5)*.23;
		vec3 soil=mix(road,ground,smoothstep(.97,1.44,path));
		ALBEDO=soil*(.452+.54*a+.25*b+.078*grain)*mix(.57,1.,smoothstep(-3.51,-1.55,p.y));
		if(OUTPUT_IS_SRGB) ALBEDO*=.824;
		ROUGHNESS=.94;
	}
}
