extends Control
## Tide bell. The player commits one chime while moving to a clear pier.
## Switching to the peaceful lantern route never consumes inventory.
signal finished(won: bool)
var boss=false
const FACE=preload("res://NotoFarm.ttf")
const PEARL=Color("fff7da")
const INK=Color("11364a")
const HONEY=Color("ffd17b")
const FOAM=Color("78f4d0")
const CORAL=Color("ff886d")
const WATER=Color("0a3246")
const EXIT=Rect2(1137,30,111,55)
const LEFT=Rect2(70,662,144,87)
const RIGHT=Rect2(226,662,144,87)
const STRIKE=Rect2(429,651,422,103)
const CALM=Rect2(910,662,295,87)
const SUBMIT=Rect2(465,446,350,75)
const PIERS=[344.,640.,936.]
var lane=1
var player_x=640.
var life=4
var hits=0
var wave=0
var pulse=0.
var tick=0.
var charged=false
var blocked=[]
var result=-1
var chime_age=5.
var splash_age=5.
var is_peace=false
var lamps=[false,false,false]
var feedback=""
var hurt=false
var vol=1.
var notes={}
var sound=AudioStreamPlayer.new()
var sent=false
var sky:GradientTexture2D
var touch_only=false
var ripples=[]
var pier_button_rects=[]

func _ready():
	size=Vector2(1280,800)
	mouse_filter=Control.MOUSE_FILTER_STOP
	focus_mode=Control.FOCUS_ALL
	touch_only=OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	var g=Gradient.new()
	g.offsets=PackedFloat32Array([0.,.194,.34,.341,.5,.78,1.])
	g.colors=PackedColorArray([Color("12304e"),Color("37697e"),Color("e6ac86"),Color("72c8b0"),Color("287c87"),Color("125068"),Color("07283c")])
	sky=GradientTexture2D.new()
	sky.width=8
	sky.height=256
	sky.fill_to=Vector2(0,1)
	sky.gradient=g
	add_child(sound)
	sound.volume_db=-15.
	for freq in [165,392,523,659,784,988]:
		var clip=AudioStreamWAV.new()
		clip.format=AudioStreamWAV.FORMAT_16_BITS
		clip.mix_rate=22050
		var data=PackedByteArray()
		data.resize(26460)
		for i in 13230:
			var t=i/22050.
			var p=t*freq*TAU
			var y=(sin(p)+.31*sin(p*2.01)+.12*sin(p*4.27))*minf(1.,t*160.)*exp(-t*8.)
			data.encode_s16(2*i,roundi(y*17400))
		clip.data=data
		notes[freq]=clip
	for x in PIERS:pier_button_rects.append(Rect2(x-145,347,290,289))
	_next_wave()

func _play(freq):
	if is_inside_tree() and vol>0:
		sound.stream=notes[freq]
		sound.play()

func _required():
	return 12 if boss else 8

func _duration():
	if wave==0:return 4.6
	if not boss:return 3.05
	return [3.2,2.87,2.58][mini(hits/4,2)]

func _next_wave():
	charged=false
	pulse=0.
	blocked=[lane]
	if boss and hits>=4:
		blocked.append((lane+1+(wave%2))%3)

func _end(value):
	result=value
	splash_age=0.
	_play(988 if value else 165)
	charged=false

func _close(won):
	if sent:return
	sent=true
	set_process(false)
	set_process_input(false)
	finished.emit(won)

func _choose(index):
	lane=clampi(index,0,2)
	if not is_peace or lamps[lane]:return
	lamps[lane]=true
	_chime()
	if lamps.count(true)==3:_end(1)

func _chime():
	chime_age=0.
	ripples.append([PIERS[lane],0.])
	_play([523,659,784][lane])

func _strike():
	if is_peace:
		_choose(lane)
		return
	if not charged:
		charged=true
		_chime()

func _light():
	if is_peace:return
	is_peace=true
	charged=false
	splash_age=2.
	_play(392)

