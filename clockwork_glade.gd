extends Node3D
## Carved scenes on a one-metre plinth. Each moving part is a single mesh
## with per-vertex paint. The clock belongs to the winding mechanism.
const BRASS="ffc157"
const BONE="ffebbc"
const PEEL="d9904a"
const TEAL="268280"
const PAPER="fff3da"
const RUBY="fa5836"
const DARK="4b302a"
const BARK="81452c"
const WOOD="bd6936"
const OAK="dc9649"
const RIM="f6bf6d"
const GOLD="ffc343"
const HONEY="ffdf63"
const PINK="ff9978"
const RED="dd4330"
const MILK="fff6de"
const CREAM="ffe2a8"
const NIGHT="154455"
const SEA="337e84"
const PINE="277357"
const GRASS="75b044"
const LEAF="a5c94a"
const SNOW="fffef2"
const EYE="391c23"
const RIVER="32b9bf"
const SKY="7fe2d7"
var primitive={}
var colour={}
var origin=Vector3.ZERO
var points=PackedVector3Array()
var normals=PackedVector3Array()
var paint=PackedColorArray()
var index=PackedInt32Array()
var glass=StandardMaterial3D.new()
var timber=StandardMaterial3D.new()
var small=false
var subject=5
var sash=GOLD
var edging=WOOD
var head
var eyes
var chick
var shell
var blossom
var vapor
var clerk
var celestial
var banner
var paddle
var carp
var drops
var ripples
var hand

func build(who:int,cloth:int,compact:bool):
	for child in get_children():child.free()
	subject=who
	small=compact
	sash=["f5ac27","19aa89","df3a23"][clampi(cloth,0,2)]
	edging=["ba5928","246e67","9a2f24"][clampi(cloth,0,2)]
	timber.vertex_color_use_as_albedo=true
	timber.vertex_color_is_srgb=true
	timber.metallic_specular=.21
	timber.roughness=.72
	glass.albedo_color=Color("ffde72")
	glass.emission_enabled=true
	glass.emission=Color("ff9c26")
	glass.emission_energy_multiplier=.7
	match who:
		5:_brood()
		8:_office()
		11:_bend()
	primitive.clear()
	colour.clear()
	pose(0.,0.)

func pose(seconds:float,power:float):
	var u=seconds*1.82
	match subject:
		5:
			var peek=smoothstep(-.9,.4,cos(u))
			head.rotation=Vector3(.14+.33*(1.-peek),.59+.21*sin(u),-.085+.077*cos(u*2.))
			eyes.scale.y=.08+.92*smoothstep(-1.,-.978,sin(2.*u-.02))
			chick.position.y=.318+.287*peek+.018*sin(5.*u)
			chick.rotation.y=-.31+.5*sin(u*.5)
			shell.rotation.z=.144*sin(3.*u)*(.85-.51*peek)
			blossom.rotation.z=.12*sin(u)
		8:
			celestial.rotation.z=.088*sin(u*.4)
			hand.rotation.z=-seconds*.583
			clerk.position.y=.426+.035*sin(u)
			clerk.rotation.y=.72*sin(u*.5)
			banner.rotation.z=.07+.21*sin(2.*u)
			glass.emission_energy_multiplier=.54+power*(.27+.14*sin(u*2.))
			for i in vapor.size():
				var v=fposmod(u*.24+i*.34,1.)
				vapor[i].position=Vector3(-.388+.186*v+.039*sin(u+4.*v),1.303+.202*v,-.11)
				vapor[i].scale=Vector3.ONE*(.2+.89*sin(v*PI))
		11:
			paddle.rotation.z=-.63*u
			ripples.position.x=.029*sin(u*.97)
			ripples.position.z=.021*sin(u*1.39)
			banner.rotation.z=.123*sin(3.*u)
			var jump=fposmod(seconds*.47+.51,1.)
			var k=clampf((jump-.165)/.706,0.,1.)
			carp.position=Vector3(lerpf(.412,-.20,k),.121+.403*sin(k*PI),.538+.056*sin(k*PI))
			carp.rotation.z=-atan(2.3*cos(k*PI))
			carp.scale=Vector3.ONE*maxf(.03,smoothstep(0.,.13,minf(k,1.-k)))
			carp.visible=jump>.165 and jump<.871
			var splash=fposmod(jump-.838,1.)
			drops.visible=splash<.263
			drops.scale=Vector3.ONE*maxf(.03,sin(splash*PI/.263))

