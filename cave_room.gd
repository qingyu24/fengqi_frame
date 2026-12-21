extends RefCounted
const Builder=preload("res://cave_shapes.gd")
const Ground=preload("res://cave_ground.gdshader")
const UP=Vector3.UP
const SIDE=Vector3.RIGHT
const FRONT=Vector3.BACK
const PX=60.
const SLOPE=.54
const MID=356.
const CAMP=Vector2(196,211)
const LIFT=Vector2(370,202)
const DOOR=Vector2(1043,247)
const SOIL=["49786d","555887","42728b"]
const MOSS=["88b861","929ad1","78c7ae"]
const WALL=["305653","393957","21435c"]
const ROCK=["4e7169","606285","467089"]
const VEIN=["6deebc","73ceff","53f6ee"]
const SEED=["ffd965","d993fe","ff8876"]
const LEAF=["7fbe50","9080ce","4da7a0"]
const LIGHT=["ff943c","ff9f64","ff9f56"]
const WHITE="fff7ce"
const PINE="774331"
const BEAM="b66c39"
const BRASS="efaa54"
const RIM="354055"
const DARK="192e39"
var r=RandomNumberGenerator.new()
var stone
var bloom
var root
var bar
var pool
var matte
var neon
var zone=0
var tier=1
var small=false
var lanterns=[]
var sprouts=[]
var nooks=[]

static func pos(x,y,h=0.):
	return Vector3((x-640.)/PX,h,(y-MID)/(PX*SLOPE))
static func world(v):return pos(v.x,v.y)
static func screen(v):return Vector2(640.+v.x*PX,MID+v.z*PX*SLOPE-v.y*PX*sqrt(1.-SLOPE*SLOPE))
func rnd(a,b):return r.randf_range(a,b)

func _init(lite):
	small=lite
	matte=StandardMaterial3D.new()
	matte.vertex_color_use_as_albedo=true
	matte.vertex_color_is_srgb=true
	matte.roughness=.8
	matte.metallic_specular=.24
	neon=matte.duplicate()
	neon.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED

func build(parent,level):
	root=parent
	tier=level
	zone=(tier-1)/3
	stone=Builder.new(small)
	bloom=Builder.new(small)
	r.seed=4259+level*17
	lanterns.clear()
	sprouts.clear()
	nooks.clear()
	_floor()
	_cliffs()
	_edges()
	_camp()
	_railway()
	_altar()
	_portal()
	_outer_ridges()
	stone.bake(root,matte)
	bloom.bake(root,neon,false)
	stone=null
	bloom=null

# Non-walkable depth behind the arena walls. Append after the fixed layout
# so the additional scenery cannot change the seeded central landmarks.
func _outer_ridges():
	var shade=Color(WALL[zone]).darkened(.46)
	for side in [-1,1]:
		for i in 13:
			var x=640+side*(717+32*sin(i*1.4))
			var p=pos(x,97+55*i,-.72)
			var h=rnd(1.38,2.62)
			stone.crag(p,1.47,h,1.73,shade.lightened(rnd(0.,.09)),i*.7)
			stone.crag(p+SIDE*side*1.96,2.18,h+1.,1.96,shade.darkened(.24),i*.61)
			if i%3==1:
				var k=p+UP*h*.85
				for j in [-1,0,1]:
					stone.shard(k+SIDE*.25*j,.23,1.16-.29*abs(j),VEIN[zone],Vector2(j*.34,.08),5)
				sprouts.append(screen(k+UP*.44))
	for i in 16:
		var x=-65+i*95
		stone.crag(pos(x,52,-.6),1.69,2.9,1.93,shade,i*.35)
		stone.crag(pos(x,727,-.78),1.64,1.62,1.61,shade,i*.51)

