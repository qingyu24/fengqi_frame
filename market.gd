extends Control

## Shared, non-destructive counter for the market, orders and workshop.
signal closed()
var game
var from_store=false
var resume_store=false
var start_tab := 0
var forge_focus=""
var mark_mine=false
var find_client=""
const Orders=preload("res://plot_orders.gd")
var show_basket=false
const Items = preload("res://goods.gd")
const FONT = preload("res://NotoFarm.ttf")
const PAPER = Color("fff4d9")
const PALE = Color("fffaec")
const HAZE = Color("f1e1bf")
const RULE = Color("dbc39a")
const BAY = Color("124c45")
const TEAL = Color("176c5f")
const INK = Color("293c34")
const MUTE = Color("79634c")
const COIN = Color("ffd66d")
const RED = Color("aa4627")
const ACTIONS = ["买入","出售","回购","交付","锻造"]
const TABS = ["购入货物","出售物品","今日回购","街坊委托","工坊锻造"]
const PER_PAGE = 6
# Daily pairings alternate between the vegetable stand and the fresh food stall.
# Only unprocessed produce qualifies. [promotion price, daily limit, source]
const Table=preload("res://hearth_table.gd")
const Ledger=preload("res://shop_ledger.gd")
const SPECIAL=Ledger.SPECIAL
const CROPS=Ledger.CROPS
const FRESH=Ledger.FRESH
const RARE={
	"core":"击败或安抚第 3、6、9 层守卫可得回声核。",
	"pearl":"潮珠可以点亮庭灯，集市不提供现货。",
	"crystal":"蓝晶是高级矿镐、铃刃和庭灯的材料。"
}
const ROWS=5
# Result item : [gold cost, required stocks] for each successive level.
const SMITH = {
	"pick":[[26,{"stone":4,"copper":2}],[76,{"iron":5,"crystal":1}]],
	"blade":[[30,{"slime":3,"copper":2}],[105,{"iron":3,"crystal":2}]],
	"lamp":[[40,{"crystal":1,"pearl":1,"fiber":4}]],
	"bench":[[10,{"stone":6,"copper":1}]]
}
# Every row is an independently rotatable order slot.
const JOBS = [
	[["carrot",2,38,"何满","早市先烤一炉胡萝卜餐包。"],["carrot",3,57,"唐杏","面团的饲料里缺一点甜味。"],["carrot",4,76,"许婆","切成薄片，和橘皮一起晒干。"]],
	[["fiber",4,38,"叶舟","给邮船的风灯换一根新灯芯。"],["stone",5,32,"赵伯","我想把桥头缺的一截补平。"],["copper",2,37,"陆笙","钟舌上的垫片又松动了。"]],
	[["slime",3,45,"沈砚","试一试新釉烧出来的青色。"],["iron",3,69,"程汐","给水尺下面钉上新的铁桩。"],["crystal",2,80,"麦芽","透过蓝晶能看见灯光的形状。"],["pearl",1,69,"江渡","想给夜航船做一盏引路灯。"],["core",1,124,"林岫","听一听石窟深处的风声。"]]
]

var ledger: Dictionary
var info := {}
var tab := 0
var category := "全部"
var groups := []
var stock_list := []
var selected := ""
var page := 0
var qty := 1
var zones := {}
var hot := ""
var pressed := ""
var toast := ""
var toast_left := 0.
var failed := false
var sealed := false
var committing := false
var sheet := ""
var pending := []
var book_page := 0
var touch_start := Vector2.ZERO
var premium := []

func _ready():
	size=Vector2(1280,800)
	position=Vector2.ZERO
	process_mode=Node.PROCESS_MODE_ALWAYS
	mouse_filter=Control.MOUSE_FILTER_STOP
	for r in Items.LIST:info[String(r[0])]=r
	_sync()
	_switch(clampi(start_tab,0,4))
	if tab in [3,4] and forge_focus in stock_list:
		selected=forge_focus
		_refresh()
	var basket=Table.shopping(game,Table.planned(game))
	if start_tab==0 and not basket.is_empty():
		category="野餐"
		selected=basket[0][0]
		_refresh()
	elif Orders.current(game)>=0 and start_tab==0:
		var i=Orders.current(game)
		if Orders.fresh(game,i)>=Orders.NEED[i]:
			_switch(3)
			show_basket=true

func _sync():
	var shop=Ledger.sync(game,info)
	ledger=shop[0]
	premium=shop[1]

func _quota(id):
	return maxi(0,SPECIAL[id][1]-int(ledger.used.get(id,0))) if id in premium else 0

func _special_rate(id):
	var buy=int(info[id][3])
	return mini(SPECIAL[id][0],buy-1) if buy>0 else SPECIAL[id][0]

# Each lot retains its exact price. Undo the most recent items first,
# including ordinary units at the end of a mixed-price sale.
func _quote(id,count):
	var parts=[]
	if tab==1:
		var special_count=mini(count,_quota(id))
		if special_count>0:parts.append([special_count,_special_rate(id)])
		if count>special_count:parts.append([count-special_count,int(info[id][4])])
	elif tab==2:
		var lots=ledger.lots.get(id,[])
		for i in range(lots.size()-1,-1,-1):
			if count<=0:break
			var amount=mini(count,lots[i][0])
			parts.append([amount,lots[i][1]])
			count-=amount
	else:parts.append([count,_price(id)])
	return parts

func _value(parts):
	var total=0
	for part in parts:total+=part[0]*part[1]
	return total

func _breakdown(parts):
	var lines=[]
	for part in parts:lines.append("%d 件 × %d 金"%[part[0],part[1]])
	return " + ".join(lines)

func _store_sale(id,parts):
	if not ledger.lots.has(id):ledger.lots[id]=[]
	var lots=ledger.lots[id]
	if id in premium:ledger.used[id]=int(ledger.used[id])+mini(qty,_quota(id))
	for p in parts:
		if not lots.is_empty() and lots.back()[1]==p[1]:lots.back()[0]+=p[0]
		else:lots.append(p.duplicate())
	ledger.sold[id]=int(ledger.sold.get(id,0))+qty

