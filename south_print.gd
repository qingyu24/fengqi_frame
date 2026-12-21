extends "res://conversation_page.gd"
# The card is a small, editable list of stamp positions, never a screenshot.
const Boat=preload("res://launch_lights.gd")
const KEY="south_print"
const SEA=Color("174e4d")
const GOLD=Color("ffd071")
const RED=Color("ac412b")
const PAPER=Color("fff5db")
const FIELD=Rect2(124,171,738,410)
const STAMPS=["归鸟","客船","浮灯"]
var marks=[]
var kind=1
var preview=false
var confirm=false
var notice=""
var shade=0
var point=Vector2.ZERO

static func pending(g):
	return g.story.m==3 and g.day<g.story.sleep_until and g.clock<Boat.CAST_OFF and not Boat.answered(g)

static func point_at():
	return {"target":"south_print","zone":"F","pos":Vector3(-3.47,0,4.16),"title":"南栈道岸灯","node":null,"npc":null}

static func route(g):
	if Boat.reach(g.bay):show_card(g,false)
	else:g.bay.mark_point(point_at())

static func show_card(game,view):
	if game.locked or (not view and not Boat.reach(game.bay)):return
	var book=game.book
	book.wipe()
	book.page=153
	var v=load("res://south_print.gd").new()
	book.root.add_child(v)
	v.start(book,view)

func start(book,view):
	b=book
	g=b.game
	preview=view
	size=Vector2(1280,800)
	var saved=g.story.get(KEY,{})
	marks=saved.get("marks",[]).duplicate(true)
	shade=int(saved.get("shade",0))
	layout()

func layout():
	zones={"close":Rect2(1032,81,132,61)}
	if confirm:
		zones.cancel=Rect2(145,630,249,73)
		zones.wait=Rect2(419,630,720,73)
	elif preview:
		zones.go=Rect2(917,606,235,77)
	else:
		zones.canvas=FIELD
		for i in 3:zones["ink"+str(i)]=Rect2(907,200+i*84,241,73)
		zones.tint=Rect2(906,467,121,67)
		zones.undo=Rect2(1035,467,119,67)
		zones.keep=Rect2(123,622,318,75)
		if g.clock<18.:zones.later=Rect2(461,622,400,75)
	queue_redraw()

func hit(at):
	var key=super.hit(at)
	if key=="canvas":point=at
	return key

func leave():
	dispose()
	b.close()

func back():
	if confirm:
		confirm=false
		layout()
	else:leave()

func act(key):
	if not live or not zones.has(key):return
	if key.begins_with("ink"):
		kind=int(key.right(1))
		notice=""
		queue_redraw()
		return
	match key:
		"close":leave()
		"go":
			leave()
			route(g)
		"tint":shade=1-shade
		"undo":
			notice=""
			if not marks.is_empty():marks.pop_back()
		"canvas":
			if marks.size()>=12:notice="已盖满，撤一枚再试"
			else:
				var p=point.clamp(FIELD.position+Vector2(60,42),FIELD.end-Vector2(60,42))
				marks.append([kind,roundi(p.x),roundi(p.y)])
				notice=""
				g.sounds.play("hoe",-17.,1.43)
		"later":
			confirm=true
			notice=""
			layout()
		"cancel":
			confirm=false
			layout()
		"keep","wait":commit(key=="wait")
	queue_redraw()

func commit(wait_for_boat):
	if preview or not Boat.reach(g.bay) or (wait_for_boat and (not confirm or g.clock>=18.)):return
	var previous=g.story.get(KEY)
	var hour=g.clock
	g.story[KEY]={"marks":marks.duplicate(true),"shade":shade,"day":g.day}
	if wait_for_boat:g.clock=18.
	if not g.save_game():
		g.clock=hour
		if previous==null:g.story.erase(KEY)
		else:g.story[KEY]=previous
		notice="存档失败，时间和原画未改"
		confirm=false
		layout()
		return
	if wait_for_boat and hour<17.5:g.bay.residents.settle_after_wait(g.bay)
	leave()
	g.say("画收好了。蓝帽子举灯时，你也可以回一盏。" if wait_for_boat else "明信片已收好，打开路笺可重看")

func stamp(k,x,y):
	draw_set_transform(Vector2(x,y),0.)
	match int(k):
		0:
			for j in 3:
				var p=Vector2([0,-36,34][j],[0,18,-14][j])
				for s in [-1,1]:draw_arc(p+Vector2(9*s,3),10,PI+.31,TAU-.31,12,(Color("ffedbc") if (shade==1 and x<870) or (x>870 and kind==0) else Color("293f54")),3.5,true)
		1:
			_shape([-55,5,54,5,37,24,-32,24],Color("542f30"))
			_stroke(-52,6,50,6,5,GOLD)
			_card(-35,-18,51,22,RED,3)
			for j in 3:_card(-30+15*j,-15,10,14,Color("ffe791"),2)
			_card(-40,-23,61,6,SEA,3)
			_stroke(26,1,26,-34,3,SEA)
			_shape([26,-34,48,-29,26,-23],Color("ee6437"))
			for j in 3:_stroke(-26+j*7,28+j*5,22-j*5,28+j*5,2.5,PAPER)
		2:
			_dot(0,-4,32,Color("ffb43544"))
			_card(-18,-25,36,42,Color("ee571b"),14)
			_card(-11,-23,22,38,GOLD,10)
			for dy in [-26,16]:_card(-13,dy,26,6,RED,2)
			_stroke(-22,22,22,22,5,SEA)
			_stroke(-11,30,11,30,3,GOLD)
	draw_set_transform(Vector2.ZERO)

