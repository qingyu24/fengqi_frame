extends RefCounted

# World coordinates are X east, Z south. The shoreline distance is shared
# by the terrain generator and the walking grid. Existing village floors
# and the primary route graph are still managed by bay.gd.
const WATER=preload("res://travel_land.gdshader")
const SOIL=preload("res://bay_meadow.gdshader")
const LEVEL=.05
const HALF=1.535
const RAIL=1.456
const OAK="!854527"
const BEAM="!69361f"
const CEDAR="!a45c2e"
const PLANKS=["!cc8748","!bf713b","!d89150","!b86e39"]
const ROPE="dca55b"
const BRASS="e79c3b"
const LAMP="*ffb649"
const WAKE="8bdacd"
const SIGNS=[Vector2(12.03,-3.291),Vector2(31.882,.774),Vector2(40.13,.771),Vector2(35.85,-25.96),Vector2(12.046,26.131),Vector2(36.191,26.111),Vector2(-2.272,11.862),Vector2(-11.816,10.821),Vector2(-11.927,25.619)]
const GROVES=[
	Vector2(-11.6,-24.6),Vector2(-9.92,-19.7),Vector2(-8.43,-12.5),Vector2(-6.13,-9.73),Vector2(4.14,-10.411),Vector2(9.18,-16.57),Vector2(15.7,-19.373),
	Vector2(9.61,-26.912),Vector2(12.122,-9.973),Vector2(16.42,-12.116),Vector2(20.60,-10.67),Vector2(28.25,-19.48),Vector2(30.19,-11.117),
	Vector2(37.91,-25.9),Vector2(43.71,-22.47),Vector2(47.822,-17.594),Vector2(52.18,-25.187),Vector2(39.382,-13.599),Vector2(53.674,-12.881),Vector2(57.703,-5.578),
	Vector2(-11.19,-3.443),Vector2(-10.421,6.358),Vector2(-6.674,15.381),Vector2(-1.212,14.113),Vector2(3.478,10.211),Vector2(9.67,14.117),Vector2(10.28,18.999),Vector2(8.371,26.856),
	Vector2(17.915,6.884),Vector2(19.111,12.42),Vector2(24.71,7.703),Vector2(31.37,10.03),Vector2(34.139,5.183),Vector2(34.927,17.541),
	Vector2(41.779,6.931),Vector2(46.284,8.19),Vector2(55.10,7.73),Vector2(56.657,22.021),Vector2(35.001,27.218)]
static var _blocked={}
static var _trees=[]
var _g
var _root
var _rnd=RandomNumberGenerator.new()
var _ink=StandardMaterial3D.new()
var _mesh={}
var _st:SurfaceTool

# Negative values are submerged. The floating market and the sluice each
# occupy an inlet, with a low saddle of grass between them. The little brook
# passes through the farm's east gate and has a single narrow crossing.
static func _shore(p:Vector2)->float:
	var x=p.x
	var z=p.y
	var d=minf(x+14.04+.722*sin(z*.43),59.36-x+1.09*cos(z*.33))
	# A soft radius keeps the headlands round, especially in the atlas.
	var corner=clampf((absf(z)-20.)*.14,0.,1.)
	if x>56.35 and z>20.8:return -.45
	d-=corner*corner*(1.66 if x<-.5 else 3.94)
	d=minf(d,z+26.853+.173*sin(x*1.31)+.226*cos(x*.394)+3.36*smoothstep(32.,45.,x))
	d=minf(d,29.077-z+.378*sin(x*.421)+.311*cos(x*.677))
	if z>9.:
		if x>14. and x<36.:
			var lake=Vector2(x-24.986,(z-18.373)*1.842).length()-8.361
			d=minf(d,lake+.36*cos(x*1.33)+.32*sin(z*.97))
		elif x>38.:
			var sluice=Vector2(minf(0.,x-49.521),(z-16.728)*1.818).length()-9.248
			d=minf(d,sluice+.36*sin(x*.731+z*.418))
	elif x>5. and x<13. and z> -8. and z<10.:
		var center=8.71+.361*sin(z*.841)+.211*cos(z*.49)
		d=minf(d,Vector2(x-center,z-clampf(z,-4.732,6.18)).length()-1.431-.129*cos(z*1.133))
	elif z< -8.:
		if x>16. and x<31.:
			d=minf(d,Vector2(x-23.12,(z+14.473)*1.691).length()-4.737+.27*sin(x*1.646))
		elif absf(x)<9. and z< -11.:
			d=minf(d,Vector2(absf(x)-5.181,(z+16.743)*1.231).length()-2.777+.211*cos(x*2.))
	return d

