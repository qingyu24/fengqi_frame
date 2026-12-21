extends "res://market.gd"
## Reuse the shop's painted goods and controls. Storage has no price or day
## ledger. Only the active character's story and inventory are modified.
const SLOTS=8
const CHEST_COLOR=Color("a65029")
const BAG_COLOR=Color("1c705e")
var bins=[[],[]]
var pages=[0,0]
var source=0
var totals=[0,0]
var last_id=""
var last_side=1
var glow=0.
var guard=0.

func _ready():
	position=Vector2.ZERO
	size=Vector2(1280,800)
	process_mode=Node.PROCESS_MODE_ALWAYS
	mouse_filter=Control.MOUSE_FILTER_STOP
	groups=["全部"]
	for row in Items.LIST:
		if row[2] not in ["鲜食","种子","素材","矿物"]:continue
		var id=String(row[0])
		info[id]=row
		if not groups.has(row[2]):groups.append(row[2])
	hide()

func show_panel():
	_sync()
	category="全部"
	pages=[0,0]
	selected=""
	qty=1
	hot=""
	pressed=""
	last_id=""
	glow=0.
	guard=0.
	committing=false
	toast_left=0.
	sealed=false
	_refresh()
	if not bins[0].is_empty():_select(0,bins[0][0])
	elif not bins[1].is_empty():_select(1,bins[1][0])
	show()
	queue_redraw()

func _close():
	if not visible or committing:return
	pressed=""
	hot=""
	sealed=true
	hide()
	closed.emit()

func _sync():
	if not game.story.get("chest") is Dictionary:game.story.chest={}
	for id in info:
		if not game.story.chest.has(id):continue
		var n=game.story.chest[id]
		if typeof(n) in [TYPE_INT,TYPE_FLOAT] and n>0 and is_finite(float(n)):
			game.story.chest[id]=maxi(0,int(n))
		else:game.story.chest.erase(id)

func _count(side,id):
	if not info.has(id):return 0
	return maxi(0,int(game.story.chest.get(id,0))) if side==1 else maxi(0,game.stock(id))

func _page_count(side):
	return maxi(1,ceili(bins[side].size()/float(SLOTS)))

func _refresh():
	bins=[[],[]]
	totals=[0,0]
	for side in 2:
		for id in info:
			var n=_count(side,id)
			totals[side]+=n
			if n>0 and (category=="全部" or info[id][2]==category):bins[side].append(id)
		pages[side]=clampi(pages[side],0,_page_count(side)-1)
	if selected not in bins[source]:selected=""
	if selected!="":qty=clampi(qty,1,_count(source,selected))
	queue_redraw()

func _select(side,id):
	if side not in [0,1] or id not in bins[side]:return
	source=side
	selected=id
	pages[side]=int(bins[side].find(id)/SLOTS)
	qty=1
	toast_left=0.
	queue_redraw()

func _turn(side,step):
	pages[side]=clampi(pages[side]+step,0,_page_count(side)-1)
	if side==source and not bins[side].is_empty():_select(side,bins[side][pages[side]*SLOTS])
	queue_redraw()

func _commit(whole=false):
	if selected=="" or sealed or not visible or committing:return
	var id=selected
	var limit=_count(source,id)
	var n=limit if whole else qty
	if source not in [0,1] or not info.has(id) or n<=0 or n>limit:
		_refresh()
		_message("物品数量有变化，请重新选择。",true)
		return
	var old=game.market_snapshot()
	committing=true
	var amount=n if source==0 else -n
	var stored=_count(1,id)+amount
	if stored>0:game.story.chest[id]=stored
	else:game.story.chest.erase(id)
	game.change_item(id,-amount)
	var moved=_count(source,id)==limit-n
	if not moved or not game.save_game():
		game.market_restore(old)
		_sync()
		_refresh()
		_message("保存失败，物品已放回原处。",true)
		committing=false
		return
	last_id=id
	last_side=1-source
	_refresh()
	if id in bins[last_side]:pages[last_side]=int(bins[last_side].find(id)/SLOTS)
	qty=1
	glow=1.15
	guard=.15
	_message("%s %s × %d     ·     背包 %d 件     箱内 %d 件"%[("已存入" if source==0 else "已取出"),info[id][1],n,_count(0,id),_count(1,id)])
	if game.get("sounds")!=null:game.sounds.play("seed",-17.,.84 if source==0 else 1.13)
	committing=false

