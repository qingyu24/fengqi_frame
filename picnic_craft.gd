extends Node3D
# Local modelling units are metres. A batch follows its parent as one prop.
const TEAL="186d6e"
const CYAN="5bbfb8"
const BLUE="255278"
const BUTTER="ffbd39"
const CREAM="fff4d4"
const VANILLA="ffe9ac"
const PINK="ed7661"
const PEA="89b83a"
const DARK="4b2933"
const CHOC="89402a"
const BROWN="ac5427"
const MILK="fffef2"
const AMBER="ff8a16"
const MINT="4e9a41"
const RED="dc312f"
const UP=Vector3.UP
var _shapes=[]
var _palette={}
var _batches={}
var _pose=Transform3D.IDENTITY
var _linear=true
var dice=RandomNumberGenerator.new()

func _init():
	dice.seed=79237
	_linear=RenderingServer.get_current_rendering_method()!="gl_compatibility"
	var matte=StandardMaterial3D.new()
	matte.vertex_color_use_as_albedo=true
	matte.roughness=.83
	matte.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
	var gloss=matte.duplicate()
	gloss.specular_mode=BaseMaterial3D.SPECULAR_SCHLICK_GGX
	gloss.roughness=.279
	var b=BoxMesh.new()
	b.size=Vector3.ONE
	var pill=SphereMesh.new()
	pill.radial_segments=20
	pill.rings=9
	var leaf=SphereMesh.new()
	leaf.radial_segments=8
	leaf.rings=4
	var coin=CylinderMesh.new()
	coin.radial_segments=32
	coin.height=1.
	coin.top_radius=.5
	coin.bottom_radius=.5
	var stick=coin.duplicate()
	stick.radial_segments=7
	var dish=coin.duplicate()
	dish.bottom_radius=.363
	var loop=TorusMesh.new()
	loop.inner_radius=.442
	loop.outer_radius=.5
	loop.rings=32
	loop.ring_segments=7
	_shapes=[b,pill,leaf,coin,stick,dish,loop,pill.duplicate(),coin.duplicate(),loop.duplicate()]
	for i in _shapes.size():_shapes[i].material=gloss if i>6 else matte

func put(k,p,s,col,rot=Basis.IDENTITY):
	if not _batches.has(k):_batches[k]=[]
	if not _palette.has(col):
		var c=Color(col)
		_palette[col]=c.srgb_to_linear() if _linear else c
	_batches[k].append([_pose*Transform3D(rot.scaled_local(s),p),_palette[col]])

func origin(x=0.,y=0.,z=0.,turn=0.,tilt=0.,spin=0.,zoom=1.):
	_pose=Transform3D(Basis.from_euler(Vector3(tilt,turn,spin)).scaled(Vector3.ONE*zoom),Vector3(x,y,z))

func batch(parent):
	for k in _batches:
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=_shapes[k]
		var d=_batches[k]
		mm.instance_count=d.size()
		for i in d.size():
			mm.set_instance_transform(i,d[i][0])
			mm.set_instance_color(i,d[i][1])
		var inst=MultiMeshInstance3D.new()
		inst.multimesh=mm
		parent.add_child(inst)
	_batches.clear()
	origin()

func part(n,x=0.,y=0.,z=0.):
	var child=Node3D.new()
	n.add_child(child)
	child.position=Vector3(x,y,z)
	return child

func egg(x,y,z,w,h,d,c,a=0.,b=0.,t=0.,kind=1):
	put(kind,Vector3(x,y,z),Vector3(w,h,d),c,Basis.from_euler(Vector3(t,a,b)))

func box(x,y,z,w,h,d,c,a=0.,b=0.,t=0.):
	egg(x,y,z,w,h,d,c,a,b,t,0)
func chip(x,y,z,w,h,d,c,a=0.,b=0.,t=0.):
	egg(x,y,z,w,h,d,c,a,b,t,2)
func disk(x,y,z,w,h,d,c,k=3):
	egg(x,y,z,w,h,d,c,0.,0.,0.,k)
