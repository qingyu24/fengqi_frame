shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 p;

float hash(vec2 q) {
	vec3 h=fract(q.xyx*vec3(.1031,.1030,.0973));
	h+=dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}
float noise(vec2 q) {
	vec2 b=floor(q);
	vec2 d=fract(q);
	d=d*d*(3.-2.*d);
	return mix(mix(hash(b),hash(b+vec2(1,0)),d.x),mix(hash(b+vec2(0,1)),hash(b+1.),d.x),d.y);
}
void vertex() {
	p=VERTEX;
}

// Per-cell seeds control crumb size, anisotropy and darkening under the lip.
// Both cut faces sample the same coordinates in the unsliced loaf.
float crumb(vec2 q) {
	vec2 cell=floor(q);
	float t=hash(cell);
	vec2 f=fract(q)-.5-.215*(vec2(hash(cell+4.17),hash(cell+18.13))-.5);
	float r=length(f*vec2(1.37-t*.46,.94+t*.35));
	float a=.105+.212*t;
	return (1.-smoothstep(a*.5,a,r))*smoothstep(.12,.59,t)*(.61+.35*smoothstep(-a,a,f.y))
		-.195*smoothstep(a*.73,a,r)*(1.-smoothstep(a,a*1.34,r))*(1.-smoothstep(-a,a,f.y));
}
void fragment() {
	vec2 q=COLOR.r>.5?p.xz*(1.31-.61*p.y):vec2(COLOR.b*2.,p.y);
	float detail=1.-smoothstep(.004,.012,max(fwidth(q.x),fwidth(q.y)));
	float grit=mix(.5,hash(floor(q*171.)),.32+.68*detail);
	float rough=noise(q*21.);
	float gold=noise(q*4.56);
	vec3 c;
	if(COLOR.r>.5) {
		vec2 local=mat2(vec2(.905,-.425),vec2(.425,.905))*p.xz;
		float r=length(local);
		float cut=local.x+.204*local.y*local.y+.027*(rough-.5)+.006*(grit-.5);
		float sash=(fract(cut/.464+.5)-.5)*.464;
		float top=smoothstep(.204,.346,p.y);
		float strength=(1.-smoothstep(.57,.89,r))*top;
		float edge=abs(sash)-.077*strength;
		float seam=(1.-smoothstep(-.018,.007,edge))*strength;
		float bark=(1.-smoothstep(.0,.094,abs(edge-.029)))*strength;
		float toast=clamp(.31+.26*top+.41*bark+.49*(gold-.5)+.27*(rough-.5),0.,1.);
		c=mix(vec3(.945,.621,.239),vec3(.531,.154,.054),pow(toast,1.71));
		c=mix(c,vec3(.556,.191,.048),.89*(1.-smoothstep(.034,.136,p.y)));
		float cracks=noise(vec2(local.y*44.,sash*16.));
		float dough=clamp(.27*rough+.37*cracks+.34*gold+.32*smoothstep(-.068,.045,sash),.0,1.);
		vec3 split_gold=mix(vec3(.713,.263,.073),vec3(1.,.847,.482),dough);
		c=mix(c,split_gold,seam);
		float flour=smoothstep(.483,.865,.51*noise(q*8.52)+.19*grit+.22*rough+.119*top);
		c=mix(c,vec3(1.,.913,.762),.78*flour*(1.-.85*seam));
		c*=.932+.095*grit+.041*rough-.17*step(.963,grit)*step(.59,rough);
		c*=mix(vec3(.824,.721,.52),vec3(1.),smoothstep(.173,.41,p.y)*top);
		c*=COLOR.g;
		ROUGHNESS=.69;
		SPECULAR=.22;
	} else {
		vec2 u=vec2(COLOR.b*2.,p.y);
		u+=.018*vec2(rough,noise(u*15.))+.002*grit;
		u.y+=.075*sin(u.x*3.)+.018*cos(u.x*17.);
		u.x+=.055*cos(u.y*9.);
		float holes=.695*crumb(u*vec2(7.3,9.2)+1.32)+.59*crumb(u*vec2(14.,19.))+.39*crumb(u*31.1);
		c=vec3(1.,.91,.695)*(.932+.128*grit+.043*gold);
		c-=max(-.23,holes)*vec3(.38,.55,.491);
		c=mix(vec3(.77,.357,.087),c,smoothstep(.023,.117,COLOR.g+.044*(rough-.5)));
		ROUGHNESS=.95;
		SPECULAR=.07;
	}
	ALBEDO=OUTPUT_IS_SRGB?c*.865:pow(max(c,vec3(.0)),vec3(2.2));
}
