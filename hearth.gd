extends Control
signal closed(destination:String,recipe:int)
const Table=preload("res://hearth_table.gd")
const Fire=preload("res://hearth_fire.gd")
const Art=preload("res://life_art.gd")
const FONT=preload("res://NotoFarm.ttf")
const BAY=Color("164640")
const TEAL=Color("177566")
const INK=Color("283e38")
const PAPER=Color("fff3da")
const PALE=Color("fffaf0")
const RULE=Color("e4c89e")
const HAZE=Color("e9dec4")
const RED=Color("b0462a")
const MUTE=Color("715d4b")
const COIN=Color("ffd574")
const RUST=Color("c85932")
const LEAF=Color("d7edc6")
const VIEW=Rect2(36,120,800,534)
const TITLE=["胡萝卜包","橘子酱","香草汤","番茄汤","莓果包","金瓜包"]
const SEASONING=["carrot","orange","herb","tomato","berry","pumpkin"]
const THEME=[Color("ffd5a4"),Color("ffdda1"),Color("d6eac0"),Color("ffd6c8"),Color("ffd4d4"),Color("ffe2ab")]
var game
var initial=-1
var place="farm"
var origin=""
var fire=Fire.new()
var scene
var table
var chair=-1
var history=false
var viewport
var sound
var goods={}
var zones={}
var hot=""
var pressed=""
var modal=""
var basket=[]
var cart_day=0
var day=0
var result={}
var chosen=0
var note=""
var note_left=0.
var warn=false
var pointer=-9
var second=-9
var key_fire=false
var key_turn=false
var pos=Vector2.ZERO
var last_angle=0.
var on_rim=false
var left=0.
var cooldown=0.
var done=false
var shots={}
var clock=0.
var pc=false
var guide_id=""
var style_cache={}

func _ready():
	size=Vector2(1280,800)
	mouse_filter=Control.MOUSE_FILTER_STOP
	process_mode=Node.PROCESS_MODE_ALWAYS
	pc=not game.mobile_ui and not OS.has_feature("mobile")
	for row in Table.Goods.LIST:goods[row[0]]=row
	var small=game.compact or int(game.story.get("render",0))==1
	viewport=SubViewport.new()
	viewport.size=Vector2i(600,400) if small else Vector2i(800,534)
	viewport.world_3d=World3D.new()
	viewport.handle_input_locally=false
	viewport.gui_disable_input=true
	viewport.msaa_3d=Viewport.MSAA_DISABLED if small else Viewport.MSAA_2X
	add_child(viewport)
	scene=preload("res://hearth_scene.gd").new()
	viewport.add_child(scene)
	scene.setup(small)
	scene.set_day(game.day,game.clock)
	sound=preload("res://hearth_sound.gd").new()
	add_child(sound)
	sound.setup(game)
	day=game.day
	_pick(initial if initial in range(6) else Table.suggest(game),false)

func _pick(i,click=true):
	_end_dinner()
	if i not in range(6):return
	fire.begin(i)
	fire.phase="preview"
	note_left=0.
	result={}
	modal=""
	if click:_sound("paper")
	_reset()
	_render(0.)

func _render(dt):
	if done:return
	var state=fire.state()
	if fire.phase=="served":state.phase="plate"
	if table:table.step(dt)
	else:scene.step(dt,state)
	if sound and modal!="pause":
		sound.step(dt,state)
		for key in fire.bells:_sound(key)
	fire.bells.clear()
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	queue_redraw()

func _sound(key):
	if sound:sound.cue(key)

func _notice(text,bad=false):
	note=text
	warn=bad
	note_left=3.3
	queue_redraw()

func _reset():
	pointer=-9
	second=-9
	pressed=""
	key_fire=false
	key_turn=false
	on_rim=false
	zones.clear()
	queue_redraw()

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		if done or not is_node_ready():return
		_reset()
		if fire.phase in ["prep","cook"]:modal="pause"

func _process(delta):
	if done:return
	var dt=minf(.1,delta)
	clock+=dt
	var pending=note_left>0.
	note_left=maxf(0.,note_left-dt)
	cooldown=maxf(0.,cooldown-dt)
	if modal!="":
		if pending:queue_redraw()
		return
	var old=fire.phase
	fire.advance(dt,pressed=="fan" or key_fire or second!=-9,pressed=="spoon" or key_turn)
	if old!=fire.phase:
		_reset()
		cooldown=.38
	left+=dt
	if left>=.032 or old!=fire.phase:
		_render(left)
		left=0.

func _finish(dest=""):
	if done:return
	done=true
	_reset()
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	closed.emit(dest,fire.recipe)