func _undo_sale(id,count):
	ledger.sold[id]=int(ledger.sold[id])-count
	var lots=ledger.lots[id]
	while count>0:
		var amount=mini(count,lots.back()[0])
		lots.back()[0]-=amount
		if lots.back()[0]==0:lots.pop_back()
		count-=amount

func _week():
	return int((game.day-1)/7)+1

# Three neighbours use the same crop. Keep their work and replies separate.
const BASKETS={"何满":"sunroll","唐杏":"pawbowl","许婆":"drytray"}
static func work_key(row):
	return BASKETS.get(row[3],"") if row[0]=="carrot" else row[0]

const REPLIES={
	"sunroll":"你送来的胡萝卜，我没全磨成泥。留了一小把切成丁，咬到那一口才知道，甜味是从地里来的。",
	"pawbowl":"面团把碗推到我脚边，专挑你那几粒胡萝卜吃。我一转身，它又把空碗推过来了。",
	"drytray":"你送的胡萝卜我切了薄片，和橘皮隔着一指宽。等风把两边的香气换个位置，就能收了。",
	"fiber":"换下的灯芯只有指甲长了。今晚邮船拐过芦苇滩，岸上就能看见它。",
	"stone":"石头垫在桥头那块翘板下了。我推着空车来回走了三趟，一声都没响。",
	"copper":"垫片换好了。等下次敲钟，你听听尾音，原来那点沙响没了。",
	"slime":"你送来的凝露，我只蘸了半笔。等窑凉下来，咱们看看碗沿能不能留住那层青。",
	"iron":"水尺下的桩打牢了。下回涨潮，我就知道是水在动，还是尺子在晃。",
	"crystal":"我把蓝晶举到窗边，墙上多了一小片海。太阳一走，它也跟着走。",
	"pearl":"潮珠装进了船头的灯罩。岸上看是一个光点，水里却拖着一条长尾巴。",
	"core":"回声核贴在耳边，能听见两下轻响。像有人走在你身后，隔着半步。"
}

static func jobs_on(day_number):
	var result={}
	for slot in JOBS:
		var row=slot[(day_number-1)%slot.size()]
		result[row[0]]=row
	return result

static func delivered(g,id):
	var data=g.story.get("shop",{})
	return data is Dictionary and int(data.get("day",-1))==g.day and data.get("done") is Dictionary and data.done.get(id,false)

static func response_for(g,person):
	for row in jobs_on(g.day).values():
		if row[3]==person and delivered(g,row[0]):return REPLIES.get(work_key(row),"")
	return ""

static func consequence(g,row):
	var id=row[0]
	var left=g.sellable(id)-row[1]
	var affected=[]
	for tool in ["pick","blade"]:
		var level=int(g.stock(tool))
		if level<0 or level>=SMITH[tool].size():continue
		var needed=int(SMITH[tool][level][1].get(id,0))
		if left<needed and needed>0:affected.append("矿镐" if tool=="pick" else "铃刃")
	return "交后余 %d 份"%left+("，"+"、".join(affected)+"缺料" if not affected.is_empty() else "")

func _jobs():
	return jobs_on(game.day)

func _required(id):
	if not SMITH.has(id):return []
	var level=int(game.stock(id))
	return SMITH[id][level] if level>=0 and level<SMITH[id].size() else []

func _price(id):
	match tab:
		0:return int(info[id][3])
		1:return _special_rate(id) if _quota(id)>0 else int(info[id][4])
		2:
			var lots=ledger.lots.get(id,[])
			return lots.back()[1] if not lots.is_empty() else 0
		3:return int(_jobs()[id][2])
		4:
			var plan=_required(id)
			return int(plan[0]) if not plan.is_empty() else 0
	return 0

func _limit(id):
	if id=="" or not info.has(id):return 0
	var price=_price(id)
	if price<=0:return 0
	match tab:
		0:return clampi(int(game.gold/price),0,99)
		1:return clampi(Table.sale(game,id),0,99)
		2:
			var count=0
			var left=game.gold
			for part in _quote(id,99):
				var take=mini(part[0],int(left/part[1]))
				count+=take
				left-=take*part[1]
				if take<part[0]:break
			return count
		3:
			if ledger.done.get(id,false) or Table.sale(game,id)<_jobs()[id][1]:return 0
		4:
			var plan=_required(id)
			if plan.is_empty() or game.gold<price:return 0
			for k in plan[1]:
				if game.sellable(k)<plan[1][k]:return 0
	return 1

func _switch(n):
	show_basket=false
	sheet=""
	pending=[]
	tab=n
	category="全部"
	page=0
	selected=""
	_refresh()

func _refresh():
	var visible_ids=[]
	var menu=Table.needs(game,Table.planned(game)) if tab==0 else {}
	groups=["全部"]
	stock_list=[]
	var orders=_jobs()
	for id in info:
		var row=info[id]
		var show_row=false
		match tab:
			0:show_row=int(row[3])>0
			1:show_row=int(row[4])>0 and game.stock(id)>0
			2:show_row=int(ledger.sold.get(id,0))>0 and int(row[4])>0
			3:show_row=orders.has(id)
			4:show_row=SMITH.has(id)
		if show_row:
			visible_ids.append(id)
			if tab<3 and not row[2] in groups:groups.append(row[2])
	if not menu.is_empty():groups.append("野餐")
	if not category in groups:category="全部"
	if tab==3:visible_ids=orders.keys()
	for id in visible_ids:
		if category=="全部" or info[id][2]==category or (category=="野餐" and menu.has(id)):stock_list.append(id)
	if selected in stock_list:page=int(stock_list.find(selected)/PER_PAGE)
	page=clampi(page,0,_pages()-1)
	if not selected in stock_list:selected="" if stock_list.is_empty() else stock_list[page*PER_PAGE]
	qty=1
	queue_redraw()

func _pages():
	return maxi(1,ceili(stock_list.size()/float(PER_PAGE)))

