extends Control
# Five boat insignia, split across a ration ticket and the dock log.
signal finished(result:Dictionary)
var game
var review=false
const Pen=preload("res://boat_stub_art.gd")
const GOLD=Color("f3c36e")
const GREEN=Color("113e3a")
const IDLE=-90
const MOUSE=-1
const BACK=Rect2(1050,10,206,85)
const BUTTON=Rect2(939,670,289,93)
const UNDO=Rect2(729,671,191,92)
const HOME=Vector2(640,491)
const DX=110.4
const YS=[254.,346.,438.]
var phase="front"
var _a=Pen.new()
var _sound
var _recto
var _verso
var _board
var _sheet
var _ui
var _clock=0.
var _age=0.
var _finger=IDLE
var _pressed=""
var _start=Vector2.ZERO
var _last=Vector2.ZERO
var _saved=HOME
var _target=HOME
var _pin=HOME
var _turn=0.
var _spread=0.
var _pose=Vector2.ZERO
var _sx=1.
var _angle=0.
var _ease=0.
var _flip_end=0.
var _flap=.54
var _at=Vector2i(-1,-1)
var _correct=Vector2i(1,1)
var _rows=[]
var lit_row=false
var _mistakes=0
var _hint=""
var _inactive=0.
var _finished=false
var _reread=false
var _first=""
var _held_mark=0
var _shade:ColorRect
var _keys=false

func _ready():
	size=Vector2(1280,800)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var days=1
	if is_instance_valid(game) and game.get("day")!=null:days=int(game.day)
	var memo={}
	if review and is_instance_valid(game) and game.get("story") is Dictionary:
		var f=game.story.get("ferry")
		if f is Dictionary and f.get("stub") is Dictionary:memo=f.stub
	var slot=clampi(int(memo.get("slot",posmod(days*2+1,3))),0,2)
	var page=clampi(int(memo.get("page",posmod(int(days/3)+2,3))),0,2)
	_correct=Vector2i(slot,page)
	_rows=[[1,4,0,1,2,4,3],[3,0,2,1,3,4,0],[0,1,2,4,3,1,0]]
	for i in 5:_rows[page][i+slot]=i
	_sound=preload("res://hearth_sound.gd").new()
	add_child(_sound)
	_sound.setup(game)
	_recto=_paper(true)
	_verso=_paper(false)
	var surface=ColorRect.new()
	surface.size=size
	surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
	surface.material=Pen.mat(Pen.TABLE)
	add_child(surface)
	_layer(_a.tablescape)
	_board=_layer(_draw_board)
	_shade=ColorRect.new()
	_shade.size=size
	_shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_shade.material=Pen.mat(Pen.LIGHTING)
	add_child(_shade)
	_sheet=_layer(_draw_sheet)
	_sheet.material=Pen.mat(Pen.PAPER)
	_ui=_layer(_draw_ui)
	if review:
		_first=str(memo.get("first",""))
		_turn=1.
		_spread=1.
		_pin=_place(_correct)
		_target=_pin
		_at=_correct
		phase="done"
		_age=1.8
		_ease=1.
	_pose_now()

func _layer(callback:Callable):
	var part=Control.new()
	part.size=size
	part.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(part)
	part.draw.connect(callback.bind(part))
	return part

# The front and back are each typeset just once, even during a drag.
func _paper(front:bool):
	var view=SubViewport.new()
	view.size=Vector2i(1000,400)
	view.gui_disable_input=true
	view.transparent_bg=true
	view.disable_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(view)
	var art=Control.new()
	art.size=Vector2(1000,400)
	view.add_child(art)
	art.draw.connect(_a.paint_face.bind(art,front))
	return view.get_texture()

func _place(index:Vector2i):
	return Vector2(640+DX*(index.x-1),YS[index.y])

func grip()->Vector2:
	return _pin+Vector2(0,60)
func destination()->Vector2:
	return _place(_correct)+Vector2(0,60)

func _stage(p:String):
	phase=p
	_age=0.
	_inactive=0.

func _finish(ok):
	if _finished:return
	_finished=true
	_sound.silence()
	set_process(false)
	set_process_input(false)
	_cancel()
	var result={}
	if ok and not review:
		result={"quality":maxi(1,3-_mistakes),"first":_first,"page":_correct.y,"slot":_correct.x}
	finished.emit(result)

