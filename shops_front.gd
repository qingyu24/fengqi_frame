extends RefCounted
## Two entrances on the oven street, aligned with the walkable thresholds.
## Bake local parts into one indexed, tinted mesh per articulated part so
## details such as the postmark or threads on a parcel do not cost draws.
const BEAM="633a31"
const CEDAR="965039"
const PEEL="c87944"
const HONEY="eca552"
const BRASS="ffbf4d"
const SUN="ffdd82"
const BONE="ffedbe"
const STONE="bf8d64"
const PAPER="fff3da"
const RED="c74036"
const RUBY="eb5439"
const INK="153944"
const TEAL="216968"
const AQUA="309289"
const JADE="6db388"
const NIGHT="382834"
const POST=Vector3(-5.99,0,-3.59)
const SHOP=Vector3(4.45,0,-3.58)
var primitive={}
var colour={}
var origin=Vector3.ZERO
var points=PackedVector3Array()
var normals=PackedVector3Array()
var paint=PackedColorArray()
var index=PackedInt32Array()
var post_door:MeshInstance3D
var shop_door:MeshInstance3D
var pennant:MeshInstance3D
var glass=StandardMaterial3D.new()
var timber=StandardMaterial3D.new()
var elapsed=0.
var light_on=false
var small=false

func build(t):
	small=t.compact
	timber.vertex_color_use_as_albedo=true
	timber.vertex_color_is_srgb=true
	timber.roughness=.88
	timber.metallic_specular=.16
	glass.albedo_color=Color("ffdc8b")
	glass.emission_enabled=true
	glass.emission=Color("ffb345")
	glass.emission_energy_multiplier=.29
	_post(t)
	_shop(t)
	_night_sign(t)
	primitive.clear()
	colour.clear()

func pose(_t,dt,post_near,store_near,night):
	if not is_instance_valid(post_door):return
	elapsed=fmod(elapsed+dt,TAU*20.)
	var k=1.-exp(-8.*dt)
	post_door.rotation.y=lerpf(post_door.rotation.y,1.41*smoothstep(.09,.95,post_near),k)
	shop_door.rotation.y=lerpf(shop_door.rotation.y,-1.39*smoothstep(.09,.95,store_near),k)
	pennant.rotation.z=.04+.086*sin(elapsed*2.4)+.033*cos(elapsed*3.7)
	var late=_t.game.clock>=preload("res://counter_keeper.gd").CLOSE
	if lantern.visible!=late:
		pennant.visible=not late
		lantern.visible=late
		paper.visible=late
	if late:
		lantern.rotation.z=.091*sin(elapsed*2.4)+.035*cos(elapsed*3.7)
		paper.rotation.z=lantern.rotation.z
		lantern_glass.emission_energy_multiplier=1.21+.16*sin(elapsed*4.1)+.28*store_near
	if light_on!=night:
		light_on=night
		glass.emission_energy_multiplier=1.55 if night else .29

func _finish(t,at,label,roof=false,lit=false):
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
	t.add_child(node)
	node.position=at
	if roof:node.add_to_group("shore_cover")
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
			mesh.radial_segments=7 if small else 10
			mesh.rings=3 if small else 4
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
	_stamp(-1,Vector3(x,y,z),Vector3(w,h,d),c,Basis(Vector3.BACK,roll))

func _coin(x,y,z,width,depth,c,count=12):
	_stamp(count,Vector3(x,y,z),Vector3(width,depth,width),c,Basis(Vector3.RIGHT,PI*.5))

func _stick(a:Vector3,b:Vector3,r,c,sides=7):
	var line=b-a
	_stamp(sides,(a+b)*.5,Vector3(r,line.length(),r),c,Basis(Quaternion(Vector3.UP,line.normalized())))

func _arch(x,y,z,r,thick,d,c):
	for j in 12:
		var a=(j+.5)*PI/12.
		_box(x+r*cos(a),y+r*sin(a),z,thick,(r+thick*.5)*.27,d,c,a)

func _fan(x,y,z,r,c):
	# Flat semicircle. Unlike a full disk it never crosses the hinge opening.
	var mid=points.size()
	for i in 18:
		var angle=PI*(i-1)/16.
		var scale=0. if i==0 else r
		points.append(origin+Vector3(x+scale*cos(angle),y+scale*sin(angle),z))
		paint.append(Color(c))
		normals.append(Vector3.BACK)
		if i>1:index.append_array(PackedInt32Array([mid,mid+i,mid+i-1]))

