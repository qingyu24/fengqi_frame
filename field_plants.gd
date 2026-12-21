extends RefCounted

# The field redraws one square at a time. Cache a coloured mesh per stage
# so a bed of strawberries costs as many submissions as a pair of sprouts.
var _cache={}
var _finish=StandardMaterial3D.new()
var _breeze=ShaderMaterial.new()
var _small=false
var _vertices=PackedVector3Array()
var _normals=PackedVector3Array()
var _colors=PackedColorArray()
var _indices=PackedInt32Array()
var _pose=Transform3D.IDENTITY

func _init():
	_finish.vertex_color_use_as_albedo=true
	_finish.vertex_color_is_srgb=true
	_finish.roughness=.73
	_finish.metallic_specular=.23
	_breeze.shader=Shader.new()
	_breeze.shader.code="""
shader_type spatial;
void vertex(){
	vec3 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float wind=sin(TIME*1.65+wp.x*1.7+wp.z);
	VERTEX.x+=wind*max(VERTEX.y,0.)*.044;
}
void fragment(){
	ALBEDO=OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	ROUGHNESS=.73;
	SPECULAR=.23;
}
"""

func plant(g,a,v,f):
	_small=g.compact
	var age=int(f[0])
	var kind=f[2] if f.size()>2 else "seed"
	var damp=f[1]
	var turn=sin(v.x*57.4+v.z*24.2)
	var tone="#be8051" if age==-2 else ("#623a30" if damp else "#a25b36")
	g.box(a,0,.017,0,.974,.145,.974,tone)
	var soil="bed"+str(-2 if age==-2 else int(damp))
	if not _cache.has(soil):
		_clods(age!=-2,damp)
		_bake(soil)
	var loam=_put(a,soil)
	loam.rotation.y=PI if turn<0. else 0.
	if damp:
		if not _cache.has("dew"):
			_drop()
			_bake("dew")
		_put(a,"dew").position=Vector3(.35,.138,.34)
	if age<0:return
	var key=kind+str(age)
	if not _cache.has(key):
		match kind:
			"tsd":_tomato(age)
			"bsd":_berry(age)
			"psd":_squash(age)
			_:_carrots(age)
		_bake(key)
	var sprouts=_put(a,key)
	sprouts.material_override=_breeze
	sprouts.position.y=.127
	sprouts.rotation.y=turn*.21
	sprouts.scale=Vector3.ONE*(.96+.038*cos(v.x*36.2+v.z*7.5))

func _put(a,key):
	var n=MeshInstance3D.new()
	n.mesh=_cache[key]
	n.material_override=_finish
	a.add_child(n)
	return n

func _bake(key):
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=_vertices
	arrays[Mesh.ARRAY_NORMAL]=_normals
	arrays[Mesh.ARRAY_COLOR]=_colors
	arrays[Mesh.ARRAY_INDEX]=_indices
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	_cache[key]=mesh
	_vertices=PackedVector3Array()
	_normals=PackedVector3Array()
	_colors=PackedColorArray()
	_indices=PackedInt32Array()
	_pose=Transform3D.IDENTITY

func _tri(a,b,c):
	_indices.append(a)
	_indices.append(b)
	_indices.append(c)

# Each profile gives height, radius, colour. A lobed outline lets a pumpkin
# have genuine grooves without intersecting a stack of separate spheres.
func _form(at:Vector3,rows:Array,steps:int,stretch=Vector3.ONE,tilt=Vector3.ZERO,lobes=0):
	var rotation=tilt if tilt is Basis else Basis.from_euler(tilt)
	var basis=_pose.basis*rotation*Basis.from_scale(stretch)
	var normal_basis=basis.inverse().transposed()
	var p=_pose*at
	var base=_vertices.size()
	for i in rows.size():
		var first=rows[maxi(i-1,0)]
		var last=rows[mini(i+1,rows.size()-1)]
		var c=Color(rows[i][2])
		for j in steps:
			var t=TAU*j/steps
			var u=Vector3(cos(t),0.,sin(t))
			var r=rows[i][1]
			var tint=c
			var out=u
			if lobes:
				var ridge=cos(t*lobes)
				r*=1.+.063*ridge
				tint=tint.darkened((1.-ridge)*.078)
				out+=Vector3(-u.z,0,u.x)*.46*sin(t*lobes)
			_vertices.append(p+basis*(u*r+Vector3.UP*rows[i][0]))
			_normals.append((normal_basis*(out*(last[0]-first[0])-Vector3.UP*(last[1]-first[1]))).normalized())
			_colors.append(tint)
			if i==0:continue
			var k=base+(i-1)*steps+j
			var l=base+(i-1)*steps+(j+1)%steps
			if first[1]>0.:_tri(k,l,k+steps)
			if r>0.:_tri(l,l+steps,k+steps)

