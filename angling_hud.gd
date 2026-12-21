extends RefCounted
const SCENE=Rect2(0,86,1280,434.20495)
const RATIO=1280./1132.
const LO=Vector2(400,190)
const SPAN=Vector2(630,146)
const SEA=Color("123f3e")
const DEEP=Color("072f34")
const DARK=Color("132f31")
const FOAM=Color("bcecd8")
const AMBER=Color("ffcf77")
const PAPER=Color("fff5d9")
const WHITE=Color("fffaed")
const GOOD=Color("73deb9")
const ORANGE=Color("ff9461")
const RED=Color("fa6954")
const GRAY=Color("74928a")
const Art=preload("res://life_art.gd")

var bank
func at(pt):return bank.at(pt) if bank else ((pt-SCENE.position)/RATIO-LO)/SPAN
func project(p):return bank.project(p) if bank else SCENE.position+(LO+SPAN*p)*RATIO

func draw(p):
	var s=p.sport
	var idle=p.phase=="idle"
	if bank:
		if bank.album.mode:
			bank.album.draw(p)
			return
		world_view(p)
	else:
		p.draw_rect(Rect2(0,0,1280,800),SEA)
		p.shore.paint(p,SCENE,p.fish_view.get_texture())
		p.draw_rect(Rect2(0,0,1280,86),SEA)
		p.draw_rect(Rect2(0,519,1280,281),PAPER)
		p.draw_rect(Rect2(0,519,1280,5),AMBER)
	p._dot(57,43,30,Color("2e675c"))
	Art.fish(p,57,43,p.spot*3+1,.78)
	var place=p.location.get("name",p.WATER[p.spot])
	p._text(103,43,223,place,29,WHITE,false,true)
	var tm=int(p.game.clock*60.)
	var stamp="%02d:%02d"%[tm/60,tm%60]
	p._text(340,43,90,stamp,23,FOAM,true)
	p._card(451,19,198,48,DEEP,24)
	p._text(459,43,182,"可留  %d / %d 尾"%[p._left(),p.life.rod+3] if p._left() else "今天只放流",21,AMBER,true,true)
	if idle:
		chip(p,"assist",670,177,"舒缓模式" if p.life.assist else "挑战模式")
		chip(p,"catalog",862,179,"图鉴   %d / 9"%p.life.records.size())
		chip(p,"close",1058,192,"收竿离开" if bank else "返回岸边",true)
	else:
		p._text(666,43,362,["浅滩","中层","深水"][s.bait]+"   /   "+s.BAITS[s.bait]+"   ·   "+("舒缓" if p.life.assist else "挑战"),21,FOAM,true)
		chip(p,"pause",1058,192,"暂  停" if p.phase!="landed" else "离开选项")
	if p.phase!="landed":
		if bank and idle:
			chip_top(p)
		p.zones["water"]=Rect2(7,89,1266,462) if bank else Rect2(392,268,865,248)
		p._card(28,108,202,49,Color("123738cb"),23)
		var rod="借用贝光竿" if p._borrow() else p.RODS[p.life.rod]
		p._text(28,132,202,rod+("    改良" if idle and p.life.rod<2 else ""),20,WHITE,true,true)
		if idle and p.life.rod<2:p.zones["rod"]=Rect2(20,93,217,79)
		if idle and p.game.stock("fish")>0:
			p.zones["soup"]=Rect2(245,97,181,69)
			p._card(251,107,169,51,AMBER,24)
			p._text(251,132,169,"做鱼汤" if p.touch_ui else "做鱼汤   K",21,SEA,true,true)
		if bank:
			p.zones.erase("water")
			p.zones["water"]=Rect2(7,89,1266,462)
	if p.phase=="idle" or (p.phase=="wait" and s.target<0):
		surface_signs(p)
	match p.phase:
		"idle":idle_ui(p)
		"wait","bite":waiting(p)
		"fight":fight(p)
		"landed":choice(p)
	if p.paused:pause(p)

func knows_creek(p):
	return bank and p.life.assist and p.game.bay.ducks.read_water(p.game,p.location.get("name",""))

func feeding_lure(p):
	if not knows_creek(p):return -1
	var best=-1
	var weight=.28
	for i in p.sport.schools.size():
		var f=p.sport.schools[i]
		if f.feeding>weight:
			best=i
			weight=f.feeding
	return best