func _letter(x,y,z,w):
	var h=w*.63
	_box(x,y,z,w,h,w*.078,BONE)
	_box(x,y,z+.031*w,.94*w,.54*w,.04*w,PAPER)
	for s in [-1,1]:
		_stick(Vector3(x+s*w*.456,y+h*.413,z+.061*w),Vector3(x,y-h*.105,z+.061*w),w*.04,PEEL)
		_stick(Vector3(x+s*w*.45,y-h*.403,z+.056*w),Vector3(x+s*w*.137,y-h*.03,z+.056*w),w*.024,STONE)
	_coin(x,y-.031*w,z+.082*w,w*.201,w*.053,RED)
	_coin(x,y-.028*w,z+.107*w,w*.142,w*.023,RUBY)
	_coin(x,y-.022*w,z+.12*w,w*.06,w*.024,BRASS,6)

func _parcel(x,y,z,w,h,wrap,stripe):
	_box(x,y,z,w,h,w*.66,wrap)
	_box(x,y,z,w+.012,.042,w*.67,stripe)
	_box(x-w*.12,y,z,.045,h+.013,w*.69,stripe)
	_box(x+w*.226,y+h*.22,z+.337*w,w*.248,h*.267,.011,PAPER,.077)
	_box(x+w*.226,y+h*.22,z+.35*w,w*.171,.015,.011,CEDAR,.077)

func _entrance(post):
	var door=TEAL if post else RED
	var beam=INK if post else BEAM
	# An inset floor, side reveals and stocked pigeonholes stay visible
	# through the opened door; the hinge sweeps into the shop.
	_box(0,.105,0,1.194,.134,1.11,STONE)
	_box(0,.177,.015,1.188,.042,1.094,PEEL)
	_box(0,1.07,-1.186,1.192,2.045,.19,NIGHT)
	_box(0,.119,-.68,1.14,.145,1.42,CEDAR)
	for s in [-1,1]:
		_box(s*.541,1.055,-.557,.113,1.941,1.192,CEDAR)
		_box(s*.532,.978,.067,.129,1.81,.175,beam)
		_box(s*.526,.347,.095,.144,.33,.197,door)
		_box(s*.526,.518,.096,.142,.05,.183,HONEY)
		_box(s*.526,1.793,.094,.14,.072,.193,BRASS)
	_box(0,1.64,-1.044,.929,.581,.068,HONEY)
	for j in 3:
		_box(0,.377+j*.365,-.915,1.04,.052,.33,PEEL)
		_parcel(-.214,.522+j*.365,-.911,.403,.237,[STONE,PEEL,HONEY][j],BONE)
		_parcel(.222,.531+j*.365,-.892,.366,.257,[JADE,BONE,RUBY][j],BRASS)
	_box(0,1.789,.041,1.067,.127,.175,beam)
	if post:
		_fan(0,1.778,.025,.514,door)
		_arch(0,1.786,.072,.534,.148,.193,INK)
		_arch(0,1.786,.158,.484,.046,.041,HONEY)
		for i in range(-2,3):
			var a=i*.501
			_stick(Vector3(0,1.823,.128),Vector3(.419*sin(a),1.786+.419*cos(a),.128),.044,INK)
	else:
		_box(0,1.877,.076,1.195,.118,.214,HONEY)
		for i in 8:
			_box((i-3.5)*.124,1.996,.054,.037,.219,.049,BEAM)
		_box(0,2.136,.073,1.196,.099,.192,BEAM)
	# One narrow welcome mat with woven borders.
	_box(0,.051,.634,1.151,.038,.439,door)
	for s in [-1,1]:
		_box(0,.075,.637+s*.153,1.103,.012,.027,BRASS)
		for i in 7:
			_box(.55*s,.072,.64+(i-3)*.053,.098,.02,.02,BONE)
		_box(.46*s,.075,.635,.027,.015,.348,BONE)