func _back():
	if modal!="":
		modal=""
		_reset()
	elif fire.phase in ["prep","cook","plate"]:
		modal="pause"
		if sound:sound.silence()
		_reset()
	elif history or fire.phase=="served":_pick(fire.recipe)
	else:_finish()

func _serve(host):
	if fire.phase!="plate" or cooldown>0.:return
	var order=Table.serve(game,fire.recipe,fire.score,host,day)
	if order.error!="":
		_notice(order.error,true)
		return
	result=order
	if host:_dinner(false)
	fire.phase="served"
	fire.flash=0.
	note_left=0.
	_reset()
	_sound("paper" if host else "bell")
	cooldown=.22
	_render(0.)

func _pin(i):
	if Table.set_pin(game,i):
		_notice("集市已为这道菜留出一份用料" if i>=0 else "已解除集市留料")
		_sound("paper")
	else:_notice("没能保存，保留原来的清单",true)

func _do(k):
	if done:return
	var i=fire.recipe
	var r=Table.RECIPES[i]
	if k in ["back","resume","return"]:_back();return
	if table and modal=="":
		if k=="all":
			chair=-1
			table.set_focus(-1)
			queue_redraw()
			return
		if k.begins_with("seat"):
			chair=int(k.right(1))
			table.set_focus(chair)
			_sound("paper")
			queue_redraw()
			return
		if k=="dine_view":
			var best=125.
			var person=-1
			for number in Table.seats(game):
				var length=(pos-VIEW.position).distance_to(table.at(number))
				if length<best:
					person=number
					best=length
			chair=person if person!=chair else -1
			table.set_focus(chair)
			queue_redraw()
			return
		if k=="cook_for" and chair>=0:
			_pick(Table.data(game).stories[chair].dish)
			return
		if k in ["album","replay"]:
			chosen=chair if chair>=0 else Table.fav(game)
			modal="letters"
			_reset()
			return
	if modal!="":
		match modal:
			"cart":
				if k=="pay":
					var error=Table.buy(game,i,basket,cart_day)
					if error=="":
						modal=""
						_notice("食材已放入背包，支出已记入集市流水")
						_sound("paper")
					else:_notice(error,true)
			"pause":
				if k=="retry":_pick(i)
			"source":
				if k=="go":
					if Table.pin(game)!=i and not Table.set_pin(game,i):
						_notice("没能保存清单，请重试",true)
						return
					_finish("source/"+guide_id)
			"letters":
				if k=="prev":chosen=posmod(chosen-1,6)
				elif k=="next":chosen=(chosen+1)%6
				elif k=="guest":_pick(Table.LETTERS[chosen][2])
				elif k=="visit_table":
					if table:
						chair=-1
						table.set_focus(-1)
					else:_dinner(true)
					modal=""
				_sound("paper")
		_reset()
		return
	if history:return
	if fire.phase=="preview":
		if k.begins_with("dish"):_pick(int(k.right(1)));return
		if k.begins_with("find/"):
			guide_id=k.substr(5)
			modal="source"
		match k:
			"pin":_pin(-1 if Table.pin(game)==i else i)
			"letters":
				chosen=Table.fav(game)
				modal="letters"
				_sound("paper")
			"fav":_pick(Table.fav(game))
			"cart":
				basket=Table.purchases(game,i)
				cart_day=game.day
				if Table.price(basket)>0:modal="cart"
			"start":
				if not Table.purchases(game,i).is_empty():return
				day=game.day
				fire.begin(i)
				note_left=0.
				_render(0.)
			"quick":_finish("quick")
			"shop":_finish("market")
	elif fire.phase=="prep":
		if k=="stroke":_stroke_prep()
	elif fire.phase=="cook":
		if k=="turn":
			fire.rotate_pan()
			queue_redraw()
			return
	elif fire.phase=="plate":
		if k=="carry" or k=="share":_serve(k=="share")
	elif fire.phase=="served" and cooldown<=0.:
		if k=="again":_pick(i)
		elif k=="letter":
			chosen=result.person
			modal="letters"
		elif k=="mine":_finish("mine")
		elif k=="sell":_finish("sell/"+r[0])
		elif k=="leave":_finish()
	_reset()

func _stroke_prep():
	var was=fire.phase
	fire.prep()
	if was!=fire.phase:_reset()
	_render(0.)

func _hit(pt):
	for key in zones:
		if zones[key].has_point(pt):return key
	return ""

func _centre():
	return VIEW.position+scene.centre()

