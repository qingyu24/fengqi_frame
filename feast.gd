extends Node3D
const Guest=preload("res://feast_guest.gd")
const Foods=preload("res://hearth_food.gd")
const Data=preload("res://hearth_table.gd")
const Prop=preload("res://hearth_prop.gd")
const U=Vector3.UP
const Z=Vector3.BACK
const X=Vector3.RIGHT
const O=Vector3.ZERO
const PLACE=[Vector3(-.674,0,-1.25),Vector3(.674,0,-1.25),Vector3(-2.028,0,-1.168),Vector3(2.028,0,-1.168),Vector3(-3.05,0,.338),Vector3(3.05,0,.338)]
const ANGLE=[.125,-.125,.221,-.221,.966,-.966]
const CREAM="fff1c7"
const OAK="904828"
const GOLD="eda84c"
const JADE="26705f"
const LINEN="dc653c"
const H=.837
var cast=[]
var chair
var seat_motion=false
var steam=[]
var cam
var material=StandardMaterial3D.new()
var lite=false
var now=0.
var current=-1
var aim=O
var back=O
var bearing=0.
var height=.43
var radius=7.8
var ready_for_focus=false
var since=0.
var b
var glow
var shade
var shimmer
var halos
var random=RandomNumberGenerator.new()
func setup(small:bool,dishes:Array,focus:int=-1):
	if cam:return
	lite=small
	cam=Camera3D.new()
	add_child(cam)
	cam.current=true
	cam.fov=39.
	cam.near=.05
	cam.far=37.
	var e=Environment.new()
	cam.environment=e
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_energy=.481
	e.ambient_light_color=Color("ffdfdf")
	e.background_mode=Environment.BG_COLOR
	e.background_color=Color("ffa071")
	var gl=RenderingServer.get_current_rendering_method()=="gl_compatibility"
	for j in 2:
		var s=DirectionalLight3D.new()
		add_child(s)
		s.rotation_degrees=[Vector3(-48,-123,0),Vector3(-35,33,0)][j]
		s.light_color=Color("ffcc82" if j==0 else "fff4d6")
		s.light_energy=[1.12,.51][j]*(.64 if gl else 1.)
		if j==0 and not small:
			s.shadow_enabled=true
			s.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
			s.directional_shadow_max_distance=13.4
			s.shadow_opacity=.51
			s.shadow_bias=.018
	var lamp=OmniLight3D.new()
	add_child(lamp)
	lamp.light_color=Color("ffd08c")
	lamp.omni_range=4.8
	lamp.position=Vector3(.34,2.32,.5)
	lamp.light_energy=.66 if gl else 1.34
	material.vertex_color_use_as_albedo=true
	material.vertex_color_is_srgb=true
	material.roughness=.8
	material.metallic_specular=.23
	random.seed=641231
	b=Prop.new(small)
	shade=Prop.new(small)
	glow=Prop.new(small)
	halos=Prop.new(small)
	shimmer=StandardMaterial3D.new()
	shimmer.vertex_color_use_as_albedo=true
	shimmer.vertex_color_is_srgb=true
	shimmer.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in mini(dishes.size(),6):
		var a=Guest.new()
		add_child(a)
		a.build(Data.LETTERS[i][0],small)
		a.rotation.y=ANGLE[i]
		a.position=PLACE[i]
		cast.append(a)
		var portion=Foods.new()
		add_child(portion)
		portion.setup(true)
		portion.position=plate_pos(i)
		portion.scale*=.28
		portion.rotation.y=ANGLE[i]
		portion.step(0.,{"phase":"preview","recipe":int(dishes[i])})
		if int(dishes[i]) in [0,1,2,3]:
			var v=MeshInstance3D.new()
			v.mesh=QuadMesh.new()
			v.mesh.size=Vector2(.49,.423)
			v.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			v.material_override=ShaderMaterial.new()
			v.material_override.shader=preload("res://hearth_prop_smoke.gdshader")
			v.material_override.set_shader_parameter("hot",.56)
			v.position=plate_pos(i)+U*(.468 if int(dishes[i]) in [1,2,3] else .364)
			add_child(v)
			steam.append(v)
	seat_motion=cast.size()==6 and focus in [-1,5]
	table()
	garden()
	b.bake(self,material)
	var shadow_paint=StandardMaterial3D.new()
	shadow_paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	shadow_paint.vertex_color_use_as_albedo=true
	shadow_paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.bake(self,shadow_paint,false)
	glow.bake(self,shimmer,false)
	var aureole=shadow_paint.duplicate()
	aureole.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	halos.bake(self,aureole,false)
	halos=null
	b=null
	shade=null
	glow=null
	set_focus(focus)
	step(0.)
	ready_for_focus=true

func plate_pos(i):
	if i>3:return Vector3(-2.096 if i==4 else 2.096,H+.019,.526)
	return PLACE[i]+Vector3(0,H+.019,.883)
