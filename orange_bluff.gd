extends Node3D
# A roadside stop, using the same ground and camera as the rest of the bay.
# Each static piece is batched by primitive instead of by paint colour.
const SPOT=Vector2(40.5,10.75)
const SEAT=Vector2(42.5,10.75)
const CART=Rect2(39.5,7.125,2.25,1.5)
const OAK="865033"
const BARK="5d3831"
const PINE="c97a3e"
const HONEY="ebb767"
const GOLD="ffb536"
const LINEN="fff1c6"
const BRICK="be402f"
const RED="ed5035"
const JADE="286963"
const JADE2="39ab97"
const NAVY="213757"
const LEAF="68ad42"
const SUN="ffdd57"
const ORANGE="ff8c21"
const WHITE="ffffeb"
const UP=Vector3.UP
const HOOK=Vector3(-.99,1.45,-2.95)
var game
var _paint={}
var _parts={}
var _meshes=[]
var _pose=Transform3D.IDENTITY
var _rotor
var _flying
var _cord
var _bows=[]
var _picnic
var _meals=[]
var _kite=[]
var _wind=0.
var _elapsed=0.
var _turns=0.
var _selected=-1
var _flown=-1
var _active=false
var _lift=0.

func _group(at=Vector3.ZERO,yaw=0.):
	_pose=Transform3D(Basis(UP,yaw),at)
func _put(i,p,s,c,rot=Basis.IDENTITY):
	if not _paint.has(c):_paint[c]=Color(c) if RenderingServer.get_current_rendering_method()=="gl_compatibility" else Color(c).srgb_to_linear()
	if not _parts.has(i):_parts[i]=[]
	_parts[i].append([_pose*Transform3D(rot.scaled_local(s),p),_paint[c]])
func _emit(root):
	for k in _parts:
		var m=MultiMesh.new()
		m.mesh=_meshes[k]
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.use_colors=true
		m.instance_count=_parts[k].size()
		for i in m.instance_count:
			m.set_instance_transform(i,_parts[k][i][0])
			m.set_instance_color(i,_parts[k][i][1])
		var inst=MultiMeshInstance3D.new()
		inst.multimesh=m
		root.add_child(inst)
	_parts.clear()
	_group()
func _box(x,y,z,w,h,d,c,roll=0.,pitch=0.,yaw=0.):
	_put(0,Vector3(x,y,z),Vector3(w,h,d),c,Basis.from_euler(Vector3(pitch,yaw,roll)))
func _ball(x,y,z,w,h,d,c,roll=0.,yaw=0.):
	_put(1,Vector3(x,y,z),Vector3(w,h,d),c,Basis.from_euler(Vector3(0.,yaw,roll)))
func _tube(x,y,z,w,h,c):
	_put(2,Vector3(x,y,z),Vector3(w,h,w),c)
func _rod(a,b,r,c):
	_put(2,(a+b)*.5,Vector3(r,a.distance_to(b),r),c,Basis(Quaternion(UP,(b-a).normalized())))
func _ring(center,r,w,c,n=16,flat=false):
	for i in n:
		var a=TAU*i/n
		var b=TAU*(i+1)/n
		var aa=Vector3(cos(a),0,sin(a)) if flat else Vector3(cos(a),sin(a),0)
		var bb=Vector3(cos(b),0,sin(b)) if flat else Vector3(cos(b),sin(b),0)
		_rod(center+aa*r,center+bb*r,w,c)

func build(g):
	if not _meshes.is_empty():return
	game=g
	position=Vector3(SPOT.x,0.,SPOT.y)
	var m=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.roughness=.86
	m.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
	var b=BoxMesh.new()
	b.size=Vector3.ONE
	var s=SphereMesh.new()
	s.radial_segments=8
	s.rings=4
	var t=CylinderMesh.new()
	t.top_radius=.5
	t.bottom_radius=.5
	t.height=1.
	t.radial_segments=8
	t.rings=0
	_meshes=[b,s,t]
	for primitive in _meshes:primitive.material=m
	_cart()
	_hedge()
	_emit(self)
	_windmill()
	_table()
	_string()
	_apply_lunch()
	_elapsed=1.
	_process(.03)

