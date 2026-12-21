extends Control
# Laid over the bedroom desk. Nothing outside this room owns the envelope.
const FONT=preload("res://NotoFarm.ttf")
const R=preload("res://council_rules.gd")
const TEAL=Color("195647")
const WINE=Color("a53e28")
const INK=Color("334438")
const PAPER=Color("fff0cb")
const GOLD=Color("ffcb73")
const EXIT=Rect2(1092,36,134,59)
const NEXT=Rect2(830,672,356,81)
const LETTER=Rect2(238,170,815,465)
const KEY=Vector2(373,678)
const TARGET=[Rect2(774,209,370,181),Rect2(774,410,370,182)]
const TITLE=["朋友家的门钩","邮局的抽屉"]
const TEXT=["续租，给朋友留把钥匙","把备用钥匙交给叶舟"]
var book
var phase="envelope"
var finger=-7
var held=""
var start=Vector2.ZERO
var cursor=Vector2.ZERO
var age=0.
var choice=-1
var committing=false
var msg=""
func _ready():
	size=Vector2(1280,800)
	mouse_filter=MOUSE_FILTER_STOP
func _process(dt):
	if age<1.3:age+=dt;queue_redraw()
func _hit(p):
	if EXIT.has_point(p):return "leave"
	if phase=="envelope":return "read" if LETTER.has_point(p) or NEXT.has_point(p) else ""
	for j in 2:
		if TARGET[j].has_point(p):return str(j)
	if NEXT.has_point(p) and choice>=0:return "confirm"
	if p.distance_to(KEY)<118:return "key"
	return ""
func _act(s):
	if s=="leave":book.close()
	elif s=="read" and phase=="envelope":
		phase="open"
		msg=""
		age=0.
		book.game.sounds.play("plucked",-11.,.84)
	elif s in ["0","1"] and phase=="open":
		choice=int(s)
		msg=""
		book.game.sounds.play("coin",-14.,.83+choice*.2)
	elif s=="confirm" and choice>=0 and not committing:
		committing=true
		book.choose(choice)
		if book.game.story.m==23:
			msg="没能保存。钥匙还在，再试一次。"
			committing=false
	queue_redraw()
func _release():
	finger=-7
	held=""
	queue_redraw()
func _input(e):
	if committing or not is_visible_in_tree():return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if not e.pressed or e.echo or finger!=-7:return
		if e.keycode==KEY_ESCAPE:_act("leave")
		elif e.keycode in [KEY_SPACE,KEY_E,KEY_ENTER,KEY_KP_ENTER]:_act("read" if phase=="envelope" else "confirm")
		elif e.keycode in [KEY_1,KEY_UP]:_act("0")
		elif e.keycode in [KEY_2,KEY_DOWN]:_act("1")
		return
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouseButton or e is InputEventMouseMotion):return
	get_viewport().set_input_as_handled()
	if e is InputEventMouseButton and e.button_index!=1:return
	var f=e.index if e is InputEventScreenTouch or e is InputEventScreenDrag else -1
	if finger!=-7 and finger!=f:return
	if e is InputEventScreenTouch and e.canceled:_release();return
	cursor=e.position
	if e is InputEventScreenDrag or e is InputEventMouseMotion:
		if finger==f:queue_redraw()
	elif e.pressed:
		finger=f
		start=cursor
		held=_hit(start)
	elif finger==f:
		var at=_hit(cursor)
		var a=held
		_release()
		if a=="read" and start.y-cursor.y>65:_act("read")
		elif a==at or a=="key" and at in ["0","1"]:_act(at)
func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:_release()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():_act("leave")
func _box(r,c,k=12):
	var s=StyleBoxFlat.new()
	s.bg_color=c
	s.set_corner_radius_all(k)
	draw_style_box(s,r)
func _text(x,y,t,n,c,w,center=false):
	while n>16 and FONT.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x>w:n-=1
	draw_string(FONT,Vector2(x,y+n*.35),t,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,w,n,c)
