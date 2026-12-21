extends Control
signal closed
var game
const Parts=preload("res://wardrobe_parts.gd")
const Farmer=preload("res://player.gd")
const FONT=preload("res://NotoFarm.ttf")
const WINDOW=Rect2(74,112,506,518)
const PAGES=[["hat","cloth","top"],["body","skin","hair"],["specs","eyes","bag"]]
const LABELS=["衣着","面容","配饰","套装"]
const KITS=[
	["金穗田园","迎着麦香去收割",0,0,0,0,0],
	["松林写生","背上画板进山去",1,1,1,2,0],
	["莓果午茶","小镇甜品店的常客",2,3,4,1,4],
	["花市来信","春日庆典的小花匠",3,4,2,0,1],
	["海湾拾贝","退潮后去找宝藏",4,2,3,3,3]]
const PAPER=Color("fff2d7")
const WHITE=Color("fffbeb")
const INK=Color("254738")
const MOSS=Color("567563")
const GOLD=Color("efbe65")
const RED=Color("b24e33")
const GREEN=Color("237666")
const NEAR_BLACK=Color("163f39")
const RIM=Color("c19d6a")
const THREAD=Color("e5c59b")
var draft={}
var initial={}
var tab=0
var gender="女"
var view=SubViewport.new()
var actor=Farmer.new()
var lens=Camera3D.new()
var yaw=.22
var target=.22
var zoom=0.
var portrait=false
var walking=false
var sec=0.
var pointer=-1
var finger_x=0.
var held=""
var hot=""
var zones={}
var styles={}
var notice=""
var notice_time=0.
var leaving=false
var rng=RandomNumberGenerator.new()

func _ready():
	size=Vector2(1280,800)
	position=Vector2.ZERO
	process_mode=Node.PROCESS_MODE_ALWAYS
	mouse_filter=MOUSE_FILTER_STOP
	rng.randomize()
	gender=game.profile.get("gender","女")
	initial=Parts.normalize(game.story.get("look",{}),gender)
	draft=initial.duplicate()
	_build_mirror()
	queue_redraw()

func _light(tint,p,intensity):
	var key=DirectionalLight3D.new()
	view.add_child(key)
	key.position=p
	key.look_at(Vector3(0,1.,0))
	key.light_color=Color(tint)
	key.light_energy=intensity
	key.light_specular=.3
	key.shadow_enabled=false

func _build_mirror():
	view.size=Vector2i(WINDOW.size)
	view.own_world_3d=true
	view.transparent_bg=true
	view.handle_input_locally=false
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.msaa_3d=Viewport.MSAA_2X if actor.compact else Viewport.MSAA_4X
	add_child(view)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color.TRANSPARENT
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ffefdf")
	env.ambient_light_energy=.54
	lens.environment=env
	view.add_child(lens)
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	lens.current=true
	_light("fff5e1",Vector3(-3,6,4),1.13)
	_light("e2f7ff",Vector3(3,2,2),.46)
	_light("fff1c9",Vector3(2,4,-3),1.73)
	actor.avatar_gender=gender
	actor.outfit=draft.duplicate()
	view.add_child(actor)
	actor.farmer()
	actor.hero.position=Vector3.ZERO
	actor.body.rotation.y=yaw
	_camera()

func _camera():
	var h=lerpf(1.043,1.49,zoom)
	lens.size=lerpf(2.62,1.866 if draft.hat==0 else 1.722,zoom)
	lens.position=Vector3(0,h+1.17,4.14)
	lens.look_at(Vector3(0,h,0))

func _process(dt):
	if leaving:return
	sec+=dt
	actor.motion(dt,sec,walking)
	if absf(target-yaw)>.0001:
		yaw=lerpf(yaw,target,1.-exp(-13.*dt))
		actor.body.rotation.y=yaw
	if zoom!=(1. if portrait else 0.):
		zoom=move_toward(zoom,1. if portrait else 0.,3.5*dt)
		_camera()
		queue_redraw()
	if notice_time>0:
		notice_time-=dt
		if notice_time<=0:queue_redraw()

func _dismiss():
	if leaving:return
	leaving=true
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	set_process_input(false)
	closed.emit()

func _commit():
	var has_look=game.story.has("look")
	var old=game.story.get("look")
	game.story["look"]=draft.duplicate()
	if not game.save_game():
		if has_look:game.story["look"]=old
		else:game.story.erase("look")
		notice="外观未保存，请检查存储空间后重试"
		notice_time=4.
		queue_redraw()
		return
	game.apply_outfit(draft)
	_dismiss()

func _face(angle):
	target=yaw+wrapf(angle-yaw,-PI,PI)

