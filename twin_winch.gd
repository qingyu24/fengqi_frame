extends Control

# One screen, with no world-state writes. The host owns settlement and saves.
signal finished(result)
var game
var practice=false
const Rig=preload("res://twin_winch_rig.gd")
const FONT=preload("res://NotoFarm.ttf")
const EXIT=Rect2(1110,29,136,60)
const NEXT=Rect2(985,680,220,68)
const SIZE=Vector2(1280,800)
const PAPER=Color("fff4ce")
const HONEY=Color("ffcd68")
const MINT=Color("89f6ca")
const INK=Color("0f3635")
const LOG_HIT=Vector2(149,73)
const SNAP=.207
const FREE=-5
const MOUSE=-1
var stage=SubViewport.new()
var rig=Rig.new()
var phase="turn"
var angles=[-2.24,1.87]
var shown=[0.,0.]
var locked=[false,false]
var flows=[0.,0.]
var initial=[0.,0.]
var day=1
var misses=0
var turns=0
var quality=3
var side=0
var t=0.
var elapsed=0.
var drag_start=Vector2.ZERO
var drag_pos=Vector2.ZERO
var last_angle=0.
var travel=0.
var crossed=false
var bias=0.
var current=0.
var slip=0.
var moved=false
var active=FREE
var target=""
var log_shift=Vector2.ZERO
var pickup=Vector2.ZERO
var log_start=Vector2.ZERO
var ding=[-5.,-5.]
var feedback=""
var feedback_until=-1.
var tick_at=-1.
var log_retry=false
var closed=false
var shore=""
var paused_input=false
var lite=false
var keyboard=0
var key_wait=0.
var boxes={}

func _ready():
	size=SIZE
	position=Vector2.ZERO
	mouse_filter=MOUSE_FILTER_STOP
	focus_mode=FOCUS_ALL
	if game!=null:
		day=maxi(1,int(game.day))
		shore=preload("res://creek_plan.gd").bank(game.story.get("tides",{}).get("photo",{}).get("channel",[]))
		lite=bool(game.get("mobile_ui"))
	lite=lite or OS.has_feature("mobile") or OS.has_feature("web")
	if practice:
		bias=[-1.,.6,0.,1.,-.6][day%5]
		for i in 2:
			angles[i]=deg_to_rad(float(79+(day*37+i*30)%70))*(1 if (day+i)%2==0 else -1)
	initial=angles.duplicate()
	shown=angles.duplicate()
	stage.size=Vector2i(1024,640) if lite else Vector2i(1280,800)
	stage.world_3d=World3D.new()
	stage.msaa_3d=Viewport.MSAA_DISABLED if lite else Viewport.MSAA_2X
	stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	stage.disable_3d=false
	stage.gui_disable_input=true
	add_child(stage)
	stage.add_child(rig)
	rig.build(lite,day)
	_sync()
	grab_focus()

# Helpers are in this control's logical pixels. Camera and touch use one ellipse.
func wheel(i,a):
	return Rig.C[i]+Vector2(sin(a)*156.,-cos(a)*156.*Rig.YS)

func grip(i):
	return wheel(i,angles[i])

func log_grip():
	if phase=="done":
		return tray()
	if target=="log":
		return pickup
	if phase=="clear":
		return log_start.lerp(tray(),smoothstep(0.,.32,elapsed))
	# With one sluice open the log pivots and drifts toward the slack bank.
	var x=640.+sin(t*(1.2+.28*absf(bias))+.3*day)*17.+current
	return Vector2(x,395.+sin(t*2.)*5.+13.*minf(flows[0],flows[1]))+log_shift

func tray():
	var y=563.
	if phase=="clear" or phase=="done":
		y+=smoothstep(.21,.68,elapsed)*335. if phase=="clear" else 335.
	return Vector2(640,y)

func _sound(key,db=-12.,pitch=1.):
	if is_instance_valid(game) and game.get("sounds")!=null:
		game.sounds.play(key,db,pitch)

