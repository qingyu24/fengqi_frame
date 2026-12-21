extends Control
## Two loaves share one hot corner. Moving the actual peel, not a timer
## prompt, decides which dough sits beside the coals and for how long.
signal finished(result:Dictionary)
const Oven=preload("res://bake_shift_scene.gd")
const FONT=preload("res://NotoFarm.ttf")
const INK=Color("163c38")
const CREAM=Color("fff1d4")
const GOLD=Color("f5bc65")
const GREEN=Color("acdac1")
const TURN_TIME=.72
const EXIT=Rect2(1091,32,154,70)
const START=Rect2(848,637,340,97)
const ACTIONS={"light":Rect2(206,681,280,88),"turn":Rect2(500,681,280,88),"take":Rect2(794,681,280,88)}
var game
var scene
var sound
var target:SubViewport
var done=false
var phase="ready"
var toast=[0.,0.]
var flame=.199
var draft=1.
var clock=0.
var heat_time=0.
var since=0.
var cooldown=0.
var turn=0.
var direction=1.
var turns=0
var angle=0.
var pulled=0.
var quality=0
var memo=""
var memo_left=0.
var key_mode=false
var pointer=-9
var pressed=""
var hover=""
var start=Vector2.ZERO
var slide=Vector2.ZERO
var lean=0.
var render_dt=0.
var small=false
var styles={}
var last_cue=""
var puff=0.
var edge:GradientTexture2D

func _ready():
	size=Vector2(1280,800)
	mouse_filter=MOUSE_FILTER_STOP
	process_mode=PROCESS_MODE_ALWAYS
	small=game.light_mode or game.compact
	# Regulars get a different chimney draw each morning. Rehearsing
	# again the same day keeps the conditions of the paid batch.
	var story=game.get("story")
	if story is Dictionary and story.get("sites",{}).has("B") and game.get("day")!=null:
		draft=[.756,1.237,1.083,.921][posmod(int(game.day),4)]
	key_mode=not OS.has_feature("mobile") and not game.get("mobile_ui")
	target=SubViewport.new()
	target.size=Vector2i(896,560) if small else Vector2i(1280,800)
	target.world_3d=World3D.new()
	target.gui_disable_input=true
	target.handle_input_locally=false
	target.msaa_3d=Viewport.MSAA_DISABLED if small else Viewport.MSAA_2X
	add_child(target)
	scene=Oven.new()
	target.add_child(scene)
	scene.setup(small)
	sound=preload("res://hearth_sound.gd").new()
	add_child(sound)
	sound.setup(game)
	edge=GradientTexture2D.new()
	edge.gradient=Gradient.new()
	edge.gradient.offsets=PackedFloat32Array([0.,.47,.748,1.])
	edge.gradient.colors=PackedColorArray([Color("23161600"),Color("23161600"),Color("30171919"),Color("230e197b")])
	edge.width=160
	edge.height=100
	edge.fill=GradientTexture2D.FILL_RADIAL
	edge.fill_from=Vector2(.5,.464)
	edge.fill_to=Vector2(.997,.987)
	_paint()

func _finish(result:Dictionary):
	if done:return
	done=true
	_reset()
	target.render_target_update_mode=SubViewport.UPDATE_DISABLED
	sound.silence()
	set_process(false)
	set_process_input(false)
	finished.emit(result)

func _reset():
	pointer=-9
	pressed=""
	slide=Vector2.ZERO
	hover=""

func _notification(what):
	if not is_node_ready() or done:return
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_reset()
		if phase=="baking":
			phase="paused"
			sound.silence()
		queue_redraw()
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST:
		_finish({})

func _paint():
	var pull=1.-smoothstep(0.,.657,heat_time)
	if phase in ["ready","served"]:pull=1.
	if phase=="taking":pull=smoothstep(0.,.81,since)
	var spin=angle
	if turn>0.:spin+=direction*PI*smoothstep(0.,1.,1.-turn/TURN_TIME)
	scene.step(clock,flame,spin+lean,pull+pulled,toast)
	target.render_target_update_mode=SubViewport.UPDATE_ONCE
	queue_redraw()

