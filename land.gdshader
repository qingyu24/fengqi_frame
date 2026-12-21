shader_type spatial;
render_mode diffuse_burley,specular_disabled;

varying vec3 wp;
varying float high;
uniform vec3 base : source_color;
uniform float kind;
uniform float season = 0.;

float hash(vec2 p) {
	p=fract(p*vec2(123.34,456.21));
	p+=dot(p,p+45.32);
	return fract(p.x*p.y);
}

float noise(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}

void vertex() {
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	high=VERTEX.y+.5;
	if(kind==3. || kind==5.) {
		float wind=sin(TIME*1.65+wp.x*1.7+wp.z)*.7+.3*sin(wp.z*3.+TIME*3.);
		VERTEX.x+=wind*high*.136;
	}
}

#include "res://sightline.gdshaderinc"
void fragment() {
	if (wp.y>.27 && lane_hide(CAMERA_POSITION_WORLD,VERTEX,FRAGCOORD.xy)) discard;
	vec2 p=wp.xz+wp.y*vec2(.54,.89);
	float fine=noise(p*24.);
	float a=noise(p*.83)*.59+noise(p*3.7)*.22+fine*.19;
	vec3 c=base*(.68+a*.556);
	if(kind==1.) {
		c=mix(vec3(.043,.168,.06),vec3(.462,.627,.118),smoothstep(.18,.87,a));
		if(season==1.) c*=vec3(.71,1.,1.06);
		else if(season==2.) c=mix(c,vec3(.65,.36,.068),.29+.3*a);
		else if(season==3.) c=mix(c,vec3(.79,.88,.96),smoothstep(.11,.53,a));
		float path=min(abs(p.y+1.23+.13*sin(p.x*1.4)),
			abs(p.x+4.19+.05*cos(p.y*4.))+max(max(-p.y-1.,p.y-6.),0.));
		float edge=path+.32*(noise(p*4.)-.5)+.21*(fine-.5);
		c=mix(c,vec3(.726,.446,.207)*(.609+a*.683),1.-smoothstep(.55,.84,edge));
		float garden=max(abs(p.x)-3.65,abs(p.y-2.)-2.64);
		c=mix(c,vec3(.24,.117,.042),1.-smoothstep(-.16,.025,garden));
		float cottage=max(abs(p.x+4.)-2.19,abs(p.y+4.07)-1.69);
		float market=max(abs(p.x-2.83)-1.58,abs(p.y+3.34)-.68);
		float occlusion=smoothstep(-.03,.59,min(garden,min(cottage,market)));
		c*=mix(vec3(.47,.49,.59),vec3(1.),occlusion);
		c*=mix(.74,1.,smoothstep(0.,1.4,abs(abs(p.x)-5.7)));
	} else if(kind==2.) {
		bool falls=wp.z< -4.15 && wp.z> -5.81 && wp.y>.043;
		float r=noise(falls? wp.xy*vec2(13.,2.5)+vec2(0,TIME*4.8):
			p*vec2(3.,14.)+vec2(TIME*.52,TIME*.88));
		c=mix(vec3(.01,.206,.243),vec3(.076,.627,.542),
			smoothstep(.45,1.68,abs(wp.x-8.6)+r*.38));
		if(falls) c=mix(c,vec3(.655,.927,.861),smoothstep(.3,.844,r));
		c+=smoothstep(.67,.93,r)*.53;
		c+=.31*smoothstep(1.46,1.5,abs(wp.x-8.6)+.07*sin(TIME*3.+8.*wp.z));
	} else if(kind==3.||kind==5.) {
		c*=mix(vec3(.36,.55,.65),vec3(1.19,1.14,.91),smoothstep(.01,kind==3.? .52:2.8,wp.y));
		c*=mix(.699,1.161,smoothstep(.01,.95,high));
		c+=base*max(0.,NORMAL.y)*.13;
		if (kind==3. || wp.y>2.) {
			if(season==1.) c*=vec3(.67,.96,1.2);
			else if(season==2.) c=mix(c,vec3(.93,.07+a*.31,.016)*(.64+a*.55),smoothstep(.19,.69,a));
			else if(season==3.) c=mix(c*vec3(.4,.89,1.55),vec3(.9,.96,.995),smoothstep(.49,.86,high+.18*a));
		}
	} else if(kind==4.) {
		float grain=noise(vec2(wp.x*1.4+wp.z*2.6,wp.y*16.+a));
		c*=.73+.383*grain+fine*.131;
	} else {
		c*=.831+.203*smoothstep(.015,.948,high);
	}
	// Subtle passing patches of sun and cooler shade.
	float patch_value=smoothstep(.19,.71,noise(wp.xz*.31+TIME*.027));
	c*=mix(vec3(.73,.787,.906),vec3(1.058,1.024,.988),patch_value);
	ALBEDO=c;
	ROUGHNESS=.89;
}
