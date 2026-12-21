extends RefCounted
# A promise is independent of the daily counter. Its baseline includes this
# morning's harvest so that opening the letter after tending works too.
const PORTRAITS=[preload("res://people1.png"),preload("res://people2.png")]
const SEEDS=["seed","tsd","bsd","psd"]
const NAMES=["何满","吴芹","麦芽","许婆"]
# Portrait atlas slots and residents are deliberately in different orders.
const FACES=[3,8,9,6]
const PEOPLE=[3,8,9,2]
const TABLE=preload("res://hearth_table.gd")
const GIVEN=[
	"这四根连泥都还湿着。我给你留个焦一点的边，那是这炉最香的地方。",
	"这两颗沉。我原想兑点水，看来今晚的汤不用凑数了。",
	"一颗放左口袋，一颗放右口袋。这样跑去钟楼，草莓就不会撞在一起。",
	"瓜蒂还带着刺呢。你帮我挑过了，今晚桌上就少不了一道甜的。"]
const WALKED=[
	["上回你把菜递过来时，我连手上的面粉","都没拍。你袖口上那五个指头，洗掉了吧？"],
	["往锅里多添了两碗水。有人端着一碗汤","在门外站了很久，又进来添了一勺。"],
	["掰开餐包的时候，陆笙先看了看我的","右口袋。他猜错了，红的那颗在左边。"],
	["我数到八，又把最大的一块切成两半。","最后那两个人，谁也没叫谁先动筷。"]]
const NEED=[4,2,2,1]
const GOLD=[76,46,48,98]
const GIFTS=[1,1,1,2]
const LETTER=[
	["面包房后门的那张凳子，天没亮就有人坐。","我想留四只餐包，等早班船的人下工。"],
	["从镇公所的窗口望出去，能看见渡口。","今晚换我值班。想煮一锅带点酸的鱼汤。"],
	["我在两只小面包底下各划了一道十字。","想把最红的两颗藏进去，给今晚守钟的人。"],
	["七号树下的长桌，坐满了还有人站着。","给我一只沉甸甸的瓜吧。我连皮一起烤。"]]
const REPLY=[
	["四只餐包都带走了。凳子底下多了一双","湿鞋，炉子旁坐着个等鞋干的人。"],
	["夜里雾厚，连灯都看不清。门口却响了","三下。船工说他闻着汤味就找到了。"],
	["陆笙第一口就咬到了。他掰开另一只，","把那颗红的留在我的谱架上。"],
	["瓜切到第八块，还是有人站着。我递他","最后一块，他才肯把手里的相机放下。"]]
const NEXT=[
	["那人把靴子留下，又带了两个同事来。","这次胡萝卜切小些，他们得赶潮。"],
	["汤锅在门口搁了一晚，今早还回来时，","里面躺着两条鱼。还是照老样子煮吧。"],
	["陆笙总把草莓留到曲子结束才吃。","他说这样练到最后一小节，还有个盼头。"],
	["洗出来的合照里，拍照的人只露了截袖子。","约好了再来一回，他站中间，我去按。"]]
const AGAIN=[
	["早班船要走了。那人经过窗下停了一下，","把两块面包换了个位置，让热的贴着胸口。"],
	["这回门响了四声。最后一声是空碗碰着台阶。","我把勺子挂在门把上，他伸手就够得到。"],
	["今晚我没到钟楼去。隔着两条街都听得出，","他把最后一小节又弹了一遍。"],
	["这回我学会了延时，十秒足够走到树下。","他盯着镜头，我盯着差点烤糊的瓜。"]]

static func lines(g,i,paid):
	var d=data(g)
	if paid:
		if d.get("hand",false) and d.get("repeat",false):return WALKED[i]
		return AGAIN[i] if d.get("repeat",false) else REPLY[i]
	return NEXT[i] if int(d.get("flags",0))&(1<<i) else LETTER[i]

static func memory(g,id):
	var i=PEOPLE.find(id)
	if i<0 or (int(data(g).get("flags",0))&(1<<i))==0:return ""
	var tide=g.story.get("tidepool",{})
	if i==0 and tide is Dictionary:
		if int(tide.get("visits",0))>0:return "他来取靴子了。看见鞋底的小爪印，说也算搭了个顺风船。"
		if int(tide.get("picked",0))>0:return "提篮里垫了块湿布。过青瓷坡，往东走到底就是浅滩。"
		return "靠炉边那双靴子，刚才自己往外挪了半寸。"
	if last(g)==i and g.day-int(data(g).get("paid",-8))<=1:
		return ["","这两天我都把汤锅挪到窗边，好让海风捎个信。","听见钟楼上的琴声了吗？我在等最后一小节。","下次拍照，你也往中间站站。"][i]
	return ""

