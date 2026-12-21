extends RefCounted
# South channel. All positions on the water derive from the save clock.
const BERTH=Vector2(-3.47,7.17)
const INBOUND=17.62
const LAND=18.2
const CAST_OFF=18.7
const END=19.37
const HOT=Rect2(953,115,292,68)
const KEY="south_lamp_day"
var hull
var arm
var flare
var lamp
var wake
var foam=[]
var started=-1.
var last_hour=-1.
var announced=false

static func answered(g):
	return int(g.story.get(KEY,-1))==g.day

static func alongside(g):
	return g.clock>=LAND and g.clock<CAST_OFF

static func line(g):
	if answered(g):return "蓝帽子回了两下。小时候我在船上，妈在岸上。她说闪一下是饭好了，闪两下是还给我留了热的。"
	if g.clock<LAND:return "傍晚六点十二分，南边栈道会来一艘小船。看见蓝帽子举灯，就替我回一盏吧。"
	if alongside(g):return "靠岸了！去南边的栈道，给戴蓝帽子的回一盏灯吧。"
	return "已经离岸了。明晚六点十二分，再到南边栈道来吧。"

static func reach(b):
	var p=b.xz(b.game.hero.position)-b.PLACES.F
	return p.y>=2.65 and absf(p.x-BERTH.x)<3.58 and b.active=="F"

static func panel(b):
	return reach(b) and b.game.clock>=17.9 and b.game.clock<CAST_OFF+.09 and not b.game.locked and not b.game.overview and not b.game.photo and not b.ducks.focused() and b.route.is_empty()

static func allowed(b):
	return panel(b) and alongside(b.game) and not answered(b.game)

static func paint(b,u):
	if not panel(b):return
	var g=b.game
	var live=allowed(b)
	var words="给客船回灯" if live else ("船灯已回应" if answered(g) else "客船离岸" if g.clock>=CAST_OFF else "客船  ·  18:12 靠岸")
	var y=HOT.position.y+(3 if live and u.down==63 else 0)
	u.pill(HOT.position.x,y,HOT.size.x,HOT.size.y,b.GOLD if live else b.INK,29,b.PAPER)
	u.text(HOT.get_center().x,y+42,words,24,b.INK if live else b.PAPER,true,0)

func signal_from_shore(b):
	if not allowed(b):return
	var g=b.game
	var old=g.story.get(KEY)
	g.story[KEY]=g.day
	if not g.save_game():
		if old==null:g.story.erase(KEY)
		else:g.story[KEY]=old
		g.say("灯还没点亮，存档失败。可以再试一次")
		return
	started=b.parts.F.time
	g.sounds.play("ding",-15.,.78)
	g.say("岸灯亮了，看看船头的蓝帽子")

