extends "res://conversation_page.gd"

const POST=preload("res://packet_service.gd")
const SEAL=preload("res://boat_stub_art.gd")
const FOOD=preload("res://life_art.gd")
const STOPS=preload("res://floating_letters.gd").STOPS
const PALETTE=["147775","376da1","91752f","805c8e","b84939"]
var who=0
var ready_mail=false
var cargo=[]
var visit=false
var sailing=[]
var locked=false
var at_port=false
var notice=""
var seen=[]
var index=0
var have=0
var reply={}
var reverse=false
var letter
var flip

func show_letter(book,selected,note):
	b=book
	g=b.game
	notice=note
	ready_mail=POST.inbox_ready(g)
	sailing=POST.remaining(g)
	who=selected if selected in range(5) else sailing[0]
	locked=g.story.get("ferry",{}).has("crate")
	at_port=g.bay.at_site("F")
	for i in 5:
		seen.append(POST.met(g,i))
		var btn=b.button(POST.TENDERS[i],113,169+i*85,358,76,b.TIDES.inbox.bind(b,i),false,22)
		btn.flat=true
		btn.modulate=Color(1,1,1,0)
	visit=seen[who]
	index=POST.favourite(g,who)
	cargo=POST.CARGO[POST.route(g)][index]
	have=POST.TABLE.sale(g,cargo[0])
	letter=b.label(b.TIDES.ANSWER[who] if ready_mail else "信封已经交给江渡。等明早靠岸，再来拆信吧。",536,347,603,100,23,b.INK)
	reply=g.story.get("ferry",{}).get("replies",{}).get(POST.TENDERS[who],{})
	if not reply.is_empty():
		flip=b.button("看谢笺",837,88,184,57,_flip,false,21)
		if not locked or who!=sailing[0]:_flip()
	b.button("手账",112,627,160,68,b.open_page.bind(7),false)
	if g.bay.outing.mail_ready(g) and b.TIDES.near(g,"postmark"):
		b.button("叶舟的字条",284,627,186,68,g.bay.outing.greet.bind(b),false,20)
	else:b.button("下一封",284,627,186,68,b.TIDES.inbox.bind(b,(who+1)%5),false)
	b.button("翻开船单",893,627,264,68,POST.open.bind(b))
	if ready_mail and not locked and who in sailing and who!=sailing[0] and visit:
		b.button("这趟先送"+POST.TENDERS[who],515,627,362,68,_choose.bind(g.day))
	elif ready_mail and not locked and not visit:
		if at_port:b.button("试航拜访"+POST.TENDERS[who],515,627,362,68,POST.pilot.bind(b,who))
		else:b.button("标出浮灯船",515,627,362,68,_mark_guest,false)
	elif not locked and not at_port:
		b.button("标出浮灯船",515,627,362,68,POST.mark.bind(b),false)
	else:b.label("船单已经封签" if locked else "在渡口可以装货",520,627,350,68,22,b.HINT,true)

func _choose(day):
	if not is_visible_in_tree():return
	if POST.move_first(g,who,day):
		g.sounds.play("ding")
		g.say("船单已改好，这趟先送"+POST.TENDERS[who]+"。")
		b.TIDES.inbox(b,who,"已排到这趟。去渡口封签才会扣货。")
	else:b.TIDES.inbox(b,who,"没能改动船单。原来的顺序还在。")

func _input(e):
	if not is_visible_in_tree() or not e is InputEventKey or not e.pressed or e.echo:return
	var k=e.keycode
	if k in [KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT]:
		b.TIDES.inbox(b,posmod(who+(-1 if k in [KEY_UP,KEY_LEFT] else 1),5))
	elif k>=KEY_1 and k<=KEY_5:b.TIDES.inbox(b,k-KEY_1)
	else:return
	get_viewport().set_input_as_handled()

func _draw():
	var a=SEAL.new()
	a.c=self
	_text(117,119,260,"五户回邮",35,INK,false,true)
	_text(324,121,465,POST.name_of(g)+"    /    本轮已送 %d 户"%(5-sailing.size()),21,b.HINT)
	for i in 5:
		var y=169+i*85
		var active=who==i
		var ink=Color("fff4d3") if active else INK
		_card(113,y,358,76,INK if active else Color("f2e4c7"),17)
		draw_set_transform(Vector2(155,y+38))
		for upper in [true,false]:a.seal(i,.36,upper,COIN if active else Color(PALETTE[i]))
		draw_set_transform(Vector2.ZERO)
		_text(195,y+37,60,POST.TENDERS[i],23,ink,false,true)
		_text(258,y+37,72,STOPS[i],19,ink,true)
		var flag="已送" if not i in sailing else ("认识" if seen[i] else "未访")
		if i==sailing[0]:flag="封签" if locked else "这趟"
		if not ready_mail:flag="在途"
		_card(349,y+17,104,42,Color("ffcc76") if i==sailing[0] else Color("fff5dc"),14)
		_text(349,y+38,104,flag,20,INK,true)
	_card(505,174,659,391,Color("e4cb9e"),20)
	_card(505,166,659,391,Color("fff9e9"),20)
	_postcard(a)
	_stroke(535,450,1135,450,1.6,Color("dcc69e"))
	if reverse:
		_text(542,487,584,"第 %d 天   /   %s    ·    已收 %d 金"%[reply.day,"亲手送达" if reply.hand else "江渡捎去",reply.gold],23,INK,false,true)
		_text(542,527,574,"这是最近一次按单送货的谢笺。点上方可读原信。",20,b.HINT)
	elif locked and who==sailing[0]:
		var r=g.story.ferry.crate
		_text(542,487,584,"%s × %d   ·   明早到账 %d 金"%[r.title,r.count,r.gold],23,INK,false,true)
		_text(542,527,574,"已亲手送达。" if r.get("hand",false) else "已装船。可到浮灯渡口亲自送货。",20,b.HINT)
	elif ready_mail:
		FOOD.icon(self,cargo[0],566,502,.88)
		draw_set_transform(Vector2.ZERO)
		_text(612,486,282,"%s × %d    ·    可装 %d"%[cargo[1],cargo[2],have],22,INK,false,true)
		_text(912,486,217,"按单 %d 金  含加价 12"%(cargo[3]+12),19,b.RED,true)
		_text(612,525,496,"本轮已送达。" if not who in sailing else "还差 %d 份，已扣除预留。"%(cargo[2]-have) if have<cargo[2] else "备齐了，到浮灯渡口装货。",20,b.HINT)
	else:_text(541,501,580,"明早回信里会写想吃的东西。",24,b.HINT,true)
	var hint="每轮五户各送一次。拜访过的人家可以优先送。"
	if locked:hint="货已封签，明早到账后才能改下一趟。"
	elif not who in sailing:hint="这轮送过了。等五家都收到，再来问问。"
	elif not visit:hint="到渡口试航，打过招呼后就能优先送这家。"
	elif ready_mail and who==sailing[0]:hint="这趟送"+POST.TENDERS[who]+"。按信里备货多收 12 金。"
	if not ready_mail:hint="明早再来拆信。"
	_text(512,592,649,notice if notice else hint,21,b.RED if notice else b.TEAL,true)
	a.c=null

