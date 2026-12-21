extends Node3D
# One glass canopy and one lacquered frame per on-screen walker. Deliberately
# separate from the residents' rigs so indoor, portrait and activity doubles
# never inherit outdoor props.
const FRAME=preload("res://cave_shapes.gd")
const GLASS=preload("res://rain_parasol.gdshader")
const HANDLE=&"RainParasol"
const ON=&"_farm_parasols"
const PALETTE=["0798a9","368a5a","e9791e","d64951","8662ae","286d9b"]
const COATS=["0e836f","365ca2","ad477d","da5543","f96538","459c9d","72963a","3586b9","c3523f","f3a11a","2753a0","e99516"]
const BONE_KEY=0
const MOTIF=[1,1,2,0,1,0,0,1,2,2,1,2]
const WARM="ffce62"
const GOLD="bc732c"
const DARK="753e24"
const PANELS=8
const H=1.718
const HUB=Vector3(.375,H,-.261)
var gloss:ShaderMaterial
var ferrule
var tint=""
var lean=Vector2.ZERO
var guest=Vector3.ZERO
var rods:MeshInstance3D
var silk:MeshInstance3D
var minimal=false
var skeleton:Skeleton3D
var bones=[]
var previous=[Quaternion.IDENTITY,Quaternion.IDENTITY,Quaternion.IDENTITY]
var holding=[Quaternion.IDENTITY,Quaternion.IDENTITY,Quaternion.IDENTITY]

static func tick(g,dt):
	if g.day%5!=4 or not g.bay or (g.locked and not g.bay.stoop.watching):
		hide_all(g)
		return
	if not g.has_meta(ON):g.set_meta(ON,true)
	var lite=g.compact or g.light_mode
	var p=g.hero.position
	var sample=null
	var inactive=g.busy>0. or g.angling_here or g.bay.ducks.lens>.001 or not g.hero.visible or not g.body.visible
	if inactive:_drop(g.body)
	else:
		var actor=_take(g.body,lite)
		sample=actor
		actor._colour(PALETTE[int(g._garments.cloth)],int(g._garments.top),0)
		var nearest=Vector3.ZERO
		var d=5.
		var other_height=0.
		for n in g.bay.residents.near:
			if n.built and n.actor.visible:
				var reach=p.distance_squared_to(n.actor.position)
				if reach<d:
					d=reach
					nearest=n.actor.position-p
					other_height=n.actor.scale.y*1.493
		actor._tilt(g.body,nearest,dt,other_height)
		actor._grip(g.pilot,g.arms[BONE_KEY],g.head,g.t,sin(g.stride)*g._gait,-1)
	for n in g.bay.residents.all:
		if not n.built:continue
		var person=n.actor
		var pointing=n.id==g.bay.outing.partner and g.bay.outing.pointing>.001
		if pointing or not person.visible or person.chatting or p.distance_squared_to(person.position)>169.:
			_drop(person)
			continue
		var actor=_take(person,lite,sample)
		sample=actor
		actor._colour(COATS[n.id],n.id+1,MOTIF[n.id])
		actor._tilt(person,p-person.position,dt,1.52)
		actor._grip(person.rig,person.arms[BONE_KEY],person.head,person.idle+n.id*1.57,sin(person.stride)*person.gait,n.id)

static func hide_all(g):
	if not g.has_meta(ON):return
	g.remove_meta(ON)
	_drop(g.body)
	if g.bay:
		for n in g.bay.residents.all:
			if n.built:_drop(n.actor)

static func _drop(owner_node):
	var prop=owner_node.get_node_or_null(^"RainParasol")
	if prop and prop.visible:prop._release()

static func _take(owner_node,lite,sample=null):
	var prop=owner_node.get_node_or_null(^"RainParasol")
	if prop and prop.minimal!=lite:
		if prop.visible:prop._release()
		prop.free()
		prop=null
	if prop==null:
		prop=new()
		prop.name=HANDLE
		owner_node.add_child(prop)
		prop.minimal=lite
		if sample!=null:prop._share(sample)
		else:prop._build(lite)
	prop.visible=true
	return prop

