shader_type canvas_item;
render_mode unshaded;
uniform sampler2D tint_map : filter_linear, repeat_disable;
varying vec2 xy;
void vertex(){ xy = VERTEX; }
float tooth(vec2 p) {
	vec3 f = fract(vec3(p.xyx) * vec3(.2131,.1193,.1017));
	f += dot(f,f.yzx+19.19);
	return fract((f.x+f.y)*f.z);
}
void fragment() {
	float grain = tooth(floor(xy));
	float fibre = tooth(floor(xy*vec2(.17,1.0)));
	vec3 pigment = texture(tint_map,(xy + (grain-.5)*3.0)/vec2(640.,400.)).rgb;
	float fill = dot(pigment,vec3(1.0));
	vec3 c = COLOR.rgb;
	float value = dot(c,vec3(.24,.62,.14));
	vec3 cool = vec3(.04,.15,.27)+vec3(.83,.88,.68)*value;
	cool.r += .20*max(0.,c.r-c.g);
	vec3 hot = vec3(.30,.07,.12)+vec3(.91,.84,.58)*value;
	hot.g += .14*(c.g-c.b);
	vec3 ink = (pigment.r*c + pigment.g*cool + pigment.b*hot)/max(.01,fill);
	vec3 paper = vec3(1.,.951,.802);
	float strength=smoothstep(.08,.85,fill+grain*.18);
	vec3 proof = mix(paper*.93, c,.125);
	vec3 print_color = mix(proof,ink,strength);
	print_color = mix(print_color,paper,smoothstep(.957,1.,grain*.72+fibre*.28)*.6);
	COLOR.rgb = print_color+(grain-.5)*.045+(fibre-.5)*.035;
}