func _floor():
	var body=MeshInstance3D.new()
	var plane=PlaneMesh.new()
	plane.size=Vector2(23.,19.)
	var mat=ShaderMaterial.new()
	mat.shader=Ground
	mat.set_shader_parameter("soil",Color(SOIL[zone]))
	mat.set_shader_parameter("moss",Color(MOSS[zone]))
	mat.set_shader_parameter("floor_id",float(tier))
	mat.set_shader_parameter("altar",tier%3==0)
	body.mesh=plane
	body.material_override=mat
	body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(body)
	# Worn stepping stones sit slightly above the mottled ground.
	for i in 11:
		var p=pos(588+40*i+17*sin(i*2.48),566-30*i,-.055)
		stone.crag(p,.46+rnd(.03,.26),.086,.32+rnd(.08,.23),Color(SOIL[zone]).lightened(.042),rnd(0.,2.),6)
	for i in (92 if small else 165):
		var p=pos(rnd(97,1178),rnd(206,590),-.028)
		var size=rnd(.035,.156)
		stone.crag(p,size,size*.6+.033,size*.8,Color(ROCK[zone]).lightened(rnd(.05,.24)),i*.72,5)
		if i%3==2:stone.crag(p+SIDE*size*1.23,size*.47,size*.48+.023,size*.37,ROCK[zone],.75,4)
	for i in 38:
		var x=rnd(98,1181)
		var y=rnd(214,590)
		if absf(x-620)<358 and y>298 and i%2:continue
		_grass(pos(x,y),rnd(.14,.28),LEAF[zone],3)
	for sign_x in [-1,1]:
		var p=pos(640+sign_x*569,424,-.12)
		stone.pod(p,Vector3(1.87,.18,4.),"144957",Vector3.ZERO,19)
		stone.pod(p+UP*.03,Vector3(1.72,.17,3.85),Color(VEIN[zone]).darkened(.39),Vector3.ZERO,17)
		for i in 9:
			var a=p+SIDE*rnd(-1.1,1.1)+FRONT*rnd(-2.96,2.96)+UP*.201
			bloom.block(a,Vector3(rnd(.1,.36),.009,.022),Color(VEIN[zone]).darkened(.12))

func _grass(p,h,col,number=5):
	for j in number:
		var angle=TAU*j/number
		var v=Vector3(sin(angle),0,cos(angle))
		var a=p+(v*.31+UP*.67)*h
		var b=p+(v*.71+UP*rnd(.67,1.24))*h
		var tone=Color(col).lightened(float(j%3)*.082)
		stone.tube(p,a,h*.108,tone,.88,4)
		stone.tube(a,b,h*.105,tone,0.,4)

func _growth(p,s):
	match zone:
		0:
			for k in 3:
				var a=p+Vector3(k*.16-.15,0,sin(k*4.)*.13)*s
				var h=[.37,.58,.31][k]*s
				var b=a+UP*h
				stone.tube(a,b,.061*s,"f9d7b0",.68,6)
				stone.pod(b-UP*.038,Vector3(.174,.061,.17)*s,WHITE,Vector3.ZERO,7)
				stone.pod(b,Vector3(.19,.123,.187)*s,["ff9551","e6513c","feb544"][k],Vector3.ZERO,9)
				for a1 in [-1,1]:
					bloom.pod(b+Vector3(a1*.073,.088,.081)*s,Vector3(.031,.015,.03)*s,WHITE,Vector3.ZERO,6)
		1:
			for j in [-1,0,1]:
				stone.shard(p+SIDE*j*s*.116,s*.142,(.96-.35*abs(j))*s,VEIN[zone] if j==0 else "aa7cef",Vector2(j*s*.24,-.14),5,.314)
			sprouts.append(screen(p+UP*.62*s))
		2:
			for i in [-1,0,1]:
				var tip=p+Vector3(.226*i,.55-.166*abs(i),.06)*s
				stone.tube(p,tip,.066*s,"ec614e",.74,6)
				for side in [-1,1]:
					var a=tip+Vector3(.125*side,.165+.131*side,.05)*s
					stone.tube(tip,a,.049*s,"ff9470",.75,5)
					bloom.pod(a,Vector3.ONE*.057*s,"ffcc7c",Vector3.ZERO,6)

func _cliffs():
	for j in 24:
		var x=j*59-22
		var tone=Color(WALL[zone]).lightened(rnd(.016,.105))
		var h=rnd(1.7,3.84)
		stone.crag(pos(x,146,-.09),rnd(.89,1.24),h,1.03,tone,j*.456)
		stone.crag(pos(x+28,163,-.16),.86,rnd(.82,1.9),.89,ROCK[zone],-.37*j)
		if j%3==0:
			var p=pos(x+29,186)
			stone.shard(p,.236,1.6,VEIN[zone],Vector2(rnd(-.39,.39),.21),6,.32)
		if j%2:_grass(pos(x,195),.51,LEAF[zone])
		if j%3==1:_growth(pos(x-31,187),1.03)
	# Angular broken strata and small, bright crystals on the waterline.
	for side in [-1,1]:
		for i in 15:
			var p=pos(640+side*(608+22*cos(i*1.6)),184+i*31,-.09)
			var h=rnd(1.02,2.57)
			stone.crag(p,rnd(.72,1.14),h,1.,WALL[zone],.2*i)
			stone.crag(p+Vector3(-side*.45,0,.46),.67,h*.61,.72,ROCK[zone],-.29*i)
			if i%3==0:
				var k=p+Vector3(-side*.43,h*.53,.37)
				for j in [-1,0,1]:stone.shard(k+SIDE*.166*j,.146,.63-.21*abs(j),VEIN[zone],Vector2(j*.212-side*.123,.016),5,.175)
				_grass(k+FRONT*.32,.37,LEAF[zone])
				sprouts.append(screen(k+UP*.37))
			if i%4==2:_growth(p+Vector3(-side*1.17,.09,.06),.95)
		for j in 12:
			var c=pos(640+side*(514+9*sin(j*2.47)),239+j*32,.01)
			stone.crag(c,.184,.195,.34,ROCK[zone],.27*j)
			if j%3==1:_grass(c,.349,LEAF[zone])

