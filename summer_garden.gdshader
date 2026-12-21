shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

// UV.x marks leaves, ray petals, seed disc, florets, wings and body.
// Heads share a local pivot, so opening a flower never stretches its stem.
uniform float summer = 0.0;
uniform float breeze = 0.0;
uniform float sunlight = 0.0;
uniform float damp = 0.0;
uniform bool dragonfly = false;
varying vec3 albedo;

void vertex(){
	vec3 tint=COLOR.rgb;
	if (dragonfly){
		if (UV.x>3.5 && UV.x<4.5) {
			float flap = INSTANCE_CUSTOM.z;
			float theta = .15 + flap*(.15+.54*sin(57.0*breeze+UV.y+INSTANCE_CUSTOM.x));
			VERTEX.y+=abs(VERTEX.x)*sin(theta);
			VERTEX.x*=cos(theta);
		}
		if (UV.x>4.5) {
			tint=mix(tint,tint.bgr,INSTANCE_CUSTOM.y);
		}
	} else {
		float offset=INSTANCE_CUSTOM.x;
		float late=smoothstep(.62,1.0,summer);
		float bloom=smoothstep(-.35,.54,summer+.38*offset);
		if (UV.x>2.5) {
			// Hydrangeas open cream, gather blue and lilac and fade to rose.
			vec3 center=vec3(0.,.635,0.);
			VERTEX=center+(VERTEX-center)*(.66+.34*bloom);
			if (UV.y<.95) {
				tint.r+=.263*INSTANCE_CUSTOM.y;
				tint.b*=1.-.081*INSTANCE_CUSTOM.y;
				tint=mix(vec3(.89,.96,.82),tint,clamp(bloom*1.2+.31,0.,1.));
				tint=mix(tint,tint*vec3(1.34,.88,.84)+vec3(.26,.015,.065),late*.87);
			}
		} else if (UV.x>.5) {
			vec3 center=vec3(0.,1.37,0.);
			vec3 p=VERTEX-center;
			if (UV.x<1.5) {
				p.xy*=.80+.20*bloom;
				p.z+=(1.-bloom)*.084*UV.y;
				tint.g*=1.-.18*late;
			} else {
				tint*=mix(vec3(1.10,1.21,.88),vec3(.69,.65,.65),.2*bloom+.8*late);
			}
			float a=.31*late+.17*damp+.11*sunlight;
			mat2 bend=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
			p.yz=bend*p.yz;
			NORMAL.yz=bend*NORMAL.yz;
			VERTEX=center+p;
		} else {
			tint*=mix(vec3(1.),vec3(1.23,.94,.83),late);
		}
		float wave=sin(breeze*1.68+MODEL_MATRIX[3].x*1.45+MODEL_MATRIX[3].z*.88);
		float hiss=sin(breeze*3.1+offset*12.3+VERTEX.x*1.6);
		float weight=max(0.,VERTEX.y);
		VERTEX.x+=weight*(.033*wave+.013*hiss+.023*sunlight);
		VERTEX.z+=weight*(.018*hiss+.028*damp);
		VERTEX.y*=.92+.08*bloom;
		tint*=mix(1.,.94,damp);
	}
	albedo=OUTPUT_IS_SRGB?tint:pow(max(tint,vec3(.0)),vec3(2.2));
}

void fragment(){
	if (!FRONT_FACING) NORMAL=-NORMAL;
	ALBEDO=albedo;
	ROUGHNESS=.84;
}
