extends Node3D
# Local y=0 is the table top, cutting board, baking tray or broth surface.
# All small garnish meshes share a surface. Only separately animated pieces
# (knife, food in the pot, etc.) need extra draw calls.
const FINISH=preload("res://hearth_food.gdshader")
const UP=Vector3.UP
const ZERO=Vector3.ZERO
const CREAM="fff0cf"
const PINE="27754e"
const HONEY="f2aa45"
const GLAZE="296d70"
const WHITE="fff9e5"
const BERRY="de3238"
const LEAF="67a437"
const YELLOW="ffbf46"
var compact=false
var recipe=-1
var phase=""
var model:MeshInstance3D
var motion:MeshInstance3D
var knife:MeshInstance3D
var material:ShaderMaterial
var seedling=RandomNumberGenerator.new()
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var color=PackedColorArray()
var uv=PackedVector2Array()
var indices=PackedInt32Array()
var count=0
var stage_id=0.
var cache={}
var frame=Transform3D.IDENTITY
var stack=[]

func setup(lite:bool):
	compact=lite
	if model:return
	material=ShaderMaterial.new()
	material.shader=FINISH
	model=_part()
	motion=_part()
	knife=_part()

func _part():
	var node=MeshInstance3D.new()
	add_child(node)
	node.material_override=material
	node.visible=false
	return node

func _push(at,scale_by=Vector3.ONE,euler=ZERO):
	stack.append(frame)
	frame=frame*Transform3D(Basis.from_euler(euler).scaled_local(scale_by),at)

func _pop():frame=stack.pop_back()

func _radius(a,r,y=0.):return Vector3(sin(a)*r,y,cos(a)*r)

func _mould(at:Vector3,profile:Array,tone:String,size:Vector3,angles:Vector3,n:int,finish=0.,lobes=0.,flute=0.):
	if compact:n=maxi(5,int(n*.736))
	var tf=frame*Transform3D(Basis.from_euler(angles).scaled_local(size),at)
	var normal_tf=tf.basis.inverse().transposed()
	var first=vertices.size()
	var angles_cache=cache.get(n)
	if angles_cache==null:
		angles_cache=PackedVector3Array()
		for j in n:angles_cache.append(_radius(TAU*j/n,1.))
		cache[n]=angles_cache
	var surface=Vector2(finish,stage_id)
	for i in profile.size():
		var left=profile[maxi(0,i-1)]
		var right=profile[mini(profile.size()-1,i+1)]
		var row=profile[i]
		var col=Color(row[2] if row.size()>2 else tone)
		var h:float=row[0]
		var r:float=row[1]
		var hd:float=right[0]-left[0]
		var rd:float=right[1]-left[1]
		var radial=Vector2(hd,-rd).normalized()
		col=col.darkened(.07*(1.-clampf(radial.y+.18,0.,1.)))
		for j in n:
			var u:Vector3=angles_cache[j]
			var taper=1.
			var normal=u*radial.x+UP*radial.y
			if lobes>0:
				var a=TAU*j/n*lobes
				taper+=flute*cos(a)
				normal+=Vector3(u.z,0,-u.x)*(lobes*flute*sin(a)*radial.x/taper)
			vertices.append(tf*(u*(r*taper)+UP*h))
			normals.append((normal_tf*normal).normalized())
			color.append(col)
			uv.append(surface)
			if i>0:
				var q=first+(i-1)*n+j
				var t=first+(i-1)*n+(j+1)%n
				if left[1]!=0:
					indices.append(q)
					indices.append(q+n)
					indices.append(t)
				if r!=0:
					indices.append(t)
					indices.append(q+n)
					indices.append(t+n)

func _oval(at:Vector3,w,h,d,c,euler=ZERO,n=9,finish=0.):
	var k=maxi(3 if compact and n<8 else 4,roundi(n*(.34 if compact else .50)))
	var rows=[]
	for i in k+1:
		var t=PI*i/k
		rows.append([-cos(t),0. if i==0 or i==k else sin(t)])
	_mould(at,rows,c,Vector3(w,h,d),euler,n,finish)

func _rod(a:Vector3,b:Vector3,r,tone,finish=0.,n=8):
	var v=b-a
	var t=Quaternion(UP,v.normalized())
	_mould(a,[[0.,0.],[.022,1.],[.978,1.],[1.,0.]],tone,Vector3(r,v.length(),r),t.get_euler(),n,finish)

func _hoop(at:Vector3,r:float,rim:float,tone:String,finish=2.,n=48):
	var profile=[]
	for i in 7:
		var a=TAU*i/6.
		profile.append([sin(a)*rim,r+cos(a)*rim])
	_mould(at,profile,tone,Vector3.ONE,ZERO,n,finish)

