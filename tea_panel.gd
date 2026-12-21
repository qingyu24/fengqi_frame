extends Control
const Visit=preload("res://cup_visit.gd")
const Dates=preload("res://tea_dates.gd")
const F=preload("res://NotoFarm.ttf")
const D=preload("res://town.gd")
const W=preload("res://tea_words.gd")
const MODEL=preload("res://teacup_model.gd")
const PAINT=preload("res://teacup_paint.gd")
const FOREST=Color("16493e")
const GREEN=Color("1b6d59")
const LEAF=Color("ddead9")
const LIGHT=Color("fff7df")
const MANGO=Color("ffcd76")
const BRICK=Color("a2442a")
const INK=Color("293f39")
const GREY=Color("766444")
const MIST=Color("143936aa")
const GOLD=Color("dfb673")
var game
var room
var spot="door"
var page
var tea
var guest=0
var who=""
var mode=""
var wheel
var cup
var spin=0.
var shelf_only=false
var drag_id=-2
var last_x=0.
var manual=false
var display_view
const SHOWCASE=Rect2(682,235,466,252)
var closing=false
var shelf_index=0
var letter_index=0
var pending={}
var failure="存储空间不足或无法写入，本次改动已撤回。"

func _ready():
	size=Vector2(1280,800)
	mouse_filter=Control.MOUSE_FILTER_STOP
	tea=game.tea
	guest=tea.guest(game)
	who=D.PEOPLE[guest][0]
	if shelf_only:shelf()
	elif room==null:porch()
	else:table()
	game.sounds.play("plucked",-14.,1.49)

func reset(next):
	mode=next
	drag_id=-2
	cup=null
	manual=false
	if is_instance_valid(page):
		page.hide()
		page.queue_free()
	page=Control.new()
	page.size=size
	page.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(page)
	if next!="table":card(0,0,1280,800,Color("143936b0"),0)

func style(bg,rad=23,line=Color.TRANSPARENT):
	var s=StyleBoxFlat.new()
	s.bg_color=bg
	s.set_corner_radius_all(rad)
	if line.a>0:
		s.set_border_width_all(2)
		s.border_color=line
	return s

func card(x,y,w,h,c,r=24,line=Color.TRANSPARENT):
	var a=Panel.new()
	a.mouse_filter=MOUSE_FILTER_IGNORE
	a.position=Vector2(x,y)
	a.size=Vector2(w,h)
	a.add_theme_stylebox_override("panel",style(c,r,line))
	page.add_child(a)
	return a

func txt(value,x,y,w,h,fs=22,c=INK,mid=false):
	var a=Label.new()
	a.position=Vector2(x,y)
	a.size=Vector2(w,h)
	a.mouse_filter=MOUSE_FILTER_IGNORE
	a.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	a.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	if mid:a.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	a.text=value
	a.add_theme_font_override("font",F)
	a.add_theme_font_size_override("font_size",fs)
	a.add_theme_constant_override("line_spacing",5)
	a.add_theme_color_override("font_color",c)
	page.add_child(a)
	return a

func btn(value,x,y,w,h,fn,kind=0,fs=21):
	var a=Button.new()
	a.position=Vector2(x,y)
	a.size=Vector2(w,h)
	a.focus_mode=Control.FOCUS_NONE
	a.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	a.text=value
	a.add_theme_font_override("font",F)
	a.add_theme_font_size_override("font_size",fs)
	for k in 3:
		var part=["normal","hover","pressed"][k]
		var bg=[GREEN,Color("f1dfb9"),MANGO,LEAF,FOREST][kind]
		var fg=LIGHT if kind in [0,4] else INK
		if k==1:bg=bg.lightened(.075)
		if k==2:
			bg=BRICK
			fg=LIGHT
		a.add_theme_color_override("font_color" if k==0 else "font_"+part+"_color",fg)
		a.add_theme_stylebox_override(part,style(bg,18))
	a.pressed.connect(fn)
	page.add_child(a)
	return a