func _message(text,error=false):
	toast=text
	toast_left=3.5
	failed=error
	queue_redraw()

func _commit(verified=false):
	if sealed or committing or selected=="" or sheet!="":return
	if int(ledger.day)!=game.day:
		_sync()
		_refresh()
		_message("已跨日，请核对新清单。",true)
		return
	var id=selected
	if qty<1 or qty>_limit(id):
		_message(_block_text(id),true)
		return
	var lots=_quote(id,qty)
	var total=_value(lots)
	if tab==1 and id in RARE and (not verified or pending!=[game.day,id,qty,total]):
		pending=[game.day,id,qty,total]
		sheet="confirm"
		queue_redraw()
		return
	pending=[]
	var old=game.market_snapshot()
	committing=true
	var description="%s %s × %d"%[ACTIONS[tab],info[id][1],qty]
	var detail=_breakdown(lots)
	var units=qty
	var delta=total if tab in [1,3] else -total
	match tab:
		0:
			game.gold-=total
			game.change_item(id,qty)
		1:
			game.change_item(id,-qty)
			game.gold+=total
			if _quota(id)>0:detail="高价   "+detail
			_store_sale(id,lots)
		2:
			game.gold-=total
			game.change_item(id,qty)
			_undo_sale(id,qty)
		3:
			var count=_jobs()[id][1]
			units=count
			detail=_jobs()[id][3]+" 的委托"
			game.change_item(id,-count)
			ledger.done[id]=true
			var work=work_key(_jobs()[id])
			if REPLIES.has(work):
				if not ledger.get("works") is Dictionary:ledger.works={}
				ledger.works[work]=game.day
			game.gold+=total
			description="交付 %s × %d，收到 %d 金"%[info[id][1],count,total]
			if ledger.week_bonus!=_week():
				ledger.week_bonus=_week()
				game.story.stamps=int(game.story.get("stamps",0))+2
				description+=" 和 2 枚邮票"
				detail+="   ·   邮票 +2"
		4:
			var parts=_required(id)[1]
			var supplies=[]
			for k in parts:
				game.change_item(k,-parts[k])
				supplies.append(info[k][1]+" × "+str(parts[k]))
			detail="  ".join(supplies)
			game.gold-=total
			game.change_item(id,1)
			description=info[id][1]+" 制作完成"
			if id in ["pick","blade"]:
				description=info[id][1]+" 升至 %d 级   ·   "%game.stock(id)+("破岩" if id=="pick" else "伤害")+" +1"
	if tab<3:description+="   ·   "+("收入 " if delta>0 else "支付 ")+str(total)+" 金"
	ledger.receipts.append([tab,id,units,delta,game.gold,detail])
	if not game.save_game():
		game.market_restore(old)
		_sync()
		_refresh()
		_message("写入失败，本次交易已撤销。",true)
	else:
		_refresh()
		_message(description)
		if game.get("sounds")!=null:game.sounds.play("coin",-16.,.89 if tab==0 else 1.13)
	committing=false

func _block_text(id):
	match tab:
		1:return "野餐已留份，可在野餐篮取消" if Table.packed(game,id)>0 else "已给订菜留份" if Orders.keep(game,id)>0 else ("小灶已留料，可在小灶取消" if Table.reserved(game,id)>0 else "已为任务保留，暂不能出售")
		2:return "金币不足或今日无余量"
		3:
			if ledger.done.get(id,false):return "今天已交付"
			if Orders.keep(game,id)>0:return "订菜已留份，点右下方的菜篮查看"
			return "可交付库存不足"
		4:
			if _required(id).is_empty():return "已达到上限"
			if game.gold<_price(id):return "金币不足"
			return "材料不足"
	return "金币不足"

func _close():
	if not sealed and not committing:
		sealed=true
		closed.emit()

func _book_pages():
	return maxi(1,ceili(ledger.receipts.size()/float(ROWS)))

func _offer(id):
	if not id in premium:return
	if _quota(id)>0 and Table.sale(game,id)>0:
		_switch(1)
		selected=id
		_refresh()
		qty=mini(_quota(id),Table.sale(game,id))
	else:sheet="special"
	queue_redraw()

func _sheet_action(key):
	if key in ["back","keep"]:
		sheet=""
		pending=[]
	elif key=="accept" and sheet=="confirm":
		sheet=""
		_commit(true)
	elif sheet=="special" and key.begins_with("deal/"):_offer(key.substr(5))
	elif sheet=="book":
		if key=="buyback":_switch(2)
		elif key in ["prev","next"]:book_page=clampi(book_page+(1 if key=="next" else -1),0,_book_pages()-1)
	queue_redraw()

func _action(key):
	if sealed:return
	toast_left=0.
	if sheet!="":
		_sheet_action(key)
		return
	if key in ["book","special"]:
		sheet=key
		book_page=0
		queue_redraw()
		return
	if key.begins_with("deal/"):_offer(key.substr(5));return
	if key=="client" and tab==3 and delivered(game,selected) and _jobs().has(selected):
		find_client=_jobs()[selected][3]
		_close()
		return
	if key=="mine" and tab==4:
		mark_mine=true
		_close()
		return
	if key=="inside" and from_store and not committing:
		resume_store=true
		_close()
		return
	if key=="close":_close();return
	if key=="hearth":
		game.book.switch_hearth(self,-1,"market")
		return
	if key=="shop":_switch(0);return
	if key=="basket":
		show_basket=true
		queue_redraw()
		return
	if key=="replant" and show_basket and Orders.done(game):
		var i=Orders.last(game)
		_switch(0)
		selected=Orders.SEEDS[i]
		category="种子"
		_refresh()
		return
	if key in ["commit","hand_basket"]:
		if show_basket:Orders.deliver(self)
		else:_commit()
		return
	if key.begins_with("tab/"):_switch(int(key.substr(4)))
	elif key.begins_with("cat/"):
		category=key.substr(4)
		page=0
		selected=""
		_refresh()
	elif key.begins_with("item/"):
		show_basket=false
		selected=key.substr(5)
		qty=1
	elif key in ["next","prev"]:
		page=clampi(page+(1 if key=="next" else -1),0,_pages()-1)
		if not stock_list.is_empty():selected=stock_list[page*PER_PAGE]
		qty=1
	elif key.begins_with("q/"):
		qty=clampi(qty+int(key.substr(2)),1,maxi(1,_limit(selected)))
	queue_redraw()

