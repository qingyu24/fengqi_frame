extends Node3D
const Geo=preload("res://cave_shapes.gd")
const Citizen=preload("res://residents_actor.gd")
const PEOPLE=preload("res://town.gd").PEOPLE
const Farmer=preload("res://player.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const PALETTE=["ffc44a","ff7433","ff5376","55e5f6","ffa049","ffc970","ff6033"]
var base=StandardMaterial3D.new()
var lit
var halo=ShaderMaterial.new()
var sea=ShaderMaterial.new()
var shine=ShaderMaterial.new()
var view=Camera3D.new()
var boat=Node3D.new()
var heart=Node3D.new()
var actor=Farmer.new()
var townsfolk=[]
var env=Environment.new()
var fire=OmniLight3D.new()
var rng=RandomNumberGenerator.new()
var g
var e
var strips
var uv
var dock=Node3D.new()
var glow=[]
var tint

static func river(d):
	return 4.51*sin(.101*d)-1.86*sin(.153*d)

func _start():
	g=Geo.new(true)
	e=Geo.new(true)
	strips=Geo.new(true)
	uv=PackedVector2Array()

func _bake(node):
	g.bake(node,base,false)
	e.bake(node,lit,false)
	if uv.is_empty():return
	var m=ArrayMesh.new()
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=strips.points
	a[Mesh.ARRAY_COLOR]=strips.colors
	a[Mesh.ARRAY_INDEX]=strips.ids
	a[Mesh.ARRAY_TEX_UV]=uv
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var strip=MeshInstance3D.new()
	strip.mesh=m
	strip.material_override=shine
	node.add_child(strip)

func _halos():
	var pts=PackedVector3Array()
	var colors=PackedColorArray()
	var indices=PackedInt32Array()
	var scale_uv=PackedVector2Array()
	var uv2=PackedVector2Array()
	for item in glow:
		var k=pts.size()
		for uvp in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			pts.append(item[0])
			colors.append(item[1])
			scale_uv.append((uvp-Vector2.ONE*.5)*item[2]*5.62)
			uv2.append(uvp)
		indices.append_array(PackedInt32Array([k,k+1,k+2,k,k+2,k+3]))
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=pts
	a[Mesh.ARRAY_COLOR]=colors
	a[Mesh.ARRAY_TEX_UV]=scale_uv
	a[Mesh.ARRAY_TEX_UV2]=uv2
	a[Mesh.ARRAY_INDEX]=indices
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var obj=MeshInstance3D.new()
	obj.mesh=m
	obj.material_override=halo
	obj.extra_cull_margin=3.
	add_child(obj)
	glow.clear()

func _reflection(p,c,r):
	glow.append([p,Color(c),r])
	var a=Vector3(p.x,.008,-.16+p.z)
	var w=X*r*1.31
	var l=Z*(p.y*.881+r*4.65)
	strips.plane(a-w,a+w,a+l+w*1.3,a+l-w*1.3,Color(c))
	uv.append_array(PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]))

func _lamp(p,c,r,hang=false):
	var y=Y*r
	e.tube(p-y,p+y,r,c,.935,8)
	e.tube(p-y*.384,p+y*.441,r*1.015,Color(c).lightened(.527),.95,8)
	for s in [-1,1]:
		g.tube(p+y*s,p+y*1.21*s,.839*r,"93312a",.891,8)
	if hang:
		e.tube(p-y,p-y*1.867,r*.192,"ff9723",.515,5)
	else:
		g.tube(p-y*1.348,p-y*.94,r*1.131,"a04429",1.27,7)
	_reflection(p,c,r*1.6)

func _bridge(a,b,n,r):
	var prev=a
	for i in range(1,n+1):
		var f=i/float(n)
		var m=a.lerp(b,f)-Y*(1.164*sin(PI*f))
		g.tube(prev,m,.032,"5d3840",1.,5)
		if i<n:_lamp(m-Y*r*1.06,PALETTE[i%7],r,true)
		prev=m

func _tree(p,i):
	g.tube(p,p+Y*2.71,.279,"472338",.61,7)
	var shade=["90345b","5b3266","335472","207371","e36272"][i%5]
	for j in 6:
		var arm=Vector3(1.48*sin(j*2.64),1.89+.48*j,1.37*cos(j*2.64))
		g.tube(p+Y*1.39,p+arm,.156,"573044",.35,6)
		g.pod(p+arm,Vector3(1.771,1.08,1.48),Color(shade).lightened(j*.031),Vector3.ZERO,9)
		if j%2:
			_lamp(p+arm+Z*.55-Y*1.21,"ff8441",.171,true)

