extends Control
## All moves are staged on the actual room nodes. The character and its
## navigation state stay suspended until the user explicitly accepts or exits.
signal finished(saved:bool)
var plan
var room
var state
var active="bench"
var palette=""
var preview=false
var modal=false
var done=false
var undo=[]
var redo=[]
var zones={}
var hover=""
var message=""
var timer=0.
var warning=false
var grip=-99
var held=""
var origin=Vector2.ZERO
var offset=Vector2.ZERO
var dragging=false
var candidate=[]
var problem=""
var old_camera
var old_size
var old_lit
var mesh
var t=0.
var refresh=0.
const INK="193e3e"
const TEAL="236d64"
const NIGHT="102e37"
const GOLD="ffd172"
const PAPER="fff2d2"
const MINT="9ef2ce"
const ERROR="ff8269"
const CATEGORIES={"rug":"地毯","wall":"墙面","lamp":"吊灯","display":"陈列"}
const NAV=["down","left","up","right"]

func _ready():
	size=Vector2(1280,800)
	mouse_filter=MOUSE_FILTER_STOP
	room=plan.room
	if room.bedroom:active="bed"
	state=plan.initial.duplicate(true)
	old_camera=room.cam.transform
	old_size=room.cam.size
	old_lit=room.lit
	mesh=room.group(room)
	for n in range(-21,22):
		room._brick(mesh,n*.25,.047,0,.012 if n%2==0 else .006,.004,7.24,"ffdf97" if n%2==0 else "d9964c")
	for n in range(-14,15):
		room._brick(mesh,0,.048,n*.25,10.61,.004,.012 if n%2==0 else .006,"ffdf97" if n%2==0 else "d9964c")
	room.batch(mesh)
	for child in mesh.get_children():child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_view(false)

func _view(is_preview):
	preview=is_preview
	mesh.visible=not preview
	room.hero.hide()
	room.hero_shadow.hide()
	room.lit=old_lit if preview else true
	room._illumination()
	if preview:
		room.cam.transform=old_camera
		room.cam.size=old_size
	else:
		var look=Vector3(0,.96,0)
		room.cam.size=11.23
		room.cam.position=look+Vector3(0,17.6,13.6)
		room.cam.look_at(look)
	timer=0.
	queue_redraw()

func _process(delta):
	if done:return
	t+=delta
	refresh+=delta
	timer-=delta
	if refresh>.046:
		room.anim_time+=refresh
		room._animate(refresh)
		refresh=0.
		queue_redraw()

func _tell(text,err=false):
	message=text
	timer=3.4 if err else 2.4
	warning=err
	queue_redraw()

func pick(k):
	if not k in plan.MOVABLE:return
	active=k
	palette=""
	timer=0.
	queue_redraw()

func _commit(next):
	if next==state:return true
	var why=plan.validate(next)
	if why!="":
		plan.show_state(state)
		_tell(why+"，请换个位置",true)
		return false
	undo.append(state)
	if undo.size()>60:undo.pop_front()
	redo.clear()
	state=next
	plan.show_state(state)
	timer=0.
	room._sound("seed",1.08)
	queue_redraw()
	return true

func move_to(p):
	var next=state.duplicate(true)
	var new_pos=p.snapped(Vector2.ONE*plan.STEP)
	next.layout[active]=[new_pos.x,new_pos.y,state.layout[active][2]]
	return _commit(next)

func choose_style(key,i):
	if key not in plan.OPTIONS or i<0 or i>=plan.OPTIONS[key].size():return false
	var need=plan.requirement(key,i)
	if need!="":
		_tell("解锁"+plan.OPTIONS[key][i]+"  ·  "+need,true)
		return false
	var next=state.duplicate(true)
	next[key]=i
	if key=="display":active="plant"
	return _commit(next)

