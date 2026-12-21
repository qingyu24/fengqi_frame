extends Control
# A dispatch is an actual consignment. Its price, quantity and passenger
# are sealed together and paid once inside the overnight transaction.
const TABLE=preload("res://hearth_table.gd")
const CARGO=[
	[["orange","橘子",3,66],["berry","草莓",2,46],["tomato","番茄",3,61],["carrot","胡萝卜",3,51],["pumpkin","金瓜",1,93]],
	[["bread","热面包",2,25],["soup","鱼汤",1,51],["jam","橘子酱",1,93]]]
const TENDERS=["青帆","银鱼","芦花","弦月","归雁"]
const MAIL=[
	["靠岸时还没开市。小的那只橘子，给了喊我起床的人。","草莓没压坏。小女儿数过了，最红的那只分成了两半。","熟透的先下锅。船上有个老头，把锅底那点汤都拿面包蘸走了。","这三根真脆。船头那只兔子听见刨皮声，从铺底下拱了出来。","金瓜切开了才发现，掏空的壳还能装半碗饭。"],
	["他把一只塞进了大衣口袋。明早去接第一班船，不用空肚子了。","船窗外面的雾散了，里头那层还在。有人慢慢地喝着热汤。","空罐留给我装纽扣吧。那点橘皮的苦味，跟小时候一样。"]]
var morning=true

static func available(g):
	return g.story.choices.size()>7 and int(g.story.choices[7]) in [0,1]
static func route(g):
	return int(g.story.choices[7])
static func name_of(g):
	return ["清晨菜市船","傍晚送饭船"][route(g)]
static func short(g):
	return "已装船" if g.story.get("ferry",{}).has("crate") else name_of(g)
static func inbox_ready(g):
	return g.story.m>11 and g.day>int(g.story.get("tides",{}).get("postmark",{}).get("day",-1))
# Older ledgers only store a voyage count. Finish that round in its original order.
static func remaining(g):
	var d=g.story.get("ferry",{})
	var base=int(d.get("sailed",0))%5
	var saved=d.get("queue",[])
	var result=[]
	if saved is Array and saved.size()==5-base:
		for i in saved:
			if typeof(i) not in [TYPE_INT,TYPE_FLOAT] or int(i) not in range(5) or int(i) in result:return range(base,5)
			result.append(int(i))
	return result if not result.is_empty() else range(base,5)

static func house(g):
	return remaining(g)[0]

static func met(g,i):
	return (int(g.story.get("ferry",{}).get("met",0)) & (1<<i))!=0

static func move_first(g,i,day):
	if g.day!=day or not inbox_ready(g) or not available(g):return false
	var d=g.story.get("ferry",{})
	var order=remaining(g)
	if d.has("crate") or not i in order or i==order[0] or not met(g,i):return false
	var old=g.market_snapshot()
	order.erase(i)
	order.push_front(i)
	d.queue=order
	if not g.save_game():
		g.market_restore(old)
		return false
	return true

static func favourite(g,i):
	return [[1,3,0,4,2],[0,1,2,0,1]][route(g)][i]
static func premium(g,i):
	return 12 if inbox_ready(g) and i==favourite(g,house(g)) else 0
static func price(g,i):
	return CARGO[route(g)][i][3]+premium(g,i)
static func settle(g):
	var d=g.story.get("ferry",{})
	var r=d.get("crate")
	if not r is Dictionary or int(r.day)>=g.day:return 0
	g.gold+=int(r.gold)
	d.last=r
	d.total=int(d.get("total",0))+int(r.gold)
	var order=remaining(g)
	var recipient=TENDERS.find(r.get("ship",""))
	order.erase(recipient if recipient in order else order[0])
	if recipient>=0 and int(r.get("premium",0))>0:
		var replies=d.get("replies",{})
		replies[r.ship]={"day":g.day,"gold":r.gold,"hand":r.get("hand",false),"meal":r.id in ["bread","jam","soup"]}
		d.replies=replies
	d.sailed=int(d.get("sailed",0))+1
	if order.is_empty():d.erase("queue")
	else:d.queue=order
	d.erase("crate")
	return int(r.gold)

