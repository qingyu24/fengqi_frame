extends RefCounted

# A folded letter, a travelling companion, and a light that stays at home.
const COLORS=["麦芽金","潮汐蓝","窗花红"]
const WISHES=["愿每个晚归的人都有灯","愿这片海永远有鱼","愿明年还在这里碰杯"]
const RSVP=[
	"我有一封没写地址的信。能搭你的船，去找收信的人吗？",
	"新凳子还差最后一下刨。我带上它，咱们坐着试。",
	"你掌舵。我来剥橘子，白筋都给你留着。",
	"给你带一袋炉边的脆皮。等船离岸了再拆。",
	"我找人换了班。今晚换你掌舵，我想好好看一回岸上。",
	"巡诊包就搁在门口吧。我今天只带两杯热茶。",
	"快看，白鹭开始结队了。沿着它们的影子走吧。",
	"我捎了一只没上釉的碗。想看看月亮落进来是什么颜色。",
	"公文包留在镇里。等会儿，能教我怎么折船吗？",
	"我把愿望写在船底啦。鱼先读，读完再告诉你。",
	"借我一段水声。说不定，这首曲子今晚就写完了。",
	"这回不带尺。我想凭记忆，画一幅有你在的海图。"]
const NOTE=[
	"漂得最慢的那只船收到了第一封信。浪花在信角盖了个圆邮戳。",
	"船头的凳子还晃吗？我把铅笔夹在耳后找了半个晚上。",
	"你剥的橘皮长得能当缆绳。下回咱们比一比。",
	"袋底还有半块脆皮。留给你走回家的路上吃。",
	"我认出岸上那扇亮着的窗了。真奇怪，平常我总背对着它。",
	"水壶空了。十年来，头一回有人记得替我添茶。",
	"刚才有一只白鹭一直跟着我们。回去的路上，你还看见它了吗？",
	"碗里的月亮碎了又圆了。我想把它刚碎开时的样子画下来。",
	"第三次折的纸船总算没沉。谢谢你没在第二次就替我折完。",
	"灯塔眨了三下眼！你等着，明天鱼就会送回信来。",
	"回家前想再听一次吗？我把这段水声录下来了。",
	"请在海图上按个手印吧。我怕明天找不到这片星星。"]
const REPLY=[
	"昨晚靠岸时，船舷上贴着半枚邮票。我想那封信已经有人收了。",
	"凳脚一头短了半寸。你偏说摇一摇有海浪，我便没再锯。",
	"外孙女说，这篓橘子闻起来有海风味。我给你留了两个。",
	"今天我把脆皮做成了小船。第一炉全翻了，第二炉浮得好好的。",
	"原来我家那扇窗，从海上看这么亮。下次休班，我还想坐船头。",
	"早上小鸭把两只空茶杯推到一起。它也记得你坐哪边。",
	"我们数漏了一只白鹭。今天它又回来了，还带着两只灰绒球。",
	"碗底留下一弯盐。我照它画了第一笔，没把月亮画圆。",
	"今天开会前，我把一只纸船放到了桌上。大家都记起了小时候。",
	"鱼回信啦！它说愿望太长，得等它游一个来回才读得完。",
	"录进去了。第三小节，你笑的那一声。我决定留着。",
	"画完才发觉，回家的线被我描了两遍。一遍是船，一遍是倒影。"]
const NAVY=Color("163651")
const GOLD=Color("ffdb91")
const MINT=Color("a5e4da")
const SKY=Color("234b68")
const PAPER=Color("fff6dc")

func data(b):
	return b.state.get("lantern",{})

func guest(b):
	return clampi(int(data(b).get("guest",-1)),-1,11)

func greeting(b,i,fallback):
	var old=data(b).get("pages",{}).get(str(i),{})
	if int(old.get("day",-2))==b.game.day-1:return REPLY[i]
	return fallback

func can(b,n):
	if n==1:return b.port_log.total(b.game)>0
	if n==2:return b.state.get("guestbook",{}).size()>=3
	return true