func _resolve():
	splash_age=0.
	hurt=lane in blocked
	if hurt:
		life-=1
		feedback="浪打过来了，换一条栈道"
		_play(165)
	elif charged:
		hits+=1
		feedback="回声  +1"
		_play(784 if hits%2 else 988)
	else:
		feedback="躲开了！记得再按一次铜铃"
		_play(392)
	if life<=0:
		_end(0)
	elif hits>=_required():
		_end(1)
	else:
		wave+=1
		_next_wave()

func _retry():
	hits=0
	life=4
	wave=0
	result=-1
	splash_age=3.
	chime_age=5.
	lane=1
	lamps=[false,false,false]
	is_peace=false
	hurt=false
	_next_wave()

func _press(p):
	if EXIT.has_point(p):
		_close(result==1)
		return
	if result>=0:
		if SUBMIT.has_point(p) and splash_age>.27:
			if result==1:_close(true)
			else:_retry()
		if result==0 and Rect2(479,534,322,64).has_point(p) and splash_age>.27:
			_retry()
			_light()
		return
	if LEFT.has_point(p):_choose(lane-1)
	elif RIGHT.has_point(p):_choose(lane+1)
	elif STRIKE.has_point(p):_strike()
	elif CALM.has_point(p):_light()
	else:
		for i in 3:
			if pier_button_rects[i].has_point(p):
				_choose(i)
				return
		if p.distance_to(Vector2(640,246))<115:_strike()