func _gesture(pt,first):
	if fire.phase=="prep" and not fire.completing:
		var target=_centre()+fire.point()
		if pt.distance_to(target)<51. or (not first and Geometry2D.get_closest_point_to_segment(target,pos,pt).distance_to(target)<34.):
			_stroke_prep()
	elif fire.phase=="cook" and not fire.baking():
		var v=(pt-_centre())/Vector2(1.,.84)
		if v.length()>42. and v.length()<232.:
			var angle=v.angle()
			if on_rim and not first:fire.stir(angle_difference(last_angle,angle))
			last_angle=angle
			on_rim=true
		else:on_rim=false
	pos=pt

func _keys(e):
	var key=e.keycode
	if e.echo:return
	if not e.pressed:
		if key==KEY_SPACE:key_fire=false
		if key==KEY_D:key_turn=false
		return
	pc=true
	if key in [KEY_ESCAPE,KEY_P]:
		_back()
		return
	if modal!="":
		if key==KEY_LEFT:_do("prev")
		if key==KEY_RIGHT:_do("next")
		if key in [KEY_ENTER,KEY_KP_ENTER]:_do({"cart":"pay","letters":"guest","pause":"back","source":"go"}[modal])
		return
	if table and key in [KEY_LEFT,KEY_RIGHT,KEY_UP]:
		var which=posmod(chair+(-1 if key==KEY_LEFT else 1),Table.seats(game))
		_do("all" if key==KEY_UP else "seat"+str(which))
		return
	if history:return
	match fire.phase:
		"preview":
			if key in [KEY_LEFT,KEY_RIGHT]:_pick(posmod(fire.recipe+(-1 if key==KEY_LEFT else 1),6))
			elif key>=KEY_1 and key<=KEY_6:_pick(key-KEY_1)
			elif key==KEY_F:_do("pin")
			elif key in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:_do("start" if Table.purchases(game,fire.recipe).is_empty() else "cart")
		"prep":
			if key in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:_stroke_prep()
		"cook":
			if key==KEY_SPACE:key_fire=true
			if key==KEY_D:
				if fire.baking():fire.rotate_pan()
				else:key_turn=true
		"plate":
			if key==KEY_H:_serve(true)
			if key in [KEY_ENTER,KEY_KP_ENTER]:_serve(false)
		"served":
			if key in [KEY_ENTER,KEY_KP_ENTER]:_pick(fire.recipe)

func _input(e):
	if done:return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		_keys(e)
		return
	var mouse=e is InputEventMouse
	var touch=e is InputEventScreenTouch or e is InputEventScreenDrag
	if not mouse and not touch:return
	if mouse and e.device==InputEvent.DEVICE_ID_EMULATION:return
	get_viewport().set_input_as_handled()
	if touch:pc=false
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
	var id=-1 if mouse else e.index
	var key=_hit(e.position)
	if e is InputEventMouseMotion or e is InputEventScreenDrag:
		if mouse:hot=key
		if pointer==id and pressed=="board":_gesture(e.position,false)
		if pointer==id and pressed in ["fan","spoon"] and key!=pressed:pressed=""
		if id==second and key!="fan":second=-9
		queue_redraw()
		return
	if e.pressed:
		if pointer!=-9:
			if id!=pointer and second==-9:
				if key=="fan" and pressed in ["board","spoon"]:second=id
				elif pressed=="fan" and key in ["board","spoon","turn"]:
					second=pointer
					pointer=id
					pressed=key
					if key=="board":_gesture(e.position,true)
			return
		if key=="" or id==second:return
		pointer=id
		pressed=key
		if key=="board":_gesture(e.position,true)
	elif id==second:second=-9
	elif id==pointer:
		var ok=key==pressed and not (touch and e.canceled)
		pressed=""
		on_rim=false
		pointer=-9
		if key=="dine_view":pos=e.position
		if ok and key not in ["board","fan","spoon",""]:_do(key)
	queue_redraw()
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


func _button(k,x,y,w,h,text,tone=BAY,ink=PALE,sz=23):
	zones[k]=Rect2(x,y,w,h)
	var down=k==pressed or (k=="fan" and (key_fire or second!=-9)) or (k=="spoon" and key_turn)
	var color=tone.lightened(.08) if hot==k else tone
	_card(x,y+4,w,h,tone.darkened(.25),19)
	_card(x,y+(4 if down else 0),w,h,color,19)
	_text(x+9,y+h*.5+(4 if down else 0),w-18,text,sz,ink,true,true)

func _person(i,x,y,w):
	if not shots.has(i):
		var a=[0,1,6,3,5,11,4,7,8,9,10,2][i]
		var tex=AtlasTexture.new()
		tex.atlas=load("res://people1.png" if a<6 else "res://people2.png")
		var unit=tex.atlas.get_size()/Vector2(3,2)
		tex.region=Rect2(Vector2(a%3,a/3%2)*unit+Vector2.ONE*4,unit-Vector2.ONE*8)
		shots[i]=tex
	draw_texture_rect(shots[i],Rect2(x,y,w,w),false)