func img(tex,x,y,w,h):
	var a=TextureRect.new()
	a.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	a.texture=tex
	a.position=Vector2(x,y)
	a.size=Vector2(w,h)
	a.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	a.mouse_filter=MOUSE_FILTER_IGNORE
	page.add_child(a)

func person(i,x,y,n):
	var j=[0,1,6,3,5,11,4,7,8,9,10,2][i]
	var tex=AtlasTexture.new()
	tex.atlas=load("res://people1.png" if j<6 else "res://people2.png")
	var tile=tex.atlas.get_size()/Vector2(3,2)
	tex.region=Rect2(Vector2(j%3,(j%6)/3)*tile+Vector2.ONE*3,tile-Vector2.ONE*6)
	img(tex,x,y,n,n)

func frame(title,kicker,art=false):
	card(61,54,1158,710,Color("14292351"),41)
	card(61,43,1158,710,LIGHT,41,GOLD)
	card(75,57,1130,682,Color.TRANSPARENT,32,Color("e8d2a4"))
	if art:
		card(99,82,488,633,FOREST,13)
		img(load("res://invitation.png"),102,85,482,627)
	var x=621 if art else 112
	txt(title,x,82,414,69,38,FOREST)
	txt(kicker,x,149,544 if art else 959,48,19,BRICK)
	btn("收起" if mode=="porch" else "返回",1044,90,126,56,back,1)
	if not art:card(112,205,1054,2,Color("e5cb96"),0)

func _unhandled_input(e):
	if closing or is_instance_valid(wheel):return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		back()

func back():
	if mode in ["porch","table"] or shelf_only:finish()
	elif room==null:porch()
	else:table()

func finish(walk=false):
	if closing:return
	closing=true
	hide()
	if is_instance_valid(room):
		room._close_panel()
		room.refresh_tea()
		queue_free()
	else:
		game.book.active=null
		game.book.close()
		if walk:game.bay.mark_tea()

func porch(message=""):
	reset("porch")
	var d=tea.data(game)
	var state=tea.status(game)
	var num=tea.mail(game).size()
	var story=W.STORIES[guest]
	var name=who+"的来访笺"
	var intro=story[1]
	var call="请进来   ·   一起回家"
	match state:
		"declined":
			name="今日歇一歇"
			intro="我把笔和颜料留在这儿。你改主意的话，今天随时还能叫我来。"
			call="再约"+who+"来家中"
		"invited","visiting":
			name=who+"在家里等你"
			intro="我已经在农舍里啦。你先忙，等你回来咱们一起画杯子。"
			call="回家见"+who
		"finished":
			name=who+"已回家"
			intro="谢谢你招待我。明天要再约人，记得把名字写在来客簿里。"
			call="约一位明天的客人"
	var plan=Dates.current(game)
	if plan>=0 and state in ["waiting","invited","visiting"]:
		intro="今天说好了要"+Dates.LINES[guest][plan][0]+"。我带了"+("新茶，咱们进屋坐坐？" if plan==0 else "笔和颜料，一起画杯子吧。")
		if Dates.done(game,plan):intro=Dates.reply(game,guest,plan)
	frame("门前的风铃",game.book.date_str()+"   ·   一天一位来客",true)
	card(617,215,551,187,Color("f3e6c9"),21)
	person(guest,633,232,151)
	txt(name,804,230,342,51,25,FOREST)
	txt(intro,804,281,337,102,20)
	var booked=Dates.booked(game)>=0
	var hint="明天已约 "+D.PEOPLE[int(d.get("booked",0))][0] if booked else "明天的座位还空着"
	if booked and int(d.get("next_kind",-1)) in [0,1]:hint+="  ·  "+Dates.LABEL[int(d.next_kind)]
	txt(message if message!="" else hint,621,409,545,65,20,BRICK if message!="" else GREY)
	btn(call,618,480,548,68,calendar if state=="finished" else invite,0,24)
	btn("明日来客",619,564,175,60,calendar,1)
	btn("茶后信  "+str(num) if num else "茶后信",804,564,174,60,letters.bind(0),2 if num else 1)
	btn("杯架  %d/12"%d.get("cups",{}).size(),989,564,175,60,shelf.bind(-1),1)
	if state=="waiting":
		btn("今天想独处",619,645,211,58,decline,3,19)
		btn("稍后再说",845,645,319,58,finish,3,19)
	else:txt("杯子和已收的回信都随这份农场存档保留。",620,645,545,56,18,GREY,true)