func _colour(code,seed_number,pattern):
	if tint==code:return
	tint=code
	gloss.set_shader_parameter("cloth",Color(code))
	gloss.set_shader_parameter("offset",float(seed_number)*2.359)

	# White daisies, pilot stars and green-leaf citrus.
	gloss.set_shader_parameter("pattern",float(pattern))

func _tilt(actor,delta,dt,other_height):
	var v=actor.basis.inverse()*delta
	var away=Vector2(v.x,v.z)
	var amount=1.-smoothstep(.8,2.19,away.length())
	lean=lean.lerp(away.normalized()*amount,minf(dt*12.,1.))
	# Clear vinyl where this canopy passes across the other walker's face.
	guest=v+Vector3.UP*other_height/actor.scale.y if other_height>0. else Vector3.DOWN*10.

func _release():
	lean=Vector2.ZERO
	visible=false
	# A dialogue, action, wardrobe rebuild or listening pose may have
	# already taken over. Only put back the arm if we still own its pose.
	if is_instance_valid(skeleton):
		for i in 3:
			if not skeleton.get_bone_pose_rotation(bones[i]).is_equal_approx(holding[i]):return
		for i in 3:skeleton.set_bone_pose_rotation(bones[i],previous[i])

func _grip(rig,arm,head,time,step,id):
	skeleton=rig
	bones=arm
	var breath=sin(time*2.5)
	var pulse=cos(time*1.97)
	var upper=Quaternion.from_euler(Vector3(-.384+.047*step+.024*pulse,-.103,-1.04+.025*breath))
	var lower=Quaternion.from_euler(Vector3(-1.395+.035*step-.032*breath,.135,-.528))
	var chest=rig.get_bone_global_pose(rig.get_bone_parent(arm[0])).basis
	var wrist=Quaternion((chest*Basis(upper)*Basis(lower)).inverse().orthonormalized())*Quaternion.from_euler(Vector3(.039,0.,.15))
	# Preserve the last authored pose even if a map refresh calls tick twice.
	for i in 3:
		var local=rig.get_bone_pose_rotation(arm[i])
		if not local.is_equal_approx(holding[i]):previous[i]=local
		holding[i]=upper if i==0 else (lower if i==1 else wrist)
		rig.set_bone_pose_rotation(arm[i],holding[i])
	var hand=rig.get_bone_global_pose(arm[2])
	position=hand*Vector3(.024,.006,.056)
	rotation=Vector3(-.069+.026*pulse-.014*step-.137*lean.y,.047*breath,.015+.021*breath+.021*step+.082*lean.x)
	var lift=1.036 if id<0 or id in [0,5,6] else 1.046 if id in [3,4] else .95
	lift+=lean.length()*(.024 if id<0 else .056)
	scale=Vector3(1.,lift,1.)
	if ferrule:ferrule.rotation=Vector3(.136*pulse-.184*step,0.,.156*breath)
	var inv=transform.affine_inverse()
	gloss.set_shader_parameter("head",inv*rig.get_bone_global_pose(head).origin)
	gloss.set_shader_parameter("guest_head",inv*guest)

# Keep the same meshes and lacquer material for the whole crowd. Only the
# translucent material carries per-walker data. No world or save references.
func _share(sample):
	rods=sample.rods.duplicate(0)
	add_child(rods)
	if not minimal:
		ferrule=sample.ferrule.duplicate(0)
		add_child(ferrule)
	silk=sample.silk.duplicate(0)
	gloss=ShaderMaterial.new()
	gloss.shader=GLASS
	silk.material_override=gloss
	add_child(silk)

