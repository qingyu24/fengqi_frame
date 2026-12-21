extends RefCounted
const WALK=preload("res://first_walk.gd")
const FREIGHT=preload("res://packet_service.gd")
const KEYS=["model","postmark","photo","winch"]
const ZONE={"model":"F","postmark":"B","photo":"G","winch":"I","pool":"I"}
const TITLE={"model":"赵伯的水槽","postmark":"红邮筒","photo":"晾衣绳","winch":"双潮闸","pool":"潮池"}
const TABLES={"model":"flap_model","postmark":"floating_letters","photo":"mooring_photo","winch":"twin_winch"}
const SENDER=[1,0,9,11]
const LOC=["浮灯渡口   /   一盆潮水","烤炉街   /   水上的地址","青瓷坡   /   围裙还没干","双潮闸   /   两道白线"]
const CLUES=["赵伯借了块旧闸板","五封退信还在邮局","照片里有件旧围裙","程汐把图纸卷起来了"]
const TIP=["渡口卖鱼的摊子旁，有张木桌。","烤炉街，邮局前面的红邮筒。","出窑往东，找一件晾着的围裙。","往海边走，闸前有根红白水尺。"]
const WAIT=["试试水槽","写信","翻过照片","摇绞盘"]
const REPLY=["听赵伯说完","把邮袋交给江渡","把图交给程汐","收好改过的图"]
const ANSWER=["信封没湿。石阶顶上那双鞋，是我家老二的。他现在能自己系鞋带了。","我们搬了两回，水尺没动过。前些年那道红线，是闺女站上去量的身高。","那扇窗修好了。你们要是重画水道，记得给窗外那片芦苇留点地方。","月牙漆反了。她说从船舱里往外看就正好。我没舍得让她改。","雁翅掉过一边，我爹拿铜丝缠上了。他问你们，信封能不能留下来？"]

static func bank(g):
	return preload("res://creek_plan.gd").bank(data(g).get("photo",{}).get("channel",[]))

static func data(g):
	return g.story.get("tides",{})

static func point(g,k):
	return g.bay._link(ZONE[k],{"winch":"site","postmark":"story"}.get(k,k))

static func near(g,k):
	return g.bay.active==ZONE[k] and g.bay.at_point(point(g,k))

static func mark(b,k=""):
	var g=b.game
	if k=="":k=KEYS[int(g.story.m)-10]
	if is_instance_valid(b.root):b.close()
	return g.bay.mark_point(point(g,k))

static func prompt(g):
	var i=int(g.story.m)-10
	var k=KEYS[i]
	if data(g).has(k):return [["门缝里那段漂木","叶舟收好了邮袋","地契图上的五间厨房","程汐改了引水线"][i],"读信"]
	if near(g,k):return [TITLE[k]+"就在这里",["试水","写信","看图","修闸"][i]]
	return [CLUES[i],"读信"]

static func can_reply(g,j):
	var m=int(g.story.m)
	var k=KEYS[m-10]
	if not data(g).has(k):return false
	return j==int(data(g)[k].get("choice",0))

static func letter(b,note=""):
	var g=b.game
	var m=int(g.story.m)
	var i=m-10
	var k=KEYS[i]
	var actor=SENDER[i]
	var line=b.D.LINES[m][0]
	if i==3 and bank(g)!="":line="麦芽带来了你画的"+bank(g)+"线。我沿着岸走了一趟。\n五家的灶台都能留下。现在得去闸上卸水压了。"
	if data(g).has(k):
		var j=int(data(g)[k].get("choice",0))
		var after="汛前那趟我该去检查。可我那天在修自家的屋顶。\n你帮我把这张名单带给叶舟吧。五家，一家也别落下。"
		if i==3:after="你听，门合上了。之前我只顾着算哪条线挖得短。\n这张旧图是我妈拿去报救济的。我要去找她一趟。"
		if i==1:after="五封信，我没敢照老例写「下湾果园」。\n妈当年把退信带回家，挨个念了两遍地址，没找出错字。"
		if i==2:after="你先认出了"+str(data(g).photo.first)+"。我哥每天都去送饭。\n程汐的渠要从灶台中间过。你替我把图带给她吧。"
		if i==2 and bank(g)!="":
			after="你先认出的是"+str(data(g).photo.first)+"。我把你画的"+bank(g)+"线描在背面了。\n送去给程汐吧。这次，五家人不用再挪船了。"
		if i==0:note="锯下的旧闸板送你。带两束灯芯草、一份陶泥，回田边做只雨桶吧。"
		WALK.panel(b,actor,LOC[i],after,note)
		b.button(REPLY[i],823,655,337,68,b.choose.bind(j),true,21)
	elif not near(g,k):
		WALK.panel(b,actor,LOC[i],line,TIP[i])
		b.button("标出"+TITLE[k],822,655,338,68,mark.bind(b,k))
	else:
		if i==3:line="船走远了。把左右的白线转到正上方，等水压平下来。\n再把卡在门缝里的木头捞出来。"
		WALK.panel(b,actor,LOC[i],line,note)
		if i==1:
			b.button("按船记盖印",357,655,380,68,start.bind(b,k,0))
			b.button("画出停船的地方",756,655,404,68,start.bind(b,k,1),false)
		else:b.button(WAIT[i],824,655,336,68,start.bind(b,k))

