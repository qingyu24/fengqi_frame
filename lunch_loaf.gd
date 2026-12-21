extends Node3D
# A native mesh for the street baker. Parallel sections make the seam exact at
# any angle. The baker and the puzzle use the same unit disc in the XZ plane.
const Model=preload("res://hearth_prop.gd")
const Crust=preload("res://lunch_loaf.gdshader")
const UP=Vector3.UP
var left:Node3D
var right:Node3D
var _compact=false
var _bits=[]
var _garnish_mesh
var _flavour="plain"
var _skin=ShaderMaterial.new()
var _glaze=StandardMaterial3D.new()

func _init():
	_skin.shader=Crust
	_glaze.vertex_color_use_as_albedo=true
	_glaze.vertex_color_is_srgb=true
	_glaze.roughness=.4
	_glaze.metallic_specular=.34

func _clear():
	for part in [left,right]:
		if is_instance_valid(part):part.free()
	left=null
	right=null

func bake(flavour:String,bits:Array,lite:bool):
	_clear()
	_flavour=flavour
	_bits=bits.duplicate()
	_compact=lite
	# Build a single garnish template, then stamp its vertices in a batch.
	# Cutting the loaf reuses this template with the original orientations.
	_garnish_mesh=Model.new(lite)
	if not bits.is_empty():_garnish(_garnish_mesh)
	left=_piece(Vector2.RIGHT,0.,0)

func split(normal:Vector2,offset:float):
	if normal.is_zero_approx():return
	_clear()
	normal=normal.normalized()
	offset=clampf(offset,-.72,.72)
	left=_piece(normal,offset,-1)
	right=_piece(normal,offset,1)

func _height(p:Vector2,q:float)->float:
	var middle=.178+.016*sin(5.*p.x+3.*p.y)+.008*cos(8.*p.y)
	if q<0.:return middle*pow(maxf(0.,1.+q*1.644),1.49)
	var rise=.371*q
	var v=.905*p.y-.425*p.x
	var cut=.905*p.x+.425*p.y+.204*v*v
	var d=absf(fposmod(cut+.232,.464)-.232)
	var score=(.026*smoothstep(.02,.086,d)-.029*(1.-smoothstep(.012,.085,d)))*(1.-smoothstep(.078,.165,d))
	var wave=.006*sin(11.*p.x-7.*p.y)+.004*cos(17.*p.y+3.*p.x)
	return middle+rise+(score+wave)*smoothstep(.33,.71,q)

func _piece(n:Vector2,d:float,side:int)->Node3D:
	var holder=Node3D.new()
	add_child(holder)
	var g=Model.new(_compact)
	var toppings=PackedVector2Array()
	var rotations=[]
	for i in _bits.size():
		var p:Vector2=_bits[i]
		if side<0 and p.dot(n)>d:continue
		if side>0 and p.dot(n)<=d:continue
		toppings.append(p)
		rotations.append(.86*sin(2.34*i+.42) if _flavour=="berry" else i*2.171+.34)
	var t=Vector2(-n.y,n.x)
	var u0=-PI*.5 if side<=0 else asin(d)
	var u1=PI*.5 if side>=0 else asin(d)
	var cols=ceili((u1-u0)/PI*(26 if _compact else 47))
	var top=24 if _compact else 44
	var m=top+top/2
	for j in cols+1:
		var u=lerpf(u0,u1,float(j)/cols)
		var across=cos(u)
		for k in m:
			var a=PI*(float(k)/top-.5) if k<top else PI*(float(k-top)/(m-top)+.5)
			var p=n*sin(u)+t*(across*sin(a))
			var q=cos(a)*across
			var dir=.371 if k<=top else .414*maxf(0.,1.+q*1.644)
			var normal=Vector3(p.x*dir,q,p.y*dir).normalized()
			var ao=1.
			if q>.31:
				var closest=.04
				for v in toppings:closest=minf(closest,p.distance_squared_to(v))
				ao=.71+.29*smoothstep(.003,.028,closest)
			g._point(Vector3(p.x,_height(p,q),p.y),normal,Color(1.,ao,0.))
			if j>0:
				var i=(j-1)*m+k
				var l=(j-1)*m+(k+1)%m
				if j>1 or side==1:g._tri(i,i+m,l)
				if j<cols or side==-1:g._tri(l,i+m,l+m)
	if side!=0:_cap(g,n,t,side,cols,top,m)
	g.bake(holder,_skin)
	var fruit=Model.new(_compact)
	var stamp=_garnish_mesh
	for i in toppings.size():
		var p=toppings[i]
		var start=fruit.points.size()
		var rise=sqrt(maxf(0.,1.-p.length_squared()))
		var position_on_crust=Vector3(p.x,lerpf(_height(p,rise),.178+.371*rise,.67),p.y)
		var normal=Vector3(p.x*.371,rise,p.y*.371).normalized()
		var basis_on_crust=Basis(Quaternion(UP,normal))*Basis(UP,rotations[i])
		for j in stamp.points.size():
			var local=basis_on_crust*stamp.points[j]
			# Keep all the ingredient, including stems, within the blade clearance.
			var r=local.x*local.x+local.z*local.z
			if r>.018225:
				var k=.135/sqrt(r)
				local.x*=k
				local.z*=k
			fruit._point(position_on_crust+local,basis_on_crust*stamp.normals[j],stamp.colors[j])
		for k in stamp.ids:fruit.ids.append(start+k)
	fruit.bake(holder,_glaze)
	return holder

