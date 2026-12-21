extends RefCounted
# Three cakes share a fire. Warmth belongs to a face, never to a burner.
const Book=preload("res://print_book.gd")
const Goods=preload("res://stoop.gd")
const Names=preload("res://shared_notes.gd")
const PEOPLE=[3,9]
const DAWN=8.
const EARLY_END=11.42
const LATE=15.26
const LATE_END=16.03
const READY=.58
const CRISP=.88
const BURNT=1.30
const TASTE=["软","脆","软","脆","脆","软","脆","软","脆","软","软","脆"]
const ANSWER=[
	"信要送进每一道门，我今天倒也收着一件。","我把案板翻了个面，这边没有锯末。来，坐。",
	"树下好纳凉。我把头一筐橘子也提过来。","","船开了两趟才靠岸。你还真的等到了。",
	"先让我洗个手。今天总算没把午饭忘在鸡棚。","我往这块石头上坐了三年，还是第一次有人送饭。",
	"正好试试这只新碟子。等一等，我把它洗干净。","我先把账本合上。今天这顿，别记在账上。","",
	"听见钟响就歇一会儿。以前这话总说给别人听。","等我把水位记下来。上次没顾上，回来已经涨了两格。"]
const FILL=["萝卜丝","草莓","番茄","甜橘","金瓜","麦香","鲜鱼","香草","橘酱","鱼汤"]
const DENSITY=[1.,1.12,.97,1.03,.91,1.15,.94,1.08,1.18,.90]
var pans=[]
var source=[]
var heat=[.9,.6,.43]
var order=[0,1,2]
var timer=0.
var active=false
var slow=false
var fav=0
var cooked=0
var day=0
var window=0
static func data(g):
	var d=g.story.get("skillet",{})
	return d if d is Dictionary else {}
static func parcel(g):
	var p=data(g).get("parcel",{})
	if not p is Dictionary or p.get("item","") not in Goods.IDS or p.get("feel","") not in ["软","脆","焦"]:return {}
	for k in ["a","b"]:
		if not typeof(p.get(k)) in [TYPE_FLOAT,TYPE_INT] or not (p[k]>=READY and p[k]<=1.46):return {}
	return p
static func home(g):
	# Only yesterday's purchases change the morning route to the bell tower.
	if not Goods.enabled(g) or int(data(g).get("day",-1))==g.day:return false
	for r in Book.orders(g,"oven"):
		if int(r.day)==g.day-1:return true
	return false
static func shift(g):
	if g.clock>=DAWN and g.clock<EARLY_END:return 1
	if g.clock>=LATE and g.clock<LATE_END:return 2
	return 0
static func basket(g):
	if not Goods.enabled(g) or not shift(g):return []
	var ids=["",""]
	for r in Book.orders(g,"oven"):
		if int(r.day)!=g.day-1 and not (int(r.day)==g.day and shift(g)==2):continue
		if int(r.day)<=int(data(g).get("used",-1)):continue
		var k=PEOPLE.find(int(r.who))
		if k>=0 and ids[k]=="":ids[k]=r.item
	if ids==["",""]:return []
	for j in 2:
		if ids[j]=="":ids[j]="bread"
	ids.append(ids[0] if int(g.day)%2 else ids[1])
	return ids
static func busy(g):
	for i in PEOPLE:
		if g.bay.residents.zone(i)!="B" or i==g.bay.residents.housed or i==g.bay.outing.partner or i in g.bay.lunch.group or i==g.bay.stoop.who:return true
	return false
static func meeting(g):
	return not basket(g).is_empty() and not busy(g) and int(data(g).get("day",0))!=g.day
