extends RefCounted
# The baker supplies the hook. The next person actually walking past takes the loaf.
const Goods=preload("res://stoop.gd")
const Meals=preload("res://skillet_rules.gd")
const Names=preload("res://shared_notes.gd")
const POST=Vector2(-3.08,-1.82)
const KNOTS=["f4ac2f","188878","d96049"]
const STITCHES=["麦穗","海浪","太阳"]
const WISHES=["刚出炉，趁热。","路远，带在身上。","歇一会儿再走吧。"]
# Each neighbour remembers the message on the cloth they actually picked up.
const LETTERS={
 0:["分完最后一摞信，纸袋还有点烫手。今天的邮戳都盖得很圆。","信已经送到最远那家了。坐在他们门口，看他们家的小狗追了半天蝴蝶。","坐在邮局台阶上吃的。原来这时候，太阳正好能晒到膝盖。"],
 1:["刚刨下来的木花也卷成这样。我差点把面包搁进了工具箱。","放进装墨斗的口袋，走了一路。掏出来的时候，纸上多了一条笔直的线。","修好的凳子我头一个坐。坐到吃完最后一口，才舍得起身。"],
 2:["橘子酱抹在热面包上，化得真快。袖口沾了一大滴。","回果园还有一截坡。边走边掰，走到老树下刚好吃完。","我连剥了三个橘子，才想起来，今天没人在等着称斤。"],
 5:["刚把药箱扣好，闻见一股烤麦子的香气。手上的药味总算淡了。","面包放在药箱上层，跟纱布隔开。再走两家也来得及。","看诊的时候常劝人多歇一会儿。今天照着做了，字也写得稳些。"],
 8:["账还剩七行。热气把镜片熏白了，我把笔搁下了。","走到水闸才拆纸袋。末尾两笔，在袋子背面也算清了。","合上账本，听见有人在外面练口琴。听到第三遍，我也能哼了。"],
 11:["河边风大，我把手伸进纸袋里暖了一会儿。","在水尺背风那边吃的。纸袋展开，够画半条河。","吃到一半，看见水里浮着两朵云。抬头看，两朵已连在了一起。"]
}
const KEEP=6
const PRICE=18

static func state(g):
	var d=g.story.get("loaf_line",{})
	return d if d is Dictionary else {}
static func valid(entry):
	if not entry is Dictionary:return false
	for k in ["day","cloth"]:
		var v=entry.get(k)
		if not (v is float or v is int) or not is_finite(v) or int(v)!=v:return false
	return entry.day>0 and int(entry.cloth) in range(3) and entry.get("paid") is bool
static func pending(g):
	var p=state(g).get("pending")
	return p if valid(p) and p.day<=g.day else {}
static func flags(g):
	var list=state(g).get("flags")
	if not list is Array:return []
	var clean=[]
	for j in range(maxi(0,list.size()-KEEP),list.size()):
		var p=list[j]
		if not valid(p):continue
		var i=p.get("who")
		if (i is int or i is float) and is_finite(i) and i==int(i) and int(i) in LETTERS:
			var at=p.get("collected")
			if not (at is int or at is float) or not is_finite(at) or at!=int(at) or at<p.day or at>g.day:continue
			clean.append(p)
	return clean
static func recent(g):
	var r=flags(g)
	return {} if r.is_empty() else r.back()
static func nearby(g):
	return g.bay.active=="B" and g.bay.xz(g.hero.position).distance_to(g.bay.PLACES.B+POST)<1.41
static func served(g):
	var r=recent(g)
	return not r.is_empty() and r.get("collected",r.day)==g.day
# Only suggest sharing after the parcel is delivered and there is
# enough unreserved bread left for the farmer's own supper.
static func invite(g):
	return g.day==1 and g.story.m==3 and pending(g).is_empty() and flags(g).is_empty() and supply(g)>=2

static func available(g):
	return nearby(g) and pending(g).is_empty() and not served(g)
static func supply(g):
	return Goods.spare(g,"bread")
static func hang(g,cloth,paid,day):
	if day!=g.day or not available(g) or not cloth is int or cloth not in range(3) or not paid is bool:return false
	if (paid and g.gold<PRICE) or (not paid and supply(g)<1):return false
	var old=g.market_snapshot()
	if paid:g.gold-=PRICE
	else:g.change_item("bread",-1)
	var d=state(g)
	d.pending={"day":g.day,"cloth":cloth,"paid":paid}
	g.story.loaf_line=d
	return Goods.commit(g,old)

static func eligible(b,i):
	var g=b.game
	if i not in LETTERS or i in Meals.PEOPLE or i==b.stoop.who or not Goods.unlocked(g,i):return false
	var n=b.residents.all[i]
	return n.p.zone=="B" and n.at.distance_to(b.PLACES.B+POST)<9.6

static func collect(b,n):
	var g=b.game
	var p=pending(g)
	if p.is_empty() or p.day>g.day or not eligible(b,n.id):return {}
	if b.loaves.phase!="pay" or b.loaves.elapsed<1.05:return {}
	if b.loaves.who!=n.id or n.at.distance_to(b.loaves.goal)>.19 or n.at.distance_to(b.PLACES.B+POST)>1.62:return {}
	var old=g.market_snapshot()
	var d=state(g)
	var r=flags(g)
	# Archive old flags before we remove the seventh.
	var music=load("res://clockwork_book.gd")
	music.remember(g)
	p.who=n.id
	p.collected=g.day
	r.append(p)
	if r.size()>KEEP:r.pop_front()
	d.erase("pending")
	d.flags=r
	g.story.loaf_line=d
	music.remember(g)
	if not Goods.commit(g,old):return {}
	return p

static func reply(item):
	return LETTERS[int(item.who)][int(item.cloth)]

static func latest(g,i):
	var p=recent(g)
	if p.is_empty() or int(p.who)!=i or p.get("collected",p.day)!=g.day:return ""
	return reply(p)

static func retrieve(g):
	var p=pending(g)
	if not nearby(g) or p.is_empty() or not p.get("paid") is bool:return false
	var old=g.market_snapshot()
	if p.paid:g.gold+=PRICE
	else:g.change_item("bread",1)
	state(g).erase("pending")
	return Goods.commit(g,old)
