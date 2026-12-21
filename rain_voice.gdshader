shader_type spatial;
render_mode diffuse_burley,specular_disabled;

uniform float elapsed = 0.;
uniform float period = 1.63;
uniform vec3 source = vec3(0.,1.53,.12);
uniform vec3 bowl = vec3(0.,.675,.18);
uniform vec2 hit = vec2(-10.,0.);
uniform bool raining=true;
uniform float radius=.5;
uniform vec3 light_tint : source_color;
uniform vec3 water : source_color;
varying vec3 p;
varying flat float surface;
varying float beat;
varying float splash;
varying float wave;
varying float pulse;

float arc(float r,float midpoint,float w) {
	float f=max(.001,fwidth(r)*.51);
	return 1.-smoothstep(w-f,w+f,abs(r-midpoint));
}

void vertex() {
	// Color.a is a per-triangle tag for this prop's moving parts and glaze.
	surface=round((1.-COLOR.a)*12.);
	p=VERTEX;
	beat=fract(elapsed/period);
	float t=max(0.,elapsed-hit.x);
	pulse=max(0.,1.-t*1.3)*hit.y;
	float natural=(beat-.72)*period;
	float since=raining?mod(natural,period):99.;
	wave=min(t,since);
	splash=clamp(wave*2.53,0.,1.);
	float bump=sin(t*29.)*exp(-t*8.2)*hit.y;
	if(surface>.5 && surface<4.5) {
		VERTEX.y+=bump*.035;
		VERTEX.xz+=(p.xz-bowl.xz)*bump*.044;
	}
	if(surface>4.5 && surface<6.5) {
		float fall=clamp((beat-.405)/.315,.0,1.);
		float growth=smoothstep(.03,.45,beat);
		float end=raining?1.-smoothstep(.701,.731,beat):0.;
		vec3 delta=source-bowl;
		vec3 loc=source-vec3(delta.x*fall,delta.y*fall*fall,delta.z*fall);
		vec3 v=p-source;
		v.y*=1.+fall*.42;
		VERTEX=loc+v*end*growth;
	}
	if(surface>6.5 && surface<7.5) {
		// Small beads go up and fall back down a short ballistic arc.
		vec3 d=p-bowl;
		float flight=splash*(1.-splash)*4.;
		d.xz*=.42+1.32*splash;
		d.y+=(.176+.082*min(1.,pulse*1.4))*flight;
		VERTEX=bowl+d;
		VERTEX.y+=bump*.03-.19*(1.-smoothstep(.01,.23,flight));
	}
	if(surface>7.5 && surface<8.5) {
		float amp=sin(clamp(t/.62,0.,1.)*3.14159265)*hit.y;
		vec3 v=p-bowl;
		v.xz*=.85+t*.42;
		v.y+=.39*t;
		VERTEX=bowl+v;
		if(amp<.08)VERTEX=bowl;
	}
	// Wings tremble at the joints; the bird shifts its balance on the rail.
	if(surface>8.5 && surface<9.5){
		vec3 pivot=vec3(-.264,1.804,-.41);
		float wing=abs(p.z-pivot.z);
		float flap=.27*sin(elapsed*51.)*(.45+.55*sin(3.7*elapsed))+.34*pulse;
		VERTEX.y+=wing*flap;
	}
	if(surface>9.5 && surface<10.5) {
		float lift=max(0.,sin(elapsed*1.65));
		float nod=.12*sin(elapsed*6.8)*lift-.32*pulse;
		vec2 pivot=vec2(-.321,1.719);
		vec2 q=p.xy-pivot;
		VERTEX.xy=pivot+vec2(q.x*cos(nod)-q.y*sin(nod),q.x*sin(nod)+q.y*cos(nod));
	}
}

