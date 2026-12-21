extends RefCounted
# Letters can be read anywhere. Physical actions stay attached to the two fixtures.
const NOTES=preload("res://first_walk.gd")
const TABLE=preload("res://hearth_table.gd")
const BELLS=preload("res://wind_chimes.gd")
const SCRIPTS={"compose":"wind_chimes","copy":"gate_rubbing","fire":"bake_shift","print":"gate_rubbing","listen":"wind_chimes","review":"gate_rubbing"}
const SITES={"compose":"E","copy":"B","fire":"B","share":"B","print":"B","listen":"E"}
const MARKS={
	"印章":"这枚章的右下角缺了一块。那是在闸口磕的。",
	"日期":"你指的这个时刻，我记得。怀表进了水，再没走过。",
	"铅笔记号":"你指的这两道，第一道轻，第二道把纸都划穿了。",
	"闸令":"这个「即」字，最后一笔拖到了木头上。"
}

static func data(g):
	var d=g.story.get("workshop")
	return d if d is Dictionary else {}

static func pending(g):
	return data(g).get("batch") is Dictionary and not g.story.sites.has("B")

static func recipe(g):
	var counts=TABLE.data(g).get("times")
	if counts is Dictionary:
		for i in [5,4,0]:
			if int(counts.get(str(i),0))>0:return i
	return -1

static func near(b,k):
	return b.here==k and b.game.bay.at_site(k)

static func letter(b):
	var g=b.game
	var m=g.story.m
	var k=b.D.MAIN[m][4]
	var who=1 if m==4 else 10
	var d=data(g)
	if g.story.sleep_until>g.day:
		NOTES.panel(b,who,"信纸还潮着","明天早上再拆吧。")
		b.button("标出农舍",820,655,341,68,b.back_home)
		return
	if not g.story.sites.has(k):
		if near(b,k):
			b.open_page(14)
			return
		if m==4:
			var hint="公共烤炉在面包房右手边。"
			var ask="林岫说你在找我。这条长凳是拿旧闸板拼的，今早松了颗钉子。\n我想把凳子翻过来。你能来搭把手吗？"
			if g.story.choices.size()>3:
				ask=("你说那个没写完的「湾」？那天我右手缠着布，左手刻的。" if int(g.story.choices[3])==0 else "闸底那道缺口我认得。木板换了三回，缺口一直留着。")+"\n炉边这条长凳用的就是旧闸板，来搭把手，翻过来瞧瞧。"
			if pending(g):
				ask="炉边已经有人接手了。咱们上回翻过来的那块板子还放在老地方，上面的字没动。"
				hint="上次那炉已经记下了，带张薄纸回来。"
			NOTES.panel(b,1,"烤炉街   /   长凳松了",ask,hint)
		else:
			var note="赵伯说听见两声。那晚我爸在钟亭，他的谱子也只有两笔。" if g.story.choices[4]==0 else "叶舟捎来一张拓片。那两道铅笔印，我爸的钟谱上也有。"
			NOTES.panel(b,10,"钟岬   /   一张旧谱",note+"\n来听一回吧。风大的时候，隔着河都能听见。","到钟岬，找钟楼外的亭子。")
		b.button("标出公共烤炉" if m==4 else "标出钟亭",820,655,341,68,b.story_mark)
		return
	var script=b.D.LINES[m]
	var msg=script[0]
	if m==4 and d.has("first"):
		msg=MARKS.get(d.first,"旧闸板上，油纸早就烂了。")+"\n「南闸即开」。吴芹盖的章。你打算先问谁？"
	if m==5:
		msg=("赵伯没听错。" if g.story.choices[4]==0 else "叶舟那份副本，只记了两声。")+"这三口钟，一口也没坏。\n那晚我爸一直站在这儿，天亮了，手还攥着绳子。"
	if m==5 and d.get("saw_dark",false):
		msg=("赵伯听见的两声，跟你在亭子里敲的一样。" if g.story.choices[4]==0 else "叶舟问我，怎么拓片上只有两笔。")+"\n我爸说，船灯一路在动。他等的是下湾岸上那一盏。"
	if m==4 and int(d.get("study",-1)) in [0,1,2]:
		msg=["沟边换了新尺，旧尺我钉在闸板上。水淹过第三道，命令才到。","铜钉是守钟人补的。他把船靠过来时，蓝漆蹭在了板上。","听见第二声，手冷得握不住笔。再用点力，纸就破了。"][int(d.study)]+"\n「南闸即开」。吴芹盖的章。你打算先问谁？"
	NOTES.panel(b,who,"烤炉街   /   凳板背面" if m==4 else "钟岬   /   风停以后",msg)
	b.button(script[1],357,655,378,68,b.choose.bind(0))
	b.button(script[2],750,655,410,68,b.choose.bind(1),false)