func _select(key,id):
	draft[key]=id
	if key=="bag":
		portrait=false
		_face(PI-.19)
	elif key in ["eyes","specs","skin","hair"]:
		portrait=true
		_face(.045)
	else:
		portrait=false
		_face(.18)
	actor.apply_outfit(draft)

func _tab(n):
	tab=posmod(n,4)
	portrait=tab==1
	_face(.14)
	queue_redraw()

func _act(action):
	if leaving or action in ["","mirror"]:return
	notice_time=0.
	if action.contains(":"):
		var args=action.split(":")
		var key=args[0]
		var n=int(args[1])
		if key=="tab":_tab(n)
		elif key=="kit":
			var keys=["hat","cloth","top","specs","bag"]
			for i in keys.size():draft[keys[i]]=KITS[n][i+2]
			actor.apply_outfit(draft)
			_face(.21)
			portrait=false
		else:_select(key,n)
	match action:
		"cancel":_dismiss()
		"save":_commit()
		"left":target-=PI/4
		"right":target+=PI/4
		"walk":walking=not walking
		"zoom":portrait=not portrait
		"reset":
			draft=initial.duplicate()
			actor.apply_outfit(draft)
			_face(.22)
			portrait=false
		"random":
			for name_key in ["hat","cloth","top","specs","bag"]:
				draft[name_key]=rng.randi_range(0,Parts.CHOICES[name_key].size()-1)
			actor.apply_outfit(draft)
			_face(.22)
			portrait=false
	queue_redraw()

func _hit(p):
	for key in zones:
		if zones[key].has_point(p):return key
	return ""

func _cursor(p,action):
	var dest=_hit(p)
	if hot!=dest:
		hot=dest
		mouse_default_cursor_shape=CURSOR_DRAG if dest=="mirror" else (CURSOR_POINTING_HAND if dest!="" else CURSOR_ARROW)
		queue_redraw()
	if action=="start":
		held=dest
		finger_x=p.x
		queue_redraw()
	elif held=="mirror":
		yaw+=(p.x-finger_x)*.013
		target=yaw
		actor.body.rotation.y=yaw
		finger_x=p.x
	if action=="end":
		var old=held
		held=""
		if old==dest:_act(dest)
		queue_redraw()

func _input(e):
	if leaving or not is_visible_in_tree():return
	if e is InputEventScreenTouch:
		if e.pressed and pointer<0:
			pointer=e.index
			_cursor(e.position,"start")
		elif pointer==e.index:
			pointer=-1
			if e.canceled:held=""
			else:_cursor(e.position,"end")
			hot=""
			queue_redraw()
	elif e is InputEventScreenDrag:
		if e.index==pointer:_cursor(e.position,"move")
	elif e is InputEventMouse:
		if pointer<0 and e.device!=InputEvent.DEVICE_ID_EMULATION:
			if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
				_cursor(e.position,"start" if e.pressed else "end")
			elif e is InputEventMouseMotion:_cursor(e.position,"move")
	elif e is InputEventKey:
		if e.pressed and not e.echo:
			match e.keycode:
				KEY_ESCAPE:_act("cancel")
				KEY_ENTER,KEY_KP_ENTER:_act("save")
				KEY_SPACE:_act("walk")
				KEY_A,KEY_LEFT:_act("left")
				KEY_D,KEY_RIGHT:_act("right")
				KEY_TAB:_tab(tab+(-1 if e.shift_pressed else 1))
				KEY_1,KEY_2,KEY_3,KEY_4:_tab(e.keycode-KEY_1)
				KEY_Z:_act("zoom")
				KEY_R:_act("random")
	else:return
	if is_inside_tree():get_viewport().set_input_as_handled()

func _box(x,y,w,h,c,r=18,edge=0,line=INK):
	var key=[c,r,edge,line]
	if not styles.has(key):
		var style=StyleBoxFlat.new()
		style.bg_color=c
		style.set_corner_radius_all(r)
		style.set_border_width_all(edge)
		style.border_color=line
		styles[key]=style
	draw_style_box(styles[key],Rect2(x,y,w,h))

func _txt(s,x,y,n,col=INK,bold=false):
	var p=Vector2(round(x-FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x*.5),round(y+(FONT.get_ascent(n)-FONT.get_descent(n))*.5))
	if bold:draw_string_outline(FONT,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,n,2,col)
	draw_string(FONT,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,n,col)

func _circle(x,y,r,c):draw_circle(Vector2(x,y),r,c,true,-1.,true)
func _ellipse(x,y,rx,ry,c,angle=0.):
	draw_set_transform(Vector2(x,y),angle,Vector2(rx,ry))
	draw_circle(Vector2.ZERO,1.,c)
	draw_set_transform(Vector2.ZERO)

