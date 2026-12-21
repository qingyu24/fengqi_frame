extends RefCounted
# Make a continuous GPU-skinned mesh from tailored lathed parts in rest space.
var rig:Skeleton3D
var lite=false
var paint={}
var rouge=Color("f17452")
var vertex=PackedVector3Array()
var normal=PackedVector3Array()
var pigment=PackedColorArray()
var joints=PackedInt32Array()
var influence=PackedFloat32Array()
var indices=PackedInt32Array()
var rest=[]
var bind=Skin.new()
var idx:int=0

func _init(skeleton,is_light):
	rig=skeleton
	lite=is_light

func joint(label:String,parent:int,local:Vector3) -> int:
	idx=rig.add_bone(label)
	rig.set_bone_parent(idx,parent)
	rig.set_bone_rest(idx,Transform3D(Basis.IDENTITY,local))
	rig.reset_bone_pose(idx)
	var pos=local if parent<0 else rest[parent]+local
	rest.append(pos)
	bind.add_bind(idx,Transform3D(Basis.IDENTITY,-pos))
	return idx

# Profile points are (local height, radius). Transform normals separately
# for nonuniform scale. Cuffs and sleeves can share weight with parent.
func turn(p:Vector3,profile:Array,c:String,scale:Vector3=Vector3.ONE,angles:Vector3=Vector3.ZERO,n:int=14,blend:float=0.):
	if lite:n=maxi(6,int(n*.72))
	var offset=vertex.size()
	var center:Vector3=rest[idx]+p
	var basis=Basis.from_euler(angles)*Basis.from_scale(scale)
	var nb=basis.inverse().transposed()
	var col=Color(paint.get(c,c))
	var up=rig.get_bone_parent(idx)
	for i in profile.size():
		var a=profile[maxi(0,i-1)]
		var b=profile[mini(profile.size()-1,i+1)]
		var y:float=profile[i][0]
		var r:float=profile[i][1]
		var weight:float=blend*float(i)/(profile.size()-1)
		var tint=col.darkened(.105*(1.-float(i)/profile.size()))
		for j in n:
			var ang=TAU*j/n
			var u=Vector3(sin(ang),0.,cos(ang))
			vertex.append(center+basis*(Vector3.UP*y+r*u))
			normal.append((nb*(u*(b[0]-a[0])-Vector3.UP*(b[1]-a[1]))).normalized())
			pigment.append(tint)
			joints.append(idx)
			joints.append(maxi(0,up))
			joints.append(0)
			joints.append(0)
			influence.append(1.-weight)
			influence.append(weight)
			influence.append(0.)
			influence.append(0.)
			if i==0:continue
			var q:int=offset+(i-1)*n+j
			var t:int=offset+(i-1)*n+(j+1)%n
			if profile[i-1][1]!=0:
				indices.append(q)
				indices.append(q+n)
				indices.append(t)
			if r>0:
				indices.append(t)
				indices.append(q+n)
				indices.append(t+n)

func oval(x,y,z,w,h,d,col,spin=0.,tilt=0.,yaw=0.,detail=9,blend=0.):
	var profile=[]
	var k=maxi(4,int(detail*(.36 if lite else .55)))
	for i in k+1:
		var f=i*PI/k
		profile.append([-cos(f)*.5,0. if i==0 or i==k else .5*sin(f)])
	turn(Vector3(x,y,z),profile,col,Vector3(w,h,d),Vector3(tilt,yaw,spin),detail,blend)

func finish():
	var m=ArrayMesh.new()
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=vertex
	a[Mesh.ARRAY_NORMAL]=normal
	a[Mesh.ARRAY_COLOR]=pigment
	a[Mesh.ARRAY_BONES]=joints
	a[Mesh.ARRAY_WEIGHTS]=influence
	a[Mesh.ARRAY_INDEX]=indices
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var material=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.vertex_color_is_srgb=true
	material.roughness=.84
	material.metallic_specular=.23
	m.surface_set_material(0,material)
	var actor=MeshInstance3D.new()
	actor.name="FarmerSkin"
	rig.add_child(actor)
	actor.mesh=m
	actor.skeleton=NodePath("..")
	actor.skin=bind
	actor.custom_aabb=AABB(Vector3(-1.25,-.2,-1.25),Vector3(2.5,2.86,2.5))
	return actor

func face_tint(first):
	var base:Vector3=rest[idx]
	for n in range(first,vertex.size()):
		var p:Vector3=vertex[n]-base
		if p.z<.22:continue
		var q=Vector2((absf(p.x)-.298)/.095,(p.y+.151)/.074)
		pigment[n]=pigment[n].lerp(rouge,.924*exp(-.5*q.length_squared()))

func smile():
	var base:Vector3=rest[idx]
	var seg=12
	var first=vertex.size()
	for layer in 4:
		var t=[0.,.202,.706,1.][layer]
		for i in seg+1:
			var u=2.*i/seg-1.
			var x=.100*u
			var y=-.164+.023*u*u-(1.-u*u)*.075*t
			var r=.47+minf(y+.188,0.)*.828+maxf(y+.188,0.)*.34
			var z=.043+.938*sqrt(r*r-x*x)
			vertex.append(base+Vector3(x,y,z))
			normal.append(Vector3(x*1.9,-.46,.9).normalized())
			pigment.append([Color("743427"),Color("5e281f"),Color("a63931"),Color("ff8471")][layer])
			for j in 4:
				joints.append(idx if j==0 else 0)
				influence.append(1. if j==0 else 0.)
			if i>0 and layer>0:
				var prev=first+(layer-1)*(seg+1)+i-1
				indices.append_array(PackedInt32Array([prev,prev+1,prev+seg+1,prev+1,prev+seg+2,prev+seg+1]))