static func open(b,note=""):
	var g=b.game
	if not available(g) or is_instance_valid(b.active):return
	b.wipe()
	b.page=7
	var morning_trip=route(g)==0
	var d=g.story.get("ferry",{})
	var pending=d.has("crate")
	var dock=g.bay.at_site("F")
	var last=d.get("last",{})
	var rows=CARGO[route(g)]
	var passenger=TENDERS[house(g)]
	b.blank(78,65,1124,669,Color("fff6df"),36,Color("e7c998"))
	var art=load("res://packet_service.gd").new()
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	art.morning=morning_trip
	art.size=Vector2(1280,800)
	b.root.add_child(art)
	b.label("浮 灯 渡 口    /    船 单",129,94,370,38,20,b.RED)
	b.label(name_of(g),127,138,356,70,42,b.TEAL)
	if inbox_ready(g):
		b.label("每天一单，次日结清",545,109,300,46,23,b.TEAL)
		var guest=int(b.get_meta("visit_boat",-1))
		if not dock or pending or guest not in range(5) or met(g,guest):guest=-1
		b.button("五户回邮",842,102,186,55,b.TIDES.inbox.bind(b,guest),false,21)
	else:b.label("先托运，次日结清。一天留一格。",543,109,504,46,25,b.TEAL)
	b.button("收起",1049,103,111,53,b.close,false,20)
	b.label("第 %02d 日     ·     运过 %d 趟     ·     共 %d 金"%[g.day,int(d.get("sailed",0)),int(d.get("total",0))],130,443,370,44,19,b.HINT)
	b.label("带回来的话" if last else "江渡的边注",129,510,378,40,21,b.RED)
	b.label("「"+str(last.ship)+"」已付 "+str(int(last.gold))+" 金。"+str(last.message) if last else ("空筐就交给我。菜市开门前，我能把这一筐送到。" if morning_trip else "我会把汤碗用旧棉被裹上。你见过海上起雾的样子吧？再冷也能吃上热的。"),128,559,353,123,21,b.INK)
	if dock:
		var mine=pending and not d.crate.get("hand",false)
		b.button("亲自送到船边" if mine else "试航   ·   认船屋",145,353,313,65,pilot.bind(b),true,22)
	if guest_valid(b) and dock and not pending:
		var person=int(b.get_meta("visit_boat"))
		b.button("拜访"+TENDERS[person],158,233,165,58,pilot.bind(b,person),false,21)
	if pending:
		var r=d.crate
		b.label("封  签       /      %03d"%int(r.day),554,223,550,44,21,b.RED)
		b.label(r.title+"   × "+str(int(r.count)),552,283,530,65,42,b.TEAL)
		b.label("送往「"+str(r.ship)+"」   ·   明早到账 "+str(int(r.gold))+" 金",555,367,560,54,25)
		b.label("已经亲手送达。明早照常结算。" if r.get("hand",false) else "想自己送就来渡口。留给江渡也能送到。",555,427,566,55,21,b.HINT)
		if r.get("hand",false):b.label(r.get("greeting",""),555,484,552,96,22,b.TEAL)
		b.button("收好船单",553,599,560,74,b.close)
		return
	b.label("送往「"+passenger+"」   ·   "+("金色一行含 12 金回邮加价" if inbox_ready(g) else "已扣除小灶预留的食材"),546,170,612,47,20,b.HINT)
	for i in rows.size():
		var row=rows[i]
		var have=TABLE.sale(g,row[0])
		var y=233+i*(72 if morning_trip else 100)
		var ok=have>=row[2]
		b.blank(543,y,595,63,Color("f5cf82") if premium(g,i) else (Color("efe5ca") if ok else Color("f5ecd6")),15)
		b.label("%s × %d"%[row[1],row[2]],561,y,167,63,23,b.INK)
		b.label("有 %d"%have,723,y,96,63,19,b.HINT)
		b.label("%d 金"%price(g,i),817,y,106,63,21,b.RED)
		if ok and dock:b.button("核对",940,y+3,194,57,confirm.bind(b,i,g.day),true,20)
		else:b.label(("待装船" if ok else "还缺 %d"%(row[2]-have)),933,y,194,63,20,b.TEAL,true)
	if not dock:b.button("标出浮灯船   ·   到船边装货",547,609,589,68,mark.bind(b))
	else:b.label(note if note else "装船后不能取回。余下的货照常可以去集市卖。",545,606,589,78,21,b.RED if note else b.HINT)

static func guest_valid(b):
	var guest=int(b.get_meta("visit_boat",-1))
	return guest in range(5) and inbox_ready(b.game) and not met(b.game,guest)