func _hit(p):
	for k in zones:
		if zones[k].has_point(p):return k
	return ""


var menu_finger=-1
func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		menu_finger=-1
		pressed=""

func _gui_input(e):
	if e is InputEventScreenTouch:
		accept_event()
		if e.pressed:
			if menu_finger!=-1:return
			menu_finger=e.index
		elif menu_finger==e.index:
			menu_finger=-1
			if e.canceled:
				pressed=""
				queue_redraw()
				return
		else:return
		var click=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.position=e.position
		click.pressed=e.pressed
		e=click
	elif e is InputEventMouse and (e.device==InputEvent.DEVICE_ID_EMULATION or menu_finger!=-1):return
	if sealed:return
	if e is InputEventMouseMotion:
		var k=_hit(e.position)
		if hot!=k:
			hot=k
			mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hot else Control.CURSOR_ARROW
			queue_redraw()
	if e is InputEventMouseButton:
		accept_event()
		if e.button_index==MOUSE_BUTTON_LEFT:
			var k=_hit(e.position)
			if e.pressed:
				pressed=k
				touch_start=e.position
			else:
				var complete=pressed==k and k!=""
				var moved=e.position-touch_start
				pressed=""
				var swipe=absf(moved.x)>92. and absf(moved.x)>absf(moved.y)*1.7
				var shelf=touch_start.x<744 and touch_start.y>304 and touch_start.y<636
				if swipe and ((sheet=="" and shelf and _pages()>1) or sheet=="book"):
					_action("next" if moved.x<0. else "prev")
				elif complete and moved.length()<62.:_action(k)
			queue_redraw()
		elif e.pressed and (_pages()>1 or sheet=="book"):
			if e.button_index==MOUSE_BUTTON_WHEEL_UP:_action("prev")
			elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN:_action("next")

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		get_viewport().set_input_as_handled()
		if sheet!="":
			if e.keycode==KEY_ESCAPE:_action("back")
			elif sheet=="confirm" and e.keycode in [KEY_ENTER,KEY_KP_ENTER]:_action("accept")
			elif sheet=="book" and e.keycode in [KEY_LEFT,KEY_RIGHT]:_action("prev" if e.keycode==KEY_LEFT else "next")
			return
		match e.keycode:
			KEY_ESCAPE:_action("inside" if from_store else "close")
			KEY_K:_action("hearth")
			KEY_B:_action("book")
			KEY_H:_action("special")
			KEY_PAGEUP:_action("prev")
			KEY_PAGEDOWN:_action("next")
			KEY_LEFT:_action("q/-1")
			KEY_RIGHT:_action("q/1")
			KEY_ENTER, KEY_KP_ENTER:_action("commit")
			KEY_TAB:_switch((tab+(-1 if e.shift_pressed else 1)+5)%5)

func _process(dt):
	if toast_left>0.:
		toast_left-=dt
		if toast_left<=0.:queue_redraw()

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