static func data(g):
	var t=g.story.get("basket",{})
	return t if t is Dictionary else {}

static func current(g):
	var i=int(data(g).get("who",-1))
	return i if i in range(4) else -1

static func last(g):
	return int(data(g).get("last",-1))

static func done(g):
	return int(data(g).get("paid",0))==g.day and last(g) in range(4)

static func item(g,i):
	return g.CROP[SEEDS[i]][1]

static func title(g,i):
	return g.CROP[SEEDS[i]][0]

static func prize(g,i):
	return title(g,(i+1)%4)+"种 ×"+str(GIFTS[i])

static func picked(g,id):
	var d=g.story.get("garden_pick",{})
	return int(d.get(id,0)) if d is Dictionary and int(d.get("day",0))==g.day else 0

static func note(g,id):
	var n=picked(g,id)
	if not g.story.get("garden_pick") is Dictionary or int(g.story.garden_pick.get("day",0))!=g.day:
		g.story.garden_pick={"day":g.day}
	g.story.garden_pick[id]=n+1

static func fresh(g,i):
	var id=item(g,i)
	var count=picked(g,id)
	if current(g)==i:count=int(g.story.stats.get(id,0))-int(data(g).get("start",0))
	return clampi(count,0,NEED[i])

static func keep(g,id):
	var i=current(g)
	return fresh(g,i) if i>=0 and item(g,i)==id else 0

static func sign(g,i):
	if g.story.m<3 or done(g) or current(g)>=0 or i not in range(4):return false
	var old=g.market_snapshot()
	var d=data(g)
	d.who=i
	d.repeat=bool(int(d.get("flags",0))&(1<<i))
	d.from_day=g.day
	d.start=maxi(0,int(g.story.stats.get(item(g,i),0))-picked(g,item(g,i)))
	g.story.basket=d
	if g.save_game():return true
	g.market_restore(old)
	return false

static func drop(g):
	if current(g)<0:return false
	var old=g.market_snapshot()
	g.story.basket.who=-1
	if g.save_game():return true
	g.market_restore(old)
	return false

static func buyer(g):
	var i=current(g)
	return PEOPLE[i] if i>=0 else -1

static func ready(g):
	var i=current(g)
	return i>=0 and not done(g) and fresh(g,i)>=NEED[i] and TABLE.surplus(g,item(g,i))>=NEED[i]

static func note_person(g,i):
	if buyer(g)!=i:return ""
	return "菜篮带来了？我腾一下手。" if ready(g) else "地里的菜不着急。长够了，你带来给我，或交给杂货铺都行。"

# Whichever route we take, the same daily ledger, baseline and stock are
# checked again here. Restoring includes a possible rollover of the shop.
static func _settle(g,i,in_person):
	var id=item(g,i)
	var old=g.market_snapshot()
	var info={}
	for row in TABLE.Goods.LIST:info[row[0]]=row
	var ledger=TABLE.Ledger.sync(g,info)[0]
	g.change_item(id,-NEED[i])
	g.change_item(SEEDS[(i+1)%4],GIFTS[i])
	g.gold+=GOLD[i]
	var d=data(g)
	d.who=-1
	d.paid=g.day
	d.last=i
	d.hand=in_person
	d.flags=int(d.get("flags",0))|(1<<i)
	d.total=int(d.get("total",0))+1
	if in_person:
		var rec=g.story.friends.get(NAMES[i],{"love":0,"done":0})
		rec.love=mini(10,int(rec.love)+1)
		if rec.love>=10 and not rec.has("gift"):
			rec.gift=true
			g.story.stamps+=2
		g.story.friends[NAMES[i]]=rec
	ledger.receipts.append([3,id,NEED[i],GOLD[i],g.gold,NAMES[i]+("当面收菜，" if in_person else "收菜，")+"捎回"+prize(g,i)])
	if not g.save_game():
		g.market_restore(old)
		return false
	g.refresh_decor()
	g.sounds.play("coin",-15.,1.09)
	return true

static func hand_over(g,person):
	if person<0 or person!=buyer(g) or not ready(g):return false
	if not g.bay.resident_near(person):return false
	return _settle(g,current(g),true)

static func deliver(m):
	var g=m.game
	var i=current(g)
	if not ready(g) or int(m.ledger.day)!=g.day or m.sealed or m.committing:return false
	if not g.book.market_here():return false
	m.committing=true
	var saved=_settle(g,i,false)
	if not saved:
		m._sync()
		m._message("写入失败，菜和钱都没动。",true)
	else:
		if data(g).get("repeat",false):m._message("%s 又捎来一封信，附上 %d 金和%s。"%[NAMES[i],GOLD[i],prize(g,i)])
		else:m._message("收到 %d 金和%s，田边挂上了%s的小旗。"%[GOLD[i],prize(g,i),NAMES[i]])
	m._refresh()
	m.committing=false
	return saved

