extends Control
## A single turntable, five families. Display consent is separate from registry
## membership. The host saves only after the player accepts the finished shelf.
signal finished(result)
var game
var review=false
const FONT=preload("res://NotoFarm.ttf")
const Art=preload("res://boat_stub_art.gd")
const Rig=preload("res://bowl_shelf_rig.gd")
const EXIT=Rect2(1084,25,145,64)
const NEXT=Rect2(871,650,327,90)
const BACK=Rect2(605,653,235,84)
const CENTER=Vector2(339,405)
const FREE=-5
const ORDER=[1,0,3,4,2]
const REG=preload("res://river_registry.gd")
const NAMES=REG.NAMES
var labels=0
var linked=false
const QUOTES=[
	"把名字写上吧。石阶那头有人认得我。",
	"留尾鱼就行。我娘认得鳞上的白点。",
	"这回，把我的名字和芦花放在一起。",
	"留个月牙吧。字我只想写在名册里。",
	"请写顾叔。码头上都这么叫我。"]
const INK=Color("163f39")
const DEEP=Color("113832")
const HONEY=Color("ffd17b")
const CREAM=Color("fff1d4")
const RUST=Color("9a4123")
const JADE=Color("206256")
var phase="press"
var age=0.
var elapsed=0.
var choices=-1
var closed=false
var count=0
var mistakes=0
var day=1
var keyboard=false
var selected=0
var focus=-1
var note=""
var until=0.
var held=FREE
var action=""
var target=-1
var down=Vector2.ZERO
var hand=Vector2.ZERO
var turn_start=0.
var tilt_start=0.
var yaw=[0.,0.,0.,0.,0.]
var tilt=[0.,0.,0.,0.,0.]
var order=ORDER.duplicate()
var a=Art.new()
var rig=Rig.new()
var stage=SubViewport.new()
var overlay=Control.new()
var under=Control.new()
var dark=Color("3e2119")
var boxes={}
var lite=false

func _ready():
	size=Vector2(1280,800)
	mouse_filter=MOUSE_FILTER_STOP
	focus_mode=FOCUS_ALL
	var saved={}
	if game:
		day=int(game.day)
		lite=bool(game.get("mobile_ui"))
		var reg=game.story.get("register",{})
		saved=reg.get("bowls",{})
		order=REG.sequence(reg.get("drawer",{}),ORDER)
		linked=reg.get("drawer",{}).has("order")
	lite=lite or OS.has_feature("mobile") or OS.has_feature("web")
	if review:
		phase="done"
		count=5
		choices=clampi(int(saved.get("choice",0)),0,1)
		labels=REG.labels(saved,choices)
	var board=ColorRect.new()
	board.size=size
	board.mouse_filter=Control.MOUSE_FILTER_IGNORE
	board.material=Art.mat(Art.TABLE)
	add_child(board)
	under.size=size
	under.mouse_filter=MOUSE_FILTER_IGNORE
	under.draw.connect(_base)
	add_child(under)
	stage.size=Vector2i(1024,640) if lite else Vector2i(1280,800)
	stage.world_3d=World3D.new()
	stage.msaa_3d=Viewport.MSAA_DISABLED if lite else Viewport.MSAA_2X
	stage.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	stage.transparent_bg=true
	stage.gui_disable_input=true
	add_child(stage)
	stage.add_child(rig)
	rig.build(lite)
	var scene=TextureRect.new()
	scene.texture=stage.get_texture()
	scene.size=size
	scene.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	scene.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(scene)
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.size=size
	overlay.draw.connect(_front)
	add_child(overlay)
	_sync(0.)
	grab_focus()

func seal(i):
	return Vector2([776.,948.,1120.,863.,1036.][i],348 if i<3 else 487)
func choice_rect(i):
	return Rect2(98+559*i,643,525,99)
func wanted():
	return order[mini(count,4)]
func slot(i):
	return Vector2(183+229*i,686)
func display_at(i):
	return Vector2(176+232*i,310)