func _paragraph(x,y,w,s,sz,col=INK):
	draw_multiline_string(FONT,Vector2(x,y+sz),s,HORIZONTAL_ALIGNMENT_LEFT,w,sz,5,col)

func _sprig(x,y,c):
	for j in 3:
		_leaf(x,y,-.72+j*.64,18.+(j%2)*7.,c)

func _rank(x,y,n,sz):
	for i in 3:
		var c=RUST if i<n else Color("dfcfac")
		var cx=x+sz*2.53*i
		var pts=PackedVector2Array()
		for j in 10:pts.append(Vector2(cx,y)+Vector2.from_angle(-PI*.5+PI*j/5.)*sz*(1. if j%2==0 else .52))
		draw_colored_polygon(pts,c)

func _title():
	draw_rect(Rect2(0,0,1280,800),Color("174743"))
	for i in 32:
		var tint=Color("30625a") if i%2==0 else Color("25584f")
		draw_rect(Rect2(i*40,81,40,719),tint)
	draw_rect(Rect2(0,0,1280,91),BAY)
	draw_rect(Rect2(0,88,1280,4),Color("bf8d4c"))
	# Enamel cloche and two leaves.
	_dot(65,46,32,COIN)
	_dot(65,48,16,BAY)
	_dot(65,30,4,BAY)
	_stroke(43,54,87,54,8,COIN)
	_stroke(46,54,84,54,4,BAY)
	_stroke(54,60,76,60,3,BAY)
	_text(114,46,214,"风栖小灶",34,PALE,false,true)
	_text(321,46,245,("第 %d 天    ·    "%game.day)+("家里的灶台" if place=="house" else "随身食谱"),21,Color("c5e2cb"))
	if history:
		_button("replay",578,17,246,54,"重读餐桌来信",Color("46785d"),PALE,21)
	elif fire.phase=="preview":
		_button("letters",578,17,246,54,"第六把椅子    %d/6"%Table.seats(game),Color("46785d"),PALE,21)
		_coin(873,45,16)
		_text(901,46,139,"%d 金"%game.gold,24,COIN)
	else:
		names("备料" if fire.phase=="prep" else ("烘烤" if fire.baking() else "慢煮") if fire.phase=="cook" else "上桌")
	var back="回到食谱" if history else "暂停" if fire.phase in ["prep","cook"] else ("返回" if fire.phase in ["plate","served"] else ("回到屋里" if place=="house" else ("回到集市" if origin=="market" else "离开")))
	_button("back",1068,16,177,54,back,PAPER,BAY,22)

func names(active):
	for k in 3:
		var x=594+k*137
		var title=["备料","烘烤" if fire.baking() else "慢煮","上桌"][k]
		if title==active:_card(x-16,19,121,54,Color("386e60"),27)
		_text(x-11,46,109,"%d   "%(k+1)+title,21,COIN if title==active else Color("b6d1bd"),true,true)

func _draw():
	if done:return
	zones.clear()
	_title()
	_card(24,109,824,560,Color("153d35"),20)
	_card(28,112,816,550,Color("fbdb99"),16)
	draw_texture_rect(viewport.get_texture(),VIEW,false)
	_card(861,116,392,655,Color("153d35"),26)
	_card(861,109,392,655,PAPER,26)
	for j in 13:_dot(883+j*29,134,3.25,Color("dec89b"))
	if table:_dine_ui()
	else:
		match fire.phase:
			"preview":_preview()
			"prep":_prep_ui()
			"cook":_cook_ui()
			"plate","served":_plate()
	if modal!="":_sheet()
	if note_left>0.:
		_card(89,570,693,64,Color("873d2df4") if warn else Color("113c34ef"),23)
		_text(111,603,649,note,21,PALE,true,true)