func _bake(node):
	if indices.is_empty():return
	count+=int(indices.size()/3)
	var array=[]
	array.resize(Mesh.ARRAY_MAX)
	array[Mesh.ARRAY_VERTEX]=vertices
	array[Mesh.ARRAY_NORMAL]=normals
	array[Mesh.ARRAY_COLOR]=color
	array[Mesh.ARRAY_TEX_UV]=uv
	array[Mesh.ARRAY_INDEX]=indices
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,array)
	node.mesh=mesh
	node.visible=true
	vertices=PackedVector3Array()
	normals=PackedVector3Array()
	color=PackedColorArray()
	uv=PackedVector2Array()
	indices=PackedInt32Array()

func _plate(tint):
	_mould(ZERO,[[0.,0.],[.001,.65],[.035,.76],[.085,.98],[.185,1.24,tint],[.218,1.28,tint],[.25,1.266,tint],[.268,1.246,tint],[.27,1.229,tint],[.254,1.19,CREAM],[.23,1.14,WHITE],[.118,.93],[.09,.86],[.09,0.]],CREAM,Vector3.ONE,ZERO,64,5.)
	_hoop(UP*.266,1.25,.012,"f8c473",5.,56)
	_hoop(UP*.191,1.055,.014,tint,5.,54)
	for j in 24:
		var a=TAU*j/24.
		_oval(_radius(a,1.143,.232),.029,.011,.046,tint,Vector3(0.,a,.34),6)
		if j%2==0:_oval(_radius(a+.112,1.143,.232),.019,.011,.019,HONEY,ZERO,6)

func _mint(at,unit=.26,spin=0.,leaves=3):
	_push(at,Vector3.ONE*unit,Vector3(0.,spin,0.))
	for j in leaves:
		var yaw=TAU*j/leaves
		var point=_radius(yaw,.5,.20)
		_oval(point,.32,.089,.58,[PINE,"5c9c32","77b340"][j%3],Vector3(-.37,yaw,.19),9)
		_rod(UP*.075,_radius(yaw,.946,.443),.018,"b3d958",0.,5)
	_pop()

func _berry(at,k=.235,angles=ZERO):
	_push(at,Vector3.ONE*k,angles)
	_mould(ZERO,[[-1.,0.,"c2212f"],[-.88,.32],[-.37,.66],[.17,.844],[.55,.81,"fd4b41"],[.77,.61],[.844,.22,BERRY],[.8,0.]],BERRY,Vector3.ONE,ZERO,17,2.)
	for i in 3:
		for j in (5+i*2):
			var a=TAU*(j+.4*i)/(5+i*2)
			var r=[.52,.733,.848][i]
			_oval(_radius(a,r,-.589+i*.414),.049,.09,.035,"ffe9ac",Vector3(.37,a,0.),6)
	_mint(UP*.801,.753,.39,5)
	_rod(UP*.81,Vector3(.047,1.25,.089),.068,PINE)
	_pop()

func _carrot(at,k=.24,angles=ZERO):
	_push(at,Vector3.ONE*k,angles)
	_mould(ZERO,[[-2.4,0.],[-2.3,.12,"cd4720"],[-1.,.55,"ed6228"],[.81,.906],[1.35,.99],[1.71,.86,"ffab37"],[1.85,.45],[1.8,0.]],"ff7e23",Vector3.ONE,ZERO,16,2.)
	for i in 4:
		var y=i*.65-.96
		_oval(Vector3(.1 if i%2 else -.19,y,.525+i*.136),.36,.033,.035,"ffb455",Vector3(0,.20 if i%2 else -.18,.043),6)
	for j in 4:
		_rod(_radius(j*1.57,.068,1.8),_radius(j*1.57,.447,2.53),.094,PINE)
		_oval(_radius(j*1.57,.551,2.793),.29,.592,.263,[PINE,LEAF,"8abe3a",PINE][j],Vector3(.646,j*1.57,.13),9)
	_pop()

func _pumpkin(at,k=.46,angles=ZERO):
	_push(at,Vector3.ONE*k,angles)
	_mould(ZERO,[[-.79,0.],[-.766,.53,"ce4918"],[-.63,.78],[-.34,.941],[.029,1.],[.375,.968],[.62,.803,"ffbe36"],[.765,.502],[.731,.28],[.566,0.]],"ff8f17",Vector3.ONE,ZERO,42,2.,7.,.064)
	_rod(UP*.66,Vector3(.093,1.,.063),.138,"648532")
	_mint(UP*.805,.452,.819,2)
	_pop()

