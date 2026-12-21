extends Node3D
# Summer borders only. The parent still owns time, routing and weather.
# Each village reuses one mesh per species and one animated wing rig.
const AIR=preload("res://summer_garden.gdshader")
const HONEY=Vector3(0,1.37,0)
const BLUE=Vector3(0,.635,0)
const FARM=Vector3.ZERO
const BAKERY=Vector3(24,0,-1.25)
# x, z, size, yaw, optional planter height. Keep the field corners, door
# thresholds, footpaths, planting beds and the flag rail unobstructed.
const SUN_A=[
	[-6.49,-2.03,1.12,.12],[-6.95,-1.77,.81,.5],[-6.22,-1.74,.78,-.17],
	[-6.35,.48,.88,.42],[-6.08,.96,1.01,.43],
	[.85,-3.57,1.03,-.32],[.52,-3.37,.74,.2],
	[5.99,1.4,1.04,-.1],[5.81,2.06,.77,-.36],
	[4.86,5.58,.82,-.46],[4.45,5.82,.65,.11]]
const BLUE_A=[
	[-5.62,-2.018,.59,-.1,.663],[-5.137,-2.012,.5,.2,.663],
	[-2.85,-2.018,.54,.24,.663],[-2.4,-2.028,.61,-.37,.663],
	[-6.40,-1.60,.97,.13],[-6.91,-1.32,.86,.46],
	[-6.03,.22,.91,.17],[-6.13,1.95,.98,-.45],
	[-.76,-2.48,1.1,.12],[-.28,-2.71,.96,.31],[.22,-2.67,.81,-.13],
	[5.97,.41,.92,-.41],[5.74,2.68,.86,-.17],[5.99,3.13,.97,.2],
	[3.78,5.77,.86,.16],[4.12,5.46,.72,-.2],
	[-3.04,5.92,.65,-.3],[-2.86,5.42,.56,.41]]
const SUN_B=[
	[-7.48,-3.12,1.14,.35],[-6.99,-2.92,.86,-.07],
	[-4.01,-3.44,.96,.17],
	[7.14,-3.30,1.04,-.45],[7.66,-3.08,.77,.15]]
const BLUE_B=[
	[-7.25,-2.73,.98,.16],[-6.81,-2.81,.81,-.36],
	[-3.79,-2.96,.98,.3],[-3.19,-3.,.83,-.1],
	[7.46,-2.63,1.09,-.5],[6.98,-2.69,.81,.32]]
var game
var _day=-1
var _compact=false
var _time=0.
var _remaining=0.
var _materials=[]
var _zones=[]
var _v=PackedVector3Array()
var _n=PackedVector3Array()
var _c=PackedColorArray()
var _uv=PackedVector2Array()
var _idx=PackedInt32Array()
var _tag=0.

func setup(g):
	game=g
	name="SummerGarden"
	visible=false
	_process(0.)

func _process(dt):
	if game==null or not game.world_ready or not game.is_visible_in_tree():return
	var day=int(game.day)
	var changed=day!=_day
	if changed:
		_day=day
		var date=(day-1)%56
		visible=date>=14 and date<28
		if visible and _zones.is_empty():_build()
	if not visible:return
	if game.locked and not changed and not game.angling_here:return
	var saving=int(game.story.get("render",0))==1
	_time+=minf(.1,dt)
	_remaining-=dt
	if _remaining>0 and not changed:return
	var tick=1./(20. if saving else 30. if _compact else 60.)
	_remaining=clampf(_remaining+tick,.0,tick)
	var wet=day%5==4
	var light=clampf((game.clock-8.)/11.,0.,1.)
	var season=float((day-1)%14)/13.
	var near=false
	for j in _zones.size():
		var part=_zones[j]
		var delta=part.node.position-game.hero.position
		var seen=absf(delta.x)<(22. if game.overview else 17.) and delta.z> -20. and delta.z<14.
		if j==1:seen=seen and game.bay!=null and game.bay.parts.has("B") and game.bay.parts.B.visible
		part.node.visible=seen
		if not seen:continue
		near=true
		part.wings.visible=not wet and not saving and game.clock<18.6
		if part.wings.visible:_fly(part.wings.multimesh,j,season)
	if near or changed:
		for m in _materials:
			m.set_shader_parameter("breeze",_time)
			m.set_shader_parameter("sunlight",light)
			if changed:
				m.set_shader_parameter("summer",season)
				m.set_shader_parameter("damp",1. if wet else 0.)

