extends RefCounted

# A little procession in the same orthographic world as the player. The
# moving parts use the cave's baked colour meshes and shared materials.
const Shape=preload("res://cave_shapes.gd")
const Room=preload("res://cave_room.gd")
const UP=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const INK="3e2531"
const FOAM="fffbe3"
const FACE="ffdc52"
const WING="ffd947"
const CHEST="fff1b3"
const BILL="ff882d"
const BRASS="e4a339"
const PATINA="40817e"
var jar
var duck
var neck
var beak
var eyes
var body
var wing=[]
var foot=[]
var spirits=[]
var shade
var model
var bird_pos=Vector2.ZERO
var gait=0.
var face=.18

func _node(parent):
	var part=Node3D.new()
	parent.add_child(part)
	return part

func _rim(g,r,h,width,color,segments=18):
	var prev=Vector3(0,h,r)
	for i in range(1,segments+1):
		var p=Vector3(sin(TAU*i/segments)*r,h,cos(TAU*i/segments)*r)
		g.tube(prev,p,width,color,1.,6)
		prev=p

func _pot(parent,world):
	var g=Shape.new(world.lite)
	var glaze=Shape.new(world.lite)
	var dark="285975"
	var light="5babae"
	# Concave lip, terracotta lining and ochre bands on a blue glaze.
	g.tube(UP*.045,UP*.13,.415,dark,1.,20)
	g.pod(UP*.455,Vector3(.619,.50,.619),light,Vector3.ZERO,24)
	g.tube(UP*.614,UP*.961,.601,"298b91",.803,22)
	g.tube(UP*.906,UP*1.036,.477,dark,1.21,22)
	g.tube(UP*1.033,UP*1.046,.531,"162f39",1.,22)
	_rim(g,.546,1.061,.047,"ffd073",22)
	g.tube(UP*.619,UP*.664,.616,FOAM,.976,22)
	g.tube(UP*.506,UP*.548,.622,dark,1.,22)
	g.tube(UP*.769,UP*.818,.566,dark,.964,22)
	for i in range(-3,4):
		var a=i*.43
		var v=Vector3(sin(a),0,cos(a))
		g.block(v*.606+UP*.397,Vector3(.116,.116,.038),"f4d07d" if i%2==0 else FOAM,Basis(UP,a)*Basis(Z,.785))
	for s in [-1.,1.]:
		var prev=X*s*.479+UP*.84
		for i in range(1,9):
			var t=PI*i/8.
			var p=X*s*(.54+.217*sin(t))+UP*(.686+.185*cos(t))
			g.tube(prev,p,.058,"d98548",1.,8)
			prev=p
	for j in 12:
		var a=TAU*j/12.
		var p=Vector3(sin(a),0,cos(a))*(.85+.129*cos(33.*a))
		g.crag(p,.083,.074,.097,PATINA,a,6)
		if j%2==0:glaze.shard(p,.048,.103,"bfdac9",Vector2(.034,0.),5)
	g.bake(parent,world.room.matte)
	glaze.bake(parent,world.room.neon,false)
	world._shadow(parent,.842,.727)

