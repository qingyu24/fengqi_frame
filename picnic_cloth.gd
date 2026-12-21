extends Control
## Shared dishes stay in the world. The host decides when to debit the pantry.
signal finished(result:Dictionary)
const Garden=preload("res://picnic_meadow.gd")
const PEOPLE=preload("res://town.gd").PEOPLE
const FONT=preload("res://NotoFarm.ttf")
const NEXT=Rect2(954,683,287,83)
const EXIT=Rect2(1094,26,148,64)
const RESET=Rect2(904,26,169,64)
const INK=Color("193e36")
const IVORY=Color("fff3d1")
const MANGO=Color("ffcd68")
const PANEL=Color("123c36ef")
const UNSET=Vector2(-200,-200)
const NO_TOUCH=-17
const TABLE=[Vector2(478,278),Vector2(743,405),Vector2(821,226),Vector2(415,465)]
const RADIUS=[85.,85.,55.,55.]
const NAMES=[["鲜橘","烤面包"],["橘子酱","切片面包"],["鱼汤","草莓"]]
const WORDS=["我把橘子分好了。你尝尝，哪一瓣最甜？","这一罐，我想留一点抹在明早的第一片面包上。","让汤稍微晾一晾。先把红透的那颗草莓挑给你。"]
var game
var companion=2
var course=0
var phase="arrange"
var spots=[UNSET,UNSET,UNSET,UNSET]
var field
var hud
var clock=0.
var supper=0.
var focus=-1
var finger=NO_TOUCH
var held=-1
var origin=Vector2.ZERO
var pointer=Vector2.ZERO
var moved=false
var info=""
var hint_time=0.
var last_set=-1
var settle=0.
var done=false
var paused=false
var keys=false
var _keyboard=[KEY_1,KEY_2,KEY_3,KEY_4]

func at(i):
	return spots[i] if spots[i]!=UNSET else Vector2(242+i*181,704)
func rest(i):return TABLE[i]
func ready_to_share():return spots[0]!=UNSET and spots[1]!=UNSET
func _ready():
	size=Vector2(1280,800)
	clip_contents=true
	mouse_filter=MOUSE_FILTER_STOP
	var world=SubViewport.new()
	world.size=Vector2i(1280,800) if not OS.has_feature("mobile") else Vector2i(960,600)
	world.own_world_3d=true
	world.gui_disable_input=true
	world.msaa_3d=Viewport.MSAA_DISABLED if OS.has_feature("mobile") else Viewport.MSAA_2X
	add_child(world)
	field=Garden.new()
	world.add_child(field)
	field.build(course)
	var plane=TextureRect.new()
	plane.texture=world.get_texture()
	plane.mouse_filter=MOUSE_FILTER_IGNORE
	plane.size=size
	plane.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	add_child(plane)
	hud=Control.new()
	hud.size=size
	hud.mouse_filter=MOUSE_FILTER_IGNORE
	hud.draw.connect(_draw_hud)
	add_child(hud)
	_process(0.)

func _place(i,p):
	var margin=RADIUS[i]
	var x=clampf(p.x,298+margin,975-margin)
	var y=clampf(p.y,132+margin*.78,578-margin*.78)
	return Vector2(x,y)
func _free(i,p):
	for j in 4:
		if i==j or spots[j]==UNSET:continue
		if ((p-spots[j])*Vector2(1.,1.187)).length()<RADIUS[i]+RADIUS[j]+3:return false
	return true
func _nearby(i,p):
	var q=_place(i,p)
	if _free(i,q):return q
	# A tiny nudge keeps the lifted crockery close to the intended place.
	for r in 20:
		for k in 20:
			var a=k*TAU/20
			var pt=_place(i,p+Vector2(cos(a),sin(a))*(r+1)*11.)
			if _free(i,pt):return pt
	for x in 7:
		for y in 4:
			q=_place(i,Vector2(300+x*107,183+y*114))
			if _free(i,q):return q
	return UNSET
func _sound(tag,pitch=1.):
	if game!=null and game.sounds:game.sounds.play(tag,-14.,pitch)
func _notice(s):
	info=s
	hint_time=2.27
	hud.queue_redraw()
func _lay(i,p):
	if p.y>627:
		spots[i]=UNSET
		_sound("hoe",1.14)
	else:
		var q=_nearby(i,p)
		if q==UNSET:
			_notice("这里有些挤了，换个位置吧。")
			return
		spots[i]=q.round()
		_sound("plucked",[.895,1.126,1.34,1.608][i])
	hint_time=0.
	last_set=i
	settle=.388
	focus=i if keys else -1
	hud.queue_redraw()