func _cart():
	_group(Vector3(.04,.001,-2.9),.07)
	# Slatted lacquered handcart, two iron tyres, brass hubs and a folding shade.
	for side in [-1,1]:
		var z=side*.431
		_ring(Vector3(-.29,.368,z),.327,.095,OAK)
		_ring(Vector3(-.29,.368,z),.36,.047,BARK)
		for i in 4:
			var r=Vector3(cos(i*PI*.25),sin(i*PI*.25),0.)*.316
			var center=Vector3(-.29,.368,z)
			_rod(center-r,center+r,.041,HONEY)
		_rod(Vector3(-.29,.368,z-.091),Vector3(-.29,.368,z+.09),.177,BARK)
		_ball(-.29,.368,z+.099,.105,.105,.065,GOLD)
		_box(1.043,.714,z*.76,.961,.072,.081,OAK,.15)
		_box(1.45,.782,z*.76,.258,.101,.092,JADE,.15)
		_box(.67,.269,z*.67,.081,.569,.081,PINE,-.13)
		_box(.706,.013,z*.67,.101,.065,.111,BARK)
		_box(side*.79,.97,-.328,.085,1.671,.088,OAK)
		_ball(side*.79,1.815,-.328,.141,.145,.141,HONEY)
	_box(0,.49,0,1.759,.13,.787,BARK)
	for i in 3:_box(0,.612+.096*i,0,1.74,.088,.771,[JADE,JADE2,JADE][i])
	for i in [-1,1]:
		_box(.731*i,.712,.387,.103,.42,.051,PINE)
		_ball(.731*i,.699,.43,.053,.052,.03,GOLD)
	_box(0,.882,0,1.857,.099,.886,HONEY)
	# Small spools on the counter, different lengths of cotton and twine.
	for i in 5:
		var x=-.621+.25*i
		var h=.188+.083*float(i%2)
		var z=.161 if i%2 else .244
		_tube(x,.932+h*.5,z,.184,h,[BRICK,LINEN,JADE2,SUN,RED][i])
		for y in [.953,.927+h]:_tube(x,y,z,.206,.027,PINE)
		_tube(x,.969+h,z,.066,.09,HONEY)
		_tube(x,.904+h*.55,z,.187,.021,LINEN)
	# Scalloped parasol and gold edging.
	for i in 9:
		var x=(i-4)*.232
		var c=LINEN if i%2==1 else BRICK
		_box(x,1.777,-.123,.233,.059,.798,c, .0,.28)
		_box(x,1.604,.472,.233,.061,.475,c,.0,.351)
		_box(x,1.452,.68,.233,.143,.055,c)
		_ball(x,1.39,.683,.232,.144,.064,c)
		_box(x,1.502,.716,.233,.033,.018,HONEY)
	_box(0,1.906,-.494,2.21,.08,.079,JADE)
	for side in [-1,1]:
		_rod(Vector3(.829*side,1.209,-.356),Vector3(.829*side,1.533,.41),.045,PINE)
		_ball(side*1.09,1.906,-.494,.122,.128,.116,GOLD)
	# A hand-painted orange with two leaves on the hanging shingle.
	_box(.329,.6,.484,.48,.402,.05,OAK,-.11)
	_box(.329,.6,.518,.422,.345,.032,LINEN,-.11)
	_ball(.337,.577,.551,.218,.202,.03,ORANGE)
	_ball(.292,.681,.551,.122,.053,.03,JADE,-.41)
	_ball(.37,.681,.551,.084,.047,.03,LEAF,.69)
	_rod(Vector3(-1.05,.002,.14),Vector3(-1.05,2.34,.14),.075,OAK)
	_rod(Vector3(-1.05,2.34,.14),Vector3(-1.05,2.34,.406),.07,BARK)
	_rod(Vector3(-1.05,.959,.14),Vector3(-1.05,1.169,.14),.089,HONEY)
	# Painted paper diamond propped against the wheel.
	_box(-.802,.518,.55,.51,.51,.049,JADE,PI*.25,-.237)
	_box(-.802,.518,.588,.347,.347,.03,LINEN,PI*.25,-.237)
	_box(-.802,.518,.62,.248,.248,.03,RED,PI*.25,-.237)
	_box(-.802,.518,.645,.023,.77,.025,HONEY,.0,-.237)
	_box(-.802,.518,.649,.76,.022,.024,HONEY)
	_ball(-.804,.517,.683,.08,.081,.045,GOLD)
	_group()