func _action(key):
	if not visible or sealed or committing:return
	if key=="close":_close();return
	var args=key.split("/")
	match args[0]:
		"pick":_select(int(args[1]),args[2])
		"cat":
			category=args[1]
			pages=[0,0]
			selected=""
			toast_left=0.
			_refresh()
		"turn":_turn(int(args[1]),int(args[2]))
		"q":
			qty=clampi(qty+int(args[1]),1,maxi(1,_count(source,selected)))
			toast_left=0.
		"commit","all":
			if guard<=0.:_commit(key=="all")
	queue_redraw()

func _gui_input(e):
	if not visible:return
	if e is InputEventMouseMotion:
		var hover=_hit(e.position)
		if hot!=hover:
			hot=hover
			mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hot else Control.CURSOR_ARROW
			queue_redraw()
	if not e is InputEventMouseButton:return
	accept_event()
	if e.button_index==MOUSE_BUTTON_LEFT:
		var k=_hit(e.position)
		if e.pressed:
			pressed=k
			touch_start=e.position
		else:
			var delta=e.position-touch_start
			var valid=pressed==k and k!="" and delta.length()<54.
			pressed=""
			if valid:_action(k)
			elif touch_start.y>205 and touch_start.y<543 and absf(delta.x)>98. and absf(delta.x)>absf(delta.y)*1.4:
				_turn(0 if touch_start.x<640 else 1,1 if delta.x<0 else -1)
		queue_redraw()
	elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
		_turn(0 if e.position.x<640 else 1,1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)

func _input(e):
	if not visible or not e is InputEventKey:return
	get_viewport().set_input_as_handled()
	if not e.pressed or e.echo:return
	match e.keycode:
		KEY_ESCAPE:_close()
		KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN:
			if bins[source].is_empty():return
			var d={KEY_LEFT:-1,KEY_RIGHT:1,KEY_UP:-4,KEY_DOWN:4}[e.keycode]
			var idx=bins[source].find(selected)
			idx=clampi(idx+d,0,bins[source].size()-1) if idx>=0 else 0
			_select(source,bins[source][idx])
		KEY_TAB:
			var side=1-source
			if bins[side].is_empty():side=source
			if not bins[side].is_empty():_select(side,selected if selected in bins[side] else bins[side][pages[side]*SLOTS])
		KEY_MINUS,KEY_KP_SUBTRACT:_action("q/-1")
		KEY_EQUAL,KEY_KP_ADD:_action("q/1")
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:_action("all" if e.shift_pressed else "commit")

func _process(dt):
	if not visible:return
	super._process(dt)
	guard=maxf(0.,guard-dt)
	if glow>0.:
		glow=maxf(0.,glow-dt)
		queue_redraw()

func _emblem(x,y,s,bag=false):
	draw_set_transform(Vector2(x,y),0.,Vector2.ONE*s)
	var oak=Color("88442c")
	var gold=Color("edaa42")
	if bag:
		draw_arc(Vector2(0,-12),13,PI,TAU,22,oak,5.,true)
		_card(-29,-1,58,22,TEAL,6)
		_card(-23,-20,46,46,BAY,12)
		_card(-21,-18,42,41,Color("48a68a"),10)
		_card(-19,3,38,18,TEAL,7)
		_card(-13,-14,26,8,PALE,4)
		_card(-14,6,28,5,COIN,2)
		_dot(10,10,3,gold)
	else:
		_card(-30,-19,60,43,oak,7)
		_card(-28,-16,56,36,Color("cd6f33"),5)
		_card(-29,-20,58,16,Color("e79b46"),6)
		_stroke(-28,-1,28,-1,4,oak)
		for side in [-1,1]:
			_card(19*side-3,-20,6,41,gold,2)
			_dot(19*side,12,2,oak)
		_card(-8,-8,16,17,COIN,3)
		_dot(0,-2,3,oak)
		_stroke(0,-2,0,4,3,oak)
	draw_set_transform(Vector2.ZERO)