static func _route(p:Vector2)->float:
	var x=p.x
	var z=p.y
	var d=minf(absf(z+1.25)+maxf(5.-x,maxf(x-48.,0.)),absf(z-24.)+maxf(-9.8-x,maxf(x-48.,0.)))
	d=minf(d,absf(z+24.)+maxf(-x,maxf(0.,x-33.8)))
	d=minf(d,minf(absf(x-14.2),absf(x-38.2))+maxf(0.,absf(z-11.375)-12.625))
	d=minf(d,absf(x-33.8)+maxf(0.,absf(z+12.625)-11.375))
	d=minf(d,absf(x)+maxf(0.,absf(z+12.645)-11.355))
	d=minf(d,absf(x+4.32)+maxf(0.,absf(z-8.425)-3.575))
	d=minf(d,absf(x+9.8)+maxf(0.,absf(z-18.)-6.))
	d=minf(d,absf(z-12.)+maxf(0.,absf(x+7.06)-2.74))
	# Narrow footpaths weave between the broad post roads.
	if z>3.8 and z<16.9:
		d=minf(d,absf(z-10.851-1.723*sin(x*.286))+.863+maxf(-4.32-x,maxf(0.,x-38.2)))
	if z< -8.65 and z> -22.:
		d=minf(d,absf(z+19.183-1.22*cos(x*.361))+.798+maxf(-x,maxf(0.,x-51.81)))
	return d

static func _district(p:Vector2)->bool:
	var x=p.x
	var z=p.y
	if x>=-8.6 and x<=7.1 and z>=-7.3 and z<=8.:return true
	if z>=-8.75 and z<=4. and (absf(x-24.)<=8.35 or absf(x-48.)<=8.35):return true
	if z>=-27.15 and z<=-18.75 and (absf(x)<=8.35 or absf(x-24.)<=8.35):return true
	if absf(x)<=8.35 and z>=16.5 and z<=29.25:return true
	if absf(x-24.)<=8.35 and z>=19.6 and z<=30.:return true
	if absf(x-48.)<=8.35 and z>=20.85 and z<=29.25:return true
	return false

static func _reserve(p:Vector2,radius:float):
	var cell=Vector2i((p/3.).floor())
	for i in range(-1,2):
		for j in range(-1,2):
			var k=cell+Vector2i(i,j)
			if not _blocked.has(k):_blocked[k]=[]
			_blocked[k].append(Vector3(p.x,p.y,radius*radius))

static func _plan():
	if not _blocked.is_empty():return
	var rng=RandomNumberGenerator.new()
	rng.seed=40471
	for s in SIGNS:_reserve(s,.634)
	for c in GROVES:
		for j in 5:
			var p=c+Vector2.from_angle(j*2.4+c.x)*sqrt(float(j))*1.211
			if _district(p) or _route(p)<2.293 or _shore(p)<.56:continue
			var r=rng.randf_range(.637,1.199)
			_trees.append(Vector3(p.x,p.y,r))
			_reserve(p,.422+.118*r)

static func open_ground(p:Vector2)->bool:
	if _district(p) or _shore(p)<.775:return false
	if _blocked.is_empty():_plan()
	var cell=Vector2i((p/3.).floor())
	if _blocked.has(cell):
		for obj in _blocked[cell]:
			if p.distance_squared_to(Vector2(obj.x,obj.y))<obj.z:return false
	return true

static func ground_height(p:Vector2)->float:
	if p.x>35.9 and p.y< -9.:
		var ridge=Vector2(p.x-47.3,(p.y+18.8)*1.233).length()
		return LEVEL+1.33*(1.-smoothstep(1.42,10.47,ridge))
	if p.y>=-6.418 or p.y<=-18.8 or absf(p.x)>4.7:return LEVEL
	var hill=clampf((p.y+18.8)/11.4,0.,1.)*smoothstep(6.418,7.244,-p.y)
	return LEVEL+1.04*hill*(1.-smoothstep(1.55,4.7,absf(p.x)))

