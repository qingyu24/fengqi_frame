extends Node3D
# Stand on a quarter-metre navigation cell. The brook shares the forest's
# catches and uses the existing crossing instead of a second jetty.
const ZONES=["C","F","I",""]
const NAMES=["白鹭溪","浮灯渡口","风栖外湾","农场东桥"]
const SEATS=[Vector2(5.25,-3.75),Vector2(5.25,-4.75),Vector2(2.75,5.75),Vector2(8.75,-.75)]
const DECKS=[Rect2(4.57,-4.11,1.36,1.99),Rect2(4.57,-5.16,1.36,3.04),Rect2(2.07,4.2,1.36,1.99)]
const BOB_OFFSETS=[Vector3(1.355,-.19,-2.616),Vector3(-.141,-.19,2.315)]
const OAK="815038"
const BRASS="ffbc4b"
const DARK="403339"
const LACE="ffe7af"
const TEAL="236769"
const RED="ee5830"
var game
var seat=0
var clock=0.
var bob
var ripples=[]
var shoal=[]

static func point(i):
	var v=SEATS[i]
	return {"zone":ZONES[i],"title":NAMES[i]+" · 钓鱼","target":"fish","spot":i,
		"pos":Vector3(v.x,.05,v.y),"node":null,"npc":null,"height":1.8}

func build(g,parent,i):
	game=g
	seat=i
	position=point(i).pos-Vector3.UP*.05
	if i>=2:rotation.y=PI
	parent.add_child(self)
	var a=g.group(self)
	if i!=3:
		var depth=[2.18,1.93,2.31][i]
		var planks=[["b47943","c58b51","d09960","b87943"],["955a38","ad7443","bd7a4d","c78858"],["b98869","9f7254","c29775","d09a6f"]][i]
		for j in 9:
			var z=-.76+(j+.5)*depth/9.
			g.shape(a,Vector3(0,-.046,z),Vector3(2.66,.202,depth/9.-.011),planks[(j+i)%4],0)
			for side in [-1.,1.]:
				g.tube(a,side*1.045,.057,z,.052,.011,DARK)
		for x in [-1.14,1.14]:
			g.box(a,x,-.146,.31,.19,.235,depth,OAK)
			g.tube(a,x,-.09,-.576,.318,1.192,OAK)
			g.tube(a,x,.506,-.576,.319,.037,"d09960")
			for j in 3:g.tube(a,x,.218+.066*j,-.576,.343,.061,LACE)
		# A softly glowing caged lamp by the bait pail.
		g.tube(a,1.14,.581,-.576,.436,.119,DARK)
		g.ball(a,1.14,.835,-.576,.377,.487,.377,"*ffb447")
		g.tube(a,1.14,1.101,-.576,.526,.188,[TEAL,RED,"31557c"][i],.205)
		g.ball(a,1.14,1.222,-.576,.112,.115,.112,BRASS)
		for x in [.977,1.303]:g.tube(a,x,.822,-.576,.032,.408,DARK)
		var p=g.group(a,Vector3(1.,.061,.239))
		g.tube(p,0,.235,0,.415,.455,TEAL,1.26)
		g.tube(p,0,.45,0,.552,.058,BRASS)
		g.tube(p,0,.481,0,.48,.018,"459bb1")
		g.tube(p,0,.067,0,.453,.051,DARK)
		for x in [-.261,.261]:g.tube(p,x,.491,0,.035,.522,LACE)
		g.rod(p,Vector3(-.275,.746,0),Vector3(.275,.746,0),.071,OAK)
	# The east rod is lashed to the outside of the bridge railing.
	parent.batch(a)
	a=g.group(self)
	a.add_to_group("shore_rod")
	var base=Vector3(-.874,.077,.063) if i!=3 else Vector3(-.592,.453,-.939)
	var cast=BOB_OFFSETS[0] if i<2 else -BOB_OFFSETS[1]
	var tip=Vector3(cast.x,2.044,cast.z)
	var joint=base.lerp(tip,.69)+Vector3.UP*.218
	g.rod(a,base,joint,.079,OAK,.645)
	g.rod(a,joint,tip,.052,BRASS,.37)
	g.rod(a,base,base.lerp(joint,.281),.111,DARK)
	for j in [.24,.37,.41,.89]:g.rod(a,base.lerp(joint,j),base.lerp(joint,j+.044),.116 if j<.29 else .091,BRASS)
	var reel=base.lerp(joint,.33)
	g.rod(a,reel-Vector3.RIGHT*.125,reel+Vector3.RIGHT*.125,.261,RED)
	g.rod(a,reel-Vector3.RIGHT*.142,reel+Vector3.RIGHT*.142,.146,BRASS)
	g.rod(a,tip,Vector3(tip.x,-.089,tip.z),.014,LACE)
	parent.batch(a)
	bob=g.group(self,Vector3(tip.x,-.144,tip.z))
	bob.add_to_group("shore_rod")
	g.ball(bob,0,0,0,.213,.375,.213,RED)
	g.tube(bob,0,.043,0,.21,.076,"fff9d1")
	g.tube(bob,0,.21,0,.034,.14,DARK)
	g.ball(bob,0,.291,0,.081,.08,.081,"*ffd15d")
	for j in 2:
		var ring=MeshInstance3D.new()
		ring.mesh=TorusMesh.new()
		ring.mesh.outer_radius=.54
		ring.mesh.inner_radius=.462
		ring.mesh.rings=22
		ring.mesh.ring_segments=4
		ring.material_override=g.material("a3f6d8")
		ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.position=Vector3(tip.x,-.258,tip.z)
		add_child(ring)
		ring.add_to_group("shore_rod")
		ripples.append(ring)
	for j in (2 if g.compact else 3):
		var fish=g.group(self)
		var ink="236574" if j!=1 else "348388"
		g.ball(fish,0,0,0,.604,.038,.215,ink)
		for side in [-1.,1.]:g.ball(fish,-.324,0,.055*side,.245,.035,.084,ink).rotation.y=.56*side
		g.batch(fish)
		fish.add_to_group("shore_rod")
		shoal.append(fish)
	_process(0.)

func _process(dt):
	if not is_visible_in_tree() or game.locked:return
	if global_position.distance_squared_to(game.hero.position)>441.:return
	clock+=dt
	bob.position.y=-.144+.032*sin(clock*3.2)
	bob.rotation.z=.16*sin(clock*2.3)
	for j in 2:
		var t=fmod(clock*.52+.5*j,1.)
		var r=.308+.885*t
		ripples[j].scale=Vector3(r,.16,r)
		ripples[j].position.y=-.258-.055*pow(t,5.)
	for j in shoal.size():
		var phase=clock*(.61+.141*j)+2.14*j
		var width=.672 if seat==3 else 1.39
		var depth=.84+j*.13
		shoal[j].position=Vector3(width*sin(phase)+(.285 if seat<2 else -.251),-.254,-2.676+depth*cos(phase))
		shoal[j].rotation.y=atan2(depth*sin(phase),width*cos(phase))+.109*sin(clock*9.+j)