func _petal(x,y,r,c):
	for i in 6:
		var a=i*TAU/6
		_circle(x+cos(a)*r*.56,y+sin(a)*r*.56,r*.47,c)
	_circle(x,y,r*.39,GOLD)

func _button(key,title,x,y,w,h,selected=false,n=23):
	zones[key]=Rect2(x,y,w,h+3)
	var edge=NEAR_BLACK if selected else RIM
	var fill=GREEN if selected else WHITE
	_box(x,y+4,w,h,edge,18)
	if held==key:y+=4
	if hot==key:fill=fill.lightened(.12) if selected else Color("ffe6ad")
	_box(x,y,w,h,fill,18,2,edge)
	_txt(title,x+w*.5,y+h*.5,n,WHITE if selected else INK,selected)

func _backdrop():
	draw_rect(Rect2(0,0,1280,800),NEAR_BLACK)
	for i in 24:
		var x=i*56-12
		draw_rect(Rect2(x,0,31,800),Color("1c4a40"))
		for y in range(4,801,60):
			_circle(x+17,y+(i%2)*30,6,Color("4d806a"))
	_box(38,31,1205,749,Color("704734"),39)
	_box(38,21,1205,749,PAPER,39,5,Color("af7745"))
	_box(50,33,1181,725,Color.TRANSPARENT,31,2,THREAD)
	draw_line(Vector2(604,67),Vector2(604,722),THREAD,3)
	for y in range(67,723,22):_circle(604,y,3,RIM)

func _mirror():
	var x=327
	_txt("海风试衣镜",x,73,36,INK,true)
	for side in [-1,1]:
		_petal(x+side*134,74,15,Color("d66b42"))
		_ellipse(x+side*161,69,13,5,GREEN,-side*.45)
		_ellipse(x+side*159,82,10,4,MOSS,side*.27)
	_box(69,107,516,528,Color("c8e8d5"),38,5,RIM)
	_box(82,120,490,502,Color.TRANSPARENT,29,2,Color("edf6d7"))
	# A recessed arched alcove and wooden display dais behind the live character.
	_circle(x,344,217,Color("fef3c9"))
	_box(110,344,434,199,Color("fef3c9"),2)
	for side in [-1,1]:
		for i in 6:
			var y=534-i*27
			var q=x+side*(213-abs(i-3)*5)
			_ellipse(q,y,12,29,Color("75ad88") if i%2==0 else Color("4d9478"),side*(.63 if i%2==0 else -.51))
		_petal(x+side*208,368,17,WHITE)
		_petal(x+side*200,434,14,Color("f59062"))
		_petal(x+side*211,499,20,WHITE)
	_ellipse(x,571,223,50,Color("87b395"))
	_ellipse(x,564,207,46,Color("aa6946"))
	_ellipse(x,551,207,44,Color("dfa468"))
	_ellipse(x,547,205,44,Color("f9d08c"))
	_ellipse(x,549,178,36,Color("ca8a54"))
	_ellipse(x,547,175,34,Color("fce0a8"))
	_ellipse(x,563,84,19,Color("ad795d66"))
	draw_texture_rect(view.get_texture(),WINDOW,false)
	zones["mirror"]=WINDOW
	_box(208,590,238,37,NEAR_BLACK,18)
	_txt("左右拖动，旋转查看",327,608,18,WHITE)
	_button("left","左转",76,659,95,65,false,22)
	_button("walk","停下来" if walking else "走一走",181,659,136,65,walking,22)
	_button("zoom","看全身" if portrait else "看近景",328,659,136,65,portrait,22)
	_button("right","右转",475,659,103,65,false,22)

func _hat(id,x,y):
	match id:
		0:
			_circle(x,y-1,17,Color("d79533"))
			_ellipse(x,y+8,32,10,Color("e6a244"))
			_ellipse(x,y+6,32,8,Color("ffd270"))
			_box(x-18,y,36,8,Color("bf4927"),4)
			_petal(x+11,y+2,8,WHITE)
		1:
			_circle(x,y-2,18,GREEN)
			_ellipse(x+6,y+7,24,6,NEAR_BLACK)
			_circle(x+3,y-5,7,WHITE)
			_circle(x+3,y-4,4,RED)
		2:
			_ellipse(x,y-2,24,16,Color("b6394e"),-.2)
			_ellipse(x,y+8,20,6,Color("862840"),-.18)
			_ellipse(x-4,y-17,4,6,RED,-.5)
			_petal(x+13,y-5,6,GOLD)
		3:
			for k in 8:
				_petal(x+cos(k*PI*.25)*20,y+sin(k*PI*.25)*13,8,[WHITE,Color("ff987a"),GOLD][k%3])
		4:
			draw_arc(Vector2(x,y),16,0,TAU,36,MOSS,3,true)
			draw_line(Vector2(x+12,y-12),Vector2(x-12,y+12),MOSS,3,true)

