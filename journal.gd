extends Control
# All icons are drawn at game resolution. No system emoji or imported fonts.
const INK=Color("523927")
const CREAM=Color("fff7dc")
const WHITE=Color("fffdf4")
const SHADE=Color("391d1842")
const TEAL=Color("247361")
var game
var hot=-1
var zooms=[0.,0.,0.,0.]
var pressed_hand=""

var down=-1:
	set(value):
		down=value
		if value==32 and game and game.bay:pressed_hand=game.bay.hand_key
		if game:held_target=target_key(value)
var points=[Vector2(1210,253),Vector2(1210,352),Vector2(1210,451),Vector2(1210,550)]
var font=preload("res://NotoFarm.ttf")
var weather=Color("f7b739")
var pulse=0.
var last_gold=-1
var tilt=0.
var frame_t=0.
var HAND:Vector2:
	get:return (Vector2(1136,714) if game and simple() else Vector2(1136,645))+(game.thumb_reach() if game else Vector2.ZERO)
const HOME_PIN=Rect2(272,27,188,75)
var guide_rect=Rect2()
func _ready():
	game=get_parent().get_parent()
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(1280,800)

const FIRST_TASK=Rect2(474,27,432,70)
const SMOKE=Color("153733e6")
const OAT=Color("fff9e9")
const BRASS=Color("ffd18a")
const QUICK=Rect2(919,27,334,67)
const QUICK_IDS=[8,23,11]

func task_alpha():
	if not simple() or game.story.m!=0:return 1.
	return smoothstep(.85,1.36,frame_t)

func guiding():
	return game.bay and game.bay.route.is_empty() and not game.bay.guiding() and not game.tour and game.story.m<24 and not game.bay.ducks.immersed()

func at_pin():
	return game.bay and game.bay.guiding() and game.bay.trail.arrived and game.bay.route.is_empty()

const PrintCard=preload("res://south_print.gd")
func next_step():
	var m=game.story.m
	if m==0:return ["江渡在租约上留了一行字","读信"]
	if m==1:
		if game.guide!=null:
			var ripe=game.action(game.guide).begins_with("收获")
			if game.bay.active!="A":return ["回田里收一根胡萝卜" if ripe else "回田里给幼苗浇水","指路"]
			if ripe:return ["给面包房留一根胡萝卜","提示"]
			return ["给一株幼苗浇水","提示"]
		if not game.cargo:return ["面包房还缺一根胡萝卜","田务"]
		if not game.story.wet:return ["播种后给幼苗浇水","读信"]
		return ["许婆捎来七号树的枝牌","读信"]
	if m==2:
		var person=game.book.parcel_person()
		if person in [2,11]:
			var people=game.bay.residents
			var zone=people.all[person].p.zone
			var who="许婆" if person==2 else "程汐"
			if people.housed==person:return ["回农舍，送面包给"+who,"指路"]
			var place=game.bay.name_of(zone) if zone else "路上"
			return ["送面包给"+who+" · "+place,"指路"]
		if not game.cargo:return ["面包房还缺一根胡萝卜","田务"]
		if game.bay.active=="B":return ["找何满，或进面包房","指路"]
		return ["东边的烤炉街，找何满" if game.bay.active=="A" else "去烤炉街的面包房","指路"]
	if PrintCard.pending(game):
		if PrintCard.Boat.reach(game.bay):return ["岸边可以印张画","印画"] if game.clock<18. else ["明早再拆信","回家"]
		return ["明早有信，今天去逛逛" if game.clock<15. else "南栈道  ·  18:12 靠岸","去哪"]
	if game.story.sleep_until>game.day:return ["明早有信，今晚回家歇脚","指路"]
	if m in range(19,24):return game.book.COUNCIL.prompt(game)
	if m in range(14,19):return game.book.GARDEN.prompt(game)
	if m in [10,11,12,13]:return game.book.TIDES.prompt(game)
	if m in [8,9]:return game.book.FLOW.prompt(game)
	if m in [6,7]:return game.book.BAY_LIFE.prompt(game)
	if m==4:
		if game.story.sites.has("B"):return ["赵伯捎来了回信","读信"]
		if game.book.FORGE.pending(game):return ["烤炉街，拓下凳板上的字","查看"]
		return ["赵伯在烤炉街修长凳","读信"]
	if m==5:
		if game.story.sites.has("E"):return ["陆笙把钟谱翻到了背面","读信"]
		return ["守钟人来信了","读信"]
	if game.story.sites.has("C"):return ["和林岫核对沟渠记录","读信"]
	return ["白鹭林寄来了新信","读信"]