func build(t):
	hull=t.group(t)
	hull.name="SouthLaunch"
	hull.visible=false
	var planks=t.group(hull)
	for i in 5:
		t.shape(planks,Vector3(0,.01+i*.117,0),Vector3(4.03+.216*i,.143,1.28+i*.142),["!4a281e","!713720","#19716a","!7e4028","#f1b854"][i],16,1.04)
	t.shape(planks,Vector3(0,.514,0),Vector3(4.61,.096,1.74),"!ae6538",16)
	for s in [-1,1]:
		for x in [-1.59,-.47]:
			t.tube(planks,x,1.072,s*.564,.082,1.12,"!75391a")
		t.box(planks,-1.03,.752,s*.572,1.294,.352,.068,"#bc3b1a")
		for k in 4:t.box(planks,-1.53+.33*k,.766,.62*s,.06,.338,.045,"#efd698")
		t.rod(planks,Vector3(.51,.56,s*.805),Vector3(1.98,.71,s*.455),.062,"!512b1f")
		t.tube(planks,1.98,.677,s*.455,.092,.298,"!7d4327")
	# Cambered canvas canopy with a scalloped leading edge.
	for j in 9:
		var z=(j-4)*.186
		var y=1.855-.45*z*z
		var c="#207a75" if j%2==0 else "#ffe5ae"
		t.box(planks,-1.035,y,z,1.75,.084,.23,c).rotation.x=.8*z
		t.ball(planks,-.165,y-.052,z,.084,.221,.229,c)
	for x in [-1.56,-.51]:
		t.tube(planks,x,1.312,.647,.213,.342,"*ff9a28",1.12)
		t.tube(planks,x,1.12,.647,.19,.064,"!632b1d")
	# A seated passenger, a rope-wrapped parcel and the signal keeper.
	for j in 2:
		var x=[-.96,.853][j]
		var y=[.733,.902][j]
		for s in [-1,1]:t.ball(planks,x+.13*s,y-.18,0,.214,.36,.241,"#25374a")
		t.ball(planks,x,y+.014,0,.604,.618,.47,"#bc3a20" if j==0 else "#167578")
		t.ball(planks,x,y+.348,.006,.603,.55,.58,"#fbb579")
		t.ball(planks,x,y+.45,.112,.641,.488,.491,"#47211a")
		for s in [-1,1]:
			t.ball(planks,x+s*.126,y+.34,-.255,.051,.091,.041,"#41201a")
			t.ball(planks,x+s*.185,y+.281,-.212,.069,.046,.034,"#f87a5a")
		t.ball(planks,x,y+.582,0,.787,.093,.732,"#ffb73a" if j==0 else "#093760")
		t.ball(planks,x,y+.643,0,.582,.282,.534,"#eb8033" if j==0 else "#2269ad")
		t.ball(planks,x,y+.159,0,.642,.144,.494,"#ffb634")
	t.box(planks,.007,.736,.32,.55,.315,.413,"!b57741")
	t.box(planks,.007,.74,.32,.085,.335,.435,"#f7d795")
	t.batch(planks)
	arm=t.group(hull,Vector3(1.08,1.016,-.11))
	t.rod(arm,Vector3.ZERO,Vector3(.46,.12,0),.17,"#14635c")
	t.ball(arm,.46,.12,0,.19,.184,.187,"#ffbe80")
	t.batch(arm)
	flare=t.group(hull)
	t.tube(flare,0,0,0,.286,.349,"*ffbe35",1.08)
	for s in [-1,1]:t.tube(flare,0,.19*s,0,.259,.052,"!613123")
	t.batch(flare)
	lamp=t.group(t,Vector3(BERTH.x,.766,5.71))
	t.tube(t.fixed,BERTH.x,.343,5.71,.168,.789,"!77381a")
	t.tube(lamp,0,.186,0,.378,.471,"*ffb629")
	t.tube(lamp,0,.459,0,.443,.088,"#ae321c")
	t.batch(lamp)
	lamp.visible=false
	wake=t.group(t)
	for j in 2:
		var a=t.group(wake)
		for s in [-1,1]:
			for k in 6:
				t.ball(a,-.91-.498*k,.016,.0+s*(.72+.13*k),.49-.045*k,.034,.137,"#d7f5e4")
		t.batch(a)
		foam.append(a)
	wake.visible=false

func tick(t):
	var g=t.game
	var h=g.clock
	var now=t.time
	var reply=now-started if started>=0. else 100.
	var seen=answered(g)
	lamp.visible=seen and h>=LAND
	if lamp.visible:lamp.scale.y=1.+.08*sin(now*4.)
	hull.visible=h>=INBOUND and h<END
	if not hull.visible:
		wake.visible=false
		last_hour=h
		return
	var arrive=1.-clampf((h-INBOUND)/(LAND-INBOUND),0.,1.)
	var away=clampf((h-CAST_OFF)/(END-CAST_OFF),0.,1.)
	var x=BERTH.x-21.*arrive*arrive+28.*away*away
	var z=BERTH.y+2.8*arrive*arrive+2.1*away*away
	var wave=now*2.17
	hull.position=Vector3(x,-.289+.042*sin(wave),z)
	hull.rotation=Vector3(.035*cos(wave*.77),.131*arrive-.076*away,.019*sin(wave+.52))
	wake.visible=arrive+away>.06
	if wake.visible:
		wake.position=Vector3(x,-.244,z)
		for j in 2:
			var f=fmod(now*1.34+j*.5,1.)
			foam[j].position.x=-f*.69
			foam[j].scale=Vector3(1.,1.,.87+f*.21)*minf(1.,(arrive+away)*4.)
	var greeting=alongside(g) or reply<2.
	var angle=.18+.09*sin(wave)
	var pulse=0.
	for delay in [.18,.94]:
		pulse+=smoothstep(delay,delay+.23,reply)*(1.-smoothstep(delay+.29,delay+.55,reply))
	if greeting:angle=.7+.187*cos(wave)+.711*pulse
	arm.rotation.z=angle
	flare.position=arm.position+Vector3(.46,.12,0).rotated(Vector3.BACK,angle)+Vector3(0,.298,0)
	flare.scale=Vector3.ONE*(1.+.52*pulse+.053*sin(now*5.))
	if g.hero.position.distance_to(t.position+hull.position)<12.:
		if last_hour>0. and last_hour<LAND and h>=LAND and h-last_hour<.04:g.sounds.play("ding",-17.,.62)
		if reply>1.15 and reply<2.8 and not announced:
			announced=true
			g.sounds.play("ding",-13.,1.23)
			g.say("船头回了两下灯，去问问何满吧" if not g.bay.residents.on_errand(g.bay,3) and g.bay.residents.all[3].p.zone=="F" else "船头回了两下灯")
	last_hour=h
