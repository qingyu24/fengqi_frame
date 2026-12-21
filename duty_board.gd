extends RefCounted

const PEOPLE={"oven":3,"post":0,"port":4,"bell":10,"grove":6,"orchard":2,"kiln":7,"dam":11}
const NOTES={
	"oven":"面包用布盖着，别扎紧袋口，热气要是回不去，脆皮就软了。",
	"post":"寄往渡口的信压在黄铜镇纸下。起风时，千万先关右边那扇窗。",
	"port":"潮线每天都在换地方。把船缆多放半臂，涨潮时船才不会歪。",
	"bell":"别急着敲第二下。风顺的时候，对岸能把头一声送回来。",
	"grove":"有一双小脚印停在水尺边。顺着看就好，别踩进芦苇。",
	"orchard":"向阳的橘子先留着。过两场雨，背阴的那几颗也就甜了。",
	"kiln":"架子上那只蓝釉碗还有余温。等它凉透，再看釉色往哪边流。",
	"dam":"纸角卷起来了，麻烦拿尺子压一压。水位得沿着同一道刻痕读。"
}
const GREEN=Color("16584d")
const GOLD=Color("f3c676")
const INK=Color("293e35")
const RUST=Color("99512c")
const PAPER=Color("fff6de")

static func baking(g):
	var b=g.bay
	if b==null:return true
	var town=b.residents
	if town.all.size()<=3:return true
	var n=town.all[3]
	return n.p.zone=="B" and n.slot==0 and not town.on_errand(b,3) and n.at.distance_to(b.world_point(g.book.entrances.list[3]))<5.6

# Only the first batch and the skillet actually occupy the indoor counter.
static func counter(g):
	if g.story.m==2 and g.book.parcel_person()<0:
		return "进店见何满" if baking(g) else "纸包已留好"
	if preload("res://skillet_rules.gd").meeting(g):return "小灶烙饼"
	return "烤炉可用"

static func status(b,room):
	if room=="store":
		return "夜间自助" if b.game.clock>=preload("res://counter_keeper.gd").CLOSE else "桂姨在店"
	if room=="oven":return counter(b.game)
	if not PEOPLE.has(room):return ""
	var i=PEOPLE[room]
	if i==b.residents.housed:return "在农舍做客"
	return b.resident_action(i)

static func contact(b,p):
	if p.get("target")!="door" or not PEOPLE.has(p.room):return -1
	var i=PEOPLE[p.room]
	if i>=b.residents.all.size() or b.resident_near(i):return -1
	if i==3 and counter(b.game) in ["进店见何满","小灶烙饼"]:return -1
	return i

static func place(b,i):
	if i==b.residents.housed:return "风栖农舍"
	var job=b.resident_action(i)
	if job.begins_with("正去"):return job
	var zone=b.resident_zone(i)
	return b.name_of(zone) if zone in b.PLACES else "镇外小路"

static func stamp(hour):
	var minutes=roundi(hour*60)
	return "%02d:%02d"%[int(minutes/60),minutes%60]

