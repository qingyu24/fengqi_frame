extends Control
## The five pencilled knots turn into moorings only after the two shoreline
## landmarks coincide. This view owns no story state or inventory.
signal finished(result:Dictionary)
var game
var review=false
const Art=preload("res://mooring_photo_art.gd")
const NEXT=Rect2(917,670,286,89)
const CLOSE=Rect2(1052,10,210,76)
const AGAIN=Rect2(705,670,189,89)
const ORIGIN=Vector2(160,103)
const MID=Vector2(480,254)
const START=Vector2(139,80)
const IDLE=-90
const MOUSE=-1
const MEMORIES=[
	"青帆号。哥在石阶边等着，给下夜班的人送饭。",
	"银鱼号。水尺旁边，总晒着一串小鱼。",
	"芦花号。阿婆说，开窗就有芦花钻进被窝。",
	"弦月号。甲板上的月牙，是小姑娘自己漆的。",
	"归雁号。走过木桥，一抬头就能看见那对木雁。"
]
const CREAM=Color("fff1cf")
const GOLD=Color("ffcf7c")
const TEAL=Color("143e3b")
var phase="front"
var _a=Art.new()
var _sound
var _paper
var _overlay
var _ui
var _textures=[]
var _time=0.
var _age=0.
var _face=0.
var _side=0.
var _offset=START
var _finger=IDLE
var _origin=Vector2.ZERO
var _last=Vector2.ZERO
var _saved=START
var _held=""
var _misses=0
var _route=0
var _day=1
var _first=""
var _marks=[-1.,-1.,-1.,-1.,-1.]
var _num=0
var _active=-1
var _read=-1
const PLAN=preload("res://creek_plan.gd")
const DRAW=Rect2(772,10,255,76)
var draft=[]
var planner
var _closed=false
var _key=false
var _hover=Vector2(-1,-1)
var _settle=Vector2.ZERO

func _ready():
	size=Vector2(1280,800)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var memo={}
	if is_instance_valid(game):
		if game.get("day")!=null:_day=int(game.day)
		if game.get("story") is Dictionary:
			var choices=game.story.get("choices",[])
			if choices is Array and choices.size()>11:_route=int(choices[11])
			if review:
				var tides=game.story.get("tides",{})
				if tides is Dictionary and tides.get("photo") is Dictionary:memo=tides.photo
	if review:
		_num=5
		_marks.fill(1.)
		draft=memo.get("channel",[])
		_first=str(memo.get("first",""))
		_route=int(memo.get("route",_route))
		_offset=Vector2.ZERO
		_face=1.
		phase="done"
		_age=1.
	_sound=preload("res://hearth_sound.gd").new()
	add_child(_sound)
	_sound.setup(game)
	for i in 3:_textures.append(_print(i))
	_wash(Art.TABLE)
	_layer(_a.tablescape)
	_layer(_desk)
	_paper=_layer(_draw_paper)
	_paper.material=Art.mat(Art.WEAR)
	_overlay=_layer(_draw_overlay)
	_wash(Art.LIGHTING)
	_ui=_layer(_draw_ui)

func _layer(callback:Callable):
	var part=Control.new()
	part.size=size
	part.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(part)
	part.draw.connect(callback.bind(part))
	return part

func _wash(shader):
	var part=ColorRect.new()
	part.size=size
	part.mouse_filter=Control.MOUSE_FILTER_IGNORE
	part.material=Art.mat(shader)
	add_child(part)

# Render the illustrations once. Dragging the paper should not redraw its
# several thousand individual strokes each frame on a phone.
func _print(id):
	var v=SubViewport.new()
	v.size=Vector2i(960,508)
	v.gui_disable_input=true
	v.disable_3d=true
	v.transparent_bg=true
	v.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(v)
	var canvas=Control.new()
	canvas.size=Vector2(v.size)
	v.add_child(canvas)
	canvas.draw.connect(_a.paint.bind(canvas,id))
	return v.get_texture()

func grip()->Vector2:
	return socket()+_offset

func socket()->Vector2:
	return ORIGIN+Art.PINS[0]