static func receipt(b,m,msg):
	b.wipe()
	if m==5:
		NOTES.panel(b,10,"钟岬   /   三封回信    ·    邮票 +5    ·    潮印邮局开放",msg)
		b.button("透光看三封回信",357,655,430,68,b.read_bundle.bind(-1))
		b.button("拆开程汐的信",824,655,334,68,b.open_page.bind(0),false)
		return
	var found=b.state.sites.has("B" if m==3 else "E")
	var hint="把拓片带到钟岬，找守钟人陆笙。"
	if found:
		hint="烤炉街的信有回音了。" if m==3 else "你听过的钟谱，陆笙也看过了。"
	elif m==3:
		hint="赵伯的长凳就在公共烤炉旁。"
	elif int(data(b.game).get("study",-1)) in [0,1,2]:
		hint=["记住第三道红线，去钟亭找陆笙。","蓝漆是谁家船上的？去钟亭问陆笙。","拿着两道笔痕，去钟亭听陆笙的谱子。"][int(data(b.game).study)]
	if m==3:
		if b.game.bay.parts.has("C"):b.game.bay.parts.C.sync_bank()
		hint="水尺前的分拣桌，许婆托你挑熟橘。" if b.state.choices[3]==0 else "水尺前的分拣桌，林岫托你挑灯芯草。"
	NOTES.panel(b,6 if m==3 else (1 if b.state.choices[4]==0 else 0),"白鹭林   /   林间回信" if m==3 else "烤炉街   /   两道记号",msg,hint)
	if found:b.button("看赵伯的回信" if m==3 else "看陆笙的回信",824,655,334,68,b.open_page.bind(0))
	else:b.button("标出公共烤炉" if m==3 else "标出钟亭",824,655,334,68,b.story_mark)