func surface_signs(p):
	var s=p.sport
	var show=feeding_lure(p) if p.phase=="idle" and not p.thumb_cast else -1
	for i in s.schools.size():
		var f=s.schools[i]
		var age=s.time-f.scared
		var start=project(f.pos)
		if age<.83:
			# A short wake travels behind the fish that fled the splash.
			var k=1.-age/.83
			for j in 4:
				var pt=start+Vector2(-f.face*(13.+j*9.),(j%2-.5)*11.)
				p.draw_circle(pt,2.5+k*3.,Color(WHITE,k*.88))
		if f.feeding<.06:continue
		var front=project((f.pos+Vector2(f.face*.052,0.)).clamp(Vector2.ZERO,Vector2.ONE))
		if not Rect2(13,163,1254,342 if not bank else 379).has_point(front):continue
		if show==i:
			var tag=front+Vector2(0,48. if front.y<238 else -56.)
			if tag.distance_to(project(s.aim))<49.:tag.x+=73. if tag.x<640 else -73.
			p._dot(tag.x,tag.y,28,DEEP)
			p._dot(tag.x,tag.y,25,AMBER if s.bait==i else FOAM)
			lure(p,tag.x,tag.y,i)
		p.draw_set_transform(front,0.,Vector2(1.,.56))
		for j in 2:
			var a=fmod(s.time*1.2+j*.5,1.)
			var r=6.+25.*a
			var opacity=(1.-a)*f.feeding
			p.draw_arc(Vector2.ZERO,r,0.,TAU,26,Color(DEEP,.39*opacity),5.,true)
			p.draw_arc(Vector2.ZERO,r,0.,TAU,26,Color(WHITE,opacity),2.8,true)
		p.draw_set_transform(Vector2.ZERO)
		for j in 3:
			var t=fmod(s.time*.89+j*.3333,1.)
			var pt=front+Vector2(sin(j*3.7+s.time*4.)*9.,-t*27.)
			p.draw_circle(pt,3.6-t*1.7,Color(WHITE,sin(PI*t)*f.feeding),false,1.9,true)

func chip(p,id,x,w,label,light=false):
	p.zones[id]=Rect2(x,10,w,65)
	var bg=Color("356756") if id==p.hot or id==p.pressed else Color("235650")
	if light:bg=AMBER if id==p.hot else PAPER
	p._card(x,13,w,59,bg,24)
	p._text(x,42,w,label,22,SEA if light else WHITE,true,true)

func main(p,title,sub,bg=SEA,ink=WHITE):
	p.zones["cast"]=Rect2(928,579,321,193)
	p._card(929,585,317,187,Color("c9ae7c"),37)
	var y=588 if p.pressed=="cast" else 579
	p._card(929,y,317,187,bg.lightened(.07) if p.hot=="cast" else bg,37)
	p._text(948,y+71,277,title,37,ink,true,true)
	p._text(945,y+131,285,sub,20,FOAM if ink==WHITE else SEA,true)