func _orange(at,k=.3,angles=ZERO):
	_push(at,Vector3.ONE*k,angles)
	_oval(ZERO,1.,.941,1.,"ff9419",ZERO,18,2.)
	_mint(UP*.91,.688,.855,2)
	_rod(UP*.88,Vector3(-.051,1.11,.03),.082,PINE)
	_pop()

func _slice(at,k=.3,angles=ZERO,tomato=false):
	_push(at,Vector3.ONE*k,angles)
	var peel="d93026" if tomato else "ff9a1f"
	var pith="ff8454" if tomato else "fff1b5"
	var pulp="eb4833" if tomato else "ffac1c"
	_mould(ZERO,[[-.23,0.],[-.223,.93],[-.14,1.],[.13,1.],[.21,.967],[.223,.885,pith],[.224,.827,pith],[.225,.807,pulp],[.226,0.,pulp]],peel,Vector3.ONE,ZERO,22,2.)
	for j in (4 if tomato else 9):
		var a=TAU*j/(4 if tomato else 9)
		_rod(UP*.214,_radius(a,.866,.215),.096 if tomato else .033,pith,0.,6)
		if tomato:
			for b in [.36,.76,1.11]:_oval(_radius(a+b,.579,.223),.059,.043,.126,"ffcf6a",Vector3(0,a+b,0),6,2.)
		else:_oval(_radius(a+.17,.659,.223),.036,.014,.124,"ffd968",Vector3(0,a+.079,0),6,2.)
	_oval(UP*.217,.145,.045,.145,CREAM,ZERO,7)
	_pop()

func _score(cx):
	# Slits follow the baked surface instead of floating above the crust.
	var profile=[Vector2(0.,.932),Vector2(.322,.908),Vector2(.546,.842),Vector2(.765,.74),Vector2(.921,.573)]
	var off=vertices.size()
	for i in 12:
		var f=float(i)/11.
		var z=(f-.5)*.759
		for j in 7:
			var x=cx+.268*z+(j-3)*.038*(.09+.91*pow(sin(f*PI),.622))
			var r=Vector2(x,z/.746).length()
			var h=.6
			for k in range(1,profile.size()):
				var low=profile[k-1]
				var high=profile[k]
				if r<=high.x:
					h=lerpf(low.y,high.y,inverse_lerp(low.x,high.x,r))
					break
			var lip=[-.007,.009,.022,.015,.028,.013,-.007][j]
			vertices.append(frame*Vector3(x,h+lip,z))
			var normal=Vector3(.64*x+[-.14,-.23,-.08,.04,.24,.15,.09][j],1.,.85*z).normalized()
			normals.append((frame.basis*normal).normalized())
			color.append(Color(["ce5816","b54e16","f8b254","fff298","ffc558","984020","bf571b"][j]))
			uv.append(Vector2(1.,0.))
			if i>0 and j>0:
				var t=off+i*7+j
				indices.append_array([t-8,t-7,t-1,t-7,t,t-1])

func _toast(at,k,rot,kind):
	_push(at,Vector3.ONE*k,Vector3(0.,rot,0.))
	var shape=Vector3(1.,1.,.746)
	var tint="e59c41" if kind==0 else ("ef955a" if kind==4 else "f9aa21")
	var base="ae4f21"
	if kind==5:shape=Vector3(.881,1.,.882)
	_mould(ZERO,[[0.,0.,base],[.016,.805,base],[.084,.928,"d57932"],[.255,.99,"ffcb7a"],[.385,.994,"ffdf8c"],[.573,.921,tint],[.74,.765,"db7423"],[.842,.546,"be531f"],[.908,.322,"d76627"],[.932,0.,"ea7d34"]],tint,shape,ZERO,44 if kind==5 else 31,1.,8. if kind==5 else 0.,.053)
	if kind==5:
		for j in 8:
			var a=j*PI/4+.393
			_oval(_radius(a,.483,.817),.031,.038,.331,"ffcb57",Vector3(.473,a,0),8,1.)
		_rod(UP*.873,Vector3(.058,1.126,0.),.106,"9d5723",1.)
		if phase!="cook":_mint(UP*.997,.329,1.,2)
	elif kind==4:
		if phase=="cook":
			_oval(UP*.922,.319,.072,.265,"a51637",ZERO,13,2.)
			for i in 5:
				_oval(_radius(i*TAU/5,.138,.949),.119,.073,.092,"e8303f",Vector3(0,i*.76,0),8,2.)
		else:
			_oval(UP*.92,.416,.102,.452,"fff6ec",ZERO,14,5.)
			for i in 7:_oval(_radius(TAU*i/7,.326,.933),.145,.094,.161,CREAM,ZERO,8)
			_berry(Vector3(.031,1.232,0.),.333,Vector3(-.14,.704,-.366))
		for i in 15:
			var a=TAU*i/15.
			_oval(Vector3(.7*sin(a),.769,.488*cos(a)),.051,.034,.046,"ffcfbb",Vector3(0.,a,.03),7,1.)
	else:
		for xx in [-.467,0.,.467]:_score(xx)
		for i in 29:
			var a=TAU*i/29
			var x=.843*sin(a)
			var z=.613*cos(a)
			_oval(Vector3(x,.666,z),.018,.029,.062,"f8df99",Vector3(.552,a,.16),6,1.)
	_pop()