func paint_first_task():
	var a=task_alpha()
	if a<=0:return
	if lesson():
		paint_lesson()
		return
	var msg=next_step()
	var ink=Color(SMOKE,SMOKE.a*a)
	var light=Color(BRASS,a)
	var accent=Color(OAT,a)
	var p=FIRST_TASK.position
	p.y+=roundf(8.*(1.-a))
	pill(p.x,p.y,432,67,ink,23)
	draw_set_transform(p+Vector2(34,33),0.)
	# Label the switcher without taking space from the current objective.
	if game.story.m>=2:
		pill(-27,-19,52,38,Color(TEAL,a),10)
		text(0,7,"路笺",18,light)
	else:
		pill(-14,-10,28,21,Color.TRANSPARENT,3,light)
		stroke(-13,-8,0,2,2.2,light)
		stroke(0,2,13,-8,2.2,light)
	draw_set_transform(Vector2.ZERO)
	if game.story.m>=2:
		stroke(p.x+309,p.y+30,p.x+315,p.y+36,2.,light)
		stroke(p.x+315,p.y+36,p.x+321,p.y+30,2.,light)
	var px=22
	while px>17 and font.get_string_size(msg[0],HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>241:px-=1
	text(p.x+63,p.y+42,msg[0],px,accent,false,0)
	pill(p.x+334,p.y+8,90,51,Color(OAT if hot==22 else BRASS,a),17)
	text(p.x+379,p.y+42,msg[1],21,Color("193c35",a))

const MINIMAL=Rect2(1149,122,104,55)
const FARM_BOOK=Rect2(29,120,162,62)
const SEED_POUCH=Rect2(919,122,219,55)

func sowing():
	if game.follow_bed!=null and game.hand_target()[1] in ["letter","lesson"]:return false
	if game.tour or game.bay.guiding() or not game.bay.route.is_empty():return false
	var v=game.nearby()
	return v!=null and game.action(v).begins_with("播种")

func simple():
	return game.story.get("minimal",false)

# The seal opens the current letter. The neighbouring 手账 caption keeps
# opening the ordinary journal, where 读回信 is also available.
func has_post():
	return game.story.m>=24

const PICK_ONE=55
const WATER_ONE=56
const MORNING=57
var morning_rect=Rect2()
var held_target=""

func target_key(id):
	if game.bay and id in [60,61,62,65,66]:return game.bay.choice.token(game.bay,id)
	if id==18:return game.hand_identity()
	if id==17:return str(game.guide)
	if id==34 and at_pin():return game.bay.hand_token(game.bay.trail.focus,true)
	if id==32:
		var b=game.bay
		if b.guiding() and b.trail.arrived:return b.hand_token(b.trail.focus,true)
		return b.hand_token(b.nearest(),false)
	if id in [PICK_ONE,WATER_ONE]:return str(game.first_bed(id==WATER_ONE))
	if id==MORNING:return str(game.morning_bed())
	if id>=100 and game.bay and id-100<game.bay.signs.size():
		var p=game.bay.signs[id-100][1]
		if p is Dictionary and p.has("target") and (p.has("title") or p.has("resident")):return game.bay.hand_token(p,false)
		return str(p)
	return ""

func lesson():
	return game.bay and game.story.m==1 and game.guide!=null and game.bay.active=="A" and guiding()

func paint_lesson():
	var p=FIRST_TASK.position
	pill(p.x,p.y,432,67,SMOKE,22)
	for i in 2:
		var done=game.cargo>0 if i==0 else game.story.wet
		var x=p.x+7+i*214
		var active=game.first_bed(i==1)!=null
		var tone=BRASS if i==0 else Color("aee4f1")
		if down==PICK_ONE+i:tone=tone.darkened(.12)
		pill(x,p.y+7,204,53,tone if active else TEAL,17)
		var ink=INK if active else WHITE
		if done:
			stroke(x+16,p.y+34,x+23,p.y+41,3,WHITE)
			stroke(x+23,p.y+41,x+37,p.y+26,3,WHITE)
		elif i==0:
			draw_set_transform(Vector2(x+27,p.y+31),0.,Vector2.ONE*.76)
			carrot()
			draw_set_transform(Vector2.ZERO)
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(x+17,p.y+36),Vector2(x+27,p.y+17),Vector2(x+37,p.y+36)]),Color("247c9f"))
			dot(x+27,p.y+37,10,Color("247c9f"))
			dot(x+24,p.y+36,3,WHITE)
		var title=("已留胡萝卜" if done else "收一根胡萝卜") if i==0 else ("幼苗已浇水" if done else "给幼苗浇水")
		if not done and not active:title="还没成熟" if i==0 else "暂无干苗"
		text(x+116,p.y+41,title,21,ink)

func paint_growth():
	var v=game.morning_bed()
	if v==null or not guiding() or game.task!=null or game.busy>0 or game.bonus_time>0:return
	var pos=game.cam.label_at(v+Vector3.UP*.69)
	if not Rect2(264,269,718,408).has_point(pos):return
	var ripe=game.story.overnight_bed.ripe
	var title="今早熟了  ·  收获" if ripe else "长高了  ·  浇水"
	var hue=BRASS if ripe else Color("b3e9fc")
	var x=pos.x
	var y=pos.y-18+tilt*3
	var box=Rect2()
	var centre=game.cam.label_at(game.hero.position+Vector3.UP*1.37)
	for offset in [Vector2.ZERO,Vector2(50,24),Vector2(54,36),Vector2(-50,36),Vector2(76,-22),Vector2(-76,-22),Vector2(32,-82),Vector2(-32,-82),Vector2(94,-123)]:
		var test=Rect2(Vector2(x-98,y-59)+offset,Vector2(196,54))
		if test.position.y<210 or test.grow(40).has_point(centre):continue
		var free=true
		for sign in game.bay.signs:
			if sign[0].intersects(test):
				free=false
				break
		if free:
			box=test
			break
	if not box.has_area():return
	morning_rect=box
	if box.end.y<y-8:
		stroke(x,box.end.y,x,y-4,4,TEAL)
	y=maxf(y,box.end.y+6.)
	pill(box.position.x,box.position.y,196,54,SMOKE,20,hue)
	draw_colored_polygon(PackedVector2Array([Vector2(x-9,y-6),Vector2(x+9,y-6),Vector2(x,y+4)]),hue)
	text(box.get_center().x,box.get_center().y+8,title,21,hue)

func matches_press(id):
	return id==down and held_target==target_key(id)

const FREE_TRACK=Rect2(553,27,171,65)
func free_track():
	return game.story.m>=24 and game.bay and game.bay.route.is_empty() and not game.bay.guiding() and not game.tour and not game.bay.ducks.immersed()