func _windmill():
	_rotor=Node3D.new()
	add_child(_rotor)
	_rotor.position=Vector3(-1.05,2.34,.434).rotated(UP,.07)+Vector3(.04,0,-2.9)
	_rotor.rotation.y=.07
	for j in 6:
		_pose=Transform3D(Basis(Vector3.BACK,j*TAU/6.),Vector3.ZERO)
		_box(.048,.243,0,.15,.374,.032,[JADE2,GOLD,RED][j%3],-.31,.051,.241)
		_box(-.029,.098,.013,.095,.235,.019,LINEN,.449,-.117,-.154)
	_group()
	_ball(0,0,.058,.204,.214,.122,GOLD)
	_ball(0,0,.105,.116,.123,.076,RED)
	_emit(_rotor)

func _hedge():
	var rnd=RandomNumberGenerator.new()
	rnd.seed=17346
	for patch in [Vector2(-1.05,-2.128),Vector2(1.43,-2.18),Vector2(2.811,-.82),Vector2(2.53,1.27),Vector2(-.52,1.39)]:
		for j in (3 if game.compact else 5):
			var d=Vector2.from_angle(rnd.randf_range(.0,TAU))*sqrt(rnd.randf())*.362
			var at=patch+d
			var p=Vector3(at.x,.003,at.y)
			var h=rnd.randf_range(.157,.384)
			var color=[WHITE,SUN,"ff9b74","ffd6b6"][rnd.randi_range(0,3)]
			_rod(p,p+UP*h,.025,JADE)
			for i in 3:
				var a=rnd.randf_range(.0,.3)+TAU*i/3.
				_ball(at.x+cos(a)*.046,h*.27,at.y-sin(a)*.046,.248,.066,.091,LEAF if i%2==0 else JADE,.56,a)
			for i in 5:
				var a=TAU*i/5.
				_ball(at.x+cos(a)*.069,h,at.y-sin(a)*.069,.099,.064,.072,color,.292,a)
			_ball(at.x,h+.024,at.y,.088,.064,.088,ORANGE)
	# Three dainty cut stakes with pennants, leaving the footpath open.
	for i in 3:
		_box(-1.227,.176,-2.478-.367*i,.087,.395,.2,OAK)
		_box(-1.227,.376,-2.478-.367*i,.098,.078,.21,LINEN)
	_box(-1.209,.208,-2.841,.088,.108,1.341,HONEY)

