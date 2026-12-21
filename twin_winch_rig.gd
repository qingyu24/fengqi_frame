extends Node3D
# The table uses pixel units, with Y above the water and depth foreshortened by
# the orthographic camera. Moving pieces have their own local pivot.
const Kit=preload("res://cave_shapes.gd")
const C=[Vector2(234,389), Vector2(1046,389)]
const YS=.89442719
const ZS=.44721360
const PINE=["85462c","a15c36","914c2f","9a5431","a8653b","7e442c"]
const UP=Vector3.UP
const X=Vector3.RIGHT
var deck=Node3D.new()
var mat=ShaderMaterial.new()
var school=[]
var rand=RandomNumberGenerator.new()
var rotors=[]
var gates=[]
var floats=[]
var tide=ShaderMaterial.new()
var branch
var basket

func v(x,y,h):
	return Vector3(x-640,h,(y-400+h*ZS)/YS)

func build(lite,day):
	rand.seed=38011
	add_child(deck)
	deck.scale=Vector3.ONE*.01
	var cam=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=8.
	cam.position=Vector3(0,2,1).normalized()*16.
	add_child(cam)
	cam.look_at(Vector3.ZERO)
	cam.current=true
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d6ecff")
	env.ambient_light_energy=.54
	cam.environment=env
	var sun=DirectionalLight3D.new()
	sun.light_color=Color("ffedce")
	sun.light_energy=1.32
	sun.rotation_degrees=Vector3(-57,-39,0)
	sun.shadow_enabled=not lite
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=26
	sun.shadow_opacity=.75
	add_child(sun)
	_materials()
	var b=Kit.new(lite)
	_water()
	for i in 2:
		_bank(b,i)
		_wheel(b,i)
		_gate(i)
		_buoy(i)
	for j in 3:
		var x=448+192*j
		b.block(v(x,248,22),Vector3(40,144,103),"384547")
		b.block(v(x,214,90),Vector3(47,12,109),"a9a385")
		b.block(v(x,211,97),Vector3(38,5,100),"d2c19a")
		for k in 4:
			b.block(v(x,196+k*9,100),Vector3(22 if k%2==0 else 11,2,3),"876742")
		for d in [-1,1]:
			var o=v(x,208+33*d,100)
			b.tube(o,o+UP*8,9,"463429",1.,6)
			b.tube(o+UP*8,o+UP*11,6,"e1a54d",.8,6)
	b.bake(deck,mat)
	_log()
	_tray()
	_fish()
	tide.set_shader_parameter("shift",float(day%17))

func _materials():
	# A directional grain in object space keeps the finish on the moving wood.
	# Soft occlusion under the casting and rim is retained without mobile shadows.
	var wood=Shader.new()
	wood.code="""
shader_type spatial;
varying vec3 point;
varying vec3 local;
void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz*100.;
	local=VERTEX;
}
void fragment(){
	vec3 pigment=COLOR.rgb;
	float brass=smoothstep(.70,.98,pigment.r)*smoothstep(.42,.76,pigment.g)*(1.-smoothstep(.59,.86,pigment.b));
	vec2 delta=vec2(abs(point.x)-406.,point.z-38.);
	float radius=length(delta);
	float occlusion=1.;
	if(point.y<39.){
		float footprint=1.-smoothstep(172.,226.,length(delta-vec2(6.,9.)));
		occlusion=1.-.7*footprint;
		occlusion*=.71+.29*smoothstep(12.,43.,abs(abs(point.x)-218.));
	} else if(point.y<94.){
		occlusion=.55+.45*smoothstep(32.,101.,abs(radius-130.));
	}
	float falloff=.71+.29*(1.-smoothstep(240.,675.,length(point.xz*vec2(.8,1.25))));
	float grain=sin(local.x*.87+.62*sin(local.z*.05)+.22*sin(local.z*.15));
	float edge=sin(local.x*.29+sin(local.z*.03)+local.z*.014);
	float streak=(.055*grain+.075*edge)*(1.-brass);
	float varnish=clamp(occlusion*falloff*(1.+streak),.16,1.14);
	if(!OUTPUT_IS_SRGB){
		pigment=pow(pigment,vec3(2.2));
	}else{
		varnish=sqrt(varnish);
	}
	ALBEDO=pigment*varnish;
	ROUGHNESS=mix(.69,.36,brass);
	SPECULAR=.19+brass*.3;
}
"""
	mat.shader=wood