func _oval(x,y,z,w,h,d,col,yaw=0.,spin=0.,pitch=0.):
	_form(Vector3(x,y,z),[[-.5,0.,col],[-.255,.43,col],[.136,.48,col],[.396,.302,col],[.5,0.,col]],5 if _small else 8,Vector3(w,h,d),Vector3(pitch,yaw,spin))

func _clods(plowed,damp):
	if plowed:
		var c="693d35" if damp else "a85832"
		for i in [-1,0,1]:
			_form(Vector3(.276*i,.07,.012*i),[[-.5,0.,c],[0.,.5,c],[.316,.408,c],[.492,.244,c],[.515,0.,c]],10,Vector3(.294,.151,.935),Vector3(0,i*.024,0))
		# Flecks of wet clay or dried straw catch the light along the raised rows.
		for j in (4 if _small else 8):
			var x=(j%3-1)*.276+.04*sin(j*11.5)
			var z=.36*cos(1.3+j*4.72)
			_oval(x,.149,z,.042,.014,.104,"966956" if damp else "d78248",.38*sin(j*2.))
	for i in (7 if _small else 11):
		var t=i*9.842+.678
		var tint="54322a" if damp else "904728"
		if i%3==1:tint="936152" if damp else "e6a360"
		_oval(.426*sin(t),.09+(.034 if plowed else 0.),.432*cos(t*2.7),.055+.031*sin(i),.043,.071,tint,t)
	if damp:
		for i in 3:
			_oval(-.276+i*.276,.141,.173*(-1 if i==1 else 1),.052,.011,.108,"946a59")

func _drop():
	_form(Vector3.ZERO,[[-.059,0.,"2485c7"],[-.041,.067,"16a4d5"],[.004,.081,"24cef6"],[.056,.059,"62e2ff"],[.146,0.,"beffff"]],9)
	_oval(-.024,.048,.052,.039,.059,.024,"e6ffff",-.2,-.35)

func _leaf(p:Vector3,angle:float,length:float,width:float,tilt:float,col,vein=false):
	var saved=_pose
	_pose*=Transform3D(Basis(Vector3.UP,angle)*Basis(Vector3.BACK,tilt),p)
	_oval(length*.5,0,0,length,.048+width*.14,width,col)
	if vein:_oval(length*.55,.023+width*.066,0,length*.56,.014,.023,"bfe865")
	_pose=saved

func _carrots(age):
	for s in [-1,1]:
		_pose=Transform3D(Basis(Vector3.UP,s*.29),Vector3(s*.202,0,-s*.116))
		var y=.016
		if age>=2:
			_form(Vector3.ZERO,[[-.062,.108,"c45015"],[.126,.176,"ff6711"],[.211,.198,"ff8f12"],[.273,.16,"ffad2e"],[.297,.082,"ffb32c"],[.288,0.,"f89815"]],11 if _small else 16)
			_oval(-.047,.167,.179,.114,.017,.016,"d4560b",-.28)
			_oval(.109,.111,.128,.091,.016,.019,"e95c0e",.64)
			_oval(-.028,.242,.183,.107,.027,.019,"ffe17b",-.16)
			y=.268
		var root=_pose
		var size=[.64,.94,1.][mini(age,2)]
		for i in (3 if age==0 else 5):
			var tilt=.44+.25*i
			var c=["409534","74be24","55ab32","91d335","b9de36"][i]
			_pose=root*Transform3D((Basis(Vector3.UP,i*2.4+s*.51)*Basis(Vector3.BACK,tilt)).scaled(Vector3.ONE*size),Vector3(0,y,0))
			_oval(.194,0,0,.402,.104,.101,c)
			if age>0:
				for side in [-1,1]:
					_oval(.221,0,.067*side,.176,.074,.088,c,-side*.56)

func _flower(p,s,col):
	var saved=_pose
	_pose*=Transform3D(Basis(Vector3.RIGHT,.65).scaled(Vector3.ONE*s),p)
	for j in 5:
		var a=j*TAU/5
		_oval(.077*cos(a),.019,-.077*sin(a),.149,.064,.097,col,a,.185)
	_oval(0,.055,0,.133,.078,.133,"ffad13")
	_pose=saved

func _stem(a:Vector3,b:Vector3,r=.019):
	var h=a.distance_to(b)
	_form(a,[[0.,r,"3d7e32"],[h,r*.7,"72a635"]],6,Vector3.ONE,Basis(Quaternion(Vector3.UP,a.direction_to(b))))