func _bird(parent,world):
	body=_node(parent)
	var g=Shape.new(world.lite)
	g.pod(UP*.424,Vector3(.473,.427,.538),FACE,Vector3.ZERO,20)
	g.pod(Vector3(0,.403,.182),Vector3(.431,.346,.423),CHEST,Vector3.ZERO,16)
	g.pod(Vector3(0,.536,-.435),Vector3(.231,.157,.295),FACE,Vector3(.481,0,0),14)
	g.bake(body,world.room.matte)
	for s in [-1.,1.]:
		g=Shape.new(world.lite)
		var hinge=_node(body)
		hinge.position=Vector3(.391*s,.593,.068)
		wing.append(hinge)
		g.pod(Vector3(.066*s,-.129,-.101),Vector3(.133,.194,.32),WING,Vector3(-.27,0,0),15)
		for i in 3:
			g.pod(Vector3(.066*s,-.226,.058-i*.096),Vector3(.105,.088,.112),"fff3b1",Vector3.ZERO,10)
		g.bake(hinge,world.room.matte)
		g=Shape.new(world.lite)
		var ankle=_node(body)
		ankle.position=Vector3(.165*s,.159,.066)
		foot.append(ankle)
		g.tube(Vector3.ZERO,-UP*.09,.047,BILL)
		for k in [-1,0,1]:
			g.pod(Vector3(k*.061,-.113,.088),Vector3(.069,.051,.158),BILL,Vector3(0,k*.266,0),10)
		g.bake(ankle,world.room.matte)
	neck=_node(parent)
	var head=Shape.new(world.lite)
	var shine=Shape.new(world.lite)
	head.pod(Vector3.ZERO,Vector3(.479,.45,.44),FACE,Vector3.ZERO,24)
	head.pod(Vector3(0,-.107,.104),Vector3(.432,.324,.367),"ffe478",Vector3.ZERO,19)
	for i in [-1,0,1]:
		var q=Vector3(i*.098,.435-.051*abs(i),-.083)
		head.pod(q,Vector3(.095,.181,.081),"ffe779",Vector3(-.565,0,.46-.51*i),14)
		head.pod(q+Vector3(-.029,.041,.051),Vector3(.032,.086,.035),"fff7be",Vector3(-.56,0,.46-.51*i),8)
	eyes=_node(neck)
	eyes.position=Vector3(0,.057,.397)
	var iris=Shape.new(world.lite)
	for s in [-1.,1.]:
		var x=.213*s
		iris.pod(X*x,Vector3(.065,.089,.053),INK,Vector3.ZERO,14)
		shine.pod(Vector3(x-.013,.035,.047),Vector3.ONE*.022,FOAM)
		shine.pod(Vector3(x+.017,-.031,.053),Vector3.ONE*.011,"ffb989")
		head.pod(Vector3(.313*s,-.048,.323),Vector3(.074,.04,.038),"ff995c",Vector3(0,.49*s,0))
	iris.bake(eyes,world.room.matte,false)
	shine.bake(eyes,world.room.neon,false)
	head.pod(Vector3(0,-.07,.523),Vector3(.179,.064,.162),BILL,Vector3(.035,0,0),16)
	for i in [-1,1]:head.pod(Vector3(i*.066,-.016,.552),Vector3(.014,.009,.019),"af4b2a")
	head.bake(neck,world.room.matte)
	beak=_node(neck)
	beak.position=Vector3(0,-.09,.397)
	g=Shape.new(world.lite)
	g.pod(Vector3(0,-.042,.123),Vector3(.161,.048,.148),"ef6120",Vector3.ZERO,16)
	g.pod(Vector3(0,-.023,.134),Vector3(.153,.018,.141),"a23320")
	g.bake(beak,world.room.matte,false)

func _salt(world,i):
	var root=_node(world.scenery)
	var skin=_node(root)
	var g=Shape.new(world.lite)
	var q=Shape.new(world.lite)
	var white="edf5ff"
	g.pod(Vector3.ZERO,Vector3(.353,.288,.321),"9adcf0",Vector3.ZERO,15)
	g.pod(Vector3(0,.004,.119),Vector3(.305,.229,.246),white,Vector3.ZERO,16)
	for s in [-1.,1.]:
		var p=Vector3(s*.124,.026,.344)
		g.pod(p,Vector3(.032,.055,.027),"2c587a",Vector3.ZERO,10)
		q.pod(p+Vector3(-.004,.021,.019),Vector3.ONE*.013,FOAM)
		g.pod(Vector3(.179*s,-.026,.315),Vector3(.04,.022,.033),"ee96a2")
		g.pod(Vector3(s*.34,-.024,.119),Vector3(.095,.083,.098),white)
		g.pod(Vector3(.136*s,-.192,.12),Vector3(.119,.103,.134),"669cc5")
	g.pod(Vector3(0,-.028,.371),Vector3(.018,.023,.018),"235063")
	for k in [-1,0,1]:
		g.shard(Vector3(k*.12,.188,-.04),.092,.248-abs(k)*.085,"77e3e0" if i==0 else "adadfc",Vector2(k*.11,.056))
		q.pod(Vector3(k*.209,.399-abs(k)*.076,0),Vector3.ONE*.025,FOAM,Vector3.ZERO,7)
	g.bake(skin,world.room.matte)
	q.bake(skin,world.room.neon,false)
	world._shadow(root,.369,.31)
	spirits.append([root,skin])

func _prop(world,bell):
	var root=_node(world.scenery)
	var g=Shape.new(world.lite)
	var q=Shape.new(world.lite)
	if bell:
		g.tube(UP*.13,UP*.606,.339,BRASS,.54,16)
		g.tube(UP*.208,UP*.267,.316,"ffc06e",.93,16)
		g.pod(UP*.59,Vector3(.202,.141,.202),"d99634")
		g.tube(UP*.664,UP*.97,.077,"b15c3d",.73)
		g.tube(UP*.906,UP*.992,.085,BRASS)
		g.pod(UP*.087,Vector3.ONE*.094,"bb6335")
		g.pod(UP*.741+Z*.083,Vector3.ONE*.068,"e94b39")
		for s in [-1,1]:
			g.pod(Vector3(.105*s,.751,.052),Vector3(.147,.068,.086),"ba3232",Vector3(0,0,.43*s))
		q.tube(UP*.129,UP*.175,.355,"fee99d",.96,16)
	else:
		g.tube(UP*.04,UP*.13,.197,"256695",1.12,16)
		g.tube(UP*.126,UP*.383,.21,FOAM,2.,20)
		g.tube(UP*.265,UP*.321,.339,"2774b1",1.136,20)
		g.tube(UP*.376,UP*.393,.391,"269185",1.,20)
		q.pod(UP*.392,Vector3(.346,.012,.346),"77ecf4",Vector3.ZERO,20)
		q.pod(UP*.413+Z*.143-X*.117,Vector3(.098,.011,.033),FOAM,Vector3(0,-.26,0))
	g.bake(root,world.room.matte)
	q.bake(root,world.room.neon,false)
	root.visible=false
	return root

