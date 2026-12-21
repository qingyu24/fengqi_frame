extends "res://conversation_page.gd"

const WATER=["river","well","rain"]
const TAG=["东桥河水","石砌水井","屋檐雨桶"]
const STAIN=["河泥","井绳","橘叶"]
const HUE=[Color("317886"),Color("ac5737"),Color("558252")]
const DARK=Color("143e3e")
const NOTE=Color("ffefca")
const PAGES=[
	["今早我把信摊在东桥上，风一吹，纸角掉进了河里。","捞起来，半个门牌化成一团蓝。","我送错了四次。第五次按她说的，写了船的颜色。"],
	["亭下那根绳子我换了。旧园井边那根，先别扔。","把弯过桶沿的那截夹给你。替我在新木牌上留一格。","你要刻名字，留一块空的。明年负责检查的人也得签。"],
	["屋檐下那桶雨，我留给七号枝了。","今早开了一树空花。来年接枝，记得给帮忙的人算工钱。","树能接在别人家的根上。工钱不能。"]]
const CLUES=["蓝墨水边留着细泥。东桥的河水晒干，也会有白圈吗？","夹进信里的麻线结了白粒。取一瓶旧园井水，晒干看看。","叶尖还粘着屋瓦的红屑。旧园檐下有雨水，可以拿来比。"]
var author=0
var origin=-1
var light=0.
var aim=0.
var drag=-2
var last_x=0.
var old_light=0.
var moved=false
var marks=[false,false,false]
var failed=false
var retry_stop=false

func start(book,person):
	b=book
	g=b.game
	origin=person
	author=person if person in [0,1,2] else 0
	size=Vector2(1280,800)
	mouse_filter=MOUSE_FILTER_STOP
	zones={"back":Rect2(1018,42,190,66),"send":Rect2(864,640,330,83),"light":Rect2(396,145,798,436)}
	for i in 3:zones[str(i)]=Rect2(80,150+148*i,285,130)

func back():
	dispose()
	if origin>=0:b.inspect_person(origin)
	else:b.open_page(0)

func available():
	return g.story.m==6 and g.story.sleep_until<=g.day and b.BAY_LIFE.testing(g) and b.BAY_LIFE.need(g,WATER[author])

func update_waypoint():
	zones.erase("stop")
	if author!=0 and available() and b.BAY_LIFE.need(g,"river") and g.bay.active!="D" and marks[author]:
		zones.stop=Rect2(532,640,310,83)

func act(k):
	if not live:return
	if k=="back":back();return
	if k in ["0","1","2"]:
		author=int(k)
		failed=false
		light=1. if marks[author] else 0.
		aim=light
		update_waypoint()
	elif k=="light":aim=1. if aim<.5 else 0.
	elif k in ["send","stop"]:
		if not marks[author]:aim=1.;return
		if not available():back();return
		var old=g.market_snapshot()
		var d=b.BAY_LIFE.data(g)
		d.trace=WATER[author]
		d.stopover=(k=="stop" or (failed and retry_stop)) and zones.has("stop")
		retry_stop=d.stopover
		g.story.orchard=d
		if not g.save_game():
			g.market_restore(old)
			failed=true
			queue_redraw()
			return
		dispose()
		b.BAY_LIFE.mark(b)
		return
	queue_redraw()

func _process(dt):
	if drag!=-2 or light==aim:return
	light=move_toward(light,aim,dt*3.3)
	reveal()

func reveal():
	if light>=.98 and not marks[author]:
		marks[author]=true
		update_waypoint()
		g.sounds.play("seed")
	queue_redraw()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and drag!=-2:
		drag=-2
		light=old_light
		queue_redraw()

func _input(e):
	if not live or not is_visible_in_tree():return
	if e is InputEventKey and e.pressed and not e.echo and drag==-2 and finger==-2:
		var keys={KEY_1:"0",KEY_2:"1",KEY_3:"2",KEY_SPACE:"light",KEY_ENTER:"send",KEY_KP_ENTER:"send"}
		if keys.has(e.keycode):
			get_viewport().set_input_as_handled()
			act(keys[e.keycode])
			return
	if e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventScreenDrag or e is InputEventMouseMotion:
		if e.device==InputEvent.DEVICE_ID_EMULATION:return
		if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
		var p=get_global_transform_with_canvas().affine_inverse()*e.position
		var id=e.index if e is InputEventScreenTouch or e is InputEventScreenDrag else -1
		var motion=e is InputEventScreenDrag or e is InputEventMouseMotion
		if drag!=-2:
			get_viewport().set_input_as_handled()
			if id!=drag:return
			if motion:
				if absf(p.x-last_x)>8:moved=true
				light=clampf(old_light+(p.x-last_x)/330.,0.,1.)
				queue_redraw()
			elif not e.pressed:
				drag=-2
				if e.canceled:light=old_light
				else:aim=(1. if light>.46 else 0.) if moved else (1. if aim<.5 else 0.)
				reveal()
			return
		if not motion and e.pressed and finger==-2 and hit(p)=="light":
			get_viewport().set_input_as_handled()
			last_x=p.x
			drag=id
			moved=false
			old_light=light
			return
	super._input(e)