func hit(m):
	if game.photo:return -1
	if free_track() and FREE_TRACK.has_point(m):return 53
	if game.bay and game.bay.active=="A":
		if MINIMAL.has_point(m) and not (game.tour and game.uses_stick()):
			if not game.tour:return 21
			if simple():return 16
		if not simple() and Rect2(342,32,119,61).has_point(m):return 20
		if simple():
			if FARM_BOOK.has_point(m) and not game.tour:return 16
			if SEED_POUCH.has_point(m) and sowing():return 13
	if simple() and game.bay and not game.bay.ducks.immersed():
		if has_post() and Rect2(1142,27,52,67).has_point(m):return 7
		if QUICK.has_point(m):return QUICK_IDS[clampi(int((m.x-QUICK.position.x)*3./QUICK.size.x),0,2)]
		if Rect2(29,26,232,78).has_point(m):return 11
		if HOME_PIN.has_point(m):return 31
	# The marker is painted in front of the house and its navigation label.
	if lesson() and FIRST_TASK.has_point(m):return PICK_ONE if m.x<FIRST_TASK.get_center().x else WATER_ONE
	if game.bay and game.bay.active=="A" and guiding() and morning_rect.has_point(m) and game.morning_bed()!=null:return MORNING
	if guiding() and task_alpha()>.2 and FIRST_TASK.has_point(m):return 53 if game.story.m>=2 and m.x<798 else 22
	if game.guide!=null and guide_rect.has_point(m) and guiding() and game.bay.active=="A":return 17
	if game.bay:
		var item=game.bay.hit(m)
		if item>=0 or game.bay.active!="A":return item
	if game.uses_stick() and m.distance_to(HAND)<58:return 16 if game.tour else (34 if at_pin() else 18)
	if simple():return -1
	if m.distance_to(Vector2(70,454))<43:return 19
	for j in 2:
		if m.distance_to(Vector2(70,262+j*99))<49:return 16-j
	if 86<m.y and m.y<120 and 1040<m.x and m.x<1144:return 13
	if 30<m.y and m.y<100:
		if m.x>920 and m.x<=1040:return 11
		if m.x>1040 and m.x<1150:return 13
		if m.x>=1150 and m.x<1268:return 11
		if m.x<265:return 11
	if m.y>706 and m.x>592 and m.x<941:
		return [11,14,12][clampi(int((m.x-592)/116),0,2)]
	if 107<m.y and m.y<173 and m.x>=30 and m.x<510:
		return 7+int((m.x-30)/120)
	for i in 4:
		if m.distance_to(points[i]+Vector2(0,7))<49:return i
	if m.y>707 and m.x>944 and m.x<1266:return 4 if m.x<1101 else 5
	if m.distance_to(Vector2(303,64))<36:return 6
	return -1

func _process(dt):
	if game.locked:return
	if not game.mobile_ui:hot=hit(get_local_mouse_position())
	for i in 4:
		zooms[i]=lerpf(zooms[i],1. if hot==i else 0.,min(1.,dt*14.))
	if last_gold!=game.gold:
		last_gold=game.gold
		pulse=.29
	pulse=maxf(pulse-dt,0.)
	frame_t+=dt
	tilt=sin(frame_t*1.6)
	queue_redraw()

func _input(e):
	e=game.cam.local_event(e)
	if game.raft_view.active:return
	if not visible or game.photo or game.locked or e.device==InputEvent.DEVICE_ID_EMULATION:return
	if e is InputEventMouseMotion and game.focus.owner==-2:
		game.focus.drag(game,e)
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		hot=hit(e.position)
		if e.pressed and hot>=0:
			down=hot
			if hot==18:game.focus.begin(game,e)
			get_viewport().set_input_as_handled()
		elif not e.pressed and down>=0:
			get_viewport().set_input_as_handled()
			if not game.focus.release(game,e) and not e.canceled and matches_press(hot):game.trigger(hot)
			down=-1

func pill(x,y,w,h,c,r=28.,border=Color.TRANSPARENT):
	var s=StyleBoxFlat.new()
	s.bg_color=c
	s.set_corner_radius_all(roundi(r))
	if border.a>0:
		s.border_color=border
		s.set_border_width_all(2)
	draw_style_box(s,Rect2(x,y,w,h))

func dot(x,y,r,c):
	draw_circle(Vector2(x,y),r,c,true,-1.,true)

func stroke(x,y,x1,y1,w,c):
	draw_line(Vector2(x,y),Vector2(x1,y1),c,w,true)
	dot(x,y,w*.5,c)
	dot(x1,y1,w*.5,c)

func text(x,y,s,px,c,centered=true,bold=1):
	var p=Vector2(round(x),round(y))
	if centered:p.x-=round(font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5)
	if bold:draw_string_outline(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,bold,c)
	draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func leaf(x,y,a,k,c):
	var p=Vector2(x,y)
	var h=Vector2(cos(a),sin(a))*k
	var side=h.orthogonal()*.36
	var verts=PackedVector2Array()
	for j in 17:
		var f=j/16.
		verts.append(p+h*f+sin(f*PI)*side)
	for j in 17:
		var f=1.-j/16.
		verts.append(p+h*f-sin(f*PI)*side)
	draw_colored_polygon(verts,c)
	stroke(x,y,x+h.x*.68,y+h.y*.68,k*.063,Color("357149"))