func save(b,values):
	var prev=b.game.market_snapshot()
	var next=data(b).duplicate(true)
	next.merge(values,true)
	b.state.lantern=next
	if b.game.save_game():return true
	b.game.market_restore(prev)
	return false

func invite(b,i):
	if not b.game.bay.resident_near(i):
		b.meet(i)
		return
	if guest(b)!=i and not save(b,{"guest":i}):
		b.meet(i,"船票没写好。请检查存储空间，再来找我。")
		return
	show(b)

func pick(b,pier,key,n):
	if key=="hue" and not can(b,n):
		if n==1:b.port_log.show_log(b)
		else:b.entrances.page(b)
		return
	var ok=save(b,{key:n})
	show(b,pier,"" if ok else "未能保存，已恢复先前选择。")

func frame(b,title,sub):
	b.wipe()
	b.blank(58,42,1164,716,NAVY,41,Color("ffda91"))
	b.blank(71,55,1138,690,Color.TRANSPARENT,33,Color("41677c"))
	b.blank(98,81,478,637,GOLD,10)
	b.image_at(load("res://night.png"),101,84,472,631)
	b.label(title,613,78,395,68,39,GOLD)
	b.label(sub,616,150,563,50,19,MINT)
	b.button("收起",1047,89,124,53,b.close,false,20)

func show(b,pier=false,note=""):
	var d=data(b)
	var i=guest(b)
	var h=clampi(int(d.get("hue",0)),0,2)
	if not can(b,h):h=0
	var w=clampi(int(d.get("wish",0)),0,2)
	var pages=d.get("pages",{})
	var sub="浮灯渡口   ·   每晚 18:30     /     风栖湾的第一个约定"
	if pages.size()>0:sub="浮灯渡口   ·   %d 夜同行     /     最多拾得 %d 颗星"%[d.sailings,d.best]
	frame(b,"归 灯 夜 航",sub)
	b.blank(612,212,556,125,SKY,18)
	if i<0:
		b.label("给谁留个座位？",633,219,494,45,24,GOLD)
		b.label("翻开镇民行程，步行去找一位朋友。当面点「邀请夜航」，你们的名字就会一起写上船票。",633,262,506,67,19,PAPER)
	else:
		b.person(i,626,224,101)
		b.label(b.D.PEOPLE[i][0]+"   ·   已约好",744,218,402,44,20,GOLD)
		b.label(RSVP[i],744,255,403,75,18,PAPER)
	b.label("折一盏灯",616,345,230,45,22,PAPER)
	b.label("换灯色会改变水面的灯火",822,345,342,45,17,MINT,true)
	for n in 3:
		var title=COLORS[n] if can(b,n) else ("钓一尾解锁" if n==1 else "访三户解锁")
		b.button(("✓ " if n==h else "")+title,613+188*n,398,174,56,pick.bind(b,pier,"hue",n),n==h,19)
	b.label("写下心愿",616,467,149,49,21,PAPER)
	b.button("换一句",1037,464,128,53,pick.bind(b,pier,"wish",(w+1)%3),false,19)
	b.label("「"+WISHES[w]+"」",738,467,301,49,20,GOLD,true)
	var notice="第一次靠岸就能把星帆夜灯带回家。"
	if int(d.get("last_day",-1))==b.game.day:notice="今天已领到邮票，还可以自由练习，刷新纪录。"
	elif pages.size():notice="每晚首航可得一枚邮票，明天再去听听同伴的回忆。"
	if note!="":notice=note
	b.label(notice,615,526,550,54,18,MINT)
	b.button("同行册   %d / 12"%pages.size(),613,584,259,55,album.bind(b,pier),false,19)
	b.button("更换同伴" if i>=0 else "查看镇民行程",890,584,274,55,b.open_page.bind(3),false,19)
	if i<0:b.button("去邀请朋友",613,651,551,62,b.open_page.bind(3),true,24)
	elif not pier:b.button("标出浮灯渡口",613,651,551,62,walk.bind(b),true,23)
	else:b.button("等到 18:30  再登船" if b.game.clock<18.5 else "登船看灯",613,651,551,62,board.bind(b),true,23)