func _bank(b,i):
	var d=1-i*2
	var ox=223+i*834
	b.block(v(ox,400,0),Vector3(434,40,1190),"3c2926")
	for j in 8:
		var pos=v(ox+d*(j*55-192),400,24)
		var hue=PINE[rand.randi()%6]
		b.block(pos,Vector3(53.3,16,1170),hue)
		b.block(pos-X*25+UP*8,Vector3(2,2,1170),Color(hue).lightened(.21))
		for k in 21:
			var a=pos+UP*8.25+Vector3(rand.randf_range(-24,23),0,rand.randf_range(-500,500))
			var tone=Color(hue).lightened(.17) if k%3 else Color(hue).darkened(.26)
			b.pod(a,Vector3(rand.randf_range(.7,2.7),.55,rand.randf_range(14,84)),tone,Vector3.ZERO,5)
		for y in [105,626]:
			var p=v(pos.x+640,y,32)
			b.tube(p,p+UP*3,5,"3d2c25",.9)
			b.tube(p+UP*3,p+UP*4,3,"bf9565")
	var rim=ox+d*199
	b.block(v(rim,400,26),Vector3(26,62,1100),"462723")
	b.block(v(rim,385,59),Vector3(18,5,1100),"d6934f")
	for y in [100,322,513,665]:
		b.block(v(rim,y,48),Vector3(31,35,20),"314649")
	for y in [208,222]:
		b.tube(v(ox,y,42),v(ox+d*216,y,84),5,"41251e")
		b.tube(v(ox,y-4,46),v(ox+d*216,y-4,88),5,"dfb675")
	# Mooring bollards, coils of spare line and creeping leaves.
	for y in [77,630]:
		var anchor=v(ox-d*173,y,36)
		b.tube(anchor,anchor+UP*59,28,"522e21",.91,12)
		b.tube(anchor+UP*59,anchor+UP*62,23,"d38747",.87,12)
		for a in 3:
			_ring(b,anchor+UP*(10+a*10),25.,34.,9.,"eec882",20)
		for k in 14:
			var root=anchor+Vector3(d*rand.randf_range(-22,68),rand.randf_range(4,28),rand.randf_range(-53,34))
			var basis=Vector3(.4,rand.randf_range(-2,2),.2)
			b.pod(root,Vector3(9,4,22),["4e7943","78973e","b0ba4b","437451"][k%4],basis,7)
	for y in [89,631]:
		var hook=v(ox+d*128,y,47)
		for j in 4:
			_ring(b,hook+UP*j*8,25+j*2,35+j*2,8,"d5a360",22)
		b.tube(hook+X*d*35,hook+X*d*76+Vector3(0,5,36),5,"e3b96e")

func _rad(a):
	return Vector3(sin(a),0,-cos(a))

func _ring(b,p,inner,r,h,tone,n=56):
	var c=Color(tone)
	var z=UP*h*.5
	for j in n:
		var u=_rad(TAU*j/n)
		var w=_rad(TAU*(j+1)/n)
		var a=p+u*r
		var f=p+w*r
		var s=p+u*inner
		var t=p+w*inner
		b.plane(s+z,a+z,f+z,t+z,c)
		b.plane(a+z,a-z,f-z,f+z,c.darkened(.18))
		b.plane(s+z,t+z,t-z,s-z,c.darkened(.32))