func decline():
	if not tea.arrange(game,"declined"):porch(failure)
	else:porch("今天风铃安静了。仍然可以重新邀请。")

func invite():
	if not tea.is_hosting(game) and not tea.arrange(game,"invited"):
		porch(failure)
		return
	game.sounds.play("ding")
	finish(true)

var chosen=-1
var activity=0
var withdrawing=false

func calendar(message=""):
	var saved=Dates.booked(game)
	pick(saved if saved>=0 else guest,message)

func pick(id,message=""):
	chosen=id
	var d=tea.data(game)
	activity=clampi(int(d.get("next_kind",0)),0,1) if Dates.booked(game)==id else (1 if Dates.mask(d,id)==1 else 0)
	select_kind(activity,message)

func select_kind(k,message=""):
	activity=k
	withdrawing=false
	planner(message)

func planner(message=""):
	reset("calendar")
	var d=tea.data(game)
	var saved=Dates.booked(game)
	var count=0
	for i in 12:
		var m=Dates.mask(d,i)
		count+=(m&1)+(m>>1)
	var hint="明天还没约人。选一位街坊，看看最近在忙什么。"
	if saved>=0:hint="明天已约 "+D.PEOPLE[saved][0]+"。选头像可以看近况，确认后才会改约。"
	frame("明日来客",(message if message else hint)+"     ·     回忆  %d / 24"%count)
	for id in 12:
		var x=108+199*(id%3)
		var y=225+120*(id/3)
		var n=int(d.get("visits",{}).get(str(id),0))
		var active=chosen==id
		btn("",x,y,187,108,pick.bind(id),0 if active else (2 if saved==id else 1))
		person(id,x+7,y+17,74)
		txt(D.PEOPLE[id][0],x+85,y+17,98,39,23,LIGHT if active else FOREST)
		txt("明天已约" if saved==id else ("来过 %d 次"%n if n else "初次邀请"),x+85,y+55,102,32,17,LIGHT if active else GREY)
	card(715,225,452,468,Color("f2e4c5"),22)
	var label=D.PEOPLE[chosen][0]
	txt(label,738,238,110,47,28,FOREST)
	txt(D.PEOPLE[chosen][1],849,240,302,44,18,GREY)
	var bay=game.bay
	txt(bay.name_of(bay.resident_zone(chosen))+"  ·  "+bay.resident_action(chosen),738,285,407,70,18,INK)
	var bits=Dates.mask(d,chosen)
	for k in 2:
		var topic=Dates.LABEL[k]+"   ·   "+Dates.LINES[chosen][k][0]
		btn(topic+("   已记下" if bits&(1<<k) else ""),736,362+k*73,410,62,select_kind.bind(k),4 if k==activity else 1,19)
	var note=["明早在风铃旁请客人进屋，点「茶点」就能免费泡一壶茶。","明早请客人进屋，选「一起画杯子」，把合画的杯子烧好。"][activity]
	if bits&(1<<activity):note="「"+Dates.LINES[chosen][activity][1]+"」"
	if withdrawing:note="取消和"+label+"的约定？明天照常会有街坊来敲门。"
	txt(note,740,502,402,100,19,BRICK if withdrawing else FOREST)
	if saved==chosen:
		btn("保留预约" if withdrawing else "取消预约",736,610,160,62,withdraw,1,19)
		var same=int(d.get("next_kind",-1))==activity
		btn("确认取消" if withdrawing else ("回到风铃" if same else "更换约定"),906,610,240,62,withdraw_confirm if withdrawing else (porch if same else book.bind(chosen)),2 if withdrawing else 0)
	else:
		btn(("改约" if saved>=0 else "确认邀请")+label+"  ·  "+Dates.LABEL[activity],736,610,410,62,book.bind(chosen),0)