func _rotate(direction=1):
	var next=state.duplicate(true)
	var row=next.layout[active]
	row[2]=posmod(row[2]+direction,4)
	if plan.validate(next)=="":
		_commit(next)
		return
	# A nearby legal centre lets a long cabinet turn while against a wall.
	var before=Vector2(row[0],row[1])
	for step in 3:
		for dir in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN,Vector2.ONE,Vector2(-1,1),Vector2(1,-1),-Vector2.ONE]:
			var p=(before+dir*plan.STEP*(step+1)).snapped(Vector2.ONE*plan.STEP)
			row[0]=p.x
			row[1]=p.y
			if plan.validate(next)=="":
				_commit(next)
				_tell("已旋转并移至附近空位")
				return
	_tell("没有转身空间，先移到空地",true)

func _step_history(revert):
	var source=undo if revert else redo
	if source.is_empty():return
	var other=redo if revert else undo
	other.append(state)
	state=source.pop_back()
	plan.validate(state)
	plan.show_state(state)
	room._sound("seed",.91)
	_tell("已撤销" if revert else "已重做")

func _exit(saved):
	if done:return
	done=true
	room.lit=old_lit
	room._illumination()
	room.cam.transform=old_camera
	room.cam.size=old_size
	room.hero.show()
	room.hero_shadow.show()
	mesh.free()
	hide()
	finished.emit(saved)

func _save():
	var result=plan.persist(state)
	if result!="":
		modal=false
		_tell(result,true)
		return
	_exit(true)

func act(key):
	if done:return
	if modal:
		match key:
			"save":_save()
			"discard":_exit(false)
			"back","stay":modal=false
		queue_redraw()
		return
	match key:
		"back":
			if preview:_view(false)
			elif state==plan.initial:_exit(false)
			else:modal=true
		"save":_save()
		"rotate":_rotate()
		"reverse":_rotate(-1)
		"undo":_step_history(true)
		"redo":_step_history(false)
		"reset":
			if _commit(plan.defaults()):_tell("已恢复初始布置，可撤销")
		"preview":_view(not preview)
		"light":
			room.lit=not room.lit
			room._illumination()
		"left","up","right","down":
			var row=state.layout[active]
			move_to(Vector2(row[0],row[1])+plan.DIR[NAV.find(key)]*plan.STEP)
		"objects":palette=""
		_:
			if key.begins_with("pick:"):pick(key.substr(5))
			elif key.begins_with("style:"):
				var kind=key.substr(6)
				palette="" if kind==palette else kind
				timer=0.
			elif key.begins_with("color:") and palette!="":
				choose_style(palette,int(key.substr(6)))
	queue_redraw()

func _hit(p):
	for key in zones:
		if zones[key].has_point(p):return key
	if modal or preview:return ""
	var origin3=room.cam.project_ray_origin(p)
	var ray=room.cam.project_ray_normal(p)
	var target="floor"
	var distance=INF
	for k in plan.boxes:
		var hit=plan.bounds(k,plan.boxes[k]).intersects_ray(origin3,ray)
		if hit==null:continue
		var d=origin3.distance_squared_to(hit)
		if d<distance:
			target="model:"+k
			distance=d
	return target

func _ground(at):
	var v=Plane(Vector3.UP,0.).intersects_ray(room.cam.project_ray_origin(at),room.cam.project_ray_normal(at))
	return Vector2(v.x,v.z)

func _begin(id,p):
	if grip!=-99:return
	grip=id
	origin=p
	held=_hit(p)
	if held.begins_with("model:"):
		var k=held.substr(6)
		if k in plan.FIXED:
			_tell(plan.title(k)+"固定在墙边",true)
			return
		pick(k)
		offset=plan.boxes[k].get_center()-_ground(p)
	queue_redraw()

func _drag(id,p):
	if id!=grip or not held.begins_with("model:") or held.substr(6)!=active:return
	if not dragging and p.distance_to(origin)<9:return
	dragging=true
	var loc=(_ground(p)+offset).snapped(Vector2.ONE*plan.STEP)
	var row=[loc.x,loc.y,state.layout[active][2]]
	if candidate==row:return
	candidate=row
	var next=state.duplicate(true)
	next.layout[active]=row
	problem=plan.validate(next)
	plan.place(active,row,.126)
	queue_redraw()