func _part(at,label,lit=false,under=self):
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=paint
	arrays[Mesh.ARRAY_INDEX]=index
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var node=MeshInstance3D.new()
	node.name=label
	node.mesh=mesh
	node.material_override=glass if lit else timber
	if lit:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	under.add_child(node)
	node.position=at
	points=PackedVector3Array()
	normals=PackedVector3Array()
	paint=PackedColorArray()
	index=PackedInt32Array()
	return node

func _stamp(kind:int,at:Vector3,size:Vector3,c:String,axes=Basis.IDENTITY):
	if not primitive.has(kind):
		var mesh
		if kind==0:mesh=BoxMesh.new()
		elif kind<0:
			mesh=SphereMesh.new()
			mesh.radial_segments=(12 if small else 18) if kind==-2 else ((5 if small else 6) if kind==-3 else (7 if small else 10))
			mesh.rings=(6 if small else 9) if kind==-2 else (2 if kind==-3 else (3 if small else 4))
		else:
			mesh=CylinderMesh.new()
			mesh.radial_segments=kind
			mesh.rings=0
			mesh.height=1.
		primitive[kind]=mesh.get_mesh_arrays()
	var arrays=primitive[kind]
	var old=points.size()
	points.append_array(Transform3D(axes*Basis.from_scale(size),at+origin)*arrays[Mesh.ARRAY_VERTEX])
	var n:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	if kind<0:
		var inv=axes*Basis.from_scale(Vector3.ONE/size)
		for v in n:normals.append((inv*v).normalized())
	else:normals.append_array(Transform3D(axes,Vector3.ZERO)*n)
	if not colour.has(c):colour[c]=Color(c)
	var swatch=PackedColorArray()
	swatch.resize(n.size())
	swatch.fill(colour[c])
	paint.append_array(swatch)
	var f:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	for j in f:index.append(old+j)

func _box(x,y,z,w,h,d,c,roll=0.,pitch=0.,yaw=0.):
	_stamp(0,Vector3(x,y,z),Vector3(w,h,d),c,Basis.from_euler(Vector3(pitch,yaw,roll)))

func _oval(x,y,z,w,h,d,c,roll=0.):
	_stamp(-2 if maxf(w,h)>.225 else (-3 if maxf(w,h)<.084 else -1),Vector3(x,y,z),Vector3(w,h,d),c,Basis(Vector3.BACK,roll))

func _coin(x,y,z,width,depth,c,count=12):
	_stamp(count,Vector3(x,y,z),Vector3(width,depth,width),c,Basis(Vector3.RIGHT,PI*.5))

func _stick(a:Vector3,b:Vector3,r,c,sides=7):
	var line=b-a
	_stamp(sides,(a+b)*.5,Vector3(r,line.length(),r),c,Basis(Quaternion(Vector3.UP,line.normalized())))

func _disk(x,y,z,w,h,c):
	_stamp(32 if small else 44,Vector3(x,y,z),Vector3(w,h,w),c)

func _face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,hue:String,axis:Vector3):
	var n=(c-a).cross(b-a).normalized()
	var back=n.dot(axis)<0.
	if back:n=-n
	var k=points.size()
	for v in [a,b,c,d]:
		points.append(v)
		normals.append(n)
		paint.append(Color(hue))
	for i in ([0,2,1,2,0,3] if back else [0,1,2,2,3,0]):
		index.append(k+i)

func _flower(x,y,z,r,hue):
	for j in 6:
		var a=TAU*j/6.
		_oval(x+r*.563*cos(a),y+r*.54*sin(a),z,r*.889,r*.52,r*.458,hue,a)
	_oval(x,y,z+r*.23,r*.821,r*.82,r*.482,GOLD)

