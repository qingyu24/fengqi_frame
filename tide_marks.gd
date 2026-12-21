extends RefCounted
# Keep the original plate separate from a day's repair job. Older ledgers
# can add the rubbing without exchanging their old stamp for another one.
const WALK=preload("res://first_walk.gd")
const SHEN=7
const TANG=5
const SPOUT={"target":"drip","title":"田边水口","zone":"A","pos":Vector3(3.68,0,0)}

static func has_plate(g):
	return g.story.get("porcelain",{}).has("plate")

static func rescued(g):
	return g.story.mine.get("duck") is Dictionary

static func prompt(g):
	if g.story.m==8:
		if has_plate(g):return ["沈砚留了一本窑簿","读信"]
		if g.bay.at_site("G"):return ["把盘子放上修瓷台","修瓷"]
		return ["青瓷坡有人认得这只盘","读信"]
	if rescued(g):return ["唐杏听到了第三声回响","读信"]
	if g.bay.at_site("H"):return ["洞里有敲罐子的声音","进洞"]
	return ["唐杏在石窟里等你","读信"]

static func mark(b,k):
	b.close()
	return b.game.bay.mark_point(SPOUT) if k=="water" else b.game.bay.mark_site(k)

static func letter(b):
	var g=b.game
	if g.story.m==8:
		if not has_plate(g):
			if g.bay.at_site("G"):site(b);return
			var gift="菜筐底下那只盘子" if g.story.choices[7]==0 else "江渡托你带来的盘子"
			var line=gift+"，我认得。妈用它装过饭团。\n别洗，裂缝里有一圈白。把碎片带到青瓷坡来吧。"
			WALK.panel(b,SHEN,"青瓷坡   /   蓝线以上",line,"修瓷台在窑火前面，陶坊外头。")
			b.button("标出青瓷窑",827,655,332,68,mark.bind(b,"G"))
		else:
			var note="妈说盐水是顺着山脚来的。我照她的旧图烧了一盘陶槽。\n你想先对哪份记录？咱们接起来，试着放点水。"
			WALK.panel(b,SHEN,"青瓷窑   /   十八点二十一分",note)
			b.button("翻开闸簿",357,655,383,68,model.bind(b,0))
			b.button("对照末班船票",756,655,403,68,model.bind(b,1),false)
		return
	if not rescued(g):
		if g.bay.at_site("H"):b.open_page(6);return
		var line="沿着旧水道找过来，我的鸭子倒先到了。它困在一只陶罐里，越叫，盐团围得越紧。\n能来苔井搭把手吗？"
		if g.story.get("porcelain",{}).has("channel"):
			line="沈砚画的那两道青线，我在苔井也见过。"+("沿着水迹就能找到陶罐。" if int(g.story.porcelain.channel)==0 else "就在那只旧陶罐上。")+"\n小鸭卡在罐里了，一叫就招来盐团。你能来搭把手吗？"
		WALK.panel(b,TANG,"回声石窟   /   苔井",line,"青瓷坡往东，白鹭林往西，都能下去。")
		b.button("标出较近的洞口",827,655,332,68,mark.bind(b,"H"))
	else:
		var j=int(g.story.mine.duck.choice)
		var line="你那两声铃，我在洞底数了三下。仔细听，最后一下是木头拍在水上的声音。" if j==0 else "鸭子都跑远了，那碟水还在颤。我贴着石壁听了会儿，是木头一下下拍在水上。"
		WALK.panel(b,TANG,"苔井   /   回声的来处",line,"那条水道，原来一直通到外闸。")
		b.button("收下唐杏的笔记",824,655,336,68,b.choose.bind(j))

static func model(b,side):
	if is_instance_valid(b.active) or b.state.m!=8 or not has_plate(b.game) or not b.state.sites.has("G"):return
	b.wipe()
	b.game.journal.hide()
	var v=load("res://glaze_run.gd").new()
	b.active=v
	b.root.add_child(v)
	v.start(b,side)