func withdraw():
	withdrawing=not withdrawing
	planner()

func withdraw_confirm():
	if not withdrawing:return
	pick(chosen,"已取消明天的预约。" if Dates.cancel(game,chosen) else failure)

func book(id):
	if not tea.book_next(game,id,activity):
		calendar(failure)
		return
	game.sounds.play("plucked",-10.,1.24)
	calendar("约好了，明天和"+D.PEOPLE[id][0]+Dates.LABEL[activity]+"。早上去门前听风铃。")

var turn_box=SHOWCASE
var details=[]
var cursor=-1
var facing_label
var feedback

func revisit():
	var entry=Visit.old(game,guest)
	if entry.is_empty():
		table()
		return
	reset("revisit")
	frame("那天的杯子","第 %d 天，和%s一起烧成。左右拖动杯子，挑一面朝外摆。"%[entry.day,who])
	card(112,225,551,398,Color("e9d6ae"),26)
	turn_box=Rect2(117,235,541,373)
	preview(entry.pattern)
	manual=true
	cup.rotation.y=Visit.angle(entry)
	details=Visit.details(entry.pattern)
	cursor=-1
	person(guest,710,236,119)
	txt(who,850,242,283,54,29,FOREST)
	txt("烧成至今，过了 %d 天。"%(game.day-int(entry.day)),850,297,309,45,19,GREY)
	txt(Visit.WORDS[guest],718,364,434,157,23,INK)
	feedback=txt("摆上茶几，原来的杯子会留在杯架。" if not Visit.on_table(game,guest) else "这只杯子还在茶几上。",718,523,433,90,19,BRICK)
	facing_label=txt("",112,635,278,66,20,FOREST,true)
	btn("找下一枚印花" if details.size()>1 else "找回印花" if details else "转到杯把旁",399,635,264,66,turn_detail,1)
	btn("杯架",711,635,128,66,shelf.bind(guest),3)
	btn("这样摆好",851,635,311,66,set_front,0)
	show_facing()

func show_facing():
	if mode!="revisit":return
	var label=Visit.facing(details,cup.rotation.y)
	facing_label.text=label+"  ·  朝外" if label else "自由转动"

func turn_detail():
	if details:
		cursor=(cursor+1)%details.size()
		if details.size()>1 and absf(wrapf(cup.rotation.y-details[cursor][1],-PI,PI))<.18:
			cursor=(cursor+1)%details.size()
		cup.rotation.y=details[cursor][1]
	else:cup.rotation.y=-PI*.5
	display_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	show_facing()

func set_front():
	if not Visit.place(game,guest,cup.rotation.y):
		feedback.text=failure
		return
	game.sounds.play("seed")
	var label=Visit.facing(details,cup.rotation.y)
	var house=room
	finish()
	if is_instance_valid(house.visitor):house.visitor.see_cup()
	house._say(who+"　"+("把"+label+"朝外，从门口就能看见。" if label else "就摆这面吧。从门口也看得见。"))