func build(g):
	_g=g
	_plan()
	_rnd.seed=81976
	_root=g.group(g)
	_root.name="BayCountryside"
	_ink.vertex_color_use_as_albedo=true
	_ink.vertex_color_is_srgb=true
	_ink.roughness=.85
	_ink.metallic_specular=.195
	_sea()
	_terrain()
	_prefabs()
	_east_bridge()
	_woodland()
	_tracks()
	_verge()
	_g.batch(_root)
	for node in _root.get_children():
		if node.material_override==g.mats["bay_groves"] and node.multimesh.mesh.get_aabb().size.y>1.32:
			node.add_to_group("bay_trees")
		if node.material_override==_g.material(WAKE) or node.material_override==_g.material(LAMP) or node.material_override==g.mats["bay_meadow"]:
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_g=null
	return _root

func _terrain():
	var mat=ShaderMaterial.new()
	mat.shader=SOIL
	_g.mats["bay_meadow"]=mat
	var vertices=PackedVector3Array()
	var uv=PackedVector2Array()
	var ids=PackedInt32Array()
	var step=.625 if _g.compact else .5
	var w=ceili(77./step)+1
	var d=ceili(63./step)+1
	for j in d:
		for i in w:
			var p=Vector2(i*step-15.625,j*step-31.25)
			var edge=_shore(p)
			var y=ground_height(p)-.071-.571*(1.-smoothstep(-.648,.673,edge))
			if absf(p.x+4.32)<1.44 and p.y>6.47 and p.y<8.38:y=.011
			vertices.append(Vector3(p.x,y,p.y))
			var route=_route(p)
			uv.append(Vector2(edge,route))
			if i>0 and j>0:
				var k=j*w+i
				ids.append_array(PackedInt32Array([k-w-1,k-w,k,k-w-1,k,k-1]))
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=ids
	var normals=PackedVector3Array()
	normals.resize(vertices.size())
	normals.fill(Vector3.UP)
	for j in range(1,d-1):
		for i in range(1,w-1):
			var k=j*w+i
			normals[k]=Vector3(vertices[k-1].y-vertices[k+1].y,2.*step,vertices[k-w].y-vertices[k+w].y).normalized()
	arrays[Mesh.ARRAY_NORMAL]=normals
	_mesh["land"]=ArrayMesh.new()
	_mesh["land"].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	_part(_root,"land",Vector3.ZERO,mat)

func _sea():
	var sea=_g.shape(_g,Vector3(24,-.56,0),Vector3(218,.56,202),WAKE,0)
	sea.name="BayWater"
	sea.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat=ShaderMaterial.new()
	mat.shader=WATER
	mat.set_shader_parameter("ocean",true)
	sea.material_override=mat

func _start():
	_st=SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)

func _triangle(a,b,c,color):
	_st.set_color(Color(color))
	_st.add_vertex(a)
	_st.add_vertex(b)
	_st.add_vertex(c)

func _face(a,b,c,d,color):
	_triangle(a,b,c,color)
	_triangle(a,c,d,color)

func _finish(key):
	_st.generate_normals()
	_st.index()
	_mesh[key]=_st.commit()
	_st=null

func _part(parent,key,pos,material=null):
	var a=MeshInstance3D.new()
	a.mesh=_mesh[key]
	a.material_override=_ink if material==null else material
	parent.add_child(a)
	a.position=pos
	return a

func _polar(r,y,angle):
	return Vector3(cos(angle)*r,y,sin(angle)*r)

# Short lathes give the ferrules, rope and copper caps a single material.
func _rings(profile,count):
	for j in profile.size()-1:
		var lo=profile[j]
		var hi=profile[j+1]
		for i in count:
			var a=i*TAU/count
			var b=(i+1)*TAU/count
			_face(_polar(lo[1],lo[0],a),_polar(lo[1],lo[0],b),_polar(hi[1],hi[0],b),_polar(hi[1],hi[0],a),lo[2])