static func receipt(b,m,msg):
	b.wipe()
	var i=m-10
	if m!=12 or bank(b.game)=="":WALK.panel(b,SENDER[i],LOC[i],msg)
	if m==12 and bank(b.game)!="":
		var chosen=bank(b.game)
		msg="程汐把尺子搁下了。她沿着你画的"+chosen+"线描了一遍。\n"+("「芦根能护住岸。以后收珠，顺手也能割一束灯芯草。」" if chosen=="芦岸" else "「让潮水从礁石中间过。退潮捡贝，能多捡一枚。」")
		WALK.panel(b,SENDER[i],LOC[i],msg)
	if m==10 and data(b.game).has("model"):
		b.button("标出田边做雨桶",356,655,251,68,b.FLOW.mark.bind(b,"water"),false)
		b.button("读叶舟的信",618,655,249,68,b.open_page.bind(0),false)
		b.button("标出红邮筒",878,655,282,68,mark.bind(b,"postmark"))
		return
	if m==13:
		b.button("读吴芹的信",356,655,381,68,b.open_page.bind(0),false)
		b.button("标出潮池",752,655,407,68,mark.bind(b,"pool"))
		return
	if m==11:b.button("查收船信",356,655,381,68,inbox.bind(b),false)
	else:b.button(["读叶舟的信","","读程汐的信"][i],356,655,381,68,b.open_page.bind(0),false)
	b.button("标出"+TITLE[KEYS[i+1]],752,655,407,68,mark.bind(b))

static func approach(b,k):
	var g=b.game
	if not near(g,k) or is_instance_valid(b.active):return
	if k=="pool":pool(b);return
	if g.story.m==10+KEYS.find(k):b.open_page(0);return
	if k=="postmark":
		if g.story.m>11:inbox(b)
		else:b.open_page(0)
		return
	b.wipe()
	var i=KEYS.find(k)
	if data(g).has(k):
		WALK.panel(b,SENDER[i],LOC[i],"这里还留着你上回做的记录。")
		b.button("再看一遍",824,655,336,68,start.bind(b,k,0,true))
	elif g.story.m>10+i:
		WALK.panel(b,SENDER[i],LOC[i],"手账里那一页还空着。要把当年的事再走一遍吗？","补记不影响以前的选择。")
		b.button("补记一页",824,655,336,68,start.bind(b,k))
	else:
		var line="船厂剖下来的旧闸板，我想试着做个小的。等旧水道有了消息，你再来一趟。" if i==0 else "窑口晒得快。我哥说这条围裙晾哪儿都行，就是别叫它掉进海里。"
		WALK.panel(b,SENDER[i],LOC[i],line)
		b.button("收好",824,655,336,68,b.close)

