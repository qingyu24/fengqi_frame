extends RefCounted
const Goods=preload("res://goods.gd")
const Ledger=preload("res://shop_ledger.gd")
# Output, label, yield, material costs, fee, short description.
const RECIPES=[
	["bread","热面包",1,{"carrot":2,"egg":1},0,"揉入胡萝卜泥。带进矿洞可恢复体力。"],
	["jam","橘子酱",1,{"orange":3},0,"慢火熬出橘皮香气。集市整罐收购。"],
	["soup","香草鱼汤",1,{"fish":1,"herb":2},0,"先煎后煮，汤色如乳。成品为鱼汤。"],
	["soup","番茄鱼汤",1,{"fish":1,"tomato":1},0,"用番茄提鲜，做成一碗酸甜鱼汤。"],
	["bread","莓果餐包",2,{"berry":1,"egg":1},0,"新鲜草莓做馅，一炉烤出两个热面包。"],
	["bread","金瓜面包",6,{"pumpkin":1,"egg":2},0,"将金瓜蒸软和面，一炉出六个热面包。"],
	["vase","青瓷花瓶",1,{"clay":4},0,"晚风里晾干泥坯。出窑后摆在家门前。"],
	["rod","改良钓竿",1,{"wood":3,"shell":2},0,"每升一级，各水域多一尾鱼，更易收竿。"],
	["bench","石凳",1,{"stone":6,"copper":1},10,"磨圆棱角，制作完成后摆在田边树下。"],
	["lamp","潮晶庭灯",1,{"crystal":1,"pearl":1,"fiber":4},40,"把潮珠嵌进蓝晶，入夜点亮回家的路。"]
]
# The kitchen and the shop share one balance. The chest is always private.
const SOURCE={
	"carrot":"浇水两天，也可在田务里收获。",
	"egg":"给鸡鸭喂食，隔天去鸡舍收蛋。",
	"orange":"下湾旧园的橘树旁能捡到。",
	"herb":"白鹭林小路边长着香草。",
	"fish":"点水面钓鱼，上岸后收进鱼篓。",
	"tomato":"种下番茄，浇水四天可以首摘。",
	"berry":"草莓浇水四天成熟。",
	"pumpkin":"种金瓜，浇水六天后收获。"
}
const GO={"carrot":"田务","egg":"鸡舍","orange":"旧园","fish":"地图选水面","herb":"白鹭林","tomato":"田务","berry":"田务","pumpkin":"田务"}
const ALT=["带去矿洞能补三颗心。","一罐在集市卖 75 金。","下矿时能补五颗心。","下矿时能补五颗心。","一炉两只，适合分给朋友。","烤出六只，够大家分一轮。"]
# Portrait index, speaker, favourite, invitation, aftertaste, later line, keepsake item.
const LETTERS=[
	[3,"何满",0,"后门总有一只空盘子。今晚我想坐在这里，看看谁会把它端走。","我守了半晚，原来是赵伯来借盘子。他拿它在木板上画圆，说要做张桌子。","他把桌子抬来了。你看，刚好有六个盘子那么宽。","egg"],
	[1,"赵伯",1,"桌面磨好了，凳子倒是只有五把。你说第六把做多高合适？","我把果酱瓶放在桌上。许婆说，看不见瓶底的孩子，坐得最高才公平。","第六把做成了小高凳，凳脚下面还藏着一层踏板。","wood"],
	[2,"许婆",2,"我想让离岸最早的人也吃顿热饭。可五点钟，谁家的炉子会开呢？","我把还热的碗捂在手里。江渡笑了，说明天毛毯底下给它腾个位子。","清早船一靠岸，甲板上的小桌子已经冒热气了。","orange"],
	[4,"江渡",3,"送饭的船还差点东西。雾大的时候，我怎么知道哪扇窗还等着这碗热的？","叶舟替我想了个办法。把用过的红邮袋剪成小旗，谁家想吃就挂一面。","今天升起来两面小旗。第二面挂在船尾，是我也想吃。","fish"],
	[0,"叶舟",4,"这封信只有地址，没有名字。收信人写着，‘每天收拾桌子的那个人’。","我把信夹进了盘子底下。林岫画了张长桌，画里有五个人，还有一顶白帽子。","等他坐下，我就把那封信念给大家听。","berry"],
	[6,"林岫",5,"画里的第六个人一直站着。今天，能不能把最后一份端给他？","何满刚要端起空盘子，赵伯把凳子推到他腿边。这一次，风吹凉了面包，他还坐在那里。","长桌上每个人都洗一个盘子。烘焙师终于可以慢慢吃完自己的那一份。","pumpkin"]]