func knot(i:int)->Vector2:
	return ORIGIN+Art.KNOTS[i]

func _stage(next):
	phase=next
	_age=0.
	_paper.queue_redraw()
	_overlay.queue_redraw()
	_ui.queue_redraw()

func _flip(side):
	_side=side
	_stage("turn")
	_sound.cue("paper")

func _finish(success):
	if _closed:return
	_closed=true
	_sound.silence()
	_cancel()
	var result={}
	if success and not review and _num==5:
		result={"day":_day,"route":_route,"first":_first,"homes":5,"misses":_misses}
		if PLAN.bank(draft)!="":result.channel=draft.duplicate()
	finished.emit(result)

func _map():
	if is_instance_valid(planner):return
	_cancel()
	set_process_input(false)
	planner=PLAN.new()
	add_child(planner)
	planner.setup(game,draft,review)
	planner.returned.connect(_submitted,CONNECT_ONE_SHOT)

func _submitted(path):
	planner=null
	set_process_input(true)
	if not review and PLAN.bank(path)!="":
		draft=path
		_finish(true)
	else:_ui.queue_redraw()

func _act():
	match phase:
		"front":_flip(1.)
		"back":
			_sound.cue("paper")
			if _num==5:_stage("done")
			else:_stage("spread")
		"align":
			if _offset.length()<38.:_snap()
			else:
				_offset=START
				_sound.cue("paper")
		"done":_finish(true)

func _again():
	if phase=="done":
		_read=-1
		_face=0.
		_sound.cue("paper")
		_stage("front")
	elif phase=="back":_flip(0.)

func _snap():
	_settle=_offset
	_stage("snap")
	_sound.cue("bell")

func _mark(i):
	if _marks[i]>=0.:return
	_active=i
	_marks[i]=0.
	_num+=1
	if _num==1:_first=Art.NAMES[i]+"号"
	if _num==5:
		_sound.cue("done")
		_stage("done")
	else:_sound.cue("paper")

# Test the entire stroke, including a fast swipe that skipped render frames.
func _trace(a:Vector2,b:Vector2):
	for j in 5:
		var i=j if a.x<=b.x else 4-j
		if _marks[i]>=0.:continue
		var p=knot(i)
		var q=Geometry2D.get_closest_point_to_segment(p,a,b) if a!=b else a
		if q.distance_to(p)<=61.:_mark(i)

func _cancel():
	if _held=="slide":_offset=_saved
	if _held=="face":_face=0.
	_held=""
	_finger=IDLE
	_hover=Vector2(-1,-1)
	if is_instance_valid(_paper):
		_paper.queue_redraw()
		_ui.queue_redraw()

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_cancel()
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready() and not is_instance_valid(planner):_finish(false)

func _down(id,p):
	if _finger!=IDLE:return
	_finger=id
	_origin=p
	_last=p
	_saved=_offset
	if phase=="done" and DRAW.has_point(p):_held="map"
	elif CLOSE.has_point(p):_held="exit"
	elif phase in ["done","back"] and AGAIN.has_point(p):_held="again"
	elif phase in ["front","back","align","done"] and NEXT.has_point(p):_held="next"
	elif phase=="done":
		for i in 5:
			if _boat_hit(p,i):
				_held="boat"
				_active=i
	elif phase=="front" and Rect2(ORIGIN,2*MID).has_point(p):_held="face"
	elif phase=="align" and Rect2(ORIGIN+_offset+Vector2(4,36),Vector2(952,289)).has_point(p):
		_held="slide"
		_sound.cue("paper")
	elif phase=="trace" and Rect2(240,236,800,212).has_point(p):
		_held="trace"
		_trace(p,p)

func _boat_hit(p,i):
	var boat=Rect2(knot(i)-Vector2(74,80),Vector2(148,149))
	var nameplate=Rect2(knot(i).x-74,450,148,71)
	return boat.has_point(p) or nameplate.has_point(p)

func _inspect(i):
	_read=-1 if _read==i else i
	_overlay.queue_redraw()
	_sound.cue("paper")