func idle_ui(p):
	var s=p.sport
	if p.thumb_cast:
		var flow="向右" if s.drift_sign>0. else "向左"
		var level="深水" if s.aim.y<.346 else ("中层" if s.aim.y<.673 else "浅滩")
		p._text(41,570,849,level+"   ·   水流"+flow+"   ·   拖动瞄准鱼影前方，松开抛竿",25,SEA,false,true)
		p._card(36,613,517,136,RED if p.thumb_cancel else Color("fef6e6ed"),24)
		p._text(49,680,486,"松开取消" if p.thumb_cancel else "滑到这里取消",25,WHITE if p.thumb_cancel else SEA,true,true)
		p._card(568,613,326,136,Color("153f3bdc"),24)
		lure(p,629,679,s.bait)
		p._text(675,679,190,s.BAITS[s.bait],29,AMBER,true,true)
		main(p,"取消" if p.thumb_cancel else "松开抛竿","原落点不变" if p.thumb_cancel else "继续拖动可微调",RED if p.thumb_cancel else SEA)
		var delta=p.last_grip-p.thumb_origin
		if delta.length()>10.:
			var pos=p.thumb_origin+delta.limit_length(96.)
			p.draw_line(p.thumb_origin,pos,Color("e8fff6ad"),9.,true)
			p.draw_circle(pos,24.,Color("fff1b8da"))
		return
	var cue="点水面选落点，瞄准鱼影前方" if p.touch_ui else "点水面或用方向键瞄准鱼影前方"
	if not p.life.assist:cue="抛到鱼头前方，砸中鱼会惊走它。冒泡时更容易引鱼"
	elif s.casts>0:cue="留意成串的水泡，那条鱼正出来觅食"
	if knows_creek(p):cue="看气泡旁的鱼饵图案，换好饵再瞄准鱼头前方"
	if p.remaining>0:cue=p.toast
	elif (p.location.get("far",false) or (bank and bank.field.adjusted)) and s.casts==0:cue="水面太远，已选附近能抛到的位置。还可以移动落点"
	p._text(40,570,860,cue,27,p.RED if p.error and p.remaining>0 else SEA,false,true)
	for i in 3:
		var x=39+i*290
		var key="lure"+str(i)
		var selected=s.bait==i
		p.zones[key]=Rect2(x,614,271,132)
		p._card(x,620,271,132,Color("e5ce99"),25)
		p._card(x,614,271,132,SEA if selected else (p.HAZE if p.hot==key else WHITE),25,SEA if selected else Color("ebd4a2"),2)
		p._dot(x+53,680,36,Color("fbdf9c") if selected else Color("e2efd3"))
		lure(p,x+53,680,i)
		p._text(x+107,658,143,s.BAITS[i],26,AMBER if selected else SEA,false,true)
		p._text(x+107,704,149,s.HABIT[i],18,WHITE if selected else Color("476858"))
	main(p,"抛  竿",("按住拖动，松手抛竿" if bank else "留意浮漂动静") if p.touch_ui else "空格抛竿  ·  1–3 换饵")

func lure(p,x,y,n):
	if n==0:
		for d in [-1.,1.]:
			p._stroke(x-7,y+18,x+1,y-4,3,Color("577139"))
			p._leaf(x+d*10,y-4,d*.99,12,Color("509351"))
		p._dot(x-8,y+8,7,Color("b76c2b"))
		p._dot(x-5,y+5,4,AMBER)
	elif n==1:
		for i in 6:
			var v=Vector2.from_angle(-2.55+i*.57)
			p._dot(x+v.x*18,y+v.y*14,10.-i,Color("e56d43") if i%2==0 else ORANGE)
		p._dot(x-17,y-9,2.8,SEA)
		p._stroke(x-18,y-13,x-24,y-24,2,Color("a74737"))
		p._stroke(x+14,y+8,x+5,y+17,5,Color("df5941"))
		p._stroke(x+14,y+8,x+22,y+17,5,Color("df5941"))
	else:
		p._stroke(x-14,y+13,x+14,y-13,7,SEA)
		p._stroke(x-9,y+9,x+10,y-10,19,Color("369d94"))
		p._stroke(x-6,y+3,x+6,y-9,5,WHITE)
		p._spark(x+18,y-19)
		p._dot(x-14,y+13,5,Color("d95d32"))

func waiting(p):
	var s=p.sport
	var bite=p.phase=="bite"
	var found=s.target>=0
	var lead="浮漂沉了，快提竿！" if bite else ("它在试饵，还没咬住" if found else ("轻点附近水面，逗鱼靠近" if s.age>=.65 else "鱼线正在展开"))
	if not bite:
		if found and s.feeding_bite:lead="鱼正在追饵，等浮漂沉下去"
		elif not found and s.time<s.scattering_until:lead="水花惊动了鱼，等它游开再逗饵"
	p._text(46,598,836,lead,32,SEA,false,true)
	if bite:
		bar(p,47,653,814,26,1.-s.bob/s.window,ORANGE)
		p._text(47,721,835,"立刻点右边提竿。上钩后，按住收线、松开卸力。",22,SEA)
		main(p,"提  竿","现在！" if p.touch_ui else "按空格",AMBER,SEA)
	else:
		p._text(46,661,850,"轻点只是试探，听到双响、看见「!」再提竿。",24,SEA)
		p._text(46,722,823,"过早收线会惊走鱼。换个落点可以再抛。",21,Color("56715e"))
		main(p,"收回鱼线","还没咬钩",Color("537970"))