void fragment() {
	vec3 base=OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	vec3 ink=base;
	float glow=.052;
	float shine=0.;
	float r=length(p.xz-bowl.xz);
	float angle=atan(p.x,p.z-bowl.z);
	float y=p.y;
	if(surface<.5 || surface>8.5) {
		ink*=mix(.71,1.,smoothstep(.07,.47,y));
		if(y>.119 && y<1.4)ink*=mix(.78,1.,smoothstep(.21,.66,r));
		if(y<.13 || (base.r>base.g*1.33 && y>1.53)){
			float grain=sin(p.x*138.+sin(p.z*9.)+y*31.);
			ink*=.97+grain*.038;
		}
	} else if(surface<3.5) {
		vec3 refl=reflect(-VIEW,NORMAL);
		float rim=1.-clamp(dot(NORMAL,VIEW),0.,1.);
		shine=pow(max(0.,dot(refl,normalize(vec3(.55,.66,.59)))),36.);
		shine+=.67*pow(max(0.,dot(refl,normalize(vec3(-.71,.18,.64)))),27.);
		if(surface<1.5) {
			float d=length(vec2(r-.4,y-.63));
			float hammered=sin(angle*53.+sin(y*72.))*sin(y*76.+sin(angle*36.));
			ink*=.85+.063*hammered+.024*sin(d*288.);
			ink*=.88+.18*pow(abs(sin(angle*3.5+.1)),2.);
			ink+=light_tint*(.21*smoothstep(.39,.84,refl.y)+.14*rim);
			shine*=.76;
		} else if(surface<2.5) {
			float grain=.5+.5*sin(90.*angle+sin(angle*11.)+.75*y);
			grain=grain*grain;
			ink*=.847+.105*grain+.092*sin(7.*angle);
			shine*=.21;
		} else {
			if(r>.42 && y>.30 && y<.617){
				float k=abs(fract(angle*2.865)-.5);
				float l=abs(fract(angle*2.865+.5)-.5);
				float arch=length(vec2(k*.17,y-.364));
				float curl=length(vec2(l*.17,y-.495));
				float border=max(arc(arch,.072,.008),arc(arch,.102,.008));
				border=max(border,arc(curl,.024,.015));
				ink=mix(ink,light_tint,border*.94);
			}
			shine=.74*shine+.063*rim;
		}
		glow+=.35*pulse;
		ink*=.72+.28*smoothstep(.22,.54,y);
	} else if(surface<4.5) {
		vec2 uv=p.xz-bowl.xz;
		float ct=elapsed*.88;
		float bank=smoothstep(radius-.107,radius-.008,r);
		float pool=sin(uv.x*11.+uv.y*26.+ct)*.006+sin(uv.x*19.+uv.y*17.-ct*.7)*.005;
		float front=uv.y+pool;
		vec3 d=mix(water,light_tint,.16+.145*sin(6.*front-1.1));
		d=mix(d,water*.23,bank*.82);
		float flank=uv.x+.41*uv.y+pool;
		d=mix(d,vec3(.98),.198*arc(flank,.139,.051)+.147*arc(flank,.231,.017));
		float undulation=sin(uv.y*62.+ct*.5+sin(uv.x*11.))*sin(uv.x*9.+ct+sin(uv.y*3.));
		d*=.87+.057*undulation;
		float ring=wave*.829+.023;
		float age=1.-smoothstep(.44,.74,wave);
		float border=arc(r,radius-.069,.005)*(.5+.5*cos(angle*4.+ct));
		float ripple=arc(r,ring,.013)+.7*arc(r,ring-.107,.006)+.57*pulse*arc(r,ring-.22,.012);
		d=mix(d,water*.41,age*.46*arc(r,ring+.022,.012));
		d=mix(d,vec3(1.),clamp(border*.89+ripple*age*(.91+.3*pulse)+.1*pulse,0.,1.));
		ink=d;
		glow=.215;
	} else {
		glow=.51;
		if(surface>7.5)glow+=1.87*pulse;
	}
	ALBEDO=ink;
	EMISSION=ink*glow+mix(light_tint,vec3(1.),.57)*shine;
	ROUGHNESS=.63;
}
