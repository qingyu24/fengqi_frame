extends RefCounted
const WALK=preload("res://first_walk.gd")
const LOAD=preload("res://packet_service.gd")
const LABELS={"rain":"屋檐雨桶","well":"石砌水井","river":"东桥河水","tree":"老橘树"}
const BALANCE={"rain":"檐下存的是上一场雨。","well":"绳子上有一层硬壳。井边的石头也有。","river":"让泥沙沉一沉。别把这瓶水摇浑了。"}
const SAMPLES=["river","rain","well"]
const VIEWS={"pick":"water_ladle","pour":"salt_dishes","net":"net_mend","ticket":"boat_stub","dishes":"salt_dishes","stub":"boat_stub"}

static func data(g,k="D"):
	var d=g.story.get("orchard" if k=="D" else "ferry")
	return d if d is Dictionary else {}

static func source(g):
	var d=data(g)
	var first=d.get("trace","")
	if d.get("stopover",false) and need(g,"river"):return "river"
	if first in SAMPLES and need(g,first):return first
	for key in SAMPLES:
		if need(g,key):return key
	return "tree"

static func testing(g):
	var d=data(g)
	return not d.has("proof") and (d.get("asked",false) or g.story.m>=6 and not g.story.sites.has("D"))

static func need(g,key):
	return not data(g).get("samples",{}).has(key)

static func wants_river(g):
	return testing(g) and need(g,"river")

static func point(g,key):
	if key=="tree":return g.bay._link("D","site")
	if key=="river":
		var p=g.bay.PIER.point(3)
		p.title="东桥河水"
		p.target="sample:river"
		return p
	return g.bay._link("D","sample:"+key)

static func river(g):
	var info=g.bay.near_water()
	if info.is_empty() or info.spot!=0:return {}
	return info

static func near(g,key):
	if key=="river":return not river(g).is_empty()
	if key in ["rain","well"]:return g.bay.active=="D" and g.bay.at_point(point(g,key))
	if key in ["net","ticket","F"]:return g.bay.at_site("F")
	return g.bay.at_site("D")

static func mark(b):
	var g=b.game
	var key=source(g)
	if is_instance_valid(b.root):b.close()
	return g.bay.mark_point(point(g,key))

static func prompt(g):
	if g.story.m==7:
		if g.story.sites.has("F"):return ["江渡在等你的答复","读信"]
		if data(g,"F").has("mend"):return ["浮灯渡口，翻看旧票根","查看"]
		return ["江渡捎来一张缺角的纸","读信"]
	if g.story.sites.has("D"):return ["程汐记下了井边的盐痕","读信"]
	var key=source(g)
	if key=="river":
		if not river(g).is_empty():return ["这里能取一瓶河水","取水"]
		return ["程汐要一瓶河水","读信"]
	return [{"rain":"旧园屋檐下留着雨水","well":"旧园，还差一瓶井水","tree":"三瓶齐了，去树下晒水"}[key],"查看"]

static func letter(b):
	var g=b.game
	var s=g.story
	var m=s.m
	var k="D" if m==6 else "F"
	if s.sleep_until>g.day:
		WALK.panel(b,0,"还没到送信时辰","等到明早，第一班船过了再来吧。")
		b.button("标出农舍",820,655,341,68,b.back_home)
		return
	if not s.sites.has(k):
		if m==6:
			var key=source(g)
			if key!="tree" and near(g,key):start(b,key);return
			if g.bay.at_site(k):b.open_page(14);return
			var lead="信封上的白印，一捻就掉了吧？" if s.choices[5]==0 else "信封上深的是钟油。可那圈白的呢？"
			var dish="许婆那只缺口的青碗" if s.choices[2]==0 else "你上回借的刻度杯"
			var msg=lead+dish+"上也有。\n能带一瓶河水来旧园吗？东桥底下就有水。"
			if key!="river" or data(g).has("samples"):msg=following(g,key)
			WALK.panel(b,11,"旧园   /   "+summary(g),msg)
			b.button("透光看三封回信",357,655,430,68,b.read_bundle.bind(-1),false)
			b.button("标出"+LABELS[key],826,655,334,68,mark.bind(b))
		else:
			if g.bay.at_site(k):b.open_page(14);return
			var lead="程汐问我，那年最后一趟船几点开的。" if s.choices[6]==0 else "青瓷碗底下的小船，是我爸那条。"
			var msg=lead+"\n清船舱翻出他留下的旧网了。来帮我抻开这一头？"
			if data(g,"F").has("mend"):msg="那张票还在浮灯船上晾着。你来看看背面，像不像何满的字？"
			WALK.panel(b,4,"浮灯渡口   /   一张旧网",msg,"顺着旧园东边的河堤走。")
			b.button("标出浮灯船",826,655,334,68,b.story_mark)
		return
	var script=b.D.LINES[m]
	var msg=script[0]
	if m==6 and data(g).has("proof"):
		var sample=data(g).samples.river
		msg=sample.source+"那瓶没留下盐圈。偏偏是井水，白了一整圈。\n妈写的那张手令我看过。可水是什么时候进的园子？"
		var detail={"river":"叶舟的信纸沾过河水。你带来的那瓶，晒干了也没留下白圈。","well":"你照赵伯说的去摸了井绳。碟沿的白霜，跟绳上的一样。","rain":"许婆说得对，雨桶里的水晒干了，碟底还是清的。"}
		var began=data(g).get("began","")
		if began in detail:msg=detail[began]+"\n只有井水结了盐。妈签手令的时候，海水已经进园了吗？"
	if m==7 and data(g,k).has("stub"):
		var imprint=str(data(g,k).stub.get("first",""))
		msg=("「"+imprint+"」也领了一只饭团。五只饭团，五户人家。" if imprint!="" else "五个印，五户人。")+"\n油钱只够跑一趟。清早运鲜货，还是傍晚送饭？"
	WALK.panel(b,11 if m==6 else 4,"下湾旧园   /   母亲的笔迹" if m==6 else "浮灯渡口   /   复航",msg)
	b.button(script[1],357,655,380,68,b.choose.bind(0))
	b.button(script[2],750,655,410,68,b.choose.bind(1),false)

