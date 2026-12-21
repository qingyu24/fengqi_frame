extends RefCounted

const Launch=preload("res://launch_lights.gd")
const PRICE=15
const LIMIT=3
const KEY="pier_bread"

static func open(b):
	var town=b.residents
	var n=town.all[3]
	return n.slot==2 and n.p.zone=="F" and not town.on_errand(b,3)

static func left(g):
	var batch=g.story.get(KEY,{})
	return clampi(LIMIT-int(batch.get("sold",0)),0,LIMIT) if int(batch.get("day",-1))==g.day else LIMIT

static func offer(d):
	var g=d.g
	if d.i!=3 or not open(g.bay) or not g.bay.resident_near(3):return
	var n=left(g)
	var caption="晚船面包   ·   剩 %d 只   /   口袋里有 %d 金"%[n,g.gold]
	if n==0:
		d.say(Launch.line(g),[["back","再聊聊"],["later","明天见"]],caption)
	elif g.gold<PRICE:
		d.say("一只要 %d 金。你先把零钱留着，回头再来。"%PRICE,[["back","再聊聊"],["later","回头见"]],caption)
	else:
		var pitch=["只剩一只了。船快靠岸了，给你包上？","这只烤得深一点，掰开来蘸汤正好。","这炉烤得干，搁在包里也不怕压。下矿前，记得把纸绳解开。"]
		d.say(pitch[n-1],[["buy_roll","买一只   ·   %d 金"%PRICE],["back","先看看"]],caption,"warm","pier_offer")

static func buy(d):
	var g=d.g
	if d.mode!="pier_offer" or d.i!=3 or not open(g.bay) or not g.bay.resident_near(3):return
	var n=left(g)
	if n==0 or g.gold<PRICE:
		offer(d)
		return
	var batch=g.story.get(KEY)
	var had=g.story.bag.has("bread")
	g.story[KEY]={"day":g.day,"sold":LIMIT-n+1}
	g.gold-=PRICE
	g.change_item("bread",1)
	if not g.save_game():
		g.gold+=PRICE
		g.change_item("bread",-1)
		if not had:g.story.bag.erase("bread")
		if batch==null:g.story.erase(KEY)
		else:g.story[KEY]=batch
		d.oops()
		return
	g.bay.residents.all[3].actor.set_tray(n-1)
	var opts=[["back","再聊聊"],["later","收好面包"]]
	if n>1:opts.push_front(["rolls","再买一只"])
	d.say(Launch.line(g) if n==1 else "分开包好了。路上饿了，就先吃折角的那只。" if n==2 else "我在纸袋上折了个角，摸黑也找得着。",opts,"热面包 +1   ·   余 %d 金   ·   盘里还剩 %d 只"%[g.gold,n-1],"happy","done")

# One skinned surface with the baker. The waist tray follows his spine.
static func fit(g,chest):
	var pan=g.joint("FerryTray",chest,Vector3.ZERO)
	for s in [-1,1]:
		g.oval(.254*s,.194,.26,.059,.724,.053,"73402a",-.31*s,-.69,0,8)
		g.oval(.345*s,-.015,.474,.085,.089,.062,"ffc455")
	for j in 4:
		g.turn(Vector3(0,-.089+.035*j,.535),[[-.025,0],[-.024,.47],[.012,.50],[.025,.47],[.026,0]],["71341c","b25a23","874023","ea943a"][j],Vector3(1,1,.581),Vector3.ZERO,16)
	g.oval(0,.039,.546,.945,.091,.546,"fff0bf")
	for j in 5:g.oval((j-2)*.155,.053,.556,.064,.084,.498,"c62f20")
	for j in 3:
		g.joint("FerryLoaf"+str(j),pan,Vector3((j-1)*.265,.155,.55))
		g.oval(0,0,0,.258,.198,.436,"bf5715",0,0,0,12)
		g.oval(0,.038,0,.249,.168,.418,"f99921",0,0,0,12)
		for k in 3:g.oval(0,.116-.012*abs(k-1),.094*(k-1),.156,.025,.044,"fff1a7",0,0,.37)
	return pan