func _postcard(a):
	draw_set_transform(Vector2(522,181))
	var tint=PALETTE[who]
	var sea=["337e86","477599","45806f","645f93","447684"][who]
	var sky=["83ced1","9bd0d7","f5c281","494878","f39a74"][who]
	a.box(0,0,625,157,sky,13)
	a.dot(116,47,30,"ffebaa")
	if who==3:a.dot(128,36,26,sky)
	for j in 4:
		var x=200+j*88
		a.box(x,23+j%2*17,62,9,"ffefce99",5)
		a.dot(x+27,21+j%2*17,10,"ffefce99")
	for i in 13:
		var x=i*50
		a.poly([maxi(0,x-46),95,x,60+18*sin(i*1.87),mini(625,x+40),95],"537f7c")
	a.box(0,90,625,67,sea,9)
	for i in 50:
		var x=8+i*73%572
		var y=96+i*29%54
		a.line(x,y,x+10+i%25,y,"fff4bc66",2)
	a.poly([160,106,390,106,364,126,191,126],"653932")
	a.box(172,102,206,8,"f7c574",3)
	a.box(204,59,132,44,"ffe4ab",2)
	for j in 4:
		a.box(214+j*31,69,20,26,tint,2)
		a.box(217+j*31,72,14,18,"ffbc5a",1)
	a.poly([185,64,213,32,327,32,352,64],tint)
	a.line(185,64,352,64,"5c3828",5)
	a.line(363,26,363,103,"693f2a",5)
	a.poly([363,28,406,37,363,47],tint)
	match who:
		0:
			for i in 4:a.box(2,90+i*14,52+23*i,14,"c7996b" if i%2 else "f4d9a1",3)
		1:
			a.box(47,37,17,102,"fff1c7",3)
			for i in 5:a.box(47,42+i*19,17,9,"c24b32")
		2:
			for i in 11:
				var x=9+i*12
				var y=86+23*sin(i*2.)
				a.line(x,152,x+9,y,"e1c864",4)
				a.line(x+9,y,x+13,y-14,"fff1c7",7)
		3:
			a.box(48,62,8,70,"593b32")
			a.box(34,48,35,32,"ffd16b",4)
			a.poly([20,49,51,25,83,49],"713433")
		4:
			for i in 6:
				a.line(14+i*27,88,14+i*27,128,"63352a",6)
				a.line(7,100,170,100,"bd6337",7)
	a.box(431,14,174,128,"fff4d5",7)
	draw_set_transform(Vector2(1040,251))
	for top in [true,false]:a.seal(who,.49,top,Color(tint))
	a.label(0,49,POST.TENDERS[who]+"  /  "+STOPS[who],19,tint,true,true)
	draw_set_transform(Vector2.ZERO)

const REPLY=[
	["你送的草莓，我家老二偷偷留了一颗。说好等妹妹睡醒，两个人一人咬一边。","胡萝卜到得正好。兔子跑到水尺底下等了半天，比我还认得你的船。","把橘子皮挂在了新窗上。起风的时候，整间屋子都是橘子味。","女儿在金瓜上也刻了弯月亮。这回从哪边看，她都说没刻反。","我爹把番茄熬成一锅浓汤，说要给何满留一碗。那只碗都烫手了，他还捧着。"],
	["老二揣着面包去等妹妹放学。回来的时候，衣兜里只剩下一把面包屑。","鱼汤捂得真好。两个人分着喝完，船窗上全是雾，闺女在上面画了一条鱼。","橘子酱吃完了，空罐摆在窗边。今天剪了两支芦花插进去，倒像有了个花瓶。","女儿掰面包时凑巧掰出个月牙。她端着盘子，非让我上甲板去比一比。","我爹喝完鱼汤，终于肯把手里的木雁放下了。让我带句话，碗洗干净再还你。"]]

func _mark_guest():
	b.set_meta("visit_boat",who)
	POST.mark(b)

func _flip():
	reverse=not reverse
	letter.text=REPLY[int(reply.meal)][who] if reverse else b.TIDES.ANSWER[who]
	flip.text="读原信" if reverse else "看谢笺"
	queue_redraw()