func _process(delta):
	if done or phase=="paused":return
	var dt=minf(delta,.08)
	clock+=dt
	since+=dt
	memo_left=maxf(0.,memo_left-dt)
	cooldown=maxf(0.,cooldown-dt)
	puff=maxf(0.,puff-dt)
	var drag=pressed=="tray" and slide.y>absf(slide.x)
	pulled=move_toward(pulled,clampf(slide.y*.003,0.,.29) if drag else 0.,dt*2.)
	lean=move_toward(lean,clampf(slide.x*.003,-.61,.61) if pressed=="tray" and not drag else 0.,dt*4.)
	if phase=="baking":
		heat_time+=dt
		flame=maxf(.102,flame-dt*.166*draft)
		if turn>0.:
			turn=maxf(0.,turn-dt)
			if turn==0.:
				angle=wrapf(angle+direction*PI,-PI,PI)
				turns+=1
		# Draft fades after a puff. The outside loaf bakes by reflection.
		var spin=angle+direction*PI*smoothstep(0.,1.,1.-turn/TURN_TIME) if turn>0. else angle
		var hot=(cos(spin+lean)+1.)*.5
		var direct=.126+.151*flame*lerpf(1.,draft,.5)
		var reflected=.041+.021*flame
		var bake=dt*smoothstep(0.,.49,heat_time)
		toast[0]+=bake*lerpf(reflected,direct,hot)
		toast[1]+=bake*lerpf(reflected,direct,1.-hot)
		var hint=recommend()
		if hint!=last_cue and hint in ["turn","take"]:sound.cue("bell")
		last_cue=hint
		if maxf(toast[0],toast[1])>=1.56 or heat_time>15.:_take()
	elif phase=="taking" and since>=.84:
		phase="served"
		since=0.
		sound.cue("done")
	sound.step(dt,{"phase":"cook" if phase=="baking" else "plate","heat":flame})
	render_dt+=dt
	if render_dt>=.032 or (not small and phase in ["baking","taking"]):
		render_dt=0.
		_paint()

func _can_take():
	return maxf(toast[0],toast[1])>=.807

func recommend()->String:
	if phase=="ready":return "light"
	if phase=="paused":return "resume"
	if phase=="served":return "serve"
	if phase!="baking" or turn>0. or cooldown>0.:return "wait"
	var a=toast[turns%2]
	var b=toast[(turns+1)%2]
	if minf(a,b)>=.849 or maxf(a,b)>=1.389:return "take"
	if a>=.708 and a-b>.109:return "turn"
	if flame<.303 and minf(a,b)<.739:return "light"
	return "wait"

func _say(t):
	memo=t
	memo_left=1.34

func _act(action):
	if done:return
	if action=="exit":
		_finish({})
		return
	if phase=="paused":
		if action=="resume":phase="baking"
		return
	if phase=="served":
		if action=="serve":_finish({"quality":quality})
		return
	if phase=="taking" or cooldown>0.:return
	memo_left=0.
	match action:
		"light":
			if phase=="ready":
				phase="baking"
				since=0.
			if flame>.794:
				_say("火正旺，先看面包的颜色。")
				return
			sound.cue("oven")
			flame=1.
			puff=.563
			cooldown=.379
		"turn":
			if phase!="baking" or turn>0.:return
			direction=-1. if slide.x<0. else 1.
			turn=TURN_TIME
			sound.cue("knead")
		"take":
			if phase!="baking" or turn>0.:return
			if _can_take():_take()
			else:_say("面团还没发足，再烤一会儿。")

func _take():
	var low=minf(toast[0],toast[1])
	var high=maxf(toast[0],toast[1])
	quality=1
	if low>=.584 and high<=1.419:quality=2
	if low>=.821 and high<=1.185 and high-low<=.22:quality=3
	sound.cue("oven")
	phase="taking"
	since=0.
	if turn>0.:angle+=direction*PI*smoothstep(0.,1.,1.-turn/TURN_TIME)
	angle=wrapf(angle,-PI,PI)
	turn=0.
	_reset()

func _actions():
	if phase=="baking":return ACTIONS
	if phase=="ready":return {"light":START}
	if phase=="paused":return {"resume":START}
	if phase=="served":return {"serve":START}
	return {}

func action_point(action:String)->Vector2:
	if action=="exit":return EXIT.get_center()
	return _actions().get(action,Rect2()).get_center()

func _hit(p):
	if EXIT.has_point(p):return "exit"
	var choices=_actions()
	for item in choices:
		if choices[item].has_point(p):return item
	if phase in ["ready","baking"] and Rect2(0,106,1280,521).has_point(p):
		var radius=(p-Vector2(640,383))/Vector2(335,209)
		if radius.length_squared()<1. or Rect2(575,491,130,138).has_point(p):
			if phase=="ready":return "light"
			if turn==0.:return "tray"
		if p.x>735 and p.y<345:return "light"
	return ""