static func receipt(b,m,msg):
	b.wipe()
	var g=b.game
	if m==6:
		WALK.panel(b,11,"旧园井边   /   离岸时刻",msg,"浮灯渡口在旧园东边。")
		if g.story.sites.has("F"):b.button("看江渡的回信",824,655,336,68,b.open_page.bind(0))
		else:b.button("标出浮灯船",824,655,336,68,b.story_mark)
	else:
		refresh(g,"F")
		WALK.panel(b,4,"浮灯渡口   /   "+LOAD.name_of(g),msg)
		b.button("看看船单",357,655,348,68,LOAD.open.bind(b),false)
		b.button("读沈砚的信",729,655,431,68,b.open_page.bind(0))

static func summary(g):
	var line=[]
	for k in SAMPLES:line.append(("已取" if not need(g,k) else "待取")+{"rain":"雨水","river":"河水","well":"井水"}[k])
	return "    ·    ".join(line)

static func following(g,key):
	match key:
		"rain":return "屋檐下面放着一只箍了铁圈的桶。晴天也能接到上一场雨。\n取一点来，可别舀着底下的落叶。"
		"well":return "去老树东边那口井。井绳早就发硬了，慢慢放。"
		"tree":return "三瓶水都齐了。橘花下面有张晒台，趁风小去试试吧。"
	return "得找一瓶河水来比一比。东桥、白鹭溪、萤草河滩的水都行。\n海水咸，湖水又不常流动，咱们只用河里的。"

static func begin(b):
	var g=b.game
	if not near(g,"D"):return
	var old=g.market_snapshot()
	var d=data(g)
	d.asked=true
	g.story.orchard=d
	if not g.save_game():
		g.market_restore(old)
		b.close()
		return
	mark(b)

