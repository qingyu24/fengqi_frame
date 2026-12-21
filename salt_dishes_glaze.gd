extends RefCounted

# The tabletop is one quad and each saucer another, including the glaze,
# contact shadow and reflected sky. All coordinates use authored UVs.
const BASE="""
shader_type canvas_item;
render_mode unshaded;
float grit(vec2 p) {
	vec3 h=fract(p.xyy*vec3(.113,.0973,.1099));
	h+=dot(h.zyx,h.xyz+19.37);
	return fract(h.y*(h.x+h.z));
}
float soft(vec2 p) {
	vec2 q=floor(p);
	vec2 a=fract(p);
	a=a*a*(3.-2.*a);
	return mix(mix(grit(q),grit(q+vec2(1.,0.)),a.x),mix(grit(q+vec2(0.,1.)),grit(q+1.),a.x),a.y);
}
float rim(float r,float where,float w) {
	return 1.-smoothstep(w,w+.007,abs(r-where));
}
"""
const DESK="""
uniform float sunlight=0.;
uniform float drift=0.;
float burl(vec2 p) {
	return p.y*31.*exp(-dot(p,p));
}
void fragment() {
	vec2 p=UV*vec2(1280.,800.);
	vec2 q=p;
	q.y-=.036*q.x;
	float broad=soft(q*.006);
	float splinter=grit(floor(p))-.5;
	float board=floor((q.y-32.)/122.);
	float seam=mod(q.y-32.+splinter*.55,122.);
	q.y+=burl((q-vec2(695.,189.))/vec2(95.,21.))+burl((q-vec2(195.,544.))/vec2(117.,28.));
	q.y+=4.*sin(.012*q.x-2.*broad)+5.*broad;
	float slow=soft(q*vec2(.006,.083));
	float fine=soft(q*vec2(.016,.52));
	float grain=soft(q*vec2(.005,.031));
	float deposit=smoothstep(.18,.74,slow*.41+grain*.32+.24*fine+.045*sin(q.y*.91-5.*grain));
	vec3 wood=mix(vec3(.586,.255,.127),vec3(.923,.593,.302),deposit*.82);
	wood+=.102*(grit(vec2(board,3.))-.5)+.048*splinter;
	wood*=.395+.605*smoothstep(.5,4.,seam);
	wood+=.114*(1.-smoothstep(0.,1.66,abs(seam-5.)));
	wood-=.235*(1.-smoothstep(0.,3.,122.-seam));
	// A strip of handwoven indigo cloth, folded near the eaves.
	float edge=p.x-.308*p.y;
	float weave=sin(p.x*2.+p.y*.4)*sin(p.y*2.-p.x*.6);
	float fabric=smoothstep(980.,982.,edge);
	vec3 flax=mix(vec3(.109,.283,.277),vec3(.172,.47,.434),broad+.08*weave);
	float hem=mod(edge-980.,92.);
	if(hem<6. || (hem>10. && hem<12.)) flax=mix(flax,vec3(.94,.782,.523),.79);
	if(abs(hem-38.)<.8 || abs(mod(p.y+.32*p.x,89.)-33.)<2.) flax+=.154;
	flax+=.12*splinter+.029*weave;
	wood*=1.-.39*smoothstep(972.,980.,edge);
	wood=mix(wood,flax,fabric);
	float dapple=soft(p*.011+vec2(sin(drift*.81)*.09,drift*.018));
	float shade=smoothstep(.43,.84,dapple+.18*(broad-.5));
	float light=sin(p.x*.019+p.y*.009+drift*.11);
	float open=smoothstep(-.62,.58,light+.23-shade*.36);
	wood+=vec3(.109,.078,.038)*(open+.76*sunlight);
	wood*=1.-(.32-.19*sunlight)*shade;
	wood*=1.-.37*smoothstep(.62,1.19,length((UV-vec2(.5,.48))*vec2(1.73,1.83)));
	wood=mix(wood,vec3(.043,.157,.15),.74*(1.-smoothstep(-31.,143.,p.y)));
	wood=mix(wood,vec3(.043,.157,.15),.89*smoothstep(574.,718.,p.y));
	COLOR=vec4(wood,1.);
}
"""
const GLAZE="""
uniform float age=0.;
uniform float fill=0.;
uniform float flux=0.;
uniform float dry=0.;
uniform float kind=0.;
uniform float sun=0.;
uniform float seed_value=0.;
uniform float emphasis=0.;
void fragment(){
	vec2 p=(UV*vec2(376.,334.)-vec2(182.,153.))/vec2(155.,129.);
	float r=length(p);
	vec2 n=p/max(.0001,r);
	float l=dot(n,vec2(-.6,-.8));
	float side=length((p-vec2(0.,.12))*vec2(1.019,1.048));
	float shadow=length((p-vec2(.037,.155))*vec2(1.08,1.04));
	float opacity=1.-smoothstep(.644,1.237,shadow);
	vec3 c=vec3(.201,.07,.043);
	opacity*=.77;
	c=mix(c,vec3(.048,.145,.128)+.094*l,1.-smoothstep(.987,1.,side));
	opacity=max(opacity,1.-smoothstep(.987,1.,side));
	c+=vec3(.52,.29,.071)*rim(side,.974,.009)*step(0.,p.y);
	if(r<1.){
		vec2 q=p+seed_value;
		float dot_noise=grit(floor(q*vec2(153.,131.)));
		float cloud=soft(q*vec2(14.,9.));
		float cracked=soft(q*47.);
		// Dark celadon deepens at the transition to the side wall.
		vec3 glaze=mix(vec3(.143,.391,.359),vec3(.249,.574,.538),1.-smoothstep(.47,.845,r));
		glaze+=vec3(.125,.187,.158)*(-l*.57+.5)*smoothstep(.51,.765,r);
		glaze*=1.-.185*rim(r,.805,.026);
		glaze+=.069*(cloud-.5)+.046*(dot_noise-.5)+.022*(cracked-.5);
		glaze+=vec3(.062,.079,.054)*rim(r,.502,.003);
		glaze-=.063*rim(r,.521,.006);
		glaze+=vec3(.18,.152,.073)*rim(r,.734,.0035);
		float a=atan(n.y,n.x+.00001);
		float w=cos(a*30.);
		vec3 cream=vec3(.99,.914,.743);
		vec3 blue=vec3(.065,.305,.325);
		vec3 gold=vec3(.964,.682,.275);
		float carved=cos(10.*a);
		if(r>.815){
			float roll=smoothstep(.814,.906,r)*(1.-smoothstep(.921,.99,r));
			vec3 lip=cream*(.838+.128*roll+.153*l);
			lip+=vec3(.14,.1,.071)*rim(r,.868,.009);
			lip=mix(lip,blue*(.912+.19*l),rim(r,.894,.029));
			lip=mix(lip,blue,rim(r,.95,.005));
			lip=mix(lip,gold*(.86+.23*l),rim(r,.975,.014));
			lip=mix(lip,gold,step(.65,w)*rim(r,.894,.012));
			lip+=.129*rim(r,.988,.004);
			glaze=mix(glaze,lip,smoothstep(.817,.847,r));
		}
		glaze+=smoothstep(.73,1.,l)*vec3(.19,.209,.178)*rim(r,.958,.013);
		glaze+=smoothstep(.76,1.,-l)*vec3(.16,.193,.151)*rim(r,.785,.011);
		glaze+=sun*vec3(.08,.059,.037);
		// Water covers a widening area of the curved dish, with an
		// animating two-tone reflection and circular capillary waves.
		float volume=fill*(1.-dry);
		float head=sqrt(volume);
		float impact=length(p-vec2(0.,-.11));
		float wave=sin(impact*31.-age*16.)*flux;
		float pool=.42*head+.413*smoothstep(0.,.25,head);
		float edge=pool+.005*sin(a*4.+age*3.)+.002*wave;
		if(r<edge+.016 && volume>.0005){
			vec2 pt=p;
			pt+=vec2(.014,.021)*wave;
			pt.y+=.013*sin(31.*p.x+age)+.013*sin(19.*p.y+age*1.31);
			float sky=sin(pt.x*13.+pt.y*9.+age*.31);
			float glint=smoothstep(.64,.81,sky)*smoothstep(.075,.62,-pt.y);
			float shine=smoothstep(.93,.99,-sin(34.*pt.y+11.*pt.x+age*.65))*smoothstep(.48,.89,-l);
			vec3 shallow=mix(glaze,vec3(.135,.661,.716),.29+.43*head);
			shallow+=glint*vec3(.253,.21,.181);
			shallow+=.084*wave+.026*sky+.149*shine;
			shallow+=vec3(.15,.194,.143)*rim(r,edge-.024,.008);
			shallow-=vec3(.138,.168,.121)*rim(r,edge,.006);
			shallow+=.33*rim(impact,fract(age*1.91)*.428,.006)*flux;
			shallow+=smoothstep(.91,1.,-l)*.51*rim(r,edge-.046,.008);
			glaze=mix(glaze,shallow,1.-smoothstep(edge,edge+.013,r));
		}
		float ring_noise=.031*sin(8.*a+seed_value)+.015*cos(13.*a)+.02*(cloud-.5);
		if(kind>1.5 && dry>.28){
			float dist=abs(r-.618-ring_noise);
			float crystal=.16*soft(q*68.)+.84*dot_noise;
			float grit_edge=dist+(.48-crystal)*.099+.037*(cracked-.5);
			float residue=(1.-smoothstep(.046,.061,grit_edge))+.3*(1.-smoothstep(.061,.124,dist));
			residue+=.34*(1.-smoothstep(.016,.044,abs(dist-.097)));
			float evaporate=smoothstep(.28,.97,dry);
			glaze*=1.-.127*evaporate*(1.-smoothstep(.092,.121,dist));
			vec3 salt=mix(vec3(.756,.858,.828),vec3(1.11,1.109,1.08),crystal);
			glaze=mix(glaze,salt,clamp(residue*evaporate,0.,1.));
		}
		if(kind>.5 && kind<1.5 && dry>.34){
			float silt=length((p-vec2(.1,.212))*vec2(1.,1.8));
			float sand=(1.-smoothstep(.085,.391,silt+.143*(cloud-.5)))*(.31+.28*dot_noise+.549*step(.81,dot_noise));
			glaze=mix(glaze,vec3(.846,.57,.279),sand*smoothstep(.34,.911,dry));
		}
		c=mix(c,glaze,1.-smoothstep(.991,1.,r));
		opacity=max(opacity,1.-smoothstep(.991,1.,r));
	}
	c+=emphasis*vec3(.30,.244,.131)*rim(r,.99,.016);
	COLOR=vec4(c,opacity);
}
"""
static func make(part:String):
	var shader=Shader.new()
	shader.code=BASE+part
	return shader

static func plate(parent,shader:Shader,rect:Rect2):
	var material=ShaderMaterial.new()
	material.shader=shader
	var tile=ColorRect.new()
	tile.mouse_filter=Control.MOUSE_FILTER_IGNORE
	tile.position=rect.position
	tile.size=rect.size
	tile.material=material
	parent.add_child(tile)
	return material