func vignette(x,y,i,s):
	draw_set_transform(Vector2(x,y),0.,Vector2.ONE*s)
	var col=HUE[i]
	_dot(0,0,50,Color(col,.13))
	if i==0:
		_stroke(-44,-6,44,-6,5,col)
		for j in [-33,-12,12,33]:_stroke(j,-21,j,9,4,col)
		_stroke(-42,-17,42,-17,3,col)
		for j in 3:
			for k in 4:
				var a=-40+20*k
				_stroke(a,13+j*7,a+10,10+j*7,2,col)
				_stroke(a+10,10+j*7,a+20,13+j*7,2,col)
	elif i==1:
		_card(-31,1,62,31,col,7)
		for j in [-23,23]:_stroke(j,-23,j,1,5,col)
		_shape([-39,-20,0,-44,39,-20],col)
		_stroke(0,-24,0,-6,2,col)
		_card(-9,-10,18,15,DARK,3)
		_stroke(-25,16,25,16,2,NOTE)
	else:
		_card(-22,-10,44,48,col,9)
		for j in [0,25]:_stroke(-24,j,24,j,5,DARK)
		for j in [-30,-12,6,24]:_stroke(j+5,-37,j,-21,4,col)
	draw_set_transform(Vector2.ZERO)

func _draw():
	_card(0,0,1280,800,Color("112e32f6"),0)
	_card(45,24,1190,738,DARK,32,Color("b29864"),2)
	_text(85,78,410,"潮印邮局    /    三封回信",30,NOTE,false,true)
	var subtitle="陆笙的油壶在纸上压了一块深印。" if g.story.choices[5]==1 else "最上面那只信封，边角结了一圈白霜。"
	if zones.has("stop"):subtitle=CLUES[author]
	elif g.story.get("workshop",{}).get("saw_dark",false):subtitle="那晚，下湾码头没有回灯。船上的人呢？"
	_text(478,78,525,subtitle,21,Color("b6e4cf"))
	_card(1018,42,190,66,Color("225354"),26,NOTE)
	_text(1018,75,190,"回镇民册" if origin>=0 else "读程汐的信",22,NOTE,true)
	for i in 3:
		var y=150+i*148
		var col=HUE[i]
		_card(80,y,285,130,NOTE if i==author else Color("e2d1ac"),15,COIN if i==author else DARK,4)
		_shape([88,y+8,357,y+8,222,y+86],Color("fff4d7"))
		_stroke(90,y+8,222,y+86,2,Color("cbb58d"))
		_stroke(222,y+86,355,y+8,2,Color("cbb58d"))
		_dot(222,y+79,21,col)
		_text(193,y+78,58,str(i+1),21,PALE,true)
		_text(98,y+33,113,b.D.PEOPLE[i][0],25,DARK,false,true)
		vignette(324,y+32,i,.43)
		if marks[i]:_text(260,y+103,94,STAIN[i],19,col,true)
	_card(396,145,798,436,Color("dac8a3").lerp(Color("ffedb5"),light),17)
	_card(408,156,774,413,Color("f6e6c7").lerp(Color("fff9d9"),light),10)
	var col=HUE[author]
	_text(449,201,512,b.D.PEOPLE[author][0]+"    /    "+["桥上丢的半个门牌","换下来的井绳","留给七号枝的雨"][author],28,col,false,true)
	for j in 3:
		_stroke(447,292+j*53,1142,292+j*53,1,Color("d5c6a3"))
		_text(447,269+j*53,693,PAGES[author][j],24,INK)
	_card(1080,174,64,64,Color(col,.12),4,col)
	vignette(1112,206,author,.56)
	for j in 12:_dot(1083+5*j,174,2,PALE)
	_card(444,429,698,112,Color("ebd9b7").lerp(Color("f9dc99"),light),16)
	vignette(523,485,author,.89)
	if author==0:
		for j in 22:_dot(675+sin(j*73)*73,483+cos(j*18)*19,2+j%5,Color("43658599"))
		draw_arc(Vector2(845,485),44,.3,5.95,54,PALE,6,true)
		if g.story.choices[5]==1:_dot(892,473,32,Color("90572255"))
	elif author==1:
		for j in 21:
			var y=485+18*sin(j*.47)
			_stroke(597+j*16,y,608+j*16,y-8,10,Color("a47642"))
			_dot(607+j*16,y-8,2+j%4,PALE)
	else:
		for j in 5:_leaf(755,490,j*1.26,.65*(64 if j%2 else 76),Color("c28834"))
		_dot(755,490,14,Color("f9ce67"))
		_leaf(775,494,.12,107,col)
	if light>.01:_text(931,486,184,TAG[author],24,Color(DARK,light),true,true)
	if light<.998:
		var x=454+680*light
		_card(x,436,680*(1.-light),98,Color("83735f").lerp(Color("ab906a"),light),6)
		if light<.5:_text(x+34,485,280,"向右推开遮光纸   →",23,PALE,true)
		_stroke(x+4,446,x+4,523,5,COIN)
	_text(84,653,754,"程汐    /    "+STAIN[author] if marks[author] else "把信举到窗前",23,COIN)
	var hint=CLUES[author] if marks[author] else "点信纸或向右滑，看看纸背夹了什么。"
	if zones.has("stop"):
		_card(532,640,310,83,Color("245856"),26,NOTE)
		_text(532,681,310,"顺路先取河水",23,PALE,true)
		hint="东桥取水后，接着去"+TAG[author]+"。"
	if failed:hint="没能保存路线。原来的记录还在，可以重试。"
	_text(84,704,424 if zones.has("stop") else 753,hint,22,PALE)
	_card(864,640,330,83,COIN,26)
	var label="标出"+TAG[author] if available() else ("回镇民册" if origin>=0 else "读程汐的信")
	if not marks[author]:label="透光查看"
	if failed:label="重试顺路取水" if retry_stop else "重新保存"
	_text(864,681,330,label,25,DARK,true,true)