func bar(p,x,y,w,h,value,c):
	p._card(x,y,w,h,Color("d7d7b7"),int(h*.5))
	if value>.001:p._card(x,y,maxf(h,w*clampf(value,0.,1.)),h,c,int(h*.5))

func fight(p):
	var s=p.sport
	var slack=s.escape_time>.42
	var red=s.stress>.75
	var let_go=s.rush or s.warning or red
	var cue="线快松了，快收线" if slack else ("鱼在冲刺，松开！" if s.rush else ("鱼要发力了，松开" if s.warning else ("线太紧了，先松开" if red else "趁现在，按住收线")))
	var steering=s.rush or s.warning
	if steering and not s.attempted:
		var dir="向左" if s.dart>0. else "向右"
		cue="松开卸力，或"+(dir+"滑动收线键" if p.touch_ui else "按"+dir+"键")+"带回鱼"
	elif s.sweep_fx>0.:cue="带回来了！  巧劲 × %d"%s.sweep_count
	elif s.sweep_fx<0.:cue="顺着鱼跑了，松开卸力"
	p._text(39,574,700,cue,29,p.RED if let_go or slack else SEA,false,true)
	p._text(714,574,155,"%d %%"%roundi(s.progress*100.),24,SEA,true,true)
	p._text(42,642,144,"收线进度",21,SEA)
	bar(p,178,630,702,24,s.progress,p.TEAL)
	p._text(42,719,139,"鱼线张力",21,SEA)
	p._card(178,702,702,34,Color("aad1d2"),17)
	p.draw_rect(Rect2(248,702,435,34),Color("75ce98"))
	p.draw_rect(Rect2(683,702,71,34),Color("f5bb61"))
	p._card(751,702,129,34,RED,17)
	p.draw_rect(Rect2(750,702,46,34),RED)
	p._text(786,719,87,"断线",17,DARK,true,true)
	var x=178+702*s.stress
	p._card(x-9,692,18,54,SEA,9,WHITE,3)
	if steering and not s.attempted:
		var guide=("松开或左滑" if s.dart>0. else "松开或右滑") if p.touch_ui else ("松开或按左键" if s.dart>0. else "松开或按右键")
		main(p,guide,"鱼正往右冲" if s.dart>0. else "鱼正往左冲",AMBER,SEA)
		return
	main(p,"快收线" if slack else ("松 开" if let_go else ("收线中" if s.reeling else "按住收线")),"冲刺时松手" if p.touch_ui else "长按空格，冲刺时松开",AMBER if let_go else SEA,SEA if let_go else WHITE)

func choice(p):
	var id=p.last_species
	var r=p._left()
	p._dot(123,651,90,Color("f1dea6"))
	p._dot(123,651,81,WHITE)
	Art.fish(p,124,652,id,2.24)
	p._text(240,589,528,("完美提竿   /   " if p.last_perfect else "")+p.catch_note+("    ·    巧劲 × %d"%p.sport.sweep_count if p.sport.sweep_count else ""),24,p.TEAL,false,true)
	p._text(238,649,532,p.FISH[id][0]+"    %d 厘米"%p.caught_length,34,SEA,false,true)
	p._text(240,711,506,p.FISH[id][2],20,p.MUTE)
	if p.remaining>0:p._text(240,763,530,p.toast,19,p.RED,false,true)
	if r>0:p._pill("keep",785,566,444,85,"收进鱼篓    ·    鲜鱼 +1",true,26)
	else:p._text(777,604,459,"今日鱼篓已满，还可以放流",23,SEA,true,true)
	p._pill("release",785,673,444,84,"放回水中    ·    记入图鉴",r==0,24)

func pause(p):
	p.zones.clear()
	p.draw_rect(Rect2(0,0,1280,800),Color("082625b4"))
	p._card(318,198,644,406,PAPER,39)
	p._text(364,263,552,"暂时歇一会儿",33,SEA,true,true)
	p._text(365,332,550,"离开会放弃这次尚未入册的钓获" if p.phase=="landed" else "鱼在等你。退出不消耗鱼篓名额。",22,SEA,true)
	p._pill("pause",368,389,544,78,"继续",true,26)
	p._pill("abort",368,489,260,75,"重新选点",false,22)
	p._pill("close",650,489,262,75,"离开水边",false,22)