func _prefabs():
	# Bevel the long edges only, keeping the planks inexpensive at a distance.
	_start()
	var ring=[Vector2(-.5,-.5),Vector2(.5,-.5),Vector2(.5,.429),Vector2(.468,.5),Vector2(-.468,.5),Vector2(-.5,.429)]
	for i in ring.size():
		var a=ring[i]
		var b=ring[(i+1)%ring.size()]
		_face(Vector3(-.5,a.y,a.x),Vector3(-.5,b.y,b.x),Vector3(.5,b.y,b.x),Vector3(.5,a.y,a.x),"ffffff")
	for s in [-1,1]:
		for i in range(1,ring.size()-1):
			var a=ring[0]
			var b=ring[i] if s>0 else ring[i+1]
			var c=ring[i+1] if s>0 else ring[i]
			_triangle(Vector3(.5*s,a.y,a.x),Vector3(.5*s,b.y,b.x),Vector3(.5*s,c.y,c.x),"ffffff")
	_finish("board")
	# Each board carries a pair of inset copper nails, in a single batch.
	_start()
	for s in [-1,1]:
		var p=Vector3(s*1.029,0,0)
		for j in 6:
			var a=j*TAU/6.
			var b=(j+1)*TAU/6.
			_triangle(p+Vector3.UP*.007,p+_polar(.033,0,a),p+_polar(.033,0,b),"784729")
			if not _g.compact:
				_triangle(p+Vector3.UP*.011,p+_polar(.022,.006,a),p+_polar(.022,.006,b),"e9aa4d")
	_finish("nails")
	_start()
	_rings([[-.407,.116,"71351f"],[-.074,.119,"945028"],[.059,.121,"5e3521"],[.108,.129,"97552b"],[.438,.119,"6c3d2a"],[.484,.131,"deab6b"],[.541,.139,"af783c"],[.566,.128,"e6c078"],[.617,.139,"9a5831"],[.756,.122,"364542"],[.819,.141,"d6a75e"],[.836,.115,"8f562e"],[.844,.001,""]],7 if _g.compact else 10)
	_finish("post")
	_start()
	# Lacquered pedestal and upturned bronze cap. No point lights are needed.
	_rings([[.804,.149,"264743"],[.859,.168,"cb823a"],[.883,.178,"77452a"],[.928,.141,""]],8)
	_rings([[1.351,.134,"4b4131"],[1.409,.224,"d08e3a"],[1.449,.24,"285553"],[1.479,.161,"386860"],[1.579,.068,"edb04c"],[1.611,.077,"b46628"],[1.679,.001,""]],8)
	for j in 4:
		var a=PI*(.25+j*.5)
		var seg=Vector3(-sin(a),0,cos(a))*.017
		var p=_polar(.139,.907,a)
		var q=_polar(.144,1.383,a)
		_face(p-seg,p+seg,q+seg,q-seg,"533824")
		_face(p+seg,p-seg,q-seg,q+seg,"795235")
	_finish("lantern")
func _board(p,center,w,d,color):
	var a=_part(p,"board",center,_g.material(color))
	a.scale=Vector3(w,.17,d)
	return a

func _beam(p,x,y,z,w,h,d,col):
	return _g.shape(p,Vector3(x,y,z),Vector3(w,h,d),col,0)

func _line(p,a,b,diam,color,round_rail=false):
	if round_rail and not _g.compact:return _g.rod(p,a,b,diam,color)
	var axis=b-a
	var rail=_g.shape(p,(a+b)*.5,Vector3(diam,axis.length(),diam),color,5 if round_rail else 0)
	rail.quaternion=Quaternion(Vector3.UP,axis.normalized())
	return rail

func _post(p,where,lamp):
	_part(p,"post",where)
	if where.y>.051:
		_g.shape(p,Vector3(where.x,-.209+where.y*.5,where.z),Vector3(.227,where.y+.173,.227),BEAM,7)
	if lamp:
		_part(p,"lantern",where)
		_g.shape(p,where+Vector3.UP*1.145,Vector3(.282,.453,.282),LAMP,8)

