extends RefCounted

const Letters=preload("res://seed_letters.gd")
var letters=Letters.new()
const Table=preload("res://hearth_table.gd")
const Art=preload("res://life_art.gd")
# item, label, pickup price, requested price, buyer, resident, thank-you seed, note
const GOODS=[
	["carrot","胡萝卜",12,14,"何满",3,"tsd","面团揉进了胡萝卜泥，烤出来跟朝霞一个颜色。"],
	["tomato","番茄",15,17,"吴芹",8,"bsd","番茄切了厚片，蘸一点盐。连盘底的汁都喝了。"],
	["berry","草莓",17,19,"麦芽",9,"psd","果酱熬得稠，勺子一划，中间就有一条小路。"],
	["pumpkin","金瓜",70,78,"许婆",2,"bsd","蒸了半只金瓜，另一半给隔壁留着。"],
	["egg","鸡蛋",8,9,"唐杏",5,"tsd","蛋花刚下锅，窗台就多了一只等早饭的猫。"],
	["fish","鲜鱼",13,15,"江渡",4,"bsd","船头煨了一锅鱼汤。靠岸时，碗都见底了。"]
]
const ORDER=[0,4,1,5,2,3]
const SEEDS={"tsd":"番茄种子","bsd":"草莓种子","psd":"金瓜种子"}
var at_bed=false
var mode=0
var draft={}
var counts=[]
var previous=0

static func want(day):
	return ORDER[(day-1)%6]

static func price(day,i):
	return GOODS[i][3 if want(day)==i else 2]

static func last(g):
	return g.story.get("porch_sales",{}).get("last",{})

static func eligible(g,i):
	return (int(g.story.get("porch_sales",{}).get("flags",0)) & (1<<i))==0

static func total(day,items):
	var amount=0
	for i in items.size():amount+=int(items[i])*price(day,i)
	return amount

static func settle(g,offer):
	if offer.is_empty():return true
	if offer.get("day")!=g.day or int(last(g).get("day",0))>=g.day:return false
	var items=offer.get("items")
	if not items is Array or items.size()!=6:return false
	var size=0
	for i in 6:
		var n=items[i]
		if not n is int or n<0 or n>6 or n>Table.sale(g,GOODS[i][0]):return false
		size+=n
	if size<1 or size>6:return false
	var k=want(g.day)
	var gift=GOODS[k][6] if items[k]>0 and eligible(g,k) else ""
	var flags=int(g.story.get("porch_sales",{}).get("flags",0))
	for i in 6:
		if items[i]>0:g.change_item(GOODS[i][0],-items[i])
	if gift!="":
		g.change_item(gift,1)
		flags|=1<<k
	var gold=total(g.day,items)
	g.gold+=gold
	if gift!="":Letters.receive(g,k)
	elif not Letters.entries(g).is_empty():g.story.seed_letters=Letters.entries(g)
	g.story.porch_sales={"flags":flags,"last":{"day":g.day,"items":items.duplicate(),"gold":gold,"gift":gift}}
	return true

static func note(record):
	var k=want(int(record.day))
	return GOODS[k][7] if int(record.items[k])>0 else "天还没亮就来取了，怕吵醒你，轻轻带上了院门。"

static func memory(g,i):
	var r=last(g)
	if int(r.get("day",-1))!=g.day-1 or GOODS[want(g.day-1)][5]!=i:return ""
	return note(r)

static func morning(g):
	var r=last(g)
	if int(r.get("day",-1))!=g.day-1:return ""
	return "%s取了菜筐，+%d 金%s。田务里有收条。"%[GOODS[want(g.day-1)][4],int(r.gold),"，捎来"+SEEDS[r.gift] if r.gift!="" else ""]

func handle(b,n):
	if mode==3:letters.handle(b,n)
	elif n==55 and not Letters.entries(b.game).is_empty():letters.enter(b)
	elif mode==0:
		if n not in [50,51] or b.sketch.mode!=0:return false
		previous=0
		mode=2 if n==51 and not last(b.game).is_empty() else 1
		counts=draft.get("items",[0,0,0,0,0,0]).duplicate()
	elif n in [-1,54]:
		mode=previous
		previous=0
	elif mode==2:
		if n==52:
			previous=0
			mode=1
	elif n==51 and not last(b.game).is_empty():
		previous=1
		mode=2
	elif at_bed and n in [53,3]:
		draft={"day":b.game.day,"items":counts.duplicate()} if counts.max()>0 else {}
		mode=0
	elif at_bed and n>=60 and n<72:
		var i=(n-60)%6
		if n<66:counts[i]=maxi(0,counts[i]-1)
		elif counts.reduce(add)<6 and counts[i]<Table.sale(b.game,GOODS[i][0]):counts[i]+=1
	b.hot=null
	b.zones.clear()
	b.queue_redraw()
	return true