func _next():
	if phase=="arrange":
		if not ready_to_share():
			_notice("再摆一份"+NAMES[course][0 if spots[0]==UNSET else 1]+"。")
			return
		hint_time=0.
		field.marker.hide()
		focus=-1
		phase="served"
		_sound("ding",.799)
		hud.queue_redraw()
	elif supper>.34:
		var layout=[]
		for p in spots:layout.append([] if p==UNSET else [roundi(p.x),roundi(p.y)])
		_finish({"course":course,"layout":layout})
func _finish(result):
	if done:return
	done=true
	set_process_input(false)
	finished.emit(result)
func _reset():
	for i in 4:spots[i]=UNSET
	focus=-1
	settle=0.
	hint_time=0.
	_sound("seed",.79)
	hud.queue_redraw()
func _hit(p):
	if EXIT.has_point(p):return 4
	if NEXT.has_point(p):return 5
	if p.distance_to(Vector2(1164,400) if phase=="arrange" else Vector2(1132,531))<92:return 7
	if phase=="arrange":
		if RESET.has_point(p):return 6
		var best=INF
		var picked=-1
		for i in 4:
			var d=p.distance_to(at(i))
			if spots[i]==UNSET and p.y>=681 and absf(p.x-at(i).x)<83:return i
			if d<=RADIUS[i]+16 and d<best:
				best=d
				picked=i
		return picked
	return -1
func _cancel():
	finger=NO_TOUCH
	held=-1
	moved=false
	if is_instance_valid(hud):hud.queue_redraw()
func _press(id,p):
	if finger!=NO_TOUCH:return
	keys=false
	focus=-1
	held=_hit(p)
	if held<0:
		if phase=="arrange" and p.y<610:
			for i in 4:
				if spots[i]==UNSET:
					held=i
					moved=true
					break
		if held<0:return
	origin=p
	pointer=p
	finger=id
	if held<4:_sound("seed",1.38)
	hud.queue_redraw()
func _drag(id,p):
	if id!=finger:return
	pointer=p
	if pointer.distance_to(origin)>13:moved=true
func _release(id,p):
	if id!=finger:return
	_drag(id,p)
	var i=held
	var dragging=moved
	_cancel()
	if i>=4:
		if _hit(p)!=i:return
		match i:
			4:_finish({})
			5:_next()
			6:_reset()
			7:
				field.greet=1.
				_sound("bird",1.25)
				hud.queue_redraw()
	elif i>=0:
		if dragging:_lay(i,p)
		elif spots[i]==UNSET:_lay(i,rest(i))
		else:
			focus=i
			_notice("拖动可以换位置。移回木板就能收起。")
func _key(k,repeated):
	if finger!=NO_TOUCH:return
	if k in [KEY_ESCAPE,KEY_BACK]:
		_finish({})
		return
	if k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
		if not repeated:_next()
		return
	if phase!="arrange":return
	keys=true
	if k==KEY_R:
		_reset()
	elif k in _keyboard:
		focus=_keyboard.find(k)
		if spots[focus]==UNSET:_lay(focus,rest(focus))
	elif k in [KEY_BACKSPACE,KEY_DELETE] and focus>=0:
		_lay(focus,Vector2(0,720))
	elif k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_A,KEY_D,KEY_W,KEY_S]:
		if focus<0:focus=0
		if spots[focus]==UNSET:_lay(focus,rest(focus))
		var offset=Vector2(float(k in [KEY_RIGHT,KEY_D])-float(k in [KEY_LEFT,KEY_A]),float(k in [KEY_DOWN,KEY_S])-float(k in [KEY_UP,KEY_W]))
		var pt=_place(focus,spots[focus]+17.*offset)
		if _free(focus,pt):spots[focus]=pt
	hud.queue_redraw()