# Painted at a nominal 64-pixel size. The same silhouettes are reused on the
# shelf, in the order detail and as the crafting material badges.
func _icon(id,x,y,scale_factor=1.0):
	if id in ["wood","herb","clay","orange","shell","egg","fish","jam","soup","vase","tomato","berry","pumpkin"]:
		preload("res://life_art.gd").icon(self,id,x,y,scale_factor)
		return
	draw_set_transform(Vector2(x,y),0,Vector2.ONE*scale_factor)
	var pine=Color("34834d")
	var lime=Color("84af43")
	var bark=Color("824426")
	var umber=Color("aa5d2a")
	var orange=Color("ed7226")
	var amber=Color("f8b637")
	var azure=Color("4ab8bd")
	var navy=Color("2b5974")
	var frost=Color("aeebdf")
	var metal=Color("678088")
	var tin=Color("b6c7c5")
	_card(-23,20,46,7,Color("59371725"),4)
	match id:
		"seed","tsd","bsd","psd":
			var band={"seed":TEAL,"tsd":Color("ce4429"),"bsd":Color("b33056"),"psd":Color("e88622")}[id]
			_card(-21,-25,42,51,Color("c18949"),5)
			_card(-18,-23,36,46,Color("f0cc89"),3)
			_card(-18,-16,36,31,Color("fff5db"),2)
			_card(-21,-27,42,7,band,3)
			_card(-19,19,38,4,band,2)
			_leaf(0,1,-2.55,15,pine)
			_leaf(0,0,-.78,15,lime)
			_stroke(0,0,0,8,3,pine)
			_stroke(-9,10,8,10,5,umber)
		"carrot":
			_leaf(7,-5,-1.57,24,pine)
			_leaf(8,-4,-.86,29,lime)
			_leaf(9,-5,-.24,23,pine)
			_shape([-8,-12,15,4,-17,25,-22,24],Color("bf491b"))
			_dot(3,-3,14,orange)
			_shape([-10,-10,13,6,-19,24,-22,22],orange)
			_stroke(-17,17,-3,-8,7,Color("ff9f31"))
			for i in 3:_stroke(-9-4*i,-4+8*i,-4-4*i,-1+8*i,2.6,Color("ffdf83"))
		"bread":
			_card(-28,-13,56,35,umber,16)
			_card(-28,-20,56,35,Color("e68a31"),16)
			_card(-24,-19,48,25,Color("f9b748"),13)
			for i in 3:_stroke(-13+i*12,-15,-8+i*12,-6,5,Color("ffeaa6"))
			_dot(17,4,2,umber)
			_dot(12,8,1.5,umber)
		"fiber":
			for i in 4:
				var sx=i*10-14
				_stroke(sx,-16+abs(sx)*.55,sx*.37,23,4,lime)
				_stroke(sx-3,-24+abs(sx)*.5,sx,-15+abs(sx)*.55,6,umber)
			_leaf(0,18,-.63,33,pine)
			_leaf(-1,17,-2.35,34,lime)
			_card(-12,8,24,8,amber,3)
			_dot(-3,12,4,orange)
		"stone","iron","copper":
			var base={"stone":Color("829190"),"iron":Color("485d72"),"copper":Color("c35d34")}[id]
			_shape([-27,-1,-15,-19,5,-23,24,-7,28,15,11,25,-18,21],base.darkened(.32))
			_shape([-27,-1,-15,-19,5,-23,24,-7,1,2],base.lightened(.34))
			_shape([-27,-1,1,2,11,25,-18,21],base)
			_shape([-11,7,0,-8,18,-12,24,9,4,21],base.lightened(.15))
			_shape([-11,7,0,-8,18,-12,5,5],base.lightened(.54))
			if id!="stone":_spark(-8,-11)
		"slime":
			_shape([-18,-5,0,-29,18,-5],azure)
			_dot(0,3,21,TEAL)
			_dot(0,1,20,azure)
			_dot(-5,3,13,frost)
			_dot(-9,-4,6,PALE)
			_spark(15,-20)
		"pearl","core":
			_dot(0,1,23,Color("79618c") if id=="pearl" else navy)
			_dot(-1,-2,21,Color("dbc0d9") if id=="pearl" else Color("8764a6"))
			_dot(-4,-5,16,Color("fff3e2") if id=="pearl" else Color("4a3b74"))
			_dot(-8,-10,7,Color.WHITE)
			_stroke(6,15,14,9,4,frost)
			if id=="core":
				draw_arc(Vector2.ZERO,15,.4,5.84,25,COIN,3.,true)
				_dot(0,0,6,amber)
			_spark(18,-17)
		"crystal":
			_shape([-23,-8,-13,-17,4,17,-7,25],navy)
			_shape([8,24,21,-15,28,-8,24,13],azure)
			_shape([-11,16,-8,-18,8,-30,19,-15,11,18,1,26],navy)
			_shape([-11,16,-8,-18,8,-30,4,-10,1,26],frost)
			_shape([8,-30,19,-15,4,-10],Color("ebfcff"))
			_shape([4,-10,19,-15,1,26],Color("5cd4e9"))
			_spark(5,-13)
		"pick","blade":
			_stroke(-21,23,11,-9,8,bark)
			_stroke(-20,21,10,-9,4,amber)
			if id=="pick":
				_shape([-24,-24,-1,-26,15,-17,26,1,26,22,16,3,2,-11],navy)
				_shape([-24,-24,-1,-26,15,-17,26,1,26,22,21,6,6,-13],tin)
				_card(2,-19,12,12,umber,3)
				_dot(8,-13,3,COIN)
			else:
				_shape([-9,1,17,-26,28,-27,22,-8,0,12],navy)
				_shape([-7,1,18,-24,28,-27,-2,5],frost)
				_shape([-2,5,28,-27,22,-10,2,9],azure)
				_stroke(-16,-2,4,17,5,amber)
				_dot(5,17,6,COIN)
				_spark(15,-13)
		"lamp":
			_card(-11,4,22,21,metal,5)
			_card(-20,17,40,9,navy,4)
			_card(-16,-14,32,26,navy,4)
			_card(-12,-10,24,19,COIN,3)
			_card(-8,-7,16,13,PALE,3)
			_shape([-24,-11,0,-27,24,-11],TEAL)
			_dot(0,-25,5,amber)
			_stroke(-22,-11,22,-11,5,navy)
			_spark(23,2)
		"bench":
			for n in [-1,1]:
				_card(16*n-6,-5,12,29,metal,4)
				_card(16*n-6,6,12,6,navy,1)
			_card(-29,-12,58,19,metal,5)
			_card(-29,-15,58,12,tin,4)
			_stroke(-24,-12,10,-12,3,PALE)
		"basket":
			draw_arc(Vector2(0,2),18,PI,TAU,28,COIN,5.,true)
			for i in 3:_dot(-14+i*14,-1-(i%2)*9,10,orange if i==1 else amber)
			_leaf(-9,-8,-2.6,20,lime)
			_shape([-25,1,25,1,20,22,-20,22],umber)
			for n in [-1,0,1]:_stroke(n*14,5,n*12,19,5,amber)
			_stroke(-25,2,25,2,7,COIN)
	draw_set_transform(Vector2.ZERO)