func _table():
	_picnic=Node3D.new()
	_picnic.position=Vector3(1.045,.018,1.088)
	_picnic.rotation.y=-.13
	add_child(_picnic)
	_box(0,0,0,2.18,.028,1.321,LINEN)
	# Woven plaid, knotted fringe and two small heart-coloured napkins.
	for i in range(-5,6):
		_box(i*.192,.016,0,.095,.004,1.304,"eb9072")
		for side in [-1,1]:
			_box(i*.192,.019,side*.561,.073,.005,.067,BRICK)
	for j in range(-3,4):
		_box(0,.023,j*.181,2.168,.004,.081,"f3946a")
		for i in range(-5,6):_box(i*.192,.027,j*.181,.095,.005,.082,BRICK)
	for side in [-1,1]:
		_box(side*1.013,.03,0,.022,.003,1.314,LINEN)
		for i in range(-7,8):
			_box(side*1.132,-.004,i*.086,.135,.018,.045,LINEN,side*-.119)
	_tube(-.04,.053,.078,.594,.056,JADE)
	_tube(-.04,.084,.078,.547,.02,LINEN)
	_tube(.595,.053,.123,.558,.059,JADE)
	_tube(.595,.087,.123,.503,.02,LINEN)
	for x in [.167,.841]:
		_tube(x,.165,-.374,.182,.241,JADE2)
		_tube(x,.283,-.374,.198,.025,LINEN)
		_tube(x,.299,-.374,.156,.013,"ac6033")
		_ring(Vector3(x+.103,.192,-.374),.062,.032,JADE2,7)
	# Basket with wicker rings and fruit.
	_group(Vector3(-.697,.026,-.042),-.143)
	_tube(0,.207,0,.468,.352,PINE)
	for j in 5:_ring(Vector3(0,.083+.07*j,0),.237,.036,HONEY,12,true)
	for j in 10:
		var a=TAU*j/10.
		_box(.239*cos(a),.234,.239*sin(a),.04,.321,.037,OAK)
	for j in 10:
		var a=PI*j/10.
		var b=PI*(j+1)/10.
		_rod(Vector3(.223*cos(a),.35+.347*sin(a),0),Vector3(.223*cos(b),.35+.347*sin(b),0),.042,PINE)
	for x in [-.119,.097]:
		_ball(x,.412,-.012,.219,.181,.215,ORANGE)
		_ball(x-.023,.501,-.012,.137,.034,.075,JADE,.465)
	_ball(.041,.264,.189,.365,.185,.199,"ffc654",-.123)
	_emit(_picnic)
	for course in 3:
		var meal=Node3D.new()
		_meals.append(meal)
		_picnic.add_child(meal)
		if course==0:
			for x in [-.145,.055]:
				_ball(x,.184,.078,.216,.201,.231,ORANGE)
				_ball(x+.031,.264,.076,.124,.036,.061,LEAF,.52)
			_ball(-.061,.295,.179,.213,.207,.207,"ffad20")
		elif course==1:
			_tube(-.044,.203,.041,.328,.231,BRICK)
			_tube(-.044,.194,.041,.334,.113,LINEN)
			_tube(-.044,.325,.041,.374,.054,RED)
			_ball(-.044,.194,.21,.102,.085,.063,ORANGE)
		else:
			_tube(-.044,.183,.078,.461,.172,JADE2)
			_tube(-.044,.266,.078,.486,.038,LINEN)
			_tube(-.044,.287,.078,.426,.033,"c47e39")
			_ball(-.081,.321,.089,.189,.048,.101,LINEN)
			for k in 3:
				var a=k*TAU/3.
				_ball(.596+.116*cos(a),.192,.129+.116*sin(a),.217,.207,.204,RED)
				_ball(.596+.116*cos(a),.276,.129+.116*sin(a),.184,.066,.142,LEAF)
		if course<2:
			_ball(.599,.192,.125,.445,.222,.303,"c67533",0,.108)
			for k in range(-1,2):_ball(.601+.098*k,.288,.121,.042,.027,.143,LINEN,.0,.41)
		_emit(meal)

func _sail(st,coords,col,z=0.):
	# Points around one panel of paper. Vertex tint is in sRGB.
	for i in range(1,coords.size()-1):
		for j in [0,i,i+1]:
			var q=coords[j]
			st.set_normal(Vector3.BACK)
			st.set_color(Color(col))
			st.add_vertex(Vector3(q[0],q[1],z))

func _make_kite(fish):
	var kite=Node3D.new()
	_flying.add_child(kite)
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if fish:
		# Forked tail and graduated, overlapping scales.
		for s in [-1,1]:
			_sail(st,[[.315,.143*s],[.937,.494*s],[.752,.015*s],[.491,-.066*s]],BRICK)
			_sail(st,[[.423,.073*s],[.95,.493*s],[.806,.22*s]],GOLD,.008)
		_sail(st,[[-.678,0],[-.547,.259],[-.241,.34],[.034,.25],[.482,.123],[.496,-.124],[-.298,-.301],[-.566,-.209]],RED,.014)
		_sail(st,[[-.551,-.184],[-.309,-.306],[.508,-.125],[.507,-.046],[-.44,-.078]],LINEN,.022)
		_sail(st,[[-.196,.265],[-.039,.512],[.268,.319],[.183,.184]],GOLD,.012)
		for j in 2:
			for i in 3:
				var x=.27-.167*i-.064*j
				_ball(x,.022+j*.122,.046+i*.009,.224,.145,.02,LINEN if (i+j)%2==0 else GOLD)
				_ball(x-.046,.022+j*.122,.069+i*.009,.176,.131,.016,RED)
		_ball(-.417,.064,.061,.281,.274,.046,LINEN)
		_ball(-.44,.063,.088,.168,.187,.05,NAVY)
		_ball(-.46,.119,.121,.061,.06,.04,WHITE)
		_box(-.611,-.016,.068,.143,.035,.021,GOLD,.102)
	else:
		for s in [-1,1]:
			_sail(st,[[0,.244],[s*.486,.464],[s*1.093,.514],[s*.714,.096],[s*.363,-.088],[0,-.172]],NAVY)
			_sail(st,[[s*.116,.19],[s*.486,.395],[s*.93,.465],[s*.59,.186],[s*.302,.072]],JADE2,.01)
			_sail(st,[[s*.108,.033],[s*.581,.229],[s*.255,-.011]],LINEN,.02)
			_sail(st,[[s*.102,.133],[s*.458,.348],[s*.399,.184]],RED,.025)
			_sail(st,[[0,.133],[s*.428,-.814],[0,-.346]],NAVY)
			_sail(st,[[0,.011],[s*.351,-.677],[s*.126,-.299]],JADE2,.021)
		_ball(0,.043,.058,.343,.613,.197,NAVY)
		_ball(0,.022,.153,.229,.407,.073,LINEN)
		_ball(0,.219,.138,.305,.141,.123,RED)
		_ball(0,.336,.111,.317,.268,.184,NAVY)
		for s in [-1,1]:
			_ball(.077*s,.343,.2,.057,.056,.031,WHITE)
		_ball(.0,.286,.211,.096,.058,.063,SUN)
	_emit(kite)
	var sail=MeshInstance3D.new()
	sail.mesh=st.commit()
	var material=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.vertex_color_is_srgb=true
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	material.roughness=.91
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	sail.material_override=material
	kite.add_child(sail)
	_kite.append(kite)