func _input(e):
	if done or not is_visible_in_tree():return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if not e.pressed or e.echo:return
		key_mode=true
		if e.keycode==KEY_ESCAPE:
			_act("exit")
			return
		if pointer!=-9:return
		match e.keycode:
			KEY_E,KEY_SPACE:
				var hint=recommend()
				_act(hint if hint!="wait" else "turn")
			KEY_F:_act("light")
			KEY_LEFT,KEY_RIGHT:_act("turn")
			KEY_ENTER,KEY_KP_ENTER:_act("take" if phase=="baking" else recommend())
		return
	var mouse=e is InputEventMouse
	var touch=e is InputEventScreenTouch or e is InputEventScreenDrag
	if not mouse and not touch:return
	get_viewport().set_input_as_handled()
	if mouse and e.device==InputEvent.DEVICE_ID_EMULATION:return
	if touch:key_mode=false
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
	var id=-1 if mouse else e.index
	var p=get_global_transform_with_canvas().affine_inverse()*e.position
	var target_key=_hit(p)
	if e is InputEventMouseMotion or e is InputEventScreenDrag:
		if mouse:hover=target_key
		if pointer==id:slide=p-start
		queue_redraw()
		return
	if e.pressed:
		if pointer!=-9 or target_key=="":return
		pointer=id
		start=p
		pressed=target_key
	elif pointer==id:
		slide=p-start
		var action=pressed
		if touch and e.canceled:action=""
		elif pressed=="tray":
			if not Rect2(30,70,1220,726).has_point(p):action=""
			else:action="take" if slide.y>58 and slide.y>absf(slide.x) else "turn"
		elif pressed!=target_key:action=""
		_act(action)
		_reset()
	if not done:queue_redraw()

func _panel(r:Rect2,tint:Color,radius=24,border=Color.TRANSPARENT):
	var code=[tint,radius,border]
	if not styles.has(code):
		var s=StyleBoxFlat.new()
		s.bg_color=tint
		s.set_corner_radius_all(radius)
		if border.a>0.:
			s.set_border_width_all(2)
			s.border_color=border
		styles[code]=s
	draw_style_box(styles[code],r)

func _text(at,body,sz=26,tint=CREAM,center=false):
	var x=at.x
	if center:x-=FONT.get_string_size(body,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*.5
	draw_string(FONT,Vector2(roundf(x),roundf(at.y)),body,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,tint)

func _sprig(p,colour,s=1.):
	draw_line(p+Vector2(0,18)*s,p-Vector2(0,16)*s,colour,2.7*s,true)
	for i in 3:
		for side in [-1,1]:
			var a=p+Vector2(0,10-i*9)*s
			var b=a+Vector2(9*side,-7)*s
			draw_line(a,b,colour,5.*s,true)
			draw_circle(b,2.4*s,colour)
	draw_circle(p-Vector2(0,18)*s,3.3*s,colour)

func _icon(p,id,c):
	match id:
		"light":
			draw_colored_polygon(PackedVector2Array([p+Vector2(-2,-23),p+Vector2(10,-10),p+Vector2(14,3),p+Vector2(3,11),p+Vector2(-14,4),p+Vector2(-10,-10),p+Vector2(-7,-4)]),c)
			draw_arc(p+Vector2(0,3),12.7,0,PI,18,c,4.,true)
		"turn":
			draw_arc(p,16.,-.71,4.71,36,c,4.,true)
			draw_polyline(PackedVector2Array([p+Vector2(2,-11),p+Vector2(14,-12),p+Vector2(12,-23)]),c,4.,true)
		"take":
			draw_arc(p,15.,PI,TAU,26,c,3.5,true)
			draw_line(p+Vector2(-19,3),p+Vector2(19,3),c,4.,true)
			draw_line(p+Vector2(0,5),p+Vector2(0,19),c,4.,true)
			draw_line(p+Vector2(-4,-14),p+Vector2(-6,-7),c,2.,true)
			draw_line(p+Vector2(4,-14),p+Vector2(2,-7),c,2.,true)
		_:
			draw_polyline(PackedVector2Array([p+Vector2(-14,-2),p+Vector2(-4,9),p+Vector2(16,-10)]),c,4.,true)

func _button(id,r,caption,primary):
	var pos=r.get_center()+Vector2(0,3 if id==pressed else 0)
	var box=Rect2(pos-r.size*.5,r.size)
	var bg=GOLD if primary else Color("29534d")
	var fg=INK if primary else CREAM
	if hover==id:bg=bg.lightened(.129)
	_panel(box,bg,25,CREAM if primary else Color("608279"))
	var line=caption
	if key_mode and primary:line+="   E"
	var w=FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,29).x
	_icon(pos-Vector2(w*.5+11,0),id,fg)
	_text(pos+Vector2(26,10),line,29,fg,true)

func _message():
	if memo_left>0.:return memo
	if pressed=="tray" and slide.y>58:return "松手，把烤盘拉出来。"
	if turn>0.:return "转半圈，交换两只面包的位置。"
	match recommend():
		"take":return "两只都上色了，往下拉盘柄就能出炉。" if minf(toast[0],toast[1])>=.734 else "边缘快焦了，先把这炉拉出来！"
		"turn":return "靠火的那只金黄了，拨一下烤盘。"
		"light":return "火苗低了，再送一口风。"
	if turns==0:return "火在右后方。等靠火的那只变金黄，再转盘。"
	return "等两只面包颜色接近，趁热出炉。"