static func site(b,notice=""):
	var g=b.game
	var s=g.story
	var k=b.here
	if k not in ["D","F"] or not g.bay.at_site(k):b.close();return
	var d=data(g,k)
	var first=not s.sites.has(k)
	var today=int(s.sites.get(k,0))>=g.day
	var main=(s.m==6 if k=="D" else s.m==7) and not first
	b.wipe()
	b.page=14
	if k=="D":
		if first or testing(g):
			var key=source(g)
			var msg=following(g,key)
			if key=="tree":msg="三只白瓷碟。舀到同一条线，再把水晒干。\n我妈当年带我来查水，就是用的这三只碟。"
			WALK.panel(b,11,"下湾旧园   /   老橘树",msg,summary(g))
			if key=="tree":b.button("把水分到碟里",827,655,332,68,start.bind(b,"pour"))
			else:b.button("标出"+LABELS[key],827,655,332,68,begin.bind(b))
			return
		var msg="井边那层白土已经刮掉。许婆拿桶里的雨水浇了头一遍。\n她把别处摘来的橘子放在树下，叫你尝尝。"
		if not main:msg="篱边的试验畦还在。等明早再来，枝头就有新果子。" if today else "枝头青黄混在了一块。帮我摘三只金黄的，青的留着。\n摘完咱们给试验畦浇一遍雨水。"
		if notice!="" and not main:msg="果子装好了。咱俩用雨水洗过苗床，过两天看看新芽。"
		var extra=not d.has("proof") and not main
		WALK.panel(b,2,"下湾旧园   /   试验畦",msg,notice if notice else ("苗床照料  %d 次"%int(d.get("care",0)) if not extra else ""))
		if extra:b.button("补记三碟水",357,655,355,68,begin.bind(b),false)
		if main:b.button("看程汐的记录",826,655,334,68,b.open_page.bind(0))
		elif not today:b.button("到树下摘橘子",826,655,334,68,start.bind(b,"pick"))
		else:b.button("收好",826,655,334,68,b.close)
	else:
		var torn=first and d.has("mend")
		var msg="浮子下头磨破了两处，网眼比别处大一圈。\n你拉住这头。我把线绕上网梭。"
		if first and s.m==7:
			msg=("你问我爸最后一趟几点走？" if s.choices[6]==0 else "碗底的小船？那是我爸画的。")+"网下面压着他的旧账本。\n浮子底下破了两处。你拿网梭，我抻住这头。"
		if torn:msg="等下……浮子下面掉出来一张船票。是我爸的船。\n何满的出餐簿我还留着，把票翻过来对一对。"
		if today:msg="爸总说跑这趟船不划算。后来我才晓得，船上有人等他。\n他每晚数完饭团，才肯收跳板。" if main else "网结我挨个摸过了。没松动。明天还得用它打鱼。"
		var freight=s.choices.size()>7 and not first
		var extra=not first and not d.has("stub") and not main
		WALK.panel(b,4,"浮灯渡口   /   "+(LOAD.name_of(g) if freight else "船尾那张网"),msg,"" if freight or extra else notice)
		if freight:b.button("船单   ·   "+LOAD.short(g),356,655,361,68,LOAD.open.bind(b),true,20)
		if extra:
			if freight:b.button("补记船票",763,485,226,48,start.bind(b,"ticket"),false,19)
			else:b.button("补记船票",356,655,361,68,start.bind(b,"ticket"),false)
		if freight and not extra and notice!="":b.label(notice,762,492,286,42,19,b.RED)
		if main:b.button("听江渡说",829,655,330,68,b.open_page.bind(0))
		elif today:b.button("收起",829,655,330,68,b.close,false)
		else:b.button("翻看旧船票" if torn else "接过网梭",829,655,330,68,start.bind(b,"ticket" if torn else "net"),not freight)

static func can(g,key):
	var o=data(g)
	var f=data(g,"F")
	if key=="dishes":return o.has("proof")
	if key=="stub":return f.has("stub")
	if not near(g,key):return false
	if key in SAMPLES:return testing(g) and need(g,key)
	if key=="pour":return testing(g) and source(g)=="tree"
	if key=="net":return not f.has("mend") and int(g.story.sites.get("F",0))<g.day
	if key=="ticket":return not f.has("stub") and (f.has("mend") or g.story.sites.has("F"))
	if key=="pick":return g.story.sites.has("D") and int(g.story.sites.D)<g.day
	return false

static func start(b,key):
	if is_instance_valid(b.active):return
	var g=b.game
	if not can(g,key):
		if key in SAMPLES:
			if is_instance_valid(b.root):b.close()
			if not need(g,key):g.say("这一瓶已经收好。")
			elif g.bay.at_site("D"):site(b)
			else:g.say("先看看老橘树下程汐留下的信。")
		return
	if key in SAMPLES and g.bay.guiding():g.bay.unmark()
	b.wipe()
	b.game.journal.hide()
	b.root.get_child(0).hide()
	var view=load("res://"+VIEWS.get(key,"water_ladle")+".gd").new()
	b.active=view
	view.game=g
	if key in SAMPLES or key=="pick":
		view.kind=key
		view.spot=river(g) if key=="river" else {}
	if key in ["pour","dishes"]:
		view.cup=g.story.choices.size()>2 and g.story.choices[2]==1
	if key in ["dishes","stub"]:view.review=true
	view.finished.connect(complete.bind(b,view,key,g.day),CONNECT_DEFERRED|CONNECT_ONE_SHOT)
	b.root.add_child(view)

static func complete(r,b,view,key,day):
	if not is_instance_valid(view) or view!=b.active:return
	b.active=null
	view.hide()
	view.set_process_input(false)
	if key in ["dishes","stub"]:b.open_page(7)
	elif r.is_empty():b.close()
	else:commit(b,key,r,day)

static func refresh(g,k):
	if g.bay.parts.has(k):g.bay.parts[k].lowland.refresh(g.bay.parts[k])

