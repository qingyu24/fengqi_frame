extends RefCounted
const NIGHT=preload("res://night_basket.gd")
const R=preload("res://council_rules.gd")
const WALK=preload("res://first_walk.gd")
const KEYS=["council","watch","chime","post","desk"]
const ZONE=["D","I","E","B","A"]
const POINT=["council","watch","chime","story","door"]
const TITLE=["旧园沙盘","夜班栈桥","钟亭长绳","红邮筒","农舍"]
const LABEL=["下湾旧园    /    缺一双手","双潮闸    /    最后那班船","钟岬    /    第三声","烤炉街    /    明年的信","农舍    /    退回的信"]
const PEOPLE=[11,4,10,0,2]
const ACT=["摆开沙盘","我来摇铃","我来敲钟","摊开三份草案","进屋"]
const WORK_ZONE=["D","I","B"]
const WEST=["公地果棚","公地潮池","公地长桌"]
const HINT=["从七号树沿篱笆向西走，找绿色桌布。","闸口往南，靠水的三盏矮灯。","钟亭的右边，长绳垂到了檐下。","面包房东边，那只红色邮筒。","进农舍，穿过客厅，在卧室书桌拆信。"]
static func person(i,b):
	return PEOPLE[i]
static func point(g,i):
	return g.bay.doors[0] if i==4 else g.bay._link(ZONE[i],POINT[i])
static func near(g,i):
	return g.bay.active==ZONE[i] and g.bay.at_point(point(g,i))
static func desk(b):
	return b.layer==83 and is_instance_valid(b.active) and b.active.get("room_id")=="home" and b.active.get("bedroom")==true and b.active.get("panel_active")==true
static func mark(b,i=-1):
	var g=b.game
	if i<0:i=g.story.m-19
	if i not in range(5):return false
	if is_instance_valid(b.root):b.close()
	return g.bay.mark_point(point(g,i))
static func prompt(g):
	var i=g.story.m-19
	if i==4:return ["卧室书桌有一封信","读信"]
	if near(g,i):return [TITLE[i]+"就在身旁","查看"]
	if i==0 and R.book(g).has("draft"):return ["程汐收好了你的草案","读信"]
	return [["旧园还缺一双手","末班船要靠岸了","五户在等第三声钟","叶舟把笔留在邮筒上"][i],"读信"]
static func letter(b,err=""):
	var g=b.game
	var i=int(g.story.m)-19
	if i not in range(5):return
	var there=near(g,i)
	var msg=b.line(b.D.LINES[g.story.m][0])
	var note=HINT[i]
	if i==4:
		if g.story.sleep_until>g.day:
			msg="今晚的邮袋刚收走。再早的船，也得明天才把信送回来。"
			note="回到卧室，睡一晚。"
		elif desk(b):
			b.root.get_child(0).hide()
			g.journal.hide()
			var letter_ui=load("res://last_letter.gd").new()
			letter_ui.book=b
			b.root.add_child(letter_ui)
			return
		else:msg="我替你把信搁在书桌上了。信封上只有一行字，好像是你的笔迹。\n茶壶还在炉边。你慢慢看，我去门前等你。"
	elif there:
		note=""
		match i:
			0:
				msg="昨天领最后一筐果子的人，收工时才跟我说，他连船票都没挣回来。\n给你一百个工日。把人手挪一挪，试试傍晚还剩几筐。"
				note="试摆不花金币。可以存下草案，改天再来。"
			1:
				msg="潮影又爬上木板了。咱俩总得有一个盯着灯。\n铃交给你，我去前面开路。要不咱们换换？"
			2:
				msg="那年我爸站在这儿，只等到两岸的回声。\n今天，我们等船上五家人都应过，再补上那一声。"
			3:
				msg="这是你在旧园摆过的三份草案。明年，一百个工日只能用一次。\n我把笔搁在这儿。寄出去前，哪一行都还能改。"
				note="三份都写进了「"+R.PLEDGE[R.pledge(g)]+"」的约定。"
	WALK.panel(b,person(i,b),LABEL[i],msg,err if err!="" else note)
	if there and i==1:NIGHT.strip(b)
	if i==4 or not there:
		b.button("标出"+TITLE[i],823,655,337,68,mark.bind(b,i))
	elif i in [1,2]:
		b.button(ACT[i],357,655,367,68,play.bind(b,i,0))
		b.button("我来照亮栈桥" if i==1 else "我举旗，陆笙敲",744,655,416,68,play.bind(b,i,1),false)
	else:b.button(ACT[i],823,655,337,68,play.bind(b,i,0))

