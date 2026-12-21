extends Node3D
# The community oven. Static geometry is batched by material. The turntable,
# buns, flame tips and steam each move independently of the masonry.
const Form=preload("res://hearth_prop.gd")
const Bun=preload("res://hearth_food.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const BANK=Vector3(.82,0.,-.572)
const GOLD="f6b95d"
const JADE="246761"
const DARK="223743"
var lite=false
# The clay is deliberately rougher than the brushed metal. The baking shader
# keeps the cuts bright as the underside toasts and the exposed crust chars.
const LOAF="""
shader_type spatial;
varying vec3 pos;
uniform float doneness;
float grain(vec3 p){
	vec3 v=fract(p*.1031);
	v+=dot(v,v.yzx+33.33);
	return fract((v.x + v.y)*v.z);
}
void vertex(){ pos=VERTEX; }
void fragment(){
	float grit=grain(floor(pos*138.));
	float flake=grain(floor(pos*43.+grit*.43));
	float scorch=grain(floor(pos*26.+flake*.39));
	float top=smoothstep(.47,.92,pos.y);
	float baked=smoothstep(.12,1.06,doneness+.084*top+.032*flake);
	float toast=smoothstep(1.02,1.61,doneness+.061*scorch);
	vec3 raw=vec3(.964,.804,.58)*mix(.799,1.,smoothstep(.0,.3,pos.y));
	vec3 crust=mix(raw,COLOR.rgb,.22+.78*baked);
	crust=mix(crust,crust*vec3(.48,.31,.287),toast*(.68+.32*scorch));
	crust*=.906+.125*grit+.059*flake-.237*step(.933,grit)*step(.59,flake);
	ALBEDO=OUTPUT_IS_SRGB?crust*.929:pow(crust,vec3(2.2));
	SPECULAR=.27;
	ROUGHNESS=.654;
}
"""
const CLAY="""
shader_type spatial;
varying vec3 pos;
float grit(vec3 p){
	vec3 v=fract(p*.1531);
	v+=dot(v,v.zxy+21.31);
	return fract((v.x+v.y)*v.z);
}
void vertex(){ pos=VERTEX; }
void fragment(){
	float fleck=grit(floor(pos*58.));
	float clay=grit(floor(pos*20.+fleck*.38));
	float soot=smoothstep(1.,4.4,-pos.z)*.25;
	vec3 col=COLOR.rgb*(.942+.057*clay+.062*fleck-soot-.132*step(.96,clay)*step(.6,fleck));
	ALBEDO=OUTPUT_IS_SRGB?col*.936:pow(col,vec3(2.2));
	ROUGHNESS=.913;
	SPECULAR=.103;
}
"""
var matte=ShaderMaterial.new()
var bread_shader=Shader.new()
var enamel=StandardMaterial3D.new()
var shade=ShaderMaterial.new()
var fire=ShaderMaterial.new()
var mist=ShaderMaterial.new()
var lens:Camera3D
var glow:OmniLight3D
var tray=Node3D.new()
var drum=Node3D.new()
var rolls=[]
var sparks:MultiMesh
var rng=RandomNumberGenerator.new()

func setup(small:bool):
	lite=small
	rng.seed=375
	enamel.vertex_color_use_as_albedo=true
	enamel.vertex_color_is_srgb=true
	enamel.roughness=.41
	enamel.metallic_specular=.38
	bread_shader.code=LOAF
	matte.shader=Shader.new()
	matte.shader.code=CLAY
	shade.shader=preload("res://hearth_prop_shade.gdshader")
	fire.shader=preload("res://hearth_prop_fire.gdshader")
	fire.set_shader_parameter("base",.19)
	mist.shader=preload("res://hearth_prop_smoke.gdshader")
	_lights()
	_oven()
	_wood()
	_kitchen()
	_turntable()

func _lights():
	lens=Camera3D.new()
	add_child(lens)
	lens.current=true
	lens.fov=34.7
	lens.near=.12
	lens.far=25.
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ffe6da")
	env.ambient_light_energy=.318
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("331f22")
	lens.environment=env
	var key=DirectionalLight3D.new()
	add_child(key)
	key.rotation_degrees=Vector3(-48,-42,0)
	key.light_color=Color("fff1d4")
	key.light_energy=.516
	glow=OmniLight3D.new()
	add_child(glow)
	glow.position=Vector3(1.58,1.72,-1.67)
	glow.omni_range=6.2
	glow.omni_attenuation=1.16
	glow.light_color=Color("ff9943")
	var fill=OmniLight3D.new()
	add_child(fill)
	fill.light_color=Color("fff1e0")
	fill.position=Vector3(-1.3,3.1,1.54)
	fill.omni_range=4.66
	fill.light_energy=1.164

func _oven():
	var clay=Form.new(lite)
	var soft=Form.new(lite)
	var colours=["b56740","86432b","a44428","b45b32","994326","ba6940"]
	clay.block(Vector3(0,-.18,0),Vector3(16,.22,12),"4c2d2c")
	for row in range(-4,5):
		for i in range(-4,5):
			var p=Vector3((i+.5*(row%2))*1.56,-.09,row*1.13)
			clay.slab(p,1.545,1.115,.09,.052,["b46d48","a96445","b56f50","b66e47"][rng.randi()%4],3)
	# The back wall curves inwards to meet the shoulders of the arch.
	for row in 8:
		for i in range(-6,7):
			var a=(float(i)+.5*(row%2))*.286
			var q=Vector3(sin(a)*4.54,row*.49+.226,-cos(a)*4.14)
			var col=Color(colours[rng.randi()%6]).darkened(.47+.039*row)
			clay.block(q,Vector3(1.39,.504,.54),"352027",Basis(Y,-a))
			clay.block(q-Vector3(sin(a),0,-cos(a))*.124,Vector3(1.19,.461,.45),col,Basis(Y,-a))
	for side in [-1,1]:
		var base=X*3.81*side
		clay.block(base+Y*1.87-Z*1.37,Vector3(.72,3.74,4.11),"633526")
		for j in 7:
			var p=base+Y*(j*.532+.26)+Z*.274
			clay.block(p,Vector3(.928,.51,.934),colours[(2+j*5)%6])
			clay.block(p+Z*.481,Vector3(.675,.397,.032),colours[(2+j*5)%6])
		for h in [.05,1.344]:
			clay.slab(base+Y*h+Z*.232,1.176,1.365,.159,.102,DARK)
			clay.slab(base+Y*(h+.154)+Z*.232,1.109,1.286,.062,.115,GOLD)
		var at=base+Z*.81+Y*.756
		clay.block(at,Vector3(.887,1.106,.143),JADE)
		clay.block(at+Z*.076,Vector3(.629,.69,.039),DARK,Basis(Z,.7854))
		_wheat(clay,at+Z*.107,.81,side)
	# Arch in wedge-shaped segments with a brass inner reveal.
	for i in 23:
		var a=(i-11)*PI/23.
		var pivot=Vector3(0,1.44,.173)
		var axis=Vector3(sin(a),cos(a),0)
		var basis=Basis(Z,-a)
		clay.block(pivot+axis*4.,Vector3(.6,1.11,1.39),"542b26",basis)
		clay.block(pivot+axis*3.927,Vector3(.519,1.117,1.47),colours[(i+3)%6],basis)
		clay.block(pivot+axis*3.316,Vector3(.469,.16,1.55),DARK,basis)
		clay.block(pivot+axis*3.27+Z*.783,Vector3(.449,.045,.046),GOLD,basis)
		if i%2==1:clay.pod(pivot+axis*3.49+Z*.748,Vector3(.049,.049,.05),GOLD,O,8)
	for i in 180:
		var p=Vector3(rng.randf_range(-3.6,3.6),.01,rng.randf_range(-2.4,2.6))
		var k=rng.randf_range(.008,.028)
		clay.pod(p,Vector3(k,k*.411,k*.69),"743929" if i%3 else "f2bb79",O,5)
	soft.penumbra(O+Y*.009,3.47,3.085,.9,42)
	soft.penumbra(Vector3(2.38,.012,-1.78),2.,1.6,.88)
	clay.bake(self,matte,false)
	soft.bake(self,shade,false)

func _wheat(m,at,k,side):
	m.tube(at-Y*.381*k,at+Y*.33*k,.018*k,GOLD)
	for j in 4:
		for s in [-1,1]:
			m.pod(at+X*.077*k*s+Y*(j*.13-.163)*k,Vector3(.044,.106,.036)*k,GOLD,Z*(-.74*s),8)
	m.pod(at+Y*.326*k,Vector3(.055,.11,.033)*k,"ffdf89",Z*.16*side,8)

func _wood():
	var logs=Form.new(lite)
	var heat=Form.new(lite)
	for j in 4:
		var p=Vector3(1.71+.26*j,.167+.137*(j%2),-2.04-.151*j)
		var d=Vector3(.823,-.057,.54+.068*j)
		logs.tube(p-d,p+d,.193,"54271c",1.,11)
		for i in 8:
			var a=i*.7854
			var root=p+Vector3(-.147*sin(a),.171*cos(a),.109*sin(a))
			logs.tube(root-d*.923,root+d*.932,.036,"291b1c" if i%2 else "85381b",.84,5)
		for i in 3:
			logs.tube(p+d*(1.+i*.01),p+d*(1.009+i*.01),.157-.046*i,["bc6130","713521","a35b32"][i],1.,10)
	for i in 43:
		var p=Vector3(rng.randf_range(.51,3.44),.154,0.)
		p.z=-3.24+p.x*.54+rng.randf_range(-.393,.397)
		var s=rng.randf_range(.124,.248)
		logs.crag(p-Y*.069,s,.199,s*.99,"3d1c1d",i*.697,6)
		heat.pod(p+Y*.017,Vector3(s,.125,s),"ea4b15" if i%3 else "ff9524",O,7)
		var h=rng.randf_range(.564,1.622)
		if i%3==1:
			p.y=.225
			heat.wheel(p,[[.197,.0,"ffbe18"],[.303,.224*h,"ff9105"],[.193,.469*h,"ff5802"],[.098,.63*h,"fe4806"],[.0,h,"c62b05"]],9)
			heat.wheel(p+Z*.228,[[.126,.0,"fffbd1"],[.171,.121*h,"ffeb75"],[.148,.272*h,"ffc119"],[.066,.46*h,"ff9700"],[.0,.74*h,"ff7f0d"]],8)
			heat.wheel(p+Z*.323,[[.089,.0,"fffede"],[.124,.103*h,"fff69b"],[.069,.223*h,"ffde52"],[.0,.419*h,"ffd039"]],7)
	logs.bake(self,matte,false)
	heat.bake(self,fire,false)
	var embers=MultiMeshInstance3D.new()
	add_child(embers)
	sparks=MultiMesh.new()
	sparks.transform_format=MultiMesh.TRANSFORM_3D
	sparks.instance_count=16 if lite else 34
	var mesh=SphereMesh.new()
	mesh.rings=3
	mesh.radial_segments=5
	sparks.mesh=mesh
	embers.multimesh=sparks
	var ember=StandardMaterial3D.new()
	ember.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ember.albedo_color=Color("ffca51")
	embers.material_override=ember
	embers.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _kitchen():
	var bits=Form.new(lite)
	var sh=Form.new(lite)
	# Tea-dyed cloth, flour crock and a sprig of rosemary.
	var at=Vector3(-3.06,.027,1.89)
	for i in 12:
		for j in 12:
			var off=Vector3(i-5.5,0,j-5.5)*.157
			bits.block(at+off,Vector3(.157,.034,.157),["fff4ce","ee9770","c45943"][i%2+j%2])
	var bowl=at+Y*.043+Z*.041
	bits.wheel(bowl,[[.329,0.,"19383d"],[.53,.22,"23655c"],[.631,.52,"358579"],[.615,.577,GOLD],[.564,.502,"fff3c1"],[.403,.204,"ffe1a4"],[0.,.173,"be7d42"]],32)
	bits.bead(bowl,.608,.557,.031,GOLD)
	bits.bead(bowl,.585,.389,.016,"ffe6ad")
	bits.pod(bowl+Y*.429,Vector3(.569,.234,.562),"fff3d5",O,16)
	sh.penumbra(bowl,.91,.816,.77)
	for i in 6:
		var a=Vector3(-.337+.396*i,0.,0.)
		bits.crumb(at+X*.564+Z*.54+Y*.022+a*.14,12,.286,"ffe9cd")
	var pin=bowl+Y*.604
	bits.tube(pin,pin+Vector3(-.584,.629,.026),.062,"a74e23",1.358,12)
	bits.pod(pin+Vector3(-.584,.629,.026),Vector3(.093,.081,.093),GOLD,O,9)
	var start=Vector3(2.117,.071,2.146)
	for n in 3:
		var d=Vector3(.311+n*.408,.043,-1.16+n*.238)
		bits.tube(start,start+d,.022,"58723d",.566,8)
		for j in 9:
			var s=1 if j%2 else -1
			var leaf=start+d*(.16+j*.092)
			bits.pod(leaf+Vector3(.065*s,.05,.032*s),Vector3(.059,.041,.159),"a4bb56" if j%3 else "54934c",Vector3(.487,-.553-.719*s,0.),7)
		bits.flower(start+d+Y*.092,1.087,"fff5bf")
		sh.penumbra(start+d*.57-Y*.074,.61,.602,.41)
	bits.bake(self,matte,false)
	sh.bake(self,shade,false)

func _turntable():
	add_child(tray)
	tray.add_child(drum)
	var tin=Form.new(lite)
	var sh=Form.new(lite)
	var paddle=Form.new(lite)
	paddle.tube(Y*.117,Y*.217,2.06,"2d242b",1.026,54)
	var pos=Y*.149+Z*2.016
	paddle.tube(pos,pos+Z*.754,.141,DARK,1.,12)
	paddle.tube(pos+Z*.199,pos+Z*.388,.216,GOLD,.992,18)
	paddle.tube(pos+Z*.272,pos+Z*2.468,.172,"90401f",1.283,16)
	for i in 4:
		var pt=pos+Z*[.28,.392,1.91,2.238][i]
		paddle.tube(pt,pt+Z*.067,.193+i*.012,GOLD,1.,14)
	paddle.pod(pos+Z*.636+Y*.174,Vector3(.071,.029,.084),GOLD,O,8)
	paddle.bake(tray,enamel,false)
	tin.wheel(O,[[1.91,.155,"1c232d"],[2.131,.211,DARK],[2.218,.346,JADE],[2.217,.385,GOLD],[2.141,.38,"f7d891"],[2.04,.266,JADE],[1.91,.247,"433035"],[1.874,.246,"ad6c37"],[1.843,.249,"ac6950"],[0.,.249,"d6905f"]],72)
	tin.bead(O,2.189,.387,.027,GOLD,72)
	for i in 48:
		var a=TAU*i/48
		var d=Vector3(sin(a),0,cos(a))
		tin.pod(d*2.045+Y*.281,Vector3(.031,.019,.098),"f5c677" if i%3 else "fff6c4",Vector3(-.55,a,.03),6)
	for i in 2:
		var p=BANK*(1.013 if i==0 else -1.013)+Y*.257
		var food=Bun.new()
		drum.add_child(food)
		food.position=p
		food.rotation.y=-.719 if i==0 else -.428
		food.setup(lite)
		food.material.shader=bread_shader
		food._toast(O,1.154,0.,0)
		food._bake(food.model)
		rolls.append(food)
		sh.penumbra(p,1.614,1.373,.965,28)
		for j in 2:tin.crumb(p+X*(.611 if j else -.611),32,.68,"8a4b2e")
		# Sesame shed on the iron rim during the turn.
		for j in 22:
			var a=TAU*rng.randf()
			var grain=p+Vector3(cos(a)*1.123,.008,sin(a)*1.053)
			if grain.length()<1.89:
				tin.pod(grain,Vector3(.023,.012,.044),"f3cc86" if j%3 else "8b421b",Y*a,6)
		var steam=MeshInstance3D.new()
		food.add_child(steam)
		steam.mesh=QuadMesh.new()
		steam.mesh.size=Vector2(1.87,1.433)
		steam.position=Y*1.591
		steam.material_override=mist
		steam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tin.bake(drum,enamel,false)
	sh.bake(drum,shade,false)

func step(t,flame,angle,slide,toast):
	fire.set_shader_parameter("t",t)
	fire.set_shader_parameter("heat",maxf(.295,flame))
	mist.set_shader_parameter("t",t)
	mist.set_shader_parameter("hot",smoothstep(.48,.97,(toast[0]+toast[1])*.5))
	glow.light_energy=(1.3+7.7*flame)*(1.+.078*sin(t*14.)+.041*cos(t*23.))
	for j in sparks.instance_count:
		var a=fposmod(t*(.476+.18*sin(j*.84))+.617*j,1.)
		var x=1.99+1.336*sin(1.63*j)+.194*sin(7.*a+j)*a
		var p=Vector3(x,.47+a*3.34,-3.16+.567*x+.254*sin(j*3.41))
		var k=.047*sin(PI*a)*(.385+flame)
		sparks.set_instance_transform(j,Transform3D(Basis.from_scale(Vector3(k,k*1.43,k)),p))
	drum.rotation.y=angle
	tray.position=Vector3(0,.026+.082*slide,slide*1.116-.153)
	for j in 2:
		var crisp=toast[j]
		var roll=rolls[j]
		roll.material.set_shader_parameter("doneness",crisp)
		roll.scale.y=.676+.363*smoothstep(0.,.943,crisp)
	lens.position=Vector3(0.,5.814+slide*1.038,7.539+slide*.017)
	lens.look_at(Vector3(0.,.092,-.115+slide*.709),Y)
