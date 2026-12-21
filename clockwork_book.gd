extends RefCounted
# The six newest notes are a window display. Outstanding gifts outlive it.
const Line=preload("res://bread_line.gd")
const Doors=preload("res://doorways.gd")
const ORDER=[0,1,2,5,8,11]
const STOPS={0:2,1:1,2:6,5:5,8:4,11:11}
const TITLES={0:"信到水上",1:"刨花木马",2:"橘子熟了",5:"第一步",8:"还亮着的窗",11:"潮水转弯"}
const WORDS={
 0:["小时候我把信装进一只空糖盒，","放到河里，说要寄给海。","妈妈骑车追了两里，","才帮我补上邮票。"],
 1:["给徒弟做的第一匹马，","总往左歪。","他说，留着吧，师父。","它想拐弯呢。"],
 2:["那年大风，橘子落了一地。","我坐在树下发了一上午的愁。","后来听见鸟叫，才知道","林子里正开席。"],
 5:["那只小鸡站不起来，","我熬夜给它绑了两根竹片。","天亮一看，它自己走了三步，","正好走进我鞋里。"],
 8:["以前我总是最后一个回家。","有一天提早关了灯，","才看清对面那扇窗里，","有人一直没动筷子。"],
 11:["小时候画河，总画成直线。","母亲说，那你把咱家画哪儿？","我给河添了个弯，","刚好够放下那座桥。"]
}
const RESUME={
 0:"这回信没写地址。船头朝着你家的方向。",1:"底下那道浅浅的弧线，我来回刨了三遍。",2:"听到最后那两个高音了吗？那是来蹭饭的小家伙。",5:"给它留了半只壳。走累了，能坐一会儿。",8:"小屋的灯我给你留着。回来得晚，也认得门。",11:"我把那座桥搭宽了。下回一起走。"
}
const CLOTH_LINES=["麦穗的金黄，留给你。","还认得这抹海绿吗？","那天的太阳，我留下了。"]

static func place(i):return Doors.DOORS[STOPS[i]][4]
static func room(i):return Doors.DOORS[STOPS[i]][0]
static func name_of(i):return Line.Names.name_of(i)
static func natural(x):
	return (x is int or x is float) and is_finite(x) and int(x)==x and x>=0
static func data(g):
	var d=g.story.get("music_boxes",{})
	return d if d is Dictionary else {}
static func ledger(g):
	var stock=data(g).get("pieces",{})
	var result={}
	if stock is Dictionary:
		for i in ORDER:
			var a=stock.get(str(i))
			if not a is Dictionary or not natural(a.get("cloth")) or int(a.cloth)>2:continue
			if not natural(a.get("day")) or a.day<1 or a.day>g.day:continue
			var got=a.get("got",0)
			if not natural(got) or (got>0 and (got<=a.day or got>g.day)):got=0
			result[str(i)]={"who":i,"day":int(a.day),"cloth":int(a.cloth),"got":int(got)}
	# Recover the oldest surviving cloth for a person from a 1.30 save.
	for p in Line.flags(g):
		var i=int(p.who)
		if i in ORDER and not result.has(str(i)):
			result[str(i)]={"who":i,"day":int(p.collected),"cloth":int(p.cloth),"got":0}
	return result
static func remember(g):
	var d=data(g).duplicate(true)
	d.pieces=ledger(g)
	g.story.music_boxes=d
static func rows(g,where):
	var list=[]
	var home=where=="home"
	var pin=data(g).get("pin",-1)
	for p in ledger(g).values():
		if home:
			if p.got>0:list.append(p)
		elif p.got==0 and p.day<g.day and (where=="" or room(p.who)==where):list.append(p)
	list.sort_custom(func(a,b):return a.got>b.got if home else a.day>b.day)
	if home and natural(pin):
		for p in list:
			if p.who==int(pin):
				list.erase(p)
				list.push_front(p)
				break
	return list
static func info(g,who):return ledger(g).get(str(int(who)),{})
static func invitation(g,i):
	var p=info(g,i)
	if p.is_empty() or p.got>0:return ""
	return ("明天来" if g.day==p.day else "去")+place(p.who)+"，听听我给你留的曲子。"
static func morning(g):
	var pending=rows(g,"")
	if pending.is_empty():return ""
	var p=pending[0]
	if g.day!=p.day+1:return ""
	return name_of(p.who)+"在"+place(p.who)+"的圆桌上留了件回礼。"
static func greeting(g,i):
	var p=info(g,i)
	if p.is_empty():return ""
	if p.got==0 and g.day>p.day:
		return "上回的面包，多谢了。我在"+place(i)+"的圆桌上给你留了件东西，试着转一转发条。"
	if p.got==g.day:return RESUME[i]
	return ""
static func store(h,item,day):
	if not is_instance_valid(h) or not h.is_inside_tree() or h.exiting or not h.panel_active:return false
	var g=h.game
	if g.day!=day or g.book.active!=h or not is_instance_valid(h.music_ui) or not h.music_ui.live:return false
	if not item is Dictionary or not natural(item.get("who")):return false
	var i=int(item.who)
	var old_rows=ledger(g)
	var p=old_rows.get(str(i),{})
	if p.is_empty() or p!=item or p.day>=day or item!=h.music_ui.current:return false
	var home=h.room_id=="home"
	if home:
		if not h.bedroom or p.got==0:return false
	elif p.got!=0 or h.room_id!=room(i) or not h.music_ui.heard:return false
	var near=false
	for k in h.points.size():
		if h.points[k].action=="music_box" and h._distance(k)<1.2:near=true
	if not near:return false
	var prior=g.market_snapshot()
	if not home:p.got=day
	g.story.music_boxes={"pieces":old_rows,"pin":i}
	return Line.Goods.commit(g,prior)