func add(a,b):
	return a+b

func draw(b):
	if mode==3:
		letters.draw(b)
		return
	var g=b.game
	var r=last(g)
	var receipt=mode==2
	var day=int(r.day) if receipt else g.day
	var k=want(day)
	var who=GOODS[k]
	var items=r.items if receipt else counts
	var gold=int(r.gold) if receipt else total(day,items)
	var used=int(items.reduce(add))
	b._card(60,52,1160,698,Color("35211578"),40)
	b._card(60,43,1160,698,b.PAPER,40,b.PALE,4)
	b._card(64,47,1152,96,b.BAY,34)
	b.draw_rect(Rect2(64,100,1152,44),b.BAY)
	b._text(107,95,260,"檐下菜筐" if not receipt else "清晨的收条",34,b.PAPER,false,true)
	b._text(379,95,400,"第 %d 天清晨  ·  %s 留字"%[day+1,who[4]] if receipt else "第 %d 天预订  ·  明早由 %s 来取"%[day,who[4]],22,b.PALE)
	if receipt and previous==0:b._pill(52,817,64,180,60,"看今晚菜价")
	if not receipt and not r.is_empty():b._pill(51,817,64,180,60,"上次收条")
	b._pill(-1,1013,64,163,60,"取消" if at_bed and not receipt else "返回")
	var titles=["食材","单价","份数","小计"] if receipt else ["食材","可放 / 预留","每份","装筐"]
	var centers=[187,324,467,612] if receipt else [187,307,418,590]
	for col in 4:b._text(centers[col]-60,185,120,titles[col],19,b.MUTE,true,true)
	for j in 6:
		var i=(k+j)%6
		var row=GOODS[i]
		var y=248+j*78
		var free=Table.sale(g,row[0])
		b._card(90,y-35,619,70,Color("ffe5a2") if j==0 else b.PALE,17)
		Art.icon(b,row[0],127,y,.77)
		b._text(165,y,101,row[1],21,b.INK,false,true)
		if receipt:
			b._text(264,y,120,"%d 金"%price(day,i),21,b.MUTE,true)
			b._text(417,y,100,str(int(items[i])),23,b.INK,true)
			b._text(546,y,132,"%d 金"%(int(items[i])*price(day,i)) if items[i] else "—",22,b.TEAL,true,true)
		else:
			b._text(257,y,100,"%d / %d"%[free,g.stock(row[0])-free],21,b.INK,true)
			b._text(365,y,106,"%d 金"%price(day,i),22,b.TEAL,true,true)
			if at_bed:
				b._pill(60+i,486,y-30,68,60,"−",false,32,items[i]>0)
				b._text(556,y,65,str(items[i]),27,b.INK,true,true)
				b._pill(66+i,623,y-30,72,60,"+",true,31,used<6 and items[i]<free)
			else:b._text(477,y,204,"今晚想收" if j==0 else "顺路收",20,b.MUTE,true)
	b._card(735,173,450,540,Color("f4e3bc"),26)
	b._text(748,210,424,who[4]+"的便条" if receipt else who[4]+"想收"+who[1]+"  ·  按集市原价",23,b.BAY,true,true)
	var line=note(r) if receipt else ("第一次捎上，回赠一包"+SEEDS[who[6]] if eligible(g,k) else "其他食材也能搭着卖，价钱略低。")
	b._text(748,252,424,line,19,b.MUTE,true)
	b._card(773,293,374,200,Color("a46836"),24,Color("c68b47"),6)
	for j in 15:
		b._stroke(791+24*j,295,791+24*j,490,8,Color("dfac60"))
	for j in 6:
		var x=844+j%3*116
		var y=350+int(j/3)*86
		b._card(x-53,y-39,106,78,Color("fff5d6") if j<used else Color("e7bc79"),16)
		b._dot(x,y,5,Color("bc8646"))
	var slot=0
	for i in 6:
		for j in int(items[i]):
			Art.icon(b,GOODS[i][0],844+slot%3*116,350+int(slot/3)*86,1.14)
			slot+=1
	b._text(761,539,398,"%d / 6 份      %s %d 金"%[used,"已收" if receipt else "预计",gold],27,b.BAY,true,true)
	var hint="确认睡觉才扣货，预留食材不会卖出" if at_bed else "到农舍卧室，点床就能装筐"
	if receipt:hint="随筐收到  ·  "+SEEDS[r.gift]+" × 1" if r.gift!="" else "款项已在清晨到账"
	b._text(748,586,424,hint,19,b.MUTE,true)
	var apply=at_bed and not receipt
	if receipt and not Letters.entries(g).is_empty():
		b._pill(55,767,620,386,67,"翻看种子来信",true,23)
		return
	b._pill(53 if apply else 54,767,620,386,67,("放好，回到睡前小结" if used else "不出货，回到睡前小结") if apply else "返回",true,23)