static func receipt(b,m,msg):
	b.wipe()
	var g=b.game
	if m==8:
		if g.story.porcelain.has("channel"):
			msg=["内闸开了五分钟，盐水才到窑墙。山脚的沟真能通水吗？","船走四分钟后才开内闸，再过五分钟，盐水到了窑墙。"][int(g.story.porcelain.channel)]+"\n唐杏捎话来，苔井的陶罐上也有两道青线。"
		WALK.panel(b,SHEN,"青瓷坡   /   两本账",msg)
		b.button("读唐杏的信",358,655,353,68,b.open_page.bind(0),false)
		b.button("标出矿洞入口",729,655,431,68,mark.bind(b,"H"))
	else:
		var route="它连铜铃响几下都学会了。" if int(g.story.mine.duck.choice)==0 else "我给它留了那只水碟。"
		var line="旧闸的事我写信问赵伯了。"+route+"\n带回来的石头和铜矿，正好能接上田边那道水槽。"
		if int(g.story.get("canal",{}).get("level",0))>0:line="我把水道的位置画给赵伯了。"+route+"\n它好像很喜欢你家水槽的声音。"
		WALK.panel(b,TANG,"回声石窟   /   顺着水声",line)
		b.button("读赵伯的回信",358,655,353,68,b.open_page.bind(0),false)
		b.button("标出田边水口",729,655,431,68,mark.bind(b,"water"))

static func site(b,note=""):
	var g=b.game
	var has=has_plate(g)
	var is_old=g.story.sites.has("G")
	var main=g.story.m==8
	var today=int(g.story.sites.get("G",-1))==g.day
	var plate=g.story.m>=8 and not has
	var line="先看看釉里画的芦叶怎么长，再动手。碎片可以转，别把那点白印磨掉了。\n拼好后，跟我到窑墙边看一眼。"
	if not plate:
		line="今天有人送来一只裂了的盘。合缝后记得顺着花纹再看一眼。\n剩下的陶泥你带走，修田边的水槽用得上。"
		if today:line="窗台上那只盘子还在晾着。明天来吧，破了边的碗总有人送来。"
		if main:line="我总嫌妈把碗碟堆在窗台上。她说屋里潮，搁这儿干得快。\n现在我倒想谢谢她了。"
	WALK.panel(b,SHEN,"青瓷坡   /   修瓷台",line,note)
	if plate:b.button("补记旧盘" if is_old else "接过四块旧瓷",824,655,336,68,start.bind(b,"plate"))
	elif main:b.button("翻开窑簿",824,655,336,68,b.open_page.bind(0))
	elif not today:b.button("帮忙修瓷",824,655,336,68,start.bind(b,"practice"))
	else:b.button("收好",824,655,336,68,b.close)

static func can(g,mode):
	if mode=="review":return has_plate(g)
	if not g.bay.at_site("G"):return false
	if mode=="plate":return not has_plate(g) and g.story.m>=8
	return mode=="practice" and int(g.story.sites.get("G",-1))<g.day and (has_plate(g) or g.story.m<8)

static func start(b,mode):
	if is_instance_valid(b.active) or not can(b.game,mode):return
	b.wipe()
	b.game.journal.hide()
	var v=load("res://porcelain.gd").new()
	v.game=b.game
	v.review=mode=="review"
	v.practice=mode=="practice"
	b.active=v
	v.finished.connect(result.bind(b,v,mode,b.game.day),CONNECT_ONE_SHOT|CONNECT_DEFERRED)
	b.root.add_child(v)

static func result(r,b,v,mode,day):
	if not is_instance_valid(v) or v!=b.active:return
	b.active=null
	v.hide()
	v.set_process_input(false)
	if mode=="review" and r.get("replay",false) and b.state.m>8:
		b.wipe()
		var board=load("res://glaze_run.gd").new()
		b.active=board
		b.root.add_child(board)
		board.start(b,0,true)
	elif mode=="review":b.open_page(7)
	elif r.is_empty():b.close()
	else:save(b,r,mode,day)

static func save(b,r,mode,day):
	var g=b.game
	if day!=g.day or not can(g,mode) or r.is_empty():
		b.close()
		return
	var old=g.market_snapshot()
	var first=not g.story.sites.has("G")
	var grant=first or mode=="practice"
	var line="旧盘已补进手账。"
	if mode=="plate":g.story.porcelain={"plate":r}
	if grant:
		var n=3 if int(r.get("quality",1))==3 else 2
		g.change_item("clay",n)
		g.story.sites.G=day
		if first:g.story.stamps+=1
		line="陶泥 × %d"%n+("    邮票 × 1" if first else "")
	if not g.save_game():
		g.market_restore(old)
		b.wipe()
		WALK.panel(b,SHEN,"暂时存不下","手账还没写好，陶泥和邮票都没动。","收起会放弃本次修瓷。")
		b.button("重新保存",824,655,336,68,save.bind(b,r,mode,day))
		return
	g.sounds.play("ding")
	b.wipe()
	site(b,line)

const DUCK=preload("res://duck_round.gd")