func _moving_door(t,post):
	var s=1. if post else -1.
	var col=TEAL if post else RED
	var shade=INK if post else BEAM
	var bright=AQUA if post else RUBY
	origin=Vector3(.473*s,0,0)
	_box(0,.984,0,.946,1.541,.099,col)
	for j in 5:
		_box((j-2)*.167,.549,.06,.155,.615,.027,bright if j%2 else col)
	_box(0,1.318,.066,.712,.644,.061,shade)
	_box(0,1.318,.098,.61,.531,.021,"fac66d")
	for j in [-1,1]:
		_box(j*.101,1.318,.116,.027,.562,.028,shade)
		_box(0,.557+j*.255,.074,.761,.052,.046,shade)
		_box(.38*j,.583,.076,.051,.56,.045,shade)
		_box(-.378*s,.985+j*.51,.092,.195,.064,.064,HONEY)
	_box(0,1.318,.12,.63,.031,.036,shade)
	_box(0,.903,.092,.787,.076,.062,shade)
	_box(.381*s,.922,.109,.104,.227,.051,HONEY)
	_oval(.381*s,.963,.162,.104,.107,.1,BRASS)
	if post:
		_box(0,.742,.101,.349,.101,.071,HONEY)
		_box(0,.749,.143,.286,.041,.021,BEAM)
	var hinge=(POST if post else SHOP)+Vector3(-.473*s,0,.004)
	origin=Vector3.ZERO
	return _finish(t,hinge,"PostDoor" if post else "GeneralStoreDoor")

# Shuttered side windows and timber framing remain visible in photo mode.
func _cladding(post):
	var trim=TEAL if post else BEAM
	var stripe=AQUA if post else PEEL
	var mid=.116 if post else .786
	var span=2. if post else 2.219
	var back=-2.872 if post else -3.74
	var tail=-2.018 if post else -2.539
	var depth=1.721 if post else 2.381
	var top=2.412 if post else 2.637
	for side in [-1.,1.]:
		var x=mid+side*span
		_box(x,1.255,back,.126,2.551,.142,trim)
		_box(mid+side*.809,1.255,back,.102,2.551,.119,trim)
		for y in [.21,.61,top]:
			_box(x,y,tail,.111,.132,depth,trim)
		_box(x-side*.063,1.53,tail,.245,1.156,1.165,trim)
		for j in 6:
			_box(x+.073*side,1.53,tail-.44+.175*j,.067,1.06,.171,stripe if j%2 else trim)
		for y in [1.108,1.955]:
			_box(x+.106*side,y,tail,.05,.072,1.127,BRASS)
		_box(x+.109*side,.978,tail,.163,.124,1.347,trim)
		_box(mid+side*1.369,1.459,back,.813,1.108,.139,trim)
		for j in 5:
			_box(mid+side*1.369,1.109+j*.18,back-.062,.697,.161,.106,stripe)
		_box(mid+side*1.369,.923,back-.095,.989,.098,.194,trim)
		_box(mid+side*1.369,2.025,back-.137,.989,.101,.39,PEEL,0,-.218)
	for y in [.21,.61,top]:_box(mid,y,back,span*2.,.132,.113,trim)
	_box(mid,1.091,back-.061,1.071,1.958,.143,trim)
	for j in 6:
		_box(mid+(j-2.5)*.153,1.079,back-.14,.147,1.85,.072,PEEL if j%2 else CEDAR)
	_box(mid,1.919,back-.193,1.044,.111,.105,BEAM)
	_box(mid,.386,back-.193,1.044,.111,.105,BEAM)
	_box(mid,1.152,back-.193,.12,1.717,.104,BEAM,-.51)
	_oval(mid+.378,1.047,back-.224,.114,.111,.111,BRASS)
	for j in 2:_box(mid,.071+j*.092,back-.255,1.46-.2*j,.121,.989-.36*j,STONE)
	if post:
		_box(1.855,.321,-.596,.139,.641,.972,TEAL)
		_box(-1.854,.321,-.596,.139,.641,.972,TEAL)
		_box(1.855,2.417,-.596,.139,.13,1.051,INK)
		_box(-1.854,2.417,-.596,.139,.13,1.051,INK)
	else:
		_box(-1.462,2.53,-.747,.142,.217,1.757,BEAM)
		_box(-1.479,.307,-.754,.092,.515,1.512,CEDAR)
		for i in 3:_box(-1.502,1.417,-.382-.448*i,.122,2.173,.1,BEAM)
		_box(-1.512,.957,-.789,.147,.11,1.437,BEAM)
		_box(-1.512,1.991,-.789,.147,.11,1.437,BEAM)
		_box(-1.471,2.637,-.6,.121,.24,1.771,PEEL)
		_box(.522,2.637,-.6,.121,.24,1.771,PEEL)

