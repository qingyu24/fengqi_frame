shader_type spatial;
uniform float dusk=0.0;
uniform int season=0;
uniform float rain=0.;
uniform float t=0.;
varying vec3 loc;
float random(vec2 x){
	vec3 a=fract(vec3(x.xyx)*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
void vertex(){loc=VERTEX;}
void fragment(){
	vec3 c=OUTPUT_IS_SRGB?COLOR.rgb:pow(COLOR.rgb,vec3(2.2));
	vec3 lum=vec3(0.);
	if(loc.z< -2.65){
		float leafy=step(c.r*.973,c.g)*step(c.b,c.g);
		if(season==2)c=mix(c,c.grb*vec3(1.3,.78,.52),leafy*.95);
		if(season==3)c=mix(c,vec3(.736,.852,.938),leafy*.74);
		if(season==1)c=mix(c,c*vec3(.65,1.,.91),leafy*.71);
		vec3 night=vec3(.012,.042,.116)+vec3(.024,.054,.083)*c.g;
		vec3 haze=vec3(.496,.647,.665);
		c=mix(c,haze,.22*rain);
		c=mix(c,night,dusk);
		lum=mix(vec3(.064,.078,.102),vec3(.018,.056,.095),dusk);
		vec2 uv=SCREEN_UV*vec2(1.5,1.);
		if(rain>.5){
			vec2 cell=(uv*vec2(73.,11.))+vec2(-uv.y*3.,-t*5.9);
			vec2 local=fract(cell)-.5;
			float drop=smoothstep(.85,1.,random(floor(cell)));
			drop*=1.-smoothstep(.05,.29,length(local*vec2(1.9,.74)));
			lum+=drop*.65;
		}else if(dusk>.01&&season!=3){
			vec2 cell=uv*vec2(17.,11.);
			vec2 id=floor(cell);
			float a=random(id);
			vec2 local=fract(cell)-.5+vec2(sin(t+a*16.),cos(.84*t+a*24.))*.254;
			float d=dot(local*vec2(.73,1.),local*vec2(.73,1.));
			float glow=(.61+.39*cos(2.61*t+a*18.))*step(.74,a)*dusk;
			lum+=vec3(1.,.68,.18)*glow*(exp(-d*65.)*.54+exp(-d*939.)*1.35);
		}
		if(OUTPUT_IS_SRGB){c=mix(c,vec3(.067,.154,.267),.69*dusk);lum*=.88;}
	}
	ALBEDO=c;
	EMISSION=lum;
	ROUGHNESS=.78;
	SPECULAR=.18;
}