func _flip(open:bool):
	_flip_end=1. if open else 0.
	_sound.cue("paper")
	_stage("turn")

func _nearest(p:Vector2,allow_margin=true)->Vector2i:
	if allow_margin and (p.y<192 or p.y>481 or p.x<400 or p.x>880):return Vector2i(-1,-1)
	return Vector2i(clampi(roundi((p.x-640.)/DX)+1,0,2),clampi(roundi((p.y-YS[0])/92.),0,2))

func _snap(at:Vector2i):
	_at=at
	_target=HOME if _at.x<0 else _place(_at)
	if _at.x<0:
		_hint=""
		return
	_sound.cue("paper")
	# The finger's own insignia is the one Jiang Du mentions first.
	var missed=[]
	if _first=="" and _rows[_at.y][_at.x+_held_mark]==_held_mark:
		_first=Pen.NAMES[_held_mark]+"号"
	for i in 5:
		if _rows[_at.y][_at.x+i]!=i:missed.append(i)
		elif _first=="":_first=Pen.NAMES[i]+"号"
	if missed.is_empty():
		_stage("settle")
		_hint=""
	else:
		_mistakes+=1
		if _mistakes>=2:lit_row=true
		var k=missed.front()
		_hint="第%d枚不合。上面是%s，票上是%s。"%[k+1,Pen.NAMES[_rows[_at.y][_at.x+k]],Pen.NAMES[k]]

func _cancel():
	if _pressed=="ticket" and not _finished:
		if phase=="front" and _turn>0.:
			_flip_end=0.
			_stage("turn")
		if phase=="align":_target=_saved
	_finger=IDLE
	_pressed=""

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		_cancel()

func _down(id,p):
	if _finger!=IDLE:return
	_finger=id
	_start=p
	_last=p
	_saved=_target
	_inactive=0.
	if BACK.has_point(p):_pressed="exit"
	elif phase in ["front","align","done"] and BUTTON.has_point(p):_pressed="action"
	elif phase=="done" and UNDO.has_point(p):_pressed="again"
	elif phase=="front" and Rect2(115,138,1050,475).has_point(p):_pressed="ticket"
	elif phase=="align":
		if Rect2(_pin-Vector2(313,10),Vector2(626,157)).has_point(p):
			_held_mark=clampi(roundi((p.x-_pin.x)/DX)+2,0,4)
			_pressed="ticket"
			_hint=""
		elif Rect2(222,175,842,305).has_point(p):
			var slot=_nearest(p+Vector2(0,28),false)
			_held_mark=clampi(roundi((p.x-_place(slot).x)/DX)+2,0,4)
			_pressed="row"

func _move(id,p):
	if id!=_finger:return
	_last=p
	if _pressed!="ticket":return
	var d=p-_start
	if phase=="front":_turn=clampf((absf(d.x)+absf(d.y)*.21)/615.,0.,1.)
	elif phase=="align":
		_target=(_saved+d).clamp(Vector2(403,185),Vector2(877,512))
		_pin=_target

func _up(id,p):
	if id!=_finger:return
	_move(id,p)
	var intent=_pressed
	_pressed=""
	_finger=IDLE
	if intent=="exit" and BACK.has_point(p):
		_finish(false)
	elif intent=="action" and BUTTON.has_point(p):_act()
	elif intent=="again" and UNDO.has_point(p):_again()
	elif intent=="ticket":
		if phase=="front":_flip(_turn>=.21 or p.distance_to(_start)<10.)
		elif phase=="align":_snap(_nearest(_target))
	elif intent=="row" and p.distance_to(_start)<20.:
		_snap(_nearest(p+Vector2(0,28),false))

func _again():
	_reread=true
	_stage("revisit")
	_sound.cue("paper")

func _act():
	match phase:
		"front":_flip(true)
		"align":
			if _keys and _at.x>=0:_snap(_at)
			else:
				_snap(Vector2i(-1,-1))
				lit_row=true
				_hint="看金线那一排，青帆要对在第一枚。"
		"done":_finish(true)