func _inn(p,i):
	var roof=["245169","842c49","353771"][i%3]
	for j in (2 if i%4==0 else 1):
		var w=4.463-j*.912
		var a=p+Y*2.12*j
		g.block(a+Y*1.173,Vector3(w,2.36,3.649),"b56251")
		for k in 5:
			var q=a+Vector3(w*(k-2)*.19,1.34,1.844)
			e.block(q,Vector3(w*.13,1.08,.064),"ffb74b" if k%2 else "ff8049")
			g.block(q+Z*.057,Vector3(.052,1.105,.052),"703342")
			g.block(q+Z*.058,Vector3(w*.133,.075,.044),"703342")
		for s in [-1,1]:
			e.block(a+Y*1.34+X*s*w*.501,Vector3(.062,1.1,2.75),"ff9957")
			for k in 6:
				g.block(a+Vector3(s*w*.513,1.33,k*.56-1.4),Vector3(.124,1.96,.087),"693243")
			var basis=Basis(Z,.45*s)
			g.block(a+Y*2.58-X*s*w*.294,Vector3(w*.707,.29,4.961),roof,basis)
			e.block(a+Y*2.58-X*s*w*.294+Z*2.48,Vector3(w*.697,.051,.039),"ffa942",basis)
			for k in [-1,1]:
				g.tube(a+Vector3(w*.57*s,1.975,k*2.439),a+Vector3(w*.722*s,2.295,k*2.601),.173,roof,.372,6)
			_lamp(a+Vector3(w*.501*s,1.787,2.137),"ff5621",.283,true)
		g.tube(a+Y*3.175-Z*2.652,a+Y*3.175+Z*2.652,.168,"552b4a",1.,8)

func _bank(s,i):
	var d=i*4.
	var a=Vector3(river(d)+s*(7.46+.63*sin(i*2.74)),0,-d)
	g.crag(a+X*1.72*s-Y*.74,4.11,1.3,3.836,"4d4871",i*1.77,7)
	for j in 3:
		var p=a+Vector3(s*(-2.+rng.randf()),-.208,j*1.615-1.4)
		g.crag(p,.811,.672+rng.randf()*.286,1.144,"546082",j,6)
	if i%3==1:_inn(a+X*s*2.6+Y*.515,i+maxi(s,0))
	else:_tree(a+X*s*.875+Y*.3,i+3+s)
	if i%4==1:
		for j in 2:
			var x=Vector3(river(d+8.*j)+s*5.516,0,-d-j*8.)
			g.tube(x,x+Y*4.085,.109,"682f41")
		_bridge(Vector3(river(d)+s*5.516,4.,-d),Vector3(river(d+8)+s*5.516,4.,-d-8.),7,.223)
	for j in 5:
		var h=d+float(j)*.849
		var p=Vector3(river(h)+s*(4.12+rng.randf()*1.45),0,-h)
		var r=.104+rng.randf()*.135
		_lamp(p+Y*r*1.42,PALETTE[(j*3+i)%7],r)
	if i%7==2:
		var p=Vector3(river(d)+s*4.26,0,-d)
		g.pod(p+Y*.106,Vector3(.61,.32,1.869),"814255")
		for j in 3:_lamp(p+Y*.819+Z*(j-1)*.932,"ffc45a",.368)

func _wharf(panel):
	_start()
	add_child(dock)
	for j in 19:
		var a=Vector3(-.964-j*.365,.342,-.265)
		g.block(a,Vector3(.351,.168,3.47),["ad6647","985440","bc7656"][j%3])
		for s in [-1,1]:g.tube(a+Y*.078+Z*s*1.349,a+Y*.093+Z*s*1.349,.03,"442336")
	for j in 4:
		for s in [-1,1]:
			var p=Vector3(-1.-j*1.99,0,s*1.56-.258)
			g.tube(p,p+Y*.812,.154,"693444",.916,9)
			for k in 3:g.tube(p+Y*(.57+k*.079),p+Y*(.641+k*.079),.161,"e2a870",1.,10)
			if j!=1 and (s==-1 or j!=0):_lamp(p+Y*1.164,"ffaa42",.261)
	for x in [-6.6,-.89]:g.tube(Vector3(x,0,-1.95),Vector3(x,5.1,-1.95),.094,"9b4538")
	_bridge(Vector3(-6.6,5.1,-1.95),Vector3(-.89,5.1,-1.95),7,.259)
	_bake(dock)
	actor.avatar_gender=panel.game.get("profile").get("gender","女") if panel.game.get("profile") is Dictionary else "女"
	actor.outfit=panel.game.story.get("look",{})
	dock.add_child(actor)
	actor.farmer()
	actor.hero.position=Vector3(-1.721,.432,.423)
	actor.body.rotation.y=.88
	# Reuse the exact district models without starting a district or touching its save.
	var ids=[]
	for tag in ["江渡"]+panel.guests+["麦芽","叶舟"]:
		for i in PEOPLE.size():
			if tag==PEOPLE[i][0] and not i in ids:ids.append(i)
	for i in 3:
		var a=Citizen.new()
		dock.add_child(a)
		a.build(ids[i],panel.compact)
		a.hello=1.
		a.position=Vector3(-3.058-i*1.283,.439,.334-.35*i)
		a.rotation.y=.694
		townsfolk.append(a)
	var shadows=Geo.new(true)
	for person in [actor.hero]+townsfolk:
		shadows.pod(person.position,Vector3(.44,.011,.312),"542236")
	shadows.bake(dock,base,false)
	dock.add_child(fire)
	fire.position=Vector3(-1.47,2.264,2.01)
	fire.light_color=Color("ffcc8c")
	fire.omni_range=6.
	fire.light_energy=5.