func _drop(id,p,cancel=false):
	if id!=grip:return
	grip=-99
	var key=held
	held=""
	if dragging:
		dragging=false
		var row=candidate
		candidate=[]
		var reason=problem
		problem=""
		if cancel or reason!="":
			plan.validate(state)
			plan.show_state(state)
			if not cancel:_tell(reason+"，已放回原处",true)
		else:
			plan.show_state(state)
			move_to(Vector2(row[0],row[1]))
		queue_redraw()
		return
	if cancel or p.distance_to(origin)>42 or key!=_hit(p):return
	if key=="floor":
		var point=_ground(p)
		if plan.FLOOR.has_point(point):
			palette=""
			move_to(point)
	elif not key.begins_with("model:") and key!="":act(key)

func _keyboard(e):
	if e.keycode in [KEY_ESCAPE,KEY_BACK]:
		if dragging:_drop(grip,origin,true)
		elif palette!="" and not modal and not preview:palette=""
		else:act("back")
		return
	if modal or grip!=-99:return
	if e.keycode==KEY_ENTER or e.keycode==KEY_KP_ENTER:act("save")
	elif e.keycode==KEY_P:act("preview")
	elif not preview:
		match e.keycode:
			KEY_TAB:
				var index=plan.MOVABLE.find(active)
				pick(plan.MOVABLE[posmod(index+(-1 if e.shift_pressed else 1),plan.MOVABLE.size())])
			KEY_R:act("rotate")
			KEY_Q:act("reverse")
			KEY_Z:act("redo" if e.shift_pressed else "undo")
			KEY_Y:act("redo")
			KEY_LEFT,KEY_A:act("left")
			KEY_RIGHT,KEY_D:act("right")
			KEY_UP,KEY_W:act("up")
			KEY_DOWN,KEY_S:act("down")

func _input(e):
	if done:return
	if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION:return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if e.pressed and not e.echo:_keyboard(e)
	elif e is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
		_drag(e.index,e.position)
	elif e is InputEventMouseMotion:
		if grip==-1:_drag(-1,e.position)
		else:
			hover=_hit(e.position)
			mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hover!="" and hover!="floor" else Control.CURSOR_ARROW
	elif e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()
		var id=e.index if e is InputEventScreenTouch else -1
		if e.pressed:_begin(id,e.position)
		else:_drop(id,e.position,e.canceled)

func _notification(code):
	if code in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT] and grip!=-99:_drop(grip,origin,true)

func tile(x,y,w,h,col,r=18,border="",n=1):
	room._card(self,x,y,w,h,col,r,Color.TRANSPARENT if border=="" else Color(border),n)

func text_at(x,y,w,label,fs,c=PAPER,bold=false):
	room._text(self,x,y,w,label,fs,c,bold)

func circle(x,y,r,c):
	draw_circle(Vector2(x,y),r,Color(c),true,-1,true)

func button(key,x,y,w,h,title,main=false,enabled=true,fs=21):
	if enabled:zones[key]=Rect2(x,y,w,h)
	var bg=GOLD if main else PAPER
	if not enabled:bg="29484e"
	elif key in [hover,held]:bg="ffbb54" if main else "ffe6a3"
	tile(x,y+3,w,h,"0a20266b")
	tile(x,y,w,h,bg,18,"f6c078" if main else ("fdf4da" if enabled else "385962"))
	text_at(x+4,y+h*.49,w-8,title,fs,INK if enabled else "a7bfba",true)

func _swatch(x,y,key,i):
	var ink=Color(plan.TINT[key][i])
	circle(x,y,15,"0e3942")
	circle(x,y,12,ink)
	circle(x-3,y-4,4,ink.lightened(.54))