func _guard(p,a,b):
	var mid=(a+b)*.5
	# Two low rails frame the crossing; the curved hawser sits below the cap.
	_line(p,a+.717*Vector3.UP,b+.717*Vector3.UP,.096,OAK)
	_line(p,a+.769*Vector3.UP,b+.769*Vector3.UP,.033,BRASS)
	var count=2 if _g.compact else 4
	var prev=a+.493*Vector3.UP
	for j in count:
		var fraction=(j+1.)/count
		var tip=a.lerp(b,fraction)+Vector3.UP*(.493-sin(fraction*PI)*.174)
		_line(p,prev,tip,.051,ROPE,true)
		prev=tip
	_line(p,a+Vector3.DOWN*.021,b+Vector3.DOWN*.021,.157,BEAM)
	if not _g.compact:
		_line(p,mid+.314*Vector3.UP,mid+.719*Vector3.UP,.039,ROPE,true)

func _east_bridge():
	var p=_g.group(_root,Vector3(6.,LEVEL,-1.25))
	p.rotation.y=PI*.5
	var span=5.32
	var count=14 if _g.compact else 17
	var step=span/count
	_beam(p,0,-.18,span*.5,2.914,.118,span,BEAM)
	for j in count:
		var z=(j+.5)*step
		var shade=PLANKS[(j*3+_rnd.randi_range(0,2))%4]
		_board(p,Vector3(0,-.085,z),2.951+_rnd.randf_range(-.043,.058),step-.008,shade)
		_part(p,"nails",Vector3(0,.002,z))
	for side in [-1,1]:
		_beam(p,side*1.324,-.19,span*.5,.211,.234,span,OAK)
		_beam(p,side*1.431,-.217,span*.5,.028,.056,span,BEAM)
	for j in 4:
		var z=.216+j*(span-.432)/3.
		_beam(p,0,-.227,z,3.177,.158,.163,BEAM)
		for side in [-1,1]:
			var pos=Vector3(side*RAIL,0,z)
			_post(p,pos,j in [0,3])
			if j<3:_guard(p,pos,pos+Vector3.BACK*(span-.432)/3.)

func _crown_vertex(pt,shade):
	_st.set_color(shade)
	_st.add_vertex(pt)

func _canopy(center,size,base,tips,n):
	# One shared colour per ring vertex keeps the seams continuous.
	var deep=Color(base)
	var light=Color(tips)
	var points=[]
	var colors=[]
	var phase=center.x*4.+center.y*2.13
	for row in 3:
		var radius=[.385,.506,.39][row]
		var y=[-.327,.012,.321][row]
		for j in n:
			var a=j*TAU/n+phase
			var v=sin(3.*a+row+phase)
			var r=radius*(.97+.074*v)
			points.append(center+size*_polar(r,y+.034*sin(2.*a+row),a))
			colors.append(deep.lerp(light,clampf([.04,.44,.87][row]+v*.137,0.,1.)))
	for i in n:
		var next=(i+1)%n
		_crown_vertex(center-size*Vector3.UP*.48,deep)
		_crown_vertex(points[next],colors[next])
		_crown_vertex(points[i],colors[i])
		for row in 2:
			var a=row*n+i
			var b=row*n+next
			for index in [a,b,b+n,a,b+n,a+n]:
				_crown_vertex(points[index],colors[index])
		_crown_vertex(points[2*n+i],colors[2*n+i])
		_crown_vertex(points[2*n+next],colors[2*n+next])
		_crown_vertex(center+size*Vector3.UP*.49,light)
		# Paired leaves break the silhouette without more draw calls.
		if i%2==0:
			var outward=_polar(1.,0.,i*TAU/n+phase)
			var tangent=outward.cross(Vector3.UP)
			var foot=points[n+i]-outward*.036
			var up=(outward*.74+Vector3.UP*.67).normalized()
			for side in [-1.,1.]:
				var along=(Vector3.UP*.81+outward*.24+tangent*.68*side).normalized()
				var across=up.cross(along).normalized()*.072
				var mid=foot+along*.159+outward*.05
				var tip=foot+along*(.284+.048*side)+outward*.066
				var tint=light.lerp(Color("dedf69"),.16 if side>0 else .38)
				_triangle(foot,mid+across,tip,tint)
				_triangle(foot,tip,mid-across,tint)