func _string():
	_flying=Node3D.new()
	add_child(_flying)
	_make_kite(false)
	_make_kite(true)
	_cord=game.shape(_flying,HOOK,Vector3.ONE,LINEN,6)
	_cord.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 3:
		var b=Node3D.new()
		_flying.add_child(b)
		var c=[GOLD,RED,JADE2][i]
		for d in [-1,1]:_ball(d*.072,0,0,.188,.104,.059,c,.225*d)
		_ball(0,0,.021,.087,.083,.053,LINEN)
		_emit(b)
		_bows.append(b)

func show_lunch(course:int,variant:int):
	if _selected==course and _flown==variant:return
	_selected=course
	_flown=variant
	if _flying:_apply_lunch()

func _apply_lunch():
	_picnic.visible=_selected in range(3)
	for i in 3:_meals[i].visible=i==_selected
	_flying.visible=_flown in range(2)
	for i in 2:_kite[i].visible=i==_flown
	if _flying.visible:_fly(.03)

func _fly(dt):
	var v=_kite[_flown]
	# Let the kite climb in front of travellers approaching from the north.
	var ahead=game.hero.position-position if is_instance_valid(game.hero) else Vector3.ZERO
	var detour=(1.-smoothstep(1.692,2.807,absf(ahead.x+3.64)))*(1.-smoothstep(2.311,4.21,absf(ahead.z+2.39)))
	_lift=lerpf(_lift,detour,1.-exp(-6.*dt))
	var p=Vector3(-3.175+.493*sin(_wind*.823)-_lift*1.787,2.451+_lift*2.162+.192*sin(1.786*_wind),.677+.238*cos(_wind))
	v.position=p
	v.rotation=Vector3(-.517+.11*cos(1.219*_wind),.24+.168*sin(1.03*_wind),-.207+.243*sin(1.454*_wind))
	var line=p-HOOK
	_cord.position=(HOOK+p)*.5
	_cord.quaternion=Quaternion(UP,line.normalized())
	_cord.scale=Vector3(.016,line.length(),.016)
	for i in _bows.size():
		_bows[i].position=HOOK.lerp(p,.28+.213*i)
		_bows[i].rotation=Vector3(-.41,.309+.334*sin(_wind*3.+i),.517+.187*sin(_wind*4.+i*.7))

func _process(dt):
	if not game or not is_instance_valid(game.hero) or not _rotor:return
	_elapsed+=dt
	if _elapsed<.19 and not _active:return
	_elapsed=0.
	var near=Vector2(game.hero.position.x,game.hero.position.z).distance_squared_to(SPOT)<480. or game.overview
	if near!=_active or visible!=near:
		visible=near
		_active=near
	if not near:return
	_wind+=dt
	_turns=fposmod(_turns+dt*(1.735+1.236*sin(.841*_wind)),TAU)
	_rotor.rotation.z=_turns
	if _flying.visible:_fly(dt)