func _draw():
	zones.clear()
	draw_rect(Rect2(0,0,1280,800),Color("0d242bb0"))
	_card(55,45,1170,723,Color("4129128a"),34)
	_card(55,34,1170,723,PAPER,34,Color("fff8e6"),5)
	_card(60,39,1160,109,BAY,28)
	draw_rect(Rect2(60,107,1160,36),BAY)
	for i in 29:
		var c=Color("ffe3ad") if i%2==0 else Color("c75632")
		_card(60+i*40,114,40,37,c,17)
		draw_rect(Rect2(60+i*40,114,40,18),c)
	_icon("basket",117,78,1.12)
	if from_store:_pill("inside",163,51,171,54,"回店里",false,21)
	else:_text(167,77,250,"烤炉街集市",34,PAPER,false,true)
	_pill("hearth",359,51,114,54,"已留料" if Table.pin(game)>=0 else "小灶",false,20)
	_card(482,51,157,54,Color("ffeaac") if hot=="special" else COIN,27)
	zones["special"]=Rect2(482,51,157,54)
	_text(482,78,157,"今日高价",21,Color("844319"),true,true)
	_pill("book",651,51,165,54,"交易流水",false,20)
	_card(841,52,237,51,Color("103b36"),26)
	_coin(872,77,15)
	_text(900,77,161,"%d  金币"%game.gold,23,COIN,false,true)
	_pill("close",1102,51,95,53,"出门" if from_store else "离开",false,20)
	for i in 5:
		_pill("tab/"+str(i),89+i*222,172,211,57,TABS[i],tab==i,22)
	if tab<3:
		var w=mini(127,int(655/maxi(1,groups.size())))
		for i in groups.size():_pill("cat/"+str(groups[i]),89+i*w,244,w-8,52,groups[i],category==groups[i],19)
	else:
		var msg="每天三份委托，次晨换新" if tab==3 else "工具可升两级，庭灯与石凳各限一件"
		_text(97,271,417,msg,18,MUTE)
		if tab==4:_pill("mine",526,245,209,48,"标记矿洞",false,18)
		if tab==3:_text(495,271,230,"本周首单已领邮票" if ledger.week_bonus==_week() else "本周首单另赠 2 枚邮票",17,TEAL,true,true)
	for j in PER_PAGE:
		var n=page*PER_PAGE+j
		if n>=stock_list.size():break
		_tile(stock_list[n],89+(j%2)*333,308+int(j/2)*111)
	if tab==3:Orders.ticket(self)
	if show_basket:Orders.invoice(self)
	elif selected=="":
		_icon("basket",420,420,1.68)
		_text(99,505,640,"背包里还没有可出售的货物" if tab==1 else "今天还没有可回购的物品",24,BAY,true,true)
		_text(99,548,640,"收获后再来，或购入种子开始种植。" if tab==1 else "已卖物品可在当日按卖出价格买回来。",18,MUTE,true)
		_pill("shop",315,583,207,55,"去看看货物",true)
	else:
		_detail(selected)
	if _pages()>1:
		_pill("prev",91,639,126,49,"上一页",false,18,page>0)
		_text(222,663,99,"%d / %d"%[page+1,_pages()],18,BAY,true)
		_pill("next",322,639,126,49,"下一页",false,18,page+1<_pages())
		_text(454,663,280,"共 %d 种   ·   左右滑动翻页"%stock_list.size(),17,MUTE,true)
	else:
		var rule=["轻点货物查看详情，单次最多购买 99 件。","主线所需的胡萝卜会自动预留。","按卖出时的价格回购，最后卖出的先买回。","交付后立即结算，委托物品不进入回购清单。","点左上方「矿洞」采矿，通关首领层能解锁捷径。"][tab]
		_text(95,663,642,rule,18,MUTE,true)
	if selected=="":
		_card(767,250,423,472,Color("f4e6c8"),22,RULE)
		_icon("seed",975,413,2.07)
		_text(795,524,366,"明早八点，再见。",26,BAY,true,true)
		_text(797,574,362,"货架天天有新鲜的种子和面包。",18,MUTE,true)
	if toast_left>0:
		_card(93,694,642,44,Color("f6e2c3") if failed else Color("e1eacb"),15)
		_text(98,715,627,toast,19,RED if failed else BAY,true,true)
	elif tab<3:_ticker()
	else:_text(94,714,645,"货款当面结清     ·     每笔交易自动保存",17,MUTE,true)
	if sheet!="":
		zones.clear()
		draw_rect(Rect2(0,0,1280,800),Color("0c2428a9"))
		match sheet:
			"book":_book()
			"special":_offers()
			"confirm":_warning()

func _tile(id,x,y):
	var row=info[id]
	var key="item/"+id
	zones[key]=Rect2(x,y,320,100)
	var focus=selected==id and not show_basket
	_card(x,y,320,100,Color("e5efda") if focus else (Color("ffedc2") if key==hot else PALE),18,TEAL if focus else RULE,3 if focus else 1)
	_dot(x+51,y+49,36,Color("fcedcd") if focus else Color("f5ebd2"))
	_icon(id,x+51,y+50,1.04)
	var label=row[1]
	var extra="有 %d"%game.stock(id)
	var cost=_price(id)
	if tab==2:extra="余 %d"%int(ledger.sold[id])
	if tab==3:
		var order=_jobs()[id]
		label+=" × %d"%order[1]
		extra=order[3]
	if tab==4:extra="等级 %d"%game.stock(id) if id in ["pick","blade"] else "家具"
	_text(x+100,y+33,142,label,22,INK,false,true)
	_text(x+239,y+34,72,extra,16,MUTE,true)
	if tab==3 and ledger.done.get(id,false):
		_text(x+100,y+70,196,"今日已交付",18,TEAL)
	elif tab==4 and cost==0:
		_text(x+100,y+70,196,"已满级" if id in ["pick","blade"] else "已安放",18,TEAL)
	else:
		_coin(x+113,y+69,11)
		if tab==2 and ledger.lots[id].size()>1:
			var earlier=ledger.lots[id][0][1]
			_text(x+134,y+69,137,"%d / %d 金"%[cost,earlier],18,RED,false,true)
		elif tab==1 and _quota(id)>0:
			_text(x+134,y+69,70,str(cost)+" 金",19,RED,false,true)
			_card(x+200,y+54,65,31,Color("ffda8b"),10)
			_text(x+200,y+69,65,"高价",17,RED,true,true)
		else:_text(x+134,y+69,159,str(cost)+" 金"+(" + 材料" if tab==4 else ""),19,RED)
	if focus:
		_dot(x+288,y+71,13,TEAL)
		_stroke(x+282,y+71,x+287,y+76,2.8,PALE)
		_stroke(x+287,y+76,x+294,y+66,2.8,PALE)