func _tuft(x,y,z,k):
	for j in 3:
		var a=(j-1)*.813
		_oval(x+.051*k*sin(a),y+.042*k*cos(a),z,.047*k,.146*k,.045*k,[GRASS,LEAF,PINE][j],-a)

func _egg():
	# The cuts rise alternately to make a cracked shell. Cream inner faces
	# and a small lip at the edge give the half-shell a real thickness.
	for j in 20:
		var a=j*TAU/20.
		var b=(j+1)*TAU/20.
		var axis=Vector3(sin(a),0.,cos(a))
		var other=Vector3(sin(b),0.,cos(b))
		var last=axis*.043
		var end=other*.043
		for i in 5:
			var r=[.113,.19,.229,.239,.233][i]
			var y=[.019,.077,.154,.231,.243][i]
			var u=axis*r+Vector3.UP*(y+(.077 if i==4 and j%2 else .0))
			var v=other*r+Vector3.UP*(y+(.077 if i==4 and j%2==0 else .0))
			_face(last,u,v,end,CREAM if i==0 else MILK,axis)
			if i==4:
				_face(u,u-axis*.019,v-other*.019,v,RIM,Vector3.UP)
				_face(u-axis*.019,axis*.171+Vector3.UP*.041,other*.171+Vector3.UP*.041,v-other*.019,CREAM,-axis)
			last=u
			end=v
		if j%3==0:_oval(.23*sin(a),.179,.23*cos(a),.034,.043,.034,"e7ad73")

func _brood():
	_disk(0,.026,0,1.936,.048,"528441")
	_disk(0,.065,0,1.903,.058,"96c357")
	for i in 17:
		var a=i*TAU/17.
		_oval(.838*cos(a),.115,.838*sin(a),.191,.073,.184,[LEAF,GRASS,"bfd25d"][i%3])
	for j in 6:
		var a=.276+1.047*j
		_tuft(.79*cos(a),.143,.79*sin(a),1.05)
		if j!=1:_flower(.816*cos(a),.213,.816*sin(a),.074,MILK if j%2 else PINK)
	# Straw nest and the hen's layered, curled tail.
	_oval(.35,.134,.307,.496,.138,.49,"d49646")
	_oval(.35,.146,.307,.395,.111,.395,"c0732f")
	for j in 19:
		var a=j*TAU/19.
		_box(.349+.242*cos(a),.137+.015*(j%3),.307+.235*sin(a),.052,.063,.143,[OAK,GOLD,RIM][j%3],.21,0.,-a)
	for j in 3:
		_oval(-.46+.122*j,.663+.04*j,-.324-.058*j,.27,.497,.163,[CREAM,MILK,"ffc277"][j],.74-.244*j)
	_oval(-.264,.484,-.054,.854,.743,.798,CREAM)
	_oval(-.245,.557,-.028,.838,.729,.781,MILK)
	for j in 3:
		_oval(-.498-.042*j,.448+.058*j,.221-.029*j,.34,.166,.236,[CREAM,"ffe7b6","fff1d7"][j],-.572)
	for i in 2:
		_oval(-.502+.435*i,.155,.162,.221,.132,.262,OAK)
	_oval(-.259,.817,-.002,.704,.184,.68,edging)
	_oval(-.258,.855,-.013,.706,.202,.696,sash)
	_oval(-.428,.753,.323,.149,.317,.092,sash,-.6)
	_oval(-.286,.76,.354,.122,.298,.076,sash,.156)
	_oval(-.349,.833,.322,.171,.143,.138,edging)
	_flower(-.35,.835,.412,.071,MILK)
	_part(Vector3.ZERO,"HenAndMeadow")
	# Hood, scalloped hem, soft cheeks and comb follow the same hinge.
	_oval(0,.172,0,.73,.662,.688,MILK)
	_oval(0,.258,-.105,.775,.609,.667,sash)
	_oval(0,.428,.059,.704,.19,.587,sash)
	for i in range(-5,6):
		var a=i*.26
		_oval(.336*sin(a),.402-.007*absf(sin(a)),.058+.279*cos(a),.107,.089,.096,CREAM)
	for i in range(-3,4):
		var a=i*.556
		_oval(.333*sin(a),.354,-.109-.281*cos(a),.055,.059,.047,MILK)
	for i in 3:
		_oval(0,.553+(i%2)*.036,-.143+i*.135,.139,.209,.167,RED)
	for s in [-1.,1.]:
		_oval(.238*s,.093,.269,.121,.074,.043,PINK)
		_oval(.325*s,.216,.052,.09,.18,.118,sash)
		_oval(.368*s,.177,.089,.056,.065,.053,MILK)
	_oval(0,.026,.337,.095,.154,.09,RED)
	for s in [-1,1]:
		_oval(.096*s,.248,-.425,.179,.103,.107,sash,.43*s)
		_oval(.074*s,.14,-.411,.091,.237,.059,sash,.47*s)
	_oval(0,.214,-.443,.117,.103,.088,edging)
	_oval(0,.085,.373,.156,.075,.124,OAK)
	_oval(0,.12,.38,.173,.094,.16,GOLD)
	head=_part(Vector3(-.203,.802,.002),"Mother")
	for s in [-1.,1.]:
		_oval(.166*s,0,.303,.069,.1,.055,EYE)
		_oval(.166*s+.011,.017,.331,.022,.025,.012,SNOW)
	eyes=_part(Vector3(0,.185,0),"Blink",false,head)
	_egg()
	shell=_part(Vector3(.35,.174,.303),"BrokenEgg")
	_oval(0,-.097,0,.319,.293,.31,GOLD)
	_oval(0,.047,0,.399,.346,.368,HONEY)
	for s in [-1,1]:
		_oval(.167*s,-.076,.032,.118,.166,.082,"ffbe38",s*.78)
		_oval(.085*s,.074,.161,.039,.057,.036,EYE)
		_oval(.085*s+.004,.081,.18,.013,.014,.013,MILK)
		_oval(.118*s,.028,.148,.056,.032,.017,PINK)
		_oval(.024*s,.217,0,.051,.116,.057,GOLD,-s*.421)
	_oval(0,.019,.195,.089,.046,.081,WOOD)
	_oval(0,.037,.199,.098,.044,.088,OAK)
	chick=_part(Vector3(.343,.588,.31),"Hatchling")
	for i in 4:
		var p=Vector3(.079*(i-1),.371+.101*i,.075*sin(i*2.))
		_stick(Vector3.ZERO,p,.026,PINE)
		for s in [-1,1]:_oval(p.x+.058*s,p.y-.114,p.z,.159,.063,.076,GRASS,.51*s)
		_flower(p.x,p.y,p.z,.105,MILK if i%2 else "ffbaa3")
	blossom=_part(Vector3(.335,.117,-.466),"HerbalBouquet")
