extends RefCounted
# Small locations on the edges of existing paths, within reach of the player.
const BASIN=Vector3(4.81,.04,-2.87)
const OAK="!945732"
const PINE="!ce8a4c"
const WHITE="ffeabc"
const GREEN="!287461"
const STONE="#706855"
var pearl
var line
var apron
var colony
var crab
var gate
var point

func dock(t):
	var a=t.group(t.fixed,Vector3(-1.902,.041,-2.945))
	for x in [-.689,.689]:
		for z in [-.34,.34]:t.box(a,x,.416,z,.121,.85,.114,OAK)
	for j in 4:t.box(a,0,.868,(j-1.5)*.267,1.91,.133,.258,PINE)
	for x in [-.77,.77]:
		t.box(a,x,1.105,0,.06,.37,.759,OAK)
		t.box(a,x,1.316,0,.094,.06,.774,WHITE)
	for z in [-.35,.35]:t.box(a,0,1.055,z,1.59,.273,.065,GREEN)
	t.box(a,0,1.208,0,1.531,.083,.657,"45b4bc")
	for x in [-.39,.35]:
		for z in [-.29,.29]:t.box(a,x,1.426,z,.077,.54,.084,OAK)
		t.box(a,x,1.684,0,.144,.089,.77,WHITE)
		t.box(a,x,1.383,0,.06,.3,.54,"c07841")
	t.rod(a,Vector3(-.399,1.733,0),Vector3(-.399,1.933,0),.091,"bc4c25")
	t.box(a,-.4,1.946,0,.335,.061,.068,"d94726")
	t.rod(a,Vector3(.16,1.278,-.2),Vector3(.539,1.28,.214),.109,"e8a455")
	t._spot("赵伯的水槽","model",-1.89,-1.99,2.14)

func kiln(t):
	var a=t.group(t.fixed,Vector3(3.13,0,-2.779))
	for s in [-1,1]:
		t.tube(a,s*1.12,1.204,0,.089,2.398,OAK)
		t.rod(a,Vector3(s*1.12,2.263,0),Vector3(0,2.146,.18),.032,WHITE)
		t.box(a,.477*s,2.119,.18,.079,.29,.071,PINE).rotation.z=.23*s
	apron=t.group(t,Vector3(3.124,2.192,-2.566))
	for s in [-1,1]:
		t.rod(apron,Vector3(s*.482,-.051,0),Vector3(s*.271,-.315,.015),.063,"34556d")
		t.rod(apron,Vector3(s*.281,-.716,0),Vector3(s*.643,-.604,-.037),.063,"355575")
		t.rod(apron,Vector3(s*.643,-.604,-.037),Vector3(s*.777,-.834,.04),.06,"34556d")
		t.ball(apron,s*.235,-.346,.099,.059,.069,.048,"f5bf56")
	for j in 11:
		var x=(j-5)*.098
		var z=sin(j*1.535)*.031
		var h=1.021 if absf(x)<.305 else .586-.186*float(absf(x)>.41)
		t.box(apron,x,-1.304+h*.5,z,.107,h,.079,"305667" if j%2 else "396578")
		t.box(apron,x,-1.242,z+.043,.061,.021,.014,"f8d885")
	t.box(apron,.169,-.953,.077,.325,.346,.045,"efc49d")
	for j in 4:
		t.box(apron,.044+j*.083,-.957,.104,.046,.331,.012,"b54732")
		t.box(apron,.17,-.819-.083*j,.114,.322,.047,.01,"ce5a38")
		for k in 4:t.box(apron,.044+j*.083,-.819-.083*k,.121,.048,.048,.01,"932d21")
	t.batch(apron)
	t._spot("晾衣绳","photo",3.09,-1.76,2.48)