func coin():
	dot(0,2,18,Color("b56926"))
	dot(0,0,18,Color("ffbf28"))
	dot(0,0,14,Color("e18b1e"))
	dot(0,1.5,13,Color("ffd445"))
	var a=PackedVector2Array()
	for i in 10:a.append(Vector2.UP.rotated(i*PI/5.)*(10 if i%2==0 else 5.3))
	draw_colored_polygon(a,Color("d7881e"))
	stroke(-9,-11,-6,-13,2.2,WHITE)

func sprout():
	pill(-17,0,34,17,Color("9f542a"),8.)
	for j in 3:dot(j*10-10,5,7,Color("cb7a37"))
	stroke(0,6,0,-9,3,Color("357149"))
	leaf(0,-5,-2.58,21,Color("398749"))
	leaf(0,-6,-.82,24,Color("80b932"))

func carrot():
	stroke(4,-7,10,-17,6,Color("51933c"))
	stroke(5,-7,4,-19,6,Color("78b72c"))
	stroke(6,-7,17,-10,6,Color("4d9536"))
	var poly=PackedVector2Array([Vector2(-6,-9),Vector2(12,3),Vector2(-12,19),Vector2(-15,17)])
	draw_colored_polygon(poly,Color("ec641b"))
	dot(3,-3,10.9,Color("ec641b"))
	stroke(-10,12,1,-5,7,Color("ff9324"))
	stroke(-3,-4,1,-1,2.4,Color("ffd08a"))
	stroke(-6,3,-3,5,2.,Color("ffd08a"))

func moon():
	dot(-2,1,16,Color("ffa32e"))
	dot(-2,-1,15,Color("ffcc42"))
	dot(4,-6,12,CREAM)
	for p in [Vector2(6,-3),Vector2(15,-13)]:
		stroke(p.x-3,p.y,p.x+3,p.y,2,Color("d6882b"))
		stroke(p.x,p.y-4,p.x,p.y+4,2,Color("d6882b"))

func book():
	pill(-16,-18,32,38,Color("6c4634"),5.)
	pill(-14,-16,27,33,Color("f6cf83"),4.)
	pill(-16,-19,29,34,Color("358579"),4.)
	stroke(-11,-17,-11,13,2,Color("60ad96"))
	leaf(-4,6,-1.14,17,Color("f8db71"))
	stroke(6,13,6,19,4,Color("dc5231"))

func sun_icon():
	for i in 9:
		var p=Vector2.UP.rotated(TAU*i/9.+frame_t*.08)
		stroke(19*p.x,19*p.y,23*p.x,23*p.y,3.7,weather)
	dot(0,1,15,Color("ed8732"))
	dot(0,-1,14,Color("ffc039"))
	dot(-5,-7,3,Color("ffe697"))

# The quiet layout shares the existing controls rather than introducing a second
# inventory. Use the same hit order as the full toolbar and reserve the centre
# of the view for the player's current action.
func quick_icon(id):
	var c=BRASS
	match id:
		8:
			var path=PackedVector2Array([Vector2(-13,-9),Vector2(-4,-13),Vector2(4,-9),Vector2(13,-13),Vector2(13,9),Vector2(4,13),Vector2(-4,9),Vector2(-13,13),Vector2(-13,-9)])
			draw_polyline(path,c,2.5,true)
			stroke(-4,-12,-4,9,2.2,c)
			stroke(4,-8,4,12,2.2,c)
		23:
			draw_arc(Vector2(0,-9),4.8,PI,TAU,12,c,2.4,true)
			pill(-12,-10,24,23,Color.TRANSPARENT,6,c)
			pill(-7,1,14,8,Color.TRANSPARENT,2,c)
			stroke(-5,-4,5,-4,2,c)
		11:
			if has_post():
				dot(0,0,20,BRASS if hot!=7 else OAT)
				draw_arc(Vector2.ZERO,17,0.,TAU,32,Color("c28043"),1.4,true)
				pill(-11,-8,22,16,Color.TRANSPARENT,3,INK)
				stroke(-10,-6,0,2,2.,INK)
				stroke(0,2,10,-6,2.,INK)
				return
			pill(-12,-13,23,26,Color.TRANSPARENT,4,c)
			stroke(-6,-12,-6,12,2,c)
			stroke(-1,-6,5,-6,2,c)
			stroke(-1,-1,2,-1,2,c)
			stroke(4,9,4,14,3,c)

func compact_bar():
	var hour="%02d:%02d"%[int(game.clock),int(game.clock*60)%60]
	var season=["春","夏","秋","冬"][int((game.day-1)/14)%4]
	var rain=game.day%5==4
	pill(30,27,229,75,SMOKE,24)
	draw_set_transform(Vector2(67,64),0.)
	if game.clock>=18.:
		dot(0,0,18,BRASS)
		dot(7,-6,14,Color("22433d"))
		dot(14,-12,2.6,OAT)
		dot(7,-6,1.8,OAT)
	elif rain:
		dot(-10,-3,10,Color("bddeed"))
		dot(3,-9,13,Color("bddeed"))
		dot(13,-3,9,Color("bddeed"))
		for j in range(-1,2):stroke(j*10+2,12,j*10-1,18,3,Color("a2ddeb"))
	else:sun_icon()
	draw_set_transform(Vector2.ZERO)
	text(111,59,hour,28,OAT,false,0)
	var date=season+"  第 %d 天"%game.day+"  ·  "+("雨" if rain else "晴")
	text(111,86,date,17 if game.day<100 else 15,Color("e1e8d1"),false,0)
	pill(QUICK.position.x,QUICK.position.y,QUICK.size.x,QUICK.size.y,SMOKE,23)
	for i in 3:
		var x=QUICK.position.x+roundf(QUICK.size.x*i/3.)
		var id=QUICK_IDS[i]
		if hot==id:pill(x+5,32,101,57,Color("fff9e926"),19)
		if i>0:stroke(x,46,x,74,1.5,Color("faf0be55"))
		draw_set_transform(Vector2(x+27,60),0.)
		quick_icon(id)
		draw_set_transform(Vector2.ZERO)
		text(x+(78 if id==11 and has_post() else 73),68,["地图","背包","手账"][i],21,OAT,true,0)
	# The same four shortcuts stay under the same fingers on either bank.
	pill(272,27,188,75,TEAL if down==31 else SMOKE,23)
	var roof=PackedVector2Array([Vector2(290,63),Vector2(306,48),Vector2(322,63)])
	draw_polyline(roof,BRASS,3.,true)
	draw_polyline(PackedVector2Array([Vector2(294,61),Vector2(294,78),Vector2(302,78),Vector2(302,68),Vector2(310,68),Vector2(310,78),Vector2(318,78),Vector2(318,61)]),BRASS,2.8,true)
	text(385,60,game.bay.name_of(game.bay.active),22,OAT,true,0)
	text(385,85,"标记家门",17,BRASS,true,0)