func bar(p,q,w,c):
	var vec=q-p
	put(4,(q+p)*.5,Vector3(w,vec.length()+w*.25,w),c,Basis(Quaternion(UP,vec.normalized())))
func ring(x,y,z,w,h,d,c,t=0.):
	egg(x,y,z,w,h,d,c,0.,0.,t,9)
func glaze(x,y,z,w,h,d,c,a=0.,b=0.,t=0.):
	egg(x,y,z,w,h,d,c,a,b,t,7)
func _petal(x,y,z,s,outer):
	for j in 6:
		var a=j*TAU/6
		chip(x+cos(a)*s*.33,y,z+sin(a)*s*.33,s*.62,s*.25,s*.39,outer,-a,.18)
	chip(x,y+s*.087,z,s*.42,s*.33,s*.42,"f49923")
func _plate(c):
	disk(0,.071,0,1.65,.125,1.65,c,5)
	disk(0,.143,0,1.576,.042,1.576,CREAM)
	ring(0,.148,0,1.64,.804,1.64,MILK)
	ring(0,.166,0,1.495,.19,1.495,c)
	disk(0,.17,0,1.384,.018,1.384,"f7e0b6")
	for j in 24:
		var a=TAU*j/24
		chip(.664*cos(a),.184,.664*sin(a),.045,.011,.045,c)
func fruit():
	glaze(0,0,0,.687,.647,.704,"ff8b09")
	glaze(-.135,.275,.016,.158,.077,.171,"ffd151")
	disk(0,.313,0,.11,.068,.11,"8a6522",4)
	bar(Vector3(0,.31,0),Vector3(.055,.439,0),.039,CHOC)
	egg(.153,.382,0,.348,.093,.193,MINT,.31,.28)
	chip(.145,.433,0,.285,.032,.028,PEA,.31,.28)
func _slice():
	disk(0,.016,0,.614,.145,.614,AMBER)
	disk(0,.097,0,.592,.026,.592,"fff1b0")
	for j in 9:
		var a=TAU*j/9
		glaze(.146*cos(a),.12,.146*sin(a),.252,.046,.125,"ff9d13" if j%2 else "ff7910",-a)
	chip(0,.133,0,.082,.054,.082,CREAM)
func _orange():
	_plate(TEAL)
	origin(-.297,.483,-.05,1.01,-.21)
	fruit()
	origin(.206,.37,-.19,-.8,.53,.06,.87)
	_slice()
	origin(.201,.289,.212,.4,.16,.17,.91)
	_slice()
	origin()
	egg(-.187,.248,.372,.292,.051,.172,PEA,-.3,.1)
	egg(-.342,.253,.347,.34,.053,.192,MINT,.5,-.15)

func _bread(portion):
	if portion==1:
		origin(.007,.198,-.016,.36)
		for j in 3:
			var z=(j-1)*.343
			egg(0,.113,z,.91,.246,.542,BROWN)
			egg(0,.182,z,.825,.139,.46,"ffda85")
			glaze(-.04,.233,z,.64,.105,.312,"d74612")
			glaze(-.12,.26,z,.419,.077,.212,"fd8821",.3)
			chip(.162,.31,z,.055,.028,.049,CREAM)
	else:
		origin(0,.46,.043,-.475,0,0)
		egg(0,-.035,0,1.342,.563,.826,"be5221")
		egg(0,.039,0,1.318,.547,.796,"eb8728")
		for j in 3:
			var x=(j-1)*.326
			var h=.3-.35*x*x
			egg(x,h-.012,0,.193,.081,.441,"b4541b",-.42,0)
			egg(x+.018,h+.015,0,.137,.067,.404,"ffdf91",-.42)
		for j in 18:
			var x=dice.randf_range(-.485,.485)
			var z=dice.randf_range(.172,.288)*(-1. if j%2 else 1.)
			var h=.039+.271*sqrt(maxf(.01,1.-x*x/.46-z*z/.168))
			chip(x,h,z,.051,.026,.026,VANILLA,x*2.2)
	origin()