func _key(k):
	if k==KEY_ESCAPE:
		_finish(false)
		return
	if _finger!=IDLE:return
	_keys=true
	_inactive=0.
	if k in [KEY_SPACE,KEY_E,KEY_ENTER,KEY_KP_ENTER]:
		_act()
	elif phase=="done" and k in [KEY_R,KEY_TAB]:_again()
	elif phase=="align":
		_held_mark=0
		var move=Vector2i.ZERO
		if k in [KEY_UP,KEY_W]:move.y=-1
		if k in [KEY_DOWN,KEY_S]:move.y=1
		if k in [KEY_LEFT,KEY_A]:move.x=-1
		if k in [KEY_RIGHT,KEY_D]:move.x=1
		if move==Vector2i.ZERO:return
		_at=Vector2i(1,2) if _at.x<0 else (_at+move).clamp(Vector2i.ZERO,Vector2i(2,2))
		_target=_place(_at)
		_sound.cue("paper")
		_hint=""

func _input(e):
	if _finished or not is_visible_in_tree():return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if e.pressed and not e.echo:_key(e.keycode)
	elif e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
		if e.device==InputEvent.DEVICE_ID_EMULATION:return
		var p=get_global_transform_with_canvas().affine_inverse()*e.position
		var id=MOUSE if e is InputEventMouse else e.index
		if e is InputEventScreenTouch and e.canceled:
			if id==_finger:_cancel()
		elif e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT):
			if e.pressed:
				_keys=false
				_down(id,p)
			else:_up(id,p)
		elif (e is InputEventScreenDrag or e is InputEventMouseMotion) and id==_finger:_move(id,p)

func _process(dt):
	if _finished:return
	dt=minf(dt,.10)
	_sound.step(dt,{})
	_clock+=dt
	_age+=dt
	_inactive+=dt
	if phase=="turn":
		_turn=move_toward(_turn,_flip_end,dt*2.14)
		if _turn==_flip_end:
			if _turn==0.:_stage("front")
			else:_stage("open")
	elif phase=="open":
		if _age>.2:
			_spread=smoothstep(.2,.78,_age)
			if _spread>=1.:
				if _reread:
					_reread=false
					_stage("settle")
				else:_stage("align")
	elif phase=="revisit":
		_ease=1.-smoothstep(.0,.33,_age)
		_spread=1.-smoothstep(.16,.59,_age)
		if _age>.46:
			_turn=1.-smoothstep(.46,.96,_age)
			if _turn<=0.:_stage("front")
	elif phase in ["align","settle","done"]:
		_pin=_pin.lerp(_target,1.-exp(-25.*dt))
		if phase=="settle":
			_ease=smoothstep(.14,.74,_age)
			if _ease>=1.:
				_stage("done")
				_sound.cue("done")
		elif phase=="done":_ease=1.
	_pose_now()
	_board.queue_redraw()
	_sheet.queue_redraw()
	_ui.queue_redraw()

func _pose_now():
	_shade.modulate.a=_spread
	_shade.visible=_spread>.001
	_sx=lerpf(1.,.60,_spread)+_ease*.30
	_angle=(-.032+.004*sin(_clock*1.7))*(1.-_spread)
	_flap=.54 if _turn>.5 else 1.
	_flap=lerpf(_flap,1.,smoothstep(.12,.94,_ease))
	_pose=Vector2(640,162.+(1.-_flap)*172.).lerp(_pin,_spread).lerp(Vector2(640,259),_ease)

func _project(u:float,v:float)->Vector2:
	var p=PI*_turn
	var h=u-.5
	var z=h*430.*sin(p)
	var curl=sin(PI*u)*sin(p)
	var x=1000.*h*cos(p)-98.*curl
	var y=(v-.5)*400.*(1.+z/1200.)+200.-(53.+u*57.)*sin(p)+9.*curl
	return Vector2(x*_sx,y*_sx).rotated(_angle)+_pose