func _post(t):
	_cladding(true)
	_entrance(true)
	_box(.116,1.31,-1.997,3.998,2.58,1.739,BONE)
	for s in [-1,1]:
		var x=1.202*s
		_box(x,1.274,-.674,1.238,2.54,1.338,BONE)
		_box(x,.417,.005,1.242,.685,.11,TEAL)
		_box(x,.763,.092,1.28,.113,.171,AQUA)
		_box(x,.134,.089,1.391,.202,.219,STONE)
		for j in 5:
			_box(x+(j-2)*.227,.456,.076,.031,.459,.051,AQUA)
		_box(s*1.823,1.293,.038,.192,2.461,.224,INK)
		_box(s*1.824,.268,.079,.239,.367,.29,TEAL)
		_box(s*1.824,2.387,.087,.23,.114,.28,BRASS)
		# Traditional red, white and blue striped post on each pilaster.
		for j in 12:
			_box(s*1.824,.488+j*.157,.151,.135,.158,.035,[RED,BONE,TEAL,BONE][j%4])
		_box(x,1.32,.04,.962,.929,.133,INK)
		_fan(x,1.753,.053,.45,INK)
		_arch(x,1.756,.078,.422,.118,.144,INK)
		_box(x,1.478,.138,.06,1.328,.04,TEAL)
		_box(x,1.728,.137,.893,.066,.047,TEAL)
		_box(x,1.309,.137,.893,.048,.048,TEAL)
		_box(x,.883,.1,1.041,.099,.374,PEEL)
		_box(s*1.78,2.322,.171,.305,.069,.452,TEAL)
		_box(s*1.78,2.02,.36,.071,.608,.061,BEAM)
		for y in [1.82,2.213]:
			_stick(Vector3(s*1.78,y,.364),Vector3(s*1.78,y+.052,.364),.29,HONEY,8)
		_oval(1.78*s,1.785,.36,.097,.101,.097,BRASS)
	_box(.049,2.421,-.421,3.915,.347,.814,BONE)
	_box(0,2.441,.021,3.931,.11,.189,TEAL)
	_box(0,2.545,.03,3.977,.126,.211,INK)
	_box(0,2.518,.141,3.779,.031,.04,BRASS)
	# Stacks on the left sill; letters waiting to be sorted on the right.
	_parcel(-1.33,1.071,.244,.531,.278,PEEL,BONE)
	_parcel(-1.081,1.298,.231,.382,.177,HONEY,RED)
	_letter(1.218,1.092,.19,.523)
	_parcel(-1.289,.291,.433,.793,.521,HONEY,BONE)
	_parcel(-1.347,.715,.421,.65,.321,PEEL,JADE)
	_parcel(-.824,.205,.605,.388,.321,JADE,PAPER)
	_finish(t,POST,"HarbourPost")
	# A slate gable with shingled lips on both slopes. The wax seal is
	# raised above the lintel on a pair of hand-painted brass wings.
	for i in 9:
		var width=3.92-i*.444
		_box(0,2.628+i*.148,-1.619,width,.165,3.356,"eed29a" if i%2 else BONE)
	var angle=.564
	for s in [-1,1]:
		var z=-1.687
		_box(s*1.068,3.211,z,2.553,.171,3.84,INK,-s*angle)
		for j in 7:
			var u=j/7.
			var x=(1.-u)*1.964
			var y=3.967-x*tan(angle)+.026
			_box(x*s,y,z,.466,.119,3.816,[TEAL,"267a77","286e6d"][j%3],-s*angle)
			if not small:
				for k in 9:
					_box(x*s,y+.074,-3.298+k*.38+(j%2)*.144,.38,.028,.016,"1b5559",-s*angle)
		_box(1.046*s,3.189,.219,2.526,.183,.153,INK,-s*angle)
		_box(1.046*s,3.208,.306,2.526,.056,.056,JADE,-s*angle)
		_box(1.001*s,3.063,.092,2.403,.094,.155,HONEY,-s*angle)
		_stick(Vector3(2.076*s,2.538,-3.528),Vector3(2.076*s,2.538,.281),.148,TEAL)
		_coin(2.076*s,2.538,.282,.131,.096,BRASS)
		# Wingtip feathers match the postmark motif.
		for i in 3:
			_box(s*(.817-i*.071),3.052-i*.112,.221,.617-i*.16,.088,.145,PEEL,s*.19)
			_box(s*(.817-i*.071),3.073-i*.112,.249,.617-i*.16,.068,.147,BRASS,s*.19)
	_stick(Vector3(0,3.946,-3.521),Vector3(0,3.946,.262),.206,INK)
	_coin(0,3.946,.254,.171,.121,HONEY,8)
	_coin(0,3.946,.324,.101,.03,BRASS,8)
	_box(0,2.982,.138,1.351,.893,.222,INK)
	_box(0,2.982,.258,1.263,.814,.064,BRASS)
	_letter(0,2.981,.321,1.134)
	# Ridgeline semaphore and an asymmetric capped mail chute.
	_box(1.375,3.43,-2.46,.513,1.331,.611,RED)
	for i in 3:_box(1.375,3.68+i*.124,-2.46,.531,.091,.629,"d2754a")
	_box(1.375,4.113,-2.46,.655,.163,.735,TEAL)
	_box(1.375,4.214,-2.46,.471,.061,.544,INK)
	_stick(Vector3.UP*3.933+Vector3(0,0,-.723),Vector3(0,4.741,-.723),.057,HONEY)
	_oval(0,4.743,-.723,.159,.159,.159,BRASS)
	for j in 7:
		_box(.067+j*.089,4.506-.011*j+.024*sin(j),-.709+.04*sin(j),.1,.3-.011*j,.059,RED,0.,0.,-.29*cos(j))
	_letter(.299,4.51,-.637,.304)
	_finish(t,POST,"WingedPostGable",true)
	for s in [-1,1]:
		var x=1.202*s
		_box(x,1.339,.116,.787,.812,.02,PAPER)
		_fan(x,1.736,.113,.392,PAPER)
		_stick(Vector3(s*1.78,1.867,.364),Vector3(s*1.78,2.22,.364),.234,PAPER,8)
	_fan(0,1.784,.084,.455,PAPER)
	_box(0,1.644,-.988,.882,.465,.048,PAPER)
	_finish(t,POST,"PostWindows",false,true)
	post_door=_moving_door(t,true)