func _notification(what):
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		paused=true
		_cancel()
	elif what in [NOTIFICATION_WM_WINDOW_FOCUS_IN,NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:paused=false

func _input(e):
	if done or not is_visible_in_tree():return
	if e is InputEventKey:
		if e.pressed:_key(e.keycode,e.echo)
	elif e is InputEventScreenTouch:
		if e.canceled:
			if finger==e.index:_cancel()
		elif e.pressed:_press(e.index,make_canvas_position_local(e.position))
		else:_release(e.index,make_canvas_position_local(e.position))
	elif e is InputEventScreenDrag:_drag(e.index,make_canvas_position_local(e.position))
	elif e is InputEventMouseButton:
		if e.device!=InputEvent.DEVICE_ID_EMULATION and e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed:_press(-1,make_canvas_position_local(e.position))
			else:_release(-1,make_canvas_position_local(e.position))
	elif e is InputEventMouseMotion:
		if e.device!=InputEvent.DEVICE_ID_EMULATION:_drag(-1,make_canvas_position_local(e.position))
	else:return
	get_viewport().set_input_as_handled()

func _world(p,up=0.):
	return Vector3((p.x-640.)*.01,up,(p.y-400.)*.0125+.287)
func _process(dt):
	if done or paused:return
	clock+=dt
	if phase=="served":supper+=dt
	if hint_time>0.:
		hint_time=maxf(0.,hint_time-dt)
		if hint_time<=0.:hud.queue_redraw()
	settle=maxf(0.,settle-dt)
	if field.greet>0:
		field.greet=maxf(0.,field.greet-dt*1.39)
		hud.queue_redraw()
	field.move(clock,supper)
	field.marker.hide()
	for i in 4:
		var p=at(i)
		var n=field.dishes[i]
		n.visible=phase=="arrange" or spots[i]!=UNSET
		var h=0.
		var lift=1.
		var tip=0.
		if held==i:
			h=.623
			if moved:
				p=pointer
				tip=.1*sin(clock*4.51)
		elif last_set==i and settle>0.:
			h=.163*pow(settle/.388,2.)*absf(sin(settle*11.8))
			lift=1.+h*.763
		if supper>0.:
			var a=clampf((supper-.08*i)/.763,0.,1.)
			h=.425*sin(PI*a)
			tip=(1.-2.*(i%2))*.229*sin(a*PI)
		n.position=_world(p,h+.012)
		n.rotation=Vector3(0.,.158*sin(i*4.372+.77),tip)
		n.scale=Vector3.ONE*lift
		if focus==i or held==i:
			field.marker.visible=true
			field.marker.position=_world(_place(i,p) if held==i and moved and p.y<627 else p,.014)
			field.marker.scale=Vector3.ONE*(1. if i<2 else .644)

func _tile(r,color,k=21):
	var box=StyleBoxFlat.new()
	box.bg_color=color
	box.set_corner_radius_all(k)
	hud.draw_style_box(box,r)
func _word(x,y,s,sz,color,w):
	var base=(FONT.get_ascent(sz)-FONT.get_descent(sz))*.5
	hud.draw_string(FONT,Vector2(x,y+base),s,HORIZONTAL_ALIGNMENT_CENTER,w,sz,color)
func _button(rect,title,bg,fg):
	_tile(rect,bg)
	_word(rect.position.x,rect.get_center().y,title,24,fg,rect.size.x)
func _heart(p,k):
	hud.draw_circle(p+Vector2(-7,-5)*k,9*k,Color("eb5733"),true,-1,true)
	hud.draw_circle(p+Vector2(7,-5)*k,9*k,Color("eb5733"),true,-1,true)
	hud.draw_colored_polygon(PackedVector2Array([p+Vector2(-15,-1)*k,p+Vector2(15,-1)*k,p+Vector2(0,15)*k]),Color("eb5733"))
	hud.draw_circle(p+Vector2(-9,-8)*k,2.3*k,IVORY,true,-1,true)
func _draw_hud():
	if field.greet>0.:
		var ctr=Vector2(1152,314) if phase=="arrange" else Vector2(1141,421)
		for i in 3:_heart(ctr+Vector2(32*(i-1),-107*(1.-field.greet)-(i%2)*23),sin(field.greet*PI)+.01)
	_tile(Rect2(30,26,472,65),PANEL)
	_tile(Rect2(53,45,7,27),MANGO,3)
	_word(72,58,"河岸野餐   /   和"+PEOPLE[companion][0]+"坐一会儿",25,IVORY,405)
	_button(EXIT,"先收起",PANEL,IVORY)
	if phase=="arrange":
		_button(RESET,"重新摆",PANEL,IVORY)
		var ready=ready_to_share()
		_button(NEXT,"一起吃吧" if ready else "开饭",MANGO if ready else PANEL,INK if ready else IVORY)
		for i in 4:
			if held==i and moved:continue
			var r=Rect2(173+i*181,744 if spots[i]==UNSET else 690,138,43)
			_tile(r,Color("204338ed") if spots[i]==UNSET else Color("804621cc"),17)
			var title=NAMES[course][i] if i<2 else ["红茶","橘汁"][i-2]
			_word(r.position.x,r.get_center().y,("✓  " if spots[i]!=UNSET else "")+title,20,IVORY,r.size.x)
		var msg="拖到布上，或轻点摆好两道菜。"
		if keys:msg="数字键 1 到 4 取餐，方向键移动，空格开饭。"
		elif ready:msg="摆好了。还想添杯茶吗？" if spots[2]==UNSET or spots[3]==UNSET else "嘘。兔子过来了，摸摸它？"
		if hint_time>0:msg=info
		if held<0:
			var w=FONT.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+53
			_tile(Rect2(640-w*.5,562,w,52),Color("18332bdd"),25)
			_word(640-w*.5,588,msg,21,IVORY,w)
	else:
		_tile(Rect2(45,675,882,99),PANEL,27)
		_word(63,722,PEOPLE[companion][0],26,MANGO,114)
		_word(188,722,WORDS[course],23,IVORY,719)
		_button(NEXT,"分给彼此",MANGO,INK)