func _preview():
	var i=fire.recipe
	var r=Table.RECIPES[i]
	var pinned=Table.pin(game)==i
	_card(53,138,205,48,Color("143b35de"),20)
	_text(59,162,193,"一炉 %d 只"%r[2] if fire.baking() else ("一罐果酱" if i==1 else "一碗鲜汤"),22,PALE,true,true)
	_pill("pin",641,138,173,56,"取消留料" if pinned else "集市留料",pinned,20)
	_text(887,186,238,r[1],33,BAY,false,true)
	_rank(1157,184,Table.best(game,i),14)
	_text(888,232,337,Table.ALT[i],20,MUTE)
	draw_dashed_line(Vector2(886,263),Vector2(1226,263),RULE,2.,6.)
	_text(890,291,168,"食材从哪儿来",19,TEAL,false,true)
	_text(1081,291,143,"可用 / 所需",17,MUTE,true)
	var j=0
	for id in r[3]:
		var y=355+j*84
		var key="find/"+id
		zones[key]=Rect2(881,y-36,351,73)
		_card(881,y-36,351,73,THEME[i] if hot==key else PALE,17)
		Art.icon(self,id,921,y,.96)
		_text(964,y,113,goods[id][1],23,INK,false,true)
		_text(1084,y,121,"%d / %d"%[game.sellable(id),r[3][id]],22,RED if game.sellable(id)<r[3][id] else TEAL,true,true)
		_stroke(1206,y-5,1212,y,2,MUTE)
		_stroke(1206,y+5,1212,y,2,MUTE)
		j+=1
	if j==1:_text(896,437,318,"下湾旧园可以摘到橘子",18,MUTE)
	var guest=Table.fav(game)
	var row=Table.LETTERS[guest]
	var can=Table.can_host(game)
	_card(883,493,349,92,Color("f4e2bf"),18)
	_person(row[0],892,502,74)
	_text(982,520,217,(row[1]+" 想吃") if can else "今天已经开过饭了",18,MUTE)
	_text(982,554,215,Table.RECIPES[guest][1]+("   ›" if i!=guest else "") if can else "明天再添一把椅子",21,BAY,false,true)
	if can:zones["fav"]=Rect2(883,494,350,88)
	var lines=Table.purchases(game,i)
	var price=Table.price(lines)
	if lines.is_empty():_button("start",885,601,344,79,"亲手做一份",RUST)
	elif price>=0:_button("cart",885,601,344,79,"补齐食材    %d 金"%price,RUST)
	else:_button("find/pumpkin",885,601,344,79,"金瓜要自己种",RUST)
	_pill("quick",884,698,167,49,"快速制作",false,19)
	_pill("shop",1064,698,167,49,"去集市",false,19)
	for k in 6:
		var x=28+k*138
		var selected=i==k
		var key="dish%d"%k
		zones[key]=Rect2(x,677,128,92)
		_card(x,681,128,85,THEME[k] if selected else Color("fef8e7") if hot==key else Color("35695f"),18,COIN if selected else Color("709583"),2)
		Art.icon(self,SEASONING[k],x+64,708,.69)
		_text(x+3,746,122,TITLE[k],19,BAY if selected or hot==key else PALE,true,true)
		if Table.pin(game)==k:
			_dot(x+109,699,10,RED)
			_dot(x+106,696,3,PALE)

func _bar(x,y,w,h,fill,tint):
	_card(x,y,w,h,Color("e6d1aa"),h*.5)
	if fill>.002:_card(x,y,maxf(h,fill*w),h,tint,h*.5)

func _foot(msg):
	_card(28,681,816,86,BAY,20)
	_text(48,723,775,msg,23,PALE,true,true)

func _prep_ui():
	var i=fire.recipe
	var bake=fire.baking()
	_text(886,190,333,Table.RECIPES[i][1],31,BAY,false,true)
	_text(887,244,332,"先把面揉匀" if bake else "先切好食材",24,RED)
	_text(887,309,342,"按住面团，跟着圆点左右揉。" if bake else "沿着圆点切，轻点或划过去都行。",19,INK)
	var goal=fire.GOALS[i]
	_text(887,380,326,"%s   %d / %d"%["揉面" if bake else "切配",fire.strokes,goal],26,BAY,false,true)
	_bar(890,420,329,22,fire.progress,TEAL)
	_text(887,502,335,"换个手势也可以",19,MUTE)
	_text(887,542,337,"每按一次空格完成一下。" if pc else "点下方按钮也能备料。",20,INK)
	_button("stroke",885,616,344,115,"揉一下" if bake else "切一刀",RUST,PALE,28)
	var center=_centre()
	zones["board"]=VIEW
	if fire.strokes<goal:
		var pt=center+fire.point()
		if bake:draw_dashed_line(center+Vector2(-126,pt.y-center.y),center+Vector2(126,pt.y-center.y),PALE,3.,11.)
		else:draw_dashed_line(pt-Vector2(0,87),pt+Vector2(0,88),PALE,3.,10.)
		_dot(pt.x,pt.y,33.,Color("143a3578"))
		_dot(pt.x,pt.y,26.,BAY)
		draw_arc(pt,34.+4*sin(fire.time*5),0,TAU,38,COIN,4.,true)
		_text(pt.x-20,pt.y,40,str(fire.strokes+1),21,PALE,true,true)
	_foot("备料不用赶时间。上桌确认后，才会扣除背包里的食材。")