func _sync():
	rig.swim(elapsed if phase=="done" else -1.)
	rig.sync(t,shown,flows,log_grip(),tray(),target=="log" or phase=="clear" or phase=="done")

func _process(delta):
	if closed or paused_input or not is_visible_in_tree():
		return
	var dt=minf(delta,.08)
	t+=dt
	elapsed+=dt
	if keyboard!=0:
		key_wait-=dt
		if key_wait<=0.:
			_key_step(keyboard)
			key_wait=.096
	for i in 2:
		var a=angles[i]
		shown[i]=lerp_angle(shown[i],a,1.-exp(-dt*25.))
		var lift=clampf(1.-absf(a)/absf(initial[i]),0.,1.)
		flows[i]=move_toward(flows[i],1. if locked[i] else lift*.78,dt*2.4)
	current=lerpf(current,36.*(flows[0]-flows[1])+bias*24.,1.-exp(-dt*4.))
	log_shift=log_shift.lerp(Vector2.ZERO,1.-exp(-dt*12.))
	if target=="log" and bias!=0.:
		# Side currents build gradually. A quick clean sweep reaches the basket
		# on any day. A slow lift lets the player feel its pull and compensate.
		slip=lerpf(slip,bias*62.,1.-exp(-dt*.9))
		_move_log(drag_pos)
	if phase=="flow" and elapsed>=.34:
		_change("lift")
	if phase=="clear" and elapsed>=.68:
		quality=clampi(3-int((misses+1)/2.),1,3)
		_change("done")
		_sound("ding",-10.,1.3)
	_sync()
	queue_redraw()

func _change(new_phase):
	phase=new_phase
	elapsed=0.
	keyboard=0
	feedback_until=-1.

func _end(success):
	if closed:return
	closed=true
	_cancel_drag()
	set_process_input(false)
	set_process(false)
	stage.render_target_update_mode=SubViewport.UPDATE_DISABLED
	if has_focus():release_focus()
	var result={}
	if success:
		result={"quality":quality,"day":day,"misses":misses,"turns":turns,"practice":practice}
	finished.emit(result)

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		paused_input=true
		_cancel_drag()
	elif what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_WM_WINDOW_FOCUS_IN,NOTIFICATION_APPLICATION_FOCUS_IN]:
		paused_input=false
	elif what==NOTIFICATION_VISIBILITY_CHANGED and is_node_ready():
		if not is_visible_in_tree():
			_cancel_drag()
			stage.render_target_update_mode=SubViewport.UPDATE_DISABLED
		elif not closed:
			stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST and is_visible_in_tree() and not closed:
		_end(false)

func _cancel_drag():
	keyboard=0
	target=""
	active=FREE