func _build():
	_compact=game.compact
	for i in 2:
		var m=ShaderMaterial.new()
		m.shader=AIR
		m.set_shader_parameter("dragonfly",i==1)
		_materials.append(m)
	var sun=_sunflower()
	var blue=_hydrangea()
	var fly=_dragonfly()
	for j in 2:
		var node=Node3D.new()
		add_child(node)
		node.position=FARM if j==0 else BAKERY
		_scatter(node,sun,SUN_A if j==0 else SUN_B)
		_scatter(node,blue,BLUE_A if j==0 else BLUE_B)
		var wings=_batch(node,fly,1 if _compact or j==1 else 2,true)
		wings.multimesh.custom_aabb=AABB(Vector3(-10,0,-5),Vector3(20,4,12))
		_zones.append({"node":node,"wings":wings})

func _batch(parent,mesh,count,flying=false):
	var n=MultiMeshInstance3D.new()
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	# The GLES instancing path multiplies vertex colors by this attribute.
	mm.use_colors=true
	mm.use_custom_data=true
	mm.mesh=mesh
	mm.instance_count=count
	for i in count:mm.set_instance_color(i,Color.WHITE)
	n.multimesh=mm
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	n.material_override=_materials[1 if flying else 0]
	n.extra_cull_margin=.42
	parent.add_child(n)
	return n

func _scatter(parent,mesh,plants):
	var mm=_batch(parent,mesh,plants.size()).multimesh
	for j in plants.size():
		var r=plants[j]
		var position3=Vector3(r[0],r[4] if r.size()>4 else (0.039 if parent.position==BAKERY else 0.),r[1])
		var pose=Basis(Vector3.UP,r[3]).scaled(Vector3.ONE*r[2])
		mm.set_instance_transform(j,Transform3D(pose,position3))
		mm.set_instance_custom_data(j,Color(fposmod(j*.618+.036,1.),fposmod(j*.394,1.),0.,1.))

func _mesh():
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=_v
	arrays[Mesh.ARRAY_NORMAL]=_n
	arrays[Mesh.ARRAY_COLOR]=_c
	arrays[Mesh.ARRAY_TEX_UV]=_uv
	arrays[Mesh.ARRAY_INDEX]=_idx
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	_v=PackedVector3Array()
	_n=PackedVector3Array()
	_c=PackedColorArray()
	_uv=PackedVector2Array()
	_idx=PackedInt32Array()
	return mesh

func _vert(p,n,col,weight=0.):
	_v.append(p)
	_n.append(n.normalized())
	_c.append(col)
	_uv.append(Vector2(_tag,weight))

func _tri(a,b,c):
	_idx.append(a)
	_idx.append(b)
	_idx.append(c)

# Rounded section about any direction, with a shaded lip for the seed disc.
func _tube(a,b,r1,r2,c1,c2,steps=6,caps=false):
	var axis=(b-a).normalized()
	var u=axis.cross(Vector3.RIGHT if absf(axis.x)<.8 else Vector3.UP).normalized()
	var v=u.cross(axis)
	var base=_v.size()
	for j in steps:
		var t=TAU*j/steps
		var radial=u*cos(t)+v*sin(t)
		_vert(a+radial*r1,radial,c1)
		_vert(b+radial*r2,radial,c2)
		var l=base+j*2
		var r=base+(j+1)%steps*2
		_tri(l,r,r+1)
		_tri(l,r+1,l+1)
		if caps and j>0 and j<steps-1:
			_tri(base,l,r)
			_tri(base+1,r+1,l+1)

func _button(p,axis,x,y,w,d,shade,highlight,steps=6,weight=.0):
	var base=_v.size()
	_vert(p+axis*d,axis,highlight,weight)
	for j in steps:
		var t=TAU*j/steps
		var rad=x*cos(t)+y*sin(t)
		_vert(p+rad*w,axis*.69+rad,shade,weight)
		_tri(base,base+(j+1)%steps+1,base+j+1)

func _petal(p,forward,side,n,length,width,dip,base,middle,tip):
	var k=_v.size()
	_vert(p,n+forward*.37,base)
	_vert(p+forward*length*.51+n*dip*.25,n,middle,.53)
	for signum in [-1.,1.]:
		_vert(p+forward*length*.37+side*width*signum+n*(dip*.28+width*.32),n-side*signum*.52,middle.darkened(.08),.38)
		_vert(p+forward*length*.79+side*width*signum*.72+n*(dip*.65+width*.17),n-side*signum*.33-forward*dip,tip,.83)
	_vert(p+forward*length+n*dip,n-forward*dip,tip,1.)
	_tri(k,k+1,k+2)
	_tri(k+1,k+3,k+2)
	_tri(k+1,k+6,k+3)
	_tri(k,k+4,k+1)
	_tri(k+1,k+4,k+5)
	_tri(k+1,k+5,k+6)

