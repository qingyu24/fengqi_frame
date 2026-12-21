shader_type spatial;
render_mode diffuse_burley, specular_disabled;
uniform vec3 stripe : source_color;
uniform vec3 selvage : source_color;
uniform int surface = 0;
varying vec3 pos;
float seed(vec2 p) {
	vec3 c=fract(p.xyx*vec3(.193,.373,.224));
	c+=dot(c.zxy,c+vec3(19.1,32.,47.2));
	return fract(c.x*(c.y+c.z));
}
float noise2(vec2 p){
	vec2 f=fract(p);p=floor(p);
	f=f*f*(3.-2.*f);
	return mix(mix(seed(p),seed(p+vec2(1,0)),f.x), mix(seed(p+vec2(0,1)),seed(p+1.),f.x),f.y);
}
float band(float x,float period,float radius){
	float k=abs(fract(x/period+.5)-.5)*period;
	float e=max(fwidth(x)*.56,.0003);
	return 1.-smoothstep(radius-e,radius+e,k);
}
void vertex(){
	pos=VERTEX;
}
void fragment(){
	if(surface==1){
		vec2 uv=vec2(pos.x,pos.z+sign(pos.z)*max(0.,-pos.y));
		vec3 base=vec3(.965,.925,.799);
		if(!OUTPUT_IS_SRGB)base=pow(base,vec3(2.2));
		float a=band(uv.x,.313,.073);
		float b=band(uv.y,.313,.073);
		float c=abs(uv.x);
		float trim=band(c-1.149,8.,.052);
		vec3 col=mix(base,stripe,.26*(a+b)+.406*a*b);
		col=mix(col,stripe,.92*trim);
		col=mix(col,base,.83*max(band(c-1.059,8.,.013),step(1.22,c)));
		col=mix(col,selvage,.79*band(c-1.217,8.,.018));
		col=mix(col,base,.92*band(c-1.149,8.,.008)*band(uv.y,.061,.017));
		float weave=seed(floor(uv*182.));
		weave=mix(weave,.48,smoothstep(.004,.012,length(fwidth(uv))));
		float end=abs(uv.y);
		float falloff=1.-.232*smoothstep(1.361,1.812,end);
		col=mix(col,stripe,band(end-1.705,10.,.012)*.841);
		col=mix(col,base,band(end-1.748,10.,.022)*.876);
		col=mix(col,selvage,band(end-1.744,10.,.011)*band(uv.x,.056,.015)*.88);
		col*=falloff;
		ALBEDO=col*(.905+.069*weave+.041*sin(uv.x*37.+sin(uv.y*4.41)));
	}else{
		vec3 pigment=OUTPUT_IS_SRGB?COLOR.rgb:pow(COLOR.rgb,vec3(2.2));
		vec2 p=pos.xz;
		float grain=noise2(vec2(p.x*1.4,p.y*5.2));
		float fibre=noise2(vec2(p.x*7.,p.y*120.+9.*grain));
		float ring=sin(p.y*125.+grain*16.);
		float bent=length(vec2(p.x*.18,p.y*1.113)+vec2(-.1,.3));
		float streak=band(bent+.07*grain,.15,.035);
		if(pos.y>.012){
			ring+=sin(bent*221.+grain*5.+p.x*4.1)*.54;
			fibre*=.72+.67*streak;
		}
		float detail=seed(floor(p*148.));
		float fade=smoothstep(.008,.022,length(fwidth(p)));
		detail=mix(detail,.5,fade);
		fibre=mix(fibre,.5,fade);
		ring*=1.-fade;
		ALBEDO=pigment*(.79+.125*grain+.189*fibre+.02*ring+.034*detail);
	}
	ROUGHNESS=.848;
}