static func site(b,note=""):
	var g=b.game
	if g.story.m==13:letter(b,note);return
	var today=int(g.story.sites.get("I",-1))>=g.day
	var line="白线摇到正上方，等水压平下来才能取漂木。\n你愿意来当一班吗？我这儿还有些铜矿。"
	if today:line="闸上的油还新着。明天再来值一班吧。"
	if today and g.story.m>=14:line+="\n顺着水声往东走，有一片养贝的潮池。"
	WALK.panel(b,11,LOC[3],line,note)
	if not today:
		b.button("当班试闸",824,655,336,68,start.bind(b,"winch"))
		if g.story.m>=14:b.button("标出潮池",357,655,442,68,mark.bind(b,"pool"),false)
	elif g.story.m>=14:b.button("标出潮池",824,655,336,68,mark.bind(b,"pool"))
	else:b.button("收好",824,655,336,68,b.close)

static func can(g,k,review=false):
	if review:return k in ["model","photo"] and data(g).has(k)
	if not near(g,k):return false
	if k=="winch":
		if g.story.m==13:return not data(g).has(k)
		return int(g.story.sites.get("I",-1))<g.day
	if k=="postmark" and g.story.m!=11:return false
	return g.story.m>=10+KEYS.find(k) and not data(g).has(k)

static func start(b,k,mode=0,review=false):
	var g=b.game
	if is_instance_valid(b.active) or not can(g,k,review):return
	b.wipe()
	g.journal.hide()
	var v=load("res://"+TABLES[k]+".gd").new()
	b.active=v
	v.game=g
	if k=="winch":v.practice=g.story.m!=13
	elif k=="postmark":v.mode=mode
	else:v.review=review
	v.finished.connect(result.bind(b,v,k,g.day,review),CONNECT_ONE_SHOT|CONNECT_DEFERRED)
	b.root.add_child(v)

static func result(r,b,v,k,day,review):
	if not is_instance_valid(v) or v!=b.active:return
	b.active=null
	v.hide()
	v.set_process_input(false)
	if review:b.open_page(7)
	elif r.is_empty():b.close()
	else:save(b,r,k,day)

static func save(b,r,k,day):
	var g=b.game
	if day!=g.day or not can(g,k) or r.is_empty():b.close();return
	var old=g.market_snapshot()
	var table=data(g)
	var main=g.story.m==10+KEYS.find(k)
	var note=""
	if k=="winch":
		var first=not g.story.sites.has("I")
		if first or int(g.story.sites.I)<day:
			var n=3 if int(r.quality)==3 else 2
			g.change_item("copper",n)
			g.story.sites.I=day
			if first:g.story.stamps+=1
			note="铜矿 × %d"%n+("    邮票 × 1" if first else "")
		if main:table.winch=r
	else:
		if k in ["photo","model"]:
			var stamp=str(10+KEYS.find(k))
			if stamp not in g.story.awards:g.story.awards.append(stamp)
		table[k]=r
	g.story.tides=table
	if not g.save_game():
		g.market_restore(old)
		b.wipe()
		WALK.panel(b,SENDER[KEYS.find(k)],"手账还没写好","没能存下刚才的记录。东西都在原处，可以再试一次。","收起会放弃本次操作。")
		b.button("重新保存",824,655,336,68,save.bind(b,r,k,day))
		return
	if k=="photo" and bank(g)!="":g.say(bank(g)+"图已收进手账。")
	g.sounds.play("ding")
	b.wipe()
	if main:letter(b,note)
	elif k=="winch":site(b,note)
	else:b.open_page(7)

static func archive(b,options):
	b.wipe()
	b.sheet()
	b.label("手 账     /     沿 途 的 旧 物",123,99,771,57,29,b.TEAL)
	var full=options.size()>9
	b.label("翻看那天留下的东西。",124,156,760,54,23,b.HINT)
	var cols=4 if full else 3
	var w=1038./cols
	for i in options.size():
		b.button(options[i][0],120+w*(i%cols),225+112*int(i/cols),w-19,90,options[i][1],false,23)
	b.button("回手账",120,607,302,72,b.open_page.bind(7))
	if b.game.story.m>=17:b.button("标出七号树",459,607,303,72,b.GARDEN.mark.bind(b,"graft"),false)
	if b.game.story.m>=14:b.button("标出潮池",789,607,336,72,mark.bind(b,"pool"))

static func inbox(b,selected=-1,note=""):
	if is_instance_valid(b.active):return
	b.wipe()
	b.sheet()
	var v=load("res://boat_card.gd").new()
	v.size=Vector2(1280,800)
	v.mouse_filter=Control.MOUSE_FILTER_IGNORE
	b.root.add_child(v)
	v.show_letter(b,selected,note)