func stamped(i):
	return order.find(i)<count

func _sound(id,db=-15.,speed=1.):
	if game and game.get("sounds")!=null:game.sounds.play(id,db,speed)

func _change(p):
	_reset()
	age=0.
	phase=p
	under.queue_redraw()
	overlay.queue_redraw()

func _process(dt):
	if closed or not is_visible_in_tree():return
	dt=minf(.09,dt)
	elapsed+=dt
	age+=dt
	match phase:
		"impress":
			if age>=.69:
				yaw[wanted()]=0.
				tilt[wanted()]=0.
				count+=1
				selected=0
				for i in 5:
					if not stamped(i):selected=i;break
				_change("display" if count==5 else "press")
		"arrange":
			if age>=.38:_change("done")
	_sync(dt)
	overlay.queue_redraw()

func _sync(dt):
	var workshop=phase in ["press","impress"]
	for i in 5:
		if action!="spin" or target!=i:
			tilt[i]=move_toward(tilt[i],0.,dt*3.45)
		if not workshop:
			var grow=1. if phase!="display" else smoothstep(.0,.45,age)
			var at=slot(i).lerp(display_at(i),grow)
			var r=lerpf(62.,105.,grow)
			rig.set_pot(i,at,r,.52+tilt[i],yaw[i]+.092*sin(elapsed*.39+i),1.)
		elif stamped(i):
			rig.set_pot(i,slot(i),63.,.48,yaw[i],1.)
		elif i==wanted():
			var step=0. if phase=="press" else smoothstep(.26,.69,age)
			var depth=0. if phase=="press" else sin(PI*smoothstep(0.,.27,age))
			var size_factor=1. if count==0 or phase=="impress" else lerpf(.83,1.,smoothstep(0.,.19,age))
			var radius=lerpf(232.*size_factor,63.,step)
			var hit=0. if phase=="press" else smoothstep(.032,.136,age)
			var angle=lerpf(-.96+.042*sin(elapsed*1.4)+tilt[i],.48,step)
			var turn=yaw[i]+.073*sin(elapsed*.75)
			if phase=="impress":turn=lerpf(turn,roundf(turn/TAU)*TAU,smoothstep(.0,.19,age))
			var center=CENTER-Vector2(0.,maxf(48.,radius*.369*cos(angle))-depth*8.)
			rig.set_pot(i,center.lerp(slot(i),step),radius,angle,turn,hit)
		else:rig.pots[i].visible=false

func _finish(ok):
	if closed:return
	closed=true
	_reset()
	set_process(false)
	set_process_input(false)
	stage.render_target_update_mode=SubViewport.UPDATE_DISABLED
	if has_focus():release_focus()
	var result={}
	if ok and not review and phase=="done" and count==5 and choices in [0,1]:
		result={"day":day,"choice":choices,"misses":mistakes,"homes":count,"labels":labels & REG.MASK}
	finished.emit(result)

func _press(i):
	if phase!="press" or i<0 or i>=5 or stamped(i):return
	selected=i
	if i!=wanted():
		mistakes+=1
		note="碗上的纹样不一样。再看看"+a.NAMES[wanted()]+"号的印。"
		until=elapsed+3.
		_sound("foot",-12.,.7)
		return
	until=0.
	_sound("ding",-12.,.77+i*.08)
	_change("impress")

func _choose(i):
	if phase!="display":return
	choices=i
	labels=REG.MASK if i==0 else 0
	focus=-1
	_sound("coin")
	_change("arrange")

func _toggle(i):
	if review or phase!="done":return
	focus=i
	if NAMES[i]=="":
		_sound("foot",-18.,.8)
		return
	labels=(labels ^ (1<<i)) & REG.MASK
	choices=0 if labels else 1
	_sound("ding",-18.,1.+i*.05)

func _inspect(i):
	focus=i if focus!=i else -1
	_sound("seed",-18.,.74+i*.11)

func _reset():
	held=FREE
	action=""
	target=-1

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:_reset()
	elif what==NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():_reset()
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():_finish(false)