func _build(lite):
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.49
	var f=FRAME.new(lite)
	var shaft=[Vector3(.009,-.118,0.),Vector3.ZERO,Vector3(-.024,.124,0.),Vector3(-.435,.666,.141),Vector3(-.51,1.11,.152),Vector3(-.447,1.244,.094),Vector3(-.348,1.377,.024),Vector3(-.188,1.51,-.096),HUB-Vector3.UP*.038]
	for i in range(1,shaft.size()):
		f.tube(shaft[i-1],shaft[i],.033 if i<=2 else .019,DARK if i<=2 else ("955735" if i<5 else "bf7b39"),1.,7)
		if i==2 or i==5:
			f.pod(shaft[i],Vector3(.042,.041,.042),WARM,Vector3.ZERO,7)
	# J-shaped grip with an enamel bead and plumb-bob charm.
	var last=shaft[0]
	for i in 6:
		var a=PI*(i+1.)/6
		var next=shaft[0]+Vector3(-.075*(1.-cos(a)),-.077*sin(a),0.)
		f.tube(last,next,.026,"b56430",1.,6)
		last=next
	f.pod(last,Vector3(.037,.052,.037),WARM,Vector3.ZERO,7)
	if lite:
		f.tube(last,last+Vector3.DOWN*.09,.008,GOLD,1.,4)
		f.pod(last+Vector3.DOWN*.119,Vector3(.04,.065,.04),"ef4b26",Vector3.ZERO,6)
	else:
		ferrule=Node3D.new()
		ferrule.position=last
		add_child(ferrule)
		var charm=FRAME.new(lite)
		charm.tube(Vector3.ZERO,Vector3(.0,-.106,0.),.008,GOLD,1.,4)
		charm.pod(Vector3(0,-.126,0),Vector3(.04,.065,.04),"ef4b26",Vector3.ZERO,7)
		charm.pod(Vector3(.013,-.099,.023),Vector3(.019,.024,.016),"ffdb5e",Vector3.ZERO,6)
		charm.bake(ferrule,mat,false)
	f.tube(HUB-Vector3.UP*.078,HUB+Vector3.UP*.048,.057,DARK,.79,9)
	f.pod(HUB+Vector3.UP*.017,Vector3(.145,.057,.145),WARM,Vector3.ZERO,12)
	f.pod(HUB+Vector3.UP*.063,Vector3(.078,.067,.078),"f07227",Vector3.ZERO,10)
	# Little sprout finial and one bead at each of the eight rib tips.
	f.pod(HUB+Vector3(.054,.14,.018),Vector3(.109,.035,.059),"72aa3f",Vector3(0,-.23,.59),8)
	f.pod(HUB+Vector3(-.044,.12,-.03),Vector3(.079,.027,.044),"348047",Vector3(.12,-.47,-.51),8)
	for i in PANELS:
		f.pod(_surface(i,1.),Vector3(.029,.038,.029),WARM,Vector3.ZERO,6)
	rods=f.bake(self,mat,false)
	_fabric(lite)

func _surface(sector,r):
	var a=TAU*sector/PANELS
	var arch=sin(PI*fposmod(sector,1.))
	var radius=r*(1.043-.045*r*arch)
	var y=H-.465*r*r+.042*arch*r-.073*arch*pow(r,9)
	return HUB+Vector3(sin(a)*radius,y-H,cos(a)*radius)

func _fabric(lite):
	var u=3 if lite else 6
	var v=6 if lite else 10
	var p=PackedVector3Array()
	var ns=PackedVector3Array()
	var uv=PackedVector2Array()
	var idx=PackedInt32Array()
	for col in PANELS*u+1:
		var s=float(col)/u
		for row in v+1:
			var r=lerpf(.055,1.,float(row)/v)
			p.append(_surface(s,r))
			var tangent=(_surface(s+.001,r)-_surface(s-.001,r))
			var radial=(_surface(s,r+.001)-_surface(s,r-.001))
			ns.append(radial.cross(tangent).normalized())
			uv.append(Vector2(s,r))
			if row and col:
				var i=p.size()-1
				var j=i-v-1
				idx.append_array(PackedInt32Array([j-1,i-1,j,j,i-1,i]))
	var arr=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=p
	arr[Mesh.ARRAY_NORMAL]=ns
	arr[Mesh.ARRAY_TEX_UV]=uv
	arr[Mesh.ARRAY_INDEX]=idx
	gloss=ShaderMaterial.new()
	gloss.shader=GLASS
	silk=MeshInstance3D.new()
	silk.mesh=ArrayMesh.new()
	silk.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	silk.material_override=gloss
	silk.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(silk)