func table(message=""):
	reset("table")
	var d=tea.data(game)
	var read=tea.answered(game)
	var line=tea.memory(game,guest,spot)
	var plan=Dates.current(game)
	var old=Visit.old(game,guest)
	var local=spot=="pup" or (spot=="table" and not old.is_empty() and Visit.on_table(game,guest))
	if plan>=0 and not local:
		line=Dates.reply(game,guest,plan) if Dates.done(game,plan) else "咱们说好今天"+Dates.LINES[guest][plan][0]+"。"+("先来杯茶？" if plan==0 else "把画笔拿出来吧。")
	var outing=game.bay.outing
	var take=outing.partner_free(game)
	if take and not local and plan<0 and int(outing.record(game).get("offered",-1))==game.day:
		line="钥匙能开。我还是先敲了两声。上次你带面包来，我没顾上陪你吃。\n今天换我背风筝，咱们去东岸坐一会儿？"
	card(49,497,1182,268,Color("0f302dbc"),36)
	card(49,489,1182,268,LIGHT,36,GOLD)
	card(71,507,219,224,Color("edd6ab"),17)
	person(guest,81,517,199)
	txt(who,319,510,157,58,32,FOREST)
	txt("第 %d 次做客    /    %s"%[int(d.get("visits",{}).get(str(guest),1)),W.STORIES[guest][0]],454,515,353 if take else 513,51,18 if take else 20,GREY)
	if take:btn("一起出门",814,509,190,55,pack_walk,0,21)
	btn("稍后聊",1020,509,175,55,finish,1,19)
	txt(message if message else line,319,568,865,77,22,BRICK if message else INK)
	btn("重读小事" if read else "聊聊心事",319,665,184,66,story,3 if read else 0,21)
	btn("一起画杯子",517,665,203,66,paint,3 if plan==0 else 2,21)
	btn("茶点",734,665,139,66,tray,2 if plan==0 else 3,21)
	if old.is_empty():btn("看杯架",887,665,154,66,shelf.bind(-1),1,21)
	else:btn("看旧杯",887,665,154,66,revisit,2 if spot=="table" else 1,21)
	btn("送客",1055,665,139,66,goodbye,1,21)

func pack_walk():
	if not is_instance_valid(room) or closing:return
	if not game.bay.outing.join(game,guest):
		table(failure)
		return
	finish()
	room._exit("outing")

func story(message=""):
	reset("story")
	var st=W.STORIES[guest]
	frame(st[0],"和"+who+"的茶话   ·   每天聊一件小事")
	card(118,240,329,428,Color("efdfbd"))
	person(guest,136,260,292)
	txt(who,130,558,307,53,27,FOREST,true)
	txt(D.PEOPLE[guest][1],123,608,317,43,18,GREY,true)
	txt(st[2],497,242,637,141,26)
	var d=tea.data(game)
	if tea.answered(game):
		var opt=st[3+int(d.branch)]
		txt("你说    "+opt[0],498,399,640,50,22,BRICK)
		txt(opt[1],498,456,635,85,22,FOREST)
		var mark=str(guest)+"-"+str(int(d.branch))
		var recent=int(d.notes[mark])==game.day
		var reward="邮票 +%d"%d.reward+("    交情 +1" if d.love else "")
		txt(reward+("    ·    明早留意茶后信" if recent else "    ·    这个故事的信已经写过"),498,549,633,49,19,GREY)
		btn("继续聊天",496,628,300,65,table,3)
		btn("一起画杯子",816,628,330,65,paint,0,23)
	else:
		txt(message if message else "你想怎么回答？每种回答都能收到一封不同的信。",500,407,644,64,19,BRICK)
		for i in 2:
			var key=str(guest)+"-"+str(i)
			btn(st[3+i][0]+("   ·   聊过" if key in d.get("notes",{}) else ""),496,491+100*i,645,81,answer.bind(i),0 if not i else 3,24)

func answer(n):
	if not tea.answer(game,n):
		story(failure)
		return
	game.sounds.play("ding")
	story()

func goodbye():
	reset("goodbye")
	frame("送到门口","离开农舍办事也可以，客人会等到你睡觉。",true)
	person(guest,613,237,178)
	txt("谢谢你肯留出这段时间。下次碰到你的时候，我也请你坐一会儿吧。",819,239,341,166,23,FOREST)
	txt("送客后，"+who+"会回到原来的行程，今天就不再来家里了。",620,443,535,110,22,GREY)
	btn("再坐会儿",618,610,246,76,table,1)
	btn("送"+who+"回去",878,610,282,76,depart,0)

func depart():
	if not tea.arrange(game,"finished"):
		table(failure)
		return
	finish()
	room._say(who+"向你挥挥手，轻轻带上了门。")