func _style_tabs():
	tile(16,127,172,508,"123b42f6",23,"557671",2)
	text_at(20,161,164,"软装搭配",23,GOLD,true)
	var n=0
	for key in CATEGORIES:
		var y=194+n*107
		var id="style:"+key
		zones[id]=Rect2(25,y,154,98)
		var selected=palette==key
		tile(25,y,154,98,"fae3ae" if selected else ("336e6c" if id in [hover,held] else "245357"),17)
		var current=state[key]
		_swatch(53,y+29,key,current)
		text_at(69,y+29,81,CATEGORIES[key],18,INK if selected else MINT)
		text_at(29,y+66,146,plan.OPTIONS[key][current],21,INK if selected else PAPER,true)
		n+=1

func _arrow(x,y,index):
	var d=plan.DIR[index]
	var side=d.orthogonal()
	var key=NAV[index]
	zones[key]=Rect2(x-29,y-29,58,58)
	circle(x,y+3,27,"0f2d38")
	circle(x,y,27,GOLD if key in [hover,held] else PAPER)
	var p=Vector2(x,y)
	draw_polyline(PackedVector2Array([p-d*5.-side*11.,p+d*6.,p-d*5.+side*11.]),Color(INK),5,true)

func _move_pad():
	tile(1088,127,177,508,"123b42f6",23,"557671",2)
	text_at(1092,162,169,"已选家具",17,MINT)
	text_at(1092,200,169,plan.title(active),25,PAPER,true)
	var p=Vector2(1176,327)
	for i in 4:
		var q=p+plan.DIR[i]*56.
		_arrow(q.x,q.y,i)
	circle(p.x,p.y,19,"316663")
	circle(p.x,p.y,7,GOLD)
	button("reverse",1100,426,152,62,"左转 90°")
	button("rotate",1100,500,152,62,"右转 90°",true)
	var q=state.layout[active][2]
	text_at(1092,596,169,"正面"+["朝门口","朝左墙","朝里墙","朝右墙"][q],18,MINT,true)

func _bar():
	if palette!="":
		button("objects",24,702,154,73,"返回家具",true)
		var w=1069./plan.OPTIONS[palette].size()
		for i in plan.OPTIONS[palette].size():
			var k="color:"+str(i)
			var x=188+i*w
			var selected=state[palette]==i
			var locked=plan.requirement(palette,i)!=""
			zones[k]=Rect2(x,702,w-8,73)
			tile(x,702,w-8,73,GOLD if selected else ("41746d" if k in [hover,held] else "284f56"),19,"64908b")
			_swatch(x+29,739,palette,i)
			text_at(x+45,739,w-59,plan.OPTIONS[palette][i]+("  ·  未解锁" if locked else ""),20,INK if selected else PAPER,true)
	else:
		for i in plan.MOVABLE.size():
			var k=plan.MOVABLE[i]
			var x=640.-plan.MOVABLE.size()*96.+i*192.
			var id="pick:"+k
			var selected=active==k
			zones[id]=Rect2(x,702,169,73)
			tile(x,702,169,73,GOLD if selected else ("41746d" if id in [hover,held] else "284f56"),18,"86a69e")
			circle(x+26,738,7,TEAL if selected else "89c9b4")
			text_at(x+36,738,124,plan.title(k),22,INK if selected else PAPER,true)

func _project(p,h=.062):
	return room.cam.unproject_position(Vector3(p.x,h,p.y))

func _quad(r):
	return PackedVector2Array([_project(r.position),_project(Vector2(r.end.x,r.position.y)),_project(r.end),_project(Vector2(r.position.x,r.end.y))])