# A scored surface is not necessarily convex. Join its upper and lower
# contours with a centre strip instead of fanning over sharp notches. This
# preserves every border edge, including the less detailed bottom crust.
func _cap(g,n:Vector2,t:Vector2,side:int,cols:int,top:int,m:int):
	var normal=Vector3(n.x,0,n.y)*(-side)
	var start=cols*m if side<0 else 0
	var rim=g.points.size()
	for k in m:
		var v:Vector3=g.points[start+k]
		g._point(v,normal,Color(0,0,.5+.5*Vector2(v.x,v.z).dot(t)))
	var middle=g.points.size()
	for k in top+1:
		var v:Vector3=g.points[start+k]
		var low:Vector3=g.points[start+posmod(m-k/2,m)]
		if k%2==1:low=low.lerp(g.points[start+m-k/2-1],.5)
		var gap=v.y-low.y
		v.y-=gap*.5
		g._point(v,normal,Color(0,clampf(gap*1.67,0.,1.),.5+.5*Vector2(v.x,v.z).dot(t)))
	for k in top:
		var hi=rim+k
		var mid=middle+k
		if k>0:_winding(g,side,hi,mid,hi+1)
		if k+1<top:_winding(g,side,hi+1,mid,mid+1)
		if k%2==0:
			var b0=rim+posmod(m-k/2,m)
			var b1=rim+m-k/2-1
			if k>0:_winding(g,side,mid,b0,mid+1)
			_winding(g,side,mid+1,b0,b1)
			if k+2<top:_winding(g,side,mid+1,b1,mid+2)

func _winding(g,side:int,a:int,b:int,c:int):
	if side<0:g._tri(a,b,c)
	else:g._tri(a,c,b)

func _rad(a:float,r:float,h:float)->Vector3:
	return Vector3(sin(a)*r,h,cos(a)*r)

# A small folded leaf with a pointed tip and a raised midrib.
func _leaf(g,root:Vector3,tip:Vector3,width:float,hue:String):
	var dir=tip-root
	var x=UP.cross(dir).normalized()
	var c=Color(hue)
	var count=4 if _compact else 6
	var first=g.points.size()
	for j in count+1:
		var k=float(j)/count
		var part=sin(PI*k)
		var width_at=width*part*(1.36-.79*k)
		var c0=root+dir*k+UP*part*width*.27
		for side in [-1.,0.,1.]:
			var h=.26 if side==0. else -.07
			var color=c.lightened(.16 if side==0. else .0) if side>=0. else c.darkened(.21)
			var n=(UP+x*side*.41-dir*(dir.y/dir.length_squared())).normalized()
			g._point(c0+x*side*width_at+UP*h*width_at,n,color)
		if j>0:
			for side in 2:
				var a=first+3*(j-1)+side
				if j>1:g._tri(a,a+1,a+3)
				if j<count:g._tri(a+3,a+1,a+4)
	if not _compact:g.tube(root.lerp(tip,.21)+UP*width*.28,root.lerp(tip,.57)+UP*width*.51,width*.068,"c1d959",.47,5)

# A bead smaller than two pixels at phone scale needs only eight faces.
func _pip(g,at:Vector3,size:Vector3,tone:String,angles:Vector3):
	if not _compact:
		g.pod(at,size,tone,angles,6)
		return
	var b=Basis.from_euler(angles)
	var i=g.points.size()
	for d in [Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT]:
		g._point(at+b*(size*d),b*d,Color(tone))
	for j in 4:
		var l=i+2+j
		var r=i+2+(j+1)%4
		g._tri(i,r,l)
		g._tri(i+1,l,r)