func set_focus(focus:int):
	current=focus if focus>=0 and focus<cast.size() else -1
	since=0.
func at(index:int)->Vector2:
	if index<0 or index>=cast.size():return Vector2(-500.,-500.)
	var a=cast[index]
	var p=a.rig.global_transform*a.rig.get_bone_global_pose(a.head).origin
	return cam.unproject_position(p)*Vector2(800.,534.)/get_viewport().get_visible_rect().size.max(Vector2.ONE)

func step(dt:float):
	if cam==null:return
	now+=dt
	since+=dt
	var t=1.-exp(-dt*6.53) if ready_for_focus else 1.
	var target=Vector3(0,1.106,0)
	var yaw=.038*sin(now*.35)
	var pitch=.422
	var dist=8.52
	for i in cast.size():
		var serving=0.
		if i==0:
			serving=1. if cast.size()<6 else (1.-smoothstep(.42,1.58,now) if seat_motion else 0.)
			chair.position=-Z*.824*(1.-smoothstep(.21,1.14,now) if seat_motion else (1. if cast.size()<6 else 0.))
		var a=cast[i]
		a.position=PLACE[i]+(U*.201-Z*.387-X*.076)*serving
		var hello=1.-smoothstep(1.26,2.4,since) if current==i else 0.
		a.dine(now,serving,maxf(hello,serving*.79))
	if current>=0:
		var lead=PLACE[current]
		target=lead.lerp(plate_pos(current),.5)
		target.y=1.48 if current==0 else 1.41
		pitch=.329
		yaw=ANGLE[current]*.731
		dist=3.80
	bearing=lerp_angle(bearing,yaw,t)
	radius=lerpf(radius,dist,t)
	height=lerpf(height,pitch,t)
	aim=aim.lerp(target,t)
	back=Vector3(sin(bearing)*cos(height),sin(height),cos(bearing)*cos(height))
	cam.position=aim+radius*back
	cam.look_at(aim,U)
	for i in steam.size():
		steam[i].rotation=cam.rotation
		steam[i].material_override.set_shader_parameter("t",now+i*1.223)

func table():
	b.slab(Vector3(0,H-.145,0),5.402,1.98,.143,.183,OAK)
	b.slab(Vector3(0,H-.062,0),5.456,2.034,.062,.19,"ba6439")
	for i in 6:
		var d=PLACE[i]
		var wood=b
		if i==0:
			# Pull out He Man’s stool before he sits. The footrest
			# stays on the floor, just behind the near legs.
			b.block(d-Z*.388+U*.09,Vector3(.652,.178,.411),OAK)
			b.block(d-Z*.388+U*.19,Vector3(.674,.033,.42),"c37842")
			wood=Prop.new(lite)
		var frame=Basis(U,ANGLE[i])
		wood.block(d+U*.407,Vector3(.69,.097,.663),OAK,frame)
		for side in [-1.,1.]:
			var p=d+frame*Vector3(.263*side,0.,-.251)
			wood.tube(p,p+U*1.12,.052,OAK)
			wood.tube(p+frame.z*.522,p+U*.371+frame.z*.522,.052,OAK)
		wood.block(d+U*.991-frame.z*.251,Vector3(.622,.206,.088),JADE,frame)
		wood.block(d+U*.473,Vector3(.596,.068,.547),LINEN if i%2 else JADE,frame)

		shade.penumbra(d+U*.016,.601,.482,.33)
		for y in [.934,1.034]:
			wood.block(d+U*y-frame.z*.205,Vector3(.614,.012,.014),GOLD,frame)
		if i==0:chair=wood.bake(self,material)
		var plate=plate_pos(i)
		var top=Vector3(plate.x,H+.009,plate.z)
		b.tube(top,top+U*.004,.405,"b46632",1.,27)
		b.tube(top+U*.004,top+U*.008,.383,CREAM,1.,27)
		b.bead(top,.384,.007,.012,"f3b964",21)
		shade.penumbra(top+U*.01,.401,.381,.37 if i<cast.size() else .12)
		if i>=cast.size():
			var towel=Basis(U,.146*i)
			b.block(top+U*.028,Vector3(.217,.023,.404),JADE,towel)
			b.block(top+U*.034,Vector3(.224,.027,.057),"efab36",towel)
		var base=top+X*.467
		b.pod(base+U*.024+Z*.112,Vector3(.044,.014,.062),"f9d392",O,7)
		b.tube(base+U*.025+Z*.112,base+U*.015-Z*.136,.014,"e1a957")
		b.tube(base+U*.015-Z*.035,base+U*.015-Z*.136,.022,OAK)
		if i<4:
			var cup=top-X*.49-Z*.16
			b.wheel(cup,[[.082,0.,"6f4327"],[.118,.046,CREAM],[.115,.184,CREAM],[.106,.187,GOLD],[.094,.14,"cc8131"],[0.,.146,"913822"]],15)
			b.bead(cup,.116,.135,.011,LINEN)
			shade.penumbra(cup,.206,.168,.294)
	for x in [-2.14,2.14]:
		for s in [-.712,.712]:
			var foot=X*x+Z*s
			b.tube(foot,foot+U*.727,.097,OAK,1.32)
			b.tube(foot+U*.13,foot+U*.18,.113,GOLD)
			shade.penumbra(foot+U*.008,.42,.24,.63)
		b.block(X*x+U*.24,Vector3(.14,.106,1.49),OAK)
	b.block(U*.33,Vector3(4.26,.122,.14),OAK)
	# A woven checked cloth, with a hem over the camera side.
	b.slab(U*H,3.341,2.056,.006,.038,"256758")
	for side in [-1.,1.]:
		var strip=X*side*1.612
		b.block(strip+U*(H+.007),Vector3(.032,.002,2.016),CREAM)
		b.block(strip+U*.676+Z*1.041,Vector3(.032,.34,.009),CREAM)
	b.block(U*.675+Z*1.024,Vector3(3.337,.343,.019),"257361")
	b.block(U*.559+Z*1.039,Vector3(3.336,.029,.013),CREAM)
	for n in 23:
		var p=X*(n-11)*.141
		b.block(p+U*.701+Z*1.039,Vector3(.064,.064,.009),"d2e8b2",Basis(Z,PI*.25))
		b.block(p+U*.489+Z*1.024,Vector3(.075,.027,.022),"eece82")
	for i in 17:
		var side=i-8.
		b.block(X*side*.193+U*(H+.0063),Vector3(.066,.001,2.02),"307d6d")
		if i<11:b.block(Z*(i-5)*.193+U*(H+.0071),Vector3(3.166,.001,.091),"398373")
	for side in [-1.,1.]:
		var jar=X*1.163*side+U*(H+.01)+Z*.507
		b.wheel(jar,[[.118,0.,"df8f26"],[.152,.037,"e7ab39"],[.115,.25,"c35634"],[.099,.281,CREAM]],16)
		b.bead(jar,.122,.247,.018,"ba4f1e",14)
		for j in 4:
			var axis=Vector3(.13*sin(j*2.426),.362+.129*sin(j*1.796),.069*cos(j*2.426))
			var tip=jar+axis
			b.tube(jar+U*.143,tip,.013,JADE,1.,5)
			b.leaf(jar+U*.231,jar+Vector3(.271*sin(j*1.744),.297,.235*cos(j*1.817)),.072,"72ab3a")
			b.flower(tip,.684,"fff8cf" if j%2 else "f3b328")
		shade.penumbra(jar,.258,.248,.494)
	var cake=U*(H+.012)+Z*.575
	b.tube(cake,cake+U*.021,.362,"c26f38",1.155,20)
	for j in 8:
		var a=j*2.39
		var p=cake+U*(.115 if j<6 else .254)+Vector3(.236*sin(a),0,.221*cos(a))*(1. if j<6 else .5)
		b.pod(p,Vector3(.133,.109,.128),"f6921e" if j%3 else "d83f2e",O,8)
		b.leaf(p+U*.081,p+U*.153+Vector3(.112*cos(a),0,.121*sin(a)),.049,"65a32d")
	shade.penumbra(cake,.521,.474,.381)
	shade.penumbra(U*.011,4.27,2.47,.415)
func garden():
	b.block(-U*.05,Vector3(36,.1,36),"52853b")
	for i in 64:
		var a=TAU*i/64.
		var p=Vector3(3.85*sin(a),-.039,2.219*cos(a))
		b.pod(p,Vector3(.391,.051,.268),"bc985f" if i%2 else "ae8549",O,6)
	for i in 28:
		var x=-11.+i*.819
		var p=X*x-Z*4.76
		b.block(p+U*.544,Vector3(.187,1.107,.19),OAK)
		b.pod(p+U*1.115,Vector3(.141,.09,.131),GOLD,O,6)
		if (i%5==0 or i%3==1) and x>1.5:tree(p-Z*(.858+.818*randf0()),.818+randf0()*.821)
	for y in [.387,.819]:
		b.block(U*y-Z*4.728,Vector3(23,.147,.11),"ab5b2c")
	for i in 52:
		var a=i*2.44
		var p=Vector3(4.81*sin(a),0,3.6*cos(a))
		if p.z>1.6 and absf(p.x)<2.75:continue
		var k=.422+randf0()*.58
		b.pod(p+U*k*.211,Vector3(k,.76*k,.671*k),["19573f","40832d","648f31"][i%3],O,7)
		if i%3==0:tree(p+X*signf(p.x)*3.017,.73+randf0()*.61)
	for i in (84 if lite else 150):
		var a=i*2.718
		var v=Vector3(sin(a),0,cos(a))
		var p=Vector3(3.98*sin(a),0,2.233*cos(a))+v*randf0()*.623
		var k=.163+.317*randf0()
		for j in 4:
			var t=j*2.312
			b.leaf(p,p+Vector3(.233*sin(t),k*.76,.233*cos(t)),.062,["54802a","87ad37","1a7148"][j%3])
		if i%2 or i%7==0:continue
		b.tube(p,p+U*k,.013,"498022",1.,4)
		b.flower(p+U*k,.456+.384*randf0(),[CREAM,"fa7035","ffad32","ff8684","f9e0a0"][i%5])
	for i in 35:
		var a=i*2.437
		var p=Vector3(3.36*sin(a),0,2.52*cos(a))
		b.pod(p,Vector3(.181,.01,.054),"afc649",U*a,6)
	bakery()
	lights()