static func at_spout(g):
	return g.bay and g.bay.at_point(SPOUT)

static func water(b):
	if is_instance_valid(b.active):return
	if not at_spout(b.game):
		mark(b,"water")
		return
	b.wipe()
	b.game.journal.hide()
	var v=load("res://drip.gd").new()
	v.game=b.game
	b.active=v
	v.finished.connect(valves.bind(b,v,b.game.day),CONNECT_ONE_SHOT|CONNECT_DEFERRED)
	b.root.add_child(v)

const CASK=preload("res://rain_cask.gd")

static func valves(r,b,v,day):
	if not is_instance_valid(v) or v!=b.active:return
	b.active=null
	b.close()
	if r.is_empty():return
	var g=b.game
	if r.has("barrel"):
		if not at_spout(g) or g.day!=day:return
		var wet=CASK.commit(g,r.barrel)
		if wet<0:
			g.say("没能保存。材料和桶里的水还在，请重试。")
			return
		b.wipe()
		g.journal.hide()
		b.root.get_child(0).hide()
		b.active=load("res://first_water.gd").new()
		b.active.game=g
		b.active.cask_row=r.barrel
		b.active.amount=wet
		g.say("浇了 %d 格，雨桶空了。"%wet if wet else "雨桶接满了。再点田边水口，选一行补水。")
		b.root.add_child(b.active)
		return
	var first=not g.story.has("canal")
	var n=install(g,r,day)
	if n<0:
		g.say("没有接上，材料和水阀都还在。请到水口再试。")
		return
	if (first or r.get("auto",false)) and not g.story.canal.rows.is_empty():
		b.wipe()
		g.journal.hide()
		b.root.get_child(0).hide()
		b.active=load("res://first_water.gd").new()
		b.active.game=g
		b.root.add_child(b.active)
	else:g.sounds.play("water")
	if g.story.canal.get("auto",false):
		g.say("小鸭浇了 %d 格，明早再巡田。"%n if n else "小鸭明早会再来巡田。")
		return
	g.say(("水槽已关好" if g.story.canal.rows.is_empty() else ("引水浇了 %d 格，明早也会通水"%n if n else "水阀已开，明早会浇这一带的幼苗")))

# A valve setting, construction materials and watered tiles are one transaction.
static func install(g,r,day):
	if g.day!=day or not at_spout(g) or not r.get("rows") is Array:return -1
	var prev=int(g.story.get("canal",{}).get("level",0))
	var level=int(r.get("level",prev))
	if level<1 or level>3 or level<prev or level>prev+1 or r.rows.size()>level:return -1
	var smart=r.get("auto",false)
	if not smart is bool or (smart and not DUCK.available(g)):return -1
	if level>prev and r.rows.is_empty() and not smart:return -1
	var rows=[]
	for i in r.rows:
		if typeof(i) not in [TYPE_INT,TYPE_FLOAT] or int(i)!=i or i<0 or i>=5 or int(i) in rows:return -1
		rows.append(int(i))
	if smart and rows!=DUCK.today(g,level):return -1
	var cost=load("res://drip.gd").cost(level) if level>prev else {}
	for id in cost:
		if g.stock(id)<cost[id]:return -1
	var before=g.market_snapshot()
	var fields=g.field.duplicate(true)
	for id in cost:g.change_item(id,-cost[id])
	var old=g.story.get("canal",{})
	var fixed=old.get("fixed",old.get("rows",[])) if smart else rows
	g.story.canal={"level":level,"rows":rows,"auto":smart,"ages":DUCK.ages(g),"fixed":fixed}
	var n=irrigate(g,false)
	if not g.save_game():
		g.market_restore(before)
		g.field=fields
		return -1
	g.redraw()
	g.update_tip()
	g.channels.refresh()
	return n

static func irrigate(g,morning=true):
	if morning:CASK.refill(g)
	var farm=g.story.get("canal",{})
	var count=0
	if int(farm.get("level",0))<=0:return 0
	if farm.get("auto",false) and morning:
		farm.rows=DUCK.pick(DUCK.demand(g),farm.level,DUCK.ages(g))
	farm.ages=DUCK.after(g,farm.rows,morning)
	farm.day=g.day
	for row in farm.rows:
		for j in 7:
			var f=g.field.get(str(int(row)*7+j),[])
			if f.is_empty() or f[0]<0 or f[1]:continue
			if f[0]>=g.CROP[f[2] if f.size()>2 else "seed"][2]:continue
			f[1]=true
			count+=1
	if count:g.story.wet=true
	farm.flow=count
	return count