func _loaves(ready):
	if ready:_plate("27877c" if recipe!=4 else "c84d45")
	var y=.098 if ready else 0.
	match recipe:
		0:
			_toast(UP*y,.951 if ready else .912,.132,recipe)
			if ready:
				_carrot(Vector3(-.46,.238,.774),.118,Vector3(-1.32,-1.06,-.142))
				_mint(Vector3(.604,.197,.617),.233,.431,3)
		4:
			var spacing=.515 if ready else .582
			_toast(Vector3(-spacing,y,.183),.551 if ready else .593,-.47,recipe)
			_toast(Vector3(spacing,y,-.194),.558 if ready else .599,.55,recipe)
			if ready:
				_berry(Vector3(.218,.31,.696),.183,Vector3(-.64,.541,-.226))
				_mint(Vector3(.54,.181,.527),.222,1.329,3)
		5:
			for j in 6:
				var a=j*TAU/6+.457
				var where=_radius(a,.644,y) if ready else Vector3((j%3-1)*.765,0.,(1.-(j/3)*2)*.376)
				_toast(where,.382 if ready else .407,a,recipe)
			if ready:_mint(UP*.132,.289,1.12,4)

func _fillet(at,k,angles):
	_push(at,Vector3.ONE*k,angles)
	_mould(ZERO,[[-.387,0.],[-.371,.99],[-.218,1.,"ffe3b1"],[.139,1.012,"f27449"],[.293,.972,"fff0d2"],[.322,.934,"f79756"],[.323,0.]],"fb986e",Vector3(1.,1.,.629),ZERO,20,2.)
	for i in 5:
		var x=i*.311-.599
		for d in [-1.,1.]:
			var z=.526*sqrt(1.-x*x)*d
			_rod(Vector3(x-.128,.323,0.),Vector3(x+.08,.323,z),.027,"ffd8a7",2.,6)
	_rod(Vector3(-.902,.324,0),Vector3(.9,.324,0),.029,"ffecc5",2.)
	_pop()

func _fish(at,k):
	_push(at,Vector3.ONE*k,Vector3(0,.161,0))
	_mould(ZERO,[[-1.681,0.,"243d67"],[-1.478,.5,"376291"],[-1.265,.726,"4881a3"],[-.66,1.024,"83b4c4"],[.17,.939,"90ccd6"],[.857,.584,"6694ba"],[1.428,.272,"1c526b"],[1.651,0.]],"b5dada",Vector3(1.,1.,.599),Vector3(PI*.5,PI*.5,0),20,2.)
	for side in [-1.,1.]:
		_oval(Vector3(1.733,0,side*.28),.749,.103,.244,"ef9c55",Vector3(0.,-side*.487,0.),10,2.)
	_oval(Vector3(-1.064,.419,.17),.246,.137,.226,CREAM,ZERO,11)
	_oval(Vector3(-1.046,.509,.171),.153,.093,.153,"202538",ZERO,11,2.)
	_oval(Vector3(-1.106,.594,.177),.041,.019,.041,WHITE,ZERO,7)
	_oval(Vector3(-.028,.582,.023),.487,.117,.243,"36799b",Vector3(0,.266,0),10,2.)
	for j in 4:
		_oval(Vector3(.342*j-.418,.371,-.657+.084*j),.076,.072,.192,"27638d",Vector3(0,-.344,0.),7)
	_pop()