func _spark(x,y,z,r,c):
	for j in 4:
		var a=j*PI*.5
		_oval(x+r*.314*cos(a),y+r*.313*sin(a),z,r*1.329,r*.472,r*.644,c,a)

func _fir(x,y,z,h):
	_stick(Vector3(x,y,z),Vector3(x,y+h*.723,z),.082,BARK)
	for j in 3:
		_oval(x,y+h*(.454+j*.196),z,h*(.617-.107*j),h*.569,h*(.581-.094*j),[PINE,"469456","78b642"][j])
		_oval(x,y+h*(.499+j*.196),z+h*(.287-.056*j),h*.076,h*.084,h*.077,RIM)

func _shutter(x,z):
	_box(x,.543,z,.173,.402,.048,DARK)
	for j in 4:_box(x,.402+j*.092,z+.032,.149,.073,.042,SEA)
	_box(x,.336,z+.011,.247,.044,.137,OAK)

func _office():
	_disk(0,.042,0,1.942,.079,NIGHT)
	_disk(0,.088,0,1.923,.023,"3e777a")
	for j in 26:
		var a=j*TAU/26.
		_oval(.895*cos(a),.111,.895*sin(a),.06,.025,.062,RIM if j%2==0 else SKY)
	for i in 4:
		_box(.063*sin(3.*i),.116,.448+.126*i,.376-.025*i,.027,.105,["c18a56","eaac67"][i%2],0,0,.128*cos(i*3.))
	_fir(-.708,.113,-.192,.647)
	_fir(.606,.114,-.485,.507)
	_fir(.553,.117,.356,.407)
	_tuft(.694,.135,.178,.873)
	# A miniature cutaway office, with a recessed lit opening around the desk.
	_box(0,.172,-.097,1.216,.118,.889,WOOD)
	_box(0,.243,-.097,1.164,.11,.848,OAK)
	_box(0,.564,-.298,1.12,.619,.427,BONE)
	_box(0,.341,.051,.568,.197,.402,BARK)
	for s in [-1.,1.]:
		_box(s*.423,.566,.093,.267,.583,.417,CREAM)
		_shutter(s*.423,.309)
		_box(s*.565,.546,-.103,.059,.618,.901,BARK)
		for j in 3:
			_box(.589*s,.556,-.347+j*.226,.023,.509,.032,WOOD)
		_box(.281*s,.547,.298,.053,.572,.07,BARK)
		for z in [-.488,.298]:
			_box(s*.552,.573,z,.072,.741,.079,WOOD)
			_box(s*.552,.274,z,.096,.054,.101,RIM)
		for j in 4:
			_box(.323*s,.423+j*.082,-.517,.291,.068,.052,SEA)
		_box(.318*s,.276,-.544,.348,.051,.089,WOOD)
	_box(0,.479,-.537,.297,.529,.056,BARK)
	_box(0,.441,-.575,.226,.444,.036,RED)
	_oval(.072,.452,-.607,.037,.039,.036,BRASS)
	_box(0,.422,.279,.627,.045,.243,PEEL)
	for i in 3:
		_box(-.145,.461+i*.028,.326,.13,.022,.102,[SEA,CREAM,RED][i],0,0,.092*i)
	_box(.053,.453,.355,.162,.015,.093,MILK,0,0,.19)
	_box(.191,.468,.294,.061,.081,.067,TEAL)
	_stick(Vector3(.191,.461,.297),Vector3(.236,.6,.293),.018,BRASS)
	_oval(.241,.604,.287,.038,.116,.025,MILK,-.4)
	# Spreading blue slate roof, eaves and the little dial above the desk.
	_box(0,.837,-.076,1.32,.067,1.042,BARK)
	for s in [-1,1]:
		for i in 3:
			var z=-.071+s*(.083+.171*i)
			var y=1.085-.087*i
			_box(0,y-.031,z,1.291,.089,.207,NIGHT,0,.468*s)
			for j in 11:
				_box((j-5)*.119,y+.017,z,.114,.048,.198,["296277","377784","326d80"][(j+i)%3],0,.468*s)
		_box(0,.831,-.077+.538*s,1.34,.069,.064,OAK)
		_oval(.649*s,1.149,-.073,.087,.103,.088,GOLD)
		_box(.184*s,1.022,.441,.482,.084,.221,SEA,-s*.71)
		_box(.186*s,1.028,.564,.469,.038,.036,HONEY,-s*.71)
	_stick(Vector3(-.639,1.143,-.071),Vector3(.639,1.143,-.071),.094,NIGHT)
	_coin(0,.963,.476,.317,.089,BARK,20)
	_coin(0,.963,.53,.28,.029,BRASS,20)
	_coin(0,.963,.553,.226,.028,MILK,20)
	for j in 4:
		_oval(.09*sin(j*PI*.5),.963+.09*cos(j*PI*.5),.574,.02,.021,.016,WOOD)

	_stick(Vector3(0,.96,.58),Vector3(-.044,.981,.58),.021,NIGHT)
	_box(-.39,1.091,-.11,.162,.37,.208,"a7462f")
	for i in 3:_box(-.39,1.11+i*.076,-.11,.167,.024,.212,PEEL)
	_box(-.39,1.307,-.11,.203,.071,.253,RIM)
	# Night watch lamp, with a small engraved base.
	_stick(Vector3(-.568,.104,.445),Vector3(-.568,.856,.445),.043,NIGHT)
	_disk(-.568,.16,.445,.129,.104,BARK)
	_disk(-.568,.239,.445,.087,.049,GOLD)
	_disk(-.568,.704,.445,.168,.048,BRASS)
	_disk(-.568,.892,.445,.217,.047,NIGHT)
	_oval(-.568,.926,.445,.167,.099,.165,SEA)
	_oval(-.568,.984,.445,.054,.071,.055,BRASS)
	_stick(Vector3(-.548,1.168,-.317),Vector3(.554,1.168,-.317),.025,NIGHT)
	for s in [-1.,1.]:
		_box(s*.291,.226,.363,.078,.083,.073,BARK)
		_oval(s*.291,.281,.364,.078,.073,.069,RIM)
	_tuft(.332,.112,.569,1.038)
	_tuft(-.377,.113,.426,.974)
	_flower(.331,.224,.581,.072,RIM)
	_flower(-.419,.191,.486,.059,MILK)
	_box(0,.274,.341,.388,.111,.035,SEA)
	for j in 3:
		_box(.079*(j-1),.264,.364,.044,.044,.019,HONEY,.78)
	_box(0,.319,.362,.297,.014,.018,RIM)
	_stick(Vector3(-.318,1.161,-.311),Vector3(-.139,1.161,-.311),.025,SEA)
	_stick(Vector3(.453,.883,-.354),Vector3(.453,1.319,-.354),.029,BRASS)
	_stick(Vector3(.544,.977,.082),Vector3(.544,1.384,.082),.024,OAK)
	_part(Vector3.ZERO,"WatchOffice")
	_stick(Vector3.ZERO,Vector3(.057,.062,.0),.021,NIGHT)
	_oval(0.,0.,.016,.026,.027,.027,RUBY)
	hand=_part(Vector3(0,.96,.592),"ClockHand")
	_box(0,.577,-.07,.543,.509,.078,MILK)
	for s in [-1.,1.]:
		_box(.596*s,.564,-.102,.011,.318,.376,MILK)
		_box(.415*s,.582,.336,.12,.227,.011,MILK)
	_oval(-.568,.797,.445,.128,.169,.13,MILK)
	_part(Vector3.ZERO,"Lamplight",true)
	# A clerk in a matching cap, looking up from the appointment book.
	_oval(0,.045,0,.169,.183,.163,SEA)
	_oval(0,.131,.001,.226,.227,.216,"ffbc87")
	_oval(0,.205,-.035,.255,.183,.242,DARK)
	for s in [-1.,1.]:
		_oval(.122*s,.133,0,.055,.059,.055,"f2a679")
		_oval(.048*s,.144,.101,.023,.034,.019,EYE)
		_oval(.064*s,.116,.091,.029,.014,.021,PINK)
		_oval(.079*s,.053,.076,.057,.079,.069,"ffc594",s*.415)
	_oval(0,.235,-.012,.303,.148,.25,sash)
	_oval(0,.225,.085,.255,.038,.144,edging)
	_oval(0,.305,-.009,.051,.052,.048,GOLD)
	clerk=_part(Vector3(0,.426,.173),"LateShift")
	# Crescent milled from brass. Offset inner and outer arcs meet at both tips.
	var out=Vector3(.086,.149,.031)
	var inside=out
	for j in range(1,23):
		var f=float(j)/22.
		var y=.149*cos(f*PI)
		var wave=sin(f*PI)
		var q=Vector3(.086-.261*wave,y,.031)
		var r=Vector3(.086-.151*wave,y,.031)
		var deep=Vector3.FORWARD*.063
		if j==1:
			q.x+=.001
			inside.x+=.003
		if j==22:r.x+=.002
		_face(out,q,r,inside,HONEY,Vector3.BACK)
		_face(out+deep,q+deep,r+deep,inside+deep,GOLD,Vector3.FORWARD)
		_face(out,out+deep,q+deep,q,BRASS,Vector3(-wave,y/.149,0))
		_face(inside,inside+deep,r+deep,r,OAK,Vector3(wave,-y/.149,0))
		out=q
		inside=r
	for v in [Vector3(-.325,.052,.03),Vector3(-.581,.101,0.),Vector3(.146,-.036,0.)]:
		_spark(v.x,v.y,v.z,.058,HONEY)
		_stick(Vector3(v.x,-.192,v.z),v,.012,BRASS)
	celestial=_part(Vector3(.47,1.335,-.364),"CrescentAndStars")
	for i in 4:
		_box(.021+i*.056,-.061-.004*i,0,.064,.131-.008*i,.033,sash,-.048)
	_oval(.117,-.069,.024,.062,.067,.028,CREAM)
	for s in [-1.,1.]:_oval(.063*s+.119,-.067,.023,.05,.015,.034,HONEY,s*.213)
	banner=_part(Vector3(.548,1.356,.085),"NightFlag")
	vapor=[]
	for i in 3:
		_oval(0,0,0,.115,.089,.103,"c4d9d8")
		_oval(.061,.024,.003,.085,.063,.069,MILK)
		vapor.append(_part(Vector3.ZERO,"Wisp"+str(i)))

