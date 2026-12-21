extends Control
# Five envelopes. The kitchen ledger and the berth chart are two ways to
# deliver the same mail. Each uses the symbols already cut into the old ticket.
signal finished(result)
var game
var mode=0
const ART=preload("res://boat_stub_art.gd")
const EXIT=Rect2(1052,39,159,62)
const NEXT=Rect2(789,642,392,85)
const TARGET=Vector2(867,354)
const INK=Color("244638")
const RED=Color("a04224")
const GREEN=Color("205849")
const CREAM=Color("fff1cc")
const STOPS=["石阶","水尺","芦荡","灯亭","木桥"]
const LOGS=[
	["下雨的时候，把包裹搁在","石阶最上面那一级。","今年换了新帆，还是青的。"],
	["鱼晾在船尾，别碰翻了。","船头拴在水尺旁边。","银亮的鱼鳞要晒三天。"],
	["我家朝芦荡开了个窗。","天一暖和，风就把芦花","全吹进了被窝。"],
	["灯亭下边数第二个桩子。","甲板上有一弯月牙，","我女儿亲手漆的。"],
	["过木桥的时候抬头看。","屋檐上那两只雁，","都是我爹削的。"]]
const BERTH=[3,0,4,2,1]
const ORDER=[2,0,4,1,3]
var a=ART.new()
var done=[]
var cursor=0
var keyboard=false
var hand=-1
var pick=-1
var p=Vector2.ZERO
var timer=0.
var t=0.
var warn=""
var misses=0
var closing=false
var clock=0.

func _ready():
	size=Vector2(1280,800)
	mouse_filter=MOUSE_FILTER_STOP
	a.c=self
	var board=ColorRect.new()
	board.size=size
	board.material=ART.mat(ART.TABLE)
	board.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(board)
	board.show_behind_parent=true
	set_process_input(true)

func id(i):
	return BERTH[i] if mode else i
func center(i):
	return Vector2(224+208*i,620 if not mode else 604+24*sin(i*1.63))
func wanted():
	return ORDER[mini(done.size(),4)]
func correct():
	return BERTH.find(wanted()) if mode else wanted()
func end(ok):
	if closing:return
	closing=true
	set_process_input(false)
	finished.emit({"choice":mode,"day":game.day,"misses":misses,"sent":done.duplicate()} if ok else {})
func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:hand=-1;pick=-1
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():end(false)

func _process(dt):
	t+=dt
	clock+=dt
	if timer>0:
		timer=maxf(0.,timer-dt)
		if timer==0:
			done.append(wanted())
			clock=0.
			if done.size()<5:
				for i in 5:
					if id(i) not in done:
						cursor=i
						break
	queue_redraw()

func _input(e):
	if closing or not visible:return
	if e is InputEventKey and e.pressed and not e.echo:
		keyboard=true
		if e.keycode==KEY_ESCAPE:end(false)
		elif timer==0 and hand<0:
			if e.keycode in [KEY_LEFT,KEY_RIGHT]:
				for i in 5:
					cursor=posmod(cursor+(1 if e.keycode==KEY_RIGHT else -1),5)
					if id(cursor) not in done:break
			elif e.keycode in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]:
				if done.size()==5:end(true)
				else:stamp(cursor)
			elif e.keycode>=KEY_1 and e.keycode<=KEY_5 and done.size()<5:stamp(e.keycode-KEY_1)
		get_viewport().set_input_as_handled()
		return
	if not (e is InputEventMouseButton or e is InputEventMouseMotion or e is InputEventScreenTouch or e is InputEventScreenDrag):return
	var finger=e.index if e is InputEventScreenTouch or e is InputEventScreenDrag else 99
	if hand>=0 and finger!=hand:return
	get_viewport().set_input_as_handled()
	if e is InputEventScreenTouch and e.canceled:hand=-1;pick=-1;return
	keyboard=false
	p=e.position
	if e is InputEventMouseMotion or e is InputEventScreenDrag:return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
	if e.pressed:
		if EXIT.has_point(p):end(false);return
		if done.size()==5:
			if NEXT.has_point(p):end(true)
			return
		if timer>0:return
		for i in 5:
			if center(i).distance_to(p)<96 and id(i) not in done:
				hand=finger
				cursor=i
				pick=i
				warn=""
				break
	elif finger==hand:
		hand=-1
		if pick>=0 and (p.distance_to(center(pick))<76 or Rect2(518,140,646,315).has_point(p)):stamp(pick)
		pick=-1

