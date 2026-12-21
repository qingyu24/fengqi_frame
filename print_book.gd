extends RefCounted
const D=preload("res://stoop.gd")
const Doors=preload("res://doorways.gd")
const SHOP=[2,1,6,3,9,5,5,10,4,3,7,11]
const TITLES=["寄往河面","窄一分","霜降前","第二只凳子","留灯的港口","半日闲","溪边白鹭","窑火将熄","账簿的背面","借我的围裙","早一拍","退潮以后"]
const NOTES=[
	["船家没门牌，叫我认那扇蓝窗。","好在换了泊位，窗还是蓝的。"],
	["徒弟量的榫头窄了一分。我没说。","他闷头试了半天，自己换了根料。"],
	["以前怕打霜，彻夜坐在果树下。","现在还是睡不着。就去听果子落地。"],
	["麦芽守在炉前，我以为她饿了。","她说，哥，你也搬张凳子坐一会儿。"],
	["我爹说岸上的灯是给船看的。","我到现在还认得，哪盏是我家的。"],
	["小鸡都在檐下睡着了。","原来我也能有这么长的半天。"],
	["白鹭在对岸站了半天。","我没过桥，免得它又要换地方。"],
	["釉里进了粒砂，烧完像颗小星。","我挑了这只盘子，留着自己用。"],
	["翻到旧账，背面有一排小脚印。","那年店里养了只猫，专踩印泥。"],
	["哥的围裙我还是得卷两道。","今天最后一炉，他让我自己看火。"],
	["钟声慢了半拍。修好以后，","总有人说，回家的路好像短了点。"],
	["退潮了，水尺下露出一道旧刻痕。","小时候站到这儿，水刚好没过肩。"]]
const REPLY=[
	"下回我给这扇窗寄一张画。","你刻的线歪了一点，我喜欢。","这张留到冬天，屋里也有果子。",
	"这一炉，我和她坐着吃完了。","你走到码头的时候，我也正往回看。","今天的太阳晒到我鞋尖才走。",
	"留白的地方，正好让它落脚。","等下次开窑，我试试你调的颜色。","先别合上，等印泥干透。",
	"哥还不知道，我也给他留了一张。","要是画有声音，该是傍晚那一声。","你看，岸还在水底下。"]
const W=80
const H=50
const AREA=W*H
const PALETTE=[Color("fff2cf"),Color("f5bc58"),Color("d95232"),Color("408f91"),Color("18384a")]
const STAMPS=[Color("af321f"),Color("28445b"),Color("256657")]
static func room(i):
	return Doors.DOORS[SHOP[i]][0]
static func place(i):
	return Doors.DOORS[SHOP[i]][4]
static func number(value):
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(value)) and float(value)==float(int(value))
static func real(r):
	if not r is Dictionary or not r.get("item","") in D.IDS:return false
	for key in ["who","day","gold"]:
		if not number(r.get(key)):return false
	return int(r.who) in range(12) and int(r.day)>0 and int(r.gold)>0
static func orders(g,shop):
	var rows=[]
	var history=D.history(g)
	if not history is Array:return rows
	for r in history.slice(0,18):
		if not real(r) or int(r.day)>g.day:continue
		if room(int(r.who))==shop:
			rows.append(r)
	return rows
static func valid_page(r):
	if not real(r) or not r.get("map") is String or r.map.length()!=AREA:return false
	for key in ["x","y","stamp","turn"]:
		if not number(r.get(key)):return false
	if not (int(r.get("stamp",-1)) in range(3) and int(r.get("turn",-1)) in range(5)):return false
	if not (int(r.get("x",0)) in range(55,586) and int(r.get("y",0)) in range(55,346)):return false
	var marked=0
	for b in r.map.to_ascii_buffer():
		if b<48 or b>51:return false
		if b!=48:marked+=1
	return marked>=AREA*.65
static func pages(g):
	var entries=g.story.get("woodcuts",[])
	if not entries is Array:return []
	var result=[]
	var seen={}
	for p in entries.slice(0,24):
		if valid_page(p) and not seen.has(int(p.who)):
			result.append(p)
			seen[int(p.who)]=true
	return result
static func store(g,record,shop="home"):
	if not valid_page(record):return false
	var rows=pages(g)
	var i=int(record.who)
	if shop=="home":
		if record not in rows:return false
	else:
		var matched=false
		for r in orders(g,shop):
			if i==int(r.who) and record.item==r.item and int(record.day)==int(r.day) and int(record.gold)==int(r.gold):
				matched=true
				break
		if not matched:return false
	var old=g.market_snapshot()
	rows=rows.filter(func(p):return int(p.who)!=i)
	rows.push_front(record.duplicate(true))
	g.story.woodcuts=rows
	if g.save_game():return true
	g.market_restore(old)
	return false

# The top third of the player's print determines the light in the story.
const DAWN=["送第一封信","师徒俩一起开工","等露水干","扒开昨夜的炉灰","等船靠岸","放小鸡出门","数白鹭","开窑","抬起店门板","偷偷溜进面包房","敲第一遍钟","去读水尺"]
const DUSK=["捆起最后一摞信","收起刨花","给橘树搭棚","给最后一炉面包划口","点起码头的灯","数着小鸡回窝","沿溪走回护林屋","封窑","合上账本","帮哥哥洗围裙","收起笛子","去换夜班"]
static func find(g,i):
	for p in pages(g):
		if int(p.who)==i:return p
	return {}
static func response(p):
	var i=int(p.who)
	var sky=p.map.left(W*16)
	var counts=[sky.count("0"),sky.count("1"),sky.count("2"),sky.count("3")]
	var food=D.name(p.item)
	match counts.find(counts.max()):
		0:return "这块天，你特意空下来的？把那枚%s印往上挪一点，没准就是一轮月亮。"%food
		2:return "天还是蓝灰的，正是我%s的时候。那天买回来的%s，我一眼就认出来了。"%[DAWN[i],food]
		3:return "天红成这样，我该%s了。瞧，连那份%s也进了画。"%[DUSK[i],food]
	return "我还认得这枚%s印。%s"%[food,REPLY[i]]
