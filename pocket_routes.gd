extends "res://conversation_page.gd"
const PrintCard=preload("res://south_print.gd")
const Dates=preload("res://tea_dates.gd")

const SEA=Color("16574c")
const COPPER=Color("a74e2b")
const MOSS=Color("536d59")
const BLUE=Color("28676d")
const PAPER=Color("fff3d5")
const SKY=Color("cbe8da")
const Dawn=preload("res://dawn_mail.gd")
var cards=[]

func row_y(idx):
	return 177+132*idx if cards.size()==4 else 195+146*idx

var bay
var post
var current=""

static func open(world):
	var book=world.game.book
	if world.game.locked or world.game.photo or world.game.tour or world.ducks.immersed() or not world.route.is_empty():return
	book.wipe()
	book.page=152
	var page=load("res://pocket_routes.gd").new()
	book.root.add_child(page)
	page.start(book)

func start(book):
	b=book
	g=b.game
	bay=g.bay
	post=bay.water_post
	size=Vector2(1280,800)
	if bay.guiding():current=bay.trail.caption()
	if g.story.has(PrintCard.KEY):zones.art=Rect2(806,91,191,66)
	zones.close=Rect2(1011,91,145,66)
	plan()
	for i in cards.size():
		if cards[i][0]!="wait":zones[cards[i][0]]=Rect2(126,row_y(i),1028,126)
	modulate.a=0.
	create_tween().tween_property(self,"modulate:a",1.,.14)
	g.sounds.play("plucked",-19.,.84)

func add(action,kind,title,hint,button):
	cards.append([action,kind,title,hint,button])

func plan():
	var m=int(g.story.m)
	var who=b.parcel_person()
	var resting=g.story.sleep_until>g.day
	if m==2 and who>=0:
		var name=b.D.PEOPLE[who][0]
		add("story","loaf","把面包送给"+name,"油纸包单独留着。路标会跟着"+name+"走。","找"+name)
	elif m==2 and g.cargo>0:
		add("story","loaf","烤炉街的面包房","带上胡萝卜和枝牌拓印，何满认得背面的字。","找面包房")
	elif m==2:
		add("field","plant","给何满留一根胡萝卜","回田里收一根，再去东边的面包房。","看田务")
	elif resting:
		add("sleep","house","明早再拆信","农舍里穿过客厅，进卧室，在床边睡一晚。","标出农舍")
	elif m<24:
		var cue=g.journal.next_step()
		add("read","letter",cue[0],b.D.MAIN[m][6],"读主线信")
	var morning=Dawn.step(g)
	if morning<3 and Dawn.ready_at(g,"post"):
		add("breakfast","loaf",["晨班船的早饭单","给三位船员分面包","把早饭篮交给江渡"][morning],Dawn.hint(g),["标出邮局","找面包房","找江渡"][morning])
	if bay.pup.available(g):
		var pup=bay.pup
		var loc=pup.NAMES[pup.stop(g)]
		var clue=["船尾有只小狗分到了面包。去渡口看看。","小狗在面包房外面等你。","农舍前多了几枚爪印。"][pup.stop(g)]
		if pup.greeted(g):clue="今天已经见过了。它还在"+loc+"。"
		if pup.follows(g):clue="小麦正跟着你走。可以摸摸头，或让它回农舍。"
		add("puppy","paw","小麦" if pup.bond(g)==3 else "船尾的小狗",clue,"摸摸头" if pup.near(bay) else "去"+loc)
	var stage=post.stage(g)
	if stage==0 and m>=2:
		add("bridge","boat","东桥下的纸船","叶舟送不出的信，折成了小船。到桥上听铃声。","标出东桥")
	elif stage==1:
		add("wait","boat","纸船已经顺水漂走","今天不用等在桥上，明天再来看看。","明日回信")
	elif stage==2:
		add("bridge","boat","阿禾把回信系在东桥","到桥上拆信，读完能标出邮差叶舟的位置。","标出东桥")
	elif stage==3:
		var r=post.record(g)
		var d=post.garden
		var loc="信箱旁" if int(r.copy)==1 else "田头"
		var hint="木牌挂在"+loc+"。叶舟下次送信时会经过农场。"
		var title="船屋的木牌"
		if r.get("invited",false):
			title="阿禾在等一包种子"
			hint="去"+loc+"的木牌寄种，船边还留着空箱。"
			if d.waiting(r):
				var row=r.crates.back()
				var name=g.CROP[row.seed][0]
				var days=d.left(g,r)
				if days>0:
					var bloom=g.day-int(row.day)>=2
					var tip="还有 %d 天成熟。"%days
					if row.get("bee",false):tip+="蜜蜂来过了，这一箱能多收一份。"
					elif bloom:tip+="点花心请蜜蜂来，能多收一份。"
					else:tip+="开花后再来，可以请蜜蜂帮忙。"
					add("garden","plant","船边的"+name+("开花了" if bloom else "发芽了"),tip,"去看菜箱")
				elif row.sent:
					title=name+"和留种送到了"
					hint="纸袋夹在"+loc+"的木牌下，点信封收好。"
				else:
					title="船上的"+name+"熟了"
					hint="等叶舟送到"+loc+"就能收，不用守在家里。"
			elif d.rows(r).size()==3:
				title="三封船上的回信"
				hint="去"+loc+"的木牌，点菜箱下的「读信」重温故事。"
		if not cards.any(func(item):return item[0]=="garden"):
			add("post","letter",title,hint,"找木牌")
	var plan=Dates.current(g)
	if plan>=0 and not Dates.done(g,plan) and g.tea.status(g) in ["waiting","invited","visiting"]:
		var id=g.tea.guest(g)
		add("tea_guest","house","和"+Dates.PEOPLE[id][0]+Dates.LABEL[plan],Dates.LINES[id][plan][0]+"。"+("去门前风铃，请客人进屋。" if g.tea.status(g)=="waiting" else "客人正在农舍里等你。"),"标出位置")
		if cards.size()>4:cards.remove_at(3)
	elif not resting and cards.size()<4:
		add("home","house","回农舍","卧室书桌上有回信。进门后，从客厅去卧室。" if m==3 else "客厅有收纳箱和电视，过夜要去卧室找床。","标出农舍")
	elif cards.size()<4 and not cards.any(func(c):return c[0]=="field"):
		add("field","plant","看看田里还缺什么","睡前看看有哪些幼苗还没浇水。","看田务")

	if PrintCard.pending(g) or (m>=3 and PrintCard.Boat.reach(bay)):
		if cards.size()<4 or cards[-1][0] in ["home","field"]:
			if cards.size()==4:cards.pop_back()
			var tip="沿路走到浮灯渡口，印张画，或等客船靠岸。" if g.clock<18. else "客船停靠 18:12 至 18:42。到栈道边可以回灯。"
			if g.clock>=18.7:tip="印一张今晚的海。明天 18:12 还有一班客船。"
			cards.insert(1,["south_print","boat","南栈道的明信片",tip,"印明信片" if PrintCard.Boat.reach(bay) else "标出南栈道"])