const STARS=["家常","暖香","拿手","招牌"]
static func data(g):
	var d=g.story.get("hearth",{})
	return d if d is Dictionary else {}

static func pin(g):
	var id=int(data(g).get("pin",-1))
	return id if id in range(6) else -1

static func reserved(g,id):
	var i=pin(g)
	return mini(g.sellable(id),int(RECIPES[i][3].get(id,0))) if i>=0 else 0

const PICNIC=[["orange","bread"],["jam","bread"],["soup","berry"]]

static func planned(g):
	var d=g.story.get("outing",{})
	if not d is Dictionary or int(d.get("day",-1))!=g.day or d.has("plate"):return -1
	var k=int(d.get("pack",-1))
	return k if k in range(3) else -1

static func cook_for(g,k):
	if k==1 and g.stock("jam")==0:return 1
	if k==2 and g.stock("soup")==0:return soup(g)
	return -1

static func needs(g,k):
	if k not in range(3):return {}
	var line=PICNIC[k]
	var recipe=cook_for(g,k)
	var items={line[1]:1}
	if recipe<0:items[line[0]]=1
	else:items.merge(RECIPES[recipe][3])
	return items

static func shopping(g,k):
	var need=needs(g,k)
	var result=[]
	for row in Goods.LIST:
		var id=row[0]
		if not need.has(id):continue
		var n=int(need[id])-g.stock(id)
		if n>0:result.append([id,n,row[3],row[1]])
	return result

static func packed(g,id):
	var k=planned(g)
	if k<0:return 0
	var qty=int(needs(g,k).get(id,0))
	if qty==0:return 0
	# When both plans describe the same pot, count the ingredients once.
	if pin(g)>=0 and pin(g)==cook_for(g,k):return 0
	return mini(qty,surplus(g,id))

static func sale(g,id):
	return maxi(0,surplus(g,id)-packed(g,id)-preload("res://plot_orders.gd").keep(g,id))

static func surplus(g,id):
	return maxi(0,g.sellable(id)-reserved(g,id))

static func missing(g,i,id):
	return maxi(int(RECIPES[i][3].get(id,0))-g.sellable(id),0)

static func purchases(g,i):
	var result=[]
	for x in Goods.LIST:
		var n=missing(g,i,x[0])
		if n>0:result.append([x[0],n,int(x[3]),x[1]])
	return result

static func price(lines):
	var total=0
	for row in lines:
		if row[2]<=0:return -1
		total+=row[1]*row[2]
	return total

static func seats(g):
	var a=data(g).get("stories",[])
	return clampi(a.size(),0,6) if a is Array else 0

static func fav(g):
	return seats(g) if seats(g)<6 else posmod(g.day-1,6)

static func can_host(g):
	return int(data(g).get("last",-1))<g.day

static func best(g,i):
	var a=data(g).get("best",{})
	return clampi(int(a.get(str(i),0)),0,3) if a is Dictionary else 0

static func soup(g):
	var i=pin(g)
	if i in [2,3]:return i
	return 3 if g.stock("tomato")>0 and g.stock("herb")<2 else 2