static func pilot(b,guest=-1):
	var g=b.game
	if not available(g) or not g.bay.at_site("F") or is_instance_valid(b.active):return
	b.wipe()
	g.journal.hide()
	var v=load("res://pilot_run.gd").new()
	b.active=v
	b.root.add_child(v)
	v.start(b,guest)

static func mark(b):
	b.close()
	b.game.bay.mark_site("F")

static func valid(g,i,day):
	if not available(g) or not g.bay.at_site("F") or g.day!=day:return false
	if g.story.get("ferry",{}).has("crate") or i not in range(CARGO[route(g)].size()):return false
	var r=CARGO[route(g)][i]
	return TABLE.sale(g,r[0])>=r[2]

static func confirm(b,i,day):
	var g=b.game
	if not valid(g,i,day):open(b,"东西变了，再核对一回。");return
	var r=CARGO[route(g)][i]
	b.wipe()
	preload("res://first_walk.gd").panel(b,4,"浮灯渡口   /   最后核对","送到「"+TENDERS[house(g)]+"」的%s × %d，明早到账 %d 金。\n封好就不能取回。你可以掌舵，也可以交给我。"%[r[1],r[2],price(g,i)])
	b.button("回去看看",357,655,362,68,open.bind(b),false)
	b.button("贴封签装船",749,655,411,68,send.bind(b,i,day))

static func send(b,i,day):
	var g=b.game
	if not valid(g,i,day):open(b,"船期或货物有变，没装上船。");return
	var old=g.market_snapshot()
	var d=g.story.get("ferry",{})
	var r=CARGO[route(g)][i]
	g.change_item(r[0],-r[2])
	d.crate={"day":day,"id":r[0],"count":r[2],"title":r[1],"gold":price(g,i),"premium":premium(g,i),"message":MAIL[route(g)][i],"ship":TENDERS[house(g)]}
	g.story.ferry=d
	if not g.save_game():
		g.market_restore(old)
		open(b,"没能写好船单，货还在背包里。")
		return
	g.sounds.play("coin")
	b.visit.lowland.refresh(b.visit)
	open(b)

func _poly(points,col):
	draw_colored_polygon(PackedVector2Array(points),Color(col))
func _draw():
	for y in range(97,707,14):draw_line(Vector2(508,y),Vector2(508,y+6),Color("c8ae7c"),1.5)
	for j in 2:draw_circle(Vector2(508,67 if j==0 else 732),16,Color("24453d"))
	var sky=Color("a2d3c9") if morning else Color("224254")
	var gold=Color("fff5bd") if morning else Color("ffecae")
	var ink=Color("15464c")
	for y in 209:draw_rect(Rect2(127,222+y,349,1.1),sky.lerp(Color("fdb879") if morning else Color("da7874"),float(y)/175.))
	for j in 9:
		var pos=Vector2(140+30*j,247+21*cos(j*2.3))
		if morning:
			draw_line(pos,pos+Vector2(41,0),Color("ffe6c388"),4,true)
		else:draw_circle(pos,1.55,gold)
	draw_circle(Vector2(388,285),31,gold)
	if not morning:draw_circle(Vector2(379,278),26,Color("6f5463"))
	for j in 7:
		var p=Vector2(134+j*48,351)
		var delta=34+25*sin(j*1.72)
		draw_circle(p+Vector2(24,16),delta*.52,Color("497370"))
	draw_rect(Rect2(127,357,349,74),Color("438c88") if morning else Color("264e62"))
	for j in 52:
		var x=137+posmod(113*j,291)
		var y=361+posmod(17*j,67)
		draw_line(Vector2(x,y),Vector2(x+12+posmod(51*j,32),y),Color("ffca87aa") if x>344 and x<420 else Color("a9dfce66"),2,true)
	_poly([Vector2(179,358),Vector2(375,362),Vector2(344,386),Vector2(209,386)],"593d32")
	draw_line(Vector2(179,357),Vector2(375,361),Color("c87841"),7,true)
	draw_line(Vector2(265,252),Vector2(265,359),ink,5,true)
	_poly([Vector2(258,264),Vector2(257,344),Vector2(200,344)],"f8e1aa")
	_poly([Vector2(272,260),Vector2(272,344),Vector2(343,341)],"fff3d0")
	_poly([Vector2(265,247),Vector2(309,255),Vector2(265,267)],"d25330")
	draw_circle(Vector2(296,319),11,Color("ce562d"))
	for x in [194,352]:
		draw_line(Vector2(x,337),Vector2(x,358),ink,3)
		draw_circle(Vector2(x,339),9,Color("ffd773"))