func _input(e):
	if closed or paused_input or not is_visible_in_tree():return
	if not (e is InputEventKey or e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag):return
	get_viewport().set_input_as_handled()
	if e is InputEventKey:
		if not e.echo:_key(e)
		return
	if e.device==InputEvent.DEVICE_ID_EMULATION:return
	var p=get_global_transform_with_canvas().affine_inverse()*e.position
	if e is InputEventScreenTouch:
		if e.canceled:
			if active==e.index:_cancel_drag()
		elif e.pressed:_press(e.index,p)
		else:_release(e.index,p)
	elif e is InputEventScreenDrag:
		_drag(e.index,p)
	elif e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed:_press(MOUSE,p)
			else:_release(MOUSE,p)
	elif e is InputEventMouseMotion:
		if active==MOUSE and not (e.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_cancel_drag()
		else:_drag(MOUSE,p)

func _key(e):
	if not e.pressed:
		if e.keycode in [KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT,KEY_SPACE,KEY_E,KEY_ENTER,KEY_KP_ENTER,KEY_UP]:
			keyboard=0
		return
	if e.keycode==KEY_ESCAPE:
		_end(false)
		return
	if active!=FREE or keyboard!=0:return
	var use=e.keycode in [KEY_SPACE,KEY_E,KEY_ENTER,KEY_KP_ENTER,KEY_UP]
	if phase=="done" and use:
		_end(true)
	elif phase=="lift" and (use or e.keycode==KEY_DOWN):
		_recover_log(log_grip())
	elif phase=="turn":
		if e.keycode in [KEY_TAB,KEY_1,KEY_2]:
			var i=1-side if e.keycode==KEY_TAB else int(e.keycode==KEY_2)
			if not locked[i]:side=i
			return
		if use:keyboard=-1 if angles[side]>0. else 1
		elif e.keycode in [KEY_A,KEY_LEFT]:keyboard=-1
		elif e.keycode in [KEY_D,KEY_RIGHT]:keyboard=1
		if keyboard!=0:
			turns+=1
			key_wait=.31
			_key_step(keyboard)

func _key_step(dir):
	if phase=="turn":
		_set_angle(side,angles[side]+dir*.246)
		if absf(angles[side])<=SNAP:_lock(side)

func _press(id,p):
	if active!=FREE:return
	keyboard=0
	active=id
	drag_start=p
	drag_pos=p
	travel=0.
	crossed=false
	moved=false
	if EXIT.has_point(p):
		target="exit"
	elif phase=="done" and NEXT.has_point(p):
		target="next"
	elif phase=="lift" and Rect2(log_grip()-LOG_HIT,LOG_HIT*2.).has_point(p):
		pickup=log_grip()
		slip=0.
		target="log"
		log_start=pickup
		_sound("water",-16.,1.13)
	elif phase=="turn":
		for i in 2:
			if locked[i] or _offset(p,i).length()>234.:continue
			side=i
			target="wheel"
			last_angle=_angle(p,i)
			_sound("foot",-19.,1.)
			return
		active=FREE
	else:
		active=FREE

func _offset(p,i):
	return (p-Rig.C[i])/Vector2(1,Rig.YS)

func _angle(p,i):
	var d=_offset(p,i)
	return atan2(d.x,-d.y)

func _drag(id,p):
	if id!=active:return
	if p.distance_to(drag_start)>7.:moved=true
	if target=="wheel":
		if _offset(p,side).length()>37.:
			var a=_angle(p,side)
			if _offset(drag_pos,side).length()>37.:
				var step=wrapf(a-last_angle,-PI,PI)
				travel+=absf(step)
				_set_angle(side,angles[side]+step)
			last_angle=a
	elif target=="log":
		_move_log(p)
	drag_pos=p

func _move_log(p):
	pickup=(log_start+p-drag_start+Vector2(slip,0.)).clamp(Vector2(532,316),Vector2(748,595))

func _in_tray(pos):
	return absf(pos.x-tray().x)<90. and absf(pos.y-tray().y)<65.

func _set_angle(i,a):
	var old=angles[i]
	angles[i]=wrapf(a,-PI,PI)
	if floor(old*4.)!=floor(a*4.) and t>tick_at+.045:
		_sound("foot",-16.,1.1+i*.17)
		tick_at=t
	if absf(old)>SNAP and absf(angles[i])<=SNAP:
		crossed=true
		_sound("plucked",-18.,1.32+i*.29)

func _release(id,p):
	if active!=id:return
	_drag(id,p)
	var action=target
	_cancel_drag()
	match action:
		"exit":
			if EXIT.has_point(p):_end(false)
		"next":
			if NEXT.has_point(p):_end(true)
		"wheel":
			turns+=1
			if not moved:
				_set_angle(side,move_toward(angles[side],0.,.32))
			if absf(angles[side])<=SNAP:
				_lock(side)
			elif travel>.28 and (absf(angles[side])>absf(initial[side])+.15 or (crossed and absf(angles[side])>SNAP+.18)):
				misses+=1
				_hint("转过头了。顺着金色小点往回转。")
			elif moved and travel>.15:
				_hint("松手也能卡住。再转一点，白漆要对上顶端的缺口。")
		"log":
			if _in_tray(pickup) or (not moved and log_retry):
				_recover_log(pickup)
			else:
				log_retry=true
				log_shift=pickup-log_grip()
				misses+=1
				_hint("抓稳木头往下拖进竹筐。也可以轻点木头捞起。")

func _hint(s):
	feedback=s
	feedback_until=t+3.8

func _lock(i):
	locked[i]=true
	angles[i]=0.
	ding[i]=t
	keyboard=0
	feedback_until=-1.
	side=1-i
	_sound("ding",-12.,1. if not locked[side] else 1.32)
	_sound("water",-14.,.79+i*.14)
	if locked[side]:_change("flow")

func _recover_log(from):
	log_start=from
	_change("clear")
	_sound("water",-10.,.83)
	_sound("plucked",-12.,1.55)

func _panel(rect,bg,r=22,edge=Color.TRANSPARENT):
	var k=[bg,r,edge]
	var box=boxes.get(k)
	if box==null:
		box=StyleBoxFlat.new()
		box.bg_color=bg
		box.set_corner_radius_all(r)
		if edge.a>0.:
			box.set_border_width_all(2)
			box.border_color=edge
		box.shadow_size=5
		box.shadow_offset=Vector2(0,3)
		box.shadow_color=Color(0,0,0,.22)
		boxes[k]=box
	draw_style_box(box,rect)

func _text(s,x,baseline,w,px,col=PAPER,center=false):
	draw_string(FONT,Vector2(x,baseline),s,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,w,px,col)

func _dot(p,r,col):
	draw_circle(p,r,col,true,-1.,true)

func _check(p):
	draw_polyline(PackedVector2Array([p+Vector2(-10,0),p+Vector2(-3,7),p+Vector2(11,-8)]),INK,5.,true)

func _guide(i):
	var c=Rig.C[i]
	var top=c-Vector2(0,220)
	var ready=absf(angles[i])<=SNAP
	var active_side=target=="wheel" and side==i
	if not locked[i]:
		var a=angles[i]
		var steps=ceili(absf(a)*8.)
		for j in range(1,steps):
			var pos=c+(wheel(i,a*j/steps)-c)*1.18-Vector2(0,9)
			var r=4.3+1.5*cos(t*7.+j*.97)
			_dot(pos,r+2.2,Color("1b372deb"))
			_dot(pos,r,HONEY)
		var hand=c+Vector2(sin(shown[i])*147.,-cos(shown[i])*147.*Rig.YS-20.)
		var radius=24.+sin(t*4)*3.
		if not active_side:
			draw_arc(hand,radius,0,TAU,40,Color("fff5cbdb"),2.7,true)
			draw_arc(hand,radius+6,0,TAU,40,Color("fdfcda5e"),2.,true)
		if ready:
			draw_line(hand,top,Color("a1ffcb"),7.,true)
	var col=MINT if locked[i] or ready else HONEY
	_dot(top,24.,INK)
	_dot(top,20.,col)
	if locked[i]:
		_check(top)
		var age=t-ding[i]
		if age<.62:
			draw_arc(top,20.+age*68.,0,TAU,42,Color(MINT,1.-age/.62),3.,true)
	else:
		draw_line(top-Vector2(0,13),top+Vector2(0,13),INK,13.,true)
		draw_line(top-Vector2(0,11),top+Vector2(0,11),Color.WHITE,8.,true)
		draw_colored_polygon(PackedVector2Array([top+Vector2(0,36),top+Vector2(-10,23),top+Vector2(10,23)]),Color.WHITE)
		if side==i and not lite and target=="":
			var p=c+Vector2(0,224)
			_panel(Rect2(p-Vector2(55,18),Vector2(110,36)),INK,17)
			_text("A   /   D",p.x-55,p.y+7,110,18,HONEY,true)

func _spray():
	for i in 2:
		for j in 24:
			var a=fposmod(t*(.43+.03*(j%6))+j*.421,1.)
			var x=544.+i*192.+sin(j*4.+a*1.9)*65.
			var y=274.+a*(47.+flows[i]*106.)
			var r=(1.-a)*(1.5+flows[i]*3.)+.5
			_dot(Vector2(x,y),r,Color(.86,1.,.96,.7*(1.-a)))
	if phase=="lift":
		var p=log_grip()
		if target!="log":
			var y=462.+sin(t*5.)*6.
			for j in 2:
				var mid=Vector2(640,y+j*17.)
				draw_polyline(PackedVector2Array([mid+Vector2(-14,-7),mid+Vector2(0,5),mid+Vector2(14,-7)]),PAPER,6.,true)
			draw_arc(p,125.,-.52,.52,36,HONEY,4.,true)
			draw_arc(p,125.,PI-.52,PI+.52,36,HONEY,4.,true)
		var ok=_in_tray(p)
		for sx in [-1.,1.]:
			for sy in [-1.,1.]:
				var o=tray()+Vector2(sx*150,sy*51)
				var k=PackedVector2Array([o-Vector2(0,sy*17.),o,o-Vector2(sx*22.,0)])
				draw_polyline(k,INK,8.,true)
				draw_polyline(k,MINT if ok else PAPER,5.,true)
		if ok:
			_dot(tray()-Vector2(0,90),24.,MINT)
			_check(tray()-Vector2(0,90))

func _draw():
	if not is_instance_valid(stage):return
	draw_texture_rect(stage.get_texture(),Rect2(Vector2.ZERO,SIZE),false)
	_spray()
	for i in 2:_guide(i)
	_panel(Rect2(34,29,311,60),INK,25,Color("ac995a"))
	_text("双潮闸",61,69,113,29)
	_text("例行清障" if practice else "河口清障",190,68,136,21,HONEY,true)
	draw_line(Vector2(176,46),Vector2(176,72),Color("a4a26d"),2.)
	_panel(EXIT,INK,25,Color("aaaf81"))
	draw_line(Vector2(1137,51),Vector2(1153,67),PAPER,3.,true)
	draw_line(Vector2(1137,67),Vector2(1153,51),PAPER,3.,true)
	_text("离开",1164,68,68,23)
	_panel(Rect2(36,650,1208,126),Color("103532fa"),26,Color("b89959"))
	var title="两边的白漆都朝上"
	var desc="按住白漆把手，顺着光点转到顶端白线，松手卡住。"
	var key="轻点绞盘也能微调" if lite else "按住空格转动  ·  Tab 换侧"
	match phase:
		"turn":
			if locked[0] or locked[1]:
				title="左闸已开" if locked[0] else "右闸已开"
				desc="还差另一边。听到落锁声，漂木就能浮起来。"
			if target=="wheel" and absf(angles[side])<=SNAP:
				title="对齐了"
				desc="现在松手，扣上锁销。"
		"flow":
			title="两闸已开"
			desc="水流在托起漂木……"
			key=""
		"lift":
			title="把漂木捞上来"
			desc="按住水里的木头，往下拖进竹筐，再松手。"
			if bias!=0.:
				desc="今天有向%s的横流。往下拖，把木头稳在竹筐中央。" % ("左" if bias<0. else "右")
			if target=="log" and _in_tray(pickup):
				desc="接住了，松手收筐。"
			key="" if lite else "空格  ·  收筐"
		"clear":
			title="收筐"
			desc="让水先走。"
			key=""
		"done":
			title=["","水道重开","水流平稳","两闸齐平，水清见底"][quality]
			desc="水从船底过，五家的灶火都还亮着。" if not practice else "今天的潮水顺着老河道，绕过了住家船。"
			key=""
			if shore!="":desc="潮水沿你画的"+shore+"线转了个弯。五家的灶火都还亮着。"
			_panel(NEXT,HONEY,23)
			_text("收工上岸",NEXT.position.x,724,NEXT.size.x,26,INK,true)
	if feedback_until>t and target=="":desc=feedback
	_text(title,72,699,825,28,HONEY)
	_text(desc,72,746,858,24)
	if key!="":_text(key,877,727,330,21,Color("c2e6d6"),true)