func _input(event):
	if not is_visible_in_tree() or sent:return
	if event is InputEventScreenTouch:
		touch_only=true
		# The project enables mouse emulation. Handle real touches here
		# and discard the matching synthesized press below.
		if event.pressed and not event.canceled:_press(event.position)
	elif event is InputEventMouseButton:
		if event.device!=InputEvent.DEVICE_ID_EMULATION and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
			_press(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE:_close(result==1)
		elif result>=0:
			if event.keycode in [KEY_ENTER,KEY_SPACE] and splash_age>.27:
				if result==1:_close(true)
				else:_retry()
			elif event.keycode==KEY_K and result==0:
				_retry()
				_light()
		else:
			match event.keycode:
				KEY_LEFT,KEY_A:_choose(lane-1)
				KEY_RIGHT,KEY_D:_choose(lane+1)
				KEY_1,KEY_2,KEY_3:_choose(event.keycode-KEY_1)
				KEY_J,KEY_SPACE:_strike()
				KEY_K:_light()
	if is_inside_tree():get_viewport().set_input_as_handled()

func _process(dt):
	var elapsed=minf(.075,dt)
	tick+=elapsed
	chime_age+=elapsed
	splash_age+=elapsed
	player_x=lerpf(player_x,PIERS[lane],1.-exp(-18.*elapsed))
	for i in range(ripples.size()-1,-1,-1):
		ripples[i][1]+=elapsed
		if ripples[i][1]>.89:ripples.remove_at(i)
	if result<0 and not is_peace:
		pulse+=elapsed/_duration()
		if pulse>=1.:_resolve()
	queue_redraw()

func _text(x,y,s,px,c,bold=false):
	var w=FACE.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var at=Vector2(round(x-w*.5),round(y))
	if bold:draw_string_outline(FACE,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,1,c)
	draw_string(FACE,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)

func _pill(rect,c,radius=24,outline=Color.TRANSPARENT):
	var style=StyleBoxFlat.new()
	style.bg_color=c
	style.set_corner_radius_all(radius)
	if outline.a>0:
		style.border_color=outline
		style.set_border_width_all(2)
	draw_style_box(style,rect)

func _poly(coords,c):
	draw_colored_polygon(PackedVector2Array(coords),c)

func _dot(x,y,r,c):
	draw_circle(Vector2(x,y),r,c,true,-1.,true)

func _oval(x,y,rx,ry,c):
	var points=PackedVector2Array()
	for i in 24:
		var t=i*TAU/24.
		points.append(Vector2(x+rx*cos(t),y+ry*sin(t)))
	draw_colored_polygon(points,c)

func _line(x,y,u,v,w,c):
	draw_line(Vector2(x,y),Vector2(u,v),c,w,true)

func _star(x,y,r,c):
	_poly([Vector2(x,y-r),Vector2(x+r*.23,y-r*.19),Vector2(x+r*.76,y),Vector2(x+r*.21,y+r*.2),Vector2(x,y+r),Vector2(x-r*.19,y+r*.19),Vector2(x-r*.8,y),Vector2(x-r*.19,y-r*.19)],c)

func _lantern(x,y,s):
	_dot(x,y,41*s,Color("ffd15718"))
	_dot(x,y,28*s,Color("ffd15727"))
	_oval(x,y,14*s,20*s,Color("f5a54b"))
	_oval(x,y,10*s,17*s,Color("fff0a3"))
	_line(x-9*s,y-16*s,x+9*s,y-16*s,5*s,Color("69462e"))
	_line(x-9*s,y+16*s,x+9*s,y+16*s,5*s,Color("69462e"))
	_line(x,y+18*s,x,y+28*s,3*s,Color("ea7742"))

func _scenery():
	draw_texture_rect(sky,Rect2(0,0,1280,800),false)
	for i in 44:
		var x=fmod(i*167.22,1280)
		var y=fmod(i*27.13,189)
		_star(x,y,2.8+1.2*sin(i+tick),Color("fff8dea2"))
	for r in [96,79,65]:
		_dot(970,148,r,Color("ffdb8032"))
	_dot(970,148,53,Color("ffecbd"))
	_dot(951,131,8,Color("efd59292"))
	_dot(981,151,12,Color("efd59277"))
	for j in 3:
		var pts=[Vector2(0,274)]
		for i in 49:
			var x=i*1280./48.
			var y=188+j*27+26*sin(.009*x+j)+17*cos(.024*x+j)+5*sin(.087*x)
			pts.append(Vector2(x,minf(269.,y)))
		pts.append(Vector2(1280,274))
		_poly(pts,[Color("567487"),Color("305975"),Color("1f4b5b")][j])
	for i in 14:
		var x=94+80*i+12*sin(i)
		_dot(x,249+9*sin(i),2.4,HONEY)
		_line(x-5,254+9*sin(i),x-2,254+9*sin(i),3,HONEY)
		_line(x-6,286+22*cos(i*4.),x+6,286+22*cos(i*4.),2,Color("ffe19c88"))
	for i in 87:
		var y=286+fmod(87.36*i,352)
		var x=fmod(71.131*i+12*sin(tick*.91+i),1280)
		var half=9.+11.*(1.+sin(i*.6+tick))
		_line(x-half,y,x+half,y,1.85,Color("acfff32b"))
	for i in 16:
		var w=(8.+12.*sin(.95*i+tick))*(1.+i*.08)
		_line(970-w,276+i*5,970+w,276+i*5,2.3,Color("ffe0a587"))
	for side in [-1,1]:
		var x=640+side*548.
		for j in [-1,1]:
			var reflection_x=x+46*j
			for i in 6:
				var rx=reflection_x+sin(tick*1.8+i)*7.
				_line(rx-8.,316+i*13.,rx+8.,316+i*13.,2.,Color("ffc56565"))
		_poly([Vector2(x-110,395),Vector2(x+109,397),Vector2(x+125,615),Vector2(x-127,615)],Color("12364c"))
		for j in 6:
			var y=407+j*36
			_line(x-105,y,x+101,y,32,Color("564045") if j%2 else Color("634747"))
			_line(x-105,y-13,x+101,y-13,2,Color("996255"))
		for j in [-1,1]:
			var u=x+j*69.
			_line(u,221,u,431,18,Color("272433"))
			_oval(u,220,9,5,Color("865746"))
			for k in 3:_line(u-11,351+k*5,u+11,351+k*5,3,Color("d0995b"))
		_line(x-94,243,x+94,243,11,Color("2d2d37"))
		for j in range(-2,3):
			var y=286-4*j*j
			_line(x+25*j,247,x+25*j,y,2,Color("51413a"))
			_lantern(x+25*j,y,.68)
		for j in 23:
			var u=x+94*sin(j*.77)
			var h=69+53*cos(j*2.8)
			var bend=17*sin(.74*tick+.46*j)
			_poly([Vector2(u-8,593),Vector2(u+bend,593-h),Vector2(u+8,593)],Color("245461") if j%2 else Color("31736b"))
			if j%4==1:_oval(u+bend,587-h,4,14,Color("bf8347"))

func _creature():
	var y=218+sin(tick*2.3)*6
	var s=1.1 if boss else .99
	_oval(640,314,121,18,Color("09283f94"))
	for i in 3:
		var p=fmod(tick*.63+i*.333,1.)
		draw_set_transform(Vector2(640,314),0,Vector2(1,.176))
		draw_arc(Vector2.ZERO,78+p*111,0,TAU,48,Color(.65,.98,.92,.82-p*.82),4.,true)
	draw_set_transform(Vector2(640,y),0,Vector2.ONE*s)
	# Curled, foam-tipped tail behind the fins.
	var wave_y=5*sin(tick*3.)
	_oval(69,47,63,27,Color("1e577b"))
	_oval(116,33+wave_y,28,29,Color("27788d"))
	_dot(114,24+wave_y,20,Color("8ffae2"))
	_dot(104,20+wave_y,13,Color("286b88"))
	for side in [-1,1]:
		var tip=side*(88+5*sin(tick*2.9))
		_poly([Vector2(side*28,-34),Vector2(tip,-102),Vector2(side*80,12)],Color("183b63"))
		_poly([Vector2(side*40,-38),Vector2(tip*.92,-86),Vector2(side*71,-7)],Color("58cecb"))
		for i in 3:
			var dy=-8+i*21
			var xx=(119-i*6)*side
			_poly([Vector2(side*62,dy),Vector2(xx,dy-20+wave_y),Vector2(side*95,dy+5),Vector2(side*63,dy+22)],Color("65d8c0"))
			_dot(xx,dy-20+wave_y,3.8,HONEY)
		if boss:
			_line(45*side,-54,39*side,-95,10,HONEY)
			_line(39*side,-93,57*side,-113,7,HONEY)
			_line(39*side,-93,26*side,-107,6,HONEY)
			_dot(57*side,-113,4.7,PEARL)
	_oval(0,26,91,72,Color("163354"))
	_oval(0,10,83,78,Color("236181"))
	_oval(0,4,78,70,Color("348da0"))
	_oval(0,27,76,55,Color("88decb"))
	_oval(0,48,52,36,Color("b1f2d4"))
	_oval(0,-3,75,44,Color("28647e"))
	for i in 3:
		for side in [-1,1]:
			_oval((18+13*i)*side,-26-4*sin(i),4.3-0.5*i,2.8,Color("4089a1"))
	_oval(0,27,19,10,Color("6ab9b8"))
	for side in [-1,1]:
		for i in 3:_dot(side*(60+i*6),7+4*(i%2),1.9,PEARL)
		if is_peace or result==1 or fmod(tick,3.5)<.113:
			draw_arc(Vector2(side*37,10),11,PI+.16,TAU-.16,15,PEARL,4.,true)
		else:
			_oval(side*36,3,10,15,INK)
			_oval(side*36,1,7,11,HONEY)
			_dot(side*36-2,-4,3.4,PEARL)
		_oval(side*45,21,7,3,Color("ffaaa2"))
		_oval(side*47,69+side*wave_y,21,15,Color("519eae"))
		for j in 3:_dot(side*47+(j-1)*8,77+side*wave_y,2.5,PEARL)
	_star(0,-24,17,HONEY)
	_dot(0,-24,4,PEARL)
	_dot(0,21,4,INK)
	for side in [-1,1]:draw_arc(Vector2(side*7,22),7,.08,PI-.08,9,INK,2.6,true)
	if is_peace:
		for i in 3:
			if lamps[i]:_star((i-1)*33,-96-absf(sin(tick*2+i))*8,10,HONEY)
	draw_set_transform(Vector2.ZERO)

func _pier(i):
	var x=PIERS[i]
	var loc=Vector2(x,503)
	var warn=(i in blocked) and not is_peace
	var tone=CORAL if warn else FOAM
	var edge=Color("ffac76") if warn else Color("88f3c7")
	var dx=x-640.
	_poly([Vector2(640+dx*.24-48,322),Vector2(640+dx*.24+48,322),Vector2(x+127,563),Vector2(x-127,563)],Color(tone,.149 if warn else .047))
	for sign_x in [-1,1]:
		_line(640+dx*.24+sign_x*48,323,x+sign_x*127,563,2,Color(tone,.38))
	_oval(x,532,130,42,Color("0c394de0"))
	_oval(x,519,125,44,Color("4b3a38"))
	_oval(x,508,125,44,Color("c5824d"))
	_oval(x,502,121,39,Color("d3a162"))
	for j in range(-2,3):
		var r=sqrt(1.-pow(j*.33,2))*114.
		_line(x-r,502+j*12,x+r,502+j*12,2.7,Color("82513a99"))
	if is_peace:
		if lamps[i]:_lantern(x,420+sin(tick*3+i)*4,1.45)
		else:
			_dot(x,426,27,Color("053646bd"))
			_star(x,426,18+3*sin(tick*3),HONEY)
	elif warn:
		var f=ease(clampf(pulse,0.,1.),1.42)
		var px=640+dx*(.24+.76*f)
		var py=327+f*158.
		for j in range(-4,5):
			var xx=px+(13+11*f)*j
			var yy=py+sin(3.7*tick+1.1*j)*6
			_oval(xx,yy,15+7*f,7+f*6,Color("d94d44"))
			_oval(xx,yy-4,13+6*f,6+f*4,CORAL)
			_oval(xx-2,yy-9,8,3.3,PEARL)
		_dot(x,418,20,Color("a63832"))
		_text(x,427,"!",26,PEARL,true)
	draw_set_transform(loc,0,Vector2(1,.356))
	draw_arc(Vector2.ZERO,124.,0.,TAU,60,tone,8. if i==lane else 3.,true)
	draw_set_transform(Vector2.ZERO)
	var label="避开" if warn else "安全"
	if is_peace:label="已点亮" if lamps[i] else "点灯"
	elif lane==i and not warn:label="已就位"
	_pill(Rect2(x-65,551,130,40),Color("7e3839") if warn else Color("16594e"),20,edge)
	_text(x,579,str(i+1)+"  "+label,19,PEARL,true)

func _bell(x,y,s):
	draw_set_transform(Vector2(x,y),sin(18*chime_age)*maxf(0.,.43-chime_age),Vector2.ONE*s)
	_oval(0,14,46,11,Color("592e2e69"))
	draw_arc(Vector2(0,-46),10.,0.,TAU,24,Color("ffcc58"),6,true)
	_dot(0,10,10,Color("87412a"))
	_dot(0,8,8,Color("ffc24b"))
	_poly([Vector2(-34,6),Vector2(-27,-11),Vector2(-25,-29),Vector2(25,-29),Vector2(27,-11),Vector2(34,6)],Color("c36d27"))
	_oval(0,-26,25,22,Color("ffd777"))
	_poly([Vector2(-31,2),Vector2(-25,-23),Vector2(22,-23),Vector2(27,2)],Color("f9b440"))
	_line(-32,3,32,3,8,Color("fff09c"))
	_line(-23,-23,22,-23,4,Color("b86e2c"))
	_line(-15,-33,-11,-36,4,PEARL)
	_star(0,-11,8,PEARL)
	draw_set_transform(Vector2.ZERO)

func _button(area,title,hotkey,style):
	var p=area.position
	var w=area.size.x
	var h=area.size.y
	_pill(Rect2(p+Vector2(0,5),area.size),Color("042437"),26)
	_pill(area,style,26,Color("fff4d391"))
	var ink=INK if style==HONEY or style==FOAM else PEARL
	var two=not touch_only and hotkey!=""
	_text(p.x+w*.5,p.y+h*.5+(-1 if two else 9),title,24,ink,true)
	if two:_text(p.x+w*.5,p.y+h*.5+25,hotkey,15,Color(ink,.89))

func _draw():
	_scenery()
	_creature()
	for i in 3:_pier(i)
	for effect in ripples:
		var v=effect[1]/.89
		var c=Vector2(lerpf(effect[0],640.,v),lerpf(475.,253.,v))
		draw_set_transform(c,0,Vector2(1,.364))
		for r in [94,131]:draw_arc(Vector2.ZERO,r*sqrt(v)+24,0,TAU,44,Color(PEARL,1.-v),6,true)
		draw_set_transform(Vector2.ZERO)
		_star(c.x,c.y,16*(1.-v),PEARL)
	if not is_peace:
		_bell(player_x,489+3*sin(4*tick),.97 if not charged else 1.08)
		if charged:
			for i in 4:_star(player_x+43*sin(tick*3+1.57*i),458+17*cos(tick*3+1.57*i),6,HONEY)
	_pill(Rect2(24,23,338,72),Color("0a263fd9"),33,Color("c1e2cc52"))
	_text(101,66,"守闸夜" if boss else "潮声洞",23,PEARL,true)
	for i in 4:
		var x=193+i*42
		var c=CORAL if i<life else Color("57707b")
		_dot(x-6,53,8.5,c)
		_dot(x+6,53,8.5,c)
		_poly([Vector2(x-14,56),Vector2(x+14,56),Vector2(x,72)],c)
	_pill(EXIT,Color("12304ed9"),22,Color("b7d8d396"))
	_text(1192,65,"离开",20,PEARL)
	var target=3 if is_peace else _required()
	var value=lamps.count(true) if is_peace else hits
	var label="香草灯" if is_peace else "潮影小兽"
	if boss and not is_peace:label="守闸潮影   第 %d / 3 轮"%mini(3,hits/4+1)
	_text(640,48,label+"    %d / %d"%[value,target],22,PEARL,true)
	var gap=7
	var bw=(374.-gap*(target-1))/target
	for j in target:
		_pill(Rect2(453+j*(bw+gap),62,bw,10),HONEY if j<value else Color("477789"),5)
	if splash_age<.88 and not is_peace and result<0:
		_pill(Rect2(495,320,290,45),Color("822d38ec") if hurt else Color("0f4b4ce8"))
		_text(640,350,feedback,19,PEARL,true)
	draw_rect(Rect2(0,600,1280,200),Color("09293ad9"))
	var hint="换到安全栈道，再敲铜铃。浪到时结算，每波一次"
	if is_peace:hint="轻点三座栈道上的星光，送小兽回家"
	elif charged:hint="铃已响，请留在安全栈道" if not lane in blocked else "铜铃已响！快移到安全栈道"
	elif lane not in blocked:hint="站稳了！现在敲响铜铃"
	_text(640,636,hint,22,PEARL,true)
	if not is_peace:
		_pill(Rect2(0,597,1280,5),Color("12384a"),2)
		if pulse<.995:_pill(Rect2(0,597,1280*(1.-pulse),5),CORAL if pulse>.72 else FOAM,2)
	_button(LEFT,"左移","A",Color("26596a"))
	_button(RIGHT,"右移","D",Color("26596a"))
	_button(STRIKE,("点亮香草灯" if not lamps[lane] else "这盏已亮") if is_peace else ("已敲响 · 等浪退" if charged else "敲响铜铃"),"空格   /   J",FOAM if charged else HONEY)
	_button(CALM,"安抚中" if is_peace else "和平安抚","K",Color("1b695f"))
	if result>=0:
		draw_rect(Rect2(0,0,1280,800),Color("051d32ab"))
		_pill(Rect2(329,194,622,422),Color("103d52"),40,Color("ffdb9c"))
		for i in 5:_star(516+i*62,273+sin(tick*2+i)*4,19-abs(i-2)*5,HONEY)
		_text(640,350,("小兽平静下来了" if is_peace else "潮水退了") if result==1 else "在岸边歇一会儿",35,PEARL,true)
		_text(640,404,"水面映出了回家的路。" if result==1 else "不会损失物品，也可以用灯光安抚。",21,Color("a7eddd"))
		_button(SUBMIT,"继续旅程" if result==1 else "再试一次","回车",HONEY)
		if result==0:_text(640,573,"改用香草灯安抚",22,FOAM,true)
		else:
			_text(640,573,"香草灯引路" if is_peace else "铜铃合奏",20,FOAM,true)
		_pill(EXIT,Color("12304ed9"),22,Color("b7d8d396"))
		_text(1192,65,"离开",20,PEARL)
