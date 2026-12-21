shader_type spatial;
render_mode diffuse_burley, specular_disabled;
uniform float season=0.;
uniform bool grove=false;
varying vec3 wp;
float hash(vec2 p){
	p=fract(p*vec2(83.17,336.03));
	p+=dot(p,p.yx+17.31);
	return fract(p.x*p.y);
}
float noise(vec2 p){
	vec2 i=floor(p),u=fract(p);
	u=u*u*(3.-2.*u);
	return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+1.),u.x),u.y);
}
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	if(grove){
		float sway=smoothstep(.8,3.6,VERTEX.y);
		VERTEX.x+=sway*.08*sin(TIME*1.44+wp.x+wp.z*.7);
	}
}
#include "res://sightline.gdshaderinc"
void fragment(){
	if (grove && lane_hide(CAMERA_POSITION_WORLD,VERTEX,FRAGCOORD.xy)) discard;
	vec2 p=wp.xz;
	vec3 c;
	if(grove){
		c=COLOR.rgb;
		if(!OUTPUT_IS_SRGB)c=pow(c,vec3(2.2));
		float height=wp.y+noise(wp.xz*2.)*.63;
		float green=step(c.r,c.g);
		if(season==1.)c*=mix(vec3(1.),vec3(.75,.93,1.12),green);
		else if(season==2.)c=mix(c,vec3(.82,.207,.019)*(.5+.61*c.g),green*smoothstep(.8,2.6,height));
		else if(season==3.)c=mix(c,vec3(.85,.932,.99),green*smoothstep(2.4,3.51,height));
	}else{
		float a=noise(p*.61),b=noise(p*3.14),grain=noise(p*14.6);
		float edge=UV.x+(b-.5)*.246+(grain-.5)*.09;
		float road=UV.y+(b-.5)*.316+(a-.5)*.37+(grain-.5)*.124;
		c=mix(vec3(.064,.212,.049),vec3(.383,.537,.108),smoothstep(.017,.94,a*.65+b*.27+grain*.08));
		if(season==1.)c*=vec3(.71,1.,1.06);
		else if(season==2.)c=mix(c,vec3(.663,.394,.086),.24+.3*a);
		else if(season==3.)c=mix(c,vec3(.835,.908,.981),smoothstep(.09,.61,a));
		vec3 sand=vec3(.781,.578,.31)*(.64+.34*a+.214*b);
		vec3 path=vec3(.79,.535,.256)*(.661+.274*a+.21*b+.112*grain);
		if(OUTPUT_IS_SRGB){
			path=vec3(.734,.549,.361)*(.512+.431*a+.214*b+.104*grain);
			c=mix(c,vec3(.355,.55,.217)*(.737+.48*a),.24);
		}
		path*=1.-.061*smoothstep(.471,.61,road)*(1.-smoothstep(.73,.9,road));
		c=mix(c,path,1.-smoothstep(1.014,1.49,road));
		c=mix(sand,c,smoothstep(.28,.903,edge));
		c*=mix(vec3(.58,.61,.69),vec3(1.),smoothstep(-.194,.53,edge));
		// Street slabs and the surrounding meadow share this world-space
		// sample. Inside a slab the mesh UVs no longer affect its albedo.
		vec2 town=floor(p/24.+.5);
		vec2 q=p-24.*town;
		if(town.y==0.)q.y+=1.25;
		bool quay=town.y<0. || (town.y>0. && town.x==2.);
		float reach=max(abs(q.x)-8.35,quay?abs(q.y-.945)-4.095:abs(q.y+1.125)-6.375);
		bool village=town.x>=0. && town.x<=2. && abs(town.y)<=1. &&
			!(town.x==0. && town.y==0.) && !(town.x==1. && town.y==1.) && !(town.x==2. && town.y<0.);
		if(village && reach<2.6){
			vec3 field=vec3(.553,.718,.255);
			float bend=.314;
			if(town.y==0.){
				field=town.x==1.?vec3(.867,.675,.459):vec3(.71,.706,.408);
				bend=town.x==1.?0.:-.29;
			}else if(town.x==0.){
				field=town.y>0.?vec3(.647,.722,.286):vec3(.376,.608,.286);
				bend=town.y>0.?-.69:.679;
			}else if(town.x==2.){
				field=vec3(.612,.651,.427);
				bend=.482;
			}
			vec3 paving=town.x==2. && town.y==1.?vec3(.773,.675,.514):vec3(.925,.753,.506);
			// The crossroad meets each last row of cobbles and fans out
			// into the approach. Only roughen the outer edge, not the join.
			float along=clamp(q.x,-7.75,7.75);
			float row=.31+bend*sin(along*.636)+.124*sin(along*2.);
			float trail=min(abs(q.y-row),abs(q.x+.24*sin(q.y*1.7)));
			trail+=(b-.5)*.44+(grain-.5)*.23;
			vec3 pigment=mix(paving,field,smoothstep(.96,1.48,trail));
			pigment=OUTPUT_IS_SRGB?pigment*.824:pow(pigment,vec3(2.2));
			float back=mix(.61,1.,smoothstep(-3.51,-1.55,q.y));
			float rim=max(0.,reach-.08);
			float ragged=1.79+.75*(b-.5)+.42*(grain-.5)+.36*(a-.5);
			float blend=1.-smoothstep(0.,ragged,rim);
			c=mix(c,pigment*(.5+.49*a+.25*b+.078*grain)*back,blend);
		}
	}
	float shade=smoothstep(.21,.71,noise(p*.31+TIME*.027));
	ALBEDO=c*mix(vec3(.747,.812,.897),vec3(1.046,1.026,1.),shade);
	ROUGHNESS=.928;
}