static func suggest(g):
	if pin(g)>=0:return pin(g)
	var meal=cook_for(g,planned(g))
	if meal>=0:return meal
	var choice=fav(g)
	var lowest=999
	for j in 6:
		var idx=(j+fav(g))%6
		var cost=price(purchases(g,idx))
		if cost>=0 and cost<lowest:
			choice=idx
			lowest=cost
	return choice

static func set_pin(g,i):
	if i< -1 or i>5:return false
	var old=g.market_snapshot()
	var d=data(g)
	d.pin=i
	g.story.hearth=d
	if g.save_game():return true
	g.market_restore(old)
	return false

# The player confirms the displayed list. Reject it if the order or day has
# changed. The single save commits both the cart and the line-item receipts.
static func buy(g,i,basket,day):
	if i<0 or i>=6 or day!=g.day or basket.is_empty() or purchases(g,i)!=basket:return "清单变了，请重新核对"
	var total=price(basket)
	if total<0:return "有食材需要自己种"
	if total>g.gold:return "金币不足"
	var info={}
	for row in Goods.LIST:info[row[0]]=row
	var before=g.market_snapshot()
	var ledger=Ledger.sync(g,info)[0]
	for row in basket:
		var cost=row[1]*row[2]
		g.change_item(row[0],row[1])
		g.gold-=cost
		ledger.receipts.append([0,row[0],row[1],-cost,g.gold,"小灶补货   ·   "+RECIPES[i][1]])
	if g.save_game():return ""
	g.market_restore(before)
	return "购买没能保存，金币和食材已退回"

static func serve(g,i,quality,host,day):
	if i<0 or i>5 or day!=g.day or not purchases(g,i).is_empty():return {"error":"食材或日期变了，请重新核对"}
	if host and not can_host(g):return {"error":"今天已经一起吃过了"}
	var old=g.market_snapshot()
	var d=data(g)
	var r=RECIPES[i]
	var index=fav(g)
	var person=LETTERS[index]
	var prize=0
	var item=""
	var level=clampi(quality,0,3)
	var new_best=level>best(g,i)
	if not d.get("best") is Dictionary:d.best={}
	if not d.get("times") is Dictionary:d.times={}
	if not d.get("stories") is Array:d.stories=[]
	if not d.get("stars") is Dictionary:d.stars={}
	if not d.get("preferences") is Dictionary:d.preferences={}
	for k in r[3]:g.change_item(k,-r[3][k])
	var made=r[2]-(1 if host else 0)
	if made>0:g.change_item(r[0],made)
	d.times[str(i)]=int(d.times.get(str(i),0))+1
	d.best[str(i)]=maxi(level,best(g,i))
	if pin(g)==i:d.pin=-1
	if level>=3 and not d.stars.has(str(i)):
		d.stars[str(i)]=true
		prize+=1
	if g.story.m>=6 and g.day>g.story.last_stamp:
		prize+=1
		g.story.last_stamp=g.day
	var stage=seats(g)
	if host:
		d.last=g.day
		d.last_dish=i
		var friend=g.story.friends.get(person[1],{"love":0,"done":0})
		friend.love=int(friend.get("love",0))+1
		if int(friend.love)>=10 and not friend.has("gift"):
			friend.gift=true
			prize+=2
		g.story.friends[person[1]]=friend
		if stage<6:
			d.stories.append({"day":g.day,"dish":i,"rank":level})
			if stage==5:prize+=3
		if i==person[2] and not d.preferences.has(str(index)):
			d.preferences[str(index)]=true
			item=person[6]
			g.change_item(item,1)
	var sender=preload("res://seed_letters.gd").cook(g,i)
	g.story.stamps+=prize
	if i==1:preload("res://yard_keepsake.gd").remember(g,1)
	g.story.hearth=d
	if not g.save_game():
		g.market_restore(old)
		return {"error":"上桌没能保存，食材未扣。可以重试。"}
	return {"error":"","recipe":i,"quality":level,"record":new_best,"person":index,"host":host,"new_page":host and stage<6,"stamps":prize,"gift":item,"made":made,"sender":sender}