func _input(e):
	if closed or not is_visible_in_tree():return
	if e is InputEventKey:
		if e.pressed and (not e.echo or e.keycode in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]):
			keyboard=true
			_key(e.keycode)
		get_viewport().set_input_as_handled()
		return
	if not (e is InputEventMouseButton or e is InputEventMouseMotion or e is InputEventScreenTouch or e is InputEventScreenDrag):return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
	var id=e.index if e is InputEventScreenTouch or e is InputEventScreenDrag else -1
	get_viewport().set_input_as_handled()
	if held!=FREE and held!=id:return
	if e is InputEventScreenTouch and e.canceled:_reset();return
	var p=get_global_transform_with_canvas().affine_inverse()*e.position
	if e is InputEventScreenDrag or e is InputEventMouseMotion:_move(id,p)
	elif e.pressed:
		keyboard=false
		_down(id,p)
	else:_up(id,p)

func _key(k):
	if k==KEY_ESCAPE:_finish(false);return
	if held!=FREE:return
	var ok=k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E]
	if phase=="press":
		if k in [KEY_A,KEY_D]:yaw[wanted()]+=.171*(-1 if k==KEY_A else 1)
		if k>=KEY_1 and k<=KEY_5:_press(k-KEY_1)
		if k in [KEY_LEFT,KEY_RIGHT]:
			for j in 5:
				selected=posmod(selected+(-1 if k==KEY_LEFT else 1),5)
				if not stamped(selected):break
		if ok:_press(selected)
	elif phase=="display":
		if k in [KEY_1,KEY_LEFT]:_choose(0)
		elif k in [KEY_2,KEY_RIGHT]:_choose(1)
		elif ok:_choose(0)
	elif phase=="done":
		if k>=KEY_1 and k<=KEY_5:_inspect(k-KEY_1)
		elif k==KEY_N and focus>=0:_toggle(focus)
		elif k==KEY_R and not review:_change("display")
		elif k in [KEY_LEFT,KEY_RIGHT]:_inspect(posmod(focus+(-1 if k==KEY_LEFT else 1),5))
		elif k in [KEY_A,KEY_D]:yaw[maxi(focus,0)]+=.171*(-1 if k==KEY_A else 1)
		elif ok:_finish(true)

func _down(id,p):
	if held!=FREE:return
	held=id
	down=p
	hand=p
	if EXIT.has_point(p):action="exit";return
	if phase=="press":
		if p.distance_to(CENTER+Vector2.UP*75)<254.:
			target=wanted()
			action="spin"
		else:
			for i in 5:
				if not stamped(i) and p.distance_to(seal(i))<76:
					target=i
					action="seal"
					selected=i
					break
	elif phase in ["display","done"]:
		if phase=="done" and NEXT.has_point(p):action="accept";return
		if phase=="done" and not review and BACK.has_point(p):action="again";return
		if phase=="display":
			for i in 2:
				if choice_rect(i).has_point(p):action="choose";target=i;return
		for i in 5:
			if Rect2(display_at(i)-Vector2(111,112),Vector2(222,290)).has_point(p):
				action="spin"
				target=i
				break
	if action=="spin":
		turn_start=yaw[target]
		tilt_start=tilt[target]

func _move(id,p):
	if held!=id:return
	hand=p
	if action=="spin":
		var d=p-down
		yaw[target]=turn_start+d.x*.013
		var rest=-.96 if phase=="press" else .52
		tilt[target]=clampf(tilt_start-d.y*.009,-1.47-rest,1.47-rest)

func _up(id,p):
	if held!=id:return
	_move(id,p)
	var what=action
	var i=target
	_reset()
	match what:
		"exit":
			if EXIT.has_point(p):_finish(false)
		"seal":
			if p.distance_to(seal(i))<=65. or p.distance_to(CENTER)<183.:_press(i)
		"spin":
			if p.distance_to(down)<11.:
				if phase=="done" and not review and down.y>=394:_toggle(i)
				elif phase=="press":yaw[i]+=.65
				else:_inspect(i)
		"choose":
			if choice_rect(i).has_point(p):_choose(i)
		"accept":
			if NEXT.has_point(p):_finish(true)
		"again":
			if BACK.has_point(p):_change("display")

