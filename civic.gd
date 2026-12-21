extends RefCounted
const KITCHEN=preload("res://hearth_table.gd")
const REG=preload("res://river_registry.gd")
const WALK=preload("res://first_walk.gd")
const STEPS=["drawer","bowls","graft","correction","lamps"]
const ZONE={"drawer":"B","correction":"B","mail":"B","board":"B","bowls":"G","graft":"D","lamps":"E"}
const TITLE={"drawer":"镇公所办事台","correction":"镇公所办事台","mail":"红邮筒","board":"公示栏","bowls":"五碗架","graft":"七号苗圃","lamps":"灯语架"}
const SCENE={"drawer":"return_drawer","bowls":"bowl_shelf","graft":"orchard_graft","correction":"return_drawer","lamps":"signal_lamps"}
const PEOPLE=[8,7,6,8,9]
const SIGNS=["烤炉街   /   空了三天的抽屉","青瓷坡   /   五只饭碗","下湾旧园   /   七号母枝","烤炉街   /   补写一行","钟岬   /   厨房的窗口"]
const HINT=["烤炉和杂货铺之间有扇绿檐小窗。","陶坊外面，窑火左边的木架。","旧园南边，两块苗床挨得很近。","再去绿檐小窗，把旧账放到灯下。","钟亭往左看。四只灯罩还缺光。"]
const ACT=["打开抽屉","接过五只碗","取出七号枝","核验更正信","挂起灯罩"]
const ACK=["听完吴芹的话","把五只碗摆好","把苗单带回去","收起回执","收下麦芽的旗语"]
const TASK=["吴芹把抽屉钥匙给你了","沈砚洗净了五只碗","七号枝还活着","镇公所亮起了台灯","厨房望得见钟楼"]

static func data(g):
	return g.story.get("register",{})
static func tree(g):
	var t=data(g).get("graft",{})
	if not t.is_empty() or g.story.m<=16 or g.story.choices.size()<=16:return t
	# Old choices already gave the neighbourhood a tree. Honour its
	# chosen position, with ripe fruit, until the first new harvest.
	return {"choice":int(g.story.choices[16]),"day":0,"due":1,"crops":0}
static func task(g):
	var m=int(g.story.m)
	if m==17 and data(g).has("correction") and data(g).has("route"):
		return "mail" if int(data(g).route)==0 else "board"
	return STEPS[m-14]
static func point(g,k):
	return g.bay._link(ZONE[k],{"correction":"drawer","mail":"story"}.get(k,k))
static func near(g,k):
	return g.bay.active==ZONE[k] and g.bay.at_point(point(g,k))
static func mark(b,k=""):
	var g=b.game
	if k=="":k=task(g)
	if is_instance_valid(b.root):b.close()
	return g.bay.mark_point(point(g,k))
static func ready(g):
	var m=int(g.story.m)
	if m==17:return data(g).has("posted")
	return data(g).has(STEPS[m-14])
static func reply(g,j):
	if not ready(g):return false
	if g.story.m==17:return j==int(data(g).posted.choice)
	if g.story.m==18:return j==0
	return j==int(data(g)[task(g)].choice)
static func prompt(g):
	var k=task(g)
	if ready(g):return ["手账里还有一张回执","读信"]
	if k in ["mail","board"]:return ["吴芹往"+TITLE[k]+"去了","查看" if near(g,k) else "指路"]
	if near(g,k):return [TITLE[k]+"就在这里","查看"]
	if k=="correction" and data(g).has(k):return ["更正信还没有寄出","读信"]
	return [TASK[g.story.m-14],"读信"]