const STOPS=[1,3,6,12]
const CYCLE=[
	["船底的字","灯船回收上来时，船底多了一个褪色的「回」字。江渡说，小时候有人专门守在下游，捞起纸船，晾干，再盖上这个字。","可他一直没等到自己的那只。"],
	["水边的钉子","三个同伴把各自记得的地方画在同一张纸上。线条交在旧栈桥底下。潮水一退，露出一排锈钉，每颗下面都拴着一截细线。","赵伯用指腹摸了摸。这里从前挂着一串信。"],
	["不归档","六个人的字迹拼出了一个地址。叶舟翻了半夜的旧簿子，才发现那是渡船的名字。旧船拆下的最后一块门板，如今垫在售票窗下面。","板缝里夹着一只小船。它的船底没有盖章。"],
	["回程票","你们围着售票窗，等江渡把小船拆开。里面只有两行铅笔字。等我长大，换我开船。爹，你坐船头。","江渡没有把船放回水里。他让叶舟印了十三张回程票。第一张递给了你。"]]

func parts(b):
	var count=data(b).get("pages",{}).size()
	var n=0
	for j in STOPS:
		if count>=j:n+=1
	return n

func tale(b,pier,k=-1):
	var n=parts(b)
	if n==0:
		album(b,pier)
		return
	k=clampi(k if k!=-1 else n-1,0,n-1)
	var line=CYCLE[k]
	var hint="十二位镇民的故事已经齐了" if n==4 else "累计与 %d 人放灯解锁下一章"%STOPS[n]
	frame(b,"逆流的信","渡口短篇   /   已寻回 %d 段   ·   "%n+hint)
	b.label("第 %d 章    %s"%[k+1,line[0]],616,227,530,67,30,GOLD)
	b.label(line[1],616,311,522,156,23,PAPER)
	b.label(line[2],616,472,522,102,21,MINT)
	for j in n:
		b.button("第 %d 章"%(j+1),615+j*139,580,129,54,tale.bind(b,pier,j),k==j,20)
	b.button("返回同行册",615,650,249,62,album.bind(b,pier),false)
	b.button("再邀一位朋友",880,650,274,62,b.open_page.bind(3))

func album(b,pier,index=-1):
	var d=data(b)
	var pages=d.get("pages",{})
	if index<0:index=int(d.get("recent",guest(b))) if pages.size() else maxi(0,guest(b))
	frame(b,"同 行 册","每位同伴留一张便笺。")
	if parts(b)>0:b.button("逆流的信    %d / 4"%parts(b),883,148,282,52,tale.bind(b,pier),false,19)
	else:b.label("首次归航解锁渡口短篇",887,149,277,50,18,GOLD)
	for n in 12:
		var named=pages.has(str(n))
		b.button(b.D.PEOPLE[n][0]+("  ·  信" if named else ""),614+n%4*140,211+n/4*64,129,53,album.bind(b,pier,n),index==n,18)
	var rec=pages.get(str(index),{})
	b.blank(614,417,549,207,SKY,22)
	b.person(index,632,437,104)
	b.label(b.D.PEOPLE[index][0],630,550,110,43,22,GOLD,true)
	if rec.is_empty():
		b.label("还有一页空白",757,437,384,51,23,GOLD)
		b.label("在镇民行程里找到我，一起出海吧。\n下一次靠岸，我会在这里留一张便笺。",758,490,387,111,20,PAPER)
	else:
		b.label("第 %d 天   ·   %s   ·   %d 颗星"%[rec.day,COLORS[int(rec.hue)],rec.score],756,433,386,48,19,GOLD)
		b.label(NOTE[index],756,477,390,87,19,PAPER)
		b.label("「"+WISHES[int(rec.wish)]+"」",756,567,398,45,18,MINT)
	b.button("返回船票",614,647,216,64,show.bind(b,pier),false,21)
	b.button("标出位置  "+b.D.PEOPLE[index][0],845,647,318,64,b.walk_resident.bind(index),true,22)

