extends RefCounted
const D=preload("res://yard_log.gd")
const Town=preload("res://town.gd")
const PATHS=[[9,0,3],[7,1,2],[5,11,6],[10,8,4]]
const TITLES=["还热着呢","碗底的花","请假半天","等到下一班"]
const OPEN=[
	"面团头上的麦穗一晃，我就知道哥哥又出炉了。有时我听不见门铃，等我跑过去，他连最后一只也送出去了。",
	"桂圆头上的花，跟我家老碗底下印的一样。搬走那年摔成了两半，我爹还用布包着。你说，该怎么修？",
	"青豆头上那片薄荷，林岫还会打这种结啊。上次我想去城里听半天课，走到桥边，又折回来查了一圈鸡舍。",
	"小舟在学船笛。以前最后一班船靠了岸，我才敲晚钟。现在我一敲，岸上的人就跑。总有人赶不上。"]
const OPTIONS=[
	["在门口挂条带子","让他给你留一只"],
	["把裂缝补起来","两半都留下"],
	["请人替你巡一圈","画一张巡诊图"],
	["先敲一声预告","让船多等一会儿"]]
const SEND=[
	["叶舟每天都要从窗下过。能请她教我打个风吹不掉的结吗？","那我也给哥哥留个字。叶舟知道怎么把信送进他围裙的口袋。"],
	["赵伯留着我爹的锔子。你去问他，缺了那一点白瓷要紧吗？","我想让它们并排站着。赵伯最会做这种细木活，帮我问问？"],
	["程汐每天查水尺，刚好顺路。你帮我问问，她愿不愿意搭把手？","程汐的图，连退潮时哪儿会打滑都画得出。帮我讨张旧的吧。"],
	["吴芹收着老船期表。你去看看，最后一班前头有个小墨点吗？","镇公所一直说船不能误点。你帮我问问吴芹，她赶过末班船吗？"]]
const MIDDLE=[
	["把带子绕两圈，尾巴留长一点。以前我妈送完最后一封信，就在车把上打这种结。","我试过。何满把那封信揉进面团里了。这回压在秤砣底下，他称第一勺面粉就能看见。"],
	["缺的那块是我磕掉的。我跟他爹抢最后一勺橘子酱，碗沿就碰上了门框。跟许婆说，我认账。","我用旧果箱做个双槽架。那箱子上有许婆的字，问问她，还记不记得碗底那朵花。"],
	["我能替她看上午那一趟。水尺下头有半块干石头，鸡鸭爱在那儿晒脚。下午换谁，你问问林岫。","这张背面正好是空的。鸡舍、浅沟、林口，我标好了。最后那个薄荷结，得去请林岫画。"],
	["有，那一点是我小时候点的。那会儿我站在窗口，看见船进湾就用笔尖戳一下。江渡还认得这记号吗？","赶过。没赶上。那晚是江渡的父亲划着小艇回来接我的。这事我一直没跟江渡提。"]]
const RELAY=[
	["拿这条红的去，何满一看就懂。系低一点，麦芽自己够得着。","我替麦芽留了半张信纸。你去问问何满，早上有没有挪过秤砣。"],
	["去问许婆要不要补那块缺口。她要说不用，你可别替她拿主意。","架子做好，先别上漆。让许婆摸摸箱沿，看看还认不认得。"],
	["替我问问林岫，下午有没有空。她要是点头，我就去跟唐杏交班。","把这张图摊给林岫看。她最熟林子那头的小路，漏了什么她知道。"],
	["去码头找江渡吧。陆笙那一声该敲在什么时候，得看船上的人。","你替我把那晚的事告诉江渡。那趟小艇的钱，到底算在谁账上了？"]]
const END=[
	["原来窗外那条带子是你们想的。麦芽挑了红的。今天第一炉还没开，她就已经坐在窗下了。","早上称面粉，秤砣底下压着一张纸。上面就四个字，连我也算。以后第一只归她。"],
	["赵伯还敢认账啊。缺口就留着吧，我一摸就知道哪边朝我。碗底这朵花是沈砚他娘刻的。","那时一家一只碗，印了花的，添第二碗不用再交钱。如今分成两半，也好，多坐一个人。"],
	["下午我去。唐杏上回守着那窝小鸭，一整夜都没合眼。你回去听听，今天轮到青豆叫我起床。","我在她画的路尽头添了一座桥，桥那边是去城里的车站。巡完这一圈，正好赶上车。"],
	["认得。陆笙先敲一声，我就在船头举起灯。等到第二声，哪怕只剩一个人，我也看得清。","父亲那本账里有一行，回去接人，油钱自付。今晚我也等一壶茶的工夫。你们替我听着钟。"]]
const ECHO=[
	["红带子一动，麦芽就朝炉房跑。","第一只面包还热着，纸上写着麦芽。"],
	["碗沿缺了一点，许婆一摸就认得。","一只碗分成两半，桌边多了个座位。"],
	["今天下午林岫替唐杏巡诊。","巡诊图上多了一座通往车站的桥。"],
	["头一声钟响时，船头会亮灯。","末班船会等一壶茶的工夫。"]]

