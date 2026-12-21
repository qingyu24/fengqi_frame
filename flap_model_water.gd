extends ColorRect

# Local millimetres on the model. Fronts travel inwards from the two gates.
const WATER = """
shader_type canvas_item;
render_mode unshaded;
uniform vec4 surface;
uniform vec4 motion;
uniform float clock;
void fragment(){
	vec2 p = UV*vec2(1056.,296.)+vec2(112.,220.);
	float x = p.x;
	float t = clock;
	float outflow=motion.x;
	float flood=motion.y;
	float saline=motion.z;
	float leak=motion.w;
	float inlet = smoothstep(370.,397.,x);
	float outlet = smoothstep(697.,722.,x);
	float level = mix(mix(surface.x,surface.y,inlet),surface.z,outlet);
	float swell = sin(x*.042+t*2.3)*1.25+sin(x*.095-t*3.)*.52;
	float rush = outflow*smoothstep(365.,432.,x)*(1.-smoothstep(729.,990.,x));
	float back = flood*smoothstep(262.,688.,x);
	swell += (rush+back)*sin(x*.14+t*7.)*2.1;
	float depth=p.y-level-swell;
	float crest= (1.-smoothstep(0.,11.,abs(depth+6.)));
	float wet = smoothstep(-1.,.8,depth);
	float u=x+sin(p.y*.087+t)*3.;
	float v=p.y+sin(x*.067+t*1.2)*3.;
	float drift = u - 135.*outflow + 155.*flood;
	float facet=sin(drift*.022+v*.064+t*1.3)+sin(v*.073-drift*.031-t)+sin(v*.083-u*.05+t*.7);
	float caustic=1.-smoothstep(.0,.42,abs(facet));
	float sun=pow(.5+.5*sin((u+v*.52)*.026+t*.42),6.);
	float beam=pow(.5+.5*sin((u+v*.52)*.12+t*.42),5.);
	float salinity=max(outlet,saline*.26*smoothstep(294.,716.,x));
	vec3 sea = mix(vec3(.10,.64,.95),vec3(.055,.21,.49),clamp(depth/220.,0.,1.));
	vec3 river=mix(vec3(.23,.85,.69),vec3(.025,.31,.325),clamp(depth/220.,0.,1.));
	vec3 ink=mix(river,sea,salinity);
	float jet=abs(p.y-488.+(710.-x)*.105+5.*sin(x*.024+t*3.)+4.*sin(x*.064+t*6.));
	float width=clamp((710.-x)*.093+14.,14.,58.);
	float plume=smoothstep(710.-surface.w,775.-surface.w,u)*(1.-smoothstep(width*.2,width,jet));
	plume*=leak*(1.-smoothstep(720.,746.,x));
	ink=mix(ink,vec3(.085,.51,.98)+.14*sin(x*.067+t*8.+v*.17),plume);
	ink+=vec3(.09,.20,.18)*(sun*.58+beam*.28+caustic*clamp(depth/135.,0.,.5));
	ink+=vec3(.6,.9,.85)*(1.-smoothstep(0.,3.2,abs(depth)));
	ink+=vec3(.2,.37,.29)*crest;
	float alpha=max(crest*.59,wet*.88);
	COLOR=vec4(ink,alpha);
}
"""
func _init():
	position=Vector2(112,220)
	size=Vector2(1056,296)
	mouse_filter=MOUSE_FILTER_IGNORE
	var water=Shader.new()
	water.code=WATER
	material=ShaderMaterial.new()
	material.shader=water

func update_water(levels:Vector4,flow:Vector4,t:float):
	material.set_shader_parameter("surface",levels)
	material.set_shader_parameter("motion",flow)
	material.set_shader_parameter("clock",t)

# Directional afternoon light falling across the countertop.
static func bench_light():
	var panel=ColorRect.new()
	panel.size=Vector2(1280,800)
	panel.mouse_filter=MOUSE_FILTER_IGNORE
	var paint=Shader.new()
	paint.code="""
shader_type canvas_item;
render_mode unshaded;
void fragment(){
	vec2 p=UV*vec2(1280.,800.);
	float beam=p.x+p.y*.74;
	float pane=smoothstep(190.,272.,beam)*(1.-smoothstep(990.,1140.,beam));
	pane*=.55+.45*smoothstep(5.,35.,abs(beam-694.));
	float shadow=clamp(1.28*length(UV-vec2(.43,.40))-.43,0.,.55);
	float grain=fract(52.982*fract(dot(floor(p),vec2(.06711056,.00583715))));
	float contrast=pane*.115-shadow+(grain-.5)*.047;
	COLOR=vec4(mix(vec3(.14,.045,.021),vec3(1.,.91,.62),step(0.,contrast)),abs(contrast));
}
"""
	panel.material=ShaderMaterial.new()
	panel.material.shader=paint
	return panel