func _specs(id,x,y):
	if id==0:
		_hat(4,x,y)
		return
	var c=Color(Parts.COLOR.specs[id])
	for side in [-1,1]:
		if id==3:_box(x+side*17-13,y-11,26,22,WHITE,7,4,c)
		else:draw_arc(Vector2(x+side*17,y),13,0,TAU,32,c,4,true)
	draw_line(Vector2(x-4,y-3),Vector2(x+4,y-3),c,4,true)

func _sample(key,i,x,y):
	var col=Color(Parts.COLOR[key][i])
	_circle(x,y+2,31,RIM)
	_circle(x,y,31,WHITE)
	_circle(x,y,27,col)
	_ellipse(x-8,y-14,10,4,Color("ffffff55"),-.43)
	if key=="eyes":
		_circle(x,y,15,Color("31231e"))
		_circle(x-6,y-6,5,WHITE)
	if key=="bag":
		_box(x-17,y-13,34,30,col.darkened(.24),7,2,col.darkened(.42))
		_box(x-17,y-13,34,16,col.lightened(.07),6)
		_circle(x,y+3,4,GOLD)

func _options(key,y):
	var options=Parts.CHOICES[key]
	var current=draft[key]
	_txt(Parts.NAMES[key],687,y,25,INK,true)
	_txt(options[current],1123,y,21,MOSS)
	draw_line(Vector2(752,y+2),Vector2(1043,y+2),THREAD,2)
	var step=562./options.size()
	for i in options.size():
		var x=632+step*i
		var cx=x+step*.5
		var code=key+":"+str(i)
		var on=i==current
		var hover=hot==code
		var h=95 if key in ["hat","specs"] else 82
		zones[code]=Rect2(x+3,y+30,step-6,h)
		var border=GREEN if on else (GOLD if hover else THREAD)
		_box(x+4,y+30,step-8,h,Color("d2ead7") if on else (Color("ffe6b0") if hover else WHITE),16,4 if on else 2,border)
		if key=="hat":
			_hat(i,cx,y+63)
			_txt(options[i],cx,y+101,19,INK)
		elif key=="specs":
			_specs(i,cx,y+63)
			_txt(options[i],cx,y+101,19,INK)
		elif key=="body":
			_txt("女性形象" if i==0 else "男性形象",cx,y+71,24,INK,on)
		else:_sample(key,i,cx,y+71)
		if on:
			_circle(x+step-15,y+44,12,GREEN)
			draw_polyline(PackedVector2Array([Vector2(x+step-21,y+44),Vector2(x+step-16,y+49),Vector2(x+step-9,y+40)]),WHITE,3,true)

func _ensembles():
	for i in KITS.size():
		var a=KITS[i]
		var y=151+i*90
		var id="kit:"+str(i)
		zones[id]=Rect2(635,y,552,80)
		var on=[draft.hat,draft.cloth,draft.top,draft.specs,draft.bag]==a.slice(2)
		_box(635,y,552,80,Color("d5efdb") if on else (Color("ffe5b5") if hot==id else WHITE),20,3,GREEN if on else THREAD)
		_hat(a[2],689,y+41)
		_txt(a[0],805,y+41,24,INK,true)
		_txt(a[1],963,y+42,19,MOSS)
		for j in 3:
			var x=1070+31*j
			_circle(x,y+40,19,WHITE)
			_circle(x,y+40,16,Color(Parts.COLOR[["cloth","top","bag"][j]][a[[3,4,6][j]]]))

func _draw():
	zones.clear()
	_backdrop()
	_mirror()
	for i in 4:_button("tab:"+str(i),LABELS[i],636+i*140,61,130,60,tab==i)
	if tab==3:_ensembles()
	else:
		for i in 3:_options(PAGES[tab][i],174+i*154)
	var hint=["上衣配色与丝带、围巾等配饰相呼应","男女形象可随时切换，登记资料保持不变","试背不同颜色的背包时会自动转身","只更换穿搭，保留你的形象、发色和肤色"][tab]
	_txt(notice if notice_time>0 else hint,910,624,21,RED if notice_time>0 else MOSS)
	_button("cancel","取消",636,659,105,65,false,21)
	_button("reset","还原",751,659,105,65,false,21)
	_button("random","随机搭配",866,659,138,65,false,21)
	_button("save","保存穿搭",1014,659,172,65,true,24)