func _draw_sheet(c):
	var reverse=_turn>.5
	var tex=_verso if reverse else _recto
	var n=42 if _turn>0. and _turn<1. else 1
	var light=sin(PI*_turn)
	# A strip of paper bows in flight; UVs reverse at the turn of the edge.
	for col in n:
		var a=float(col)/n
		var b=float(col+1)/n
		var hull=PackedVector2Array([_project(a,0.),_project(b,0.),_project(b,_flap),_project(a,_flap)])
		var l=1.-a if reverse else a
		var r=1.-b if reverse else b
		var uv=PackedVector2Array([Vector2(l,0.),Vector2(r,0.),Vector2(r,_flap),Vector2(l,_flap)])
		var lum=1.-(.13+.18*sin(a*TAU))*light
		c.draw_primitive(hull,PackedColorArray([Color(lum,lum,lum)]),uv,tex)

func _draw_board(c):
	var p=Vector2(49,152)
	for i in range(11,0,-1):
		c.draw_circle(p,18+i*(8.+1.4*sin(_clock*2.3)),Color("ffee850e"))
	if _spread>.001:
		_a.ledger(c,_spread)
		_a.c=c
		for j in 3:
			var alpha=_spread*(1.-smoothstep(.0,.45,_ease))
			if alpha<.001:break
			var y=YS[j]
			if lit_row and j==_correct.y:
				c.draw_rect(Rect2(261,y-76,767,78),Color("ffba32",alpha*.23))
				_a.line(263,y-2,1025,y-2,Color("e59f28",alpha),5.)
			_a.label(242,y-25,["甲","乙","丙"][j],21,Color(Pen.UMBER,alpha))
			_a.line(228,y,1053,y,Color("946536",alpha*.64),2.)
			for i in 7:
				var pos=Vector2(640+(i-3)*DX,y)
				c.draw_set_transform(pos)
				_a.seal(_rows[j][i],.60,true,Color(Pen.INK,alpha))
				c.draw_set_transform(Vector2.ZERO)
		if _ease>.001:
			for i in 5:
				var q=Vector2(_sx*(i-2)*184.,0.)+_pose
				c.draw_set_transform(q)
				_a.seal(i,_sx,true,Color(Pen.CLAY,smoothstep(.0,.35,_ease)))
			c.draw_set_transform(Vector2.ZERO)
		_a.c=null
	# Soft contact shadow follows the raised right edge.
	var lift=sin(PI*_turn)
	var hull=PackedVector2Array([_project(0,0),_project(1,0),_project(1,_flap),_project(0,_flap)])
	if absf(_turn-.5)>.08:
		for i in range(6,0,-1):
			var points=hull.duplicate()
			for j in 4:
				var shift=(points[j]-_pose-Vector2(0,98))
				shift.y*=3.
				points[j]+=Vector2(2.+lift*29.,5.+42*lift)+shift.normalized()*(i*2.+3.*i*lift)
			c.draw_colored_polygon(points,Color("291707",.077*(1.-lift)))
		# Compressed paper edge shows between the face and the shadow.
		c.draw_line(hull[2]+Vector2.DOWN*2.,hull[3]+Vector2.DOWN*2.,"ad7437",4.,true)

func _glow(c):
	if phase=="front":
		var x=1045.-83.*smoothstep(.24,.75,fmod(_clock,2.3)/2.3)
		if _finger==IDLE:
			var t=sin(PI*fmod(_clock,2.3)/2.3)
			c.draw_circle(Vector2(x,480.),35.,Color("fff9da",.18*t))
			c.draw_arc(Vector2(x,480.),32.,0.,TAU,30,Color("fffdea",t*.79),2.2,true)
			c.draw_circle(Vector2(x,480.),10.,Color("fffef8",t*.92))
		return
	if phase=="align":
		var near=_nearest(_pin)
		if near.x>=0 and _pin.distance_to(_place(near))<37.:
			for i in 5:
				var q=Vector2((i-2)*DX,0)+_place(near)
				var match_icon=_rows[near.y][i+near.x]==i
				if match_icon:
					c.draw_arc(q,49.,0.,TAU,44,Color("e6aa35"),4.,true)
					c.draw_arc(q,53.,0.,TAU,44,Color("fffad5"),2.,true)
					c.draw_circle(q+Vector2(42,-33),11.,GREEN)
					_a.line(q.x+37,q.y-33,q.x+41,q.y-29,GOLD,2.5)
					_a.line(q.x+41,q.y-29,q.x+48,q.y-38,GOLD,2.5)
		elif _inactive>6.5 and _finger==IDLE:
			var t=cos(_inactive*4.)
			for y in 3:
				for x in 3:
					if _rows[y][x]==0:
						c.draw_arc(Vector2(640+(x-3)*DX,YS[y]),51.,PI,TAU,32,Color("b36830",.55+.32*t),4.,true)
	if phase=="done":
		for i in 5:
			var stage=(_age-.078*i)
			if stage<0. or stage>.65:continue
			var pos=_pose+Vector2((i-2)*184.,0)*_sx
			c.draw_circle(pos,74.,Color("fffcc4",.31*(1.-stage/.65)))
			c.draw_arc(pos,74+stage*57.,0.,TAU,40,Color("fffad5",1.-stage/.65),3.,true)