func _wheel(b,i):
	var center=v(C[i].x,C[i].y,101)
	var base=center-UP*57
	b.tube(base-UP*8,base,202,"492c22",.99,56)
	b.tube(base,base+UP*6,193,"233f40",.99,56)
	_ring(b,base+UP*7,166,188,6,"426465")
	_ring(b,base+UP*7,119,123,5,"987249")
	_ring(b,base+UP*12,84,95,6,"9f6535")
	for j in 48:
		var a=j*TAU/48
		var tall=j%4==0
		b.block(base+UP*11+_rad(a)*177,Vector3(3.6 if tall else 2,4,18 if tall else 9),"e6c086" if tall else "97aaa0",Basis(UP,-a))
	for j in 5:
		_ring(b,base+UP*(11+j*8),55,79,7,["a27645","d3a762"][j%2],36)
	# Fixed enamel indicator on the backing plate.
	for h in [0,1]:
		b.block(base+Vector3(0,15+h*4,-203),Vector3(34-h*6,7,37-h*3),["57452e","ecab45"][h])
	b.block(base+Vector3(0,23,-203),Vector3(11,5,33),"fffcec")
	var m=Kit.new()
	_ring(m,Vector3.ZERO,123,163,24,"62301f")
	_ring(m,UP*12,123,163,10,"bd6630")
	_ring(m,UP*18,128,158,4,"e09a4f")
	_ring(m,UP*21,134,137,3,"b77237")
	_ring(m,UP*21,151,153,3,"f5bc6c")
	_ring(m,UP*11,120,125,17,"dbc07a")
	_ring(m,UP*11,162,165,17,"ffce72")
	for j in 8:
		var a=j*TAU/8
		var n=_rad(a)
		var axis=Basis(UP,-a)
		m.tube(n*30,n*123,19,"a25028",.62,10)
		m.tube(n*49,n*61,21,"dea250",.83,10)
		m.tube(n*102,n*116,14,"bc8542",1.2,10)
		var p=n*143
		m.block(p+UP*15,Vector3(32,18,48),"473625",axis)
		m.block(p+UP*25,Vector3(28,5,47),"34736f",axis)
		m.block(p+UP*28,Vector3(24,2,44),"205052",axis)
		m.tube(p+UP*28,p+UP*34,8,"eeb34e",.83,6)
		m.tube(n*159,n*172,12,"6d3220",1.1,12)
		m.tube(n*170,n*177,15,"f4c162",.86,12)
		m.tube(n*177,n*196,12,"9c442a",1.24,12)
		m.pod(n*197,Vector3(15,15,15),"ca7241",Vector3.ZERO,12)
		var half=_rad(a+PI/8)*144+UP*22
		m.tube(half,half+UP*3,6,"673823",.86)
		m.tube(half+UP*3,half+UP*6,4,"ffe190",.9)
	# Porcelain stripe, thick enough to read while the hand covers the grip.
	m.block(Vector3(0,21,-101),Vector3(14,9,59),"fffdeb")
	m.block(Vector3(0,35,-147),Vector3(15,5,48),"fffdeb")
	m.tube(Vector3(0,30,-147),Vector3(0,48,-147),20,"fffbea",.92,20)
	m.tube(Vector3(0,48,-147),Vector3(0,54,-147),13,"d59137",1.,20)
	m.pod(Vector3(0,53,-147),Vector3(11,6,11),"fff7dd")
	m.tube(UP*-50,UP*24,50,"572d22",1.,36)
	m.tube(UP*24,UP*31,49,"e4a24a",.94,36)
	m.tube(UP*31,UP*34,39,"154245",.95,32)
	_ring(m,UP*35,30,32,3,"ffca6e",36)
	for j in 8:
		var a=j*TAU/8
		m.block(_rad(a)*19+UP*36,Vector3(3 if j%2 else 6,4,13 if j%2 else 19),"efb257",Basis(UP,-a))
	m.tube(UP*35,UP*43,13,"f8c86d",.8,6)
	var mesh=m.bake(deck,mat)
	mesh.position=center
	rotors.append(mesh)

func _gate(i):
	var b=Kit.new()
	for j in 11:
		var pos=X*(j*13-65)
		b.block(pos,Vector3(12,128,25),PINE[(j*7)%6])
	b.block(UP*65,Vector3(149,10,32),"cf8140")
	for y in [-24,36]:
		b.block(Vector3(0,y,16),Vector3(149,14,8),"274549")
	for x in [-59,59]:
		b.block(Vector3(x,4,23),Vector3(11,134,10),"2d5051")
		for y in [-24,36]:
			b.tube(Vector3(x,y,28),Vector3(x,y,33),5,"e9b655",.9,6)
	gates.append(b.bake(deck,mat))