func _cook_ui():
	var bake=fire.baking()
	var i=fire.recipe
	_text(887,185,336,Table.RECIPES[i][1],30,BAY,false,true)
	_text(887,247,200,"烘烤进度" if bake else "炖煮进度",20,MUTE)
	_text(1090,245,126,"%d %%"%int(fire.progress*100.),23,BAY,true,true)
	_bar(890,278,330,22,fire.progress,TEAL)
	var tip="火候正好" if fire.safe() else ("再添点火" if fire.heat<fire.target() else "松手降温")
	_text(888,347,142,"火候",23,INK,false,true)
	_text(1027,347,197,tip,23,TEAL if fire.safe() else RED,true,true)
	var x=891.
	var y=388.
	var w=328.
	_card(x,y,w,30,Color("dac8a6"),15)
	_card(x+w*.747,y,w*.25,30,Color("f29159"),15)
	_card(x+w*(fire.target()-.144),y, .288*w,30,Color("57bd83"),10)
	var bar_x=x+w*fire.heat
	_stroke(bar_x,y-5,bar_x,y+36,11,PAPER)
	_stroke(bar_x,y-5,bar_x,y+36,5,BAY)
	if bake:
		_text(887,475,328,"转盘    %d / 2"%fire.shifts,21,INK)
		if fire.shift_window():_button("turn",886,515,342,73,"转动烤盘   D" if pc else "转动烤盘",TEAL)
		else:_text(887,548,334,"等一声铃响" if fire.shifts<2 else "等面包上色",21,MUTE,true)
	else:
		_text(887,475,335,"搅拌   %.1f / %.1f 圈"%[minf(fire.turns,fire.TURN_GOAL[i]),fire.TURN_GOAL[i]],21,INK)
		_button("spoon",886,515,342,73,"按住搅拌   D" if pc else "按住搅拌",TEAL)
		zones["board"]=VIEW
		if fire.stir_amount()<1.:
			var points=PackedVector2Array()
			for k in 65:
				var angle=k*TAU/64.
				points.append(_centre()+Vector2(180.*cos(angle),149.*sin(angle)))
			draw_polyline(points,Color("fff8e38b"),3.,true)
			var part=maxi(2,int(64.*fire.stir_amount())+1)
			draw_polyline(points.slice(0,part),COIN,6.,true)
			var tip_pt=points[int(fmod(fire.time*24.,64.))]
			_dot(tip_pt.x,tip_pt.y,8,PALE)
	_button("fan",886,614,342,113,"按住添火   空格" if pc else "按住添火",RUST,PALE,27)
	var msg="按住添火，松开降温。让指针跟着绿色区域走。"
	if bake and fire.shift_window():msg="听到铃声了！现在转一下烤盘，两面都会上色。"
	elif not bake and fire.stir_amount()<1. and fire.heat>.18:msg="沿着锅沿画圈搅拌，另一只手可以添火。"
	_foot(msg)

func _plate():
	var i=fire.recipe
	var r=Table.RECIPES[i]
	var served=fire.phase=="served"
	var guest=Table.fav(game) if not served else int(result.person)
	var person=Table.LETTERS[guest]
	_text(886,182,335,r[1],31,BAY,false,true)
	_text(887,235,156,Table.STARS[fire.score]+"手艺",22,RED,false,true)
	_rank(1108,233,fire.score,18)
	draw_dashed_line(Vector2(886,270),Vector2(1227,270),RULE,2.,7.)
	if not served:
		_text(888,311,334,"做好了  %d 份"%r[2],22,INK,false,true)
		_text(888,354,338,Table.ALT[i],20,MUTE)
		if Table.can_host(game):
			_person(person[0],888,396,92)
			_text(995,421,222,person[1]+" 在等你",23,BAY,false,true)
			_text(995,460,219,"交情 +1   ·   一天一次",17,TEAL)
			_text(886,522,340,"余下 %d 份装进背包"%(r[2]-1) if r[2]>1 else "分享后，这份就不给自己留了",18,MUTE,true)
			_button("share",885,556,346,72,"分给"+person[1]+"一份",TEAL)
		else:_text(886,466,338,"明天再请一位朋友来吃饭吧。",20,MUTE,true)
		_button("carry",885,647,346,83,"全部装进背包",RUST)
		_foot("火候合适的时间占 %d%%。每道菜首次做到招牌，另得一枚邮票。"%roundi(fire.record*100.))
		return
	if result.host:
		_person(person[0],884,292,95)
		_text(994,319,222,person[1]+"    交情 +1",22,TEAL,false,true)
		_text(994,360,218,"长桌已坐下 %d / 6 人"%Table.seats(game),19,MUTE)
		_paragraph(888,405,333,person[4] if result.new_page else person[5],21)
	else:
		Art.icon(self,r[0],936,354,1.38)
		_text(1000,339,220,"已装进背包",24,TEAL,false,true)
		_text(1000,378,223,"%s   × %d"%[goods[r[0]][1],result.made],22,INK)
		_paragraph(890,436,328,r[5],21)
	var gain=[]
	if result.made:gain.append(goods[r[0]][1]+" +%d"%result.made)
	if result.stamps:gain.append("邮票 +%d"%result.stamps)
	if result.gift!="":gain.append(goods[result.gift][1]+" +1")
	_text(886,558,335,"   ·   ".join(gain) if gain else "一起吃完了这顿饭",20,RED,true,true)
	_button("again",885,604,346,62,"再做一道",BAY)
	if result.made and r[0]!="jam":_button("mine",885,686,165,53,"带去矿洞",TEAL,PALE,20)
	elif result.made:_button("sell",885,686,165,53,"卖果酱",TEAL,PALE,20)
	else:_button("letter",885,686,165,53,"看长桌",TEAL,PALE,20)
	_button("leave",1064,686,165,53,"收灶",Color("875737"),PALE,20)
	if result.get("sender","")!="":
		_foot(result.sender+"写了回信，打开「田务 → 种子来信」就能读到。")
		return
	_foot("第六把椅子终于有人坐下了。明天起，老朋友还会轮流来。" if result.new_page and Table.seats(game)==6 else ("明天来听听，餐桌旁又发生了什么。" if result.host else "食材已经从背包里扣除，今天的手艺也记下了。"))

