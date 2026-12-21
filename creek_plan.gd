extends "res://conversation_page.gd"
signal returned(route)
const ART=preload("res://mooring_photo_art.gd")
const STONE=[8,3,12,28,23,32,34]
const START=14
const END=20
const BASE=Vector2(184,169)
const PITCH=Vector2(152,99)
const BLUE=Color("147986")
const EXIT=Rect2(1016,20,209,65)
const UNDO=Rect2(594,678,147,81)
const RESET=Rect2(752,678,145,81)
const GO=Rect2(910,678,299,81)
const FACTS=["石阶上还晾着青帆家孩子的鞋。","水尺上有银鱼家女儿的身高线。","芦花家的窗户正对着芦荡。","弦月家的小姑娘在甲板漆了一弯月。","木桥底下抬头能看见归雁家的木雁。"]
const PERSONAL=["妹妹还在等哥哥把那颗草莓分开。","银鱼家的兔子认得你的船。","你送去的橘子皮就挂在这扇窗上。","你送的金瓜被刻成了弯月。","番茄汤里有一碗是留给何满的。"]
const MEAL=["青帆家的孩子揣着面包去接妹妹。","喝鱼汤时，孩子在窗上的雾里画了鱼。","芦花家用你的空果酱罐插了两支花。","小姑娘把面包掰成了月牙。","归雁的老父亲喝汤时放下了木雁。"]
var art=ART.new()
var route=[START]
var original=[]
var practice=false
var hand=-1
var target=""
var before=[]
var last=Vector2.ZERO
var hint=-1
var message=""
var wave=0.
var step_time=0.
var touched=-1
var replies={}
var known=0

static func point(id):
	return BASE+PITCH*Vector2(id%7,floori(id/7.))

static func blocked(id):
	return id in STONE or id in range(15,20)

static func adjacent(u,v):
	return v in range(35) and not blocked(v) and (abs(u-v)==7 or (abs(u-v)==1 and int(u/7)==int(v/7)))

static func bank(path):
	if not path is Array or path.size()<9 or path.size()>35 or path.front()!=START or path.back()!=END:return ""
	var used=[]
	for id in path:
		if typeof(id) not in [TYPE_FLOAT,TYPE_INT] or int(id)!=id or int(id) in used:return ""
		if used and not adjacent(used.back(),int(id)):return ""
		used.append(int(id))
	return "芦岸" if path[1]==7 else "礁滩"

func setup(game,saved,review):
	g=game
	size=Vector2(1280,800)
	mouse_filter=MOUSE_FILTER_STOP
	practice=review
	replies=g.story.get("ferry",{}).get("replies",{})
	known=int(g.story.get("ferry",{}).get("met",0))
	if bank(saved)!="":
		original=saved.map(func(i):return int(i))
		route=original.duplicate()
	if route.size()==1:
		for i in 5:
			if replies.has(ART.NAMES[i]):
				message=_fact(i)
				break

func _fact(i):
	var reply=replies.get(ART.NAMES[i],{})
	if not reply.is_empty():return MEAL[i] if reply.get("meal",false) else PERSONAL[i]
	return FACTS[i]

func _process(dt):
	wave+=minf(dt,.1)
	step_time+=dt
	if step_time>=.06:
		step_time=0.
		queue_redraw()

func _exit(chosen):
	live=false
	set_process_input(false)
	returned.emit(chosen)
	queue_free()

func _pick(p):
	var q=(p-BASE)/PITCH
	var pt=q.round()
	if pt.x<0 or pt.x>6 or pt.y<0 or pt.y>4:return -1
	return int(pt.x+7*pt.y) if (q-pt).length()<.48 else -1

func _try(id):
	if id<0 or touched==id:return
	touched=id
	if id==route.back():return
	hint=-1
	if id in range(15,20):
		message=_fact(id-15)
		return
	if id in STONE:
		message="这里全是硬岩。顺着旁边的空桩走。"
		return
	if id in route:
		route.resize(route.find(id)+1)
		message=""
		return
	if route.back()==END:return
	if not adjacent(route.back(),id):
		message="从水头接着画，横走或竖走一格。"
		return
	route.append(id)
	message=""
	g.sounds.play("ding" if id==END else "water",-19.,.86+route.size()*.022)