# Alternate long branch tips with recessed notches. The rings share a
# silhouette under wind deformation and stay inside the old camera envelope.
func _fir():
	var count=12 if _g.compact else 18
	var shade=["1c594d","236852","2b7752","397e51"]
	var face=["2c805e","3a945d","50a456","67b056"]
	var sun=["5ca668","71b95d","89c55e","add363"]
	for tier in 4:
		var w=[1.055,.913,.728,.501][tier]
		var y=[1.13,1.79,2.42,3.012][tier]
		var phase=tier*1.71
		var shift=Vector3(.048*sin(phase),0,.051*cos(phase))
		var bottom=Vector3(0,y+.054,0)
		var top=shift+Vector3(.02,y+[1.38,1.19,1.024,.886][tier],-.039)
		var tips=[]
		var shoulders=[]
		for i in count:
			var a=TAU*i/count+phase
			var long_tip=i%2==0
			var reach=(1. if long_tip else .72)+.043*sin(3.*a+.47)
			var h=y+(.0 if long_tip else .172)+.081*sin(2.*a+phase)
			tips.append(shift+_polar(w*reach,h,a))
			shoulders.append(shift+_polar(w*(.656 if long_tip else .516),y+.405+.055*cos(3.*a),a+.083))
		for i in count:
			var j=(i+1)%count
			_triangle(bottom,tips[j],tips[i],shade[tier])
			_triangle(tips[i],tips[j],shoulders[j],face[tier] if i%2 else shade[tier])
			_triangle(tips[i],shoulders[j],shoulders[i],face[tier] if i%2 else sun[tier])
			_triangle(shoulders[i],shoulders[j],top,face[tier] if i%3 else sun[tier])

func _woodland():
	var paint=ShaderMaterial.new()
	paint.shader=SOIL
	paint.set_shader_parameter("grove",true)
	_g.mats["bay_groves"]=paint
	for k in 4:
		_start()
		_rings([[-.222,.284,"6e4225"],[.375,.156,"804325"],[1.538,.132,"974d2c"],[2.135,.045,""]],6)
		var n=5 if _g.compact else 8
		if k==3:_fir()
		else:
			var deep=["39854e","518737","2a7653"][k]
			var light=["7fbc48","a6c543","5cb148"][k]
			for i in 3:
				var t=i*TAU/3+k
				_canopy(Vector3(.582*cos(t),1.733+.167*i,.582*sin(t)),Vector3(1.552,1.532,1.624),deep,light,n)
			_canopy(Vector3(-.066,2.633,.082),Vector3(1.951,1.671,1.944),deep,light,n)
			if not _g.compact:
				for i in 4:
					var t=i*2.4+k
					_canopy(Vector3(.885*sin(t),2.356+.28*sin(2.*t),.885*cos(t)),Vector3(.827,.841,.84),deep,light,5)
		_finish("crown"+str(k))
	for i in _trees.size():
		var spec=_trees[i]
		var p=Vector2(spec.x,spec.y)
		var name="crown"+str(3 if i%5==0 else i%3)
		var a=_part(_root,name,Vector3(p.x,ground_height(p)-.08,p.y),paint)
		a.scale=Vector3.ONE*spec.z
		a.rotation.y=i*2.317