func _pane(side,x):
	var color=BAG_COLOR if side==0 else CHEST_COLOR
	var base=Color("dcebd3") if side==0 else Color("f6dfb7")
	_card(x,204,547,337,base,20,RULE)
	_emblem(x+37,235,.74,side==0)
	_text(x+71,235,113,"随身背包" if side==0 else "家中收纳箱",21,color,false,true)
	_text(x+186,235,110,"共 %d 件"%totals[side],17,MUTE,true)
	var count=_page_count(side)
	_pill("turn/%d/-1"%side,x+310,211,65,48,"上页",false,17,pages[side]>0)
	_text(x+378,235,75,"%d / %d"%[pages[side]+1,count],17,INK,true)
	_pill("turn/%d/1"%side,x+456,211,75,48,"下页",false,17,pages[side]+1<count)
	if bins[side].is_empty():
		_card(x+16,271,516,253,PALE,16)
		_emblem(x+273,340,1.41,side==0)
		var empty="这里暂时没有"+category if category!="全部" else ("背包里还没有可存放的物品" if side==0 else "箱子还是空的")
		_text(x+28,421,490,empty,22,color,true,true)
		_text(x+28,466,490,"点右边的物品就能取回。" if side==0 else "点左边的物品，再选存入数量。",18,MUTE,true)
		return
	for i in SLOTS:
		var ox=x+15+i%4*131
		var oy=271+int(i/4)*131
		var idx=pages[side]*SLOTS+i
		if idx>=bins[side].size():
			_card(ox,oy,121,121,Color("ffffff4c"),15,Color("ffffff65"))
			_dot(ox+60,oy+60,3,Color("8d816839"))
			continue
		var id=bins[side][idx]
		var key="pick/%d/%s"%[side,id]
		var current=selected==id and side==source
		var arrived=glow>0 and side==last_side and id==last_id
		var fill=Color("ffedb1") if current or key==hot else PALE
		if arrived:fill=PALE.lerp(COIN,glow*.52)
		zones[key]=Rect2(ox,oy,121,121)
		_card(ox,oy+2,121,121,Color("825a2a27"),16)
		_card(ox,oy,121,121,fill,16,color if current else Color("ddc797"),3 if current else 1)
		_icon(id,ox+59,oy+47,1.08+(.19*glow if arrived else 0.))
		_card(ox+66,oy+6,49,29,color,12)
		_text(ox+67,oy+20,47,str(_count(side,id)),16,PALE,true,true)
		_text(ox+5,oy+98,111,info[id][1],18,INK,true,current)

func _draw():
	zones.clear()
	draw_rect(Rect2(0,0,1280,800),Color("102928be"))
	_card(51,46,1178,723,Color("392a228b"),33)
	_card(51,33,1178,723,PAPER,33,PALE,5)
	_card(56,38,1168,86,BAY,27)
	draw_rect(Rect2(56,85,1168,40),BAY)
	draw_rect(Rect2(56,120,1168,5),COIN)
	_emblem(119,78,1.19)
	_text(174,78,233,"客厅收纳箱",32,PAPER,false,true)
	_text(405,79,619,"收纳的物品随角色存档保留，取回后可制作、出售或交任务。",18,Color("d7ead4"),true)
	_pill("close",1070,52,123,55,"关上",false,20)
	for i in groups.size():
		_pill("cat/"+groups[i],84+i*119,139,111,51,groups[i],groups[i]==category,19)
	_text(690,165,507,"同类物品自动叠放   ·   已摆家具与装备留在原处",17,MUTE,true)
	_pane(0,83)
	_pane(1,650)
	_card(83,557,1114,115,PALE,20,RULE)
	if selected=="":
		_text(99,598,1082,"选择背包中的物品存入，或选择箱内物品取出。",22,BAY,true,true)
		_text(100,637,1080,"可以一次移动一件、指定数量或整组物品。",18,MUTE,true)
	else:
		var maxqty=_count(source,selected)
		var verb="存入" if source==0 else "取出"
		var flow="背包  →  收纳箱" if source==0 else "收纳箱  →  背包"
		_dot(143,614,43,HAZE)
		_icon(selected,142,614,1.17)
		_text(203,590,186,info[selected][1],23,BAY,false,true)
		_text(203,633,218,flow,18,MUTE)
		_pill("q/-5",410,584,65,60,"−5",false,20,qty>1)
		_pill("q/-1",480,584,61,60,"−",false,24,qty>1)
		_text(543,614,74,str(qty),24,BAY,true,true)
		_pill("q/1",619,584,61,60,"+",false,24,qty<maxqty)
		_pill("q/5",685,584,65,60,"+5",false,20,qty<maxqty)
		_pill("commit",771,582,192,64,verb+" %d 件"%qty,true,21)
		_pill("all",975,582,205,64,"整组"+verb+" %d 件"%maxqty,false,20)
	if toast_left>0:
		_card(83,684,1114,51,Color("f6e2c3") if failed else Color("e1eacb"),17)
		_text(103,710,1074,toast,20,RED if failed else BAY,true,true)
	else:
		var note="点选物品存取   ·   左右滑动翻页   ·   存取后自动保存" if game.get("mobile_ui") else "方向键选择   ·   Tab 切换两侧   ·   加减调数量   ·   回车确认   ·   Shift + 回车整组存取"
		_text(96,710,1092,note,17,MUTE,true)