func _draw_ui(c):
	_a.c=c
	_glow(c)
	for i in 31:
		_a.box(0,i*4,1280,4,Color("082c2a",.97*(1.-smoothstep(34.,124.,i*4.))))
		_a.box(0,615+i*4,1280,4,Color("0a2a28",.98*smoothstep(.0,.35,float(i)/31.)))
	_a.box(0,738,1280,62,"0a2a28fa")
	for j in 3:
		for i in [-1,0,1]:
			_a.arc(67+i*18,44+j*7,10.,.41,2.76,GOLD,2.)
	_a.label(114,49,"浮灯渡口" if not review else "手账",30,Pen.IVORY,false,true)
	_a.label(282 if not review else 207,51,"/　五个饭团",23,GOLD,false)
	var over=_pressed=="exit" and BACK.has_point(_last)
	_a.box(1061,20,188,66,"2d6860" if over else "154740",31)
	_a.line(1095,45,1112,62,Pen.IVORY,2.4)
	_a.line(1112,45,1095,62,Pen.IVORY,2.4)
	_a.label(1176,53,"先放下" if not review else "合上",24,Pen.IVORY)
	var speaker="江渡　·　十二年前的票根"
	var msg="汛夜，十八点十二分。这是我爸开的末班船。"
	var action="拖票角翻面"
	if _inactive>5. and phase=="front" and not DisplayServer.is_touchscreen_available():action="翻面　E"
	if phase in ["align","settle"] or (phase=="open" and _spread>.25):
		speaker="票背　·　拖到送餐簿上，拼合五枚船印" if not _keys else "方向键移动船票，按 E 合印"
		msg="找一排相同的船记，票边贴着横线放。"
		if _hint!="":msg=_hint
		elif _inactive>6.5:msg="左起第一枚是青帆，第二枚是银鱼。"
		action="提示" if _at.x<0 else ("合印" if _keys else "移回桌边")
		if _pressed=="ticket":
			var near=_nearest(_pin)
			speaker="你捏住了「"+Pen.NAMES[_held_mark]+"」的半枚印"
			action="对准横线"
			if near.x>=0 and _pin.distance_to(_place(near))<37.:
				var tally=0
				for i in 5:
					if _rows[near.y][near.x+i]==i:tally+=1
				if tally==5:
					msg="五个船记都对上了。松手，看看下面的字。"
					action="松开合印"
				else:
					action="吻合　%d / 5"%tally
					msg="再挪一挪。上半枚印和下半枚要一样。"
		elif phase=="settle":
			action="合印"
			msg="五个印都合上了。纸边还有一行小字。"
	elif phase=="done":
		speaker="下湾　·　十八时十二分离岸"
		if _first!="":speaker+="　 /　 你先认出了「"+_first+"」"
		msg="一只饭团一户人家。五户果工，都住在船上。"
		if not review and is_instance_valid(game) and game.get("story") is Dictionary and game.story.get("choices",[]).size()>6:
			msg="票上写着十八点十二。那时井水还是淡的。" if game.story.choices[6]==0 else "票头的小船，和程汐那只碗底的一样。"
		action="返回手账" if review else "收好船票"
		_a.box(732,674,185,80,"715e42" if _pressed=="again" else "275449",37)
		_a.label(824,713,"看正面",23,Pen.IVORY)
	_a.label(62,682,speaker,22,GOLD,false,true)
	_a.label(60,734,msg,27,Pen.IVORY,false,true)
	_a.box(951,676,268,78,"c88b45" if _pressed=="action" else GOLD,38)
	_a.label(1084,714,action,27,GREEN,true,true)
	_a.c=null