static func hint(g):
	if not Goods.enabled(g):return ""
	if int(data(g).get("day",0))==g.day:
		return "多留的那份饼还在纸袋里，见到街坊可以分给他。" if not parcel(g).is_empty() else "今天这桌已经吃过。下回收着新鲜的，再一起开火。"
	if meeting(g):return "三只锅正热着。你也来搭把手？"
	if not basket(g).is_empty():return "等我们俩都忙完手头的事，再一起看火。"
	for r in Book.orders(g,"oven"):
		if int(r.day)<=int(data(g).get("used",-1)):continue
		if int(r.day)==g.day and g.clock>=LATE_END:return "明早八点，带你到面包房烙饼。"
		if int(r.day)>=g.day-1 and g.clock<LATE:return "下午三点十六分到四点，来面包房开火。"
	return ""
func prepare(g):
	day=int(g.day)
	window=shift(g)
	source=basket(g)
	if source.is_empty():return false
	fav=(day+Goods.IDS.find(source[0]))%3
	pans=[]
	order=[0,1,2]
	for j in 3:
		pans.append({"id":j,"item":source[j],"face":[0.,0.],"down":1,"lift":false,"spin":0.,"flips":0,"from":j,"glide":0.})
	cooked=0
	timer=0.
	slow=false
	active=false
	return true
static func label(id):
	return FILL[Goods.IDS.find(id)]+"饼"
static func feel(p):
	if p.face.max()>=BURNT:return "焦"
	if p.face.min()<READY:return "生"
	return "脆" if (p.face[0]+p.face[1])*.5>=CRISP else "软"
static func fits(p,who):
	return feel(p)==TASTE[who]
static func cooked_enough(p):
	return p.face.min()>=READY
func tick(delta):
	if not active:return
	var dt=clampf(delta,0.,.10)
	timer+=dt*(.48 if slow else 1.)
	for j in 3:
		var p=pans[order[j]]
		var fire=(j+fav)%3
		heat[j]=clampf([.91,.60,.40][fire]+.075*sin(timer*.96+j*1.84)+.055*sin(timer*.73+day+j*2.3),.25,1.)
		if p.spin>0. or p.glide>0.:
			p.spin=maxf(0.,p.spin-dt)
			p.glide=maxf(0.,p.glide-dt)
		elif not p.lift:
			var speed=(.042+heat[j]*.155)*DENSITY[Goods.IDS.find(p.item)]
			p.face[p.down]=minf(1.46,p.face[p.down]+dt*speed*(.48 if slow else 1.))
	if cooked==3:active=false
func swap(a,b):
	if a==b or not a in range(3) or not b in range(3):return false
	var first=pans[order[a]]
	var last=pans[order[b]]
	for p in [first,last]:
		if p.spin>0. or p.glide>0.:return false
	first.from=a
	last.from=b
	first.glide=.38
	last.glide=.38
	order[a]=last.id
	order[b]=first.id
	return true
func tap(j):
	if not active or not j in range(3):return ""
	var p=pans[order[j]]
	if p.spin>0. or p.glide>0. or p.lift:return ""
	if cooked_enough(p):
		p.lift=true
		cooked+=1
		return "lift"
	p.down=1-p.down
	p.flips+=1
	p.spin=.42
	return "flip"
func portion(j):
	var p=pans[order[j]]
	return {"item":p.item,"feel":feel(p),"a":snappedf(p.face[0],.001),"b":snappedf(p.face[1],.001)}
static func improve(g,i):
	var person=Names.friend(g,i)
	var extra=Names._deepen(g,person,1)
	g.story.friends[Names.name_of(i)]=person
	return extra
func serve(g,pack):
	if active or cooked!=3 or g.day!=day or not meeting(g) or source!=basket(g) or shift(g)!=window:return {}
	if pack and not parcel(g).is_empty():return {}
	if order.size()!=3 or not (0 in order and 1 in order and 2 in order):return {}
	for p in pans:
		if not p.lift or not cooked_enough(p) or p.glide>0. or p.spin>0.:return {}
	var old=g.market_snapshot()
	var log=data(g).duplicate(true)
	var pieces=[portion(0),portion(2),portion(1)]
	var good=0
	var love=[0,0]
	for j in 2:
		if pieces[j].feel==TASTE[PEOPLE[j]]:
			good+=1
			love[j]=improve(g,PEOPLE[j])
	var record={"day":day,"food":pieces,"love":love,"match":good,"pack":pack}
	if good==2 and pieces[2].feel!="焦":g.story.stamps+=1
	record.stamps=int(g.story.stamps)-int(old[3].stamps)
	if pack:log.parcel=pieces[2].duplicate()
	else:g.change_item("bread",1)
	log.day=day
	log.used=day-1
	if window==2:
		for r in Book.orders(g,"oven"):
			if int(r.day)==day:log.used=day
	log.meals=int(log.get("meals",0))+1
	log.last=record
	g.story.skillet=log
	if not g.save_game():
		g.market_restore(old)
		return {}
	return record