static func letter(b,note=""):
	var g=b.game
	var m=int(g.story.m)
	var i=m-14
	var k=task(g)
	var who=PEOPLE[i]
	var reg=data(g)
	if ready(g):
		var j=int((reg.posted if m==17 else reg[k]).get("choice",0))
		var msg=["","我把名字全写在册子里了。展架靠窗，天一亮，街上的人都能看见。\n你看，这样摆合适吗？","我想起第一天你问我，这儿还能长出什么。\n现在许婆要我把这棵树也填到苗单里。","","我哥在厨房揉面，满手都是粉。刚才那四下，\n他把手搭在我肩头，一下也没数错。"][i]
		if m==14:
			msg=("五个手印，一个也没少。人都签过字，是我没把这页放回去。" if j==0 else "九号收到，十二号截止。我有三天时间，够走五趟渡口了。")+"\n我怕整镇的款都要重审。那三天，我把钥匙带回了家。"
		elif m==15:msg=REG.summary(REG.labels(reg.bowls))+"。我按你排好的样子钉在架子上。"+ "\n进名册那一栏，五家我都看着他们写上了。"
		elif m==16:msg=("风从篱笆那边钻过来，嫩枝没晃。" if j==0 else "枝头的影子落在浅水里，白鹭绕开了那一小块。")+"\n许婆要把第一张苗单送回镇上。她说这回得把工钱写上。"
		elif m==17:msg=("邮袋还有余地。叶舟说，早几年她母亲就盼着收到这一页。" if j==0 else "公示的纸刚贴好，来核账的人已经站了一排。")+"\n这次收件人写的是五户的船名。"
		if note=="" and m==15:note="补录五户。展示方式以后可在碗架查看。"
		WALK.panel(b,who,SIGNS[i],msg,note)
		b.button(ACK[i],823,655,337,68,b.choose.bind(j))
		return
	if m==17 and reg.has("correction"):
		if not reg.has("route"):
			WALK.panel(b,8,SIGNS[i],"更正信我自己送。公示的那张，印泥还没干。\n你陪我走到邮筒，还是去公告栏等我？")
			b.button("陪她去寄信",357,655,375,68,route.bind(b,0))
			b.button("在公示栏等她",750,655,410,68,route.bind(b,1),false)
		elif not near(g,k):
			WALK.panel(b,8,SIGNS[i],"别落下盖印的这一张。我在"+TITLE[k]+"那边等你。")
			b.button("标出"+TITLE[k],823,655,337,68,mark.bind(b,k))
		else:
			var line="以前，信封上只有一行「下湾果园」。叶舟把那一行划去了。\n把信投进邮筒吧。等这一声响，我就能把钥匙还给你。"
			if k=="board":line="这张是叶舟送回的邮戳底联。把它贴上去吧。\n有谁认不清上头的字，我就在旁边念给他听。"
			WALK.panel(b,8,"烤炉街   /   "+TITLE[k],line,note)
			b.button("投进红邮筒" if k=="mail" else "贴上邮戳底联",823,655,337,68,post.bind(b,k))
		return
	var line=b.line(b.D.LINES[m][0])
	var there=near(g,k)
	if there and m==14:line="右边第二个抽屉有点涩。拉到底，底板会翘起来。\n每张回执上都按过手印，我记得很清楚。"
	if there and m==17:line="旧表只写了内闸开启，没写海水进田是什么时候。\n把两页对着光看。有一句话，我得亲手改。"
	if there and m==18:line="我把灯罩转向厨房了。等天暗下来，你看着远处的屋顶。\n山坡、浪口、空地和路口，都得看得清。"
	WALK.panel(b,who,SIGNS[i],line,note if there else HINT[i])
	if there:b.button(ACT[i],823,655,337,68,start.bind(b,k))
	else:b.button("标出"+TITLE[k],823,655,337,68,mark.bind(b,k))

static func receipt(b,m,msg):
	b.wipe()
	var g=b.game
	var i=m-14
	var line=msg
	if m==15:
		line="五家的名字都进了名册。展架上，"+REG.summary(REG.labels(data(g).bowls))+"。\n沈砚把最后一枚钉子敲平。第一批补苗也该选地方了。"
	if m==16:
		var t=tree(g)
		line="第 %d 日来老树南边找我。果子熟了可以摘走，也能留给白鹭。\n吴芹说镇公所的台灯今晚不关。"%int(t.due)
	WALK.panel(b,PEOPLE[i],SIGNS[i],line)
	b.button(["读沈砚的信","读林岫的信","读吴芹的信","读麦芽的信","读程汐的信"][i],357,655,360,68,b.open_page.bind(0),false)
	if m==18:b.button("标出七号树",735,655,425,68,mark.bind(b,"graft"))
	else:b.button("标出"+TITLE[STEPS[i+1]],735,655,425,68,mark.bind(b,STEPS[i+1]))

static func route(b,j):
	var g=b.game
	if g.story.m!=17 or not data(g).has("correction") or data(g).has("route"):return
	var old=g.market_snapshot()
	g.story.register.route=j
	if not g.save_game():
		g.market_restore(old)
		b.close()
		g.say("这封信还在手上，等你再决定。")
		return
	mark(b)