func _soup_surface(tomato):
	var colour="e85a36" if tomato else "eeb955"
	var light="ffad57" if tomato else "ffe5a3"
	var dark="d13d25" if tomato else "cd8a29"
	_mould(ZERO,[[-.122,0.,dark],[-.086,1.108,dark],[.001,1.111,dark],[.004,1.053,colour],[.005,.886,light],[.006,.38,colour],[.007,0.,light]],colour,Vector3.ONE,ZERO,48,3.)
	for i in 26:
		var angle=TAU*i/26.+.213
		var place=_radius(angle,seedling.randf_range(.881,1.032),.013)
		_oval(place,.023+.023*(i%2),.013,.021,light if i%2 else CREAM,Vector3(0.,angle,0.),6,3.)
	if tomato:
		_slice(Vector3(-.568,.033,-.29),.371,Vector3(-.171,-.522,.183),true)
		_slice(Vector3(.451,.052,.493),.301,Vector3(.153,.638,.174),true)
		_slice(Vector3(.561,.024,-.488),.28,Vector3(.352,.36,-.052),true)
		_fillet(Vector3(.152,.067,-.165),.441,Vector3(-.171,.279,.193))
		_fillet(Vector3(-.366,.063,.448),.336,Vector3(-.172,-.318,.084))
		_mint(Vector3(-.139,.216,.098),.282,-.49,3)
		_mint(Vector3(.779,.072,.04),.166,-.462,3)
	else:
		_fillet(Vector3(-.36,.098,-.17),.488,Vector3(.057,.418,-.192))
		_fillet(Vector3(.255,.106,.314),.427,Vector3(-.213,.296,.126))
		_slice(Vector3(.51,.053,-.487),.335,Vector3(-.086,.622,-.139))
		_mint(Vector3(.12,.224,-.176),.386,.029,3)
		_mint(Vector3(-.602,.108,.461),.217,-.493,3)
		for j in 5:
			var ang=j*1.257+.613
			_oval(_radius(ang,.756,.044),.183,.066,.183,"ef722b",Vector3(.334,ang,.3),10,2.)
	for j in 18:
		var a=TAU*j/18+.157
		var at=_radius(a,seedling.randf_range(.628,.887),.079)
		if j%3==0:_hoop(at,.084,.019,LEAF,2.,10)
		elif j%3==1:_oval(at,.048,.029,.069,CREAM,Vector3(0,a,.191),7,2.)
		else:_rod(at,at+Vector3(-.082,.014,.061),.026,PINE)

func _soup(tomato):
	var tint="24577b" if tomato else "237a72"
	_mould(ZERO,[[.0,0.],[.0,.478],[.093,.495,COPPER],[.101,.54,tint],[.129,.581,tint],[.187,.738],[.322,.933],[.483,1.079],[.742,1.19],[.812,1.214,tint],[.854,1.205,tint],[.877,1.181,WHITE],[.861,1.155],[.772,1.11],[.68,1.066],[.617,0.]],CREAM,Vector3.ONE,ZERO,54,5.)
	_hoop(UP*.789,1.208,.021,tint,5.)
	_hoop(UP*.726,1.192,.014,HONEY,5.)
	_hoop(UP*.864,1.198,.014,HONEY,5.)
	for j in 22:
		var angle=TAU*j/22
		_oval(_radius(angle,1.111,.568),.046,.121,.017,tint,Vector3(.442,angle,.451),8)
		_oval(_radius(angle+.116,1.111,.568),.046,.121,.017,HONEY,Vector3(.442,angle+.116,-.451),8)
	_push(UP*.769)
	_soup_surface(tomato)
	_pop()

func _jam_surface():
	_mould(ZERO,[[-.16,0.],[-.063,1.108],[.039,1.108,"aa2414"],[.034,1.03,"f6760d"],[.002,.872,"c33411"],[.034,.7,"ea5c11"],[.025,.44,"f2840c"],[.041,0.,"c83e15"]],"da4514",Vector3.ONE,ZERO,54,3.)
	for j in 28:
		var a=j*2.418+.371
		var r=.088+sqrt(j/29.)*.812
		var at=_radius(a,r,.033)
		_oval(at,seedling.randf_range(.055,.118),seedling.randf_range(.03,.099),.162,["f26812","f7a222","e74814"][j%3],Vector3(0.,a*3.,.146),8,3.)
		if j%4==2:_oval(at+UP*.082,.033,.009,.074,"ffe886",Vector3(0.,a*3.,.147),7,3.)