func _guide():
	var queue=[[route.back()]]
	var visited=route.duplicate()
	while not queue.is_empty():
		var way=queue.pop_front()
		var now=way.back()
		if now==END:
			hint=way[1]
			message="试试金圈里的木桩。"
			return
		for n in [now+1,now-7,now+7,now-1]:
			if adjacent(now,n) and n not in visited:
				visited.append(n)
				queue.append(way+[n])
	message="前面没路了。撤回几步，或点旧桩退回。"

func _press(which):
	hint=-1
	touched=-1
	message=""
	match which:
		"back":_exit([])
		"undo":
			if route.size()>1:route.pop_back()
		"clear":route=[START]
		"go":
			if not bank(route).is_empty():_exit(route.duplicate())
			else:_guide()

func _hit(p):
	if EXIT.has_point(p):return "back"
	if UNDO.has_point(p):return "undo"
	if RESET.has_point(p):return "clear"
	if GO.has_point(p):return "go"
	return "draw" if _pick(p)>=0 else ""

func _abort():
	if target=="draw":route=before.duplicate()
	hand=-1
	target=""
	touched=-1
	message=""
	hint=-1

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT]:_abort()
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready() and live:_exit([])

func _input(e):
	if not live:return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if not e.pressed or e.echo:return
		if hand!=-1:
			if e.keycode==KEY_ESCAPE:_abort()
			return
		touched=-1
		match e.keycode:
			KEY_ESCAPE:_press("back")
			KEY_BACKSPACE,KEY_Z:_press("undo")
			KEY_R:_press("clear")
			KEY_H,KEY_ENTER,KEY_SPACE,KEY_KP_ENTER:_press("go")
			KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN:
				var k=[KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN].find(e.keycode)
				var id=route.back()+[-1,1,-7,7][k]
				if id in range(35):_try(id)
		return
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouse):return
	get_viewport().set_input_as_handled()
	if e.device==InputEvent.DEVICE_ID_EMULATION:return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
	var p=get_global_transform_with_canvas().affine_inverse()*e.position
	var id=-2 if e is InputEventMouse else e.index
	if hand!=-1 and id!=hand:return
	if e is InputEventMouseMotion or e is InputEventScreenDrag:
		if hand==id and target=="draw":_stroke_to(p)
	elif e.canceled:_abort()
	elif e.pressed and hand==-1:
		target=_hit(p)
		hand=id
		before=route.duplicate()
		last=p
		touched=-1
		if target=="draw":_try(_pick(p))
	elif not e.pressed and hand==id:
		if target=="draw":_stroke_to(p)
		elif target==_hit(p):_press(target)
		hand=-1
		target=""

func _stroke_to(p):
	var count=clampi(ceili(p.distance_to(last)/20.),1,96)
	for i in count:_try(_pick(last.lerp(p,(i+1.)/count)))
	last=p