func _tomato(age):
	var h=[.216,.397,.566,.701,.796][mini(4,age)]
	_form(Vector3(-.151,0,-.133),[[-.05,0.,"834325"],[-.044,.031,"9a5636"],[.897,.028,"d99b53"],[.904,0.,"f7c781"]],7)
	_oval(-.151,h*.91,-.133,.101,.055,.109,"ed7055")
	_stem(Vector3(0,-.031,0),Vector3(-.088,h,-.089),.032)
	for i in (3 if age==0 else 7):
		_leaf(Vector3(-.088,h,-.089)*(i+1)/8.,i*2.4,.357+.053*sin(i),.183,.39,"499334" if i%2 else "81be2e")
	for i in 3:
		var p=Vector3([-.216,.162,.108][i],h*[.43,.58,.87][i],[.092,.162,-.118][i])
		if age>=2:_stem(Vector3(-.088,h,-.089)*[.54,.74,.96][i],p)
		if age==2:_flower(p,.75,"ffe454")
		if age<3:continue
		var s=.75 if age==3 else 1.
		var c="b9d84c" if age==3 else "ff3619"
		var top="d8ec79" if age==3 else "ff703a"
		_form(p,[[-.157,0.,c],[-.117,.137,c],[.004,.181,c],[.115,.145,top],[.134,.081,top],[.127,0.,c]],10 if _small else 14,Vector3.ONE*s)
		for j in 3:_leaf(p+Vector3.UP*.145*s,j*TAU/3.,.132*s,.067,-.092,"418939")
		_oval(p.x-.054*s,p.y+.079*s,p.z+.147*s,.062,.045,.024,"fff6ca" if age==3 else "ffb370",-.31,-.31)

func _berry(age):
	var r=.68+minf(age*.092,.32)
	for i in (4 if age==0 else 8):
		_leaf(Vector3(0,0,0),i*2.4,.457*r,.264*r,.45+.095*i,"248449" if i%2 else "66b52c",not _small)
	if age<2:return
	for i in 3:
		var p=[Vector3(-.204,.235,.188),Vector3(.146,.257,.208),Vector3(.247,.32,-.096)][i]
		_stem(Vector3.ZERO,p)
		if age==2:
			_flower(p,.89,"fffdec")
			continue
		var c="f6df9b" if age==3 else "f62640"
		var top="fff2c1" if age==3 else "ff4664"
		var s=.74 if age==3 else 1.
		_form(p,[[-.169,0.,c],[-.112,.077,c],[.006,.144,c],[.088,.139,top],[.131,.074,top],[.121,0.,top]],9 if _small else 13,Vector3.ONE*s)
		for j in 3:_leaf(p+Vector3.UP*.136*s,j*TAU/3.,.124*s,.083,-.15,"549b26")
		if age==3:continue
		for j in 5:
			var t=j*.54-.85
			var d=.145 if j%2==0 else .12
			_oval(p.x+d*sin(t),p.y+(.05 if j%2==0 else -.045),p.z+d*cos(t),.028,.041,.019,"ffdf7d",t)
	_stem(Vector3.ZERO,Vector3(-.164,.331,-.143))
	_flower(Vector3(-.164,.331,-.143),.927,"fffdec")

func _squash(age):
	for i in (2 if age==0 else 6):
		_leaf(Vector3(0,.016,0),i*2.4,.34 if age==0 else .484,.252 if age==0 else .32,.274+.093*i,"378135" if i%2 else "69b525",true)
	if age<2:return
	if age<4:
		_stem(Vector3.ZERO,Vector3(.084,.238,.089))
		_flower(Vector3(.084,.238,.089),.81 if age==2 else 1.33,"ffc822")
		return
	var r=[.533,.776,1.][mini(2,age-4)]
	var c="4d942b" if age<6 else "f58105"
	var hi="bae348" if age<6 else "ffcf30"
	_pose=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*r),Vector3(.023,.046,.042))
	_form(Vector3.ZERO,[[-.027,0.,c],[-.021,.231,c],[.072,.347,c],[.221,.381,c],[.387,.327,hi],[.46,.196,hi],[.403,.078,c],[.401,0.,c]],32 if _small else 48,Vector3.ONE,Vector3.ZERO,8)
	_form(Vector3(0,.421,0),[[-.034,.086,"577128"],[.113,.043,"6c8725"],[.141,0.,"99b238"]],7,Vector3.ONE,Vector3(.16,0,-.34))
	_leaf(Vector3(.031,.509,0),3.28,.269,.173,.128,"5eac21",true)
	# Curling vine and warm ridges, baked into the existing growth-stage mesh.
	var tail=Vector3(.02,.506,.02)
	for j in 9:
		var a=j*.59
		var tip=Vector3(.09+.097*(1.-cos(a))+.012*j,.51+.036*sin(a),.062+.108*sin(a))
		_stem(tail,tip,.014)
		tail=tip
	_leaf(Vector3(.142,.516,.15),-.61,.164,.092,.02,"8dc93b",true)
	if age>=6:
		for j in [-1,0,1]:
			var angle=j*.785+.38
			_oval(.308*sin(angle),.395,.308*cos(angle),.05,.022,.087,"ffdc71",angle,0,.81)