func act(key):
	if not live or not zones.has(key):return
	dispose()
	b.close()
	match key:
		"tea_guest":
			if g.tea.status(g)=="waiting":bay.mark_tea()
			else:bay.mark_point(b.entrances.list[0])
		"puppy":bay.pup.mark(bay)
		"breakfast":
			var n=Dawn.step(g)
			if n==2:bay.mark_resident(4)
			elif n<2:
				for door in b.entrances.list:
					if door.room==["post","oven"][n]:
						bay.mark_point(door)
						break
		"art":PrintCard.show_card(g,true)
		"south_print":PrintCard.route(g)
		"story":b.story_mark()
		"field":b.open_page(18)
		"sleep","home":bay.mark_point(b.entrances.list[0])
		"read":b.open_page(0)
		"bridge":bay.mark_point({"target":"river_letter","zone":"","title":"东桥的纸船","pos":Vector3(9.45,0,-.74),"node":null,"npc":null})
		"garden":bay.mark_point({"target":"raft","zone":"","title":"桥下的菜箱","pos":Vector3(9.3,0,-.69),"node":null,"npc":null})
		"post":
			var at=Vector3(.26,0,-1.25) if int(post.record(g).copy)==1 else Vector3(4.92,0,-1.03)
			bay.mark_point({"target":"porch_mail","zone":"A","title":"船屋木牌","pos":at,"node":null,"npc":null})