func _key(p,rot):
	draw_set_transform(p,rot)
	for i in 2:
		var col=Color("8c522d") if i==0 else GOLD
		var off=Vector2(2,6) if i==0 else Vector2.ZERO
		draw_arc(off+Vector2(-47,0),27,0,TAU,42,col,11,true)
		draw_line(off+Vector2(-21,0),off+Vector2(83,0),col,14,true)
		for j in 3:
			draw_line(off+Vector2(46+j*16,0),off+Vector2(46+j*16,18+j%2*11),col,10,true)
		draw_line(off+Vector2(-4,-13),off+Vector2(-4,13),col,9,true)
	draw_polyline(PackedVector2Array([Vector2(-60,-16),Vector2(-98,-34),Vector2(-107,2),Vector2(-68,13)]),WINE,7,true)
	_box(Rect2(-130,-40,48,64),PAPER,7)
	_text(-130,-7,"七",23,WINE,48,true)
	draw_set_transform(Vector2.ZERO)
func _draw():
	var g=book.game
	var k=int(g.story.choices[22])
	draw_rect(Rect2(0,0,1280,800),Color("152c2be8"))
	_text(71,61,"风栖湾     /     第十三封回信",27,PAPER,620)
	_box(EXIT,TEAL,18)
	_text(1092,65,"稍后",22,PAPER,134,true)
	if phase=="envelope":
		var y=-minf(100.,maxf(0.,start.y-cursor.y)) if held=="read" else 0.
		var angle=-.035+.025*minf(age,1.)
		draw_set_transform(Vector2(646,397+y),angle)
		_box(Rect2(-397,-214,814,463),Color("0e221c86"))
		_box(Rect2(-407,-226,814,463),PAPER)
		for i in 38:
			for j in [-1,1]:
				var p=Vector2(i*21-397,217*j)
				draw_line(p,p+Vector2(12,0),TEAL if i%2 else WINE,9,true)
		_box(Rect2(221,-183,136,125),Color("e5a752"))
		draw_circle(Vector2(289,-125),48,TEAL,true,-1,true)
		_text(236,-124,"风栖",26,PAPER,106,true)
		draw_arc(Vector2(201,-96),71,0,TAU,68,INK,3,true)
		_text(135,-118,"下湾",22,INK,132,true)
		_text(137,-78,"第 %d 日"%g.day,18,INK,128,true)
		_text(-333,-122,"收信人",22,WINE,250)
		_text(-333,-12,"致明年还在这里种地的人",42,INK,667)
		draw_line(Vector2(-337,40),Vector2(341,40),Color("c8ae78"),2.)
		_text(-333,129,"寄自   "+str(g.profile.farm)+"      /      "+str(g.profile.name),25,TEAL,550)
		_text(227,136,"原址退回",22,WINE,125)
		draw_set_transform(Vector2.ZERO)
		_text(90,713,"许婆把水壶放在炉上。信封上的字，是你自己写的。",24,PAPER,690)
		_box(NEXT,GOLD,22)
		_text(830,712,"拆开回信",26,INK,356,true)
		return
	var d=1.-smoothstep(0.,.41,age)
	draw_set_transform(Vector2(0,91*d),0.)
	_box(Rect2(87,137,634,461),Color("d1b681"))
	_box(Rect2(77,126,638,462),PAPER)
	for i in 7:draw_line(Vector2(117,244+i*49),Vector2(667,244+i*49),Color("e6cc96"),1.8,true)
	_text(121,176,str(g.profile.name)+"，",30,TEAL,520)
	var lines=[book.line("{keepsake}")+"。"]
	lines.append_array(R.letter(g,k))
	lines.append("今天，"+R.NAMES[k]+"开工。")
	lines.append("　　　　　　　　　　—— 许婆")
	for i in lines.size():_text(121,222+i*49,lines[i],23,INK,558)
	_text(778,150,"备用钥匙，留在哪里？",28,PAPER,420)
	for i in 2:
		var r=TARGET[i]
		_box(r,GOLD if i==choice else Color("56766a"),23)
		_box(r.grow(-4),Color("164b40") if i==choice else Color("254840"),20)
		_text(786,r.position.y+43,TITLE[i],25,GOLD,350,true)
		if choice!=i or held=="key":_text(789,r.position.y+111,TEXT[i],22,PAPER,340,true)
		else:_key(r.get_center()+Vector2(19,28),-.13)
	draw_set_transform(Vector2.ZERO)
	if held=="key":_key(cursor,.06)
	elif choice<0:_key(KEY,-.1)
	if choice<0:_text(524,690,"拖动钥匙，或轻点右边的位置。",23,PAPER,585)
	else:
		_text(92,704,msg if msg!="" else TEXT[choice]+"。还能换一处。",25,PAPER,671)
		_box(NEXT,GOLD,20)
		_text(830,713,"把钥匙留下",26,TEAL,356,true)