func _edges():
	for i in 25:
		var p=pos(i*55-16,645+rnd(-4,17),-.24)
		stone.crag(p,rnd(.49,.83),rnd(.86,1.29),.924,WALL[zone],.43*i)
		if i%2==0:
			_grass(p+Vector3(.12,.69,-.175),.58,LEAF[zone])
		if i%3==1:_growth(p+Vector3(.13,.727,.057),.97)
		if i%6==0:
			stone.shard(p+Vector3(.07,.85,.238),.19,.498,VEIN[zone],Vector2(-.25,0))
	for i in 3:
		var x=[110,470,1184][i]
		var p=pos(x,202)
		if i==2:p.z+=.76
		stone.tube(p,p+UP*1.85,.075,PINE,.88)
		stone.beam(p+Vector3(-.396,1.796,0),p+Vector3(.401,1.796,0),.112,.117,BEAM)
		lamp(p+Vector3(.264,1.186,.074))

func lamp(p):
	lanterns.append(screen(p))
	stone.tube(p+UP*.13,p+UP*.61,.013,PINE,1.,5)
	bloom.tube(p-UP*.144,p+UP*.144,.111,"ffd77a",.97,7)
	for side in [-1,1]:
		stone.tube(p+SIDE*.102*side-UP*.167,p+SIDE*.102*side+UP*.13,.019,PINE,.86,5)
		stone.tube(p+UP*.128*side,p+UP*.168*side,.153,BRASS,.86,8)
	stone.tube(p+UP*.17,p+UP*.259,.108,RIM,.42,8)

func _camp():
	var p=world(CAMP)
	# A patched sailcloth tent, guy ropes, bedrolls and a log fire.
	var ridge=p+UP*1.27+FRONT*.386
	var rear=ridge-FRONT*1.27
	for side in [-1,1]:
		var foot=p+SIDE*.873*side+FRONT*.622
		var heel=foot-FRONT*1.29
		stone.plane(ridge,rear,heel,foot,"dc8247" if side==1 else "faaf62")
		stone.plane(foot,heel,rear,ridge,"dc8247" if side==1 else "faaf62")
		stone.tube(foot,ridge,.056,"f4cc8c",.88,7)
		stone.tube(foot+SIDE*.216*side,ridge-UP*.087,.016,"f6dca4",1.,5)
		stone.beam(ridge,foot,.067,.079,BRASS)
		a_flap(foot,ridge,p,side)
	stone.tube(rear,ridge+FRONT*.225,.048,PINE,1.,6)
	stone.block(p+Vector3(0,.16,.33),Vector3(.53,.316,.08),DARK)
	stone.pod(p+Vector3(-.216,.122,.475),Vector3(.29,.109,.186),"71998c")
	stone.block(p+Vector3(.858,.216,.816),Vector3(.473,.425,.494),PINE)
	for j in [-1,1]:
		stone.block(p+Vector3(.858+j*.17,.234,1.09),Vector3(.066,.43,.082),BEAM)
		stone.block(p+Vector3(.858,.228+j*.166,1.093),Vector3(.46,.062,.075),BRASS)
	var fire=p+Vector3(-.482,.09,1.116)
	for i in 8:
		var v=Vector3(sin(i*.785),0,cos(i*.785))
		stone.crag(fire+v*.236-UP*.1,.112,.155,.095,ROCK[zone],.51)
	for j in [-1,1]:
		stone.tube(fire+Vector3(-.19,.095,j*.11),fire+Vector3(.19,.114,-j*.11),.063,PINE)
		bloom.shard(fire+SIDE*j*.048,.102,.299,"ff8829",Vector2(j*.119,.014))
	bloom.shard(fire,.087,.412,"ffe77f",Vector2(-.029,.112))
	nooks.append(screen(fire+UP*.236))

func a_flap(foot,ridge,p,side):
	var a=p+Vector3(side*.316,.02,.593)
	var top=ridge-UP*.204
	var corner=foot+Vector3(-.1*side,.329,.056)
	stone.plane(foot,ridge,top,a,"cc6b3b")
	stone.plane(a,top,ridge,foot,"e89953")
	stone.tube(top,a,.033,BRASS,1.,5)
	stone.tube(corner,top,.034,"ffe7bb",1.,6)