func stamp(i):
	if timer>0 or id(i) in done:return
	cursor=i
	if i!=correct():
		misses+=1
		warn="再听一遍船上的话，找找「"+(STOPS[wanted()] if mode else a.NAMES[wanted()])+"」。"
		return
	warn=""
	timer=.6
	game.sounds.play("ding" if done.size()==4 else "coin")

func _mark(pos,i,k,col):
	draw_set_transform(pos,-.091,Vector2.ONE*k)
	a.seal(i,.78,true,col)
	a.label(0,20,a.NAMES[i],23,col,true,true)
	a.arc(0,0,61.5,0,PI,col,3.)
	a.arc(0,0,55.,0,PI,col,1.6)
	draw_set_transform(Vector2.ZERO)

func chart(i):
	# Five miniature shore landmarks above the actual berths.
	match i:
		0:
			for j in 4:a.box(-42+j*9,-34+j*14,84-j*12,12,"edd7a4" if j%2 else "f7eaca",2)
		1:
			a.box(-10,-42,20,69,CREAM,2)
			for j in 6:a.box(-10,-37+j*10,15 if j%2 else 9,4,RED)
		2:
			for j in range(-2,3):
				a.line(j*11,19,j*16,-23+8*sin(j*5),CREAM,3)
				a.line(j*16,-21+8*sin(j*5),j*19,-33+8*sin(j*5),"f9c164",8)
		3:
			a.box(-29,-19,58,44,"edf1d2",2)
			a.box(-15,-15,30,40,"e48143",2)
			a.poly([-47,-16,0,-44,47,-16],"f2bf62")
			a.dot(0,0,10,CREAM)
		4:
			a.arc(0,32,49,PI,TAU,"f6c06c",11.)
			for j in range(-2,3):a.line(j*21,-31+4*j*j,j*21,-14+4*j*j,"edd4a2",5.)
			a.arc(0,23,54,PI+.43,TAU-.43,"fce3ba",4.)