func letters(index=0,msg=""):
	reset("letters")
	var entries=tea.mail(game,true)
	frame("茶 后 信","有些话，当面没来得及说。每种回答有一封回信，次日送达，拆信不会过期。")
	if entries.is_empty():
		txt("信箱里只有一片刚落下的花瓣。",170,273,940,90,31,FOREST,true)
		txt("请客人进屋「聊聊心事」，睡醒再来。",166,375,948,78,22,GREY,true)
		btn("回到风铃",469,553,343,75,porch,0,23)
		return
	letter_index=posmod(index,entries.size())
	var rec=entries[letter_index]
	var st=W.STORIES[rec[1]]
	var opt=st[3+rec[2]]
	person(rec[1],133,256,269)
	txt("第 %d 天    %s 留"%[rec[3]+1,D.PEOPLE[rec[1]][0]],115,542,300,57,21,FOREST,true)
	txt(st[0],456,227,698,78,30,FOREST)
	txt("你说过    "+opt[0],456,315,675,55,21,GREY)
	txt(opt[2],455,375,682,134,26)
	txt(msg if msg else "信里夹着    "+game.book.item_name(opt[3])+" × %d"%opt[4],457,518,688,56,21,BRICK)
	btn("上一封",119,623,183,62,letters.bind(letter_index-1),1)
	txt("%d / %d"%[letter_index+1,entries.size()],303,626,148,56,21,FOREST,true)
	btn("下一封",450,623,183,62,letters.bind(letter_index+1),1)
	if rec[4]:btn("已收下   ·   返回",714,620,438,68,porch,3)
	else:btn("收下随信小礼",714,620,438,68,receive.bind(rec[0]),0)

func receive(key):
	if not tea.open_letter(game,key):
		letters(letter_index,failure)
		return
	game.sounds.play("coin")
	var entries=tea.mail(game,true)
	for j in entries.size():
		if entries[j][0]==key:
			letters(j,"小礼物已收进背包。")
			return

func paint():
	if not is_instance_valid(room):return
	var old=tea.data(game).get("cups",{}).get(str(guest),{})
	if old.is_empty():open_studio()
	else:
		reset("paint")
		frame("再添一笔","和"+who+"的第一个杯子仍在杯架上。",true)
		txt("每位朋友有一个杯位",620,228,522,82,31,FOREST)
		txt("可以接着画，也可以从新杯子开始。确认烧成后会替换和"+who+"一起画的上一只杯子。中途离开不会改动原作。",620,324,529,158,23)
		btn("接着画",621,525,535,68,open_studio.bind(old.pattern),0,23)
		btn("从新杯开始",621,618,535,68,open_studio,1,23)

func open_studio(design={}):
	if is_instance_valid(wheel):return
	page.hide()
	wheel=load("res://teacup.gd").new()
	wheel.game=game
	wheel.guest=guest
	wheel.design=design.duplicate(true)
	wheel.fired.connect(fired,CONNECT_DEFERRED)
	wheel.closed.connect(cancel,CONNECT_DEFERRED)
	add_child(wheel)
	room.visible=false

func remove_studio():
	if is_instance_valid(wheel):
		wheel.hide()
		wheel.queue_free()
	wheel=null
	room.visible=true

func cancel():
	remove_studio()
	table("颜料还在桌上，想画的时候再来。")

func fired(pattern):
	remove_studio()
	if not tea.keep(game,pattern):
		pending=pattern.duplicate(true)
		reset("retry")
		frame("杯子还没存好","暂时无法写入存档。检查可用空间后重试。",true)
		btn("重试保存",630,487,520,73,fired.bind(pending),0)
		btn("放弃这一次",630,586,520,73,cancel,1)
		return
	pending={}
	game.sounds.play("ding")
	var reply=Dates.reply(game,guest,1)
	if reply:table(reply)
	else:shelf(guest,"新杯子已摆到茶几上。")