static func post(b,k):
	var g=b.game
	if g.story.m!=17 or task(g)!=k or k not in ["mail","board"] or not near(g,k) or data(g).has("posted"):return
	var old=g.market_snapshot()
	g.story.register.posted={"day":g.day,"choice":int(data(g).route)}
	if not g.save_game():
		g.market_restore(old)
		b.wipe()
		letter(b,"这张还没寄出。再试一次吧。")
		return
	g.sounds.play("ding")
	b.open_page(0)

static func link(b,k):
	var g=b.game
	if not near(g,k) or is_instance_valid(b.active):return
	if g.story.m in range(14,19) and (task(g)==k or k=="drawer" and task(g)=="correction"):
		b.open_page(0)
		return
	b.wipe()
	var old=data(g)
	if k=="graft" and not tree(g).is_empty():garden(b);return
	if k=="lamps" and g.story.m>=19:signal_page(b);return
	if k=="board" and g.story.m>=18:record(b);return
	if k=="drawer" and old.has("drawer"):
		WALK.panel(b,8,SIGNS[0],"我把原来锁在抽屉里的东西都编了号。想看哪一页？")
		b.button("五张旧退单",357,655,365,68,start.bind(b,"drawer","review"))
		if old.has("correction"):b.button("更正底稿",742,655,418,68,start.bind(b,"correction","review"),false)
		return
	if k=="bowls" and old.has("bowls"):
		start(b,k,"review")
		return
	var hint={"drawer":[8,"这扇窗下午也开。有一页旧账还没送来，等我把图拿回来再翻。"],"board":[8,"下湾的苗单会贴在这儿。风有点大，我多带两枚图钉。"],"bowls":[7,"这排碗要留到公示那天。等釉冷透了，就能把船记印到碗底。"],"graft":[6,"靠篱笆的背风，靠水的湿润。我想等七号树长出新枝再动手。"],"lamps":[9,"我在量从钟楼到厨房有多远。到时候想请你站在这里，替我看看。"]}[k]
	if k=="bowls" and g.story.m>15:hint=[7,"还留着你上次选好的五只碗。展板上的船纹已经干透了。"]
	WALK.panel(b,hint[0],TITLE[k],hint[1])
	b.button("收好",823,655,337,68,b.close)

static func allowed(g,k,mode):
	if mode=="review":return k in ["drawer","correction","bowls"] and data(g).has(k)
	if not near(g,k):return false
	if mode=="visit":
		if k=="lamps":return g.story.m>=19 and int(data(g).get("lit_day",-1))<g.day
		if k=="graft":
			var t=tree(g)
			return g.story.m>=17 and not t.is_empty() and g.day>=int(t.get("birds",t.due))
		return false
	return g.story.m==14+STEPS.find(k) and not data(g).has(k)

static func start(b,k,mode="main",guide_boat=false):
	var g=b.game
	if is_instance_valid(b.active) or not allowed(g,k,mode):return
	b.wipe()
	g.journal.hide()
	if k=="graft":b.root.get_child(0).hide()
	var v=load("res://"+SCENE[k]+".gd").new()
	b.active=v
	v.game=g
	if k=="graft":v.visit=mode=="visit"
	elif k=="lamps":
		v.practice=mode=="visit"
		v.guide_boat=v.practice and guide_boat
	else:
		v.review=mode=="review"
		if k=="correction":v.amend=true
	v.finished.connect(finish.bind(b,v,k,mode,g.day),CONNECT_ONE_SHOT|CONNECT_DEFERRED)
	b.root.add_child(v)

static func finish(r,b,v,k,mode,day):
	if not is_instance_valid(v) or b.active!=v:return
	b.active=null
	v.hide()
	v.set_process_input(false)
	if mode=="review":b.open_page(7)
	elif r.is_empty():b.close()
	else:commit(b,k,mode,day,r)

static func next_date(day,j):
	if j==0:return day+2
	# Day 4 in every five is rainy. Only the first two nights count.
	return day+(2 if (day+1)%5==4 or (day+2)%5==4 else 3)

