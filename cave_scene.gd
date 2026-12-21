extends Node3D
# Keep physics and the UI in the cave's original 1280 x 800 projection.
# A shared orthographic world gives the cave props and farmer real occlusion.
const Room=preload("res://cave_room.gd")
const Shape=preload("res://cave_shapes.gd")
const Farmer=preload("res://player.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const SHELL=["8bb941","8c78ed","4fb8cc"]
const BELLY=["f3d789","dfc8fc","a2ecf4"]
const INK="193245"
const GOLD="efae41"
const WHITE="fff5d4"
const STEEL="8dd9d9"
var actor=Farmer.new()
var room
var scenery
var camera=Camera3D.new()
var lantern=OmniLight3D.new()
var fire=OmniLight3D.new()
var plate=Node3D.new()
var models=[]
var tools=[]
var angle=.28
var lite=false
var pivot=Vector3(0,.976,0)
var ground_mat=StandardMaterial3D.new()

func setup(host):
	lite=actor.compact or RenderingServer.get_current_rendering_method()=="gl_compatibility"
	room=Room.new(lite)
	var shade=GradientTexture2D.new()
	shade.width=64
	shade.height=64
	shade.fill=GradientTexture2D.FILL_RADIAL
	shade.fill_from=Vector2(.5,.5)
	shade.fill_to=Vector2(1.,.5)
	shade.gradient=Gradient.new()
	shade.gradient.offsets=PackedFloat32Array([0.,.41,.80,1.])
	shade.gradient.colors=PackedColorArray([Color("07122ab8"),Color("06162b8a"),Color("091a2d2a"),Color("091a2d00")])
	ground_mat.albedo_texture=shade
	ground_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ground_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	ground_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	add_child(camera)
	camera.current=true
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_WIDTH
	camera.size=1280./Room.PX
	camera.position=Vector3(0,Room.SLOPE,sqrt(1.-Room.SLOPE*Room.SLOPE))*31.
	camera.look_at(Vector3.ZERO)
	camera.far=61.
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("0d2437")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("adc8e4")
	env.ambient_light_energy=.454
	camera.environment=env
	var key=DirectionalLight3D.new()
	add_child(key)
	key.position=Vector3(-3,6,2)
	key.look_at(Vector3.ZERO)
	key.light_energy=.98
	key.light_color=Color("ffefda")
	key.light_specular=.36
	key.shadow_enabled=not lite
	key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance=46.
	key.shadow_bias=.07
	key.shadow_normal_bias=1.42
	key.shadow_opacity=.62
	var rim=DirectionalLight3D.new()
	add_child(rim)
	rim.position=Vector3(2,4,-4)
	rim.look_at(Vector3.ZERO)
	rim.light_color=Color("a3dffc")
	rim.light_energy=.67
	rim.light_specular=.4
	add_child(fire)
	fire.omni_range=4.03
	fire.light_color=Color("ff873e")
	fire.light_energy=3.18
	fire.position=Room.world(Room.CAMP)+Vector3(-.482,.72,1.065)
	add_child(lantern)
	lantern.omni_range=4.86
	lantern.light_color=Color("ffdc9a")
	lantern.light_energy=1.75
	var profile=host.game.get("profile")
	if profile is Dictionary:actor.avatar_gender=profile.get("gender","女")
	elif host.game.get("avatar_gender")=="男":actor.avatar_gender="男"
	actor.outfit=host.game.story.get("look",{})
	add_child(actor)
	actor.farmer()
	actor.hero.name="CaveFarmer"
	add_child(plate)
	_shadow(plate,.535,.426)
	_tools()

func _shadow(parent,w,d):
	var node=MeshInstance3D.new()
	var plane=PlaneMesh.new()
	plane.size=Vector2(w*2.81,d*2.58)
	node.mesh=plane
	node.material_override=ground_mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position.y=.073
	return node

func _tools():
	var socket=actor._tool_socket
	for index in 3:
		var geo=Shape.new(lite)
		geo.tube(-Z*.134,Z*.282,.035,"8b4a2c",1.,8)
		geo.tube(-Z*.165,-Z*.116,.055,GOLD,1.,8)
		if index==0:
			# A balanced miner's pick with angled steel points.
			geo.tube(Z*.204,Z*.732,.037,"c88243",.87,8)
			geo.tube(Z*.62,Z*.704,.066,GOLD,1.,8)
			geo.block(Z*.717,Vector3(.162,.226,.157),"6d82a4")
			for side in [-1,1]:
				var a=Vector3(0.,side*.075,.718)
				var b=Vector3(0.,side*.222,.678)
				var point=Vector3(0.,side*.365,.579)
				geo.tube(a,b,.096,"6887a0",.73,6)
				geo.tube(b,point,.074,"dfede5",.02,6)
		elif index==1:
			geo.block(Z*.453,Vector3(.089,.14,.569),STEEL)
			geo.tube(Z*.184,Z*.779,.054,"ecfff5",.56,6)
			geo.tube(Z*.717,Z*.873,.076,"9ee6e6",.02,4)
			geo.tube(Z*.186-Y*.205,Z*.186+Y*.205,.051,GOLD,.93,8)
			geo.pod(Z*.179,Vector3(.065,.086,.08),"d75b34")
		else:
			geo.tube(Z*.179,Z*.495,.044,"e79649",1.,7)
			geo.tube(Z*.404,Z*.463,.108,GOLD,1.,8)
			geo.pod(Z*.553,Vector3(.143,.143,.155),"61edcf")
			for side in [-1,1]:
				geo.pod(Z*.571+Y*side*.137,Vector3(.037,.058,.122),GOLD,Vector3(.43*side,0,0))
		var prop=geo.bake(socket,room.matte)
		prop.visible=false
		tools.append(prop)

func load_level(host):
	if scenery!=null:
		remove_child(scenery)
		scenery.queue_free()
	scenery=Node3D.new()
	add_child(scenery)
	room.build(scenery,host.stage)
	models.clear()
	for item in host.rocks+host.mobs:
		var anchor=Node3D.new()
		scenery.add_child(anchor)
		anchor.position=Room.world(item.pos)
		var skin=Node3D.new()
		anchor.add_child(skin)
		var pair={"anchor":anchor,"model":skin,"item":item}
		if item.type=="ore":
			_ore(skin,item,host)
			_shadow(anchor,.754,.514)
		else:
			var s=1.52 if item.boss else .957
			anchor.scale=Vector3.ONE*s
			_enemy(pair,host.zone,item.boss)
			_shadow(anchor,.596,.426)
		models.append(pair)
	angle=.32
	step(host,0.)

func _ore(node,item,host):
	var g=Shape.new(lite)
	var q=Shape.new(lite)
	var col=Color("f57e37") if item.id=="copper" else host.GEM[item.id]
	var stone=Room.ROCK[room.zone]
	g.crag(Vector3(-.076,.008,-.052),.627,.607,.463,stone,.35,7)
	for j in [-1,1]:g.crag(Vector3(.406*j,.012,.184),.272,.301,.25,stone,j*.126)
	if item.id=="fiber":
		for i in 9:
			var a=i*TAU/9.
			var p=Vector3(.071*sin(a),.257,.058*cos(a))
			var b=p+Vector3(.345*sin(a),.667+.086*sin(i*17.),.261*cos(a))
			g.tube(p,b,.058,"85ac3e",.31,5)
			g.pod(b+Y*.118,Vector3(.072,.183,.072),"ffd358",Vector3(.156,0,-sin(a)*.32),8)
			q.pod(b+Y*.271,Vector3.ONE*.038,WHITE,Vector3.ZERO,6)
			g.pod(p.lerp(b,.51)+X*.12*sin(a),Vector3(.064,.279,.079),col,Vector3(.086,0,-sin(a)),8)
	elif item.id=="pearl":
		for i in range(-3,4):
			var p=Vector3(.117*i,.647-.035*i*i,-.182)
			g.pod(p,Vector3(.132,.511,.129),["f6839b","ffb58a"][absi(i)%2],Vector3(-.379,0,-i*.317),10)
		for j in [-1,0,1]:
			var p=Vector3(.286*j,.749-.261*abs(j),.197+.117*abs(j))
			var radius=.25-.089*abs(j)
			g.pod(p,Vector3.ONE*radius,col,Vector3.ZERO,16)
			q.pod(p+Vector3(-.42,.53,.717)*radius,Vector3.ONE*radius*.21,WHITE,Vector3.ZERO,7)
	else:
		for k in 6:
			var a=k*TAU/5.
			var central=k==5
			var p=Y*.372 if central else Vector3(sin(a)*.271,.224,cos(a)*.311)
			var size=.207 if central else .144
			var h=.944 if central else .512+.143*sin(3.39*k)
			if item.id=="stone":h*=.79
			var bend=Vector2(.047,.025) if central else Vector2(sin(a),cos(a))*.227
			g.shard(p,size,h,col,bend,6,.143*k)
			var u=p+Vector3(bend.x*.71,h*.748,bend.y*.71)
			q.tube(u+Y*h*.243,u+Z*size*.82,.013,WHITE,.62,4)
	for j in range(-2,3):
		var p=Vector3(.131*j,.198-.028*abs(j),.454)
		g.crag(p,.097,.126,.078,col,j*.8,5)
	g.bake(node,room.matte)
	q.bake(node,room.neon,false)

func _enemy(pair,zone,boss):
	var g=Shape.new(lite)
	var q=Shape.new(lite)
	var eyes=Shape.new(lite)
	var smile=Shape.new(lite)
	var c=SHELL[zone]
	var trim=BELLY[zone]
	var gem=Room.VEIN[zone]
	var dark=Color(c).darkened(.326)
	var origin=Vector3(0,.051,0)
	g.pod(origin,Vector3(.596,.499,.474),c,Vector3.ZERO,20)
	g.pod(Vector3(0,-.062,.208),Vector3(.501,.376,.352),trim,Vector3.ZERO,16)
	g.pod(Vector3(0,.072,.405),Vector3(.442,.267,.208),INK,Vector3.ZERO,18)
	for side in [-1,1]:
		var s=side
		g.pod(Vector3(.32*s,-.341,.144),Vector3(.171,.11,.201),dark,Vector3(0,.14*s,0))
		g.pod(Vector3(.303*s,-.329,.211),Vector3(.146,.096,.157),trim)
		g.pod(Vector3(.541*s,-.063,.056),Vector3(.146,.153,.192),c)
		g.pod(Vector3(.321*s,-.014,.521),Vector3(.047,.026,.035),"f38d76")
		var mark=Vector3(.172*s,.089,.601)
		eyes.pod(mark,Vector3(.054,.101,.043),"ffcf64",Vector3.ZERO,12)
		eyes.pod(mark+Vector3(-.012,.044,.034),Vector3.ONE*.023,WHITE,Vector3.ZERO,7)
		for k in [-1,1]:smile.tube(mark+X*.081*k-Y*.041,mark+Y*.046,.021,WHITE)
		match zone:
			0:
				g.pod(Vector3(.408*s,.352,-.046),Vector3(.174,.266,.118),dark,Vector3(0.,0,-.476*s))
				g.pod(Vector3(.416*s,.377,.023),Vector3(.109,.192,.087),"d8de79",Vector3(.057,0,-.562*s))
				for i in 3:
					var p=Vector3(s*(.237-.064*i),.377+.058*i,.193)
					g.pod(p,Vector3(.123,.157,.109),"66953f",Vector3(-.19,.023,-.776*s))
			1:
				g.shard(Vector3(.307*s,.305,-.132),.159,.376,gem,Vector2(s*.257,0))
				g.shard(Vector3(.498*s,.161,.034),.105,.227,"9aaff8",Vector2(s*.164,0))
				g.pod(Vector3(.405*s,.27,.194),Vector3(.143,.165,.128),dark)
				g.block(Vector3(.359*s,.238,.291),Vector3(.119,.1,.064),gem,Basis(Vector3.FORWARD,.78))
			2:
				for j in 2:g.pod(Vector3((.536+.054*j)*s,.091-j*.118,.052),Vector3(.24,.086,.178),gem,Vector3(0,0,s*(.6-.74*j)))
				for j in 3:g.pod(Vector3(.18*s,.436,.157-j*.098),Vector3.ONE*(.056-j*.011),WHITE)
				g.pod(Vector3(.476*s,-.091,.32),Vector3(.139,.064,.242),c,Vector3(0,.467*s,.322*s))
		if boss:
			var a=Vector3(.286*s,.381,-.034)
			var b=a+Vector3(.233*s,.293,-.038)
			var d=b+Vector3(-.049*s,.264,.028)
			g.tube(a,b,.069,GOLD,.76)
			g.tube(b,d,.052,GOLD,.49)
			g.tube(b,b+Vector3(.187*s,.146,0),.046,GOLD,.31)
			q.pod(d,Vector3.ONE*.054,WHITE)
			g.pod(Vector3(.533*s,.091,.136),Vector3(.192,.117,.171),GOLD)
	if zone==0:
		g.tube(Vector3(0,.416,0),Vector3(.026,.712,-.043),.038,DARK_LEAF)
		for i in [-1,1]:g.pod(Vector3(.11*i,.671,.012),Vector3(.107,.183,.075),"c7e450",Vector3(-.301,0,-1.0*i))
	elif zone==1:
		g.shard(Vector3(0,.418,-.046),.157,.397,"8df6ff",Vector2(.045,0))
	else:
		g.tube(Vector3(.272,.084,-.221),Vector3(.611,.19,-.392),.174,c,.59)
		for i in [-1,1]:g.pod(Vector3(.651+.082*i,.252+.09*i,-.411),Vector3(.125,.211,.061),gem,Vector3(.172,0,-.981))
	if boss:
		g.tube(Vector3(0,.457,.088),Vector3(0,.55,.088),.25,GOLD,.96,11)
		for i in range(-1,2):g.shard(Vector3(.142*i,.491,.109),.087,.282-.096*abs(i),GOLD,Vector2(i*.066,0),5)
		g.block(Vector3(0,-.212,.54),Vector3(.128,.128,.041),GOLD,Basis(Vector3.FORWARD,.785))
	q.pod(Vector3(0,.321,.447),Vector3(.056,.061,.042),WHITE)
	g.bake(pair.model,room.matte)
	q.bake(pair.model,room.neon,false)
	pair.eyes=eyes.bake(pair.model,room.neon,false)
	pair.smile=smile.bake(pair.model,room.neon,false)

const DARK_LEAF="517d3a"

func _pose(host,d):
	var rolling=host.slide>0.
	var attacking=host.attack>0. and not rolling
	var dir=host.slide_dir if rolling else (host.strike_axis if attacking else host.direction)
	var yaw=atan2(dir.x,dir.y/.69)
	if host.active or host.stride>0 or attacking:
		if absf(dir.y)<.24 and not rolling:yaw*=.736
		angle=lerp_angle(angle,yaw,1. if rolling else 1.-exp(-d*(31. if attacking else 19.)))
	actor.hero.position=Room.world(host.location)+Y*.058
	plate.position=Room.world(host.location)
	actor.body.rotation.y=angle
	actor.motion(d,host.tick,host.stride>0. and not rolling,host.travel_m)
	var work=0.
	var tool=0 if host.swing_is_pick and attacking else (2 if host.peaceful else 1)
	var hands_busy=host.duck and (host.duck.acting() or host.duck.offer(host) or host.duck.phase=="safe" and host.duck.age<.8)
	for i in 3:tools[i].visible=i==tool and not rolling and not hands_busy
	actor.pilot.transform=Transform3D.IDENTITY
	if rolling:
		var u=1.-host.slide/.235
		var tuck=sin(PI*u)
		var m=Basis(Vector3.RIGHT,TAU*u)
		actor.pilot.transform=Transform3D(m,pivot-m*pivot+Y*.224*tuck)
		actor._pose(actor.chest,.56*tuck)
		actor._pose(actor.head,-.266+.41*tuck)
		for j in 2:
			actor._pose(actor.legs[j][0],-.88*tuck)
			actor._pose(actor.legs[j][1],1.36*tuck)
			actor._pose(actor.arms[j][0],-.48*tuck)
			actor._pose(actor.arms[j][1],-1.02*tuck)
	elif attacking:
		var u=1.-clampf(host.attack/(.39 if tool==0 else .41),0.,1.)
		work=sin(PI*u)
		var cut=smoothstep(.06,.655,u)
		var heft=1.-smoothstep(.368,.977,u)
		var start=1.-exp(-19.*u)
		var sweep=(1.-cut)*start
		actor._pose(actor.chest,.32*work,.564*work*(2.*cut-1.),-.079*work)
		actor._pose(actor.head,-.45+.236*work,-.21*work*(2.*cut-1.))
		actor._pose(actor.arms[1][0],-.375-1.331*sweep-.412*work,-.293*work,.27+.329*work)
		actor._pose(actor.arms[1][1],-.17-.57*sweep)
		actor._pose(actor.arms[0][0],-.167-.385*work,.26*work,-.21-.451*work)
		tools[tool].rotation=Vector3(-.385+1.02*cut*heft-.693*sweep,1.734*(.5-cut)*work,-.177)
	else:
		actor._pose(actor.head,-.407-.05*actor._gait,.063*cos(host.tick*1.46),.032*sin(host.tick*2.))
		tools[tool].rotation=Vector3(-.352+.052*cos(host.tick*2.3),.457,-.181)
	if hands_busy and not rolling and not attacking:
		var mission=host.duck
		var bend=sin(PI*minf(mission.age/.8,1.)) if mission.phase=="safe" else 0.
		if mission.phase=="lead":
			var beat=mission.peal*sin(host.tick*18.)
			actor._pose(actor.arms[1][0],-.74-.32*beat,-.063,.47)
			actor._pose(actor.arms[1][1],-.65)
		if bend>0.:
			actor._pose(actor.chest,.593*bend)
			for j in 2:
				actor._pose(actor.arms[j][0],-.916*bend)
				actor._pose(actor.arms[j][1],-.33*bend)
	lantern.position=actor.hero.position+Vector3(.96,2.404,1.071)
	lantern.light_energy=1.53+.066*cos(host.tick*6.171)+.49*work
	fire.light_energy=3.2+.29*sin(host.tick*10.1)+.226*sin(host.tick*16.3)

func step(host,d):
	_pose(host,d)
	room.bar.visible=not host._open()
	for pair in models:
		var item=pair.item
		var enemy=item.type=="enemy"
		var visible_now=item in (host.mobs if enemy else host.rocks)
		pair.anchor.visible=visible_now
		if not visible_now:continue
		var flash=item.flash*6.
		var skin=pair.model
		if enemy:
			var pulse=host.tick*3.23+item.phase
			var attack_ready=item.cast>0.
			var tremor=.026*sin(host.tick*37.) if attack_ready else 0.
			var a=.031*sin(pulse)+flash*.122
			skin.position=Vector3(tremor+flash*.034*sin(host.tick*75.),.574+.087*sin(pulse),0)
			skin.scale=Vector3(1.+a,1.-a*.6,1.)
			var v=clampf((host.location.x-item.pos.x)*.004,-.418,.418)
			skin.rotation=Vector3(-.215+.038*sin(pulse),v,.052*cos(pulse)+tremor)
			pair.anchor.position=Room.world(item.pos)
			if flash>0. and not host.peaceful:
				var away=(Room.world(item.pos)-Room.world(host.location)).normalized()
				skin.position+=away*(.18 if item.boss else .31)*flash
				skin.rotation.z-=away.x*.19*flash
			pair.eyes.scale.y=1. if attack_ready else clampf(absf(fmod(host.tick+item.phase,4.61)-.162)*11.,.054,1.)
			pair.eyes.visible=not host.peaceful
			pair.smile.visible=host.peaceful
		else:
			var fract=1.-item.hp/float(item.cap)
			skin.scale=Vector3(1.-fract*.096,1.-.24*fract-.147*flash,1.-fract*.096)
			skin.position.x=.075*sin(host.tick*73.)*flash
			skin.rotation.z=.081*flash*cos(host.tick*61.)