func shelf(id=-1,msg=""):
	reset("shelf")
	var d=tea.data(game)
	var cups=d.get("cups",{})
	frame("一人一只杯","点一只杯子，左右拖动大图可以绕着欣赏。选好后可以摆到茶几上。")
	if id<0:id=int(d.get("display",{}).get("guest",guest))
	shelf_index=id
	for i in 12:
		var made=cups.has(str(i))
		btn(("             " if made else "")+D.PEOPLE[i][0],113+i%3*177,242+i/3*95,162,80,shelf.bind(i),0 if i==id else (1 if made else 3),20)
	if cups.size():rack(cups)
	txt("已收藏 %d / 12     ·     每位朋友一个杯位"%cups.size(),118,635,506,62,18,GREY)
	var selected=cups.get(str(id),{})
	var label=D.PEOPLE[id][0]+"   ·   "+PAINT.PERSONAL[id]
	card(672,225,483,383,Color("e8d5ae"),28)
	if selected.is_empty():
		person(id,800,249,225)
		txt("邀请"+D.PEOPLE[id][0]+"来家中，就能一起画杯子。",677,537,470,52,18,GREY,true)
	else:
		preview(selected.pattern)
		if selected.has("yaw"):
			manual=true
			cup.rotation.y=Visit.angle(selected)
	txt(label,687,478,454,61,24,FOREST,true)
	if msg!="":txt(msg,686,534,459,55,19,BRICK,true)
	elif not selected.is_empty():txt("第 %d 天   /   %s"%[selected.day,"已摆上茶几" if d.display.guest==id else "收在杯架"],685,532,465,58,19,GREY,true)
	if selected.is_empty():
		if room==null:btn("看看明天的约定",676,628,473,66,pick.bind(id),0)
		elif shelf_only:btn("回到客厅",676,628,473,66,finish,0)
		else:btn("回去聊天",676,628,473,66,table,0)
	elif d.display.guest==id:
		if room!=null:btn("回到客厅看看",676,628,473,66,finish,0)
		else:btn("收起杯架",676,628,473,66,porch,3)
	else:btn("摆上茶几",676,628,473,66,display.bind(id),0)

func display(id):
	var p=tea.data(game).cups[str(id)].pattern
	var ok=tea.commit(game,{"display":p.duplicate(true)})
	if ok:game.sounds.play("seed")
	shelf(id,"已摆好。" if ok else failure)

func lite_view(width,height,extent):
	var view=SubViewport.new()
	view.size=Vector2i(width,height)
	view.own_world_3d=true
	view.transparent_bg=true
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	page.add_child(view)
	var cam=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=extent
	view.add_child(cam)
	cam.position=Vector3(0,0,5.)
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fdf7ef")
	var gl=RenderingServer.get_current_rendering_method()=="gl_compatibility"
	env.ambient_light_energy=.37 if gl else .52
	cam.environment=env
	for j in 2:
		var l=DirectionalLight3D.new()
		l.rotation_degrees=[Vector3(-47,-33,0),Vector3(-21,120,0)][j]
		l.light_energy=[.78,.66][j]*(.68 if gl else 1.)
		l.light_color=Color("ffecd6" if j==0 else "ffd596")
		view.add_child(l)
	return view

func rack(cups):
	# Bake every owned thumbnail together, then stop drawing that viewport.
	var view=lite_view(531,380,3.8)
	for i in 12:
		var slot=cups.get(str(i),{})
		if slot.is_empty():continue
		var handle=MODEL.make(slot.pattern)
		handle.scale=Vector3.ONE*.493
		handle.rotation=Vector3(.28,-.21,0)
		handle.position=Vector3(-2.655+.357+i%3*1.77,1.9-.733-i/3*.95,0)
		view.add_child(handle)
	img(view.get_texture(),113,242,531,380)

func preview(pattern):
	if mode!="revisit":turn_box=SHOWCASE
	display_view=lite_view(int(turn_box.size.x*1.15),int(turn_box.size.y*1.15),1.39)
	var pivot=Node3D.new()
	pivot.rotation.x=.275
	display_view.add_child(pivot)
	cup=Node3D.new()
	pivot.add_child(cup)
	var model=MODEL.make(pattern)
	model.position.y=-.5
	cup.add_child(model)
	spin=0.
	img(display_view.get_texture(),turn_box.position.x,turn_box.position.y,turn_box.size.x,turn_box.size.y)

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:drag_id=-2