func setup(world,d):
	jar=_node(world.scenery)
	duck=_node(world.scenery)
	jar.position=Room.world(d.JAR)
	bird_pos=d.JAR
	_pot(jar,world)
	_bird(duck,world)
	shade=_node(world.scenery)
	world._shadow(shade,.477,.337)
	for i in 2:_salt(world,i)
	model=[_prop(world,true),_prop(world,false)]
	var g=Shape.new(world.lite)
	for i in 16:
		var p=Vector3(sin(TAU*i/16.),0,cos(TAU*i/16.))
		g.block(p*.876+UP*.034,Vector3(.134,.04,.238),BRASS if i%4==0 else "83c9b6",Basis(UP,TAU*i/16.))
	_rim(g,.768,.052,.026,PATINA,18)
	_rim(g,.949,.052,.026,PATINA,20)
	var stone=g.bake(world.scenery,world.room.matte)
	stone.position=Room.world(d.BANK)

func _outside(c,point,centre,radius):
	var diff=(point-centre)/c.STEP
	if diff.length()>=radius:return point
	var away=diff.normalized() if diff.length()>.001 else Vector2.DOWN
	return c._walkable(centre+away*radius*c.STEP)

func tick(c,d,dt):
	var t=c.tick
	var rescued=d.phase=="safe"
	var freedom=smoothstep(.04,.785,d.age) if rescued else 0.
	if rescued:
		if d.age<=.8:
			bird_pos=d.JAR.lerp(d.JAR+Vector2(-50,58),freedom)
		else:
			var step=c._len(c.location-bird_pos)
			if step>102.:
				bird_pos=c._move_toward(bird_pos,c.location,dt*minf(310.,(step-90.)*4.75))
				gait+=dt*17.
			else:gait=0.
			# Give the ore and the pot their own footprint. The bird skirts
			# the edges rather than disappearing through a crystal.
			for item in c.rocks:
				bird_pos=_outside(c,bird_pos,item.pos,68.)
			bird_pos=_outside(c,bird_pos,d.JAR,76.)
			var to=c.location-bird_pos
			face=lerp_angle(face,atan2(to.x,maxf(to.y,-12.))*.78,1.-exp(-dt*6.))
	else:
		face=.235*sin(t*1.7)
	duck.position=Room.world(bird_pos)+UP*(lerpf(.52,.133,freedom)+1.074*sin(PI*freedom)+abs(sin(gait))*.077)
	duck.rotation=Vector3(-.047,face,.072*sin(gait)+.03*sin(t*2.))
	shade.position=Room.world(bird_pos)
	shade.visible=rescued
	neck.position=UP*(.916+.031*sin(4.27*t)+.115*d.call)+Z*.145
	neck.rotation=Vector3(-.379-.16*d.call,.152*cos(t*2.),.092*sin(t*2.6))
	eyes.scale.y=clampf(absf(fmod(t,3.17)-.404)*14.,.05,1.)
	beak.rotation.x=.069+d.call*.474
	body.visible=rescued
	for i in 2:
		wing[i].rotation.z=(1.-i*2)*(.185+sin(t*19.)*.12+.87*absf(sin(PI*freedom)*sin(t*22.)))
		foot[i].rotation.x=.63*sin(gait+i*PI)
		var wave=t*6.13+i*2.755
		var p=d.salt[i]
		var skin=spirits[i][1]
		spirits[i][0].position=Room.world(p)
		var sleepiness=.0 if not rescued else smoothstep(.45,1.6,d.age)
		skin.scale=Vector3(1.,1.-.48*sleepiness,1.)
		skin.position.y=.333+.172*absf(sin(wave))*(1.-sleepiness)-.107*sleepiness
		skin.rotation=Vector3(-.266+.12*sin(wave),.317*cos(t*2.11+i),.086*sin(wave))
	for i in 2:
		var item=model[i]
		item.visible=d.choice==i and d.phase!="seek"
		if item.visible:
			var carried=d.phase=="lead"
			var scale_factor=.65 if carried else 1.
			item.scale=Vector3.ONE*scale_factor
			item.rotation.z=.318*sin(t*18.)*d.peal if i==0 else .0
			if carried:
				var farmer=c.world.actor
				var hand=(farmer.pilot.global_transform*farmer.pilot.get_bone_global_pose(farmer.arms[1][2])).origin
				var pivot=Vector3(0,.841 if i==0 else .035,0)
				item.global_position=hand-item.basis*pivot+farmer.body.global_transform.basis*Vector3(.051,.021,.125)
			else:item.position=Room.world(d.BANK)