func _boat():
	add_child(boat)
	_start()
	var o=Vector3.ZERO
	for s in [-1,1]:
		for j in [-1,1]:
			var p=o+Vector3(s*.498,.276,0)
			var q=o+Vector3(0,.541,j*1.083)
			g.plane(p,q,o+Z*j*.916,o+X*s*.373,"c45833" if j*s<0 else "ee9347")
			e.tube(p,q,.036,"ffeebb",1.,7)
			e.tube(p-Y*.106+X*s*.026,q-Y*.197,.022,tint,1.,7)
		g.pod(X*s*.114+Y*.164,Vector3(.267,.132,.67),"b94448")
		for j in 3:
			var rot=Vector3(j*.51-.567,0,-s*.826)
			e.pod(Vector3(.315*s,.376,(j-1)*.393),Vector3(.136,.393,.189),tint,rot,10)
	g.tube(Y*.176,Y*.32,.433,"ab502d",.95,10)
	for s in [-1,1]:
		e.pod(X*.227*s+Y*.284+Z*.583,Vector3(.116,.342,.108),tint.lightened(.34),Vector3(.571,0.,-.641*s),11)
		e.pod(X*.087*s+Y*.299+Z*.682,Vector3(.076,.343,.115),tint.lightened(.71),Vector3(.561,0.,-.225*s),11)
	_bake(boat)
	_start()
	add_child(heart)
	e.tube(Y*.321,Y*1.04,.371,tint,.813,10)
	e.tube(Y*.303,Y*.342,.384,"ffca56",1.,10)
	e.tube(Y*.507,Y*.883,.359,tint.lightened(.72),.92,10)
	for i in 8:
		var axis=Vector3(sin(TAU*i/8),0,cos(TAU*i/8))
		g.tube(Y*.33+axis*.376,Y*1.04+axis*.309,.017,"943532",1.,5)
	# Four compass motifs on hand-painted paper.
	for j in 4:
		var a=TAU*(j+.5)/4.
		var dir=Vector3(sin(a),0,cos(a))
		var origin=dir*.364+Y*.706
		var v=dir.cross(Y)
		for s in [-1,1]:
			e.tube(origin,origin+Y*.146*s,.067,"fff6ba",.031,6)
			e.tube(origin,origin+v*.086*s,.044,"fff6ba",.031,6)
	g.tube(Y*1.033,Y*1.11,.359,"ad3932",.807,10)
	e.tube(Y*1.116,Y*1.171,.301,"fff3bf",.884,10)
	e.pod(Y*1.216,Vector3(.187,.194,.19),"fff9b1")
	e.tube(Y*1.266,Y*1.531,.146,"ffef75",.02)
	_bake(heart)

func setup(panel):
	rng.seed=315
	tint=panel.tint
	base.vertex_color_is_srgb=true
	base.vertex_color_use_as_albedo=true
	base.cull_mode=BaseMaterial3D.CULL_DISABLED
	base.roughness=.86
	lit=base.duplicate()
	lit.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	halo.shader=preload("res://lantern_scene_halo.gdshader")
	shine.shader=preload("res://lantern_scene_light.gdshader")
	sea.shader=preload("res://lantern_scene_sea.gdshader")
	sea.set_shader_parameter("tint",tint)
	var ocean=MeshInstance3D.new()
	ocean.mesh=PlaneMesh.new()
	ocean.mesh.size=Vector2(204,256)
	ocean.position=-Z*68.
	ocean.material_override=sea
	add_child(ocean)
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color.TRANSPARENT
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("99a7fa")
	env.ambient_light_energy=.168
	env.fog_enabled=true
	env.fog_light_color=Color("36255b")
	env.fog_density=.012
	view.environment=env
	view.fov=55.
	view.far=88.
	add_child(view)
	view.current=true
	for s in [-1,1]:
		var sun=DirectionalLight3D.new()
		add_child(sun)
		sun.position=Vector3(s*5.,5.,s*3.)
		sun.light_color=Color("ffab99" if s==1 else "8793e7")
		sun.light_energy=.33
		sun.look_at(Vector3.ZERO)
	_wharf(panel)
	_beacon()
	_boat()
	for i in range(-1,32,4):
		_start()
		for s in [-1,1]:
			for j in 4:_bank(s,i+j)
		_bake(self)
	_start()
	for i in [18.,52.,84.,111.]:
		for s in [-1,1]:
			var a=Vector3(river(i)+s*5.494,0,-i)
			g.tube(a,a+Y*7.714,.211,"8b3945")
			for k in 4:e.tube(a+Y*(k*2.+.851),a+Y*(k*2.+1.034),.233,"ffb54b")
		_bridge(Vector3(river(i)-5.494,7.39,-i),Vector3(river(i)+5.494,7.39,-i),13,.293)
	_bake(self)

	_halos()

