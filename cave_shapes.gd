extends RefCounted
# Accumulate colored triangles into a single static mesh for each prop or
# moving part. Repeated crystals and plants don't need individual nodes.
var points=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var ids=PackedInt32Array()
var lite=false

func _init(mobile=false):
	lite=mobile

func _point(v,n,c):
	points.append(v)
	normals.append(n)
	colors.append(c)

func _tri(i,j,k):
	ids.append(i)
	ids.append(j)
	ids.append(k)

func plane(a,b,c,d,tone):
	var n=(c-a).cross(b-a).normalized()
	var i=points.size()
	for v in [a,b,c,d]:_point(v,n,tone)
	_tri(i,i+1,i+2)
	_tri(i+2,i+3,i)

func block(p,sz,col,basis=Basis.IDENTITY):
	var x=basis.x*sz.x*.5
	var y=basis.y*sz.y*.5
	var z=basis.z*sz.z*.5
	var c=Color(col)
	plane(p-x+y-z,p+x+y-z,p+x+y+z,p-x+y+z,c.lightened(.07))
	plane(p+x-y-z,p-x-y-z,p-x-y+z,p+x-y+z,c.darkened(.2))
	plane(p-x-y+z,p-x+y+z,p+x+y+z,p+x-y+z,c)
	plane(p+x-y-z,p+x+y-z,p-x+y-z,p-x-y-z,c)
	plane(p+x-y+z,p+x+y+z,p+x+y-z,p+x-y-z,c)
	plane(p-x-y-z,p-x+y-z,p-x+y+z,p-x-y+z,c)

func beam(a,b,width,depth,col):
	var axis=b-a
	var z=axis.normalized()
	var x=(Vector3.BACK if absf(z.z)<.85 else Vector3.UP).cross(z).normalized()
	block((a+b)*.5,Vector3(width,depth,axis.length()),col,Basis(x,z.cross(x),z))

func tube(a,b,r,c,taper=1.,steps=8):
	var z=(b-a).normalized()
	var x=(Vector3.UP if absf(z.y)<.9 else Vector3.BACK).cross(z).normalized()
	var y=z.cross(x)
	var tone=Color(c)
	var u=points.size()
	_point(a,-z,tone.darkened(.08))
	_point(b,z,tone.lightened(.11))
	for i in steps:
		var angle=TAU*i/steps
		var n=x*cos(angle)+y*sin(angle)
		_point(a+n*r,n,tone.darkened(.09))
		_point(b+n*r*taper,n,tone)
	for i in steps:
		var l=u+2+i*2
		var j=u+2+((i+1)%steps)*2
		_tri(l,l+1,j)
		if taper>0.:
			_tri(j,l+1,j+1)
			_tri(u+1,j+1,l+1)
		_tri(u,l,j)

func pod(p,dim,col,rot=Vector3.ZERO,n=10):
	if lite:n=maxi(6,n-2)
	var m=Basis.from_euler(rot)
	var c=Color(col)
	var rings=maxi(4,int(n*.58))
	var start=points.size()
	for row in rings+1:
		var angle=row*PI/rings
		var y=-cos(angle)
		var radius=sin(angle)
		var tone=c.darkened(.15*(1.-float(row)/rings))
		for j in n:
			var u=j*TAU/n
			var norm=Vector3(radius*sin(u),y,radius*cos(u))
			_point(p+m*(dim*norm),m*(norm/dim).normalized(),tone)
			if row>0:
				var l=start+(row-1)*n+j
				var k=start+(row-1)*n+((j+1)%n)
				if row>1:_tri(l,l+n,k)
				if row<rings:_tri(k,l+n,k+n)

func shard(p,r,h,col,lean=Vector2.ZERO,n=6,phase=0.):
	var c=Color(col)
	var top=p+Vector3(lean.x,h,lean.y)
	var mid=p+Vector3(lean.x*.75,h*.74,lean.y*.75)
	for i in n:
		var a=i*TAU/n+phase
		var b=(i+1)*TAU/n+phase
		var v=Vector3(sin(a),0,cos(a))*r
		var w=Vector3(sin(b),0,cos(b))*r
		var tone=c.lerp(Color.WHITE,.22*float((i+1)%3)/2.)
		var norm=(v+w).normalized()
		var k=points.size()
		_point(p+v,norm,tone.darkened(.44))
		_point(mid+v*.8,norm,tone.lightened(.09))
		_point(mid+w*.8,norm,tone)
		_point(p+w,norm,tone.darkened(.4))
		_tri(k,k+1,k+2)
		_tri(k+2,k+3,k)
		k=points.size()
		norm=(norm+Vector3.UP).normalized()
		_point(mid+v*.8,norm,tone.lightened(.23))
		_point(top,norm,tone.lightened(.82))
		_point(mid+w*.8,norm,tone.lightened(.39))
		_tri(k,k+1,k+2)

func crag(p,w,h,d,col,phase=0.,n=6):
	var c=Color(col)
	var base=points.size()
	for i in n:
		var a=TAU*i/n+phase
		var b=TAU*(i+1)/n+phase
		var x=Vector3(sin(a)*w,0,cos(a)*d)
		var z=Vector3(sin(b)*w,0,cos(b)*d)
		var y=Vector3.UP*h
		var u=p+x*.92+y*(.52+.13*sin(a))
		var v=p+z*.92+y*(.52+.13*sin(b))
		var l=p+x*.55+y*(.91+.091*sin(a))
		var m=p+z*.55+y*(.91+.091*sin(b))
		plane(p+x,u,v,p+z,c.darkened(.2+.1*(i%2)))
		plane(u,l,m,v,c.lightened(.04*(i%3)))
		var k=points.size()
		var norm=Vector3.UP
		_point(l,norm,c.lightened(.115))
		_point(p+y*.96,norm,c.lightened(.115))
		_point(m,norm,c.lightened(.115))
		_tri(k,k+1,k+2)
	return base

func bake(parent,mat,shadow=true):
	if points.is_empty():return null
	var mesh=ArrayMesh.new()
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=points
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_COLOR]=colors
	a[Mesh.ARRAY_INDEX]=ids
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	mesh.surface_set_material(0,mat)
	var instance=MeshInstance3D.new()
	instance.mesh=mesh
	if not shadow:instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance
