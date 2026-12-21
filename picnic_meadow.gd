extends "res://picnic_craft.gd"
var dishes=[]
var cloth
var camera
var guest
var ears=[]

var wind=[]
var wings=[]
var drops=[]
var flight
var course


var steam=[]
var marker
var bread_split
var greet=0.
var tray
var light

func _ready():
	camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=8.
	camera.near=.3
	camera.far=35.
	camera.position=Vector3(0,16,12)
	camera.look_at_from_position(camera.position,Vector3.ZERO)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("95c35b")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fffcf4")
	env.ambient_light_energy=.57 if _linear else .469
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	camera.environment=env
	add_child(camera)
	light=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-54,-41,0)
	light.light_energy=1.16 if _linear else .694
	light.light_color=Color("fff0d8")
	light.shadow_enabled=true
	light.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	light.directional_shadow_max_distance=34.
	light.shadow_bias=.094
	light.shadow_normal_bias=1.15
	light.shadow_blur=1.6
	add_child(light)

func _cloth():
	cloth=part(self,-.06,-.12,-.442)
	cloth.rotation.y=-.059
	box(0,.02,0,8.487,.096,6.467,"ba352a")
	box(0,.074,0,8.447,.031,6.42,"ffe2ae")
	for x in [-1.,1.]:
		for z in 39:
			var h=-3.075+z*.162
			box(x*4.3,.002,h,.195,.051,.075,CREAM,dice.randf_range(-.26,.26))
			box(x*4.175,.092,h,.035,.017,.086,RED)
		for k in 51:
			var p=-4.024+k*.16
			box(p,.092,x*3.161,.08,.017,.029,RED)
	for i in 20:
		for j in 15:
			var c=["ffe2bc","ff9d7f","e26150"][(i%2)+(j%2)]
			box((i-9.5)*.408,.093,(j-7)*.408,.409,.037,.409,c)
	batch(cloth)
	tray=part(self,0,-.06,4.046)
	for i in 4:
		box(-1.404+.38*i,0,0,.376,.102,1.721,"b77a44")
	for j in 3:
		var z=(j-1)*.566
		box(-1.326,.026,z,7.56,.083,.558,"bf7739" if j==1 else "ce8749")
		for i in 8:
			box(dice.randf_range(-4.56,1.67),.071,z+dice.randf_range(-.21,.21),dice.randf_range(.23,.83),.014,.017,"d99c58")
	for x in [-1,1]:
		for z in [-1,1]:
			disk(-1.326+x*3.624,.078,z*.585,.084,.036,.084,CHOC,4)
	batch(tray)

func _basket():
	origin(-5.048,-.12,1.483,-.25)
	for i in 10:
		var x=1.56+i*.049
		disk(0,.061+i*.111,0,x,.108,x*.8,"c57133" if i%2 else "eaa253")
	for i in 23:
		var a=i*TAU/23
		bar(Vector3(.765*cos(a),.064,.61*sin(a)),Vector3(.983*cos(a),1.1,.793*sin(a)),.064,"f5b968")
	ring(0,1.081,0,2.077,1.551,1.691,"8e4429")
	disk(0,1.126,0,1.901,.068,1.492,"764021")
	for j in 14:
		var a=j*TAU/20
		egg(.857*cos(a),1.17,.703*sin(a),.383,.187,.417,PINK if j%2 else CREAM,-a)
		egg(.907*cos(a),.937,.744*sin(a),.297,.678,.341,PINK if j%2 else CREAM,-a,.19)
	for j in 22:
		var a=j*PI/22
		bar(Vector3(.922*cos(a),1.19+sin(a)*1.489,.033),Vector3(.922*cos(a+PI/22),1.19+sin(a+PI/22)*1.489,.033),.084,"9c4724")
	for i in 2:
		egg(-.566+i*.337,1.688+i*.227,-.32,.401,2.143,.442,BROWN,-.17,.248,.1)
		egg(-.555+i*.337,1.695+i*.227,-.285,.432,2.125,.414,"ee9d32",-.17,.248,.1)
		for j in 4:
			egg(-.566+i*.337-(j-1)*.064,1.597+i*.207+j*.232,-.055,.261,.059,.048,VANILLA,.1,.52)
	disk(.372,1.481,.167,.526,.74,.526,TEAL)
	egg(.372,1.871,.167,.524,.273,.524,CYAN)
	disk(.372,2.026,.167,.309,.243,.309,TEAL)
	disk(.372,2.154,.167,.374,.131,.374,CREAM)
	origin(-4.993,1.21,1.823,-.73,-.15,.188,1.079)
	fruit()
	origin(4.13,-.141,-3.678,-.392,-.084)
	disk(0,.111,0,2.329,.104,2.329,"eaa446")
	for j in 6:ring(0,.175,0,2.33-j*.169,.432,2.33-j*.169,"ffdc7e")
	egg(0,.338,0,1.461,.99,1.461,"ffce6a")
	disk(0,.356,0,1.439,.224,1.439,TEAL)
	ring(0,.48,0,1.39,.388,1.39,CYAN)
	chip(.686,.335,.335,.435,.309,.155,TEAL,-.878,.385)
	_petal(.549,.58,.369,.359,CREAM)
	origin(-3.108,-.108,-3.469,.31)
	for i in 2:
		box(.826*i,.116,0,.823,.156,1.383,TEAL)
		box(.826*i,.209,0,.795,.067,1.292,CREAM)
		for j in 7:box(.826*i,.249,-.371+j*.121,.51-(j%3)*.043,.009,.024,"be9069")
	box(.356,.254,.343,.119,.008,.916,RED)
	# Two rolled napkins mark the seats without dictating where food goes.
	for end in [-1.,1.]:
		origin(end*3.658,.001,-.196+end*.551,-end*.098)
		var tone=TEAL if end<0 else BLUE
		box(0,.046,0,.682,.097,1.716,tone)
		box(0,.088,0,.656,.056,1.666,CREAM)
		for j in [-1.,1.]:
			box(0,.122,.682*j,.642,.013,.053,CYAN)
			box(0,.122,.757*j,.642,.013,.021,tone)
		# Spoon and fork in a pocket.
		egg(-.129,.189,-.442,.247,.093,.367,BROWN)
		egg(-.129,.224,-.442,.195,.048,.286,CHOC)
		box(-.129,.181,-.004,.08,.051,.816,BROWN)
		box(.149,.169,-.023,.083,.061,.859,BROWN)
		box(.149,.174,-.335,.23,.069,.115,"bd6130")
		for j in [-1,0,1]:box(.149+.091*j,.178,-.48,.046,.064,.224,"c46730")
		box(0,.215,.294,.637,.105,.496,tone)
		box(0,.264,.123,.644,.016,.065,MINT)
		egg(.108,.293,.176,.256,.041,.098,PEA,.35)
		_petal(-.073,.299,.207,.237,CREAM)
	origin()
	batch(self)

func _garden():
	box(0,-.317,0,23.,.21,18.,"91be50")
	for i in 470:
		var x=dice.randf_range(-7.,7.)
		var z=dice.randf_range(-5.78,5.823)
		if absf(x)<4.25 and absf(z+.418)<3.173:continue
		chip(x,-.219,z,.125+dice.randf()*.56,.069,.2+dice.randf()*.38,["b3cf49","78b34a","86c151","a1c848"][i%4],z)
	for p in [Vector2(-6.48,-1.19),Vector2(-6.2,-4.23),Vector2(1.13,-5.52),Vector2(5.976,-4.84),Vector2(6.758,2.504),Vector2(-6.03,5.3),Vector2(3.026,5.413),Vector2(-1.084,-4.71)]:
		for j in 19:
			var x=p.x+dice.randf_range(-1.17,1.17)
			var z=p.y+dice.randf_range(-.683,.683)
			var r=dice.randf_range(.25,.871)
			chip(x,-.102,z,r*1.549,.28+r*.91,r,["23694a","539131","1c7354","469541"][j%4],x,z)
		for j in 24:
			var x=p.x+dice.randf_range(-.86,.86)
			var z=p.y+dice.randf_range(-.621,.621)
			chip(x,.219,z,.381,.822,.249,["8bc847","458e42","418745","4bac59"][j%4],z,dice.randf_range(-1.,1.))
		for j in 6:_petal(p.x+dice.randf_range(-.859,.86),.611,p.y+dice.randf_range(-.582,.627),.305+(j%2)*.08,CREAM if j%3 else "ffb63d")
	batch(self)
	for p in [Vector2(-5.,-1.087),Vector2(5.78,2.557),Vector2(2.44,-4.39),Vector2(5.68,-2.605),Vector2(-5.586,3.506)]:
		var bush=part(self,p.x,-.201,p.y)
		for j in 7:
			var a=j*TAU/7
			var h=dice.randf_range(.537,1.024)
			var x=.45*cos(a)
			var z=.4*sin(a)
			bar(Vector3.ZERO,Vector3(x,h,z),.017,MINT)
			chip(x*.779,h*.46,z*.78,.282,.097,.491,PEA,a,.45)
			_petal(x,h,z,.32,["ffedc7","fffaf2","ffab26","ff8e57","eab6f6"][wind.size()])
		batch(bush)
		wind.append(bush)
	for i in 9:
		var p=part(self)
		chip(0,0,0,.164,.028,.094,"ffb446" if i%3==0 else MILK)
		batch(p)
		drops.append(p)

func _hare():
	guest=part(self,5.201,0,.95)
	egg(0,.45,.214,.842,.862,1.149,"d79659")
	egg(0,.492,.714,.479,.48,.458,MILK)
	egg(0,.811,-.19,1.124,1.042,.992,"fff1d6")
	egg(0,.892,-.203,1.094,.962,.986,"e5a259")
	egg(0,.754,-.547,.691,.651,.377,"fff4d8")
	egg(0,.801,-.743,.129,.082,.061,CHOC)
	egg(0,.727,-.752,.024,.069,.02,CHOC)
	for s in [-1.,1.]:
		egg(s*.277,.982,-.631,.129,.175,.104,DARK)
		glaze(s*.26,1.036,-.677,.045,.047,.034,MILK)
		egg(s*.388,.857,-.56,.149,.074,.079,"fa9779",s*-.58)
		egg(s*.315,.171,.143,.411,.391,.82,"eca962")
		egg(s*.19,.24,-.262,.227,.497,.391,CREAM)
	egg(0,.374,-.077,.777,.241,.815,TEAL)
	batch(guest)
	for s in [-1.,1.]:
		var e=part(guest,s*.21,1.077,-.073)
		egg(0,.341,0,.279,1.009,.313,"f4b976")
		egg(0,.442,-.082,.167,.714,.232,"f78f83")
		batch(e)
		ears.append(e)
	guest.rotation.y=1.29
	flight=part(self)
	egg(0,0,0,.052,.061,.26,DARK)
	batch(flight)
	for s in [-1.,1.]:
		var w=part(flight)
		egg(s*.14,0,-.074,.319,.045,.246,BLUE,s*.225)
		egg(s*.116,0,.065,.22,.05,.192,BLUE)
		egg(s*.142,.01,-.074,.248,.051,.189,"6ee0db",s*.233)
		egg(s*.123,.009,.064,.146,.051,.12,CYAN)
		batch(w)
		wings.append(w)

func build(c):
	course=c
	_garden()
	_cloth()
	_basket()
	_hare()
	for i in 4:
		var d=part(self)
		meal(d,c,i)
		dishes.append(d)
	marker=part(self)
	ring(0,.012,0,1.889,.293,1.889,BUTTER)
	batch(marker)
	marker.hide()
	for i in 5:
		var p=part(dishes[0] if c==2 else dishes[2+i%2])
		egg(0,0,0,.068,.1,.068,CREAM)
		batch(p)
		steam.append(p)
	bread_split=part(self)
	for i in 7:
		chip(dice.randf_range(-.281,.281),.04,dice.randf_range(-.161,.161),.135,.093,.112,"eba641",i)
	batch(bread_split)
	bread_split.position=Vector3(3.921,0,1.633)
	bread_split.hide()

func move(t,eat):

	var serving=smoothstep(0.,1.31,eat)

	tray.visible=eat<.1
	guest.position.x=5.205+.122*cos(t*.93)-.541*serving
	guest.position.z=.59+.173*sin(t*1.09)+1.231*serving
	guest.position.y=.01+.022*cos(t*2.53)+sin(PI*serving*3.)**2*.29+.51*sin(PI*greet)
	guest.rotation.y=2.46+.22*sin(t*.775)-.43*serving
	guest.rotation.x=.079*sin(t*2.723)+.514+.121*sin(t*4.316)*serving
	guest.scale.y=1.+.025*sin(t*4.427)
	bread_split.visible=eat>.18 and course!=2
	camera.size=8.-.72*serving
	camera.position.z=12.-.315*serving
	for i in 2:
		ears[i].rotation.z=(i*2-1)*(-.283+.1*sin(t*3.24+i))
		ears[i].rotation.x=.339+.23*cos(t*4.381+i)
		wings[i].rotation.z=(i*2-1)*(.421+.603*sin(t*22.3))
	flight.position=Vector3(4.9*cos(t*.493+.326),1.825+.279*sin(t*4.882),-.59+2.83*sin(t*.987))
	flight.rotation.y=.72*t
	for i in wind.size():
		wind[i].rotation.z=.169*sin(t*2.773+i)+.073*sin(t*4.35)
	for i in drops.size():
		var p=drops[i]
		p.position=Vector3(fposmod(1.012*t+i*4.911,15.)-7.5,.895+.515*sin(t+i),4.51*sin(.285*t+i*1.687))
		p.rotation=Vector3(.742*t,.11*i+t,.5*sin(t*4.113+i))
	for i in steam.size():
		var a=fposmod(t*.617+i*.193,1.)
		steam[i].position=Vector3(.12*sin(i*4.563+t*1.492),.662+a*.536,.087*cos(i*3.761+t))
		steam[i].scale=Vector3.ONE*(.05+.825*sin(a*PI))