func _sheet():
	zones.clear()
	draw_rect(Rect2(0,0,1280,800),Color("142e2cbe"))
	_card(198,104,884,624,Color("0a211fa8"),39)
	_card(198,89,884,624,PAPER,39,PALE,5)
	_card(227,119,826,75,BAY,24)
	var title={"cart":"烤炉街送货单","letters":"第六把椅子","pause":"炉边歇一会儿","source":"从哪儿找食材"}[modal]
	_text(265,157,559,title,30,PALE,false,true)
	_pill("back",893,130,136,52,"继续" if modal=="pause" else "返回",false,21)
	match modal:
		"pause":
			Art.icon(self,Table.RECIPES[fire.recipe][0],640,312,2.2)
			_text(256,419,762,"食材还在背包里",29,BAY,true,true)
			_text(254,479,772,"丢弃本次手法可以重新选菜。已经在集市买到的食材会保留。",20,MUTE,true)
			_button("retry",285,584,334,81,"重新选菜",Color("935437"))
			_button("resume",660,584,334,81,"继续烹饪",TEAL)
		"cart":
			var cost=Table.price(basket)
			_text(267,245,747,Table.RECIPES[fire.recipe][1]+"    /    只买这一份还缺的材料",23,BAY,false,true)
			for i in basket.size():
				var row=basket[i]
				var y=327+i*88
				_card(259,y-39,757,78,PALE,19)
				Art.icon(self,row[0],313,y,1.)
				_text(368,y,201,row[3],24,INK,false,true)
				_text(559,y,225,"%d 金   ×   %d"%[row[2],row[1]],21,MUTE)
				_text(841,y,153,"%d 金"%(row[1]*row[2]),23,RED,true,true)
			draw_dashed_line(Vector2(265,477),Vector2(1011,477),RULE,3.,7.)
			_text(268,520,749,"持有 %d 金     ·     本次 %d 金     ·     结余 %d 金"%[game.gold,cost,game.gold-cost],24,BAY,true,true)
			if game.gold>=cost:_button("pay",365,590,550,79,"确认付款    %d 金"%cost,RUST)
			else:_button("resume",365,590,550,79,"还差 %d 金，回去看看食材来源"%(cost-game.gold),TEAL)
		"source":
			var row=goods[guide_id]
			_card(259,238,226,223,THEME[fire.recipe],32)
			Art.icon(self,guide_id,372,345,2.77)
			_text(533,263,465,row[1],34,BAY,false,true)
			_text(533,331,461,Table.SOURCE[guide_id],22,INK)
			var locker=game.story.get("chest",{})
			var stored=int(locker.get(guide_id,0)) if locker is Dictionary else 0
			_text(533,391,469,"背包 %d   ·   可用 %d   ·   家中收纳箱 %d"%[game.stock(guide_id),game.sellable(guide_id),stored],20,MUTE)
			_text(267,521,740,"出发会记住这道菜，集市出售和委托会留好一份原料。",21,INK,true)
			_button("go",305,591,662,78,"留料，去"+Table.GO[guide_id],TEAL)
		"letters":
			var row=Table.LETTERS[chosen]
			var stage=Table.seats(game)
			var past=chosen<stage
			var future=chosen>stage
			_card(253,228,244,259,THEME[chosen],23)
			_person(row[0],268,243,214)
			_text(254,520,245,row[1],24,BAY,true,true)
			_text(523,259,504,"第 %d 位    /    喜欢%s"%[chosen+1,Table.RECIPES[chosen][1]],25,TEAL,false,true)
			if future:_paragraph(526,316,477,"下一把椅子还空着。每天亲手做一道菜，留一份给在等你的朋友，故事就会往下走。",22)
			else:
				_paragraph(526,304,475,row[3],21)
				if past:
					var a=Table.data(game).stories[chosen]
					_text(526,414,477,"第 %d 天，一起吃了%s"%[int(a.day),Table.RECIPES[int(a.dish)][1]],19,RED,false,true)
					_paragraph(526,441,475,row[4],20)
				else:_paragraph(526,431,475,"第一次端上喜欢的菜，会收到一份回礼。其他菜也能一起吃，每天一次。",19,MUTE)
			if stage>0:_pill("visit_table",656,130,213,52,"回到长桌边",false,20)
			_button("prev",253,588,193,76,"上一位",Color("8b5b3c"))
			_button("next",461,588,193,76,"下一位",Color("8b5b3c"))
			_button("guest",679,588,337,76,"去做"+Table.RECIPES[chosen][1],TEAL)

