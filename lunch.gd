extends RefCounted
# A loaf is a unit disc. The two servings share its area and every topping.
const Notes=preload("res://shared_notes.gd")
const Kitchen=preload("res://hearth_table.gd")
const FOOD=["plain","berry","tomato","orange","herb"]
const NAMES=["杏仁","草莓","番茄","甜橘","香草"]
const CLOTH=["珊瑚格","海风蓝","橄榄绿"]
const RECT=Rect2(25.75,1.9375,3.0,1.668)
const PLACE=Vector2(27.25,2.75)
const CORNER=Vector2(25.42,2.16)
const SEAT=[Vector2(26.57,1.53),Vector2(27.93,1.53)]
const GRATITUDE=[
	"我总把好吃的那半放进邮袋，等信送完就碎了。今天索性在这儿吃。",
	"桌面这个结疤，我磨了三回。热面包一搁上去，还闻得到木头香。",
	"脆的地方留到最后。我的牙还能行，别只给我挑软心。",
	"我盯着炉火一上午，还真没坐下来闻过自己做的面包。",
	"在船上吃饭，空出的手得抓着缆绳。今天能用两只手掰。",
	"这边晒得暖。我往墙上一靠，你还真让我坐住了。",
	"那只麻雀跟着我从林子里出来了。咱们别把碎屑扫得太干净。",
	"杯子放回桌上的声音不一样。你那只底足比我的薄一点。",
	"我拿铅笔做什么？哦，一看见你在分东西，我就想把数记下来。",
	"我哥平常站着吃，嘴里还叼着扎面包的绳。他今天总算坐下了。",
	"刀碰到盘沿那一下，正好赶上钟楼的整点。",
	"我总在图上画路。下次把能坐下来吃饭的地方也画上。"]
const LATER=[
	"我在邮袋上缝了个小兜，饼干有地方装了。","我去试了试桌腿，哪天松了敲我家门。",
	"昨天留了一小块，早晨蘸茶刚刚好。","围裙这儿鼓起来了？麦芽缝的。今天我给自己留了个脆边。",
	"早班船上也钉了条窄搁板。现在热茶终于有地方放了。","昨天那地方晒得真好。我想把门口的凳子也挪到太阳底下。",
	"那只麻雀今天还在等，可我兜里只有一把草籽。","昨天回去，我照着那两只盘子的宽度拉了个坯。",
	"我把昨天那支铅笔落在桌上了。还好，今天午休拿回来了。","今天一开门，我哥就先拿盘子给自己留了一块。",
	"早上又试了试，还是瓷碟的声音最清亮。","图上添了一张小桌子，旁边画了两把椅子。"]
const LIMIT=.55
const CLEAR=.137

static func data(g):
	var r=g.story.get("lunch",{})
	return r if r is Dictionary else {}

static func opened(g):
	return int(Notes.row(g,56).get("heard",0))>0 or int(Notes.row(g,57).get("heard",0))>0

static func first(g):
	return int(data(g).get("meals",0))==0

static func paid(g):
	return int(data(g).get("last",-1))==g.day

static func ticket(g):
	var d=data(g)
	if int(d.get("day",-1))!=g.day:return -1
	return int(d.get("key",-1))

static func button(g,k):
	if paid(g):return "去看餐桌"
	if ticket(g)==int(k):return "标出餐桌"
	return "改约这两位" if ticket(g)>=0 else "约在街角"

static func main_key(g):
	return 57 if int(Notes.row(g,57).get("heard",0))>=int(Notes.row(g,56).get("heard",0)) else 56

static func allowed(g,key):
	return opened(g) and int(Notes.row(g,key).get("heard",0))>0 and (not first(g) or int(key) in [56,57])

static func people(g,key):
	var v=Notes.row(g,key)
	if v.is_empty():return []
	return [int(v.peer),int(v.who)]

static func active(g):
	var d=data(g)
	var k=ticket(g)
	if k<0 or (paid(g) and g.clock>=float(d.get("until",0.))):return []
	return people(g,k)

static func previous(g,i):
	var d=data(g)
	var guests=d.get("guests",[])
	if guests.size()!=2:return ""
	# IDs loaded through JSON are numbers. Array.has distinguishes 3.0 from 3.
	var a=int(guests[0])
	var b=int(guests[1])
	if i!=a and i!=b:return ""
	var last=int(d.get("last",-3))
	if last==g.day:
		return "吃过了。这回我可没忘。这个口袋是麦芽缝的。" if i==3 else ("你看，他手上还粘着面包屑。" if i==9 and (a==3 or b==3) else "下次换我来铺桌布。")
	if last==g.day-1:
		if i==9 and (a==10 or b==10):return "今天我敲了敲茶杯，陆笙一听就认出了昨天那一只。"
		return LATER[i]
	return ""

static func busy(g,k):
	if not allowed(g,k):return "先去听听何满怎么说。"
	if paid(g):return "今天已经开过饭了，明天再约。"
	for i in people(g,k):
		if i==g.bay.residents.housed or i==g.bay.outing.partner:return Notes.name_of(i)+"另有约，等闲下来再请吧。"
		if (int(g.story.m) in [19,20,21,22] and i==[11,4,10,0][int(g.story.m)-19]) or (g.story.m in [14,17] and i==8):
			return Notes.name_of(i)+"正在值班。等这封信的事办完再约。"
	return ""

