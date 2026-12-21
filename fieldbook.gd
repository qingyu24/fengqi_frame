extends Control
signal decided(action:int)
var game
var basket=preload("res://porch_basket.gd").new()
var sketch=preload("res://field_sketch.gd").new()
const O=preload("res://plot_orders.gd")
var sleep_mode=false
var pressed=null
var hot=null
var zones={}
var focus_cell=-1
var dismissed=false
var chores
var extra_ripe=0
var ready_carrots=0
const GOLD=Color("d98916")
const WATER=Color("147aa4")
const PREVIEW=8
const Art=preload("res://life_art.gd")
const FONT=preload("res://NotoFarm.ttf")
const BAY=Color("124c45")
const TEAL=Color("176c5f")
const INK=Color("293c34")
const PAPER=Color("fff4d9")
const PALE=Color("fffcef")
const RULE=Color("dfc595")
const HAZE=Color("f1e1bf")
const COIN=Color("ffd66d")
const MUTE=Color("826442")
const RED=Color("ad4b32")

func _ready():
	size=Vector2(1280,800)
	mouse_filter=Control.MOUSE_FILTER_STOP
	chores=game.todo()
	# Count only the dry beds one growth step away from being ripe. Newly
	# watered crops grow overnight, rain scheduled for tomorrow comes later.
	for v in chores[1]:
		var cell=game.field[game.tile(v)]
		if int(cell[0])+1>=_crop(cell)[2]:extra_ripe+=1
	for v in chores[0]:
		if _crop(game.field[game.tile(v)])[1]=="carrot":ready_carrots+=1

func _crop(cell):
	return game.CROP[cell[2] if cell.size()>2 else "seed"]

func pick_job(n):
	if dismissed:return
	if basket.handle(self,n):return
	if sketch.handle(self,n):return
	if n==PREVIEW:
		# Reviewing the next day never advances time or starts a work queue.
		sleep_mode=not sleep_mode
		hot=null
		zones.clear()
		focus_cell=-1
		queue_redraw()
		return
	if n>=100:
		focus_cell=n-100 if focus_cell!=n-100 else -1
		queue_redraw()
		return
	dismissed=true
	decided.emit(n)

func hit(p):
	for n in zones:
		if zones[n].has_point(p):return n
	return null


var menu_finger=-1
func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		if sketch.drag:sketch.clear_drag(self,true)
		menu_finger=-1
		pressed=null
		hot=null
		queue_redraw()

func _gui_input(e):
	if e is InputEventScreenDrag and menu_finger==e.index:
		if sketch.drag:sketch.stroke(self,e.position)
		accept_event()
		return
	if e is InputEventScreenTouch:
		accept_event()
		if e.pressed:
			if menu_finger!=-1:return
			menu_finger=e.index
		elif menu_finger==e.index:
			menu_finger=-1
			if e.canceled:
				if sketch.drag:sketch.clear_drag(self,true)
				pressed=null
				queue_redraw()
				return
		else:return
		var click=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.position=e.position
		click.pressed=e.pressed
		e=click
	elif e is InputEventMouse and (e.device==InputEvent.DEVICE_ID_EMULATION or menu_finger!=-1):return
	if e is InputEventMouseMotion:
		if sketch.drag:sketch.stroke(self,e.position)
		var k=hit(e.position)
		if hot!=k:
			hot=k
			queue_redraw()
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		var k=hit(e.position)
		if e.pressed:
			pressed=k
			sketch.start_drag(self,e.position)
		elif sketch.drag:
			sketch.stroke(self,e.position)
			sketch.clear_drag(self,false)
			pressed=null
		else:
			if k!=null and pressed==k:pick_job(k)
			pressed=null
		queue_redraw()

func _input(e):
	if not (e is InputEventKey and e.pressed and not e.echo):return
	if e.keycode==KEY_ESCAPE:pick_job(-1)
	elif e.keycode in [KEY_ENTER,KEY_KP_ENTER] and sleep_mode:pick_job(3)
	else:return
	get_viewport().set_input_as_handled()
