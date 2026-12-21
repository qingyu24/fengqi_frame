shader_type spatial;
render_mode diffuse_burley,specular_disabled;
uniform vec3 cloth : source_color;
uniform vec3 thread : source_color;
uniform vec2 clock=vec2(.0,9.);
uniform float sold_at=.0;
uniform bool trading=false;
uniform bool cash=false;
varying flat float part;
varying vec3 p;

void vertex(){
	part=round((1.-COLOR.a)*16.);
	p=VERTEX;
	float t=clock.x;
	float dt=clock.y;
	float pulse=exp(-dt*5.)*sin(dt*25.);
	if(part>2.5 && part<4.5) {
		float loose=max(0.,1.869+.039*p.x*p.x-p.y);
		VERTEX.z+=loose*(.107*sin(2.6*t+p.x*3.)+.26*pulse);
	}
	if(part>4.5 && part<5.5 && abs(p.x-sold_at)<.32){
		VERTEX.y+=max(0.,pulse)*.063;
	}
	if(part>5.5 && part<7.5){
		float a=.079*sin(t*2.6)+(part<6.5?.78:.179)*pulse;
		vec2 anchor=vec2((part<6.5?.993:-1.007),1.872);
		vec2 q=p.xy-anchor;
		VERTEX.xy=anchor+mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*q;
	}
	if(part>7.5 && part<8.5)VERTEX.z+=max(0.,1.52-p.y)*.43*sin(3.5*t+p.x*6.);
	if(part>8.5 && part<9.5 && !trading)VERTEX=vec3(0.);
	if(part>9.5 && part<10.5 && trading)VERTEX=vec3(0.);
	if(part>10.5 && part<11.5 && !cash)VERTEX=vec3(0.);
	if(part>11.5 && part<12.5){
		float f=clamp(dt/.62,.0,1.);
		vec3 c=vec3(.0,1.12,.36);
		VERTEX=c+(p-c)*sin(f*3.14159)+vec3(sold_at,.18*f,.0);
	}
	if(part>12.5){
		float f=clamp((dt-.078)/.75,.0,1.);
		float a=f*6.283;
		vec3 q=p*sin(f*3.14159265);
		VERTEX=vec3(q.x*cos(a)+q.z*sin(a),q.y,-q.x*sin(a)+q.z*cos(a));
		VERTEX+=vec3(mix(sold_at,.064,f),mix(1.06,.49,f)+2.23*f*(1.-f),mix(.214,.605,f)+.23*sin(f*3.14159));
	}
}

void fragment(){
	vec3 c=OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	float glow=.082;
	if(part>.5 && part<4.5){
		float seam=abs(fract(p.x/.211)-.5);
		float weave=.97+.03*cos(97.*p.x);
		if(part<1.5 || (part>2.5 && part<3.5)){
			c*=mix(cloth,thread,smoothstep(.40,.486,seam)*.71);
		}
		c*=weave;
		if(!trading)c*=.82;
	}else if(part<.5){
		float wood=sin(132.*p.y+11.*p.x+sin(14.*p.x));
		c*=.97+.039*wood;
		c*=.71+.29*smoothstep(0.,.68,p.y);
	}else if(part<5.5){
		float a=atan(p.x-floor((p.x+.33)/.661)*.661,p.z-.214+.0001);
		c*=.92+.075*cos(a*31.+sin(239.*p.y));
	}else if(part<6.5){
		glow+=.26*exp(-clock.y*3.);
	}else if(part>10.5){
		glow+=part<11.5?.38+.19*sin(clock.x*3.):1.23;
	}
	ALBEDO=c;
	EMISSION=c*glow;
	ROUGHNESS=.84;
}