static func show(h):
	if h.exiting or h._panel_open() or not PEOPLE.has(h.room_id):return
	var g=h.game
	var book=g.book
	var bay=g.bay
	var town=bay.residents
	var i=PEOPLE[h.room_id]
	var person=town.all[i]
	var who=book.D.PEOPLE[i][0]
	var area=bay.name_of(person.p.zone)
	var work=town.activity(bay,i)
	var inside=i==3 and is_instance_valid(h.baker)
	if i==town.housed:area="风栖农舍"
	elif inside:
		area="面包房内"
		work="看着第一炉"
	elif i==3 and h.range_table and h.range_table.scene!="done":
		area="面包房内"
		work="照看平底锅"
		inside=true
	elif person.p.zone=="":area="镇外小路"
	h._reset_route()
	h.stick.reset()
	h.press_id=-9
	h.panel_active=true
	h.overlay.hide()
	book.layer=83
	book.wipe()
	book.blank(108,84,1064,654,Color("19241f66"),34)
	book.blank(108,71,1064,654,PAPER,34,GOLD)
	book.blank(131,93,1018,79,GREEN,23)
	book.label(h.theme_data[0]+"    /    今日去向",164,102,657,60,27,PAPER)
	book.label("第 %d 天   %s"%[g.day,stamp(g.clock)],820,102,280,60,21,GOLD,true)
	book.blank(146,197,322,281,Color("f5dfb9"),23)
	book.person(i,176,205,262)
	book.label(who+"的便条",149,487,318,48,25,GREEN,true)
	var msg=NOTES[h.room_id]
	if i==3 and not inside and g.story.m==2 and book.parcel_person()<0:
		msg="第一炉给你留了两只。胡萝卜放回空篮里，纸包上的字别弄湿了。"
	book.label(msg,161,532,301,134,21,INK)
	book.label("现在   ·   "+area,506,193,610,50,27,GREEN)
	book.label(work,506,244,610,43,21,RUST)
	for j in 3:
		var row=town.shift_at(i,j)
		var y=304+j*75
		var highlight=j==person.slot and not town.on_errand(bay,i) and not inside
		book.blank(496,y,625,66,Color("d4e9d3") if highlight else Color("f5e9cc"),16)
		book.label(stamp(row[0]),508,y,110,66,21,GREEN,true)
		book.label(bay.name_of(row[1]),632,y,181,66,21,INK)
		book.label(row[4],818,y,294,66,21,INK)
	var carried=book.parcel_person()
	if carried>=0:
		book.button("出门继续送面包给"+book.D.PEOPLE[carried][0],499,532,617,56,leave.bind(h,carried),false,20)
	else:book.label("上面是原定行程，路标会跟着人走。",504,532,611,48,19,book.HINT)
	book.button("留在屋里",498,601,202,79,book.close,false,22)
	if inside:
		book.button("去柜台" if h.baker else "去看小灶",716,601,403,79,at_counter.bind(h),true,23)
	else:
		book.button("出门找"+who,716,601,403,79,leave.bind(h,i),true,23)

static func at_counter(h):
	if h.exiting or h.game.book.active!=h or not h.panel_active:return
	h.game.book.close()
	for j in h.points.size():
		if h.points[j].action in ["baker","skillet"]:
			h._target(j)
			return

static func leave(h,i):
	if h.exiting or h.game.book.active!=h or not h.panel_active:return
	h.game.book.close()
	h._exit({"find_worker":i})

static func parcel(h):
	var a=h.group(h,Vector3(-2.52,1.045,.36))
	a.rotation.y=-.15
	h.box(a,0,.127,0,.62,.24,.68,"d39a57")
	h.box(a,0,.245,0,.63,.045,.69,"f5ce85")
	for s in [-1,1]:h.box(a,0,.205,s*.34,.54,.082,.054,"bb7641")
	h.box(a,0,.154,0,.051,.27,.716,"964b32")
	h.box(a,0,.155,0,.657,.272,.045,"964b32")
	h.box(a,.055,.305,.024,.4,.018,.25,"fff6d5").rotation.y=.24
	h.ball(a,-.08,.331,.09,.107,.05,.101,"c84c33")
	for j in 3:h.box(a,.098,.319,-.035+.049*j,.193,.013,.011,"84603a").rotation.y=.24
	return a

static func exchange(h):
	var a=h.group(h,Vector3(-1.722,1.043,.36))
	h.tube(a,0,.147,0,.55,.27,"8a4b27",1.18)
	for j in 4:h.tube(a,0,.044+j*.079,0,.59+j*.025,.036,"edb564")
	h.tube(a,0,.287,0,.58,.012,"6d381c")
	var carrot=h.group(a,Vector3.ZERO)
	h.ball(carrot,0,.361,.015,.242,.53,.232,"ff8126").rotation.z=-.81
	h.ball(carrot,.123,.471,.012,.192,.127,.192,"ffac33")
	h.leaf_spray(carrot,Vector3(.153,.502,0),.275,"^619432",6)
	carrot.visible=false
	return carrot