func _card(x,y,w,h,fill,rounding=16,outline=Color.TRANSPARENT,edge=1):
	var s=StyleBoxFlat.new()
	s.bg_color=fill
	s.set_corner_radius_all(rounding)
	if outline.a>0:
		s.set_border_width_all(edge)
		s.border_color=outline
	draw_style_box(s,Rect2(x,y,w,h))

func _text(x,y,w,string,px,col=INK,center=false,heavy=false):
	var fs=int(px)
	var s=str(string)
	while fs>13 and FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>w:fs-=1
	var anchor=Vector2(x,y+fs*.353)
	var align=HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	if heavy:draw_string_outline(FONT,anchor,s,align,w,fs,1,col)
	draw_string(FONT,anchor,s,align,w,fs,col)

func _pill(key,x,y,w,h,title,main=false,px=20,enabled=true):
	var active=key in [hot,pressed] and enabled
	var bg=(TEAL if not active else BAY) if main else (Color("ffe8ac") if active else PALE)
	if enabled:zones[key]=Rect2(x,y,w,h)
	_card(x,y,w,h,bg if enabled else HAZE,int(h*.45),BAY if main and enabled else RULE,1)
	_text(x,y+h*.5,w,title,px,(PAPER if main else BAY) if enabled else MUTE,true,main and enabled)

func _dot(x,y,r,col):
	draw_circle(Vector2(x,y),r,col,true,-1,true)

func _stroke(x,y,z,w,thick,col):
	draw_line(Vector2(x,y),Vector2(z,w),col,thick,true)
	_dot(x,y,thick*.5,col)
	_dot(z,w,thick*.5,col)

func _shape(points,col):
	var pts=PackedVector2Array()
	for i in range(0,points.size(),2):pts.append(Vector2(points[i],points[i+1]))
	draw_colored_polygon(pts,col)

func _coin(x,y,r):
	_dot(x,y+1.5,r,Color("af5f27"))
	_dot(x,y,r,Color("ed9e26"))
	_dot(x,y,r*.78,COIN)
	_card(x-r*.27,y-r*.27,r*.54,r*.54,Color("c67a26"),2)
	_dot(x-r*.45,y-r*.48,r*.16,PALE)

func _leaf(x,y,angle,sz,col):
	var a=Vector2(x,y)
	var d=Vector2(cos(angle),sin(angle))*sz
	var h=d.orthogonal()*.32
	var pts=PackedVector2Array()
	for i in 13:
		var t=i/12.
		pts.append(a+d*t+h*sin(PI*t))
	for j in range(11,0,-1):
		var t=j/12.
		pts.append(a+d*t-h*sin(PI*t))
	draw_colored_polygon(pts,col)
	draw_line(a,a+d*.65,Color("336a39"),1.5,true)

func _spark(x,y):
	_shape([x,y-6,x+1.55,y-1.45,x+6,y,x+1.55,y+1.45,x,y+6,x-1.55,y+1.45,x-6,y,x-1.55,y-1.45],Color.WHITE)

func _mark(x,y,kind):
	# Use the same marks on the field and key. Colour is a second cue.
	_dot(x,y,11,PALE)
	_dot(x,y,9.5,[GOLD,RED,WATER][kind])
	match kind:
		0:_spark(x,y)
		1:
			_stroke(x,y-5,x,y+.4,2.8,Color.WHITE)
			_dot(x,y+4.5,1.55,Color.WHITE)
		2:
			_stroke(x-4.5,y,x-1,y+3.6,2.6,Color.WHITE)
			_stroke(x-1,y+3.6,x+5,y-3.6,2.6,Color.WHITE)

func _letter_ready():
	var m=int(game.story.m)
	return m in [1,2] and game.book.parcel_person()<0 and game.cargo>0 and (m==2 or game.story.wet)