func _detail(id):
	var row=info[id]
	var max_count=_limit(id)
	var unit=_price(id)
	var owned=game.stock(id)
	var available=Table.sale(game,id)
	var good=max_count>0
	var buying=tab in [0,2,4]
	var quote=_quote(id,qty)
	var value=_value(quote)
	_card(767,250,423,485,PALE,24,RULE,2)
	_card(785,269,387,112,Color("f4e7c9"),16)
	_dot(845,325,47,PALE)
	_icon(id,845,325,1.43)
	var rare=tab==1 and id in RARE
	_text(911,301,230,row[2]+("   ·   稀有材料" if rare else ""),17,RED if rare else MUTE)
	_text(910,332,240,row[1],27,BAY,false,true)
	var status="当前持有 %d 件"%owned
	if tab==4:
		if id in ["pick","blade"]:status="当前等级 %d / 2"%owned
		else:status="已安放在农场" if owned else "尚未制作"
	elif tab in [1,3]:status="可用 %d 件　已预留 %d 件"%[available,owned-available]
	elif tab==2:status="可回购 %d 件"%int(ledger.sold[id])
	_text(911,361,244,status,16,MUTE)
	if tab==3:
		var order=_jobs()[id]
		_text(797,408,366,order[3]+" 的委托",20,TEAL,false,true)
		_text(797,445,369,order[4],19,INK)
		_card(794,479,367,65,Color("f4e8ca"),14)
		_icon(id,826,511,.68)
		_text(854,511,210,"交付 %s"%row[1],19,INK)
		_text(1061,511,90,"%d / %d"%[available,order[1]],20,TEAL if good else RED,true)
	elif tab==4:
		_text(792,408,378,row[5],18,INK)
		var plan=_required(id)
		if not plan.is_empty():
			var i=0
			for material in plan[1]:
				var count=plan[1][material]
				var have=game.sellable(material)
				var y=450+39*i
				_icon(material,814,y,.53)
				_text(845,y,175,info[material][1],18,MUTE)
				_text(1040,y,109,"%s / %s"%[have,count],18,TEAL if have>=count else RED,true)
				i+=1
		else:_text(791,495,375,"已升级至最高等级" if id in ["pick","blade"] else "已在农场安放，欢迎回家看看",20,TEAL,true)
	else:
		var tip=row[5]
		if tab==1 and id in premium:
			tip="高价 %d 金还收 %d 件，超出按 %d 金。"%[_special_rate(id),_quota(id),row[4]] if _quota(id)>0 else "高价额度已用完，剩余按平价出售。"
		if tab==0 and Table.planned(game)>=0:
			var todo=Table.shopping(game,Table.planned(game))
			if not todo.is_empty():
				var items=[]
				for line in todo:items.append(line[3]+"×"+str(line[1]))
				tip="野餐缺  "+"、".join(items)
			else:tip="野餐材料齐了，回家用小灶。" if Table.cook_for(game,Table.planned(game))>=0 else "野餐备齐了，到手账查看邀约。"
		if tab==1 and Table.packed(game,id)>0:tip="野餐已留份，可在野餐篮取消。"
		elif tab==1 and Orders.keep(game,id)>0:tip="订菜已留份，可在田务中撤下约定。"
		elif tab==1 and Table.reserved(game,id)>0:tip="已留 "+Table.RECIPES[Table.pin(game)][1]+" 的食材，点已留料可改。"
		elif tab==2:
			var batches=ledger.lots[id]
			tip="先买回最后卖出的，过夜后清单清空。"
			if batches.size()>1:
				tip="先回购 %d 件，每件 %d 金，再按 %d 金。"%[batches.back()[0],unit,batches[0][1]]
		_text(790,414,380,tip,19,RED if tab==1 and _quota(id)>0 else INK)
		_text(791,458,252,_breakdown(quote) if tab in [1,2] else "每件 %d 金"%unit,18,MUTE)
		_text(1048,458,118,"最多 %d 件"%max_count,17,MUTE,true)
		_pill("q/-5",790,487,59,60,"−5",false,20,qty>1)
		_pill("q/-1",854,487,57,60,"−",false,25,qty>1)
		_text(911,517,73,str(qty),26,BAY,true,true)
		_pill("q/1",982,487,57,60,"+",false,25,qty<max_count)
		_pill("q/5",1044,487,57,60,"+5",false,20,qty<max_count)
		_pill("q/99",1106,487,64,60,"全部",false,17,qty<max_count)
	draw_dashed_line(Vector2(792,565),Vector2(1164,565),RULE,2.,6.)
	_text(791,594,176,"合计支付" if buying else "合计收入",19,MUTE)
	_text(989,594,166,("%d 金"%value) if unit>0 else "—",25,RED if buying else TEAL,true,true)
	var remain=game.gold-value if buying else game.gold+value
	if tab==3 and good and REPLIES.has(id):
		var note=consequence(game,_jobs()[id])
		_text(792,632,366,note,18,RED if "缺料" in note else MUTE,true)
	elif good:_text(792,632,366,"交易后剩余 %d 金币"%remain,18,MUTE,true)
	else:
		var msg=_block_text(id)
		if tab==4 and not _required(id).is_empty():msg+="，请先备齐金币和材料"
		_text(792,632,368,msg,17,RED,true)
	var title="确认"+ACTIONS[tab]
	if rare:title="核对稀有材料"
	if tab==4 and id in ["pick","blade"] and owned<2:title="升至 %d 级"%(owned+1)
	if tab==3 and good:title="交付给 "+_jobs()[id][3]
	if tab==3 and delivered(game,id):
		_pill("client",791,655,375,59,"标记"+_jobs()[id][3]+"的位置",true,21)
	else:_pill("commit",791,655,375,59,title,true,23,good)

func _ticker():
	_card(89,694,653,50,Color("f5dfac"),15)
	_text(92,719,94,"高价收购",18,RED,true,true)
	for i in 2:
		var id=premium[i]
		var key="deal/"+id
		var x=190+i*274
		zones[key]=Rect2(x,694,272,50)
		_card(x,696,272,46,Color("fff5d9") if hot!=key else PALE,14)
		_icon(id,x+29,719,.61)
		_text(x+53,719,78,info[id][1],18,BAY,false,true)
		_text(x+134,719,58,"%d 金"%_special_rate(id),17,RED,true,true)
		_text(x+191,719,76,"余 %d"%_quota(id) if _quota(id)>0 else "已满",17,MUTE,true)