func _box(x,y,w,h,col,r=0):
	if r<=0:
		a.box(x,y,w,h,col)
		return
	var key=Vector2i(Color(col).to_rgba32(),r)
	if not boxes.has(key):
		var sb=StyleBoxFlat.new()
		sb.set_corner_radius_all(r)
		sb.bg_color=Color(col)
		boxes[key]=sb
	a.c.draw_style_box(boxes[key],Rect2(x,y,w,h))

func _ellipse(x,y,rx,ry,c):
	a.c.draw_set_transform(Vector2(x,y),0.,Vector2(1.,float(ry)/rx))
	a.dot(0,0,rx,c)
	a.c.draw_set_transform(Vector2.ZERO)

func _engrave(i,p,k,color):
	a.c.draw_set_transform(p,0.,Vector2.ONE*k)
	a.seal(i,.855,true,Color(color))
	a.label(0,23,a.NAMES[i],26,color,true,true)
	a.arc(0,0,67.5,0,PI,color,3.)
	a.arc(0,0,60.5,0,PI,color,1.4)
	a.c.draw_set_transform(Vector2.ZERO)

func _wood(x,y,w,h):
	_box(x,y+11,w,h,"260e09a0",12)
	_box(x,y,w,h,"6e3a26",11)
	_box(x,y,w,h-7,"ad643a",10)
	_box(x+1,y,w-2,h-12,"d38f53",10)
	var rng=RandomNumberGenerator.new()
	rng.seed=int(x+y*23)
	for j in 24:
		var p=x+rng.randf_range(9,w-19)
		var q=y+rng.randf_range(4,h-13)
		a.line(p,q,minf(p+rng.randf_range(22,w*.58),x+w-7),q+.2,"783b233f",1.)
	for i in [x+17,x+w-17]:a.dot(i,y+h/2-4,5.,"6f422d");a.dot(i-1,y+h/2-5,2.,"ebc17f")

func _base():
	a.c=under
	if phase in ["press","impress"]:
		# A bamboo banded turntable with a linen inlay.
		for j in 5:a.dot(348+j*2,355+j*3,274+j,"28130720")
		for j in [[0,0,278,"5e3424"],[0,-7,278,"d5864f"],[0,-9,276,"e8b375"],[0,-9,267,"984727"],[0,-9,258,"c67841"],[0,-9,251,"f1ce98"],[0,-9,244,"496d5c"]]:
			a.dot(339+j[0],342+j[1],j[2],j[3])
		for j in 60:
			var p=Vector2.from_angle(j*TAU/60.)
			under.draw_line(Vector2(339,333)+p*259.,Vector2(339,333)+p*268.,Color("efba75"),4.,true)
		# Modelled shadow under the inverted bowl.
		for j in 13:_ellipse(352+j*.6,349+j,202+j*2.3,171+j*2.1,"12231f14")
		_box(660,110,577,493,"25180f88",30)
		_box(653,100,577,493,"bf7751",30)
		_box(653,95,577,493,CREAM,30)
		_box(665,106,553,471,"e6c995",23)
		_box(667,108,549,467,CREAM,22)
		_box(648,258,593,335,dark,27)
		_box(650,253,589,335,"d09c59",28)
		_box(656,259,577,323,"714329",26)
		_box(663,266,563,309,"573524",21)
		for i in 5:
			var pt=seal(i)
			a.dot(pt.x,pt.y,69,"351e18")
			a.dot(pt.x,pt.y,63,"271812")
			a.arc(pt.x,pt.y,66,0,TAU,"b68047",2)
		_wood(51,622,1178,148)
		for i in 5:
			var p=slot(i)
			_box(p.x-105,631,211,120,"714125",15)
			_box(p.x-103,635,207,114,"603824",14)
			_ellipse(p.x,709,76,24,"3c2118")
			_ellipse(p.x,704,68,21,"bc8252")
			_ellipse(p.x,701,66,21,"f2c780")
	else:
		# Five individual alcoves with a warm backing panel.
		_box(43,126,1194,366,"321f17",24)
		for i in 5:
			var p=display_at(i)
			var x=p.x
			_box(x-112,151,224,275,"563627",27)
			_box(x-108,155,216,271,"e6c28d",25)
			_box(x-102,161,204,265,"38605b",21)
			_box(x-97,166,194,253,"254943",18)
			for j in 11:a.line(x-96,194+j*21,x+96,194+j*21,"ebce8d21",1.)
			for j in 9:a.line(x-84+j*21,168,x-84+j*21,391,"ebce8d21",1.)
			a.dot(x,277,88,"e4d39a25")
			_box(x-111,385,222,39,"b37342")
			_ellipse(x,387,90,13,"543727")
			_box(x-61,355,122,34,"402a23",10)
			_box(x-52,369,104,7,"e6b864",2)
		_wood(43,390,1194,103)
		_wood(43,111,1194,48)
	a.c=null