func _guide():
	var i=game.book.parcel_person()
	if i>=0:return "包好的面包还在。找到"+game.book.D.PEOPLE[i][0]+"，当面交给对方。"

	if sleep_mode:
		if extra_ripe>0:return "先补浇的话，明早还能多收 %d 格。"%extra_ripe
		if not chores[1].is_empty():return "红色叹号的苗今晚会停长一天，不会枯萎。"
		if game.story.sleep_until==game.day+1:return "明早有新信，点卧室书桌或田边的「回信」就能拆。"
		if _letter_ready():return "睡前可以先给许婆回信。" if game.story.m==1 else "留着胡萝卜，明天可去面包房找何满。"
		if chores[2]>0:return "蓝色对勾是已浇的苗。有 %d 格明早就熟了。"%chores[2]
		return "回卧室睡一晚，成熟的菜会留到明天。"
	if _letter_ready():return "已收过胡萝卜、浇过水，点「读回信」找许婆。" if game.story.m==1 else "向东过桥，带一根胡萝卜去面包房。"
	if game.story.sleep_until==game.day+1:return "回农舍卧室睡一晚，明早就能拆新信。"
	if int(game.story.m)==0:return "点下方「读回信」，看看风栖湾的第一封信吧。"
	if int(game.story.m)==1:
		if not game.story.wet and not chores[1].is_empty():
			if game.cargo==0 and ready_carrots>0:return "给许婆回信前，收 1 根胡萝卜，再浇 1 格苗。"
			if game.cargo>0:return "有胡萝卜啦。再浇 1 格苗就能给许婆回信。"
		if game.cargo==0 and ready_carrots>0:
			return "点「采收」摘一根胡萝卜，再去读回信。" if game.story.wet else "收 1 根胡萝卜，再回田里给一株苗浇水。"
		if game.cargo==0:return "要有 1 根胡萝卜，播种后浇水两晚。"
		if not game.story.wet:return "还差一次浇水。回田里播种，给新苗浇水吧。"
	if int(game.story.m)==2 and game.cargo==0:return "何满要 1 根胡萝卜。收下一根就能去读回信。"
	var person=O.current(game)
	if person>=0:return "%s订了%s ×%d    ·    自家采收 %d / %d"%[O.NAMES[person],O.title(game,person),O.NEED[person],O.fresh(game,person),O.NEED[person]]
	if O.done(game):return O.NAMES[O.last(game)]+"留下了回信，点下方「看回信」。"
	if game.story.m>=3:return "街坊想订下一茬的菜。今天摘过的也算。"
	if chores[0].is_empty() and chores[1].is_empty():return "田里忙完了。去逛逛，或回卧室睡到明早。"
	return "轻点田格查看作物，再点一次取消选择。"

func _caption(i,cell,spec):
	var prefix="第 %d 格    "%(i+1)
	var stage=int(cell[0])
	if stage<0:return prefix+("未翻土   ·   回田后划过空地，松手翻土" if stage==-2 else "已翻土   ·   选好种子，回田后划过这里播种")
	prefix+=spec[0]+"    ·    "
	if stage>=spec[2]:
		var picked=int(cell[3]) if cell.size()>3 else 0
		if picked+1<spec[3]:return prefix+"今天能收，摘完再浇两晚就能再收"
		return prefix+"成熟了，今天就能收"
	var nights=spec[2]-stage
	if cell[1]:
		return prefix+("已浇水，明早就能收" if nights==1 else "今天已浇，还要浇 %d 天才成熟"%(nights-1))
	return prefix+("今天浇水，明早就能收" if nights==1 else "缺水，浇水 %d 晚后可收"%nights)