func _panel(x,y,w,h,title):
	_card(x,y+9,w,h,Color("34261377"),31)
	_card(x,y,w,h,PAPER,30,PALE,4)
	_card(x+4,y+4,w-8,88,BAY,26)
	draw_rect(Rect2(x+4,y+56,w-8,36),BAY)
	draw_rect(Rect2(x+4,y+89,w-8,4),COIN)
	_text(x+34,y+47,w-196,title,28,PAPER,false,true)
	_pill("back",x+w-139,y+21,111,52,"返回",false,20)

func _offers():
	_panel(145,96,990,608,"今日高价收购   /   第 %d 天"%game.day)
	_text(173,226,933,"每天轮换两种农产，限额内按高价结算。卖得更多也没关系，超出部分按平价收购。",20,INK,true)
	for i in 2:
		var id=premium[i]
		var x=177+i*474
		var base=int(info[id][4])
		var bonus=_special_rate(id)-base
		var quota=_quota(id)
		var cap=SPECIAL[id][1]
		var available=Table.sale(game,id)
		_card(x,263,452,334,PALE,23,RULE,2)
		_dot(x+75,336,50,Color("f8eac9"))
		_icon(id,x+75,337,1.42)
		_text(x+148,301,170,info[id][1],27,BAY,false,true)
		_card(x+305,281,123,39,Color("ffdf92"),15)
		_text(x+305,301,123,"每件多 %d 金"%bonus,16,RED,true,true)
		_text(x+147,353,118,"平价 %d 金"%base,19,MUTE)
		_text(x+252,352,155,"高价 %d 金"%_special_rate(id),24,RED,false,true)
		_text(x+28,412,244,"高价剩余   %d / %d 件"%[quota,cap],19,INK)
		_text(x+275,412,148,"可售 %d 件"%available,18,TEAL,true)
		for n in cap:
			var w=395./cap
			_card(x+28+w*n,437,w-6,10,TEAL if n<quota else HAZE,5)
		_text(x+26,480,400,SPECIAL[id][2],18,MUTE,true)
		var label="选取 %d 件去出售"%mini(quota,available) if available>0 else "背包暂无可售物品"
		_pill("deal/"+id,x+24,516,404,58,label if quota>0 else "今日高价已收满",true,21,quota>0 and available>0)
	_text(173,637,934,"当日可按原成交价买回，回购不返还高价额度。",19,BAY,true,true)
	_text(175,671,930,"睡醒后高价清单和收购额度一同更新。",17,MUTE,true)

func _book():
	var income=0
	var spent=0
	var history=ledger.receipts
	for r in history:
		if r[3]>0:income+=r[3]
		else:spent-=r[3]
	_panel(128,42,1024,716,"集市交易流水   /   第 %d 天"%game.day)
	var net=income-spent
	for i in 3:
		var x=157+i*325
		_card(x,153,314,61,Color("e6efda") if i==0 else (Color("f7dfc0") if i==1 else Color("f2e7c8")),17)
		_text(x+17,184,103,["今日收入","今日支出","今日净额"][i],18,MUTE)
		_text(x+126,184,172,str([income,spent,net][i])+" 金",23,TEAL if i==0 or (i==2 and net>=0) else RED,true,true)
	_text(178,245,167,"最近一笔在前",17,MUTE)
	_text(397,245,345,"明细",17,MUTE)
	_text(780,245,162,"收支",17,MUTE,true)
	_text(960,245,133,"交易后余额",17,MUTE,true)
	if history.is_empty():
		_icon("basket",640,389,1.9)
		_text(176,482,928,"今天还没有新的交易",26,BAY,true,true)
		_text(176,531,928,"买卖、回购、委托和工坊的账目都会记在这里。",19,MUTE,true)
	for i in ROWS:
		var n=history.size()-1-book_page*ROWS-i
		if n<0:break
		var entry=history[n]
		var y=265+i*71
		var delta=int(entry[3])
		_card(155,y,969,66,PALE if i%2==0 else Color("f7eacb"),13)
		_icon(entry[1],193,y+32,.76)
		_text(235,y+33,155,ACTIONS[entry[0]]+" "+info[entry[1]][1],19,BAY,false,true)
		_text(401,y+33,57,"× "+str(entry[2]),18,MUTE)
		_text(467,y+33,300,entry[5],17,MUTE)
		_text(780,y+33,162,("+" if delta>0 else "")+str(delta)+" 金",21,TEAL if delta>0 else RED,true,true)
		_text(960,y+33,133,str(entry[4])+" 金",19,INK,true)
	_pill("prev",156,634,148,55,"上一页",false,19,book_page>0)
	_text(308,661,125,"%d / %d"%[book_page+1,_book_pages()],19,BAY,true)
	_pill("next",440,634,148,55,"下一页",false,19,book_page+1<_book_pages())
	_text(608,662,209,"共 %d 笔"%history.size(),18,MUTE,true)
	_pill("buyback",832,634,290,55,"查看今日回购",true,20)
	_text(166,721,948,"流水只记集市交易，次日清空。委托和锻造的材料不可回购。",17,MUTE,true)

func _warning():
	_panel(290,161,700,481,"核对稀有材料")
	var id=pending[1]
	_card(321,280,637,117,Color("f4e7c9"),22)
	_dot(394,338,47,PALE)
	_icon(id,394,338,1.36)
	_text(464,316,235,"%s × %d"%[info[id][1],pending[2]],24,BAY,false,true)
	_text(464,362,279,"出售后剩余 %d 件"%(game.stock(id)-pending[2]),19,INK)
	_text(721,338,208,"收入 %d 金"%pending[3],24,TEAL,true,true)
	_text(321,442,638,RARE[id],21,RED,true,true)
	_text(321,486,638,"今天可按原成交价买回，过夜后无法回购。",19,MUTE,true)
	_pill("keep",326,538,296,69,"保留材料",true,22)
	_card(653,538,300,69,Color("903316") if hot=="accept" else RED,33)
	zones["accept"]=Rect2(653,538,300,69)
	_text(653,572,300,"仍然出售",22,PALE,true,true)