func walk(b):
	b.close()
	b.game.bay.mark_nightboat()

func board(b):
	if is_instance_valid(b.active):return
	var g=b.game
	var i=guest(b)
	if i<0 or b.here!="F":
		show(b)
		return
	var time=g.clock
	g.clock=maxf(time,18.5)
	if not g.save_game():
		g.clock=time
		show(b,true,"未能保存，已恢复时间。请检查存储空间。")
		return
	var d=data(b)
	b.wipe()
	var scene=load("res://lantern_scene.gd").new()
	b.active=scene
	scene.game=g
	scene.guests=[b.D.PEOPLE[i][0]]
	scene.hue=clampi(int(d.get("hue",0)),0,2)
	if not can(b,scene.hue):scene.hue=0
	scene.wish=WISHES[clampi(int(d.get("wish",0)),0,2)]
	scene.closed.connect(cancel.bind(b),CONNECT_DEFERRED)
	scene.finished.connect(arrive.bind(b),CONNECT_DEFERRED)
	# The full-screen sailing viewport replaces the terrain until we dock.
	g.visible=false
	b.root.add_child(scene)

func cancel(b):
	b.game.visible=true
	b.active=null
	show(b,true)

func arrive(score,total,b):
	b.game.visible=true
	b.active=null
	var g=b.game
	var d=data(b).duplicate(true)
	var i=guest(b)
	var key=b.D.PEOPLE[i][0]
	var old=g.market_snapshot()
	var daily=int(d.get("last_day",0))!=g.day
	var first=int(d.get("sailings",0))==0
	var gained=0
	var love=0
	if daily:
		d.sailings=int(d.get("sailings",0))+1
		d.last_day=g.day
		gained=1
		var friend=b.state.friends.get(key,{"love":0,"done":0})
		love=1 if friend.love<10 else 0
		friend.love+=love
		if friend.love>=10 and not friend.has("gift"):
			friend.gift=true
			gained+=2
		b.state.friends[key]=friend
		b.state.stamps+=gained
	d.best=maxi(int(d.get("best",0)),score)
	var chapters=parts(b)
	var pages=d.get("pages",{})
	var prior=pages.get(str(i),{})
	var rec={"day":g.day,"score":score,"hue":int(d.get("hue",0)),"wish":int(d.get("wish",0))}
	if int(prior.get("day",0))!=g.day or score>=int(prior.get("score",0)):pages[str(i)]=rec
	d.pages=pages
	d.recent=i
	b.state.lantern=d
	if not g.save_game():
		g.market_restore(old)
		frame(b,"还未记下","进度未写入，奖励已撤回。检查存储空间后可重试。")
		b.button("重试保存",617,605,546,77,arrive.bind(score,total,b))
		return
	g.bay.sync(0.)
	g.sounds.play("ding")
	frame(b,"灯 火 到 家","拾得 %d / %d 颗星    ·    个人纪录 %d    ·    同行 %d 人"%[score,total,d.best,pages.size()])
	b.person(i,617,238,117)
	b.label(key+"  留在船上的便笺",756,221,408,61,23,GOLD)
	b.label(NOTE[i],756,275,397,117,21,PAPER)
	b.blank(616,408,545,137,SKY,20)
	b.label("邮票 +%d"%gained+("     "+key+"的交情 +1" if love else "") if daily else "今日已领过邮票，纪录已更新",636,416,513,53,22,GOLD)
	b.label("解锁星帆夜灯！回家打开布置，选择陈列就能摆上。" if first else "明天去找"+key+"，再聊聊今晚的故事。",636,468,505,67,20,PAPER)
	b.button("再来一程",614,572,260,56,show.bind(b,true),false)
	if parts(b)>chapters:b.button("新故事  ·  逆流的信",890,572,274,56,tale.bind(b,true),false)
	else:b.button("翻开同行册",890,572,274,56,album.bind(b,true,i),false)
	b.button("带灯回家   ·   标出农舍",614,646,550,64,b.entrances.walk.bind(b,0),true,22)