func _move(id,p):
	if _finger!=id:return
	var d=p-_origin
	match _held:
		"face":
			_face=clampf((absf(d.x)+.17*absf(d.y))/746.,0.,1.)
			_paper.queue_redraw()
		"slide":_offset=(_saved+d).clamp(Vector2(-164,-91),Vector2(164,124))
		"trace":
			if phase=="trace":_trace(_last,p)
	_last=p

func _up(id,p):
	if id!=_finger:return
	_move(id,p)
	var action=_held
	_held=""
	_finger=IDLE
	match action:
		"map":
			if DRAW.has_point(p):_map()
		"exit":
			if CLOSE.has_point(p):_finish(false)
		"next":
			if NEXT.has_point(p):_act()
		"again":
			if AGAIN.has_point(p):_again()
		"boat":
			if _boat_hit(p,_active):_inspect(_active)
		"face":_flip(1. if _face>.15 or p.distance_to(_origin)<10. else 0.)
		"slide":
			if _offset.length()<=38.:_snap()
			elif p.distance_to(_origin)>5.:_misses+=1

func _keys(k):
	if k==KEY_ESCAPE:
		if _finger==IDLE:_finish(false)
		else:_cancel()
		return
	if _finger!=IDLE:return
	var go=k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_E]
	if phase=="align":
		var index=[KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN].find(k)
		if index>=0:
			_offset=(_offset+[Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN][index]*20.).clamp(Vector2(-164,-91),Vector2(164,124))
			if _offset.length()<19.:_snap()
		elif go and _offset.length()<38.:_snap()
		elif k==KEY_R:_act()
	elif phase=="trace":
		if k>=KEY_1 and k<=KEY_5:_mark(k-KEY_1)
		elif go:
			for i in 5:
				if _marks[i]<0.:
					_mark(i)
					break
	elif phase=="done" and k==KEY_M:_map()
	elif phase=="done" and k>=KEY_1 and k<=KEY_5:_inspect(k-KEY_1)
	elif go:_act()
	elif k==KEY_R:_again()

func _input(e):
	if _closed or not is_visible_in_tree():return
	if e is InputEventKey or e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag:
		_ui.queue_redraw()
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if e.pressed and (not e.echo or (phase=="align" and e.keycode in [KEY_LEFT,KEY_UP,KEY_DOWN,KEY_RIGHT])):
			_key=true
			_keys(e.keycode)
	elif e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
		if e.device==InputEvent.DEVICE_ID_EMULATION:return
		var id=MOUSE if e is InputEventMouse else e.index
		var p=get_global_transform_with_canvas().affine_inverse()*e.position
		if e is InputEventMouseMotion:
			_hover=p
			_move(id,p)
		elif e is InputEventScreenTouch and e.canceled:
			if id==_finger:_cancel()
		elif e is InputEventScreenDrag:_move(id,p)
		elif e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT):
			_key=false
			if e.pressed:_down(id,p)
			else:_up(id,p)

func _process(dt):
	if _closed:return
	dt=minf(dt,.10)
	_time+=dt
	_age+=dt
	_sound.step(dt,{})
	match phase:
		"turn":
			_face=move_toward(_face,_side,dt*3.25)
			_paper.queue_redraw()
			if _face==_side:_stage("front" if _side==0. else "back")
		"spread":
			_paper.queue_redraw()
			if _age>=.31:_stage("align")
		"snap":
			_offset=_settle.lerp(Vector2.ZERO,smoothstep(0.,.19,_age))
			if _age>=.19:_stage("trace")
	# At rest the GPU reuses the existing draw lists. Do not rebuild
	# all five boat illustrations while a reader lingers on the map.
	var moving=phase in ["align","snap","trace"]
	if phase in ["trace","done"]:
		for i in 5:
			if _marks[i]>=0. and _marks[i]<1.:
				_marks[i]=minf(1.,_marks[i]+dt*3.25)
				moving=true
	if moving:_overlay.queue_redraw()