func _berry(g):
	# Broad shoulders taper to the front. A few seeds sit proud of the glaze.
	var n=10 if _compact else 14
	g.pod(Vector3(0.,-.013,0.),Vector3(.086,.033,.096),"ba2723",Vector3.ZERO,7)
	var rings=[
		[-.112,.026,.062,"b11134"],[-.091,.079,.064,"ca112e"],
		[-.048,.107,.065,"ed1737"],[.016,.104,.061,"ee1e35"],
		[.084,.063,.051,"f0313c"],[.132,.019,.033,"f95048"],
		[.136,.0,.03,"f9343a"]]
	var first=g.points.size()
	for j in rings.size():
		var row=rings[j]
		var pre=rings[maxi(j-1,0)]
		var post=rings[mini(j+1,rings.size()-1)]
		for k in n:
			var a=TAU*k/n
			var x=sin(a)
			var y=cos(a)
			var pos=Vector3(row[1]*x,row[2]+row[1]*y*.78,row[0])
			var normal=Vector3(x,y*1.26,(pre[1]-post[1])/(post[0]-pre[0])).normalized()
			g._point(pos,normal,Color(row[3]).darkened(maxf(0.,.23-.27*y)))
			if j>0:
				var i=first+(j-1)*n+k
				var m=first+(j-1)*n+(k+1)%n
				g._tri(i,m,i+n)
				g._tri(m,m+n,i+n)
	for j in range(2,5):
		var row=rings[j]
		var cnt=4 if j==3 else 3
		for k in cnt:
			var a=(k-(cnt-1)*.5)*.77
			var u=Vector3(sin(a)*row[1],row[2]+cos(a)*row[1]*.78,row[0])
			_pip(g,u,Vector3(.008,.007,.013),"ffe6a4",Vector3(.24*j-.51,0,-a))
	var cap=Vector3(0,.158,-.067)
	for k in 5:
		var tip=Vector3(.101*sin(k*TAU/5.),.136-.029*absf(sin(k*TAU/5.)),.079*cos(k*TAU/5.)-.058)
		_leaf(g,cap,tip,.029,"72b82d" if k%2 else "418c22")
	g.tube(cap,cap+Vector3(-.008,.029,-.019),.012,"639929",.77,6)

func _garnish(g):
	match _flavour:
		"berry":_berry(g)
		"tomato":
			g.wheel(Vector3.ZERO,[[.094,-.025,"c12114"],[.127,.013,"e52718"],[.13,.041,"fb2f20"],[.125,.063,"fa5541"],[.104,.068,"ff6544"],[.096,.065,"ef301a"],[.069,.059,"ec3720"],[.048,.069,"ff8a60"],[0,.071,"fff3b4"]],24)
			for k in 4:
				var a=k*PI*.5
				_pip(g,_rad(a,.067,.064),Vector3(.018,.006,.053),"ff9864",Vector3(0,a,0))
				for f in [.52,1.04]:_pip(g,_rad(a+f,.078,.065),Vector3(.007,.006,.015),"ffda65",Vector3(0,a+f,0))
		"orange":
			g.wheel(Vector3.ZERO,[[.114,-.017,"ee6611"],[.14,.026,"f9780b"],[.134,.061,"ffa309"],[.118,.065,"fff7d2"],[.104,.065,"fff2be"],[.101,.065,"ffbd19"],[0,.07,"ff9823"]],24)
			for k in 8:
				var a=k*TAU/8.
				if _compact:
					var side=_rad(a+PI*.5,.0036,0.)
					var end=_rad(a,.109,.067)
					g.plane(UP*.071-side,UP*.071+side,end+side,end-side,Color("fff7da"))
				else:g.tube(UP*.069,_rad(a,.109,.065),.005,"fff7da",.51,5)
				var z=a+TAU/16.
				_pip(g,_rad(z,.062,.068),Vector3(.018,.004,.041),"ff831a" if k%2==0 else "ff9612",Vector3(0,z,0))
				if k%2==0:_pip(g,_rad(z,.068,.072),Vector3(.006,.003,.024),"ffc351",Vector3(0,z,0))
			g.pod(UP*.066,Vector3(.017,.008,.017),"fffad2",Vector3.ZERO,8)
		"herb":
			g.pod(UP*.013,Vector3(.103,.035,.102),"ffe8a9",Vector3.ZERO,9)
			for k in 3:
				var a=k*TAU/3.
				var tip=_rad(a,.141,.069+.017*k)
				var base=UP*.052
				_leaf(g,base,tip,.057,["347a24","629716","6ba62e"][k])
				if not _compact:g.tube(base+UP*.007,tip.lerp(base,.24)+UP*.02,.0042,"d0e466",.56,5)
			g.pod(UP*.066,Vector3(.022,.017,.022),"304a15",Vector3.ZERO,7)
		_:
			_almond(g)

func _almond(g):
	var rows=[[-.131,0.],[-.103,.044],[-.063,.067],[-.01,.075],[.047,.065],[.096,.039],[.137,0.]]
	var sections=9 if _compact else 13
	var first=g.points.size()
	for j in rows.size():
		var row=rows[j]
		var pre=rows[maxi(j-1,0)]
		var post=rows[mini(j+1,rows.size()-1)]
		for i in sections:
			var a=TAU*i/sections
			var x=sin(a)
			var y=cos(a)
			var h=.031+.748*row[1]*y
			var pos=Vector3(x*row[1]-.009*j/6.,h,row[0])
			var n=Vector3(x,y*1.37,(pre[1]-post[1])/(post[0]-pre[0])).normalized()
			var shade=Color("a34a1d") if y<.16 else Color("ffcf80")
			if i==0:shade=Color("d37428")
			g._point(pos,n,shade)
			if j>0:
				var l=first+(j-1)*sections+i
				var r=first+(j-1)*sections+(i+1)%sections
				if j>1:g._tri(l,r,l+sections)
				if j<rows.size()-1:g._tri(r,r+sections,l+sections)
	for i in [-1.,1.]:
		g.tube(Vector3(i*.026,.078,-.043),Vector3(i*.014,.066,.069),.003,"de8d3f",.46,5)