func _buoy(i):
	var b=Kit.new()
	for j in 3:
		var o=X*(j-1)*42
		b.pod(o,Vector3(11,12,12),"d6673c" if j%2 else "fff5c6")
		b.tube(o+UP*8,o+UP*15,5,"8c4927")
	b.tube(X*-76,X*76,2,"e5c28d")
	floats.append(b.bake(deck,mat))

func _log():
	var b=Kit.new()
	var p=Vector3(-107,0,0)
	var t=Vector3(102,0,0)
	b.tube(p,t,25,"65351d",.8,12)
	for j in 11:
		var a=TAU*j/11.
		var n=Vector3(0,sin(a),cos(a))
		b.tube(p+n*22,t+n*17,6,PINE[j%6],.89,6)
	for j in 2:
		var o=p if j==0 else t
		var side=X*(j*2-1)
		for k in 4:
			b.tube(o+side*k,o+side*(k+1),22-j*4-k*5,["e2a45a","b5682e"][k%2],.94,12)
	var fork=Vector3(-10,29,-46)
	b.tube(X*-55,fork,16,"844525",.54)
	b.tube(fork,fork+Vector3(8,1,-16),9,"a95a2b",.66)
	b.tube(X*27,X*58+UP*33,13,"844525",.69)
	b.tube(X*58+UP*33,X*61+UP*36,8,"f2b665",.93)
	for j in 5:
		var a=j*1.8
		b.pod(fork+_rad(a)*19+UP*j,Vector3(9,4,25),["76a743","9cc04c","779b3a"][j%3],Vector3(0,-a,.4))
	branch=b.bake(deck,mat)

func _tray():
	var b=Kit.new()
	for j in 22:
		b.block(X*(j*13-136.5),Vector3(11,9,70),"a66837" if j%2 else "cc9050")
	for d in [-1,1]:
		var end=Vector3(140*d,16,0)
		b.block(end,Vector3(14,37,94),"694029")
		b.tube(end,end+X*56*d,7,"68432c")
		for j in 3:
			var p=Vector3(0,j*10+6,37*d)
			b.tube(p-X*144,p+X*144,6,["8c4e28","d89342","f7cc74"][j])
		for k in 8:
			b.block(Vector3(k*38-133,15,42*d),Vector3(7,34,8),"ad692b")
	basket=b.bake(deck,mat)

func _fish():
	for i in 4:
		var b=Kit.new()
		var tone=["df6d29","ffc75b","e79131","ec6b35"][i]
		b.pod(Vector3.ZERO,Vector3(11,8,24),tone,Vector3.ZERO,12)
		b.pod(Vector3(0,5,-5),Vector3(9,4,9),"fff4cc")
		for side in [-1,1]:
			b.pod(Vector3(side*11,0,2),Vector3(4,3,9),"ffc561",Vector3(0,side*.71,0))
			b.pod(Vector3(side*7,5,-13),Vector3.ONE*2.5,"392a24")
			b.pod(Vector3(side*5,1,25),Vector3(5,3,13),tone,Vector3(0,side*.53,0))
		var koi=b.bake(deck,mat,false)
		koi.visible=false
		school.append(koi)

func swim(clock):
	for i in 4:
		var fish=school[i]
		fish.visible=clock>=0.
		if not fish.visible:continue
		var age=clock+(i-1.5)*.84
		var x=549+182*(i%2)+sin(age*1.62+i*1.3)*42
		var y=413+115*floori(i/2.)+sin(age*1.15+i)*34+cos(age+i*3.)*15
		fish.position=v(x,y,4)
		fish.rotation=Vector3(.1*sin(age*6.),sin(age*2.+i)*.38+sin(age*9.)*.19,.21*cos(age*5.))

func _water():
	var plane=PlaneMesh.new()
	plane.size=Vector2(520,1400)
	var surface=MeshInstance3D.new()
	surface.mesh=plane
	var shader=Shader.new()
	shader.code="""
shader_type spatial;
render_mode unshaded;
uniform vec2 flow;
uniform float clock;
uniform float shift;
uniform vec2 log_center;
uniform vec2 tray_center;
uniform float incline;
void fragment(){
	vec2 p = (UV-.5)*vec2(520.,1252.);
	float speed = p.x < 0. ? flow.x : flow.y;
	float t = clock * .8 + shift;
	float u = p.x + 8.*sin(.04*p.y-t)+5.*sin(.11*p.y+.03*p.x+.26*t);
	float v = p.y - t*52. + 4.*sin(.07*p.x+.7*t);
	float glint=sin(.14*v+.85*sin(u*.061))+cos(u*.052+v*.12)+.64*sin(.095*u-v*.032)+.32*sin(.033*p.y+.087*p.x-t);
	float lane=abs(abs(p.x)-95.);
	float y=p.y+135.;
	float s=max(0.,y);
	float stream = (1.-smoothstep(38.,86.,lane+glint*6.))*smoothstep(0.,25.,s);
	float bank=smoothstep(120.,198.,abs(p.x));
	vec3 hue = mix(vec3(.013,.166,.189),vec3(.012,.41,.426),.58+.19*sin(u*.018+v*.023));
	hue += stream*speed*.18*vec3(.5,1.,.91);
	hue *= 1.-bank*.6;
	hue += .06*step(1.84,glint)+.42*step(2.32,glint);
	float spray=sin(.33*u+sin(.07*v))*.45+glint*.25+sin(p.x*.1+p.y*.11-t*2.)*.1;
	spray+=.36*sin(.084*p.y-t*12.+.08*u+sin(.13*u));
	float surge=stream * speed * (1.-smoothstep(12.,156.,s));
	hue=mix(hue,vec3(.74,1.,.95),clamp(surge*(1.1+spray),0.,1.));
	hue += .18 * step(.76,spray)*stream;
	vec2 shadow=p-log_center-vec2(6.,9.);
	shadow.y+=incline*shadow.x;
	float wake=length(vec2(max(0.,abs(shadow.x)-88.),shadow.y));
	hue*=.4+.6*smoothstep(18.,38.,wake);
	hue+=.36*(1.-smoothstep(0.,2.,abs(wake+glint*1.5-27.)))*step(.7,glint);
	vec2 basket=abs(p-tray_center-vec2(9.,8.));
	hue*=.46+.54*smoothstep(0.,15.,max(basket.x-143.,basket.y-38.));
	float side = sign(p.x);
	float lane_x = p.x - 96.*side - 4.;
	float bob = clock*2.+max(side,0.);
	float lanyard = clamp(round(lane_x/42.),-1.,1.)*42.;
	vec2 buoy=vec2(lane_x-lanyard,p.y+300.-sin(bob)*6.+sin(clock+max(side,0.))*.073*lanyard);
	hue*=.6+.4*smoothstep(8.,16.,length(buoy));
	hue*=.52+.48*smoothstep(0.,40.,abs(p.y+136.));
	if(OUTPUT_IS_SRGB){hue=sqrt(hue);}
	ALBEDO=hue;
}
"""
	tide.shader=shader
	surface.material_override=tide
	deck.add_child(surface)

func sync(t,angles,flows,log_pos,tray_pos,held):
	tide.set_shader_parameter("clock",t)
	tide.set_shader_parameter("log_center",log_pos-Vector2(640,400))
	tide.set_shader_parameter("tray_center",tray_pos-Vector2(640,400))
	tide.set_shader_parameter("flow",Vector2(flows[0],flows[1]))
	for i in 2:
		rotors[i].rotation.y=-angles[i]
		gates[i].position=v(544+i*192,261,0)-UP*(138.*flows[i]-23.)
		floats[i].position=v(544+i*192,93+sin(t*2+i)*6,7)
		floats[i].rotation.y=sin(t+i)*.08
	branch.position=v(log_pos.x,log_pos.y,54 if held else 18)
	var yaw=.1+.08*sin(t*1.6)+.28*(flows[0]-flows[1])
	branch.rotation=Vector3(.15*sin(t*1.4),yaw,.05*cos(t*1.7))
	tide.set_shader_parameter("incline",yaw*YS)
	basket.position=v(tray_pos.x,tray_pos.y,19)