const COPPER="b95f2d"
func _jam():
	_plate("266579")
	_mould(UP*.1,[[0.,0.],[.012,.526,"75361c"],[.073,.606,"ac3014"],[.148,.635,"ca3714"],[.413,.63,"ed650b"],[.725,.623,"f18312"],[.803,.591,"fb9615"],[.897,.516],[.944,.538],[1.002,.544],[1.017,.492],[.968,.474],[.814,.462],[.796,0.]],"9e3812",Vector3.ONE,ZERO,53,2.)
	for j in 2:_hoop(UP*(1.012+.061*j),.539,.022,"ffd577",2.)
	_mould(UP*.1,[[.241,.649],[.266,.649,"fff9de"],[.622,.649,"fff5d8"],[.649,.649]],"efc761",Vector3.ONE,ZERO,42,5.,10.,.009)
	_oval(Vector3(0,.54,.658),.195,.168,.073,"ef7813",ZERO,15,2.)
	for j in [-1.,1.]:
		_oval(Vector3(j*.089,.69,.652),.104,.044,.022,PINE,Vector3(0.,0.,j*.251),9)
		for k in 3:_oval(Vector3(.322*j,.455+k*.071,.569),.031,.021,.013,COPPER,Vector3(0.,.49*j,0.),6)
	_hoop(UP*.999,.539,.019,PINE,0.)
	for j in [-1.,1.]:
		var p=Vector3(.236,.996,.477)
		_oval(p+Vector3(.102*j,0.,0.),.133,.063,.059,PINE,Vector3(0.,.39,j*.304),9)
		_rod(p,p+Vector3(.103*j,-.185,.069),.021,LEAF)
	_push(UP*1.058,Vector3.ONE*.426)
	_jam_surface()
	_pop()
	_rod(Vector3(.154,1.064,-.077),Vector3(.868,1.576,-.318),.047,"97542b",5.)
	_oval(Vector3(.85,1.562,-.313),.196,.066,.071,"c6813b",Vector3(0.,.32,.611),11)
	_slice(Vector3(-.512,.211,.689),.34,Vector3(.062,.434,.012))
	_slice(Vector3(-.822,.279,.304),.298,Vector3(.158,.454,.168))
	_mint(Vector3(.421,.236,.81),.242,.855,3)

func _build():
	for node in [model,motion,knife]:
		node.visible=false
		node.transform=Transform3D.IDENTITY
	count=0
	seedling.seed=394+recipe*26
	if phase=="prep":
		_prepare()
	elif phase=="cook":
		if recipe in [0,4,5]:_loaves(false)
		else:
			if recipe==1:_jam_surface()
			else:_soup_surface(recipe==3)
			_bake(motion)
	elif recipe==1:_jam()
	elif recipe in [2,3]:_soup(recipe==3)
	else:_loaves(true)
	_bake(model)

func step(_dt:float,state:Dictionary):
	var id=clampi(int(state.get("recipe",0)),0,5)
	var stage=state.get("phase","preview")
	if stage=="plate":stage="preview"
	if recipe!=id or phase!=stage:
		recipe=id
		phase=stage
		_build()
	var clock=state.get("time",0.)
	var progress=state.get("progress",0.)
	var flash=state.get("flash",0.)
	var liquid=recipe in [1,2,3]
	if phase!="prep":material.set_shader_parameter("chop",0.)
	material.set_shader_parameter("glaze",1. if phase!="cook" or liquid else .04+progress*.96)
	material.set_shader_parameter("simmer",state.get("heat",.5) if phase=="cook" and liquid else 0.)
	if phase=="cook":
		if liquid:
			motion.rotation.y=state.get("turn",0.)*.42+.058*sin(clock*1.14)
			motion.position.y=.004*sin(clock*3.1)
		else:model.scale.y=.586+.41*smoothstep(0.,.89,progress)+.009*sin(clock*3.)
	elif phase=="prep":
		var n=5 if recipe in [1,5] else 4
		var made=roundi(progress*n)
		var force=pow(sin(PI*clampf(flash,0.,1.)),1.87)
		var next=mini(made,n-1)
		var last=maxi(0,made-1)
		var move=smoothstep(.086,.45,flash)
		if liquid:
			var x=.409*(lerpf(next,last,move)-(n-1)*.5)
			knife.position=Vector3(x,.549+.019*sin(clock*3.04)-.521*force,.015)
			knife.rotation=Vector3(.026+.101*(1.-force),.155,-.51+.433*force)
			material.set_shader_parameter("chop",float(made)-smoothstep(.35,.98,flash))
		else:
			var x=-.661 if next%2==0 else .661
			x=lerpf(x,(-.661 if last%2==0 else .661),move)
			knife.position=Vector3(x,.532-force*.113,.042)
			knife.rotation=Vector3(0.,.08*x,-x*2.35)
			motion.scale=Vector3(1.+.107*force,1.-.333*force,1.+.043*force)
			motion.position.x=-x*force*.07
		motion.scale.x*=1.+.028*progress