func _beacon():
	_start()
	var p=Vector3(-6.25,0,-132.)
	g.crag(p-Y,6.,3.,5.1,"585181",.48,10)
	g.tube(p+Y,p+Y*11.15,1.784,"e7cdab",.648,12)
	for j in 3:
		g.tube(p+Y*(3.61+j*2.59),p+Y*(4.46+j*2.59),1.674-j*.176,"cd4b4a",.958,12)
		e.block(p+Vector3(0,4.94+j*2.591,1.531-j*.139),Vector3(.397,.725,.136),"ffd659")
	g.tube(p+Y*10.86,p+Y*11.36,1.781,"542c52",1.157,12)
	e.tube(p+Y*11.36,p+Y*13.53,1.437,"ffe785",1.,12)
	for i in 8:
		var u=Vector3(cos(TAU*i/8.),0,sin(TAU*i/8.))*1.45
		g.tube(p+Y*11.36+u,p+Y*13.53+u,.119,"713245",1.,6)
	g.tube(p+Y*13.53,p+Y*15.236,2.01,"c73752",.106,12)
	e.pod(p+Y*15.393,Vector3.ONE*.28,"ffd979")
	_reflection(p+Y*12.42,"ffe383",2.7)
	for j in 6:_inn(Vector3(j*5.-12.,.18,-140.+absf(j-3.)*1.135),j)
	_bake(self)

func tick(t,d,offset,turn,leave,rise,dt,ascent=0.):
	sea.set_shader_parameter("t",t)
	sea.set_shader_parameter("rising",rise)
	sea.set_shader_parameter("underway",leave)
	halo.set_shader_parameter("t",t)
	shine.set_shader_parameter("t",t)
	var x=river(d)
	boat.position=Vector3(x+offset,.036+.043*sin(t*3.),-d)
	boat.rotation=Vector3(.038*cos(t*2.51),-.23*turn-.112*cos(d*.1),.065*sin(t*2.19)-turn*.125)
	sea.set_shader_parameter("boat",Vector2(boat.position.x,-d))
	heart.position=boat.position
	heart.rotation=boat.rotation
	if ascent>0.:
		var u=smoothstep(.24,5.68,ascent)
		heart.position+=Vector3((1.39+.72*sin(t*.98))*u,u*8.38,-8.85*u)
		heart.rotation.y+=1.391*u
		heart.scale=Vector3.ONE*(1.+.738*u)
	else:heart.scale=Vector3.ONE
	var yaw=(river(d+8.)-x)*.051
	var near=Vector3(.27+sin(t*.36)*.287,2.285+.067*cos(t*.482),5.433)
	var aim=Vector3(-1.431,1.173,-.427)
	var chase=Vector3(x-yaw*5.,3.881+.068*sin(t*.462),6.973-d)
	var focus=Vector3(x+yaw*6.,.61,-d-6.)
	var final=Vector3(x-.757,1.676,6.-d)
	var sky=Vector3(x+1.017,5.884,-d-9.)
	view.position=near.lerp(chase,leave).lerp(final,rise)
	view.look_at(aim.lerp(focus,leave).lerp(sky,rise))
	view.rotate_object_local(Vector3.BACK,-.018*sin(d*.077)*leave*(1.-rise))
	dock.visible=d<13.
	if dock.visible:
		fire.light_energy=2.42+.18*sin(t*3.5)
		actor.motion(dt,t,false)
		actor._pose(actor.head,.15-.36*leave,.061*sin(t*2.),.044*sin(t*2.17))
		actor._pose(actor.arms[0][0],-.74-1.34*leave,-.339,-.45-leave*(.4+.468*sin(t*9.)))
		actor._pose(actor.arms[0][1],-.394)
		for a in townsfolk:
			a.pose(dt,0.,.694,Vector3(.672,.0,.812),false)