# Executed by the editor only, exclusively on disposable QA saves.
func check(b):
	if not OS.has_feature("editor"):return
	var g=b.game
	var tree=b.get_tree()
	g.sounds.enabled=false
	g.save_path="user://qa_return16.json"
	var okpath=g.save_path
	g.mobile_ui=true
	g.bay.teleport("A")
	assert(guest(b)==-1 and can(b,0) and not can(b,1) and not can(b,2))
	await b.capture("farm")
	assert(g.journal.hit(Vector2(1201,155))==21)
	g.trigger(21)
	assert(g.journal.simple() and g.journal.hit(Vector2(1209,248))!=0)
	assert(g.journal.hit(Vector2(1001,49))==8 and g.journal.hit(Vector2(1185,47))==11)
	await b.capture("minimal")
	g.trigger(21)
	assert(g.journal.hit(Vector2(397,59))==20)
	g.trigger(20)
	await b.capture("invite")
	b.settings()
	b.toggle_float()
	await b.capture("settings")
	b.close()
	var pt=Vector2(263,559)
	b.send_finger(5,pt,"down")
	assert(g.stick.owner==5 and g.stick.center==pt and g.stick.axis==Vector2.ZERO)
	b.send_finger(4,pt-Vector2(24,0),"down")
	assert(g.stick.owner==5)
	b.send_finger(4,pt,"up")
	b.send_finger(5,pt-Vector2(52,0),"drag")
	assert(g.stick.axis.x<-.6)
	b.send_finger(5,pt,"cancel")
	assert(g.stick.owner==g.stick.FREE and g.stick.center==g.stick.CENTER)
	g.restore()
	b.apply_options()
	assert(g.stick.floating)
	print("FLOATING_OK origin, drag, two fingers, cancel, restore")
	b.open_page(3)
	await b.capture("directory")
	b.walk_resident(0)
	b.walk_to_next_room()
	assert(g.locked and g.bay.resident_near(0))
	await b.capture("dialogue")
	g.save_path="user://nonexistent_test16/bad"
	invite(b,0)
	assert(guest(b)==-1)
	g.save_path=okpath
	invite(b,0)
	assert(guest(b)==0)
	await b.capture("ticket")
	g.story.life.records={"1":[1,9]}
	g.story.guestbook={"home":1,"post":1,"mill":1}
	assert(can(b,1) and can(b,2))
	pick(b,false,"hue",1)
	pick(b,false,"wish",2)
	assert(data(b).hue==1 and data(b).wish==2)
	walk(b)
	b.walk_to_next_room()
	assert(g.locked and b.here=="F" and is_instance_valid(b.root))
	await b.capture("pier")
	var before=g.clock
	g.save_path="user://nonexistent_test16/bad"
	board(b)
	assert(g.clock==before and not is_instance_valid(b.active))
	g.save_path=okpath
	print("NIGHT_TICKET_OK locked, save errors, date, route, invitation, colour")
	assert(ResourceLoader.exists("res://lantern_scene.gd"))
	board(b)
	assert(g.clock>=18.5 and b.active.guests.has("叶舟") and b.active.wish==WISHES[2])
	b.active._leave()
	await tree.process_frame
	await tree.process_frame
	assert(g.visible and not b.active and not data(b).has("sailings"))
	board(b)
	var s=b.active
	s.set_process(false)
	await b.capture("dock")
	s._start()
	for step in 540:
		if s.paused:s._pause(false)
		if s.index<s.TOTAL:
			s.point=true
			s.target=s.route[s.index]
		s._process(.1)
		if step==75:await b.capture("sail")
		if step==275:await b.capture("cross")
		if step==431:await b.capture("rise")
		if s.phase=="result":break
	assert(s.phase=="result" and s.score==18)
	await b.capture("result")
	var stamps=g.story.stamps
	s._leave()
	await tree.process_frame
	await tree.process_frame
	assert(g.visible and data(b).sailings==1 and data(b).best==18 and g.story.stamps==stamps+1)
	await b.capture("note")
	album(b,true)
	await b.capture("ledger")
	assert(parts(b)==1)
	tale(b,true)
	await b.capture("tale")
	arrive(1,18,b)
	assert(data(b).pages["0"].score==18 and data(b).sailings==1 and g.story.stamps==stamps+1 and g.story.friends["叶舟"].love==1)
	b.close()
	g.update_camera(1.)
	g.msg_time=0.
	for j in 15:g._process(.045)
	await b.capture("shore")
	b.entrances.walk(b,0)
	b.walk_to_next_room()
	await tree.process_frame
	assert(is_instance_valid(b.active) and b.active.room_id=="home")
	var room=b.active
	assert(room.stick.floating)
	room.open_decor()
	var ui=room.decor_ui
	assert(ui!=null)
	await b.capture("design")
	ui.pick("bench")
	assert(not ui.move_to(Vector2(0,2.75)))
	assert(ui.move_to(Vector2(3.,2.25)))
	ui.act("rotate")
	var bench=ui.state.layout.bench.duplicate()
	ui.act("undo")
	assert(ui.state.layout.bench!=bench)
	ui.act("redo")
	assert(ui.state.layout.bench==bench)
	assert(ui.choose_style("display",2))
	assert(ui.choose_style("wall",1))
	assert(ui.choose_style("rug",1))
	ui.act("style:display")
	await b.capture("lamp")
	ui.act("preview")
	await b.capture("preview")
	ui.act("preview")
	ui.act("save")
	await tree.process_frame
	await tree.process_frame
	assert(g.story.home_decor.display==2 and g.story.home_decor.layout.bench==bench)
	await b.capture("home")
	b.leave_house("")
	g.command(2)
	g.restore()
	var stored=g.story.home_decor.layout.bench
	assert(g.story.home_decor.display==2 and stored[0]==bench[0] and stored[1]==bench[1] and int(stored[2])==int(bench[2]))
	b.enter_house("home")
	await tree.process_frame
	var readback=b.active.home_decor.initial
	assert(readback.layout.bench==bench and readback.display==2 and b.active.home_decor.validate(readback)=="")
	b.leave_house("")
	assert(greeting(b,0,"")==REPLY[0])
	b.walk_resident(0)
	b.walk_to_next_room()
	assert(g.locked and g.bay.resident_near(0))
	await b.capture("reunion")
	g.save_path="user://nonexistent_test16/bad"
	arrive(12,18,b)
	assert(data(b).sailings==1 and g.story.stamps==stamps+1)
	g.save_path=okpath
	arrive(12,18,b)
	g.restore()
	assert(data(b).sailings==2 and data(b).best==18 and g.story.stamps==stamps+2)
	assert(g.story.friends["叶舟"].love==2)
	for n in range(1,12):
		assert(save(b,{"guest":n}))
		arrive(n,18,b)
		assert(parts(b)==(1 if n<2 else 2 if n<5 else 3 if n<11 else 4))
		tale(b,true)
		await tree.process_frame
	g.restore()
	assert(parts(b)==4 and data(b).pages.size()==12 and g.story.stamps==stamps+2 and data(b).sailings==2)
	print("TALE_OK 12 unique companions, chapter unlocks at 1/3/6/12, replay cap")
	print("NIGHTSAIL_OK dock, exit, 18 stars, letter, daily cap, retry, next day, reload")
	print("HOME_LAMP_OK blocked route, place, rotate, undo, redo, theme, night lamp, persist")
	b.close()
	await tree.process_frame
	tree.quit()