func _railway():
	var p=world(LIFT)
	for i in range(-6,11):
		stone.block(p+Vector3(.245*i,.031,0),Vector3(.108,.086,.747),PINE)
	for side in [-1,1]:
		stone.block(p+Vector3(.49,.087,side*.231),Vector3(4.23,.062,.079),"8e9da4")
		var ax=p+SIDE*side*.365+FRONT*.365+UP*.21
		stone.tube(ax-FRONT*.14,ax,.164,RIM,1.,10)
		stone.tube(ax,ax+FRONT*.018,.093,BRASS,1.,8)
		stone.tube(ax+FRONT*.021,ax+FRONT*.047,.038,DARK,1.,6)
	stone.block(p+UP*.52,Vector3(1.16,.481,.676),PINE)
	for i in range(-2,3):
		stone.block(p+Vector3(i*.225,.536,.351),Vector3(.211,.382,.046),BEAM)
		stone.shard(p+UP*.62+SIDE*.184*i,.143,.72-.111*abs(i),VEIN[zone],Vector2(i*.116,0))
	for j in [-1,1]:
		stone.block(p+Vector3(0,.535+j*.199,.046),Vector3(1.22,.084,.739),RIM)
		for i in [-1,1]:
			stone.block(p+Vector3(i*.422,.535,.377),Vector3(.086,.448,.056),RIM)
			stone.pod(p+Vector3(i*.422,.522+j*.136,.424),Vector3(.028,.029,.02),BRASS,Vector3.ZERO,6)

func _altar():
	var p=pos(667,207)
	var guardian=tier%3==0
	if guardian:
		for i in 18:
			var a=i*TAU/18.
			var n=Vector3(sin(a),0,cos(a))
			var q=Vector3(.2,.022,-1.62)+n*3.566
			stone.block(q,Vector3(.116,.023,.116),BRASS,Basis(Vector3.UP,a+.785))
	for side in [-1,1]:
		var foot=p+SIDE*side*1.878
		var h=1.54 if guardian else .613
		stone.crag(foot,.516,h,.513,ROCK[zone],.27)
		for j in [-1,1]:
			stone.tube(foot+UP*(h*.63+j*.105),foot+UP*(h*.63+j*.105+.061),.463,BRASS,.96,7)
		stone.shard(foot+UP*(h-.28),.227,.811,VEIN[zone],Vector2(-.11*side,0))
		_grass(foot-SIDE*side*.49,.47,LEAF[zone])
	if guardian:
		stone.block(p+UP*.18,Vector3(2.13,.362,.82),WALL[zone])
		stone.block(p+UP*.38,Vector3(1.864,.149,.85),ROCK[zone])
		for j in range(-2,3):
			stone.shard(p+Vector3(.195*j,.43,0),.21,1.388-.33*abs(j),SEED[zone],Vector2(j*.218,0),7)
		sprouts.append(screen(p+UP*1.12))
	else:
		for i in 3:
			var foot=p+SIDE*(i-1)*.747
			_growth(foot,.96)
			_grass(foot+FRONT*.25,.374,LEAF[zone])

func _portal():
	var p=world(DOOR)
	for j in 5:
		stone.block(p+Vector3(0,.096*j,-.279*j),Vector3(1.948,.109,.304),ROCK[zone])
	stone.block(p+Vector3(0,.961,-1.197),Vector3(2.097,1.92,.2),"0a1626")
	for side in [-1,1]:
		var post=p+SIDE*side*1.025
		stone.block(post+UP*.938,Vector3(.286,1.953,.324),PINE)
		stone.block(post+UP*.924+FRONT*.163,Vector3(.157,1.86,.039),BEAM)
		stone.beam(post+UP*1.3,post+UP*1.836-SIDE*side*.621,.133,.14,BEAM)
		stone.crag(post,.334,.411,.355,ROCK[zone])
		for j in range(3):
			stone.block(post+UP*(.487+j*.093),Vector3(.306,.044,.39),BRASS)
		lamp(post+Vector3(.176*side,1.152,.159))
	stone.block(p+UP*1.881,Vector3(2.761,.284,.489),BEAM)
	stone.block(p+UP*1.735,Vector3(2.665,.108,.496),PINE)
	for j in range(-2,3):
		stone.shard(p+UP*1.95+SIDE*j*.217,.136,.464-.089*abs(j),SEED[zone],Vector2(.093*j,0))
	var bolt=Builder.new(small)
	for i in [-1,1]:
		bolt.beam(p+Vector3(-.86,.776+.474*i,.065),p+Vector3(.86,.776-.474*i,.065),.131,.175,BEAM)
		bolt.tube(p+Vector3(.762*i,1.21,.156),p+Vector3(.762*i,1.21,.216),.064,RIM)
	bolt.block(p+Vector3(0,.782,.231),Vector3(.414,.39,.063),BRASS,Basis(Vector3.FORWARD,.785))
	bolt.pod(p+Vector3(0,.784,.298),Vector3(.074,.072,.049),DARK)
	bar=bolt.bake(root,matte)
