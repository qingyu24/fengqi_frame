extends Node3D
# Reusable rounded primitives and material palette. One GPU draw per
# mesh/material pair in a static batch, even when plants have many leaves.
var compact=OS.has_feature("web") or OS.has_feature("mobile")
var mats={}
var meshes={}
var shader=preload("res://land.gdshader")
func group(p,pos=Vector3.ZERO):
	var a=Node3D.new()
	p.add_child(a)
	a.position=pos
	return a

func material(col):
	if mats.has(col):return mats[col]
	var mat
	var flags=col.left(1)
	if flags in ["@","#","~","%","!","^"]:
		mat=ShaderMaterial.new()
		mat.shader=shader
		mat.set_shader_parameter("base",Color(col.substr(1)))
		mat.set_shader_parameter("kind",float(["#","@","~","%","!","^"].find(flags)))
	else:
		mat=StandardMaterial3D.new()
		mat.albedo_color=Color(col.trim_prefix("*"))
		mat.roughness=.86
		mat.metallic_specular=.22
		if flags=="*":
			mat.emission_enabled=true
			mat.emission=mat.albedo_color
			mat.emission_energy_multiplier=1.42
	mats[col]=mat
	return mat

func rounded():
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps=[-.5,-.4,.4,.5] if compact else [-.5,-.467,-.4,.4,.467,.5]
	for axis in [Vector3.UP,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.DOWN,Vector3.FORWARD]:
		var u=Vector3.RIGHT if abs(axis.y)>.8 else Vector3.UP
		var w=axis.cross(u)
		for i in steps.size()-1:
			for j in steps.size()-1:
				for offset in [Vector2i(0,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)]:
					var p=axis*.5+u*steps[i+offset.x]+w*steps[j+offset.y]
					var q=p.clamp(-Vector3.ONE*.4,Vector3.ONE*.4)
					var n=(p-q).normalized()
					tool.set_normal(n)
					tool.add_vertex(q+n*.1)
	tool.index()
	return tool.commit()

func primitive(n,r):
	var key=str(n)+":"+str(r)
	if meshes.has(key):return meshes[key]
	var m
	if n==-2:
		m=rounded()
	elif n==0:
		m=BoxMesh.new()
	elif n<0:
		m=SphereMesh.new()
		m.radial_segments=(10 if compact else 16) if n==-1 else (6 if compact else 9)
		m.rings=(5 if compact else 9) if n==-1 else (3 if compact else 5)
	else:
		m=CylinderMesh.new()
		m.rings=0
		m.radial_segments=mini(12,n) if compact else n
		m.top_radius=.5*r
		m.bottom_radius=.5
		m.height=1
	meshes[key]=m
	return m

func shape(p,pos,size,col,n=-2,ratio=1.0):
	var a=MeshInstance3D.new()
	a.mesh=primitive(n,ratio)
	a.material_override=material(col)
	p.add_child(a)
	a.position=pos
	a.scale=size
	return a

func ball(p,x,y,z,w,h,d,c):
	return shape(p,Vector3(x,y,z),Vector3(w,h,d),c,-1)

func box(p,x,y,z,w,h,d,c):
	return shape(p,Vector3(x,y,z),Vector3(w,h,d),c)

func tube(p,x,y,z,w,h,c,r=1.0):
	return shape(p,Vector3(x,y,z),Vector3(w,h,w),c,24,r)

func rod(p,start,end,w,c,ratio=1.0):
	var axis=end-start
	var a=shape(p,(start+end)*.5,Vector3(w,axis.length(),w),c,10,ratio)
	a.quaternion=Quaternion(Vector3.UP,axis.normalized())
	return a

func collect(node,xf,batches):
	for ch in node.get_children():
		var t=xf*ch.transform
		if ch is MeshInstance3D:
			var k=[ch.mesh,ch.material_override]
			if not batches.has(k):batches[k]=[]
			batches[k].append(t)
		else:
			collect(ch,t,batches)

func batch(root):
	var batches={}
	collect(root,Transform3D.IDENTITY,batches)
	for ch in root.get_children():ch.free()
	for k in batches:
		var a=MultiMeshInstance3D.new()
		root.add_child(a)
		a.multimesh=MultiMesh.new()
		a.multimesh.mesh=k[0]
		a.material_override=k[1]
		a.multimesh.transform_format=MultiMesh.TRANSFORM_3D
		a.multimesh.instance_count=batches[k].size()
		for i in batches[k].size():
			a.multimesh.set_instance_transform(i,batches[k][i])
