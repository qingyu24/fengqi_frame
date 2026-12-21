extends RefCounted
# The lamp and pier share one ticket for the current day. Only a served
# meal gets remembered, so a new arrival never erases yesterday's line.
const FOOD=["","bread","soup"]
const TITLE=["倒热茶","分面包","盛鱼汤"]
const THANKS=[
	"你扶一下壶底。手冻久了，指头不听使唤。\n……好了。这杯给你，咱俩坐一会儿。",
	"我以为他要拿最大的那半。你看，他把硬边掰给了自己，软的揣在怀里，说回去给闺女。",
	"先别把锅拿走。他嘴上说一碗就够，碗底那片鱼还舍不得动。\n我再去添双筷子。"]
const REPLY=[
	"昨晚那杯茶喝得慢，居然听见了潮退。平日到这时候，我早在回程船上了。",
	"他闺女今早来还包面包的手帕。四个角都熨过，里面裹着一块她自己烤的小饼干。",
	"昨晚最后上岸的那个，今天第一个到。锅洗干净了，他还把松掉的锅耳铆紧了。"]
const FLAG=["山坡","浪口","空地","路障"]
const K=preload("res://hearth_table.gd")
static func arrival(g):
	return g.story.get("register",{}).get("landing",{})
static func served(g):
	return g.story.get("pier_supper",{})
static func dish(g):
	var d=served(g)
	var j=int(d.get("dish",-1))
	return j if int(d.get("day",-1))==g.day and j in range(3) else -1
static func ready(g):
	return g.story.m>=19 and int(arrival(g).get("day",-1))==g.day
static func memory(g,i):
	var d=served(g)
	var j=int(d.get("dish",-1))
	if int(d.get("day",-1))!=g.day-1 or j not in range(3):return ""
	if i==4:return REPLY[j]
	if i==9:return ["从钟楼往下看，你俩捧着杯子坐了好久。后来我把灯拨暗了一点。","船棚里只剩一盏灯。我哥问，面包分够了没有？我看见两个人各举起了半只。","雾里认不出船，我听见汤勺刮了三回锅底。那就是全员到齐了。"][j]
	return ""

static func strip(b):
	var g=b.game
	if not ready(g):return
	var j=dish(g)
	var f=clampi(int(arrival(g).get("first",0)),0,3)
	b.blank(79,380,1122,81,Color("143936fa"),28)
	b.label("晚船已靠岸    /    第一盏灯照向"+FLAG[f],112,393,687,54,23,Color("ffe6ae"))
	b.button("摆夜宵" if j<0 else "再坐一会儿",810,390,351,61,table.bind(b),true,24)

static func table(b,selected=-1,note=""):
	var g=b.game
	if not ready(g) or not b.COUNCIL.near(g,1):return
	b.wipe()
	b.sheet()
	var done=dish(g)
	b.label("双潮闸    /    夜班饭桌",128,97,713,62,32,b.TEAL)
	b.button("回栈桥",835,88,180,51,b.COUNCIL.link.bind(b,"watch"),false)
	b.person(4,119,174,147)
	var line="最后一个下船的人，系好缆绳才能吃饭。\n等他一会儿吧。壶里有热茶，你带了吃的也可以分给他。"
	if done>=0:line=THANKS[done]
	b.label(line,300,163,838,138,24,b.INK)
	for j in 3:
		var x=129+346*j
		var hot=j==selected or j==done
		var p=b.blank(x,314,326,224,Color("214d45") if hot else Color("f3dfb8"),25)
		p.draw.connect(_draw.bind(p,j))
		var n=0 if j==0 else K.sale(g,FOOD[j])
		var hint="用船上的茶壶" if j==0 else "可分 %d 份"%n
		if done>=0:
			b.label(TITLE[j]+("   ·   已上桌" if hot else ""),x,454,326,74,23,Color("ffedbd") if hot else b.HINT,true)
		else:
			b.button(TITLE[j]+"   ·   "+hint,x+13,458,300,62,table.bind(b,j),hot,20)
	if done>=0:
		b.label("最后一盏灯还亮着。明天遇到江渡或麦芽，听听他们怎么说。",130,552,992,64,22,b.INK)
		b.button("回到岸上",812,625,323,66,b.close)
		return
	var msg="只挑一份。预留的食材不动。"
	if selected>=0:
		var can=selected==0 or K.sale(g,FOOD[selected])>0
		msg=["船上的茶叶够用，背包里的东西都留着。","从背包拿出一只热面包。","从背包拿出一碗鱼汤。"][selected]
		if not can:msg="没有多余的"+["","面包","鱼汤"][selected]+"。船上有茶，也可以回去做饭再来。"
		if can:b.button("一起吃吧" if selected else "一起喝茶",810,621,326,71,_serve.bind(b,selected,g.day))
	b.label(note if note!="" else msg,131,562,992,62,22,b.INK)
	b.label("今晚只开一桌    ·    离开前可随时改选",132,630,655,53,19,b.HINT)

static func _serve(b,j,day):
	var g=b.game
	if j not in range(3) or day!=g.day or not ready(g) or dish(g)>=0 or not b.COUNCIL.near(g,1):return
	if j!=0 and K.sale(g,FOOD[j])<=0:table(b,j);return
	var old=g.market_snapshot()
	if j!=0:g.change_item(FOOD[j],-1)
	g.story.pier_supper={"day":day,"dish":j}
	if not g.save_game():
		g.market_restore(old)
		table(b,j,"手账没写好，东西还在。可以再试一次。")
		return
	g.sounds.play("ding")
	g.say("夜宵已上桌   ·   "+TITLE[j])
	g.bay.parts.I.public_works.sync(g.bay.parts.I)
	table(b)

static func _oval(p,x,y,w,h,c,a=0.):
	var radius=maxf(w,h)
	p.draw_set_transform(Vector2(x,y),a,Vector2(w,h)/radius)
	p.draw_circle(Vector2.ZERO,radius,Color(c),true,-1,true)
	p.draw_set_transform(Vector2.ZERO)

static func _draw(p,j):
	_oval(p,164,116,103,19,"51231550")
	_oval(p,163,105,106,28,"8c4b2c")
	_oval(p,163,100,106,27,"be7038")
	_oval(p,163,99,96,22,"79432b")
	if j==1:
		_oval(p,163,94,83,21,"fff3ca")
		for side in [-1,1]:
			var x=163+side*32
			var y=73+side*8
			_oval(p,x,y,50,26,"ac4c20",-.51)
			_oval(p,x,y-5,49,25,"f39b30",-.51)
			for k in [-1,0,1]:_oval(p,x+k*18,y-11*k-7,5,14,"ffe2a0",-.29)
	else:
		for x in ([126,205] if j==0 else [163]):
			var w=30 if j==0 else 65
			_oval(p,x,97,w*.68,13,"f3dbb7")
			_oval(p,x,64,w,40,"498f87")
			_oval(p,x,57,w,35,"a6d8bd")
			_oval(p,x,53,w,22,"fff3c7")
			_oval(p,x,54,w-5,17,"af6222" if j==0 else "fd9c37")
			for k in 3:_oval(p,x+(k-1)*w*.48,52+sin(k*4)*8,5,3,"618740",k*.7)
			if j==2:
				_oval(p,x-17,61,14,6,"fff3b2",.2)
				_oval(p,x+17,46,12,5,"ffeab8",-.4)
			_oval(p,x-8,24,4,13,"fffaf3b0",-.25)
			_oval(p,x+8,18,3,10,"fffaf3b0",.32)
