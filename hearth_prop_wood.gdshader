shader_type spatial;
render_mode cull_back;
varying vec3 local;
uniform float wood_kind=0.0;
uniform float stage=0.0;
float hash21(vec2 a){
	vec3 q=fract(vec3(a.xyx)*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float clouds(vec2 a){
	vec2 f=fract(a);
	vec2 w=f*f*(3.-2.*f);
	vec2 i=floor(a);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),w.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1)),w.x),w.y);
}
float band(float x,float a,float b,float f){
	return smoothstep(a-f,a+f,x)*(1.-smoothstep(b-f,b+f,x));
}
void vertex(){local=VERTEX;}
void fragment(){
	vec2 p=local.xz;
	float shade=1.;
	vec3 col;
	float n=clouds(p*vec2(1.13,3.75));
	float sun=band(p.x-p.y*.53,-2.1,-.58,.12)+band(p.x-p.y*.53,-.36,1.31,.16);
	if(wood_kind<1.5){
		float skew=.045*n+.026*sin(p.x*1.91+p.y);
		float line=clouds(vec2(p.x*1.7,p.y*55.+skew*57.));
		float brush=clouds(vec2(p.x*.95,p.y*13.+skew*23.));
		float grain=sin(p.y*205.+skew*196.+brush*11.);
		float plank=floor((p.y+.088)/.55);
		float edge=abs(fract((p.y+.088)/.55)-.5);
		if(wood_kind>.5){
			col=mix(vec3(.53,.199,.054),vec3(.98,.58,.222),.53+.21*n+.13*line+.095*brush+.06*grain);
			shade=mix(.39,1.,smoothstep(.091,.128,local.y));
			vec2 qr=abs(p)-vec2(1.453,.941);
			float border=length(max(qr,vec2(0.)))+min(max(qr.x,qr.y),0.);
			shade*=1.-.41*band(border,.134,.155,.004)+.18*band(border,.16,.17,.003);
			shade*=.87+.13*smoothstep(.1,1.35,length(p*vec2(.84,1.1)));
		}else{
			col=mix(vec3(.194,.051,.019),vec3(.689,.289,.09),.285+.22*hash21(vec2(plank,1.))+.17*n+.155*line+.158*brush+.025*grain);
			shade*=1.-.52*smoothstep(.484,.499,edge)+.076*band(edge,.463,.481,.004);
			shade*=smoothstep(-2.61,-1.41,p.y)*.35+.65;
			if(stage<.5){
				shade*=.52+.48*smoothstep(1.38,1.79,length(p));
			}else if(stage<1.5){
				vec2 qr=abs(p-vec2(.08,.03))-vec2(1.44,.96);
				shade*=.48+.52*smoothstep(.1,.34,length(max(qr,vec2(0.))));
			}else if(stage<2.5){
				shade*=.42+.58*smoothstep(1.18,1.68,length(p-vec2(.11,.047)));
			}else{
				shade*=.38+.62*smoothstep(1.7,2.66,length(p));
			}
		}
	}else{
		// Woven linen with dyed gingham and a double selvage.
		vec2 cell=fract((p+vec2(.848,.121))/.32);
		vec2 stripe=smoothstep(vec2(.0),vec2(.025),cell)*(1.-smoothstep(vec2(.48),vec2(.503),cell));
		vec2 seam=abs(p);
		col=mix(vec3(1.,.858,.556),vec3(.102,.425,.351),stripe.x*.412+stripe.y*.482);
		float rim=band(seam.x,1.476,1.511,.003)+band(seam.x,1.523,1.537,.002);
		col=mix(col,vec3(.028,.247,.189),rim);
		col*=.962+.06*n+.039*sin(p.x*292.)*.6+.027*cos(p.y*247.);
		shade*=.39+.61*smoothstep(1.39,1.695,length(p-vec2(.09,.057)));
	}
	shade*=1.-.21*smoothstep(1.43,3.63,length(p));
	col*=shade*(vec3(.93,.88,.871)+sun*vec3(.21,.215,.153));
	if(OUTPUT_IS_SRGB){col=pow(col,vec3(.474))*.87;}
	ALBEDO=col;
	ROUGHNESS=.92;
	SPECULAR=.08;
}