func _input(e):
	if mode not in ["shelf","revisit"] or closing or not is_instance_valid(cup):return
	if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION:return
	if e is InputEventKey and e.pressed and e.keycode in [KEY_LEFT,KEY_RIGHT]:
		get_viewport().set_input_as_handled()
		manual=true
		cup.rotation.y+=.39 if e.keycode==KEY_RIGHT else -.39
		display_view.render_target_update_mode=SubViewport.UPDATE_ONCE
		show_facing()
		return
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouse):return
	var id=-1 if e is InputEventMouse else e.index
	var press=e is InputEventScreenTouch or e is InputEventMouseButton
	if press and e.pressed and turn_box.has_point(e.position) and drag_id==-2:
		if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
		last_x=e.position.x
		manual=true
		drag_id=id
	if drag_id!=id:return
	get_viewport().set_input_as_handled()
	if press and (not e.pressed or e.canceled):
		drag_id=-2
	else:
		cup.rotation.y+=(e.position.x-last_x)*.018
		last_x=e.position.x
		display_view.render_target_update_mode=SubViewport.UPDATE_ONCE
		show_facing()

func _process(dt):
	if is_instance_valid(cup) and not manual and spin<5.:
		spin=minf(5.,spin+dt)
		cup.rotation.y=sin(spin*TAU/5.)*.88
		display_view.render_target_update_mode=SubViewport.UPDATE_ONCE
		show_facing()

func tray(index=0,note=""):
	reset("tray")
	var d=tea.data(game)
	var done=tea.served(game)
	if done:index=int(d.dish)
	var dish=tea.SNACKS[index]
	var names=["家常茶","热面包","甜橘子","鲜草莓"]
	frame("留一杯茶","和"+who+"喝杯茶。每次来访可以招待一次，茶水由农舍提供。")
	card(107,241,503,442,FOREST,16)
	var view=SubViewport.new()
	view.size=Vector2i(553,480)
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	page.add_child(view)
	var scene=preload("res://tea_tray.gd").new()
	view.add_child(scene)
	scene.setup(d,guest,dish)
	img(view.get_texture(),112,246,493,432)
	if done:
		txt(who+"说",660,250,431,66,29,FOREST)
		var reply=Dates.reply(game,guest,0)
		txt(reply if reply else ["点心真香，等我带把水壶再回去。","面包边留给我。还热乎着呢！","你剥的橘子，连白筋都是甜的。","下一颗草莓分给窗外那只馋嘴鸟吧。"][index],657,325,487,119,26)
		txt("已经顺手帮你浇了 %d 格田。"%d.watered if d.watered else "今天的田已经照料好了，坐看窗外吧。",659,464,471,84,22,BRICK)
		btn("回到客厅",655,606,502,71,finish,0,23)
		return
	var dry=game.todo()[1].size()
	txt("今天有 %d 格田需要浇水"%dry if dry else "田里水分充足，一起歇一会儿吧。",648,221,513,64,24,FOREST)
	for i in 4:
		var id=tea.SNACKS[i]
		var count=game.sellable(id) if i else 1
		var amount="免费" if i==0 else "有 %d 份"%count
		var line=names[i]+"     "+amount+("   ·   帮浇 %d 格"%mini(tea.PLANTS[i],dry) if dry>0 else "")
		btn(line,648,296+i*67,511,57,tray.bind(i),0 if index==i else 1,20)
	var valid=index==0 or (dry>0 and game.sellable(dish)>0)
	var hint="只用随身物品，箱里的食材会保留。" if valid else ("今天不用浇水，选免费茶点就好。" if dry==0 else "背包里不够，可以选免费的家常茶。")
	txt(note if note else hint,647,559,519,52,18,BRICK,true)
	if valid:btn("请喝茶   ·   免费" if index==0 else "用一份"+names[index]+"招待",650,620,509,66,serve.bind(index),2,23)
	else:btn("换成家常茶",650,620,509,66,tray.bind(0),3,21)

func serve(index):
	if not tea.serve(game,index):
		tray(index,failure)
		return
	game.sounds.play("water")
	tray(index)