func _marker():
	var row=candidate if dragging else state.layout[active]
	var r=plan.footprint(active,row)
	var outline=_quad(r.grow(.066))
	var valid=problem==""
	var tint=Color(MINT if valid else ERROR)
	draw_colored_polygon(outline,Color(tint,.17 if valid else .34))
	var v=outline.duplicate()
	v.append(v[0])
	draw_polyline(v,Color(INK),6,true)
	draw_polyline(v,tint,3,true)
	for p in outline:
		circle(p.x,p.y,7,INK)
		circle(p.x,p.y,4.8,tint)
	var center=r.get_center()
	var heading=plan.DIR[row[2]]
	var half=absf(r.size.dot(heading))*.5
	var a=_project(center+heading*(half+.056))
	var b=_project(center+heading*(half+.369))
	var ortho=heading.orthogonal()*13.
	draw_colored_polygon(PackedVector2Array([a-ortho,a+ortho,b]),tint)
	if valid and active in plan.stops:
		var stop=plan.stops[active]
		var q=_project(stop)
		if dragging:
			var from_cell=Vector2i((room.entrance/plan.CELL).round())
			var to_cell=Vector2i((stop/plan.CELL).round())
			var route=plan.nav.get_point_path(from_cell,to_cell)
			for i in range(1,route.size()-1,2):
				var point=_project(route[i])
				circle(point.x,point.y,4.1,INK)
				circle(point.x,point.y,2.85,MINT)
		draw_arc(q,11.+sin(t*3.)*2.1,0,TAU,24,Color("0a554a"),5,true)
		draw_arc(q,11.+sin(t*3.)*2.1,0,TAU,24,tint,3,true)
	var door=_quad(plan.DOOR)
	draw_colored_polygon(door,Color("fbf2d22a"))
	draw_polyline(door,Color("fff8deab"),2,true)
	var z=_project(Vector2(0,2.89))
	tile(z.x-53,z.y-17,106,34,"13363dce",15)
	text_at(z.x-52,z.y,104,"入户通道",16,PAPER,true)

func _draw():
	if done:return
	zones.clear()
	if preview:
		tile(24,23,178,55,"173839df",17,"d8c89f")
		text_at(24,50,178,"布置预览",23,PAPER,true)
		button("light",1050,23,197,55,"熄灯预览" if room.lit else "亮灯预览")
		button("preview",398,704,231,68,"继续布置")
		button("save",651,704,231,68,"保存并退出",true)
	else:
		_marker()
		tile(20,18,306,69,"123b42f6",22,"ffce83",2)
		text_at(25,52,171,"卧室布置" if room.bedroom else "客厅布置",26,PAPER,true)
		text_at(194,52,119,"待保存" if state!=plan.initial else "已同步",18,GOLD)
		button("undo",347,21,119,61,"撤销",false,not undo.is_empty())
		button("redo",476,21,119,61,"重做",false,not redo.is_empty())
		button("reset",605,21,148,61,"恢复初始")
		button("preview",763,21,140,61,"预览")
		button("back",913,21,136,61,"退出")
		button("save",1059,21,199,61,"保存并退出",true)
		_style_tabs()
		_move_pad()
		_bar()
	if not preview or timer>0:
		var hint="拖动家具，或选中后点地面摆放   ·   圆圈是互动位置"
		if not room.game.get("mobile_ui"):hint="拖动或点地摆放   ·   方向键微调   ·   Q / R 旋转   ·   圆圈是互动位置"
		if palette!="":hint="轻点下方款式查看实景，点未解锁款式查看条件"
		elif active=="mini" and not plan.aquarium:hint="钓齐任一水域三种鱼，矮柜就会换上鱼缸"
		elif active=="plant":hint="点左边的陈列，挑选要摆在架子上的纪念品"
		if timer>0:hint=message
		if dragging:hint="松手放置" if problem=="" else problem+"，松手取消"
		var bad=problem!="" if dragging else timer>0 and warning
		tile(254,639,772,49,"81372de9" if bad else "0e343be6",18,"fdc899" if bad else "7dafa0")
		text_at(266,663,748,hint,20,PAPER,true)
	if modal:
		zones.clear()
		draw_rect(Rect2(0,0,1280,800),Color("061c28a8"))
		tile(319,252,642,288,PAPER,28,"e8be78",3)
		text_at(332,315,616,"离开布置前要保存吗？",29,INK,true)
		text_at(346,374,588,"放弃后，房间会恢复为进入布置前的样子。",20,TEAL)
		button("discard",350,431,183,72,"放弃修改")
		button("stay",548,431,183,72,"继续布置")
		button("save",746,431,183,72,"保存退出",true)