func _cells():
	var caption=_guide()
	for i in 35:
		var cell=game.field.get(str(i),[-2,false])
		var spec=_crop(cell)
		var x=109+(i%7)*84
		var y=214+(i/7)*73
		var ripe=cell[0]>=spec[2]
		var wet=cell[1]
		var planted=cell[0]>=0
		var tone=Color("f0deb9") if cell[0]==-2 else Color("e1bf8f")
		if planted:tone=Color("ffdf92" if ripe else ("c4dfd4" if wet else "f2ceaa"))
		var sel=i==focus_cell or hot==i+100
		_card(x,y,76,66,tone,14,TEAL if sel else PALE,3 if sel else 1)
		if planted:
			Art.icon(self,spec[1],x+38,y+31,.88 if ripe else .65)
			_mark(x+62,y+13,0 if ripe else (2 if wet else 1))
			if not ripe:
				_card(x+13,y+54,50,5,Color("ab8257"),2)
				_card(x+13,y+54,50.*(cell[0]+int(wet))/spec[2],5,Color("39876a"),2)
		else:
			for dx in [23,38,53]:
				_stroke(x+dx-2,y+26,x+dx+2,y+40,4,Color("be885879"))
		var sender=basket.Letters.marked(game,str(i))
		if sender>=0:
			_card(x+3,y+4,25,18,Color(basket.Letters.COLORS[sender]),4)
			for side in [-1,1]:_stroke(x+15,y+16,x+15+side*9,y+9,2,PALE)
		zones[i+100]=Rect2(x,y,76,66)
		if i==focus_cell:caption=(basket.Letters.DATA[sender][0]+"  ·  " if sender>=0 else "")+_caption(i,cell,spec)
	_card(105,585,587,58,Color("e4f1e4"),17)
	_text(115,614,567,caption,21,TEAL,true,true)