static func site(b,notice=""):
	var g=b.game
	var k=b.here
	if not near(b,k):
		b.close()
		return
	var d=data(g)
	var first=not g.story.sites.has(k)
	var today=int(g.story.sites.get(k,0))>=g.day
	var legacy=k=="B" and not first and not d.has("first")
	var main=g.story.m==(4 if k=="B" else 5) and not first and g.story.sleep_until<=g.day
	b.wipe()
	b.page=14
	if today:
		var txt="何满把出炉的面包一只只放上窗台。炉底的余温，还能烘干一双湿鞋。" if k=="B" else "风吹得绳结一下一下打在柱子上。远处的船，慢慢靠了岸。"
		if main:
			txt="凳腿绑好了，留给赵伯的那只面包也放回去了。\n他刚才托我带话，叫你看看那张纸。" if k=="B" else "听见了吧。三口都响了。\n我把旧谱挂在亭下，刚好有风。想听听那晚的事吗？"
		NOTES.panel(b,3 if k=="B" else 10,"公共烤炉   /   歇火" if k=="B" else "钟亭   /   余音",txt,notice if notice else ("今天的这份已经领过了。" if main or legacy else "今日已领过。再练一回不计报酬。"))
		if k=="E":score_button(b)
		b.button("再练一次",716 if main or legacy else 824,655,166 if main or legacy else 336,68,start.bind(b,"fire" if k=="B" else "listen"),not main)
		if legacy:b.button("补拓旧闸板",895,655,265,68,start.bind(b,"copy"))
		elif main:b.button("读赵伯的信" if k=="B" else "读陆笙的信",895,655,265,68,b.open_page.bind(0))
		return
	if k=="E":
		var lines="这三根绳连着三口钟。你站到风口，跟我试一段旧谱。\n先听，等绳子落回手心再敲。"
		if g.story.m==5:lines=("赵伯当年站在河对岸。" if g.story.choices[4]==0 else "叶舟在拓片背面写了我的名字。")+"\n你站到我爸站过的位置，试试他的谱子。"
		if g.story.m==5 and int(d.get("study",-1)) in [0,1,2]:
			lines=["第三道红线？我爸在钟亭的柱子上，也刻过那么一道。","蓝漆的船是我家的。那天我爸赤着脚回来，说鞋掉水里了。","第二道划破了纸？我爸说那晚绳子湿透了，得用两只手拉。"][int(d.study)]+"\n你站到他站过的位置，试试他的谱子。"
		NOTES.panel(b,10,"钟岬   /   风中的旧谱",lines,notice if notice!="" else "先听两声，跟着钟绳的起落敲。")
		if not first:score_button(b)
		b.button("站到钟下",824,655,336,68,start.bind(b,"listen"))
	elif pending(g):
		var batch=d.batch
		var note="何满把你那份%s的方子压在秤底。"%batch.dish if batch.get("dish","")!="" else ("连边儿都烤透了。何满给你留了最脆的那块。" if int(batch.quality)==3 else "何满端走了烤盘。")
		var face=int(d.get("last_face",-1))
		var line="凳板上还钉着半截水尺。翻个面看看？油纸烂了，字还在。"
		if face in [0,1,2]:line="上回问到「"+PlankLens.NAMES[face]+"」。接着拓，或再问赵伯一句。"
		NOTES.panel(b,1,"烤炉街   /   取下凳板",note+"\n"+line)
		b.button("翻看旧闸板",357,655,389,68,inspect.bind(b))
		b.button("直接拓下板上的字",770,655,390,68,start.bind(b,"print"),false)
	else:
		var i=recipe(g) if first else -1
		var msg="凳腿快断了，赵伯还端着烤盘呢。你看一会儿火，我去接他一把。" if first else "今天的面团发好了。帮我看一炉？边上这排上色早，记得转个面。"
		if first and g.story.m==4 and g.story.choices.size()>3:
			msg=("半个「湾」？赵伯左手刻的。他右手那年受了伤。" if int(g.story.choices[3])==0 else "闸底的缺口？赵伯说换了三回板子，都留着呢。")+"\n他正翻那条旧闸板做的长凳。你帮我看炉火，我去搭把手。"
		if i>=0:msg="听说你做过%s。把方子念给我，我就省下一炉试做了。\n或者，你来掌火，我去帮赵伯翻长凳。"%TABLE.RECIPES[i][1]
		NOTES.panel(b,3,"烤炉街   /   公共烤炉",msg,"面团和柴都备好了。" if i<0 and not legacy else "")
		if legacy:b.button("补拓旧闸板",357,655,408,68,start.bind(b,"copy"),false)
		if i>=0:b.button("借他抄一页   ·   "+TABLE.RECIPES[i][1],357,655,408,68,share.bind(b),false)
		b.button("我来掌火",824,655,336,68,start.bind(b,"fire"))

static func score_button(b):
	var written=BELLS.valid_score(data(b.game).get("tune"))
	b.button("我的钟曲" if written else "写一段钟曲",834,484,195,53,start.bind(b,"compose"),true,20)

static func share(b):
	var i=recipe(b.game)
	if i<0 or not near(b,"B") or b.state.sites.has("B") or pending(b.game):return
	commit(b,"share",{"quality":TABLE.best(b.game,i),"dish":TABLE.RECIPES[i][1]},b.game.day)