func _preserve():
	_plate("cf5040")
	origin(-.142,.204,-.061,-.39)
	disk(0,.421,0,.743,.687,.743,"d05711",8)
	glaze(0,.18,0,.733,.279,.733,"b44414")
	glaze(0,.723,0,.745,.257,.745,"ef8312")
	disk(0,.437,0,.75,.312,.75,VANILLA)
	disk(0,.82,0,.674,.173,.674,RED)
	for i in 10:
		var a=i*TAU/10.
		egg(cos(a)*.29,.77,sin(a)*.29,.201,.202,.169,CREAM if i%2==0 else PINK,-a)
	disk(0,.902,0,.557,.029,.557,CREAM)
	disk(0,.923,0,.257,.032,.257,AMBER)
	egg(.089,.954,0,.16,.038,.078,MINT,.4,.05)
	egg(-.208,.435,.322,.081,.273,.036,MILK,-.49)
	origin(.383,.259,.211,.26,.057,0,.69)
	_slice()
	origin()
func _soup():
	disk(0,.31,0,1.56,.561,1.56,BLUE,5)
	ring(0,.537,0,1.612,1.534,1.612,CYAN)
	ring(0,.601,0,1.564,1.1,1.564,CREAM)
	disk(0,.598,0,1.39,.062,1.39,"ffcd65",8)
	for i in 12:
		var a=TAU*i/12.
		chip(.595*cos(a),.638,.595*sin(a),.071,.03,.07,CREAM)
	for i in 2:
		origin(.31-.575*i,.643,.131-.26*i,1.23-.49*i)
		glaze(0,.012,0,.636,.126,.386,CREAM)
		egg(0,.058,0,.604,.076,.301,"fc7750")
		for j in 3:chip((j-1)*.126,.097,0,.036,.019,.178,VANILLA,-.24)
	origin()
	for i in 9:
		var a=i*TAU/9.
		box(.45*cos(a),.68,.48*sin(a),.115,.082,.084,AMBER if i%3==0 else MINT,a)
	chip(.083,.77,-.056,.399,.057,.19,PEA,.62,.329)
	chip(-.029,.764,.026,.367,.058,.197,MINT,.82,-.49)
func _berry():
	glaze(0,0,0,.499,.585,.501,"d83228")
	glaze(0,.083,0,.517,.372,.517,"ed3b25")
	for j in 5:
		var a=j*TAU/5
		chip(.087*cos(a),.269,.087*sin(a),.258,.069,.149,MINT,-a,-.08)
	for j in 9:
		var a=j*TAU/9
		chip(.237*cos(a),.027,.237*sin(a),.042,.074,.042,BUTTER)
		chip(.202*cos(a+.33),-.138,.202*sin(a+.33),.039,.055,.039,VANILLA)
func _berries():
	_plate(CYAN)
	for j in 5:
		var a=j*TAU/5
		origin(.411*cos(a),.455,.411*sin(a),-.95-a,.499,-.721)
		_berry()
	origin(0,.633,0,.1,-.791)
	_berry()
	origin()
func _tea(which):
	var color=TEAL if which==2 else RED
	disk(0,.311,0,.714,.54,.714,color,5)
	ring(.349,.331,0,.403,1.655,.385,CREAM,PI/2)
	ring(0,.565,0,.751,.987,.751,CREAM)
	disk(0,.571,0,.618,.045,.618,"af4616" if which==2 else "fd9430",8)
	glaze(.147,.606,-.053,.169,.014,.071,"ffe597",1.26)
	for i in 10:
		var a=TAU*i/10.
		chip(.324*cos(a),.347,.324*sin(a),.045,.061,.045,CREAM)
	origin(-.062,.599,.065,.415,.07,.041,.427)
	_slice()
	origin()
	egg(-.127,.666,-.08,.163,.048,.087,MINT,-.343)
func meal(n,c,i):
	if i>1:_tea(i)
	elif i==0:
		if c==0:_orange()
		elif c==1:_preserve()
		else:_soup()
	elif c==2:_berries()
	else:
		_plate("ce6037")
		_bread(c)
	batch(n)