func chip_top(p):
	p.zones["watch"]=Rect2(848,95,199,66)
	p._card(853,103,189,51,Color("163b39e8"),23,AMBER)
	var label="观鸟" if bank.album.bird else "寻白鹭"
	if not p.touch_ui:label+="  B"
	p._text(853,128,189,label,21,AMBER,true,true)
	p.zones["perspective"]=Rect2(1057,96,186,64)
	p._card(1063,103,178,51,Color("163b39e8"),23,FOAM)
	p._text(1063,128,178,"回到侧面" if bank.top_view else ("俯视水面" if p.touch_ui else "俯视水面  V"),20,WHITE,true,true)

func world_view(p):
	var s=p.sport
	var mark=bank.project(s.aim)
	if p.phase=="idle" and p.trophy<.52:
		var r=27.+2.*sin(p.elapsed*4.2)
		if (p.aiming or bank.lift>.9) and bank.intro>=.98:
			var path=PackedVector2Array([bank.project(Vector2.ZERO),bank.project(Vector2.RIGHT),bank.project(Vector2.ONE),bank.project(Vector2.DOWN)])
			p.draw_colored_polygon(path,Color("82f7ed1e") if p.aiming else Color("82f7ed09"))
			path.append(path[0])
			p.draw_polyline(path,Color("ffedbbad") if p.aiming else Color("ffedbb50"),2.4 if p.aiming else 1.5,true)
		var tip=bank.cam.unproject_position(bank.actor.rod_tip) if bank.actor else mark
		var steps=clampi(int(tip.distance_to(mark)/17.),4,35)
		for i in range(1,steps):
			var u=float(i)/steps
			var pt=tip.lerp(mark,u)-Vector2(0.,sin(PI*u)*34.)
			if pt.distance_to(mark)>38.:
				p.draw_circle(pt,3.1,Color("133434ac"))
				p.draw_circle(pt,1.95,WHITE)
		p.draw_set_transform(mark,0.,Vector2(1.,.78))
		p.draw_arc(Vector2.ZERO,r+1.,0,TAU,42,DEEP,5.,true)
		p.draw_arc(Vector2.ZERO,r,0,TAU,42,AMBER,3.1,true)
		for i in 4:
			var dir=Vector2.from_angle(PI*.5*i)
			p.draw_line(dir*(r-6.),dir*(r+8),DEEP,6.,true)
			p.draw_line(dir*(r-5.),dir*(r+8),WHITE,3.,true)
		p._dot(0,0,6,SEA)
		p._dot(0,0,4,AMBER)
		p.draw_set_transform(Vector2.ZERO)
	if p.phase=="bite":
		var pos=mark-Vector2(0,75+4*sin(p.elapsed*17.))
		p._dot(pos.x,pos.y,32,SEA)
		p._dot(pos.x,pos.y,28,AMBER)
		p._text(pos.x-27,pos.y,54,"!",34,SEA,true,true)
		p.draw_arc(pos,38.,-PI*.5,-PI*.5+TAU*(1.-s.bob/s.window),40,WHITE,4.,true)
	elif p.phase=="fight" and (s.warning or s.rush) and not s.attempted:
		var pos=mark-Vector2(0,70)
		var v=Vector2(-s.dart,0)
		p._card(pos.x-50,pos.y-22,100,44,SEA,20,AMBER,2)
		for i in [-1,0,1]:
			var tip=pos+v*(i*20.+7.)
			for dir in [-1,1]:p.draw_line(tip,tip-v*12+Vector2(0,dir*10),AMBER,4.6,true)
	elif p.phase=="landed" and bank.actor:
		var pos=bank.cam.unproject_position(bank.actor.prize_pos)
		for i in 6:
			var dir=Vector2.from_angle(i*TAU/6.+p.elapsed*.6)
			var sparkle=pos+dir*Vector2(121.,82.)
			if fmod(i+p.elapsed*3.,3.)>.8 and sparkle.y<520:p._spark(sparkle.x,sparkle.y)
	p._card(21,10,635 if p.phase=="idle" else 1229,66,Color("0e3837ef"),29)
	if p.phase=="idle":
		p._card(23,541,884,58,Color("fffaebf2"),26,PAPER,2)
	else:
		p._card(19,533,1241 if p.phase=="landed" else 890,241,Color("fff6dff8"),35,WHITE,3)