static func commit(b,key,r,day):
	var g=b.game
	if g.day!=day or not can(g,key):
		b.close()
		g.say("这里已经变了，请回到原处再确认。")
		return
	var s=g.story
	var k="F" if key in ["ticket","net"] else "D"
	var first=not s.sites.has(k)
	var prev=g.market_snapshot()
	var d=data(g,k)
	var qty=0
	var note=""
	if key in SAMPLES:
		if not d.has("samples"):d.samples={}
		if not d.has("began") and d.get("trace","")==key:d.began=key
		if key=="river":d.erase("stopover")
		d.samples[key]=r
		d.asked=true
	elif key=="net" and first:
		d.mend=r
	elif not first and key in ["pour","ticket"]:
		d["proof" if key=="pour" else "stub"]=r
		d.erase("mend")
	else:
		if key=="pour":d.proof=r
		if key=="pick":
			d.picked=day
			d.care=int(d.get("care",0))+1
		if key=="ticket":
			d.stub=r
			d.net_score=d.mend.quality
			d.erase("mend")
		if key=="net":d.net_score=r.quality
		qty=2
		if key=="pick" or int(r.get("quality",1))==3 and (key!="ticket" or int(d.net_score)>=2):qty=3
		if first:s.stamps+=1
		g.change_item(b.SITES[k][6],qty)
		s.sites[k]=day
		note=b.item_name(b.SITES[k][6])+" × "+str(qty)+("　邮票 × 1" if first else "")
	s["orchard" if k=="D" else "ferry"]=d
	if not g.save_game():
		g.market_restore(prev)
		b.wipe()
		WALK.panel(b,11 if k=="D" else 4,"手账还没写好","这次没存上，东西和报酬都没变。\n先别走，再试一遍就能把这一页留下来。","现在收起会放弃这一次的结果。")
		b.button("重新保存",824,655,336,68,commit.bind(b,key,r,day))
		return
	g.sounds.play("ding")
	refresh(g,k)
	if key in SAMPLES:
		b.wipe()
		var next=source(g)
		var near_note=BALANCE[key]
		var msg=near_note+"\n"+{"well":"老树右手边的石井还没取。","rain":"去下湾旧园吧，屋檐下的桶里留着雨水。","river":"还缺一瓶河水，东桥底下有。","tree":"三瓶都齐了。老橘树下，瓷碟已经摆好。"}[next]
		WALK.panel(b,11,r.source+"   /   "+summary(g),msg)
		if s.m==6 and next!="tree":b.button("换条线索",357,655,420,68,b.read_bundle.bind(-1),false)
		b.button("标出"+LABELS[next],822,655,338,68,mark.bind(b))
	elif not first and key in ["pour","ticket"]:
		b.open_page(7)
	else:site(b,note)

static func journal(b):
	var g=b.game
	var options=[]
	if b.FORGE.data(g).has("first"):options.append(["翻看拓片",b.FORGE.start.bind(b,"review")])
	if data(g).has("proof"):options.append(["盐碟",start.bind(b,"dishes")])
	if data(g,"F").has("stub"):options.append(["船票",start.bind(b,"stub")])
	if g.story.choices.size()>7:options.append(["船单",LOAD.open.bind(b)])
	if b.FLOW.has_plate(g):options.append(["旧盘",b.FLOW.start.bind(b,"review")])
	if g.story.m>=10:
		var extra=b.TIDES.data(g)
		for k in ["model","photo"]:
			if extra.has(k):options.append(["拍门水槽" if k=="model" else "丰收旧照",b.TIDES.start.bind(b,k,0,true)])
		if g.story.m>11:options.append(["五户回邮",b.TIDES.inbox.bind(b)])
		var records=b.GARDEN.data(g)
		for key in ["drawer","bowls","correction"]:
			if records.has(key):options.append([{"drawer":"退件抽屉","bowls":"五只碗","correction":"更正存根"}[key],b.GARDEN.start.bind(b,key,"review")])
		if g.story.m>17:options.append(["公示名册",b.GARDEN.record.bind(b)])
		if not options.is_empty():
			var allow=g.story.m>11
			b.button("沿途旧物",130,487,152 if allow else 224,58,b.TIDES.archive.bind(b,options),false,19)
			if g.story.choices.size()>7:b.button("船单",290 if allow else 365,487,110 if allow else 188,58,LOAD.open.bind(b),false,19)
			if allow:b.button("五户回邮",407,487,149,58,b.TIDES.inbox.bind(b),false,19)
			return
	if options.size()>4:options[0][0]="拓片"
	if options.is_empty():
		b.label("操作后自动保存，另留一份备份。",139,494,414,42,18,b.HINT)
		return
	var w=435./options.size()
	for i in options.size():
		b.button(options[i][0],130+i*w,487,w-6,58,options[i][1],false,18)