func _shop(t):
	_cladding(false)
	_entrance(false)
	# Set back the broad loft to leave the striped produce stall in front.
	_box(.786,1.401,-2.539,4.438,2.78,2.383,"e9ae63")
	_box(-1.027,1.317,-.817,.942,2.622,1.63,PEEL)
	_box(-.482,2.341,-.627,1.986,.541,1.433,PEEL)
	_box(.551,1.305,-.702,.093,2.541,1.457,BEAM)
	_box(-1.054,1.335,.027,.857,1.639,.228,NIGHT)
	_box(-1.055,.747,.076,.967,1.151,.293,CEDAR)
	_box(-1.055,1.26,.201,.907,.076,.187,HONEY)
	_box(-1.473,1.362,.047,.139,2.669,.231,BEAM)
	_box(-1.471,.271,.067,.182,.456,.298,HONEY)
	_box(-.446,.179,-.257,2.077,.135,.981,PEEL)
	_box(-.443,2.45,.038,2.075,.174,.236,BEAM)
	_box(-.446,2.397,.133,1.989,.046,.166,HONEY)
	_box(-1.059,1.777,.165,.031,.939,.05,HONEY)
	# Bolts of fabric and bands of card on an open shelf.
	for j in 3:
		var x=-1.326+.253*j
		var c=[JADE,RUBY,BRASS][j]
		_stick(Vector3(x,1.276,.236),Vector3(x,1.592,.23),.194,c,10)
		_stick(Vector3(x,1.402,.236),Vector3(x,1.46,.234),.2,BONE,10)
		_stick(Vector3(x,1.582,.231),Vector3(x,1.605,.231),.109,BEAM,10)
	for j in 4:
		var y=.311+j*.182
		var c=[RED,AQUA,BRASS,TEAL][j]
		_box(-1.073,y,.347,.724,.164,.511,c)
		for s in [-1,1]:_box(-1.062+s*.242,y,.611,.049,.151,.021,BONE)
		_box(-1.074,y-.028,.616,.654,.018,.017,BEAM)
	_box(-1.074,.124,.314,.832,.18,.669,BEAM)
	_box(-1.074,1.028,.314,.832,.126,.669,PEEL)
	for j in 3:
		var x=-1.329+j*.254
		var cloth=[BONE,RUBY,JADE][j]
		_stick(Vector3(x,1.137,.215),Vector3(x,1.22,.619),.236,cloth,10)
		_coin(x,1.224,.62,.207,.061,cloth,10)
		_coin(x,1.224,.656,.119,.054,HONEY,10)
		_coin(x,1.224,.685,.067,.022,BEAM,10)
		_stick(Vector3(x,1.188,.469),Vector3(x,1.194,.514),.248,SUN,10)
	# Main sign is a pierced hanging shop medallion.
	_stick(Vector3(-1.418,2.391,.117),Vector3(-1.289,2.391,.683),.072,BEAM)
	_stick(Vector3(-1.418,2.101,.117),Vector3(-1.337,2.391,.559),.051,HONEY)
	for j in 4:
		_box(-.368+j*.241,1.992,.022,.162,.252,.055,TEAL if j%2 else RED)
	_box(1.79,2.108,-1.327,2.334,.982,.122,BEAM)
	for j in 4:_box(.931+j*.535,2.09,-1.267,.038,1.026,.06,HONEY)
	for i in 3:
		_box(.864+i*.942,2.698,-1.435,.129,.293,.371,BEAM)
		_box(.864+i*.942,2.763,-1.443,.197,.083,.382,HONEY)
	_finish(t,SHOP,"TradeHall")
	# A low awning below a high, stepped storehouse roof.
	for j in 9:
		var x=-1.446+j*.237
		var c=BONE if j%2 else AQUA
		_box(x,2.539,-.194,.239,.083,1.47,c,0,.243)
		_box(x,2.296,.515,.235,.147,.081,c)
		_coin(x,2.228,.523,.235,.073,c,10)
		if j%2==0:_coin(x,2.222,.559,.062,.021,HONEY,8)
	# Broad ridged roof with a pair of flared eaves.
	_box(.738,2.871,-2.826,4.551,.287,2.941,BEAM)
	for s in [-1,1]:
		_box(.763,3.364,-3.015+.734*s,4.648,.211,1.846,"344747",0,.532*s)
		for j in 5:
			var z=.171+j*.335
			var y=3.91-z*.589
			_box(.764,y,-3.015+z*s,4.652,.153,.51,["426862","497b6f","436d66"][j%3],0,.532*s)
			for k in 10:
				if small and k%2:continue
				_box(-1.427+k*.438+(j%2)*.182,y+.083,-3.015+z*s,.035,.077,.473,"5b9081",0,.532*s)
		_box(.754,2.922,-3.017+1.639*s,4.724,.18,.181,PEEL)
		_box(.754,2.929,-3.028+1.687*s,4.714,.056,.118,HONEY)
		_box(-.504,2.68,-.608+1.001*s,2.19,.168,.183,BEAM)
	for s in [-1,1]:
		_box(-.498,2.837,-.635+.552*s,2.169,.164,1.293,"46564e",0,.374*s)
		for j in 7:
			_box(-1.349+j*.301,2.921,-.635+.552*s,.282,.106,1.291,["6f9864","749d66","7faa70"][j%3],0,.374*s)
	_stick(Vector3(-1.576,3.128,-.54),Vector3(.597,3.128,-.54),.161,TEAL)
	_stick(Vector3(-1.554,3.904,-3.002),Vector3(3.112,3.904,-3.002),.223,"315d59")
	# A painted wooden fruit basket caught in the front eaves.
	origin.z=.075
	_box(-.403,2.725,.422,1.11,.68,.187,BEAM)
	_box(-.403,2.736,.526,1.027,.589,.053,HONEY)
	_box(-.403,2.736,.562,.955,.511,.033,TEAL)
	_arch(-.409,2.713,.608,.212,.047,.065,HONEY)
	for i in 3:
		_oval(-.558+i*.152,2.775+(i%2)*.078,.661,.218,.207,.159,[RED,BRASS,RUBY][i])
		_oval(-.502+i*.152,2.858+(i%2)*.075,.686,.125,.052,.056,"8ccd61",.55)
	_box(-.406,2.643,.664,.441,.151,.141,PEEL)
	_box(-.406,2.703,.7,.553,.064,.1,SUN)
	for j in 5:_box(-.562+j*.079,2.611,.745,.045,.104,.021,HONEY)
	origin.z=0.
	# Low dormer high above the market. The shutters are carried by the
	# same section as the roof when a scene hides tall silhouettes.
	var centre=1.65
	for j in 6:
		_box(centre,3.42+.147*j,-2.014,1.635-j*.29,.163,.64,PEEL if j%2 else HONEY)
	for side in [-1.,1.]:
		_box(centre+.465*side,3.864,-2.248,1.395,.153,1.357,BEAM,-side*.663)
		_box(centre+.465*side,3.973,-2.248,1.395,.114,1.399,"668e62",-side*.663)
		_box(centre+.465*side,3.91,-1.547,1.371,.066,.051,SUN,-side*.663)
	_coin(centre,3.783,-1.68,.568,.13,BEAM,16)
	_coin(centre,3.783,-1.612,.484,.084,BRASS,16)
	_coin(centre,3.783,-1.555,.389,.067,"ffe993",16)
	_box(centre,3.783,-1.506,.051,.431,.031,BEAM)
	_box(centre,3.783,-1.506,.431,.051,.031,BEAM)
	_finish(t,SHOP,"GrocerRoof",true)
	_box(-1.059,1.76,.152,.744,.8,.013,PAPER)
	_box(0,1.993,-.006,.854,.2,.048,PAPER)
	_box(0,1.644,-.988,.882,.465,.048,PAPER)
	_box(1.761,2.119,-1.258,2.054,.755,.039,PAPER)
	_finish(t,SHOP,"GrocerGlass",false,true)
	shop_door=_moving_door(t,false)
	# A tiny pear, lacquered and set in brass, hung from the left bracket.
	_stick(Vector3.ZERO,Vector3(0,-.296,0),.052,HONEY)
	_coin(0,-.52,0,.672,.129,BEAM,16)
	_coin(0,-.52,.061,.61,.068,BRASS,16)
	_coin(0,-.52,.09,.523,.051,TEAL,16)
	_oval(0,-.586,.139,.286,.238,.161,SUN)
	_oval(.005,-.498,.139,.192,.265,.147,BRASS)
	_stick(Vector3(.014,-.418,.155),Vector3(.057,-.309,.156),.039,CEDAR)
	_oval(-.049,-.362,.15,.15,.078,.076,"9edf72",-.463)
	pennant=_finish(t,SHOP+Vector3(-1.306,2.391,.589),"PearMedallion")