func _bank(x,z,w,d,land):
	_oval(x,.102,z,w,.152,d,BARK)
	_oval(x,.15,z,w*.991,.154,d,land)
	_oval(x,.192,z,w*.91,.099,d*.9,LEAF)

func _flow(a:Vector2,b:Vector2,w,shade):
	var v=Vector3(a.x,.114,a.y)
	var d=Vector3(b.x,.114,b.y)
	_stick(v,d,w,shade,7)
	for q in [v,d]:_oval(q.x,q.y,q.z,w,w,w,shade)

func _bend():
	_disk(0,.043,0,1.938,.081,"24777f")
	_disk(0,.093,0,1.891,.034,RIVER)
	# The stream forks around a low island. Shallow teal streaks follow
	# the bends, and brass guide pins support the boxed-in wheel axle.
	_bank(-.338,-.466,.769,.544,GRASS)
	_bank(.458,-.36,.749,.641,PINE)
	_bank(.665,.148,.414,.535,GRASS)
	_bank(-.493,-.102,.44,.361,PINE)
	_bank(-.58,.478,.334,.347,GRASS)
	_fir(-.518,.159,-.535,.516)
	_fir(-.277,.215,-.589,.657)
	_fir(.477,.173,-.469,.834)
	_fir(.682,.19,-.275,.515)
	for i in 3:
		_tuft(.578+.098*i,.227,.138-.136*i,.93)
		_flower(.572+i*.079,.292,.221-.126*i,.053,MILK if i%2 else GOLD)
	_tuft(-.598,.193,.505,.92)
	_tuft(-.454,.207,-.279,1.308)
	_flower(-.569,.254,.588,.076,HONEY)
	for j in 9:
		var a=.286+j*.722
		var x=.867*cos(a)
		var z=.867*sin(a)
		if z<.52:
			_oval(x,.127,z,.171,.126,.129,["887958","759595","557574"][j%3])
			_oval(.92*x,.137,.93*z,.096,.071,.085,"a6c6ae")
	_part(Vector3.ZERO,"Riverbanks")
	for j in 23:
		var a=.214+j*.725
		var x=.485*sin(a)+.109*cos(a*3.)
		var z=.682+.141*cos(2.*a)
		_oval(x,.111,z,.046+.063*absf(cos(a)),.012,.02,SKY if j%3 else MILK)
	for s in [-1.,1.]:
		for j in 7:
			var z=-.823+j*.185
			var x=.033+.049*sin(7.*z)+s*.038+maxf(0.,z+.2)*s*.636
			if z>-.2:x+=.104
			_flow(Vector2(x,z),Vector2(x+.018*s,z+.08),.017,SKY)
	for i in 10:
		var a=i*TAU/10.
		_oval(-.347+.114*cos(a),.121,.291+.113*sin(a),.069,.023,.029,MILK if i%2 else SKY,a)
	ripples=_part(Vector3.ZERO,"Eddies")
	# Curved timber footbridge with two lacquered rails, copper studs
	# and twin piers on each bank.
	for j in 10:
		var a=j/9.
		var x=.034+(a-.5)*.948
		var y=.327+.114*sin(a*PI)
		_box(x,y,-.332,.112,.055,.308,RIM if j%2 else OAK,.341*cos(a*PI))
		for s in [-1.,1.]:
			var z=-.332+s*.142
			_box(x,y-.057,z,.118,.078,.054,BARK,.341*cos(a*PI))
			var dx=.948/9.
			var dy=.114*(sin((a+1./9.)*PI)-sin(a*PI))
			if j!=9:_stick(Vector3(x,y+.179,z),Vector3(x+dx,y+.179+dy,z),.036,RED,8)
			if j%3==0:
				_box(x,y+.083,z,.045,.231,.049,RED)
				_oval(x,y+.209,z,.076,.074,.074,BRASS)
			if j in [1,8]:_box(x,.267,z,.087,.207,.081,BARK)
	# Upright, shaft and woven streamer's short arm.
	_box(-.337,.368,.057,.121,.507,.098,BARK)
	_stick(Vector3(-.337,.48,-.202),Vector3(-.337,.48,.473),.086,WOOD)
	_stick(Vector3(-.579,.214,-.084),Vector3(-.579,1.294,-.084),.037,BARK)
	_stick(Vector3(-.608,1.237,-.084),Vector3(-.167,1.237,-.084),.029,BRASS)
	_oval(-.579,1.31,-.084,.088,.082,.086,GOLD)
	_box(-.336,.134,.064,.237,.061,.156,WOOD)
	for i in 3:
		_oval(.387+i*.052,.129,.434+i*.082,.037,.067,.048,SKY)
	_part(Vector3.ZERO,"BridgeAndSpindle")
	for j in 12:
		var a=j*TAU/12.
		var b=(j+1)*TAU/12.
		var r=Vector3(cos(a),sin(a),0.)
		var q=Vector3(cos(b),sin(b),0.)
		for side in [-1.,1.]:
			var z=.114*side
			_stick(.324*r+Vector3.BACK*z,.324*q+Vector3.BACK*z,.053,WOOD,8)
			if j%2==0:_stick(Vector3.BACK*z,.344*r+Vector3.BACK*z,.035,RIM,8)
			_oval(.326*r.x,.326*r.y,.135*side,.038,.04,.038,HONEY)
		_box(.342*r.x,.342*r.y,0,.089,.031,.241,[PEEL,OAK,"ca7d42"][j%3],a+.156)
	_coin(0,0,0,.143,.315,BARK)
	_coin(0,0,.172,.104,.04,BRASS,8)
	_coin(0,0,.201,.058,.04,SEA,8)
	paddle=_part(Vector3(-.337,.48,.259),"WaterWheel")
	# Lucky fish streamer sewn around the windward edge.
	for i in 6:
		_box(.021+i*.053,-.077,0,.056,.143,.035,sash)
		if i%2==0:_oval(.022+i*.053,-.043,.026,.023,.026,.013,HONEY)
	_box(.013,-.079,0,.024,.173,.047,edging)
	_oval(.091,-.079,.018,.057,.054,.024,MILK)
	_oval(.086,-.082,.036,.024,.025,.014,EYE)
	for s in [-1.,1.]:_oval(.322,-.081+.037*s,0,.149,.051,.041,sash,s*.451)
	banner=_part(Vector3(-.564,1.22,-.074),"FishStreamers")
	_oval(0,0,0,.313,.148,.128,PAPER)
	_oval(-.088,.001,0,.155,.134,.119,RED)
	_oval(.041,.028,0,.099,.115,.121,RUBY)
	for s in [-1.,1.]:
		_oval(.149,.041*s,0,.13,.047,.078,RED,s*.621)
		_oval(-.111,.013,.057*s,.034,.037,.024,EYE)
		_oval(-.116,.021,.067*s,.011,.012,.012,MILK)
		_oval(.004,-.029,.067*s,.084,.042,.039,OAK,-.323)
	carp=_part(Vector3.ZERO,"ScarletCarp")
	for j in 9:
		var a=TAU*j/9.
		_oval(.142*cos(a),.089+.033*sin(3.*a),.093*sin(a),.026,.096,.033,MILK if j%2 else SKY,-.646*cos(a))
	drops=_part(Vector3(-.199,.108,.544),"Spray")