func _feedback():
	# A puff crosses the open side of the grate. When the peel is ready
	# to move, trace a curved stroke where the hand should go.
	if puff>0.:
		var t=1.-puff/.563
		for i in 3:
			var streak=PackedVector2Array()
			for k in 12:
				var v=t*.641+k*.029
				streak.append(Vector2(1176.-v*254.,256.-v*114.+sin(v*6.+i*.6)*17.-i*24.))
			draw_polyline(streak,Color(CREAM,.78*sin(t*PI)),4.,true)
	if pressed=="tray":return
	var act=recommend()
	if act not in ["turn","take"]:return
	var tint=Color(CREAM,.79+.198*sin(clock*6.))
	var arrow=PackedVector2Array()
	if act=="turn":
		for j in 25:
			var a=1.41+j*.046-.104*sin(clock*4.)
			arrow.append(Vector2(640+281*cos(a),351+172*sin(a)))
	else:
		var y=502.+12.*sin(clock*4.)
		arrow.append(Vector2(640,y))
		arrow.append(Vector2(640,y+63.))
	var end=arrow[-1]
	var dir=(end-arrow[-2]).normalized()
	var head=PackedVector2Array([end-dir.rotated(.62)*20.,end,end-dir.rotated(-.62)*20.])
	for line in [arrow,head]:
		draw_polyline(line,Color("3e251bb5"),10.,true)
		draw_polyline(line,tint,5.,true)

func _draw():
	if not target or done:return
	draw_texture_rect(target.get_texture(),Rect2(0,0,1280,800),false)
	draw_texture_rect(edge,Rect2(0,0,1280,800),false)
	if phase=="baking":_feedback()
	var dark=Color("122f30ed")
	_panel(Rect2(34,32,348,73),dark,27,Color("f4cc8466"))
	_sprig(Vector2(72,68),GOLD)
	_text(Vector2(103,78),"烤炉街",29,CREAM)
	draw_line(Vector2(214,54),Vector2(214,83),Color("f2ca8877"),2.)
	_text(Vector2(237,77),"公共砖炉",26,GOLD)
	_panel(EXIT,dark.lightened(.1) if hover=="exit" else dark,25,Color("ffead466"))
	var x=EXIT.get_center()
	for s in [-1,1]:draw_line(x+Vector2(-42,-10*s),x+Vector2(-22,10*s),CREAM,3.,true)
	_text(x+Vector2(-7,10),"离开",26)
	if phase=="baking":
		_panel(Rect2(169,600,942,193),dark,33,Color("f9d49480"))
		_text(Vector2(640,650),_message(),28,CREAM,true)
		var hot=recommend()
		for id in ACTIONS:_button(id,ACTIONS[id],{"light":"扶火","turn":"转盘","take":"出炉"}[id],hot==id)
	elif phase=="taking":
		_panel(Rect2(441,660,398,76),dark,28)
		_text(Vector2(640,709),"小心烫，慢慢拉出来。",26,CREAM,true)
	else:
		if phase=="paused":draw_rect(Rect2(0,0,1280,800),Color("0a23297c"))
		var label="一炉两只"
		var body="扶火后，等靠火的那只变金黄再转盘。两只都上色就出炉。"
		if draft>1.:body="今天烟囱抽风快，火起得猛，落得也快。留意补一口风。"
		elif draft<1.:body="今天炉子走风慢，柴火耐烧。别急着添火，先看面包颜色。"
		var button="扶火入炉"
		var item="light"
		match phase:
			"paused":
				label="炉火暂歇"
				body="面包还留在刚才的火候。"
				button="接着烤"
				item="resume"
			"served":
				label=["","火候不匀","麦香出炉","火候正好"][quality]
				body="刚离开炉火，薄脆的外壳就开始噼啪作响。"
				if quality==2:body="下次可以早点出炉，留住薄脆的外壳。" if maxf(toast[0],toast[1])>1.18 else "下次让浅色的那只再烤一会儿。"
				if quality==1:body="下次在两只都金黄时就拉出来，别等边缘变黑。" if minf(toast[0],toast[1])>.71 else "下次把浅色的那只转到火边，多烤一会儿。"
				button="交给何满"
				item="serve"
		_panel(Rect2(51,604,1178,164),dark,31,Color("f5cd8188"))
		_text(Vector2(95,665),label,36,GOLD)
		if phase=="served":
			for j in 3:_sprig(Vector2(285+33*j,651),GOLD if j<quality else Color("577067"),.83)
		_text(Vector2(95,719),body,25)
		_button(item,START,button,true)