# Keep the bracket and replace only the pear at closing time.
var lantern:MeshInstance3D
var paper:MeshInstance3D
var lantern_glass=StandardMaterial3D.new()

func _night_sign(t):
	var pivot=SHOP+Vector3(-1.306,2.391,.589)
	_stick(Vector3.ZERO,Vector3.DOWN*.15,.05,HONEY)
	for y in [-.196,-.892]:
		_stamp(8,Vector3(0,y,0),Vector3(.657,.115,.657),TEAL)
		_stamp(8,Vector3(0,y+.042,0),Vector3(.683,.037,.683),HONEY)
	for i in 6:
		var d=Vector3(.288,0,0).rotated(Vector3.UP,i*TAU/6.)
		_stick(d+Vector3.DOWN*.239,d+Vector3.DOWN*.858,.037,BEAM)
	_coin(0,-.54,.294,.23,.045,RED)
	_coin(0,-.54,.327,.123,.028,SUN)
	_oval(0,-1.001,0,.122,.17,.12,BRASS)
	for j in [-1,0,1]:
		_stick(Vector3.DOWN*1.06,Vector3(.058*j,-1.252,0),.051,RED)
	lantern=_finish(t,pivot,"EveningLantern")
	_stamp(10,Vector3(0,-.537,0),Vector3(.519,.641,.519),PAPER)
	paper=_finish(t,pivot,"EveningSilk",false,true)
	lantern_glass.albedo_color=Color("ffd78a")
	lantern_glass.emission_enabled=true
	lantern_glass.emission=Color("ff9434")
	paper.material_override=lantern_glass
	lantern.scale=Vector3.ONE*1.16
	paper.scale=lantern.scale
	lantern.hide()
	paper.hide()