func _desk(canvas):
	_a.c=canvas
	canvas.draw_set_transform(ORIGIN+MID,-.035)
	for j in range(7,0,-1):_a.box(-483+j,-255+j,974+j,518+j,"1a0d0b16",12)
	_a.box(-489,-260,977,523,"27473d",7)
	_a.box(-484,-257,968,515,"c09b63",4)
	_a.box(-481,-254,962,509,"f4daaf")
	_a.c=null

func _draw_paper(canvas):
	var flip=sin(PI*_face)
	var stretch=maxf(.014,absf(cos(PI*_face)))
	var z=.07*flip
	var pos=ORIGIN+MID-Vector2(45,16)*flip
	canvas.draw_set_transform(pos,-.017*(1.-_face)-flip*.053,Vector2(stretch,1.+z))
	if phase=="spread":
		var t=smoothstep(0.,.29,_age)
		canvas.draw_texture(_textures[2],-MID)
		canvas.draw_texture(_textures[1],-MID+START*t,Color(1,1,1,1.-t))
	else:
		var i=(0 if _face<.5 else 1) if phase in ["front","turn","back"] else 2
		canvas.draw_texture(_textures[i],-MID,Color.WHITE.darkened(flip*.26))

func _draw_overlay(canvas):
	_a.c=canvas
	if phase in ["align","snap","trace","done"]:
		if phase in ["align","snap"]:
			canvas.draw_set_transform(ORIGIN+_offset)
			_a.box(20,62,930,258,"281e1942",8)
			_a.box(16,54,928,257,"f6f3d77d",4)
			canvas.draw_rect(Rect2(16,54,928,257),Color("ffefc9e3"),false,2.)
			_a.label(480,99,"合照背面的描图",23,Art.CLAY,true,true)
			for p in Art.PINS:
				canvas.draw_set_transform(ORIGIN+_offset+p)
				_a.target(true)
				_a.arc(0,0,39+4*sin(_time*3.2),0,TAU,Color("bd4c2a",.46),2.5)
			canvas.draw_set_transform(ORIGIN+_offset+Art.PINS[0])
			_a.label(0,53,"灯塔",21,Art.CLAY,true,true)
			canvas.draw_set_transform(ORIGIN+_offset+Art.PINS[1])
			_a.label(0,53,"风车",21,Art.CLAY,true,true)
		canvas.draw_set_transform(ORIGIN+_offset)
		_a.rope()
		for i in 5:
			var p=knot(i)+_offset
			var marked=_marks[i]>=0.
			var t=smoothstep(0.,1.,_marks[i])
			if marked:
				canvas.draw_set_transform(p+Vector2(0,(1.-t)*17.),0.,Vector2.ONE*(.01+.98*t))
				_a.cabin(i)
				_a.insignia(i)
				if t>.5:
					canvas.draw_set_transform(Vector2(p.x,488+(1.-t)*24))
					_a.box(-58,-22,116,44,Art.CLAY if _read==i else TEAL,8)
					_a.label(0,0,Art.NAMES[i]+"号",23,CREAM,true,true)
			if phase=="trace" and not marked:
				var wave=.5+.5*sin(_time*3.8-i*.62)
				canvas.draw_set_transform(p)
				_a.dot(0,0,36,GOLD*.84)
				_a.arc(0,0,38+wave*11,0,TAU,Color(Art.CLAY,1.-wave),3.)
				if _key:_a.label(0,-72,str(i+1),26,TEAL,true,true)
			canvas.draw_set_transform(p)
			_a.bight(marked)
		if phase=="done":
			canvas.draw_set_transform(ORIGIN+Vector2(480,333),-.06)
			_a.line(-41,8,42,-8,Art.CLAY,4.)
			canvas.draw_set_transform(ORIGIN+Vector2(548,430),-.055)
			_a.label(0,0,"更正  ·  五户住家船",26,"a43d26",true,true)
			_a.line(-134,22,137,21,"b24b2c",2.4)
	_a.c=null

func _button(rect,title,action,primary=false):
	var down=_held==action
	var p=rect.position+Vector2(0,4 if down else 0)
	var center=p+.5*rect.size
	var hot=rect.has_point(_hover)
	var bg=(Color("ffdf9e") if hot else GOLD) if primary else (Color("387062") if hot else Color("24554c"))
	_a.box(p.x,p.y+4,rect.size.x,rect.size.y,"0b241f",19)
	_a.box(p.x,p.y,rect.size.x,rect.size.y,bg,19)
	_a.label(center.x,center.y,title,28 if primary else 25,TEAL if primary else CREAM,true,true)