static func deliver(g,i):
	var p=parcel(g)
	if p.is_empty() or i in PEOPLE or not i in range(12) or not g.bay.resident_near(i):return {}
	var old=g.market_snapshot()
	var log=data(g).duplicate(true)
	var result=p.duplicate()
	result.day=int(g.day)
	result.who=i
	result.love=improve(g,i) if p.feel!="焦" else 0
	if p.feel==TASTE[i]:g.story.stamps+=1
	result.stamps=int(g.story.stamps)-int(old[3].stamps)
	log.erase("parcel")
	log.received=result
	if not log.get("wrappers") is Dictionary:log.wrappers={}
	# One unclaimed parcel per person. Nothing expires while the player is away.
	if not log.wrappers.has(str(i)):log.wrappers[str(i)]=result.duplicate()
	g.story.skillet=log
	if not g.save_game():
		g.market_restore(old)
		return {}
	return result

const RETURN=["orange","bread","jam","","fish","herb","berry","soup","tomato","","orange","carrot"]
const LINE=[
	"这只橘子本来要带上船。今天不跑远路，给你。","刚用新案板切的，边上那块最脆。","最后一点果酱。我给你留了个小瓶。","",
	"早上收网时留的。下回我来收拾鱼，你看锅。","新掐的。这几枝香草，炖汤快出锅时再放。",
	"我从林子边带回来的。最上面那颗，得先吃。","试汤碗多煮了一份。你拿稳，小心烫。","早市收的番茄。颜色丑了点，切开就知道。","",
	"小半个钟头都在剥橘子。我把最大的一只留下了。","值房门口那行萝卜终于能拔了。头一个给你。"]
static func wrapped(g,i):
	if i not in range(12) or i in PEOPLE:return {}
	var box=data(g).get("wrappers",{})
	if not box is Dictionary:return {}
	var sent=box.get(str(i),{})
	if not sent is Dictionary or int(sent.get("day",-1))<1 or int(sent.day)>=g.day or int(sent.get("who",-1))!=i:return {}
	if sent.get("item","") not in Goods.IDS:return {}
	return sent
static func receive(g,i):
	if wrapped(g,i).is_empty() or not g.bay.resident_near(i):return ""
	var base=g.market_snapshot()
	g.change_item(RETURN[i],1)
	var log=data(g)
	log.wrappers.erase(str(i))
	log.returned=int(log.get("returned",0))+1
	log.thanked={"who":i,"day":g.day}
	if g.save_game():return RETURN[i]
	g.market_restore(base)
	return ""
static func later(g,i):
	var sent=wrapped(g,i)
	if sent.is_empty():return ""
	var detail=[
		"回去封信的时候，纸角还沾着芝麻。","我照纸袋的宽度，削了块小托板。","我还记得坐在树下，风一吹，橘花全落在纸袋上。","",
		"船一晃，半张差点给了海鸥。","小鸡围着我，跟到最后一口。","白鹭还在对岸，等我吃完才飞。","那只碟子盛一张饼，正合适。",
		"铺子还没打烊，我就把手上的活放下了。","","我歇足一刻钟，才上去敲晚钟。","水尺上的字全记了，没漏一行。"][i]
	return ("昨天" if int(sent.day)==g.day-1 else "那天")+"你给我的"+label(sent.item)+"，我吃完了。"+detail