func dam(t):
	var a=t.group(t.fixed,BASIN)
	t.ball(a,0,.075,0,3.02,.362,1.989,"#537779")
	t.ball(a,0,.175,0,2.81,.281,1.679,"~4ac9c7")
	for j in 18:
		var r=j*TAU/18.
		var x=1.4*cos(r)
		var z=.831*sin(r)
		var height=.257+.162*absf(cos(2.2*j))-.135*sin(r)
		t.shape(a,Vector3(x,height*.4,z),Vector3(.657,height,.454),["#b7a578","#948773","#917560",STONE][j%4],-3).rotation.y=atan2(1.43*cos(r),sin(r)*.86)
		if j in [10,12,16,0]:t.leaf_spray(a,Vector3(x,height*.86,z),.485,"^67a045",9)
	for j in 19:
		t.ball(a,cos(j*4.1)*1.029,.281-.026*absf(sin(j)),sin(j*1.6)*.5,.042+.03*cos(j),.039,.035,WHITE)
	for x in [-1.082,1.081]:
		t.tube(a,x,.373,-.436,.109,.698,OAK)
		for y in [.65,.578,.521]:t.tube(a,x,y,-.436,.125,.042,WHITE)
		t.tube(a,x,.742,-.436,.139,.076,PINE)
	line=t.group(t,BASIN)
	for s in [-1,1]:
		t.rod(line,Vector3(1.076*s,.591,-.438),Vector3(0,.4,-.17),.048,"efbc68")
	for x in [-.81,-.42,-.04,.33,.72]:
		t.ball(line,x,.424+absf(x)*.185,-.177-absf(x)*.251,.164,.143,.137,"e86829" if x>0 else WHITE)
	t.batch(line)
	colony=t.group(t,BASIN)
	for i in 3:
		var shell=t.group(colony,Vector3((i-1)*.648,.331,.141 if i==1 else -.048))
		shell.rotation.y=(1-i)*.652
		shell.rotation.x=-.332
		for j in 9:
			var r=(j-4)*.251
			var shade=["fff2d4","ee9d82","ffc7a1"][j%3] if i!=1 else ["fff9d4","f4cc87","fff6ae"][j%3]
			t.ball(shell,.264*sin(r),.05-.028*absf(sin(r)),-.255*cos(r),.116,.092,.602,shade).rotation.y=-r
			t.ball(shell,.324*sin(r),.082,-.258*cos(r),.12,.08,.319,shade).rotation.y=-r
	t.batch(colony)
	pearl=t.group(t,BASIN+Vector3(.047,.61,-.083))
	t.ball(pearl,0,0,0,.302,.307,.302,"ffe9e0")
	t.ball(pearl,-.056,.076,.1,.093,.084,.094,"*ffffff")
	t.batch(pearl)
	crab=t.group(t,BASIN+Vector3(-.511,.29,.328))
	t.ball(crab,0,0,0,.29,.145,.233,"d65424")
	for s in [-1,1]:
		t.ball(crab,.044*s,.069,.07,.043,.066,.048,"382c1b")
		t.ball(crab,.177*s,.046,.137,.138,.087,.134,"ef7129")
		for i in 3:
			t.rod(crab,Vector3(.114*s,0,0),Vector3(.222*s,-.025,.034-.073*i),.027,"ce6328")
	t.batch(crab)
	gate=t.group(t,Vector3(.38,.681,-3.773))
	t.rod(gate,Vector3(-.641,-.345,.112),Vector3(.616,.56,-.292),.265,OAK)
	t.rod(gate,Vector3(.167,.23,-.111),Vector3(-.136,.55,0),.116,PINE)
	t.batch(gate)
	point=t._spot("潮池","pool",4.813,-1.709,1.441)
	update(t)

func update(t):
	if apron:apron.rotation.x=-.159+.098*sin(2.8*t.time)
	if not pearl:return
	var state=t.game.book.TIDES.state_of(t.game)
	var today=t.game.story.get("tides",{}).get("pool",{})
	gate.visible=state=="locked"
	line.visible=today.has("due")
	colony.visible=state in ["open","ready"] or line.visible
	pearl.visible=state=="ready"
	pearl.position.y=.673+.051*sin(t.time*3.2)
	crab.position.x=BASIN.x-.577+.207*sin(t.time*1.927)
	crab.rotation.y=.215*cos(t.time*2.28)
	point.title={"ready":"潮池 · 有珠光","locked":"礁石滩","empty":"潮池","growing":"潮池 · 贝苗","open":"潮池 · 退潮"}[state]

# Focus on the real pool. Restoring the previous camera must also work if
# a different pool state replaces this panel before the frame is over.
static func focus(b):
	var g=b.game
	var site=g.bay.parts.I
	site.sluice.update(site)
	var rig=Camera3D.new()
	g.add_child(rig)
	rig.environment=g.cam.environment
	rig.fov=36.
	rig.position=site.position+BASIN+Vector3(.185,2.71,3.062)
	rig.look_at(site.position+BASIN+Vector3(0,.058,.353))
	rig.current=true
	var hero=g.hero
	hero.hide()
	b.root.tree_exiting.connect(func():
		if not is_instance_valid(rig):return
		if rig.current and is_instance_valid(g.cam):
			g.cam.current=true
			if is_instance_valid(hero):hero.show()
		rig.queue_free()
	,CONNECT_ONE_SHOT)
	return rig

