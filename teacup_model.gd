extends RefCounted
# The texture is a disposable rendering of the vector recipe. The room uses
# the same profile, wrap seam and painter as the close-up wheel.
const Paint=preload("res://teacup_paint.gd")
const GLAZE=preload("res://teacup_glaze.gdshader")
const PROFILE=[
	[0.,.031],[.252,.031],[.272,.019],[.282,.003],[.291,0.],[.312,0.],
	[.326,.009],[.337,.047],[.361,.069],[.402,.088],[.435,.117],[.458,.161],
	[.47,.229],[.475,.329],[.48,.534],[.485,.729],[.486,.832],[.492,.921],
	[.499,.957],[.497,.978],[.491,.991],[.483,1.],[.466,1.],[.453,.994],
	[.446,.981],[.444,.962],[.443,.919],[.44,.827],[.433,.522],[.426,.31],
	[.42,.238],[.405,.193],[.383,.165],[.343,.145],[.271,.132],[0.,.132]]
const R=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK

static func make(pattern:Dictionary) -> Node3D:
	var paint=Paint.new()
	paint.setup(Paint.clean(pattern),192,true)
	return build(paint,false)

static func radius(y):
	for i in range(7,20):
		var a=PROFILE[i]
		var b=PROFILE[i+1]
		if y<=b[1]:return lerpf(a[0],b[0],clampf((y-a[1])/(b[1]-a[1]),0.,1.))
	return .493

static func _strip(st,k,n):
	for j in n:
		var i=k+j
		for a in [i,i+n+1,i+1,i+1,i+n+1,i+n+2]:st.add_index(a)

static func build(paint,large):
	var root=Node3D.new()
	root.name="HandpaintedCup"
	var n=96 if large else 36
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count=0
	for i in PROFILE.size():
		var row=PROFILE[i]
		var a=PROFILE[maxi(0,i-1)]
		var b=PROFILE[mini(i+1,PROFILE.size()-1)]
		var area=0. if i<=18 else 1. if i<25 else 2.
		for j in n+1:
			var angle=TAU*(j/float(n)-.5)
			var axis=Vector3(sin(angle),0,cos(angle))
			var normal=(axis*(b[1]-a[1])-U*(b[0]-a[0])).normalized()
			st.set_normal(normal)
			st.set_uv(Vector2(j/float(n),1.-row[1]))
			st.set_uv2(Vector2(area,row[1]))
			st.add_vertex(axis*row[0]+U*row[1])
		if i>0:_strip(st,count-n-1,n)
		count+=n+1
	# A continuous hand-pulled C, thicker at both joins.
	var steps=40 if large else 16
	n=18 if large else 9
	for i in steps+1:
		var f=i/float(steps)
		var angle=f*PI
		var p=Vector3(.452+.344*sin(angle),.529+.304*cos(angle)+.047*sin(angle),0)
		var tangent=Vector3(.344*cos(angle),-.304*sin(angle)+.047*cos(angle),0).normalized()
		var v=tangent.cross(Z)
		var r=.069+pow(absf(2.*f-1.),5.)*.041
		for j in n+1:
			var norm=Z*cos(TAU*j/n)+v*sin(TAU*j/n)
			st.set_normal(norm)
			st.set_uv(Vector2(f,j/float(n)))
			st.set_uv2(Vector2(3.,f))
			st.add_vertex(p+norm*r)
		if i>0:_strip(st,count-n-1,n)
		count+=n+1
	var part=MeshInstance3D.new()
	part.mesh=st.commit()
	var material=ShaderMaterial.new()
	material.shader=GLAZE
	part.material_override=material
	root.add_child(part)
	coat(root,paint)
	return root

static func coat(root,paint):
	var material=root.get_child(0).material_override
	material.set_shader_parameter("pattern",paint.texture)
	material.set_shader_parameter("tone",Color(Paint.GLAZES[paint.data.glaze]))
	material.set_shader_parameter("trim",Color(Paint.TRIM[paint.data.glaze]))