func _foliage(p,a,len,wi,rise,blue):
	var dir=Vector3(sin(a),0.,cos(a))
	var cross=dir.cross(Vector3.UP)
	var axis=(dir+Vector3.UP*rise).normalized()
	var n=cross.cross(axis)
	var edge=Color("4e923d" if blue else "619e31")
	var vein=Color("afcc47" if not blue else "88be6e")
	var shade=Color("236342" if blue else "38733a")
	var petiole=p+axis*len*.21
	_tube(p,petiole,.019,.015,shade,edge,4)
	_petal(petiole,axis,cross,n,len*.79,wi,-.162*len,shade,edge,vein)
	if not _compact:_tube(petiole,petiole+axis*len*.54-n*.014,.01,.004,vein,vein,3)

func _sunflower():
	_tag=0.
	_tube(Vector3.ZERO,Vector3.UP*.82,.041,.031,Color("3c7734"),Color("819d26"))
	_tube(Vector3.UP*.82,HONEY,.032,.028,Color("7ea537"),Color("568632"))
	for j in 9:
		_foliage(Vector3.UP*(.187+.115*j),j*2.39+.6,.49-.027*j,.171-.007*j,.31+.04*j,false)
	var out=Vector3(0,.56,.83).normalized()
	var x=Vector3.RIGHT
	var y=out.cross(x)
	_button(HONEY,-out,-x,y,.205,.094,Color("5e8f20"),Color("86b037"),12)
	_tag=1.
	for layer in 2:
		var steps=(14 if _compact else 17)-layer*2
		var phase=layer*1.74
		for i in steps:
			var a=TAU*i/steps+phase
			var d=x*cos(a)+y*sin(a)
			var side=d.cross(out)
			var size=.311-.043*layer+.022*sin(i*2.81)
			var root=HONEY+d*.112+out*.033*layer
			var end=Color("ffec46" if i%2 else "ffe765") if layer==1 else Color("ffcd20")
			_petal(root,d,side,out,size,.069,.049*cos(a*3.+phase)+.033*layer,Color("cc5a08"),Color("ffaf0e" if layer==0 else "ffd022"),end)
	_tag=2.
	_button(HONEY+out*.04,out,x,y,.212,.095,Color("ac4919"),Color("431d16"),19)
	_button(HONEY+out*.068,out,x,y,.171,.088,Color("56210f"),Color("79361a"),15)
	var seeds=41 if _compact else 72
	for j in seeds:
		var r=.171*sqrt((j+.5)/seeds)
		var d=x*cos(j*2.4)+y*sin(j*2.4)
		var p=HONEY+out*(.157-r*.51)+d*r
		var amber=Color("ffb42e") if r>.14 else Color("b66720") if j%3 else Color("da8b22")
		_button(p,out,x,y,.012+.026*r,.013,amber.darkened(.19),amber,4)
	return _mesh()

func _hydrangea():
	_tag=0.
	_tube(Vector3.ZERO,BLUE,.043,.02,Color("396738"),Color("578540"))
	for i in 10:
		_foliage(Vector3.UP*(.106+.043*i),i*2.399,.416-.007*i,.132,.21+.07*i,true)
	_tag=3.
	var steps=17 if _compact else 25
	var axis=Vector3(0.,.78,.62).normalized()
	var x=Vector3.RIGHT
	var y=axis.cross(x)
	for i in steps:
		var a=i*2.4
		var h=1.-1.095*(i+.3)/steps
		var n=axis*h+(x*cos(a)+y*sin(a))*sqrt(1.-h*h)
		var p=BLUE+n*(.215+.021*sin(i*3.))
		var u=n.cross(axis).normalized()
		var v=n.cross(u)
		var col=[Color("9fafff"),Color("cddcff"),Color("728aff"),Color("a0ccff")][i%4]
		var base=Color("5646b0")
		# Four overlapping sepals per floret, packed around a single dome.
		for j in 4:
			var f=u*cos(j*PI*.5+a)+v*sin(j*PI*.5+a)
			var side=n.cross(f)
			var center=p+f*.063+n*.024
			var k=_v.size()
			_vert(p,n,base)
			_vert(center-side*.042,n+side*.37,col)
			_vert(center+f*.045+n*.021,n-f*.31,col.lightened(.18))
			_vert(center+side*.042,n-side*.37,col)
			_tri(k,k+2,k+1)
			_tri(k,k+3,k+2)
		_button(p+n*.017,n,u,v,.021,.02,Color("ffe1aa"),Color("fffadd"),4,1.)
	return _mesh()

func _dragonfly():
	_tag=5.
	var plum=Color("993524")
	var fire=Color("ef5b29")
	var amber=Color("ffb139")
	for i in 6:
		var z=-.026-i*.052
		var w=.027-.0016*i
		_tube(Vector3(0,0,z),Vector3(0,0,z-.052),w,w-.003,plum,fire if i%2 else amber,5,true)
	_tube(Vector3(0.,0.,-.051),Vector3(0,0,.088),.044,.048,plum,fire,8,true)
	for s in [-1.,1.]:
		_tube(Vector3(s*.019,-.01,.05),Vector3(s*.045,-.073,.11),.009,.007,plum,plum,4)
		_tube(Vector3(s*.019,-.01,-.02),Vector3(s*.062,-.073,-.036),.009,.006,plum,plum,4)
		var p=Vector3(s*.043,.002,.121)
		var n=Vector3(0.,.64,.77)
		_button(p,n,Vector3.RIGHT,n.cross(Vector3.RIGHT),.057,.046,Color("193449"),Color("16322f"),8)
		_button(p+n*.045+Vector3.LEFT*.013,n,Vector3.RIGHT,n.cross(Vector3.RIGHT),.016,.008,Color.WHITE,Color.WHITE,5)
	_tag=4.
	for s in [-1.,1.]:
		for j in 2:
			var base=Vector3(.018*s,.039,.041-.053*j)
			var p=Vector3((.378-.048*j)*s,.034,.126-.284*j)
			var dir=(p-base).normalized()
			var side=dir.cross(Vector3.UP).normalized()
			var middle=base.lerp(p,.69)+Vector3.UP*.009
			var k=_v.size()
			_vert(base,Vector3.UP,Color("4aaeb8"),j)
			_vert(middle-side*.046,Vector3.UP,Color("e7fffe"),j)
			_vert(p,Vector3.UP,Color("a1e6ef"),j)
			_vert(middle+side*.058,Vector3.UP,Color("caeaf3"),j)
			_tri(k,k+1,k+2)
			_tri(k,k+2,k+3)
			_vert(base.lerp(p,.87),Vector3.UP,Color("557ea5"),j)
			_vert(p+side*.022,Vector3.UP,Color("236a8d"),j)
			_tri(k+4,k+2,k+5)
	return _mesh()

# Flight corridors stay on the flower side of each path. Pause before
# changing direction and settle with the legs on the upper blossoms.
const ROUTES=[
	[Vector3(-6.4,.91,-1.60),Vector3(-5.54,1.02,1.32),Vector3(-6.13,.91,1.95),Vector3(-5.1,1.63,-.51)],
	[Vector3(5.74,.86,2.68),Vector3(4.58,1.64,1.51),Vector3(5.97,.89,.41),Vector3(5.1,1.32,2.71)],
	[Vector3(-3.79,.97,-2.96),Vector3(-5.21,1.73,-2.33),Vector3(-6.81,.82,-2.81),Vector3(-4.8,1.16,-2.36)]]
func _fly(mm,j,season):
	for i in mm.instance_count:
		var k=j*2+i
		var route=ROUTES[k]
		var t=_time*(.413+.047*k)+k*1.047
		var m=floori(t)%4
		var u=fposmod(t,1.)
		var f=smoothstep(.33 if m%2==0 else .17,.93,u)
		var a=route[m]
		var b=route[(m+1)%4]
		var p=a.lerp(b,f)
		p.y+=sin(f*PI)*.483+.042*season
		var hover=clampf(float(m%2)*(1.-f)+float((m+1)%2)*f+sin(f*PI),.0,1.)
		p.y+=.049*sin(_time*7.4)*hover
		p.z+=.22*sin(f*PI)*cos(_time*3.)*hover
		var yaw=atan2(b.x-a.x,b.z-a.z)
		var previous=route[(m+3)%4]
		var from=atan2(a.x-previous.x,a.z-previous.z)
		var basis=Basis(Vector3.UP,lerp_angle(from,yaw,smoothstep(.0,.23,u)))
		basis*=Basis(Vector3.RIGHT,-.14-.28*sin(f*TAU))
		basis*=Basis(Vector3.BACK,.18*sin(f*TAU))
		mm.set_instance_transform(i,Transform3D(basis,p))
		mm.set_instance_custom_data(i,Color(float(k),float(k%2),hover,1.))