static func inspect(b):
	if is_instance_valid(b.active) or not pending(b.game) or not near(b,"B"):return
	b.wipe()
	b.game.journal.hide()
	var lens=PlankLens.new()
	lens.game=b.game
	lens.b=b
	b.active=lens
	lens.finished.connect(put_down.bind(b,lens),CONNECT_DEFERRED|CONNECT_ONE_SHOT)
	b.root.add_child(lens)

static func put_down(result,b,lens):
	if not is_instance_valid(lens) or b.active!=lens:return
	b.active=null
	if not near(b,"B") or not pending(b.game):
		b.close()
		return
	if result.is_empty():
		site(b)
		return
	remember(b,int(result.study))

static func remember(b,i):
	if not near(b,"B") or not pending(b.game) or i not in [0,1,2]:return
	var g=b.game
	var d=data(g)
	if int(d.get("last_face",-1))!=i:
		var before=g.market_snapshot()
		d.last_face=i
		d.asked=int(d.get("asked",0)) | (1<<i)
		if not g.save_game():
			g.market_restore(before)
			b.wipe()
			NOTES.panel(b,1,"这句话还没记下","上一次的记录还在。再试着记一遍？")
			b.button("重新保存",824,655,336,68,remember.bind(b,i))
			return
	b.wipe()
	var reply=["当年沟边换了新尺，旧尺我就钉在闸板上。那晚，水漫过第三道刻度，我才接到手令。","守钟人从船上跳下来，替我把板子钉牢。看，铜钉下边还有他那条船的蓝漆。","每响一声我就划一道。第二声传过来，手已经冻木了。你摸摸，笔尖把纸都划穿了。"]
	NOTES.panel(b,1,"赵伯   /   "+PlankLens.NAMES[i],reply[i])
	b.button("再翻一面",357,655,370,68,inspect.bind(b),false)
	b.button("拓下板上的字",750,655,410,68,start.bind(b,"print",i))

static func start(b,mode,study=-1):
	if is_instance_valid(b.active) or not is_instance_valid(b.root):return
	if mode=="review":
		if not data(b.game).has("first"):return
	elif not near(b,SITES[mode]):return
	if mode=="compose" and not b.state.sites.has("E"):return
	if mode=="print" and not pending(b.game):return
	if mode=="copy" and (not b.state.sites.has("B") or data(b.game).has("first")):return
	b.wipe()
	b.game.journal.hide()
	var view=load("res://"+SCRIPTS[mode]+".gd").new()
	view.game=b.game
	if mode=="compose":view.composing=true
	if mode=="review":
		view.review=true
		view.study=int(data(b.game).get("study",-1))
	elif mode=="print":view.study=study if study>=0 else int(data(b.game).get("last_face",-1))
	b.active=view
	view.finished.connect(finish.bind(b,view,mode,b.game.day),CONNECT_DEFERRED|CONNECT_ONE_SHOT)
	b.root.add_child(view)

static func finish(result,b,view,mode,day):
	if not is_instance_valid(view) or b.active!=view:return
	b.active=null
	view.hide()
	view.set_process_input(false)
	if mode=="review":b.open_page(7)
	elif result.is_empty() and mode in ["print","compose"]:site(b)
	elif result.is_empty():b.close()
	else:commit(b,mode,result,day)