func _button(rect,label,strong=false,px=24):
	var p=rect.position
	var w=rect.size.x
	var h=rect.size.y
	_box(p.x,p.y+5,w,h,"32180d80",18)
	_box(p.x,p.y,w,h,HONEY if strong else JADE,18)
	a.label(rect.get_center().x,rect.get_center().y,label,px,DEEP if strong else CREAM,true,true)

func _front():
	a.c=overlay
	_box(49,23,434,67,DEEP,21)
	a.label(76,55,"一桌五只碗",30,CREAM,false,true)
	a.line(257,41,257,71,"efb85b",2)
	var caption="青瓷坡    /    沈砚" if phase in ["press","impress"] else "窑边的展架"
	a.label(281,55,caption,21,HONEY,false)
	_button(EXIT,"收起" if review else "离开",false,22)
	if phase in ["press","impress"]:_bench()
	else:_shelf()
	a.c=null

func _bench():
	var i=wanted()
	var c=seal(i)
	_box(665,23,344,60,DEEP,18)
	a.label(834,53,("按归档顺序   %d / 5" if linked else "压下船记   %d / 5")%count,24,CREAM)
	a.label(693,142,a.NAMES[i]+"号",28,JADE,false,true)
	a.label(1138,142,"可署名" if NAMES[i]!="" else "只留纹样",20,RUST,true,true)
	a.label(685,190,"「"+QUOTES[i]+"」",22,INK,false)
	a.label(693,226,"左右选印，回车压印。A 和 D 转碗。" if keyboard else "点一下船记，或把印拖到碗底。",20,RUST,false)
	for j in 5:
		var p=seal(j)
		if stamped(j):
			a.label(p.x,p.y,"已收",22,"dfbb85")
			continue
		if action=="seal" and target==j:continue
		var chosen=keyboard and selected==j
		if chosen or (j==i and (age>7. or elapsed<until)):
			a.arc(p.x,p.y,72+sin(elapsed*4.)*2.,0,TAU,HONEY,4.)
		a.dot(p.x,p.y+7,62,"321911")
		a.dot(p.x,p.y+5,61,"b26d34")
		a.dot(p.x,p.y,61,"ecc181")
		a.dot(p.x,p.y,58,"ffedbd")
		_engrave(j,p,.80,Rig.INK[j])
		if keyboard:a.label(p.x+57,p.y-45,str(j+1),19,HONEY)
	for j in 5:
		var p=slot(j)
		if not stamped(j):a.label(p.x,p.y+13,a.NAMES[j],20,INK)
		else:a.label(p.x,p.y+48,a.NAMES[j]+"号",18,CREAM)
	if action=="seal":
		a.arc(CENTER.x,CENTER.y,77+sin(elapsed*4.)*5.,0,TAU,HONEY,4.)
		a.dot(hand.x+4,hand.y+8,60,"31221877")
		a.dot(hand.x,hand.y,59,"f5cd92")
		_engrave(target,hand,.82,Rig.INK[target])
	if phase=="impress" and age<.28:
		var ease=smoothstep(.125,.28,age)
		var here=CENTER.lerp(c,ease)
		var k=1.-.4*ease
		a.dot(here.x,here.y+5.,50.*k,"38201282")
		for j in range(0,18,2):
			a.dot(here.x-j*.24,here.y-j,46.*k,"9b562e" if j not in [6,8] else "f2b354")
		a.dot(here.x-4.,here.y-18.,46.*k,"e9b364")
		a.dot(here.x-4.,here.y-18.,42.*k,"e2a252")
		_engrave(i,Vector2(here.x-4.,here.y-18.),.59*k,Rig.INK[i])
	if phase=="impress" and age<.33:
		a.arc(CENTER.x,CENTER.y,58+age*123.,0,TAU,Color(1.,.85,.56,1.-age/.33),5.)
		for j in 9:
			var ray=Vector2.from_angle(j*TAU/9.+.3)
			var u=age/.33
			var at=CENTER+ray*(73.+42.*u)
			var arm=Vector2(6.7*sin(PI*u),0.)
			for k in 2:
				overlay.draw_line(at-arm,at+arm,Color(1.,.94,.74,1.-u),2.2,true)
				arm=arm.orthogonal()
	if elapsed<until or age<4. or action=="spin":
		var label=note if elapsed<until else "转一转碗，看看釉下的图案。"
		_box(103,559,476,53,DEEP,19)
		a.label(341,585,label,20,CREAM)

