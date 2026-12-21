extends "res://conversation_page.gd"
const Mail=preload("res://dawn_mail.gd")
const TEAL=Color("15655f")
const RED=Color("aa432c")
const PAPER=Color("fff2d3")
var room
var tray=[1,2,3]
var selected=-1
var feedback=""
var original=false
var phase
var bakery

func open(r):
	room=r
	g=r.game
	size=Vector2(1280,800)
	bakery=r.room_id=="oven"
	phase=Mail.step(g)
	if Mail.fits(g,tray):tray=[2,1,3]
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func back():
	dispose()
	room._close_panel()
	queue_free()

func act(key):
	if not live or not zones.has(key):return
	if key=="close":back();return
	if key=="note":
		original=not original
		queue_redraw()
		return
	if original:return
	if key.begins_with("bun"):
		var n=int(key.right(1))
		if selected<0:selected=n
		else:
			var saved=tray[n]
			tray[n]=tray[selected]
			tray[selected]=saved
			selected=-1
		feedback=""
	elif key=="stamp":
		if phase==1 and not Mail.fits(g,tray):
			selected=-1
			var o=Mail.order(g)
			feedback="再看看第一行，两人的面包要刚好差一道。" if tray[o[0]]!=tray[o[1]]+1 else "第一行对了。再看看谁没拿三道的那只。"
		elif Mail.advance(g,phase,room.room_id,tray):
			phase+=1
			room._sound("ding")
			feedback=""
			selected=-1
		else:feedback="没能保存，请再试一次。"
	queue_redraw()

func button(key,x,y,w,s,c):
	zones[key]=Rect2(x,y,w,64)
	_card(x,y,w,64,c.lightened(.14) if pressed==key else c,26)
	_text(x,y+32,w,s,24,PALE,true,true)

func bun(x,y,n):
	_card(x-87,y-31,174,87,Color("d7b479"),44)
	_card(x-87,y-44,174,88,Color("9f4924"),44)
	_card(x-87,y-50,174,87,Color("db752c"),44)
	_card(x-81,y-50,162,71,Color("efa644"),38)
	for j in n:
		var dx=x+35*(j-(n-1)*.5)
		_stroke(dx-10,y+3,dx+10,y-29,16,Color("bd5922"))
		_stroke(dx-8,y,dx+11,y-30,10,Color("ffe7a3"))
	for j in 3:_dot(x-60+6*j,y-10+j%2*7,2.4,PAPER)

func _draw():
	if not live:return
	zones.clear()
	draw_rect(Rect2(0,0,1280,800),Color("102e32b8"))
	_card(141,66,998,680,Color("733d26"),40)
	_card(141,56,998,677,PAPER,40,Color("efba75"),5)
	for j in 23:_dot(186+41*j,184,3,Color("daa76b"))
	_text(202,105,665,"浮灯渡口    /    晨班船     ·     "+("已签收" if phase==3 else "三人份"),21,TEAL,false,true)
	_text(200,148,650,"何满的配方" if original and bakery else ("邮差便条" if original else "开船前的早饭"),36,INK,false,true)
	button("close",935,95,146,"收起  ×",TEAL)
	button("note",198,623,220,"回到早饭单" if original else ("查看配方" if bakery else "邮差便条"),TEAL)
	if original:
		_text(211,363,858,room.NOTES[room.room_id],25,INK,true)
		return
	var o=Mail.order(g)
	var puzzle=phase==1 and bakery
	if phase<=1 and (not bakery or puzzle):
		_text(204,226,873,Mail.PEOPLE[o[0]]+"的面包，比"+Mail.PEOPLE[o[1]]+"的多一道刀口。",27,INK,false,true)
		_text(204,273,873,Mail.PEOPLE[o[2]]+"没拿三道刀口的那只。",26,INK)
		if puzzle:
			for j in 3:
				var x=353+j*287
				zones["bun"+str(j)]=Rect2(x-128,311,256,211)
				_card(x-128,311,256,211,Color("ffdc91") if selected==j else Color("f7e3b7"),26,TEAL if selected==j else Color("e5bc7a"),4)
				bun(x,394,tray[j])
				_text(x-120,482,240,Mail.PEOPLE[j],25,INK,true,true)
			button("stamp",770,623,310,"系好饭篮",RED)
		else:
			_card(202,325,874,183,TEAL,22)
			_text(227,376,820,"江渡托我捎句话。船上换了班，三个人下船的时间都不一样。",24,PALE,true)
			_text(227,435,820,"何满会把面包备齐。能替他分一分，送给江渡吗？    —— 叶舟",24,PAPER,true)
			if phase==0:button("stamp",770,623,310,"收下早饭单",RED)
	else:
		for j in 3:bun(355+j*285,315,1 if phase<2 else 3-o.find(j))
		var line=["邮局的便条桌上有只邮袋。先去看看船上的订单吧。","","三只面包都装好了。去找江渡吧，他认得这只饭篮。","船靠了岸。三个人各自吃上了热的，连船尾的小狗也分到了一口。"][phase]
		_text(200,464,880,line,25,INK,true,true)
		if phase==3:_text(200,219,880,"江渡的回信    ·    随信附上一面晨班饭旗",24,RED,true,true)
	var hint=Mail.hint(g)
	if phase==0 and bakery:hint="先收下早饭单，再来分面包。"
	if phase==0 and not bakery:hint="收下后，面包房的配方桌上会留着这张单子。"
	if puzzle:hint="先点一只面包，再点另一只互换。"
	_text(183,569,914,feedback if feedback!="" else hint,23,RED if feedback!="" else TEAL,true,true)