static func commit(b,mode,result,day):
	var g=b.game
	var k=SITES[mode]
	if g.day!=day or not near(b,k):
		b.close()
		g.say("回到原来的地方再试吧。")
		return
	var d=data(g)
	var first=not g.story.sites.has(k)
	if mode=="compose":
		if first or not BELLS.valid_score(result.get("tune")):
			site(b)
			return
		var snapshot=g.market_snapshot()
		d.tune=result.tune.duplicate()
		g.story.workshop=d
		if not g.save_game():
			g.market_restore(snapshot)
			b.wipe()
			NOTES.panel(b,10,"钟岬   /   我的钟曲","这次没能保存。旧谱还在，你刚敲的曲子可以再存一次。","收起会放弃这一版。")
			b.button("重新保存",824,655,336,68,commit.bind(b,mode,result,day))
			return
		site(b,"钟曲已保存   ·   %d 拍"%d.tune.size())
		return
	if mode!="copy" and int(g.story.sites.get(k,0))>=day:
		site(b,"练习结束。今天的那份已经收好。")
		return
	if mode=="copy" and (first or d.has("first")):
		site(b)
		return
	var staged=first and mode in ["share","fire"]
	if (staged and pending(g)) or (mode=="print" and not pending(g)) or (mode=="share" and (not first or recipe(g)<0)):
		site(b)
		return
	var before=g.market_snapshot()
	var quality=clampi(int(result.get("quality",1)),0,3)
	var qty=2
	if mode=="copy":
		d.first=str(result.get("first",""))
		d.proof_day=day
	elif staged:
		d.batch={"day":day,"quality":quality,"dish":result.get("dish","")}
	else:
		if mode=="print":
			d.first=str(result.get("first",""))
			d.proof_day=day
			if result.get("study",-1) in [0,1,2]:d.study=result.study
			d.loaf=d.batch
			quality=int(d.batch.quality)
			d.erase("batch")
		if quality==3:qty+=1
		d["oven" if k=="B" else "bell"]={"day":day,"quality":quality}
		if mode=="listen" and result.get("signal",false):d.saw_dark=true
		if first:g.story.stamps+=1
		g.story.sites[k]=day
		g.change_item(b.SITES[k][6],qty)
	g.story.workshop=d
	if not g.save_game():
		g.market_restore(before)
		b.wipe()
		NOTES.panel(b,3 if k=="B" else 10,"手记还没写好","没能存下这一页，物品也没变。留在这里可以再写一次。","现在收起，会放弃这一次的结果。")
		b.button("重新保存",824,655,336,68,commit.bind(b,mode,result,day))
		return
	b.visit.refresh_trade()
	g.sounds.play("ding")
	if staged:site(b)
	elif mode=="copy":
		b.wipe()
		NOTES.panel(b,1,"烤炉街   /   把上一页补齐","那年用过的闸板还留着。凳子一直在，想看，随时来。","拓片已收进手账。之前的报酬照旧。")
		b.button("翻看拓片",824,655,336,68,start.bind(b,"review"))
	else:
		var reward=b.item_name(b.SITES[k][6])+" × "+str(qty)+("　邮票 × 1" if first else "")
		if mode=="print":reward="拓片入册　"+reward
		site(b,reward)