func _draw():
	art.c=self
	_card(45,102,1190,540,Color("633c29"),25)
	_card(45,96,1190,538,Color("f2d49c"),25)
	_card(57,108,1166,514,Color("ffedc9"),19)
	for i in 28:
		var x=92+40*i
		art.line(x,110,x,618,"9d5c3122")
	for i in 13:art.line(59,125+i*40,1220,125+i*40,"9d5c3122")
	for i in 35:
		var p=point(i)
		if not blocked(i):
			for other in [i+1,i+7]:
				if adjacent(i,other):
					var q=point(other)
					for j in 7:
						var u=p.lerp(q,j/7.)
						var v=p.lerp(q,(j+.49)/7.)
						art.line(u.x,u.y,v.x,v.y,"97653488",2.4)
	for i in 5:
		var x=point(i+15).x
		draw_set_transform(Vector2(x,379),0.,Vector2(.81,.81))
		art.cabin(i)
		draw_set_transform(Vector2.ZERO)
		var acquainted=known & (1<<i)
		_card(x-53,381,106,29,Color("116764" if acquainted else "735239"),11)
		_text(x-52,395,104,ART.NAMES[i]+("  ✓" if acquainted else ""),18,PALE,true)
		if replies.has(ART.NAMES[i]):
			_card(x+27,319,33,23,PALE,4)
			art.line(x+28,321,x+44,333,"ba532b",2)
			art.line(x+44,333,x+59,321,"ba532b",2)
	for i in STONE:
		var p=point(i)
		draw_set_transform(p)
		art.poly([-40,15,-28,-9,-9,-29,15,-25,37,1,39,17,2,26],"665749")
		art.poly([-38,11,-9,-29,15,-25,1,2,-16,17],"b99771")
		art.poly([-9,-29,15,-25,37,1,1,2],"e0bd8d")
		art.poly([1,2,37,1,39,17,-16,17],"947962")
		draw_set_transform(Vector2.ZERO)
	for j in 2:
		var x=91 if j==0 else 1184
		for k in 5:
			art.line(x-12,227+k*11,x+11,228+k*11,"769369",2)
			art.line(x-14+k*7,229,x-8+k*7,166+12*cos(k),"738653",4)
			art.line(x-8+k*7,166+12*cos(k),x-6+k*7,154+12*cos(k),"cb8b3a",6)
		for k in 4:art.arc(x-15+k*10,547+sin(k*3.8)*14,11,PI,TAU,"bb7548",5)
		_text(x-29,302,58,"芦岸",20,INK,true)
		_text(x-29,460,58,"礁滩",20,INK,true)
	for width in [26,19,10]:
		for i in range(1,route.size()):
			var p=point(route[i-1])
			var q=point(route[i])
			_stroke(p.x,p.y,q.x,q.y,width,BLUE if width==26 else Color("59c4bc" if width==19 else "86d9cf"))
			if width==10:
				var drop=p.lerp(q,fmod(wave*1.18,1.))
				_dot(drop.x,drop.y,3.5,PALE)
	for i in 35:
		if blocked(i):continue
		var p=point(i)
		var next=route.back()!=END and adjacent(route.back(),i) and not i in route
		if next or hint==i:
			_dot(p.x,p.y,32+sin(wave*4.)*3,Color("efa82fa1" if hint==i else "159b9355"))
		_dot(p.x,p.y+3,17,Color("93643f"))
		_dot(p.x,p.y,17,BLUE if i in route else Color("cd9251"))
		_dot(p.x,p.y,11,Color("fff7d9") if i==route.back() or not i in route else Color("8deaca"))
		if i==hint:draw_arc(p,37,0,TAU,40,Color("df7621"),4,true)
		if i==START or i==END:
			_card(p.x-46,p.y-20,92,40,BLUE if i==START else Color("a94624"),14)
			_text(p.x-46,p.y,92,"进水" if i==START else "闸口",23,PALE,true,true)
	_card(0,0,1280,94,Color("122e29"),0)
	_card(0,646,1280,154,Color("122e29"),0)
	_text(56,47,245,"下湾引水图",32,PALE,false,true)
	_text(315,47,662,"从左到右连木桩，绕开五间厨房和岩石。",24,COIN)
	var path=bank(route)
	var upper=route.size()>1 and route[1]==7
	var title="上走芦岸，收珠得草。下走礁滩，捡贝多一枚。"
	if route.size()>1:title="芦岸   /   收潮珠时多带一束灯芯草。" if upper else "礁滩   /   捡贝时多得一枚贝壳。"
	if practice:title="手账试画   /   不更改已交给程汐的图。"
	var tip="点亮桩或拖动画线。点船屋能看旧信。" if not path else "渠线已通。可重画、改走另一岸。"
	_text(52,695,522,title,23,PALE,false,true)
	_text(52,744,522,message if message else tip,21,COIN)
	for rect in [EXIT,UNDO,RESET,GO]:
		var label="回旧照"
		if rect==UNDO:label="撤回"
		elif rect==RESET:label="重画"
		elif rect==GO:label=("回到旧照" if practice else "交出"+path+"图") if path else "提示下一桩"
		_card(rect.position.x,rect.position.y,rect.size.x,rect.size.y,COIN if rect==GO else Color("30665b"),20)
		_text(rect.position.x,rect.get_center().y,rect.size.x,label,25,INK if rect==GO else PALE,true,true)
	art.c=null