# The nursery is tied to days, not number of visits. A mature pearl waits.
static func state_of(g):
	var s=data(g).get("pool",{})
	if g.story.m<14:return "locked"
	if int(s.get("day",-1))>=g.day:return "empty"
	if s.has("due"):return "ready" if g.day>=int(s.due) else "growing"
	return "open"

static func pool(b,note="",tying=false):
	var g=b.game
	if not near(g,"pool"):return
	b.wipe()
	var rope=preload("res://oyster_line.gd").new()
	rope.book=b
	rope.rig=preload("res://sluice_props.gd").focus(b)
	rope.tying=tying
	b.root.add_child(rope)
	if tying:
		b.active=rope
		g.journal.hide()
		b.root.get_child(0).hide()
		return
	var step=state_of(g)
	var msg={"locked":"潮水还没退。等闸门合拢了，水浅下来才能看清池底。","empty":"今天就让它歇一歇。明早退潮时，来看看石头下有什么。","growing":"小贝已经附着在石头上。再等一晚，来看看有没有珠光。","ready":"水底亮了一下。你养的贝里藏了颗潮珠，可以做庭灯了。","open":"看那一圈白边，壳已经养厚了。今天收两枚贝壳，还是留一窝养珠？\n要养珠，得用一束灯芯草把贝苗系在木桩间，等两晚。"}[step]
	var edge=bank(g)
	if step=="open" and edge=="礁滩":msg="水绕过了礁滩。退潮后，多露出一片贝床。\n可以捡三枚贝壳，或用一束灯芯草系好贝苗，等两晚收珠。"
	if step=="ready" and edge=="芦岸":msg="芦岸的草长过了膝盖。收珠的时候，顺手割一束灯芯草吧。"
	if note.begins_with("没有存好"):msg="没有存好，池里的贝和背包都没动。再试一次吧。";note=""
	if step=="empty" and data(g).pool.has("due"):msg="贝苗刚系好，潮水一涨就没过草绳了。两晚后来收珠吧。"
	WALK.panel(b,11,"双潮闸   /   礁石边",msg,note)
	if step=="open":
		b.button("捡三枚贝壳" if edge=="礁滩" else "捡两枚贝壳",357,655,370,68,tend.bind(b,step,"shell",g.day),false)
		if g.stock("fiber")>0:b.button("用 1 灯芯草养珠",743,655,415,68,pool.bind(b,"",true))
		else:b.button("标出灯芯草",743,655,415,68,find_fiber.bind(b))
	elif step=="ready":b.button("收一颗潮珠",824,655,336,68,tend.bind(b,step,"pearl",g.day))
	else:b.button("收好",824,655,336,68,b.close)

static func find_fiber(b):
	b.close()
	var p=b.game.bay._link("I","get:fiber")
	if not p.is_empty():b.game.bay.mark_point(p)
	else:b.game.say("今天已采过了，明早再来吧。")

static func tend(b,stage,kind,day):
	var g=b.game
	if not near(g,"pool") or g.day!=day or state_of(g)!=stage:return
	if stage=="ready":
		if kind!="pearl":return
	elif stage!="open" or kind not in ["shell","seed"]:return
	if kind=="seed" and g.stock("fiber")<1:return
	var old=g.market_snapshot()
	var table=data(g)
	table.pool={"day":day}
	if kind=="seed":
		table.pool.due=day+2
		g.change_item("fiber",-1)
	else:
		var count=3 if bank(g)=="礁滩" else 2
		g.change_item(kind,count if kind=="shell" else 1)
		if kind=="pearl" and bank(g)=="芦岸":g.change_item("fiber",1)
	g.story.tides=table
	if not g.save_game():
		g.market_restore(old)
		pool(b,"没有存好，东西还在原处。")
		return
	g.sounds.play("water")
	receipt_line(b,{"shell":("贝壳 × 3" if bank(g)=="礁滩" else "贝壳 × 2"),"seed":"第 %d 日可以收珠"%(day+2),"pearl":("潮珠 × 1   灯芯草 × 1" if bank(g)=="芦岸" else "潮珠 × 1")}[kind])


static func receipt_line(b,line):
	b.game.say(line)
	pool(b,line)