func picture(kind,x,y):
	draw_set_transform(Vector2(x,y),0.)
	_dot(0,0,48,SKY if kind in ["boat","plant"] else Color("f9dfaa"))
	match kind:
		"paw":
			_dot(0,11,19,COPPER)
			for j in 4:_dot(-29+j*19,-9 if j in [0,3] else -24,8,COPPER)
		"boat":
			_dot(18,-21,13,COIN)
			_stroke(-3,-34,-3,12,3,COPPER)
			_shape([-8,-30,-8,6,-35,6],PALE)
			_shape([2,-23,2,6,27,6],Color("d65b3e"))
			_shape([-39,10,37,10,23,24,-19,24],Color("90452b"))
			for j in 3:_stroke(-30+j*22,29-j%2*3,-16+j*22,29-j%2*3,3,BLUE)
		"plant":
			_stroke(0,21,0,-22,4,SEA)
			_leaf(0,4,-2.54,40,MOSS)
			_leaf(0,10,-.67,42,Color("72a545"))
			for i in 5:_dot(sin(i*TAU/5)*10,-21+cos(i*TAU/5)*10,8,PALE)
			_dot(0,-21,7,COIN)
			_shape([-24,17,24,17,19,35,-19,35],COPPER)
			_card(-27,13,54,9,Color("df8e49"),3)
		"house":
			_card(-27,-8,54,37,PALE,4)
			_card(-7,3,15,26,SEA,4)
			_card(12,-31,10,23,COPPER,2)
			_shape([-38,-4,0,-37,38,-4],Color("ce5b34"))
			_dot(-17,12,6,BLUE)
			_dot(4,18,2,COIN)
		"loaf":
			draw_set_transform(Vector2(x,y),-.47)
			_card(-39,-18,78,39,COPPER,19)
			_card(-39,-21,78,36,Color("df8b35"),18)
			for j in [-1,0,1]:_stroke(j*17-4,-16,j*17+3,-6,5,PAPER)
			_card(-16,4,32,16,PAPER,4)
			_dot(0,10,6,Color("b33f24"))
		_:
			_card(-32,-21,64,43,PALE,5,COPPER,2)
			for side in [-1,1]:_stroke(side*30,-18,0,4,2,COPPER)
			_dot(0,4,8,COPPER)
	draw_set_transform(Vector2.ZERO)

func _draw():
	var h=715 if cards.size()==4 else 263+146*cards.size()
	_card(94,65,1092,h,Color("0a272644"),38)
	_card(94,57,1092,h,PAPER,38,Color("e1b878"),3)
	_card(126,58,70,109,SEA,7)
	_dot(161,113,23,PALE)
	_shape([147,129,158,108,176,96,165,118],COPPER)
	_dot(161,113,4,COIN)
	_text(217,120,261,"随身路笺",38,SEA,false,true)
	if zones.has("art"):
		_card(806,91,191,66,BLUE,25)
		_text(806,123,191,"我的明信片",22,PALE,true,true)
	_text(476,123,316 if zones.has("art") else 507,"当前路标  ·  "+current if current!="" else "第 %d 天    /    想先去哪儿？"%g.day,23,MOSS)
	_card(1011,91,145,66,Color("edd8ae"),26)
	_text(1011,124,145,"收起  ×",23,INK,true)
	for j in cards.size():
		var item=cards[j]
		var y=row_y(j)
		_card(126,y,1028,126,Color("fffefd") if pressed!=item[0] else Color("fce4b0"),24)
		if cursor_key==item[0]:_card(126,y,1028,126,Color.TRANSPARENT,24,COPPER,4)
		picture(item[1],201,y+63)
		_text(276,y+42,621,item[2],28,INK,false,true)
		var hint=item[3]
		if FONT.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x>621:
			var split=27
			for k in range(27,13,-1):
				if hint[k] in "。，、？！":split=k+1;break
			_text(276,y+73,621,hint.left(split),20,MOSS)
			_text(276,y+99,621,hint.substr(split),20,MOSS)
		else:_text(276,y+85,621,hint,21,MOSS)
		var off=item[0]=="wait"
		_card(925,y+27,202,72,SKY if off else (BLUE if j==1 else SEA),25)
		_text(925,y+63,202,item[4],24,SEA if off else PALE,true,true)
	_text(128,h+6,1024,"点顶部的名称可以换路。收起路笺，继续沿原路标走。" if g.mobile_ui and cursor_key=="" else "方向键选择     /     回车确认     /     Z 收起，保留原路标",21,MOSS,true)

var cursor_key=""
func _input(e):
	if not live or not is_visible_in_tree():return
	if e is InputEventKey and e.pressed and not e.echo and finger==-2:
		var options=[]
		for item in cards:
			if item[0]!="wait":options.append(item[0])
		var index=options.find(cursor_key)
		match e.keycode:
			KEY_Z,KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				act("close")
				return
			KEY_UP,KEY_DOWN,KEY_TAB:
				var forward=e.keycode==KEY_DOWN or (e.keycode==KEY_TAB and not e.shift_pressed)
				if index<0:index=0 if forward else options.size()-1
				else:index=posmod(index+(1 if forward else -1),options.size())
				cursor_key=options[index]
				queue_redraw()
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
				if index>=0:
					get_viewport().set_input_as_handled()
					act(cursor_key)
					return
	if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:cursor_key=""
	super._input(e)