func _dinner(revisit):
	if Table.seats(game)==0 or table:return
	scene.hide()
	history=revisit
	chair=-1
	table=preload("res://feast.gd").new()
	viewport.add_child(table)
	var dishes=[]
	for row in Table.data(game).stories.slice(0,6):
		dishes.append(clampi(int(row.get("dish",0)),0,5))
	table.setup(game.compact or int(game.story.get("render",0))==1,dishes,-1)
	_render(0.)

func _end_dinner():
	if not table:return
	table.hide()
	table.queue_free()
	table=null
	history=false
	chair=-1
	scene.show()
	scene.cam.make_current()

func _dine_ui():
	var n=Table.seats(game)
	var who=chair if chair>=0 else (n-1 if history else int(result.person))
	var guest=Table.LETTERS[who]
	var row=Table.data(game).stories[who]
	var today=not history and chair==-1
	_card(48,134,262,52,Color("163e36de"),21)
	_text(59,160,238,"第六把椅子    %d / 6"%n,22,PAPER,true,true)
	if chair>=0:_pill("all",676,133,145,58,"看整桌",false,20)
	zones["dine_view"]=VIEW
	for j in 6:
		var x=29+138*j
		var here=j<n
		var selected=j==who
		var bg=COIN if selected else (PAPER if here else Color("34665b"))
		_card(x,681,125,86,bg,18)
		var name=Table.LETTERS[j][1] if here else "空座"
		if here:
			zones["seat"+str(j)]=Rect2(x,679,125,90)
			Art.icon(self,SEASONING[Table.data(game).stories[j].dish],x+62,707,.75)
		else:
			_text(x,707,125,"0"+str(j+1),22,Color("abcdbc"),true)
		_text(x,744,125,name,20,BAY if here else Color("b4d1bf"),true,true)
	_person(guest[0],888,157,115)
	_text(1020,190,205,guest[1]+("  ·  交情 +1" if today else ""),25,BAY,false,true)
	var dish=fire.recipe if today else int(row.dish)
	_text(1021,235,204,Table.RECIPES[dish][1],19,RED)
	draw_dashed_line(Vector2(886,294),Vector2(1227,294),RULE,2.,7.)
	_text(888,332,333,("第 %d 天  ·  "%(game.day if today else row.day))+("一起吃饭" if today else "那天的回信"),20,MUTE)
	var quote=guest[5] if today and not result.new_page else guest[4]
	_paragraph(890,361,330,quote,22)
	var prize=[]
	if today:
		if result.stamps:prize.append("邮票 +%d"%result.stamps)
		if result.gift!="":prize.append(goods[result.gift][1]+" +1")
		if result.made:prize.append(goods[Table.RECIPES[dish][0]][1]+" +%d"%result.made)
	if prize.is_empty():_text(881,541,353,"点座位和朋友打个招呼",18,TEAL,true)
	else:_text(881,541,353,"  ·  ".join(prize),20,RED,true,true)
	if chair>=0:_button("cook_for",886,589,341,69,"再做这道菜",TEAL)
	else:_button("album",886,589,341,69,"翻看餐桌来信",TEAL)
	_button("again" if not history else "return",886,677,341,62,"回到食谱",BAY)