func _shelf():
	for j in 5:
		var p=display_at(j)
		var shown=(labels & (1<<j))!=0 and phase!="display"
		var main=NAMES[j] if shown else a.NAMES[j]+"号"
		var marked=focus==j
		_box(p.x-88,404,176,63,HONEY if marked else INK,14)
		_engrave(j,Vector2(p.x-54,436),.39,INK if marked else CREAM)
		a.label(p.x+25,436,main,22,INK if marked else CREAM,true,true)
		if phase=="display":a.label(p.x,193,"可署名" if NAMES[j]!="" else "只留船纹",20,HONEY if NAMES[j]!="" else CREAM)
		elif shown:a.label(p.x,193,a.NAMES[j]+"号",20,HONEY)
		elif not review:a.label(p.x,193,"可署名" if NAMES[j]!="" else "只留船纹",20,HONEY if NAMES[j]!="" else CREAM)
	_box(53,518,1174,256,DEEP,27)
	var speech="「"+QUOTES[focus]+"」" if focus>=0 else "有三家愿意署名。银鱼和弦月想把名字留在名册里。"
	if phase=="display":
		a.label(103,560,"沈砚",25,HONEY,false,true)
		a.label(204,560,speech,23,CREAM,false)
		a.label(103,602,"名册里五家都登记。展架上的铭牌怎么写？",23,CREAM,false)
		_button(choice_rect(0),"三户署名，两户留船纹",true)
		_button(choice_rect(1),"五只碗都留船纹")
	else:
		var title=REG.summary(labels)
		a.label(102,570,title,30,HONEY,false,true)
		var help="五户都已登记。点碗听原话，拖动可转碗，点铭牌单独换字。"
		if review:help="五户都已登记。点碗听原话，拖动可转碗。"
		elif keyboard:help="数字键选碗，N 切换铭牌。银鱼和弦月只留船纹。"
		a.label(102,612,speech if focus>=0 else help,22,CREAM,false)
		if focus>=0 and not review:a.label(102,688,"只留船纹，按本人意愿不署名。" if NAMES[focus]=="" else "点铭牌或按 N 换回船纹或名字。",21,HONEY,false)
		if not review:_button(BACK,"换一种摆法")
		_button(NEXT,"合上手账" if review else "钉好铭牌",true,26)