static func link(b,k):
	var g=b.game
	if is_instance_valid(b.active):return
	if k=="commons":
		if work_near(g):b.weekly()
		return
	var i=KEYS.find(k)
	if i<0 or not near(g,i):return
	if g.story.m==i+19:b.open_page(0);return
	b.wipe()
	if g.story.m<i+19:
		if i==1 and NIGHT.ready(g):
			WALK.panel(b,4,LABEL[i],"船靠稳了。厨房的旗子还没收，估计在等我们开饭。" if NIGHT.dish(g)<0 else "多坐一会儿吧。这里听得见钟岬的风。")
			NIGHT.strip(b)
			b.button("回岸上",823,655,337,68,b.close)
			return
		var hint=["木盒里是三间小房子。等苗单办好，我再来摊开这张图。","末班船还没启程。等钟岬的信号灯亮了，咱们再来守夜。","我把长绳解下来了。等江渡从栈桥上捎来消息，再挂上它。"][i]
		WALK.panel(b,person(i,b),LABEL[i],hint)
		b.button("收好",823,655,337,68,b.close)
		return
	if i==0:
		var locked=g.story.m>=23
		WALK.panel(b,11,LABEL[0],"沙盘还摆在这里。信已经寄出，那天的安排我都留着。" if locked else "改动过的草案还在。最迟到寄信那天，都能再改一次。")
		b.button("重看沙盘" if locked else "继续试摆",801,655,359,68,play.bind(b,i,0,"review" if locked else "visit"))
	elif i==1:watch(b)
	elif i==2:
		WALK.panel(b,person(i,b),LABEL[i],"还记得五家回话的顺序吗？选「跟着敲」，从两声练起。\n也能自由弹奏，收好最新一段曲子。")
		b.button("去奏一曲",823,655,337,68,play.bind(b,i,0,"visit"))
static func watch(b,note=""):
	var g=b.game
	var free=int(R.book(g).get("patrol",-1))<g.day
	WALK.panel(b,4,"双潮闸    /    夜班栈桥","今天还少一个人。你拿铃，还是提灯？" if free else "这一趟已经有人接班了。回家路上小心脚底。",note)
	NIGHT.strip(b)
	if free:
		b.button("替他守夜",357,655,360,68,play.bind(b,1,0,"visit"))
		b.button("替他点灯",737,655,423,68,play.bind(b,1,1,"visit"),false)
	else:b.button("收好",823,655,337,68,b.close)
static func available(g,i,mode):
	if i<0 or i>=4 or not near(g,i) or g.story.sleep_until>g.day and mode=="main":return false
	if mode=="main":return g.story.m==19+i
	if mode=="review":return i==0 and g.story.m>=23
	if i==0:return g.story.m>=20 and g.story.m<23
	if i==1:return g.story.m>=21 and int(R.book(g).get("patrol",-1))<g.day
	return i==2 and g.story.m>=22
static func play(b,i,j,mode="main"):
	var g=b.game
	if is_instance_valid(b.active) or not available(g,i,mode):return
	var v=load("res://"+["council_table","pier_duty","third_chime","council_table"][i]+".gd").new()
	b.wipe()
	b.root.get_child(0).hide()
	g.journal.hide()
	v.game=g
	if i in [0,3]:
		v.mode=mode
		v.vote=i==3
	else:
		v.choice=j
		v.practice=mode=="visit"
	b.active=v
	v.finished.connect(finish.bind(b,v,i,j,mode,g.day),CONNECT_ONE_SHOT|CONNECT_DEFERRED)
	b.root.add_child(v)
static func finish(r,b,v,i,j,mode,day):
	if not is_instance_valid(v) or b.active!=v:return
	v.set_process_input(false)
	v.hide()
	b.active=null
	if mode=="review" or r.is_empty() or (i==2 and mode=="visit" and not r.get("changed",false)):b.close();return
	commit(b,i,j,mode,day,r)