func draw_quiet():
	compact_bar()
	if not game.tour:
		pill(29,120,162,62,TEAL if hot==16 else SMOKE,21)
		draw_set_transform(Vector2(65,149),0.,Vector2.ONE*.88)
		sprout()
		draw_set_transform(Vector2.ZERO)
		text(129,160,"田务",22,OAT,true,0)
		if game.Orders.current(game)>=0:
			dot(177,129,9,BRASS)
			dot(177,129,5,Color("c86132"))
	var slot=16 if game.tour else 21
	if not game.tour or not game.uses_stick():
		pill(MINIMAL.position.x,MINIMAL.position.y,MINIMAL.size.x,MINIMAL.size.y,SMOKE if hot!=slot else TEAL,20)
		if game.tour:
			for i in 2:pill(1165+i*11,139,7,21,BRASS,2)
		else:
			for i in 4:pill(1165+i%2*11,140+floori(i/2.)*11,8,8,BRASS,2)
		text(1216,157,"暂停" if game.tour else "全部",20,OAT,true,0)
	if sowing():
		var seed=game.story.seed
		var name=game.CROP[seed][0]
		var count=game.stock(seed)
		pill(SEED_POUCH.position.x,SEED_POUCH.position.y,SEED_POUCH.size.x,SEED_POUCH.size.y,SMOKE if hot!=13 else TEAL,20)
		draw_set_transform(Vector2(945,149),0.,Vector2.ONE*.79)
		sprout()
		draw_set_transform(Vector2.ZERO)
		text(969,157,name+" ×"+str(count),19 if count<100 else 16,OAT if count>0 else BRASS,false,0)
		text(1100,157,"换种",19,BRASS,true,0)
	if game.uses_stick():
		paint_stick()
		draw_hand()
	if game.msg_time>0 or game.cursor.visible:
		var px=20
		var limit=702. if game.uses_stick() else 895.
		while px>15 and font.get_string_size(game.info,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>limit:px-=1
		var length=font.get_string_size(game.info,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+58
		pill(640-length*.5,716,length,55,SMOKE,23)
		text(640,751,game.info,px,OAT,true,0)
	elif not game.tour and game.story.m<=1 and frame_t<9. and game.focus.target(game)==null and not game.bay.guiding() and game.bay.route.is_empty():
		var note="推左侧摇杆走近，右手互动" if game.uses_stick() else ("轻点地面移动，轻点田格耕作" if game.mobile_ui else "WASD 移动    E 互动    也能点按走路")
		if lesson():note="点右下角收获或浇水，也可以直接点田地" if game.uses_stick() and game.hand_target()[1]=="lesson" else "点上方两件田务，或亲自走到作物旁"
		if game.story.m==0:note="先读江渡的信，看看租约背面写了什么"
		var w=font.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+56
		var a=1.-smoothstep(7.8,9.,frame_t)
		pill(640-w*.5,716,w,55,Color(SMOKE,.83*a),23)
		text(640,751,note,20,Color(OAT,a),true,0)

func _draw():
	morning_rect=Rect2()
	if game.raft_view.active:
		game.raft_view.paint(game,self)
		return
	if game.photo or game.locked:return
	if game.bay:
		game.bay.draw(self)
		game.raft_view.badge(game,self)
		if free_track():
			pill(553,27,171,65,SMOKE,24)
			text(638,68,"随身路笺",22,BRASS)
		var tree=game.book.seventh()
		if tree:tree.show_hint(self)
		if game.bay.active!="A":
			if guiding():paint_first_task()
			return
	if game.furrow.drawing:
		game.furrow.paint(self,game)
		return
	if game.furrow.running:game.furrow.paint(self,game)
	pointer()
	if simple():paint_growth()
	if guiding():paint_first_task()
	if game.bay and not game.bay.on_way() and not game.tour:
		var near=game.hand_target()
		if near[1] in ["door","point","stall"]:
			game.bay.choice.prepare(game.bay,self,near[2] if near.size()>2 else game.bay.stoop.point)
	if simple():
		draw_quiet()
		if game.bay:game.bay.choice.paint(game.bay,self)
		return
	if not game.tour:
		pill(1149,122,104,55,SMOKE,20)
		text(1201,157,"收起",20,WHITE,true,0)
	left_controls()
	# Day and clock
	pill(32,32,228,74,SHADE,36)
	pill(32,27,228,74,CREAM,36,WHITE)
	dot(68,64,30,Color("f2e7bd"))
	draw_set_transform(Vector2(68,64),0.,Vector2.ONE)
	if game.day%5==4 and game.clock<18.:
		dot(-10,-4,10,Color("85aeb4"))
		dot(3,-9,13,Color("85aeb4"))
		dot(13,-3,9,Color("85aeb4"))
		for j in range(-1,2):stroke(j*10+2,10,j*10-1,16,3,Color("2780ac"))
	elif game.clock>=18.:moon()
	else:sun_icon()
	draw_set_transform(Vector2.ZERO)
	text(115,58,"%02d:%02d"%[int(game.clock),int(game.clock*60)%60],27,INK,false,1)
	text(114,83,["春","夏","秋","冬"][int((game.day-1)/14)%4]+"  第 %d 天"%game.day+("  ·  雨" if (game.day-1)%5==3 else "  ·  晴"),14,Color("775530"),false,0)
	leaf(33,37,-1.24,19,Color("639640"))
	leaf(36,38,-2.95,20,Color("96b444"))
	dot(303,67,26,SHADE)
	dot(303,64,26,CREAM)
	pill(289,59,12,11,INK,2)
	draw_colored_polygon(PackedVector2Array([Vector2(293,64),Vector2(302,54),Vector2(302,74)]),INK)
	if game.sounds.muted:
		stroke(307,60,316,69,3,INK)
		stroke(316,60,307,69,3,INK)
	else:
		for r in [8,14]:draw_arc(Vector2(301,64),r,-.66,.66,15,INK,2.6,true)
	for j in 4:
		var px=30+120*j
		pill(px,114,113,50,SHADE)
		pill(px,110,113,50,TEAL if j==0 or hot==7+j else CREAM)
		var title=["回信  %02d"%min(24,game.story.m+1),"地图","潮印  %d"%int(game.story.stamps),"矿洞"][j]
		text(px+56,142,title,19,WHITE if j==0 or hot==7+j else INK,true,0)
	# Lantern harbour
	pill(342,36,119,59,SHADE)
	pill(342,32,119,59,Color("183955"),28,Color("f5ca88"))
	stroke(372,42,372,82,3,Color("efae66"))
	stroke(366,49,378,49,4,Color("f1be69"))
	stroke(366,74,378,74,4,Color("f1be69"))
	pill(359,50,26,23,Color("f07b40"),9)
	pill(365,50,14,23,Color("ffca63"),7)
	stroke(372,54,372,69,3,CREAM)
	text(419,69,"夜航",21,CREAM,true,0)
	# Inventory
	var x=921
	for j in 3:
		var w=114 if j==0 else 94
		var y=36.-(sin(PI*pulse/.29)*6 if j==0 else 0.)
		pill(x,y+4,w,51,SHADE)
		pill(x,y,w,51,CREAM,25,WHITE)
		draw_set_transform(Vector2(x+27,y+25),-.11,Vector2.ONE*.94)
		match j:
			0:coin()
			1:sprout()
			2:carrot()
		draw_set_transform(Vector2.ZERO)
		var num=[game.gold,game.stock(game.story.seed),game.cargo][j]
		text(x+w*.678,y+33,str(num),21 if num<1000 else 15,INK)
		x+=w+12
	for i in 4:
		var p=points[i]
		var k=(1.07 if game.mobile_ui else 1.)+.13*zooms[i]-(.09 if down==i else 0.)
		draw_set_transform(p,0,Vector2.ONE*k)
		dot(0,4,34,SHADE)
		dot(0,0,34,WHITE)
		dot(0,0,31,CREAM)
		draw_set_transform(p,zooms[i]*(-.125+tilt*.06),Vector2.ONE*k*1.17)
		match i:
			0:sprout()
			1:coin()
			2:moon()
			3:book()
		draw_set_transform(Vector2.ZERO)
		pill(p.x-30,p.y+22,60,25,TEAL,13.)
		text(p.x,p.y+40,["商店","回收","小结","保存"][i],15,WHITE,true,0)
		if hot==i:
			pill(p.x-232,p.y-19,182,42,Color("223e34ed"))
			text(p.x-141,p.y+8,["集市  ·  采购和锻造","回收  ·  回购和委托",("回卧室休息" if game.mobile_ui else "回卧室休息   N"),"保存当前进度"][i],16,WHITE,true,0)
	if game.story.m==1 and game.story.wet and game.cargo>0 and not game.tour:
		dot(129,115,9.+tilt,Color("fe9b46"))
	if game.msg_time>0 or game.cursor.visible:
		var s=game.info
		var w=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+54
		pill(31,722,w,47,Color("193c31e6"),24.)
		text(31+w/2,752,s,17,WHITE,true,0)
	else:
		var hint="轻点移动和耕作     双指缩放" if game.mobile_ui else "WASD  移动     E  耕作     滚轮  缩放"
		if game.uses_stick():hint="左手移动    右手耕作    双指缩放"
		pill(31,725,310,43,Color("193c31ca"))
		text(186,752,hint,16,WHITE,true,0)
	if game.uses_stick():
		paint_stick()
		draw_hand()
	if game.bay:game.bay.choice.paint(game.bay,self)
	for j in 3:
		var p=595+j*116
		pill(p,727,110,50,TEAL if j!=0 else CREAM)
		text(p+55,759,["手账","日常","标家门"][j],19,WHITE if j else INK,true,0)
	pill(1047,87,86,31,TEAL)
	text(1090,109,game.CROP[game.story.seed][0],15,WHITE,true,0)
	for j in 2:
		var xx=966+j*142
		pill(xx,731,131,42,TEAL if hot==j+4 else Color("193c31ca"))
		if game.mobile_ui:
			text(xx+65,758,[("跟随视角" if game.overview else "农场全景"),"隐藏界面"][j],18,WHITE,true,0)
			continue
		pill(xx+8,739,27,26,CREAM,9.)
		text(xx+21,758,["V","P"][j],15,INK)
		text(xx+81,758,[("跟随视角" if game.overview else "农场全景"),"隐藏界面"][j],16,WHITE,true,0)

func _leaf(x,y,a,s,c):leaf(x,y,a,s,c)
func _card(x,y,w,h,c,r=16):pill(x,y,w,h,c,r)
func _dot(x,y,r,c):dot(x,y,r,c)
func _stroke(x,y,u,v,w,c):stroke(x,y,u,v,w,c)
func _shape(points,c):
	var pts=PackedVector2Array()
	for i in range(0,points.size(),2):pts.append(Vector2(points[i],points[i+1]))
	draw_colored_polygon(pts,c)
func _spark(x,y):
	_shape([x,y-6,x+2,y-2,x+6,y,x+2,y+2,x,y+6,x-2,y+2,x-6,y,x-2,y-2],WHITE)

func paint_stick():
	game.stick.paint(self)
	if game.bay and game.bay.guiding():game.bay.trail.compass(game.bay,self)

func draw_hand():
	var title="暂停" if game.tour else (game.bay.trail.action(game) if at_pin() else game.hand_action())
	if game.focus.held():
		var aimed=game.focus.target(game)
		if game.focus.moved:title=game.action(aimed).left(2) if aimed!=null and game.focus.aim>=0 else "取消"
		else:title="滑选"
	var p=HAND+Vector2(0,3 if down in [18,34] else 0)
	var x=p.x
	var y=p.y-12
	var lit=title!="已浇" and game.busy<=0.
	var fill=Color("ffcb63") if lit else Color("a2ceae")
	if lit and not game.tour and not at_pin() and game.story.m<=1 and game.hand_target()[1] in ["letter","lesson"]:
		var breath=.5-.5*cos(frame_t*3.6)
		var rim=Color("9beaff") if title=="浇水" else Color("ffe39a")
		draw_arc(p,58.+8.*breath,0,TAU,64,Color(rim,.9-.75*breath),4.,true)
	dot(x,p.y+5,56,Color("14372e88"))
	dot(x,p.y,55,CREAM)
	dot(x,p.y,51,TEAL)
	dot(x,p.y,47,fill if down not in [18,34] else Color("ffae56"))
	draw_arc(p,44,PI+.37,TAU-.37,34,Color("fff0bc"),2,true)
	if title=="暂停":
		for i in [-1,1]:pill(x+i*9-5,y-14,10,27,INK,3)
	elif title=="读信":
		pill(x-17,y-11,34,24,CREAM,5,TEAL)
		stroke(x-15,y-8,x,y+3,3,TEAL)
		stroke(x,y+3,x+15,y-8,3,TEAL)
	elif title=="锄地":
		stroke(x-12,y+13,x+10,y-12,6,INK)
		stroke(x+3,y-17,x+18,y-3,8,INK)
		stroke(x+14,y-2,x+17,y-5,6,WHITE)
	elif title=="播种":
		stroke(x,y,x,y+11,4,TEAL)
		leaf(x,y+4,3.85,20.,TEAL)
		leaf(x,y-2,-.78,21.,TEAL)
		stroke(x-12,y+12,x+12,y+12,4,INK)
	elif title=="浇水":
		draw_colored_polygon(PackedVector2Array([Vector2(x-12,y+3),Vector2(x,y-18),Vector2(x+12,y+3)]),Color("267597"))
		dot(x,y+6,12.6,Color("267597"))
		dot(x-4,y+4,3,WHITE)
	elif title=="收获":
		for i in 3:dot(x+(i-1)*9,y-2-5*(i%2),7,Color("d55529"))
		pill(x-16,y,32,14,INK,5)
		stroke(x-11,y+5,x+11,y+5,3,CREAM)
	elif title=="进屋":
		pill(x-11,y-4,22,18,TEAL,2)
		stroke(x-16,y-3,x,y-16,5,INK)
		stroke(x,y-16,x+16,y-3,5,INK)
		pill(x-4,y+2,8,12,CREAM,1)
	elif title=="送面包":
		preload("res://life_art.gd").icon(self,"bread",x,y,.7)
	elif title in ["交谈","互动","迎客","交菜"]:
		pill(x-18,y-13,36,27,TEAL,10)
		draw_colored_polygon(PackedVector2Array([Vector2(x-9,y+9),Vector2(x-9,y+20),Vector2(x+4,y+9)]),TEAL)
		for i in 3:dot(x-9+i*9,y,2.5,CREAM)
	else:
		stroke(x-14,y,x-4,y+10,6,TEAL)
		stroke(x-4,y+10,x+13,y-9,6,TEAL)
	text(x,p.y+30,title,21,INK)
	if not game.bay or not game.bay.guiding() or game.focus.held():game.focus.paint(self)

func left_controls():
	draw_set_transform(Vector2(70,451),0,Vector2.ONE*(1.065 if hot==19 else 1.))
	dot(0,5,36,SHADE)
	dot(0,0,36,WHITE)
	dot(0,0,33,CREAM)
	var blue=Color("227e88")
	var gold=Color("f59840")
	draw_colored_polygon(PackedVector2Array([Vector2(-22,-16),Vector2(-7,-4),Vector2(-22,8)]),gold)
	draw_colored_polygon(PackedVector2Array([Vector2(-8,-13),Vector2(8,-11),Vector2(-3,-21)]),blue)
	draw_set_transform(Vector2(73,447),-.12,Vector2(1.41,.9))
	dot(0,0,13,blue)
	draw_set_transform(Vector2(70,451),0,Vector2.ONE)
	dot(13,-8,3.6,WHITE)
	dot(14,-8,1.85,INK)
	dot(23,-18,3.,Color("55b2be"))
	dot(20,-25,2.1,Color("55b2be"))
	leaf(4,-4,2.26,11,gold)
	draw_set_transform(Vector2.ZERO)
	pill(38,473,64,26,TEAL,13)
	text(70,492,"钓鱼",16,WHITE,true,0)
	var book=game.book
	if book and not book.port_log.completed(game) and book.port_log.observed(game,book.port_log.request(game)):
		dot(98,428,12,WHITE)
		dot(98,428,10,Color("d45123"))
		text(98,433,"!",15,WHITE)
	if hot==19 and not game.mobile_ui:
		pill(113,434,167,39,Color("193c31e6"),18)
		text(196,460,"渔讯与水族箱",17,WHITE,true,0)
	for j in 2:
		var pos=Vector2(70,255+j*99)
		draw_set_transform(pos,0,Vector2.ONE*(1.06 if hot==16-j else 1.))
		dot(0,5,36,SHADE)
		dot(0,0,36,WHITE)
		dot(0,0,33,CREAM)
		if j==0:
			if game.tour:
				pill(-14,-17,10,28,Color("ae522c"),4)
				pill(5,-17,10,28,Color("ae522c"),4)
			else:
				pill(-18,-16,36,30,Color("aa6742"),7)
				for z in [-1,0,1]:stroke(11*z,-10,11*z,7,4,Color("edbe7b"))
				stroke(0,-5,0,-15,3,Color("619849"))
				leaf(0,-12,-2.63,22,Color("4d9e52"))
				leaf(0,-13,-.77,19,Color("87b83b"))
		else:
			draw_polyline(PackedVector2Array([Vector2(-10,-17),Vector2(-22,-8),Vector2(-15,0),Vector2(-12,-2),Vector2(-12,14),Vector2(12,14),Vector2(12,-2),Vector2(16,0),Vector2(22,-8),Vector2(10,-17),Vector2(-10,-17)]),Color("854638"),4,true)
			draw_colored_polygon(PackedVector2Array([Vector2(-10,-17),Vector2(-22,-8),Vector2(-15,0),Vector2(-12,-2),Vector2(-12,14),Vector2(12,14),Vector2(12,-2),Vector2(16,0),Vector2(22,-8),Vector2(10,-17)]),Color("dc7854"))
			dot(0,-17,8,Color("f4d9b2"))
			leaf(0,4,-.84,12,Color("ffde89"))
		draw_set_transform(Vector2.ZERO)
		pill(pos.x-32,pos.y+22,64,26,Color("a04d2e") if j==0 and game.tour else TEAL,13)
		text(pos.x,pos.y+41,("暂停" if game.tour else "田务") if j==0 else "换装",16,WHITE,true,0)
		if hot==16-j and not game.mobile_ui:
			pill(pos.x+45,pos.y-15,165,39,Color("193c31e6"),18)
			text(pos.x+127,pos.y+11,("B    今日田务" if j==0 else "F    试衣镜"),17,WHITE,true,0)

func pointer():
	guide_rect=Rect2()
	if game.bonus_time>0.:
		var pt=game.cam.label_at(game.bonus_at+Vector3.UP*.8)
		var a=minf(1.,game.bonus_time*3.)
		if game.tour or game.nearby()!=null:
			pt.x+=129 if pt.x<864 else -129
			pt.y+=17
		pt.y-=50.*(1.15-game.bonus_time)
		pill(pt.x-62,pt.y-28,124,38,Color(.99,.88,.53,a),19)
		text(pt.x,pt.y-2,game.bonus_text,18,Color(INK,a))
	if game.tour:
		if game.bay and (game.bay.guiding() or not game.bay.route.is_empty()):return
		var n=game.total_work
		var k=game.completed_jobs
		pill(476,32,327,64,Color("193c31ed"),28)
		var job=game.furrow.activity(game) if game.furrow.running else ("沿垄播种" if not game.sow_plan.is_empty() else "照料菜地")
		text(639,63,job+"      %d / %d 格"%[k,n],21,WHITE)
		pill(513,75,252,7,Color("548173"),4)
		pill(513,75,252.*k/maxi(1,n),7,Color("ffd276"),4)
		return
	if game.story.m!=1 or game.guide==null or game.task!=null or game.busy>0 or not guiding():return
	var dest=game.cam.label_at(game.guide+Vector3.UP*.7)
	if not Rect2(157,228,963,490).has_point(dest):return
	var x=dest.x
	var y=dest.y-23+tilt*5
	guide_rect=Rect2(x-55,y-64,110,85)
	var ripe=game.action(game.guide).begins_with("收获")
	var tone=Color("ffd18a") if ripe else Color("b7e8ff")
	pill(x-50,y-54,100,46,Color("132e28e5"),20)
	draw_colored_polygon(PackedVector2Array([Vector2(x-9,y-9),Vector2(x+9,y-9),Vector2(x,y+1)]),tone)
	draw_set_transform(Vector2(x-25,y-31),0.,Vector2.ONE*.72)
	if ripe:carrot()
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(-13,2),Vector2(0,-18),Vector2(13,2)]),tone)
		dot(0,5,13,tone)
		stroke(-6,6,-4,10,3,WHITE)
	draw_set_transform(Vector2.ZERO)
	text(x+14,y-24,"收获" if ripe else "浇水",20,OAT)