static func commit(b,k,mode,day,r):
	var g=b.game
	if day!=g.day or mode=="review" or not allowed(g,k,mode) or r.is_empty():b.close();return
	var old=g.market_snapshot()
	var d=data(g)
	var note=""
	if mode=="main":
		if k=="graft":
			r.due=next_date(day,int(r.choice))
			r.crops=0
		if k=="lamps":d.lit_day=g.day
		if k=="bowls":
			r.labels=REG.labels(r)
			r.choice=0 if r.labels else 1
		d[k]=r
		var key=str(int(g.story.m))
		if g.story.m in [14,17,18] and key not in g.story.awards:g.story.awards.append(key)
	elif k=="lamps":
		d.lit_day=g.day
		var n=2 if int(r.quality)>=3 else 1
		if r.get("guided",false):
			n+=1
			d.landing={"day":day,"first":int(r.first)}
		g.change_item("fiber",n)
		note="灯芯草 × "+str(n)
	elif k=="graft":
		var t=tree(g).duplicate(true)
		var j=int(t.choice)
		if r.action=="leave" and not t.has("birds"):
			if int(r.count)==1+j and int(r.get("last_fruit",-1)) in range(2+j):
				t.last_fruit=int(r.last_fruit)
				g.change_item("orange",1+j)
				note="橘子 × %d 已入袋，最后一颗留给白鹭。"%(1+j)
			elif int(r.count)==0:
				note="明天再来，看看白鹭留下了什么。"
			else:b.close();return
			t.birds=day+1
		elif (r.action=="take" and int(r.count)==2+j and not t.has("birds")) or (r.action=="gift" and t.has("birds")):
			if r.action=="gift":
				var shared=t.has("last_fruit")
				if not shared:g.change_item("orange",1)
				g.change_item("bsd" if j==0 else "tsd",1 if shared else 2)
				note=("" if shared else "橘子 × 1    ")+("草莓种" if j==0 else "番茄种")+(" × 1" if shared else " × 2")
				t.erase("last_fruit")
				t.erase("birds")
			else:
				g.change_item("orange",2+j)
				note="橘子 × "+str(2+j)
			t.crops=int(t.crops)+1
			t.day=day
			t.due=next_date(day,j)
		else:b.close();return
		d.graft=t
	g.story.register=d
	if not g.save_game():
		g.market_restore(old)
		b.wipe()
		WALK.panel(b,PEOPLE[STEPS.find(k)],"墨水还没干","手账没能写完，物品和记录都在原处。可以按刚才的结果再存一次。","收起会放弃这次操作。")
		b.button("重新保存",823,655,337,68,commit.bind(b,k,mode,day,r))
		return
	g.sounds.play("ding")
	if k=="drawer":g.say("五张回执已经归档。")
	if k=="bowls":g.say("铭牌已钉好。"+REG.summary(d.bowls.labels)+"。")
	if g.bay.parts.has(ZONE[k]):g.bay.parts[ZONE[k]].deeds.update(g.bay.parts[ZONE[k]])
	b.wipe()
	if mode=="main":letter(b)
	elif k=="lamps":signal_page(b,note)
	else:garden(b,note)

static func garden(b,note=""):
	var g=b.game
	var t=tree(g)
	var birds=t.has("birds")
	var left=int(t.get("birds",t.due))-g.day
	var side=["背风坡","水边高畦"][int(t.choice)]
	var line="枝牌还在。上次接的小枝已经有了新叶。第 %d 日回来看看。"%int(t.due)
	if left<=0:line="橘子熟了。你可以都摘下来，也可以给白鹭留一晚。\n想带些回家，也可以只留最后一颗给它。"
	if birds:line="白鹭吃饱了，草叶里还有两粒种子。要去看看吗？" if left<=0 else "今天先别靠近。给它一晚，明天再来。"
	if birds and t.has("last_fruit"):
		line="白鹭飞起来时，脚边滚出一粒种子。" if left<=0 else "树上还挂着最后一颗橘子。明早来看看白鹭吧。"
	WALK.panel(b,6,"下湾旧园   /   "+side,line,note if note!="" else "已经收过 %d 篮。"%int(t.crops))
	if left<=0:b.button("看白鹭" if birds else "到树下去",823,655,337,68,start.bind(b,"graft","visit"))
	else:b.button("收好",823,655,337,68,b.close)

	var pinned=KITCHEN.pin(g)
	var n=g.sellable("orange")
	b.blank(79,382,1122,79,Color("153f35f5"),27)
	var text="橘子酱   /   背包 %d 颗   ·   "%n+("还差 %d 颗"%(3-n) if n<3 else "够熬 %d 罐"%int(n/3))
	b.label(text,115,392,617,58,23,Color("ffedc8"))
	if pinned in [-1,1]:
		var action="预留熬酱用的橘子" if pinned==-1 else "已留 %d 颗   ·   取消预留"%KITCHEN.reserved(g,"orange")
		b.button(action,785,391,376,60,_reserve.bind(b,pinned),pinned==-1,22)
	else:b.label("正在备料 · "+KITCHEN.RECIPES[pinned][1],742,392,421,58,22,Color("ffcf78"),true)