static func face(c,i,x,y,w):
	var j=FACES[i]
	var atlas=PORTRAITS[int(j/6)]
	var size=atlas.get_size()/Vector2(3,2)
	c.draw_texture_rect_region(atlas,Rect2(x,y,w,w),Rect2(Vector2(j%3,(j%6)/3)*size+Vector2.ONE*4,size-Vector2.ONE*8))

static func ticket(m):
	var g=m.game
	var i=last(g) if done(g) else current(g)
	if i<0:return
	var x=422
	var y=419
	m.zones.basket=Rect2(x,y,320,100)
	m._card(x,y,320,100,Color("fff2cc"),18,m.TEAL if m.show_basket else Color("da9350"),3)
	face(m,i,x+12,y+12,76)
	m._text(x+103,y+32,208,NAMES[i]+"  ·  留一畦",22,m.TEAL,false,true)
	var t="已签收   看回信" if done(g) else "%s ×%d     %d 金"%[title(g,i),NEED[i],GOLD[i]]
	m._text(x+103,y+69,209,t,19,m.INK)

static func invoice(m):
	var g=m.game
	var paid=done(g)
	var i=last(g) if paid else current(g)
	if i<0:return
	var id=item(g,i)
	var n=NEED[i]
	var available=m.Table.surplus(g,id)
	var ok=fresh(g,i)>=n and available>=n
	m._card(767,250,423,485,m.PALE,24,m.RULE,2)
	face(m,i,789,274,103)
	m._text(913,301,234,"留一畦   /   "+("签收回信" if paid else "街坊订菜"),18,m.MUTE)
	m._text(913,348,238,NAMES[i]+"的菜篮",27,m.TEAL,false,true)
	var words=lines(g,i,paid)
	for j in 2:m._text(792,413+j*33,374,words[j],20)
	m._card(790,479,377,87,Color("f4e8ca"),15)
	m._icon(id,836,523,1.05)
	m._text(891,505,254,"%s ×%d     %d 金"%[title(g,i),n,GOLD[i]],22,m.INK,false,true)
	m._text(891,542,254,"回赠   "+prize(g,i),19,m.TEAL)
	if paid:
		m._text(792,612,374,"田边小旗   %d / 4"%flags(g),22,m.TEAL,true,true)
		m._pill("replant",791,655,375,59,"看看"+title(g,i)+"种",true,22)
	else:
		m._text(792,595,374,"自家采收 %d / %d    随身可交 %d / %d"%[fresh(g,i),n,available,n],20,m.TEAL if ok else m.RED,true)
		m._text(792,631,374,"这笔订菜单独记账，和每日委托分开。" if ok else "接单当日算起，先留足小灶用料。",17,m.MUTE,true)
		m._pill("hand_basket",791,655,375,59,"交给"+NAMES[i] if ok else "先回田里看看",true,22,ok)

static func flags(g):
	var n=0
	for i in 4:
		if int(data(g).get("flags",0))&(1<<i):n+=1
	return n

static func bunting(g,d):
	var mask=int(data(g).get("flags",0))
	if mask<=0:return
	var rack=g.group(d,Vector3(-2.86,0,5.71))
	for i in 4:
		if not (mask&(1<<i)):continue
		var x=(i+.5)*1.18
		var a=g.group(rack,Vector3(x,.759,.097))
		a.rotation.x=-.27
		a.scale*=1.31
		var col=["ed8829","ce4939","d65a7a","e6ab27"][i]
		g.box(a,0,-.16,0,.411,.36,.027,col)
		g.box(a,0,-.333,0,.281,.281,.025,col).rotation.z=PI*.25
		g.rod(a,Vector3(-.23,0,0),Vector3(.23,0,0),.036,"87502f")
		g.ball(a,0,-.249,.024,.165,.157,.031,"fff4cf")
		for side in [-1.,1.]:
			g.tube(a,side*.125,.02,-.023,.041,.084,"ffe2ad")
			g.ball(a,side*.13,-.078,.025,.034,.035,.021,"ffefaa")
		if i==0:g.tube(a,0,-.338,.023,.042,.154,"fff4cf",3.1)
		elif i==2:
			for k in 3:g.ball(a,(k-1)*.041,-.236-.05*int(k==1),.045,.015,.02,.015,col)
		elif i==3:
			for side in [-1.,1.]:g.ball(a,side*.062,-.253,.023,.11,.136,.031,"fff4cf")
		g.ball(a,.04,-.141,.024,.111,.049,.035,"ebffcd").rotation.z=.59
	g.batch(rack)