func picture():
	var night=shade==1
	var high=Color("293963" if night else "e97453")
	var low=Color("9a7793" if night else "ffda8b")
	for j in 64:draw_rect(Rect2(124,171+4*j,738,5),high.lerp(low,j/64.))
	_dot(645,306,67,Color("fff1c0"))
	if night:
		for j in 19:
			var p=Vector2(154+(j*121)%674,190+(j*67)%96)
			if p.distance_to(Vector2(645,306))>79:_spark(p.x,p.y)
		for j in 111:
			var v=j-55.
			var half=sqrt(56.*56.-v*v)
			draw_rect(Rect2(669-half,284+v,half*2,1.3),high.lerp(low,floor((113.+v)/4.)/64.))
	else:
		for p in [[188,257,161],[243,247,87],[701,308,127],[594,338,167]]:_card(p[0],p[1],p[2],12,Color("fff0c8bb"),6)
	_shape([124,384,210,342,272,361,396,302,480,361,534,339,628,389,771,325,862,349,862,440,124,440],Color("51657a"))
	_shape([124,337,205,397,295,414,400,384,540,426,692,401,788,360,862,333,862,438,124,438],SEA)
	for j in 20:
		var x=137+j*33+int(7*sin(j*4.))
		var top=372+int(18*sin(j*1.12))
		if x<380 or x>706:
			_shape([x-13,410,x,top-14,x+13,410],Color("193e43"))
	for j in 6:
		var x=195+j*41
		var y=372+int(16*sin(j))
		_card(x,y,39,40,Color("bf6348"),2)
		_shape([x-4,y,x+19,y-19,x+42,y],Color("263f4a"))
		for dx in [7,24]:_card(x+dx,y+10,8,12,GOLD,1)
	for j in 43:draw_rect(Rect2(124,411+4*j,738,4),Color("527b8b" if night else "74b3a7").lerp(Color("144558"),j/43.))
	for j in 76:
		var x=149+j*103%669
		var y=419+j*53%151
		_stroke(x,y,x+11+j%24,y,2,Color("fff6cb66"))
	for j in 15:
		var x=646+sin(j*4.7)*19
		_stroke(x-60+j*3,418+j*10,x+44-j*2,418+j*10,4,Color("ffe397bb"))
	for j in 6:
		var x=200+41*j
		for m in 4:_stroke(x+m*2,415+m*7,x+18-m*2,415+m*7,2,Color("ffdc8988"))
	for j in 2:
		var x=815+j*32
		_card(x,506+j*14,12,75-j*14,Color("473131"),3)
		draw_arc(Vector2(x+5,499+j*14),8,PI,TAU,12,PAPER,3.,true)
	_stroke(822,505,851,518,3,GOLD)
	for mark in marks:stamp(mark[0],mark[1],mark[2])

func _draw():
	_card(80,53,1120,691,PAPER,39,GOLD,3)
	_text(121,110,504,"南栈道的明信片",35,SEA,false,true)
	_text(560,111,414,"第 %d 天   /   浮灯渡口"%int(g.story.get(KEY,{}).get("day",g.day) if preview else g.day),22,RED,true)
	_card(115,162,756,428,Color("e4c998"),8)
	picture()
	if confirm:
		_text(897,271,269,"在岸边坐到 18:00？",26,SEA,true,true)
		_text(897,335,269,"时间会往前走，",22,INK,true)
		_text(897,374,269,"午间的约定可能会错过。",21,INK,true)
		_text(897,441,269,"客船 18:12 靠岸",23,RED,true)
	elif preview:
		_text(898,269,265,"一封留给自己的信",26,SEA,true,true)
		_text(895,349,270,"再去南栈道，可以添印。",20,INK,true)
		_text(125,651,732,"“闪两下，是还给我留了热的。”" if g.story.has(Boat.KEY) else "岸灯旁的船，每晚六点十二分来。",26,RED,true)
	else:
		_text(902,171,250,"选印章，再点画面",22,SEA,true,true)
		_text(884,571,292,notice if notice!="" else "已盖 %d / 12 枚"%marks.size(),20,RED,true)
		_text(893,637,273,"收好会更新路笺里的画",19,SEA,true)
		_text(893,672,273,"点「离开」放弃本次改动",19,SEA,true)
		if g.clock>=18.:_text(462,657,395,"客船靠岸 18:12 至 18:42" if g.clock<18.7 else "明天还会有船",23,SEA,true)
	var labels={"close":"离开 ×","keep":"收好，照常走","undo":"撤一枚","tint":"换天色","later":"收好，等到傍晚","cancel":"再想想","wait":"确认收好，等到 18:00","go":"去南栈道"}
	for key in zones:
		if key=="canvas":continue
		var r=zones[key]
		var ink=key.begins_with("ink")
		var dark=key in ["wait","go","later"] or (ink and int(key.right(1))==kind)
		_card(r.position.x,r.position.y,r.size.x,r.size.y,RED if pressed==key else (SEA if dark else Color("efdcb3")),19)
		if ink:
			var k=int(key.right(1))
			stamp(k,r.position.x+68,r.get_center().y)
			_text(r.position.x+132,r.get_center().y,100,STAMPS[k],24,PAPER if dark else SEA,true,true)
		else:_text(r.position.x,r.get_center().y,r.size.x,labels[key],23,PAPER if dark else SEA,true,true)