func _tracks():
	var legs=[[10.957,-1.25,39.93,-1.25],[7.84,-24.,33.8,-24.],[-9.8,24.,39.8,24.],[14.2,-1.25,14.2,24.],[38.2,-1.25,38.2,24.],[33.8,-24.,33.8,-1.25],[-4.32,5.291,-4.32,12.],[-9.8,12.,-4.32,12.],[-9.8,12.,-9.8,24.],[0.,-19.539,0.,-7.245]]
	for l in legs:
		var a=Vector2(l[0],l[1])
		var b=Vector2(l[2],l[3])
		var n=ceili(a.distance_to(b)/.673)
		var side=(b-a).normalized().orthogonal()
		for j in n:
			var p=a.lerp(b,j/float(n))+side*(.264*sin(j*.651)+_rnd.randf_range(-.131,.131))
			if _district(p) and not (absf(p.x+4.32)<.71 and p.y>5.33 and p.y<7.971):continue
			if _rnd.randf()>.713:continue
			var y=ground_height(p)-.069
			var slab=_g.shape(_root,Vector3(p.x,y,p.y),Vector3(_rnd.randf_range(.365,.622),.071,_rnd.randf_range(.312,.579)),["#bc9265","#d9b886","#caac84"][j%3],7,.963)
			slab.rotation.y=_rnd.randf_range(-.585,.651)
			if p.y< -7.4 and p.y> -18.8 and absf(p.x)<1.28:slab.rotation=Vector3(-.091,0,0)
			var chip=p+side*_rnd.randf_range(.392,.698)
			_g.shape(_root,Vector3(chip.x,y+.007,chip.y),Vector3(.197,.058,.153),"#d9b886",6)
	for i in SIGNS.size():
		var p=SIGNS[i]
		var node=_g.group(_root,Vector3(p.x,ground_height(p)-.068,p.y))
		node.rotation.y=.281*sin(i*1.437)
		_post(node,Vector3.UP*.836,true)
		_beam(node,0,.46,0,.179,1.17,.179,OAK)
		for s in [-1,1]:
			var x=.349*s
			var y=1.012+s*.196
			var col="#347366" if s>0 else "#b9542e"
			_beam(node,x,y,.119,1.17,.312,.122,col)
			_beam(node,x+s*.558,y,.119,.221,.221,.12,col).rotation.z=PI*.25
			_beam(node,x+s*.056,y,.192,.474,.036,.037,"fff0b9")
			for turn in [-1,1]:
				_beam(node,x+s*.213,y+turn*.057,.194,.173,.042,.038,"fff0b9").rotation.z=-s*turn*.744
		for s in [-1,1]:
			_g.shape(node,Vector3(.203*s,.044,.13*s),Vector3(.414,.364,.485),"#9e997a",-3)

func _tuft(key,color,bloom):
	_start()
	for i in (5 if _g.compact else 7):
		var angle=i*2.4
		var h=.271+.106*sin(i*2.637)
		var root=_polar(.093,.0,angle)
		var mid=_polar(.195,h*.761,angle)
		var tip=_polar(.429,h,angle)
		var flank=_polar(.079,0,angle+1.571)
		_triangle(root,mid+flank,mid-flank,"4b8036")
		_triangle(tip,mid-flank,mid+flank,color)
		if i%2==0 and bloom!="":
			var center=mid+Vector3.UP*.161
			_face(root-Vector3.RIGHT*.013,root+Vector3.RIGHT*.013,center+Vector3.RIGHT*.013,center-Vector3.RIGHT*.013,"6b9032")
			for j in 5:
				var t=j*TAU/5
				var edge=_polar(.107,.041,t)
				var off=_polar(.044,0,t+PI*.5)
				_triangle(center,center+edge-off,center+edge+off,bloom)
			_triangle(center+Vector3(-.034,.026,-.023),center+Vector3(.052,.026,0),center+Vector3(-.026,.027,.032),"ffac25")
	_finish(key)

func _verge():
	_tuft("herbs","85aa3c","")
	_tuft("daisy","8ab944","fff4c7")
	_tuft("sun","88bd4d","ffae39")
	_tuft("pink","7eae42","ff8982")
	var green=_g.mats["bay_groves"]
	for i in (1084 if _g.compact else 2293):
		var p=Vector2(_rnd.randf_range(-13.89,58.99),_rnd.randf_range(-28.93,29.04))
		if _district(p):continue
		var edge=_shore(p)
		var path=_route(p)
		if edge<.426 or path<1.367:continue
		var flower=path<2.789 or i%7==0
		var kind=["sun","daisy","pink"][i%3] if flower else "herbs"
		for j in ((2 if _g.compact else 3) if flower else 1):
			var v=p+Vector2.from_angle(i*2.41+j*1.86)*j*.244
			var o=_part(_root,kind,Vector3(v.x,ground_height(v)-.082,v.y),green)
			o.scale*=.671+_rnd.randf()*.56
			o.rotation.y=i*1.43+j
		if (edge<.914 and i%2==0) or (path>2.28 and i%17==0):
			var scale=.247+_rnd.randf()*.273
			_g.shape(_root,Vector3(p.x,ground_height(p)-.117,p.y),Vector3(scale,.712*scale,scale*.969),"#9e997a",-3)