static func reserve(g,k):
	if not busy(g,k).is_empty():return false
	if ticket(g)==int(k):return true
	var old=g.market_snapshot()
	var d=data(g)
	d.day=g.day
	d.key=int(k)
	g.story.lunch=d
	if g.save_game():return true
	g.market_restore(old)
	return false

static func cancel(g):
	if ticket(g)<0 or paid(g):return false
	var old=g.market_snapshot()
	data(g).key=-1
	if g.save_game():return true
	g.market_restore(old)
	return false

static func cost(g,f):
	var c={}
	if not first(g):c.bread=1
	if f>0:c[FOOD[f]]=1
	return c

static func enough(g,f):
	if not f in range(5):return false
	for id in cost(g,f):
		if Kitchen.sale(g,id)<1:return false
	return true

static func bill(g,f):
	var loaf="何满请面包" if first(g) else "热面包 ×1"
	return loaf+("  ·  "+NAMES[f]+" ×1" if f>0 else "  ·  杏仁免费")

# Fraction to the left of a chord with a signed distance h from the centre.
static func fraction(h):
	var q=clampf(h,-1.,1.)
	return .5+(asin(q)+q*sqrt(maxf(0.,1.-q*q)))/PI

static func measure(bits,normal,h,flip=false):
	var near=2.
	var count=0
	for p in bits:
		var d=p.dot(normal)-h
		near=minf(near,absf(d))
		if d<=0.:count+=1
	var a=fraction(h)
	return {"part":1.-a if flip else a,"count":bits.size()-count if flip else count,"clean":near>=CLEAR,"gap":near}

static func recipe(day,key,visits,f):
	# Generate a solvable distribution by planting in rotated rows around
	# a safe chord. Changing the filling never rerolls a customer's appetite.
	var seed_value=day*223+key*131+visits*1777
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_value
	var h=[-.216,.207,-.315,.292,-.026,.036][rng.randi_range(0,5)]
	if visits==0:h=-.216 if key==57 else .216
	var orientation=rng.randf_range(-1.24,1.24)
	if visits==0:orientation=-.54 if key==57 else .58
	var normal=Vector2.from_angle(orientation)
	var bits=[]
	# The two rows each have three toppings. A fourth one fills out the long side.
	for side in [-1,1]:
		for j in [-1,0,1]:
			var p=Vector2(h+side*(.255+rng.randf_range(-.045,.037)),.404*j+rng.randf_range(-.036,.036))
			bits.append(p.limit_length(.76).rotated(orientation))
	var side=-1. if h>.0 else 1.
	bits.append(Vector2(.682*side,rng.randf_range(-.184,.184)).rotated(orientation))
	var request=measure(bits,normal,h)
	return {"bits":bits,"axis":normal,"offset":h,"want":request.count,"size":request.part,"style":posmod(day+key+visits,3),"food":f}

static func score(w,r):
	var s=0
	if absf(w.part-r.size)<=.087:s+=1
	if w.count==r.want:s+=1
	return s

static func request(r):
	var small=r.size<.41
	var equal=absf(r.size-.5)<.09
	var size_word="两边差不多大" if equal else ("给我小半块" if small else "我想要大半块")
	if absf(r.size-.5)>.17:size_word="我只要三成" if small else "我能吃七成"
	return [size_word,"我这边要 %d 片"%int(7-r.want)]

static func report(g,k):
	return data(g).get("album",{}).get(str(k),{})

static func serve(g,k,f,style,normal,h,flip):
	if not g.bay.lunch.at(g.bay) or ticket(g)!=k or not busy(g,k).is_empty():return {}
	if g.bay.lunch.arriving(g.bay)<.999:return {}
	if not enough(g,f) or not style in range(3) or not is_finite(h) or absf(h)>LIMIT:return {}
	if not normal.is_finite() or not normal.is_normalized():return {}
	var d=data(g)
	var number=int(d.get("meals",0))
	var r=recipe(g.day,k,number,f)
	var m=measure(r.bits,normal,h,flip)
	if not m.clean or m.count in [0,7]:return {}
	var pair=people(g,k)
	var old=g.market_snapshot()
	var before=int(g.story.stamps)
	for id in cost(g,f):g.change_item(id,-1)
	var grade=score(m,r)
	var stamps=int(grade==2 and int(report(g,k).get("grade",-1))<2)
	g.story.stamps+=stamps
	var gain=[]
	for i in pair:
		var record=Notes.friend(g,i)
		gain.append(Notes._deepen(g,record,1))
		g.story.friends[Notes.name_of(i)]=record
	var record={"day":g.day,"patch":k-56 if k in [56,57] else int(d.get("patch",-1)),"guests":pair,"f":f,"style":style,"angle":normal.angle(),"offset":h,"flip":flip,
		"meals":number,"grade":grade,"part":m.part,"count":m.count,"gain":gain,"stamps":int(g.story.stamps)-before}
	if not d.has("album"):d.album={}
	if grade>=int(report(g,k).get("grade",-1)):d.album[str(k)]=record.duplicate(true)
	d.receipt=record
	d.meals=number+1
	d.guests=pair
	d.last=g.day
	d.until=g.clock+.84
	d.style=style
	if k in [56,57]:d.patch=k-56
	if not g.save_game():
		g.market_restore(old)
		return {}
	return record