static func stage(r):
	var n=r.get("street_step",0)
	if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or n!=int(n) or n<1 or n>3:return 0
	var answer=r.get("street_choice")
	if typeof(answer) not in [TYPE_INT,TYPE_FLOAT] or answer!=int(answer) or int(answer) not in [0,1]:return 0
	return int(n)

static func target(g,j):
	var r=D.Pin.record(g,j)
	var n=stage(r)
	return PATHS[j][n] if n<3 and D.Pin.worn(r) and r.get("owned")==true else -1

static func who(i):
	return Town.PEOPLE[i][0]

static func near(g,j,i):
	return j>=0 and D.leader(g)==j and target(g,j)==i and g.bay.resident_near(i) and g.book.parcel_person()!=i

static func advance(g,j,i,n,k):
	if not near(g,j,i) or k not in [0,1]:return false
	var r=D.Pin.record(g,j)
	if stage(r)!=n or (n>0 and int(r.street_choice)!=k):return false
	var old=g.market_snapshot()
	r.street_choice=k
	r.street_step=n+1
	if g.save_game():return true
	g.market_restore(old)
	return false

var j=-1
var actor
var old_pose
var old_scale
var start_step=0
var branch=0
var birds=[]

func setup(v):
	var g=v.g
	j=D.leader(g)
	for a in g.flock.actors:
		if is_instance_valid(a):
			birds.append([a,a.visible])
			a.hide()
	if j<0:return
	actor=g.flock.actors[j]
	if not is_instance_valid(actor):return
	old_pose=actor.transform
	old_scale=actor.scale
	actor.show()
	v.lens.with_bird=true
	update(v)

func restore():
	if is_instance_valid(actor):actor.transform=old_pose
	for pair in birds:
		if is_instance_valid(pair[0]):pair[0].visible=pair[1]
	birds.clear()
	actor=null

func update(v):
	if not is_instance_valid(actor):return
	var lens=v.lens
	var t=lens.timer
	var respond=1.-smoothstep(.25,1.25,v.elapsed) if v.mode=="tail_done" else 0.
	var shift=smoothstep(.0,.9,t)
	actor.position=lens.farmer.lerp(lens.partner,.42+.12*shift)+lens.front*.045+Vector3.UP*(.025+.08*respond*abs(sin(v.elapsed*6.)))
	actor.rotation.y=lens.yaw+.92+.19*sin(t*2.3)-respond*1.27
	actor.scale=old_scale*1.12
	actor.pose(t,.65*(1.-shift),0.,respond,.73*respond)

func offer(v):
	if not near(v.g,j,v.i):return
	v.zones.keepsake=Rect2(36,111,262,62)

func paint(v):
	if not v.zones.has("keepsake"):return
	v._card(36,111,262,62,Color("ffd787") if v.pressed!="keepsake" else Color("ffbc65"),29,Color("fff7dc"),3)
	v._text(42,142,250,"聊聊"+D.Pin.NAMES[j]+"   ›",23,Color("663e1f"),true,true)

func open(v):
	if not near(v.g,j,v.i):v.greet();return
	var r=D.Pin.record(v.g,j)
	start_step=stage(r)
	branch=int(r.street_choice) if start_step else 0
	var buttons=[["tail_a",OPTIONS[j][0]],["tail_b",OPTIONS[j][1]]]
	var text=OPEN[j]
	if start_step==1:
		text=MIDDLE[j][branch]
		buttons=[["tail_pass","把话带给"+who(PATHS[j][2])]]
	elif start_step==2:
		text=END[j][branch]
		buttons=[["tail_pass","把这段声音带回家"]]
	buttons.append(["back","再聊别的"])
	v.say(text,buttons,TITLES[j]+"    ·    "+D.NAMES[j],"think","tail")

func act(v,key):
	if key=="keepsake":
		if v.mode=="first":open(v)
		return
	if key=="tail_route":
		if v.mode!="tail_done":return
		var dst=target(v.g,j)
		if dst<0:return
		if v.g.bay.residents.housed==dst:
			v.say(who(dst)+"在屋里喝茶。等回到街上再带"+D.NAMES[j]+"找人吧。",[["back","知道了"]],TITLES[j])
			return
		v.b.close()
		v.g.bay.mark_resident(dst)
		return
	if v.mode!="tail" or not v.zones.has(key):return
	if start_step==0:branch=int(key=="tail_b")
	if not advance(v.g,j,v.i,start_step,branch):
		v.say("这次没能记下。我们等会儿再聊吧。",[["back","好"]],TITLES[j])
		return
	var line=SEND[j][branch]
	var opts=[["back","再聊一会儿"],["later","先走了"]]
	if start_step==2:
		line=ECHO[j][branch]+"回到鸡舍，点一下门边的铜铃。"
	else:
		var dst=target(v.g,j)
		if start_step==1:line=RELAY[j][branch]
		opts.push_front(["tail_route","标出"+who(dst)+"的位置"])
	v.say(line,opts,TITLES[j]+("   ·   铜铃有了新曲子" if start_step==2 else "   ·   "+D.Pin.NAMES[j]),"warm","tail_done")
	v.g.flock.calls.play(v.g,j,"pet")