func _draw():
	var current=wanted()
	var all=done.size()==5
	a.box(62,38,432,66,GREEN,20)
	a.label(92,69,"烤炉街     /     船屋投递簿    %d / 5"%done.size(),25,CREAM,false)
	a.box(EXIT.position.x,EXIT.position.y,159,62,"eed8af",19)
	a.label(1131,70,"收起",23,INK)
	for j in 5:
		a.dot(569+55*j,72,16,"fbbd64" if j<done.size() else "361d19")
		a.arc(569+55*j,72,14,0,TAU,"d8a465",2.)
		if j<done.size():a.line(563+55*j,72,568+55*j,78,INK,3);a.line(568+55*j,78,576+55*j,65,INK,3)
	# Stitched notebook with five dated scraps.
	a.box(70,153,396,326,"3217148f",13)
	a.box(74,133,390,336,"24574e",12)
	a.box(83,139,372,318,"d39750",9)
	a.box(83,137,369,311,"ffedc3",7)
	for j in 6:a.line(113,229+j*39,422,229+j*39,"d9bb8c",1.)
	for j in 7:
		a.dot(101,165+j*42,6,"81572e")
		a.box(68,161+j*42,35,9,"d3a247",4)
	a.label(134,182,"何满的送餐簿",28,RED,false,true)
	for j in 3:a.label(133,245+j*39,LOGS[current][j],22,INK,false)
	a.label(135,406,"按泊位画图" if mode else "照船记盖印",20,GREEN,false,true)
	for j in 4:
		var x=510+j*4
		a.box(x,157-j*6,657,311,"81492a" if j==0 else "d7aa70",5)
	a.box(522,130,657,308,"fce4ae",5)
	for j in 22:
		a.line(538+j*29,137,549+j*29,150,"b54a32" if j%2 else GREEN,6)
		a.line(538+j*29,417,549+j*29,430,"b54a32" if j%2 else GREEN,6)
	a.label(572,194,"下湾   /   水上人家",26,INK,false,true)
	var known=(int(game.story.get("ferry",{}).get("met",0)) & (1<<current))!=0
	a.label(571,234,("曾靠过的船   ·   "+a.NAMES[current]+"   /   "+STOPS[current]) if known else "请转交给船主本人",21,"806345",false)
	a.line(575,277,998,277,"b1925d",1.6)
	a.line(575,330,780,330,"b1925d",1.6)
	a.label(576,364,"风栖邮局   ·   叶舟",19,RED,false)
	a.box(1035,165,103,121,CREAM)
	a.box(1043,173,87,105,"29776b",1)
	a.dot(1099,200,15,"ffd075")
	a.poly([1044,206,1071,221,1128,239,1128,250,1044,250],"99c8a6")
	for j in 5:a.line(1048,248+j*6,1124,248+j*6,"76bcb0",2)
	a.label(1061,189,"08",17,CREAM)
	var glow=timer/.6
	if timer>0 or all:
		if mode:
			a.label(868,305,STOPS[current],22,RED)
			a.line(806,356,925,356,RED,2.)
			a.line(867,329,867,391,RED,2.)
			a.arc(867,356,23,0.,TAU,RED,4.)
			a.dot(867,356,7,RED)
		else:_mark(TARGET,current,.93,RED)
		if glow>0:a.arc(867,354,50+(1.-glow)*64,0,TAU,Color(.72,.24,.08,glow),3.)
	else:
		for j in 24:a.arc(867,354,62+2*sin(t*4),TAU*j/24.,TAU*(j+.55)/24.,"b99867")
		a.label(867,355,"泊位" if mode else "船记",21,"9c6c34")
	if all:
		a.box(67,506,1140,249,"164138",27)
		for i in 5:
			a.box(109+i*134,546,113,148,"f4dfac",6)
			_mark(Vector2(165+i*134,608),i,.7,RED)
			a.label(165+i*134,670,STOPS[i],18,INK)
		a.label(980,574,"五封信都有去处了。",25,CREAM)
		a.box(789,642,392,85,"ffd381",21)
		a.label(985,684,"封袋寄出",28,GREEN,true,true)
		return
	a.box(68,508,1144,227,"30170fac",26)
	a.box(75,500,1130,224,"215a52" if mode else "533425",25)
	if mode:
		for j in 38:
			var x=112+(j*391)%1021
			var y=568+(j*137)%120
			a.line(x,y,x+20,y,"85d4c1",1.)
	for i in 5:
		var at=center(i)
		var active=id(i) not in done
		var chosen=cursor==i and active and (keyboard or pick==i)
		var assist=i==correct() and (clock>9 or warn!="")
		if assist or chosen:
			if mode:a.box(at.x-82,at.y+22,164,56,"fff2c6" if assist else "d6aa68",20)
			else:a.arc(at.x,at.y,84,0,TAU,"fad079" if assist else "ead1a9",4 if assist else 2)
		if not active:
			a.dot(at.x,at.y,67,"301e16a0")
			a.label(at.x,at.y,"已写",24,"d8b78b")
		elif mode:
			draw_set_transform(at)
			a.box(-74,29,148,43,"ffde95",15)
			chart(id(i))
			a.label(0,50,STOPS[id(i)],22,GREEN,true,true)
			draw_set_transform(Vector2.ZERO)
		else:
			a.dot(at.x,at.y+8,71,"251713")
			a.dot(at.x,at.y+3,71,"b5743d")
			a.dot(at.x,at.y,69,"ffdd99" if chosen else "f3d5a7")
			_mark(at,id(i),1.,RED if chosen else INK)
	if pick>=0:
		a.dot(p.x,p.y,68,CREAM)
		if mode:a.label(p.x,p.y,STOPS[id(pick)],24,GREEN)
		else:_mark(p,id(pick),1.,RED)
	for j in 5:
		if (int(game.story.get("ferry",{}).get("met",0)) & (1<<id(j))) and not id(j) in done:
			var loc=center(j)
			a.dot(loc.x+67,loc.y-51,15,"ffd275")
			a.label(loc.x+67,loc.y-51,"✓",19,GREEN)
	a.label(640,762,warn if warn else ("左右选择，回车确认。也可以直接按 1 到 5。" if keyboard else ("点一下岸标，或把它拖到信封上。" if mode else "读左页的留言，点一下对应的船记，或拖到信封上。")),22,CREAM)