# The model only redraws during a turn. Its world and lights live with the page.
class PlankLens extends Control:
	signal finished(result:Dictionary)
	const NAMES=["正面  /  水尺","窄边  /  补钉","背面  /  两道划痕"]
	const QUESTIONS=["水尺怎么成了凳面？","钉子是谁补的？","为什么只划了两道？"]
	const DETAIL=["深色水痕刚好漫过第三道红线。","铜钉下压着一片蓝漆。","一道浅，一道深。旁边的纸已经糟了。"]
	const AREA=Rect2(140,130,1000,407)
	var b
	var game
	var pane
	var board
	var note
	var ask
	var keys=[]
	var face=0
	var angle=0.
	var goal=0.
	var finger_id=-8
	var start_y=0.
	var start_angle=0.
	var stopped=false

	func _ready():
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		b.root.get_child(0).hide()
		b.blank(0,0,1280,800,Color("0d2827d9"),0)
		b.blank(54,37,1172,718,Color("153d38f9"),35,Color("bfa575"))
		b.label("赵伯的长凳",96,59,305,63,34,b.PAPER)
		b.label("沿木板上下拖动，也可以点下方标签",398,65,586,52,21,Color("d1e7cb"),true)
		b.button("先放下",1032,62,154,58,leave.bind(false),false)
		b.blank(90,138,1100,377,Color("102f2e"),24)
		pane=SubViewport.new()
		pane.size=Vector2i(750,300) if game.compact else Vector2i(1000,400)
		pane.own_world_3d=true
		pane.transparent_bg=true
		pane.render_target_update_mode=SubViewport.UPDATE_ONCE
		add_child(pane)
		var cam=Camera3D.new()
		pane.add_child(cam)
		cam.position.z=4.
		cam.projection=Camera3D.PROJECTION_ORTHOGONAL
		cam.size=1.94
		for i in 2:
			var lamp=DirectionalLight3D.new()
			pane.add_child(lamp)
			lamp.rotation_degrees=Vector3(-32,-29,0) if i==0 else Vector3(28,57,0)
			lamp.light_energy=1.07 if i==0 else .56
			lamp.light_color=Color("fff1cf") if i==0 else Color("cae6ff")
		var root3=game.group(pane)
		root3.rotation_degrees=Vector3(-8,10,2)
		board=game.group(root3)
		build()
		b.image_at(pane.get_texture(),140,127,1000,400)
		for i in 3:keys.append(b.button(NAMES[i],124+i*350,536,330,64,turn.bind(i),false,22))
		note=b.label("",121,621,677,100,25,b.PAPER)
		ask=b.button("",788,638,375,70,leave.bind(true),false,22)
		turn(0)

	func build():
		var g=game
		var wood=g.group(board)
		g.box(wood,0,0,0,4.19,1.23,.434,"96542d")
		for s in [-1,1]:
			var surface=g.group(wood)
			if s<0:surface.rotation.x=PI
			g.box(surface,0,0,.214,4.11,1.16,.031,"bc7642" if s>0 else "925532")
			for j in 46:
				var x=1.79*sin(j*37.2)
				var w=minf(.12+.6*absf(cos(j*3.79)),3.89-absf(x)*2.)
				g.box(surface,x,-.547+j*.024,.231,w,.006+.007*(j%3),.004,"9a5731" if j%3 else "de9b58").rotation.z=.032*sin(j)
			for x in [-1.83,1.83]:
				g.box(surface,x,0,.231,.183,1.195,.036,"415253")
				for y in [-.44,.44]:
					g.ball(surface,x,y,.27,.118,.12,.053,"dcab60")
					g.box(surface,x,y,.296,.068,.014,.007,"553d2b").rotation.z=x+2*y
		for x in [-1.83,1.83]:
			g.box(wood,x,0,0,.183,1.246,.463,"435758")
		# Enamel scale, chipped lip and a tide stain.
		g.box(wood,0,.045,.249,3.07,.527,.039,"f8dfad")
		for i in 21:
			var major=i%4==0
			var h=.325 if major else .165
			g.box(wood,-1.36+.136*i,.265-h*.5,.272,.028,h,.011,"a93623" if major else "273a39")
		g.box(wood,-.895,.045,.269,1.257,.518,.003,"ba9765")
		for j in 17:
			g.box(wood,-.27+.011*sin(j*1.16),-.2+j*.03,.271,.021,.04,.004,"8c623e")
		for j in 13:
			g.box(wood,-1.48+j*.091,-.115+.014*sin(j),.272,.041,.037,.004,"a77b52")
		for j in 5:
			g.box(wood,.75+.084*j,-.191+j*.014,.272,.148,.015,.004,"d6a572").rotation.z=.178
		for i in 5:
			g.box(wood,.21+i*.079,.619,.057*sin(i),.19,.021,.205,"377781").rotation.y=.36*i
		for x in [-1.3,.36,1.27]:
			g.tube(wood,x,.633,0,.167,.05,"e2a34e" if x==.36 else "504743")
			g.box(wood,x,.66,0,.113,.011,.022,"473428").rotation.y=x
		var rear=g.group(wood)
		rear.rotation.x=PI
		g.box(rear,0,0,.248,2.88,.818,.031,"dbb577")
		for i in 17:
			g.box(rear,-1.32+i*.16,-.397,.252,.153,.028+.073*absf(sin(i*2.1)),.019,"c6985c")
		for i in 2:
			g.box(rear,-.12+i*.245,-.212,.276,.027+i*.021,.254,.018,"51392b").rotation.z=-.36
		for y in [.291,-.124]:g.box(rear,1.057,y,.281,.375 if y>0 else .256,.032,.018,"943b29")
		for x in [.88,1.23]:g.box(rear,x,.098,.281,.033,.409 if x<1 else .314,.018,"943b29")
		# The oil paper has lifted. Only stroke fragments survive until rubbing.
		for i in 4:
			var x=-1.071+i*.47
			for j in 7:
				var a=x+.118*sin(j*3.821+i)
				var h=.14+.085*sin(j*6.9+i)
				var y=.116+.089*cos(i+j*2.17)
				g.box(rear,a,y,.268,.018,h,.008,"ac7e4c" if j%2 else "c39361").rotation.z=[0.,.14,1.53,-.23,1.58,.02,1.46][j]
			g.box(rear,x,.263,.267,.27,.018,.006,"c69a69")
		for j in 8:
			g.box(rear,.934+.237*absf(sin(j)),.227-j*.039,.279,.088,.015,.006,"b76a45").rotation.z=.125*sin(j)
		for j in 5:
			g.box(rear,-.92+j*.405,.08*sin(j),.287,.16+.16*sin(j*.54),.026,.011,"e2bd83").rotation.z=.43
		for j in 15:
			var x=-1.441+.202*j
			g.box(rear,x,.404,.264,.069,.034+.071*absf(sin(j*4.)),.015,"925532").rotation.z=.212*j
		g.batch(wood)

	func turn(i):
		if stopped or finger_id!=-8:return
		face=clampi(i,0,2)
		goal=face*PI*.5
		for j in 3:
			var asked=(int(game.story.workshop.get("asked",0)) & (1<<j))!=0
			keys[j].text=("已问  " if asked else ("◆  " if j==face else ""))+NAMES[j]
			keys[j].modulate=Color("ffcd78") if j==face else Color.WHITE
		note.text=DETAIL[face]
		ask.text=QUESTIONS[face]
		if face!=0:game.sounds.play("seed")
		pose()

	func pose():
		board.rotation.x=angle
		pane.render_target_update_mode=SubViewport.UPDATE_ONCE
		ask.disabled=finger_id!=-8 or absf(angle-goal)>.018

	func _process(dt):
		if stopped or finger_id!=-8 or angle==goal:return
		angle=move_toward(angle,goal,dt*6.)
		pose()

	func leave(keep):
		if stopped or finger_id!=-8 or (keep and ask.disabled):return
		stopped=true
		finished.emit({"study":face} if keep else {})

	func _notification(what):
		if what==NOTIFICATION_APPLICATION_FOCUS_OUT and finger_id!=-8:
			finger_id=-8
			turn(face)

	func _input(e):
		if stopped:return
		if e is InputEventKey and e.pressed and not e.echo:
			match e.keycode:
				KEY_ESCAPE:leave(false)
				KEY_LEFT,KEY_DOWN:turn(face-1)
				KEY_RIGHT,KEY_UP:turn(face+1)
				KEY_ENTER,KEY_SPACE:leave(true)
				_:return
			get_viewport().set_input_as_handled()
			return
		if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION:return
		var drag=e is InputEventScreenDrag or e is InputEventMouseMotion
		var touch=e is InputEventScreenTouch or e is InputEventScreenDrag
		if not drag and not touch and not (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT):return
		var id=e.index if touch else -1
		if not drag and e.pressed and finger_id==-8 and AREA.has_point(e.position):
			finger_id=id
			start_y=e.position.y
			start_angle=angle
			pose()
		elif id==finger_id:
			var motion=(start_y-e.position.y)*PI/324.
			if is_zero_approx(start_angle):motion=absf(motion)
			elif is_equal_approx(start_angle,PI):motion=-absf(motion)
			angle=clampf(start_angle+motion,0.,PI)
			if drag:pose()
			else:
				finger_id=-8
				turn(face if e.canceled else roundi(angle*2./PI))
		else:return
		get_viewport().set_input_as_handled()