static func _reserve(b,pinned):
	var g=b.game
	if KITCHEN.pin(g)!=pinned or not near(g,"graft"):return
	var ok=KITCHEN.set_pin(g,1 if pinned==-1 else -1)
	b.wipe()
	var msg="已记入厨房，批量出售会留足三颗。" if pinned==-1 else "已取消预留。橘子还在背包里。"
	garden(b,msg if ok else "没能保存，请再试一次。")

static func signal_page(b,note=""):
	var today=int(data(b.game).get("lit_day",-1))>=b.game.day
	var line="今天的灯都试过了。你往烤炉街看，厨房的窗还亮着。" if today else "我只够再去一趟。你挑一件，余下的灯芯草归你。\n看我在窗口打的旗语，照次序点亮岸边的灯，他们就知道往哪儿走。"
	var basket=preload("res://night_basket.gd")
	var g=b.game
	var pending=basket.ready(g) and basket.dish(g)<0
	if pending:line="船到双潮闸了。江渡还在系缆绳，帮我去摆个夜宵吧。\n有面包、鱼汤就捎一份。空手也行，船上有热茶。"
	elif basket.dish(g)>=0:line="看见栈桥上的小桌了。灯不用收，我再替他们照一会儿。"
	WALK.panel(b,9,"钟岬   /   试灯",line,note)
	if pending:b.button("标出夜班栈桥",823,655,337,68,b.COUNCIL.mark.bind(b,1))
	elif today:b.button("收好",823,655,337,68,b.close)
	else:
		b.button("帮忙试灯   ·   1～2 束",357,655,366,68,start.bind(b,"lamps","visit"),false)
		b.button("替晚船引路   ·   2～3 束",743,655,417,68,start.bind(b,"lamps","visit",true))

static func record(b):
	var g=b.game
	b.wipe()
	b.sheet()
	b.label("下湾补苗公示     /     存根",126,97,713,65,32,b.TEAL)
	b.label("五户已入册。补苗款单独列支，明年可用工日仍是 100。",126,175,1019,56,23,b.INK)
	var mask=REG.labels(data(g).get("bowls",{}),g.story.choices[15])
	for j in 5:
		var x=126+j*208
		var signed=(mask & (1<<j))!=0
		var label=REG.NAMES[j] if signed else REG.SHIPS[j]+"号"
		var tint=Color(preload("res://return_drawer_art.gd").TINT[j])
		var tile=b.blank(x,241,193,210,Color("f4e3bd"),18)
		tile.draw.connect(_crest.bind(tile,j,tint))
		b.label(REG.STOPS[j]+"   /   "+("署名" if signed else "船纹"),x,342,193,38,19,tint,true)
		b.button(label,x+10,384,173,59,b.TIDES.inbox.bind(b,j),true,23)
	var t=tree(g)
	var desc=["背风坡","水边高畦"][int(t.choice)]
	if t.has("birds"):desc+="    /    "+("白鹭来过了" if g.day>=int(t.birds) else "给白鹭留了一晚")
	elif g.day>=int(t.due):desc+="    /    七号树的橘子熟了"
	else:desc+="    /    第 %d 日收橘子"%int(t.due)
	b.label("七号树      "+desc,129,463,956,65,24)
	b.label("点一户翻看回邮。五只碗还在窑边，铭牌照当时商定的样子摆着。",129,527,973,45,20,b.HINT)
	b.button("标出七号树",129,600,299,77,mark.bind(b,"graft"))
	b.button("标出五碗架",450,600,299,77,mark.bind(b,"bowls"),false)
	if g.story.m>18:b.button("标出灯语架",772,600,319,77,mark.bind(b,"lamps"),false)


static func _crest(tile,i,col):
	var a=preload("res://boat_stub_art.gd").new()
	a.c=tile
	tile.draw_set_transform(Vector2(96,55))
	a.dot(0,0,43,"fff1ce")
	for side in [true,false]:a.seal(i,.55,side,col)
	tile.draw_set_transform(Vector2.ZERO)
	a.c=null