func randf0():return random.randf()
func tree(p,k):
	b.tube(p,p+U*2.5*k,.204*k,"764329",.616)
	for j in 5:
		var a=j*2.37
		var v=Vector3(sin(a),.694*j,cos(a))
		var centre=p+Vector3(v.x*.722,2.08+j*.301,v.z*.858)*k
		b.tube(p+U*1.029*k,centre,.112*k,"8a4e2d",.456,6)
		b.pod(centre,Vector3(1.193,1.154,1.183)*k,["12422f","14593f","4f842b","427a32","649331"][j],O,7)
		if j<2:
			for i in 5:
				var dir=Vector3(.915*sin(i*2.441),-.471,.931*cos(i*2.441))
				var orange=centre+dir*k
				b.pod(orange,Vector3(.118,.114,.121)*k,"f28918",O,7)
				b.leaf(orange+U*.086*k,orange+(U*.154+X*.177)*k,.059*k,"89a928")
func bakery():
	var wall=X*(-2.)-Z*5.638
	b.block(wall+U*1.831,Vector3(7.351,3.799,1.321),"ffdb88")
	for i in 4:
		var centre=wall+X*(i-1.5)*1.694+U*1.681+Z*.714
		b.block(centre,Vector3(1.51,1.944,.18),OAK)
		glow.block(centre+Z*.093,Vector3(1.284,1.66,.015),"ffba62")
		b.block(centre+Z*.116,Vector3(.081,1.814,.086),OAK)
		for j in [-1.,1.]:b.block(centre+U*j*.284+Z*.119,Vector3(1.286,.076,.081),OAK)
		b.block(centre+U*.987,Vector3(1.58,.103,.256),GOLD)
		b.block(centre-U*.896+Z*.125,Vector3(1.56,.196,.34),"aa4e3a")
	for j in 4:
		var post=wall+X*(j-1.62)*1.751+Z*.791
		b.block(post+U*3.589,Vector3(.126,.936,.12),OAK)
	b.block(wall+U*3.153+Z*.79,Vector3(7.378,.156,.123),"a94725")
	for i in 20:
		var c="bc3e2c" if i%2 else "f2ba71"
		var ledge=wall+U*2.75+X*(i-9.5)*.362+Z*1.494
		b.block(ledge,Vector3(.364,.071,1.633),c,Basis(X,.358))
		b.pod(ledge+Z*.779-U*.312,Vector3(.196,.157,.079),c,O,8)
	b.block(wall+U*3.84,Vector3(7.772,.347,2.178),OAK)

func lights():
	var previous=O
	for i in 61:
		var x=(i-30.)*.22
		var p=Vector3(x,3.014-.374*cos(x*.835),-2.239)
		if i:b.tube(previous,p,.022,"63361c",1.,5)
		previous=p
		if i%3:continue
		b.tube(p,p-U*.136,.031,"562c1d",1.,5)
		b.tube(p-U*.136,p-U*.191,.053,GOLD,1.,7)
		var center=p-U*.274+Z*.104
		for j in 18:
			var a=TAU*j/18.
			var end=TAU*(j+1)/18.
			var idx=halos.points.size()
			halos._point(center,Z,Color(1.,.52,.066,.535))
			for n in [a,end]:halos._point(center+Vector3(cos(n),sin(n),0)*.348,Z,Color(1.,.26,.017,0.))
			halos._tri(idx,idx+1,idx+2)
		glow.pod(p-U*.273,Vector3(.081,.11,.083),"ffe687",O,8)
		glow.pod(p-U*.276+Z*.053,Vector3(.064,.077,.046),"fffcdb",O,8)
	for s in [-1.,1.]:
		var base=Vector3(s*4.22,0,-2.239)
		b.tube(base,base+U*3.51,.073,OAK,.856)
		b.pod(base+U*3.539,Vector3(.136,.147,.136),GOLD)
