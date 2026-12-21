shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D flour: filter_linear_mipmap, repeat_enable;
uniform sampler2D crumbs: filter_linear_mipmap, repeat_disable;
uniform vec2 heat;
uniform vec2 offset;
uniform vec4 syrup;
uniform float bite_size;
varying vec3 dough;
varying float cut;
varying float browning;

void vertex(){
	float side=UV.y*2.0-1.0;
	browning=mix(heat.y,heat.x,UV.y);
	float rise=smoothstep(.0,.84,dot(heat,vec2(.6)));
	VERTEX.y-=side*UV2.y*(1.-rise);
	dough=VERTEX/.273;
	// A scalloped bite on the +Z edge, carrying both skins and the filling.
	float x=abs(dough.x);
	float scoop=sqrt(max(.0,.166-x*x))*(.92+.065*cos(45.*x));
	cut=bite_size*smoothstep(.17,.96,dough.z)*scoop;
	VERTEX.z-=.273*cut;
}

vec3 pastry(float t) {
	vec3 c=mix(vec3(.998,.921,.774),vec3(1.,.81,.459),smoothstep(.0,.60,t));
	c=mix(c,vec3(.996,.633,.213),smoothstep(.52,.86,t));
	c=mix(c,vec3(.764,.329,.092),smoothstep(.80,1.11,t));
	c=mix(c,vec3(.434,.154,.064),smoothstep(1.04,1.27,t));
	return mix(c,vec3(.128,.068,.058),smoothstep(1.21,1.47,t));
}

void fragment(){
	vec3 n=normalize(NORMAL);
	vec3 l=normalize(vec3(-.57,.77,.58));
	float key=dot(n,l);
	float spec=max(0.,dot(n,normalize(l+VIEW)));
	float face=clamp(dot(n,VIEW),0.,1.);
	vec2 p=dough.xz+vec2(.17,.23)*dough.y;
	vec2 uv=p*.39+offset+vec2(.43,.46);
	float dust=texture(flour,uv*13.8).r;
	float grit=texture(flour,uv*28.9).r;
	float blister=texture(flour,uv*2.98).r;
	float cloud=texture(flour,uv).r;
	float burn=browning;
	float glaze=.055;
	vec3 c=COLOR.rgb;
	float torn=smoothstep(.0,.092,cut);
	if(UV.x<.5){
		float contact=UV2.x;
		vec2 grain=texture(crumbs,dough.xz*.5+.5).rg;
		float ao=mix(grain.g,grain.r,UV.y);
		vec2 du=vec2(.004,0.);
		vec2 relief=vec2(texture(flour,uv*2.98+du).r,texture(flour,uv*2.98+du.yx).r)-blister;
		key+=dot(relief,vec2(.94,1.68));
		float hot=cloud*.49+blister*.35+dust*.16;
		float spot=smoothstep(.512,.645,hot);
		float bubble=smoothstep(.65,.82,blister*.74+dust*.26);
		float fleck=smoothstep(.7,.84,dust*.64+grit*.36);
		float marks=(hot-.516)*.78+spot*.155+bubble*.18+fleck*.22;
		float rim=1.-smoothstep(.0,.076,abs(length(dough.xz)-.857+.041*(cloud-.5)));
		marks+=rim*(.034+.062*spot);
		float t=burn*(.53+.43*contact)+marks*smoothstep(.18,.83,burn)*(.3+.7*contact);
		t+=smoothstep(1.,1.5,burn)*.29*(1.-contact);
		t*=1.-.74*torn*(1.-contact);
		c=pastry(t);
		c*=.966+.095*(grit-.5)+.14*(dust-.34)+.068*blister;
		c*=1.-.16*smoothstep(.70,.86,grit);
		c*=vec3(1.)-ao*vec3(.18,.30,.35);
		c*=.68+.32*smoothstep(.035,.108,abs(dough.y));
		glaze+=smoothstep(.57,.81,dust)*.17+.048*spot;
	}else{
		float char_level=smoothstep(.9,1.5,burn);
		if(UV.x<1.5){
			c=mix(c,syrup.rgb,smoothstep(.42,.64,blister*.7+dust*.3));
			c*=1.-smoothstep(.01,.066,abs(dough.y))*.31;
		}
		c=mix(c,vec3(.28,.108,.05),char_level*.78);
		c*=.91+dust*.16;
		c*=.69+.31*smoothstep(.032,.104,abs(dough.y));
		c+=.072*vec3(1.,.61,.22)*(1.-smoothstep(.01,.052,abs(dough.y)));
		glaze=.20;
	}
	c*=.765+.288*key;
	c+=vec3(1.,.89,.65)*(glaze*pow(spec,21.)+.09*(1.-face)*(1.-face));
	ALBEDO=OUTPUT_IS_SRGB?c*1.09:pow(max(c,vec3(.0)),vec3(2.56))*1.16;
}