func _chef_knife():
	# A hammered steel knife with a full tang, ground bevel and riveted handle.
	var edge=[[-.692,.098,.128],[-.537,.044,.188],[-.296,.012,.243],[.196,.0,.292],[.331,.003,.291],[.401,.153,.276],[.475,.184,.273]]
	for side in [-1.,1.]:
		var off=vertices.size()
		for j in edge.size():
			var section=edge[j]
			var z=section[0]
			for k in 4:
				var h=lerpf(section[1],section[2],[0.,.133,.862,1.][k])
				var x=[.001,.022,.026,.0][k]
				var normal=Vector3(side,[-.785,.105,.103,1.23][k],0.).normalized()
				vertices.append(Vector3(side*x,h,z))
				normals.append(normal)
				var c=["fdffff","d2ebea","b8cfda","f0f6ef"][k] if side==1 else ["ffffff","d9ecf6","6994ac","d2ebf1"][k]
				color.append(Color(c))
				uv.append(Vector2(4.,0.))
				if j==0 or k==0:continue
				var i=off+4*j+k
				if side==1:
					indices.append_array([i-5,i-1,i-4,i-4,i-1,i])
				else:
					indices.append_array([i-5,i-4,i-1,i-4,i,i-1])
		for j in 4:
			_oval(Vector3(side*.025,.169,-.266+j*.128),.007,.027,.041,"a4bec5",ZERO,6,4.)
	_mould(Vector3(0,.226,.357),[[0.,0.],[.028,.068,"84714a"],[.061,.082,HONEY],[.112,.082,"ffe394"],[.147,.084,"502e24"],[.281,.084,"8c4326"],[.46,.083,"a85b2b"],[.611,.097,"70311b"],[.658,.06,HONEY],[.668,0.]],"803e25",Vector3(.774,1.,1.),Vector3(PI*.5,0.,0.),12,5.)
	for j in 2:_rod(Vector3(-.072,.23,.634+j*.197),Vector3(.072,.23,.634+j*.197),.028,HONEY,4.)
	_bake(knife)

func _egg(at,c):
	_mould(at,[[0.,0.],[.012,.067],[.073,.152],[.151,.184],[.229,.18],[.333,.139],[.405,.08],[.438,0.]],c,Vector3.ONE,Vector3(.195,.48,-.152),15,5.)
	for i in 12:
		var a=i*2.4
		_oval(at+_radius(a,.142-.017*(i%2),.31+i%3*.026)+Vector3(.066,0,.022),.011,.011,.015,"cf8b4a",ZERO,5)

func _tomato(at,k):
	_oval(at,k,k*.896,k,"ec3a24",ZERO,20,2.)
	_mint(at+UP*k*.834,k*.865,1.,5)
	_rod(at+UP*k*.976,at+UP*k*1.19+Vector3(.05,0,.021),k*.09,PINE)

func _coins(at,k,c,c2,rotation):
	_push(at,Vector3.ONE*k,rotation)
	_mould(ZERO,[[-.302,0.],[-.291,.938],[-.221,1.],[.238,1.],[.285,.971],[.298,.632,c2],[.306,.54,c],[.311,.448,c2],[.315,0.,c2]],c,Vector3.ONE,ZERO,14,2.)
	_pop()


func _roller():
	# Pin rotates on its local x axis as it travels left or right.
	_push(ZERO,Vector3.ONE,Vector3(PI*.5,0.,0.))
	_mould(ZERO,[[-.978,0.],[-.956,.051],[-.907,.063],[-.7,.042],[-.681,.077,HONEY],[-.658,.078,HONEY],[-.632,.06],[-.605,.048],[.605,.048],[.632,.06],[.658,.078,HONEY],[.681,.077,HONEY],[.7,.042],[.907,.063],[.956,.051],[.978,0.]],"894122",Vector3.ONE,ZERO,12)
	_mould(ZERO,[[-.599,0.],[-.596,.126,"864324"],[-.572,.162,"b05a2f"],[-.546,.172],[-.509,.172,HONEY],[-.483,.172,"9e4526"],[-.461,.172,HONEY],[-.409,.172],[.409,.172],[.46,.172,HONEY],[.483,.172,"9e4526"],[.506,.172,HONEY],[.546,.172],[.572,.162,"b05a2f"],[.596,.126,"864324"],[.599,0.]],"e9a458",Vector3.ONE,ZERO,22,5.)
	_pop()
	_bake(knife)

