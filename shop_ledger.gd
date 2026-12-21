extends RefCounted
const SPECIAL = {
	"carrot":[17,5,"浇水两天的胡萝卜就能收了。"],
	"tomato":[21,4,"首摘后继续浇水，番茄还能再摘两次。"],
	"berry":[22,4,"草莓浇水四天就能采摘。"],
	"pumpkin":[96,2,"金瓜慢熟，浇水六天记得收成。"],
	"egg":[12,4,"给鸡鸭喂一次食，第二天就有蛋。"],
	"fish":[21,4,"点水面钓鱼，上岸后选收进鱼篓。"],
	"orange":[24,3,"在橘园收集完整的橘子。"]
}
const CROPS=["carrot","tomato","berry","pumpkin"]
const FRESH=["egg","fish","orange"]
static func sync(game,info):
	if not game.story.get("shop") is Dictionary:game.story.shop={}
	var ledger=game.story.shop
	ledger.merge({"day":0,"sold":{},"done":{},"week_bonus":0})
	var premium=[CROPS[(game.day-1)%CROPS.size()],FRESH[(game.day-1)%FRESH.size()]]
	if int(ledger.day)!=game.day:
		ledger.day=game.day
		ledger.sold={}
		ledger.done={}
		ledger.lots={}
		ledger.used={}
		ledger.receipts=[]
	ledger.day=int(ledger.day)
	ledger.week_bonus=int(ledger.week_bonus)
	if not ledger.sold is Dictionary:ledger.sold={}
	if not ledger.done is Dictionary:ledger.done={}
	if not ledger.get("lots") is Dictionary:ledger.lots={}
	if not ledger.get("used") is Dictionary:ledger.used={}
	if not ledger.get("receipts") is Array:ledger.receipts=[]
	# Pre-promotion saves stored only aggregate counts. Their buyback price
	# is the old base rate. Reserve matching quota to prevent a resale loop.
	for id in ledger.sold:
		var n=maxi(int(ledger.sold[id]),0)
		ledger.sold[id]=n
		if not info.has(id):continue
		var clean=[]
		var saved=ledger.lots.get(id,[])
		if saved is Array:
			for part in saved:
				if not part is Array or part.size()!=2 or int(part[1])<=0:continue
				var amount=clampi(int(part[0]),0,n)
				if amount>0:
					clean.append([amount,int(part[1])])
					n-=amount
		if n>0:
			clean.push_front([n,int(info[id][4])])
			if id in premium:ledger.used[id]=SPECIAL[id][1]
		ledger.lots[id]=clean
	for id in premium:ledger.used[id]=clampi(int(ledger.used.get(id,0)),0,SPECIAL[id][1])
	var restored=[]
	for r in ledger.receipts:
		if r is Array and r.size()==6 and info.has(r[1]) and int(r[0]) in range(5):
			restored.append([int(r[0]),r[1],int(r[2]),int(r[3]),int(r[4]),str(r[5])])
	ledger.receipts=restored
	return [ledger,premium]