func _draw_ui(canvas):
	_a.c=canvas
	_a.box(0,0,1280,96,"161e1bec")
	_a.box(0,649,1280,151,"102e29fa")
	_a.box(0,646,1280,3,"c0874c")
	_a.label(55,47,"丰收照的背面",33,CREAM,false,true)
	_a.line(289,30,289,65,"be935f",2.)
	var h="下湾旧照"
	var who="麦芽"
	var msg="哥非说南瓜比我重，拍完就抱去过秤了。"
	var tip="向左滑动照片，看看背面。"
	var next="翻到背面"
	match phase:
		"back","spread":
			h="相纸背面"
			msg="看，哥还把晾衣绳上的结，一个个描了下来。"
			tip="把这条绳描下来，铺到下湾地契图上。"
			next="铺开描图" if _num<5 else "再看叠图"
		"align","snap":
			h="下湾地契图    /    描图"
			who="描图"
			msg="拖动薄纸，把两个红圈对准灯塔和风车下的墨圈。"
			tip="方向键移动，靠近后按空格。" if _key else "按住薄纸移动，两个圈重合时松手。"
			if _misses>0 and not _key and _offset.length()>38.:
				tip="往%s%s移一点，两个圈会一起对上。" % [("左" if _offset.x>0 else "右") if absf(_offset.x)>21. else "",("上" if _offset.y>0 else "下") if absf(_offset.y)>21. else ""]
			if _offset.length()<=38.:tip="对上了。松手，看看这条绳底下是什么。" if not _key else "按空格固定描图。"
			next="重新铺纸" if _offset.length()>38. else "固定描图"
		"trace":
			h="沿绳摸查    /    已认出 %d 处" % _num
			msg="这几个结，怎么都落在图上那条废路里？"
			if _active>=0:
				msg=MEMORIES[_active]
			tip="按 1 到 5，或用空格逐一查看。" if _key else "点一下绳结，或沿着绳子慢慢划过去。"
		"done":
			h="下湾旧泊位    /    "+("按 1 到 5 听旧事" if _key else "点船名听旧事")
			msg="五户人家，连个门牌都没有。"
			tip="信被退回，救济册上也没给他们留一行。"
			if _route==1:msg="和泊位图一样。五户人家，一个门牌都没有。"
			elif _first!="":msg="船记里的%s，原来也没分到门牌。" % _first
			if _read>=0:
				msg=MEMORIES[_read]
				tip="再按一次数字键，合上这段旧事。" if _key else "再点一次船名，合上这段旧事。"
			next="合上手账" if review else "请程汐代画"
			h="下湾旧泊位   /   点船名听旧事"
			if not review and _read<0:tip="自己画渠能改变潮池收成，也可以请程汐画。"
			_button(DRAW,("看引水图" if draft else "试画新渠") if review else "亲手改渠   M","map",true)
	_a.label(318,48,h,24,GOLD,false)
	_button(CLOSE,"先放下" if not review else "合上手账","exit")
	_a.box(46,673,87,40,"80432b",9)
	_a.label(89,693,who,23,CREAM,true,true)
	var px=25 if phase in ["back","done"] else 27
	var available=532 if phase in ["back","done"] else 735
	while px>20 and Art.FONT.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>available:px-=1
	_a.label(153,694,msg,px,CREAM,false,true)
	_a.label(50,749,tip,24,GOLD,false)
	if phase=="trace":
		for i in 5:
			var x=976+i*47
			_a.arc(x,714,15,0,TAU,GOLD,2.)
			if _marks[i]>=0.:_a.dot(x,714,10,GOLD)
	elif phase in ["front","back","align","done"]:
		_button(NEXT,next,"next",true)
		if phase in ["back","done"]:_button(AGAIN,"再看合照" if phase=="done" else "翻回正面","again")
	_a.c=null