static func commit(b,i,j,mode,day,r):
	var g=b.game
	if day!=g.day or mode=="review" or not available(g,i,mode) or r.is_empty() or is_instance_valid(b.active):b.close();return
	var old=g.market_snapshot()
	var d=R.book(g)
	var main=mode=="main"
	var note=""
	if i in [0,3]:
		if not r.has("rows") or r.rows.size()!=3 or r.plan not in range(3):return
		for a in r.rows:
			if not R.valid(a,false):return
		if not r.action in (["draft","pledge"] if i==0 else ["draft","posted"]):return
		if r.action!="draft" and (not main or not R.valid(r.rows[r.plan])):return
		if r.action=="pledge" and r.choice not in [0,1] or r.action=="posted" and r.choice!=r.plan:return
		d.draft={"day":day,"plan":r.plan,"rows":r.rows.duplicate(true)}
		if r.action=="draft":
			main=false
			note="草案收好了。下次接着摆。"
		else:
			j=int(r.choice)
			d[r.action]={"choice":j,"day":day,"days":r.rows[r.plan].duplicate()}
	elif int(r.get("choice",-1))!=j:return
	elif i==1:
		d.patrol=day
		if main:d.watch=r
		else:
			var n=2 if int(r.get("quality",0))>=3 else 1
			g.change_item("copper",n)
			note="江渡留下铜矿 × "+str(n)
	elif i==2:
		if main:d.chime=r
		else:
			if not r.get("changed",false) or r.notes.size() not in range(1,13) or r.notes.size()!=r.rhythm.size():b.close();return
			d.melody={"notes":r.notes.duplicate(),"rhythm":r.rhythm.duplicate(),"day":day}
			note="新曲收好了。五家的点名顺序还在。"

	g.story.commons=d
	if main:
		g.story.choices.append(j)
		g.story.m+=1
		if i==2:g.story.stamps+=2
		if i==3:g.story.sleep_until=g.day+1
	if not g.save_game():
		g.market_restore(old)
		b.wipe()
		WALK.panel(b,person(i,b),"纸上还没落墨","没能保存，进度和物品都留在原处。现在可以重试。","收起会放弃刚才的操作。")
		b.button("重新保存",823,655,337,68,commit.bind(b,i,j,mode,day,r))
		return
	g.sounds.play("ding")
	refresh(g)
	if not main:
		if i==1:b.wipe();watch(b,note)
		else:b.close();g.say(note)
		return
	var line=b.D.LINES[19+i][3+j] if i!=3 else "「"+R.NAMES[j]+"」的信封掉进邮袋。\n夜里还要绕过五间船屋。明早，去卧室书桌看信吧。"
	if i==0:line="「"+R.PLEDGE[j]+"」抄了三份，纸还没干。\n江渡刚来借走一盏风灯。他说栈桥上还有三盏黑灯。"
	if i==2:line="第三声钟第一次传到下湾。叶舟把最后三封信放进你手里。\n从浮灯船到旧园，一共十二个人。只差你的那封了。"
	b.wipe()
	WALK.panel(b,person(i,b),LABEL[i],line)
	b.button("先去忙别的",357,655,343,68,b.close,false)
	b.button("标出"+TITLE[i+1],718,655,442,68,mark.bind(b,i+1))
static func refresh(g):
	for t in g.bay.parts.values():t.public_works.sync(t)
static func work_point(g):
	if g.story.m<24:return {}
	var zone=WORK_ZONE[int(g.story.choices[22])]
	var t=g.bay.district(zone)
	t.public_works.sync(t)
	return g.bay._link(zone,"commons")
static func work_near(g):
	var p=work_point(g)
	return not p.is_empty() and g.bay.at_point(p)
static func mark_work(b):
	var g=b.game
	var p=work_point(g)
	if p.is_empty():return
	b.close()
	g.bay.mark_point(p)
static func after(b):
	refresh(b.game)
	b.wipe()
	var g=b.game
	var j=int(g.story.choices[22])
	var msg=("钥匙留给了朋友。明年的租约，写的还是你的名字。" if int(g.story.choices[23])==0 else "钥匙留在了邮局。信封背面写着，想回来，随时来取。")+"\n"+R.NAMES[j]+"今天开工。"+R.tally(j,R.complete(g))+"。"
	WALK.panel(b,2,"第十三封回信    /    明年见",msg,"出门后，手账的「读回信」可以标出公地。",false)
	b.button("留在卧室",823,655,337,68,b.close)