func _dough():
	_roller()
	var flour=["edc489","f9c895","f4af41"][0 if recipe==0 else 1 if recipe==4 else 2]
	var tone=["f67823","d74045","dc7423"][0 if recipe==0 else 1 if recipe==4 else 2]
	# The separate ingredients frame the dough without covering the gesture area.
	_egg(Vector3(-1.189,.0,-.621),"f2bf7b")
	if recipe==0:
		_carrot(Vector3(-.07,.158,-.746),.156,Vector3(.18,.037,-1.405))
		for i in 3:_coins(Vector3(-1.268+.094*i,.058+.039*i,.346+i*.153),.169,"ff7716","ffb643",Vector3(.13,-.066,.246))
		_mint(Vector3(1.121,.007,.536),.251,2.831,3)
	elif recipe==4:
		for j in 3:_berry(Vector3(-.637+j*.547,.202,-.74),.209,Vector3(.134,.633,-.353+j*.496))
		_berry(Vector3(-1.118,.172,.455),.209,Vector3(.362,-.84,.445))
		_mint(Vector3(1.114,.049,.421),.271,.679,3)
	else:
		_egg(Vector3(-.751,.0,-.791),"fff0c8")
		_pumpkin(Vector3(1.029,.252,-.624),.346,Vector3(.0,-.51,.061))
		_coins(Vector3(-1.193,.115,.482),.256,"ed8c18","ffbf31",Vector3(.136,.309,.137))
		_mint(Vector3(-.65,.011,.718),.228,1.12,2)
	var dots=29 if compact else 57
	for i in dots:
		var a=TAU*i/dots
		var r=seedling.randf_range(.921,1.267)
		var p=Vector3(sin(a)*r,.012,cos(a)*r*.672+.106)
		var k=seedling.randf_range(.008,.056)
		_oval(p,k,.009,k*.89,CREAM,ZERO,6)
	_bake(model)
	# A soft loaf with torn fruit and flecks of flour.
	_push(Vector3(0.,.023,.083),Vector3(1.095,.507,.653))
	_mould(ZERO,[[-.02,0.],[-.018,.77],[.084,.941],[.227,.976],[.496,.933],[.731,.706],[.802,.417],[.81,0.]],flour,Vector3.ONE,ZERO,34,5.,6.,.029)
	for i in (16 if compact else 32):
		var a=i*2.4
		var r=seedling.randf_range(.267,.922)
		var lift=.811-.15*r*r-.276*smoothstep(.756,.934,r)
		var p=_radius(a,r,lift)
		var k=seedling.randf_range(.03,.069)
		_oval(p,k,k*.761,k*1.51,tone if i%3!=0 else WHITE,Vector3(.27*i,a,.23),6)
	_pop()
	_bake(motion)

func _prepare():
	if recipe in [0,4,5]:
		_dough()
		return
	_chef_knife()
	if recipe==1:
		_orange(Vector3(-.996,.243,-.621),.258,Vector3(.424,-.613,.751))
		_orange(Vector3(-.413,.259,-.744),.287,Vector3(.192,.841,-.347))
		_orange(Vector3(.953,.241,-.643),.276,Vector3(.383,.429,-.696))
		_mint(Vector3(-.973,.011,.619),.282,2.831,3)
		_slice(Vector3(1.168,.081,.584),.276,Vector3(.139,-.291,.072))
	else:
		_fish(Vector3(-.402,.157,-.718),.302)
		if recipe==3:
			_tomato(Vector3(.966,.235,-.566),.259)
			_tomato(Vector3(-1.15,.181,.448),.217)
			_mint(Vector3(.819,.014,.691),.261,1.788,3)
		else:
			_mint(Vector3(.939,.126,-.507),.365,.71,3)
			_mint(Vector3(-1.132,.111,.478),.249,.084,3)
			_slice(Vector3(1.117,.088,.512),.28,Vector3(.137,.673,.067))
	_bake(model)
	var amount=5 if recipe==1 else 4
	for i in amount:
		stage_id=i+1.
		var x=(i-(amount-1)*.5)*.409
		var z=((i+recipe)%2-.5)*.37
		var p=Vector3(x,.103,z+.008)
		if recipe!=2:
			var tomato=recipe==3
			var s=.304 if tomato else .282
			_slice(p,s,Vector3(.087*i-.13,.37*i,.223),tomato)
			if i%2:_mint(p+Vector3(.17,.102,-.198),.174,-.621,2)
		else:
			_rod(p+Vector3(-.137,-.043,.007),p+Vector3(.117,.052,.063),.029,PINE)
			_mint(p,.262,.68+i*1.332,4)
			for j in 3:_hoop(p+Vector3(-.123+.099*j,-.038,.282-.037*j),.051,.016,LEAF,2.,8)
	stage_id=0.
	_bake(motion)