func _draw():
	zones.clear()
	if basket.mode!=0:
		basket.draw(self)
		return
	if sketch.mode!=0:
		sketch.draw(self)
		return
	var day=game.day
	var ready=chores[0].size()
	var dry=chores[1].size()
	var gains=game.gold-int(game.story.get("start_gold",game.gold))
	var tomorrow=game.day+1
	_card(60,56,1160,698,Color("35211578"),40)
	_card(60,43,1160,698,PAPER,40,PALE,5)
	var theme=Color("354665") if sleep_mode else BAY
	_card(64,47,1152,96,theme,34)
	draw_rect(Rect2(64,108,1152,37),theme)
	draw_rect(Rect2(64,144,1152,5),COIN)
	if sleep_mode:
		_dot(123,94,25,COIN)
		_dot(134,84,23,theme)
		_spark(151,78)
		_spark(146,110)
	else:Art.icon(self,"seed",124,93,1.04)
	_text(172,95,183,"睡前小结" if sleep_mode else "今日田务",35,PAPER,false,true)
	_text(344,95,291,game.book.date_str(),22,PALE,true)
	if sleep_mode:
		var crate=game.story.get("ferry",{}).get("crate")
		if basket.at_bed:_pill(50,612,64,186,61,"檐下菜筐",true,21)
		elif crate is Dictionary:_text(619,95,184,"船款待收 %d 金"%int(crate.gold),19,COIN,true,true)
		_pill(PREVIEW,812,64,190,61,"看田务",false,21)
	else:
		_pill(PREVIEW,636,64,157,61,"睡前小结",false,21)
		_pill(7,812,64,190,61,"去小灶",false,21)
	_pill(-1,1021,64,158,61,"先不睡" if sleep_mode else "收起",false,21)
	_card(88,174,622,485,PALE,26,RULE,1)
	_text(111,193,214,"菜地   ·   点一格查看",18,MUTE)
	for i in 3:
		_mark(345+i*121,193,i)
		_text(362+i*121,193,92,["可收","缺水","已浇"][i],18,MUTE)
	_cells()
	_card(741,174,443,292,Color("f1e1bd"),24)
	var slip=basket.last(game)
	_pill(51,752,182,193,56,"今晚菜价" if slip.is_empty() else "收条  +%d 金"%int(slip.gold),false,20)
	var logbook=game.story.get("life",{})
	if int(logbook.get("catch_day",0))==game.day:
		var caught=0
		for n in logbook.get("counts",[]):caught+=int(n)
		if caught>0:_text(947,211,202,"垂钓  %d 尾"%caught,21,TEAL,true,true)
	if not basket.Letters.entries(game).is_empty():
		_pill(55,752,243,193,54,"种子来信",true,20)
		_text(947,267,202,"今日收获",19,INK)
	else:_text(768,264,185,"今日收获",20)
	_text(1033,264,120,"%d 份"%int(game.story.get("today_pick",0)),24,TEAL,true,true)
	_text(768,312,185,"金币变化",20)
	_text(947,312,202,("+" if gains>0 else "")+str(gains)+" 金",24,RED if gains<0 else TEAL,true,true)
	draw_line(Vector2(767,345),Vector2(1157,345),RULE,2)
	for i in 3:
		var x=757+139*i
		_card(x,361,131,89,[Color("fff3cd"),Color("ffe9d8"),Color("ddede3")][i],17)
		_text(x,387,131,[str(ready),str(dry),str(chores[2])][i],30,[TEAL,RED,INK][i],true,true)
		_text(x,427,131,["可收获","待浇水","明早新熟"][i],19,INK,true)
	if sleep_mode:
		var season=game.book.days[int((tomorrow-1)/14)%4]
		_text(747,505,430,"明早 08:00    %s季第 %d 日    %s"%[season,(tomorrow-1)%14+1,"雨后" if tomorrow%5==4 else "晴朗"],22,TEAL,true,true)
		var total=ready+int(chores[2])
		var line="现在睡，明早有 %d 格可收"%total if total else "现在睡，明早还没有成熟的菜"
		if dry:line="明早 %d 格可收，%d 格今晚暂停生长"%[total,dry]
		_text(745,552,435,line,20,RED if dry else INK,true)
		if game.book.active==self:_pill(9,741,592,441,77,"标出农舍  ·  在卧室过夜",true,22)
		elif basket.draft.is_empty():_pill(3,741,592,441,77,"存档并睡到明早",true,25)
		else:_pill(3,741,592,441,77,"出货并过夜   +%d 金"%basket.total(day,basket.draft.items),true,25)
		var pending=game.story.get("ferry",{}).get("crate")
		var extra="另收船款 %d 金  ·  "%int(pending.gold) if basket.at_bed and pending is Dictionary else ""
		_text(744,696,438,extra+"过夜后，今天卖出的货就不能回购了",18,MUTE,true)
		if dry:
			_pill(1,105,668,585,55,"先补浇 %d 格，暂不睡觉"%dry,false,21)
		elif _letter_ready():_pill(5,105,668,585,55,"先去读回信",false,21)
		else:_text(113,693,577,"想再逛逛就点「先不睡」，成熟的菜不会枯萎。",19,MUTE,true)
	else:
		_pill(0,743,491,209,70,"采收  %d 格"%ready,false,21,ready>0)
		_pill(1,970,491,212,70,"浇水  %d 格"%dry,false,21,dry>0)
		var all_jobs="收菜并浇水" if ready and dry else ("收完所有成熟作物" if ready else "浇完所有缺水的苗")
		var i=O.current(game)
		var chosen=game.field.get(str(focus_cell),[-2,false])
		var ripe_now=chosen[0]>=_crop(chosen)[2]
		if game.book.active==self and game.bay.active=="A" and chosen[0]>=0 and (ripe_now or not chosen[1]):
			_pill(14,743,581,439,84,"只%s第 %d 格   ·   %s"%["采收" if ripe_now else "浇水 ",focus_cell+1,_crop(chosen)[0]],true,24)
		elif ready+dry:_pill(2,743,581,439,84,all_jobs+"   ·   %d 格"%(ready+dry),true,24)
		elif i>=0:_pill(41,743,581,439,84,"看看"+O.NAMES[i]+"的菜篮",true,24)
		else:_pill(40,743,581,439,84,"画一畦，补种新苗",true,24)
		var hint="回田后划过几格就能连做，移动可停下"
		if extra_ripe>0:hint="今天浇完，明早多收 %d 格。移动可暂停"%extra_ripe
		elif not ready and not dry:hint="去柜台交货，或回田安排下一茬" if i>=0 else "空格上划一划，决定每一畦种什么"
		if zones.has(14):hint="再点一次选中的田格，恢复整片照料"
		_text(744,696,438,hint,19,TEAL if extra_ripe else MUTE,true)
		_pill(20,100,665,142,61,"画田播种",true,19)
		if game.story.m>=3:
			var card="看回信" if O.done(game) else ("我的菜篮" if O.current(game)>=0 else "街坊订菜")
			_pill(21,252,665,142,61,card,false,19)
		else:_pill(5,252,665,142,61,"读回信",false,19)
		_pill(4,404,665,142,61,"种子袋",false,19)
		_pill(10,556,665,142,61,"田边水口",false,19)
