extends Control

# The preview owns only a draft. Costs, field changes and an atomic save
# belong to the farm that opened this sheet.
signal finished(result:Dictionary)
var game
const FONT=preload("res://NotoFarm.ttf")
const ART=preload("res://life_art.gd")
const COST=[{},{"stone":1,"copper":1,"clay":2},{"stone":2,"copper":2,"clay":2},{"iron":1,"crystal":1,"clay":2}]
const NAMES={"stone":"石料","copper":"铜矿","clay":"陶泥","iron":"铁矿","crystal":"蓝晶"}
const APPLY=Rect2(897,600,287,75)
const EXPAND=Rect2(897,495,287,65)
const EXIT=Rect2(1080,27,155,62)
const INK=Color("194037")
const TEAL=Color("11695b")
const CREAM=Color("fff1d4")
const HONEY=Color("ffcf73")
const FOAM=Color("ceffef")
const SOIL=Color("845335")
const RUST=Color("ab4826")
const NONE=-79
const DUCK=preload("res://duck_round.gd")
const SWITCH=Rect2(222,24,255,70)
const CASK=preload("res://rain_cask.gd")
var cask=false
var stored=[]
var smart=false
var fixed=[]
var forecast=""
var level=1
var rows=[]
var built=0
var _age=0.
var _active=NONE
var _down=-1
var _over=-1
var _cursor=0
var _keyboard=false
var _done=false
var _cycle=0.
var _hint=""
var _until=0.
var _on=[0.,0.,0.,0.,0.]
var _ripe=[]
var _dry=[]
var _wet=[]
var _styles={}
var _disc:Texture2D
var _spray:Control
var _layer:SubViewport

static func cost(tier):
	if int(tier) not in [1,2,3]:return {}
	return COST[int(tier)].duplicate()

func valve(i):
	return Vector2(773,199+90*i)

func _ready():
	# Reuse the same soft edge in every valve, allowing CanvasItem to batch
	# the brass rings as textured quads at mobile resolutions.
	var fade=Gradient.new()
	fade.offsets=PackedFloat32Array([0.,.93,.995])
	fade.colors=PackedColorArray([Color.WHITE,Color.WHITE,Color(1.,1.,1.,0.)])
	var lut=GradientTexture2D.new()
	lut.width=96
	lut.height=96
	lut.fill=GradientTexture2D.FILL_RADIAL
	lut.fill_from=Vector2(.5,.5)
	lut.fill_to=Vector2(1.,.5)
	lut.gradient=fade
	_disc=lut
	size=Vector2(1280,800)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var saved=game.story.get("canal",{})
	if saved is Dictionary:
		built=clampi(int(saved.get("level",0)),0,3)
		if saved.get("rows") is Array:
			for r in saved.rows:
				if typeof(r) in [TYPE_FLOAT,TYPE_INT] and int(r)==r:
					if int(r) in range(5) and not int(r) in rows and rows.size()<built:
						rows.append(int(r))
	level=maxi(1,built)
	smart=saved.get("auto",false) and DUCK.available(game)
	fixed=saved.get("fixed",rows).map(func(i):return int(i))
	_plan()
	for i in rows:_on[i]=1.
	for i in 5:
		var need=0
		var wet=0
		var ripe=0
		for x in 7:
			var c=_cell(x,i)
			if c[0]<0:continue
			var crop=_crop(c)
			if c[0]>=game.CROP[crop][2]:ripe+=1
			elif c[1]:wet+=1
			else:need+=1
		_dry.append(need)
		_wet.append(wet)
		_ripe.append(ripe)
	# Print the planted beds once. Valves, water and controls stay live.
	_layer=SubViewport.new()
	_layer.size=Vector2i(662,482)
	_layer.transparent_bg=true
	_layer.disable_3d=true
	_layer.render_target_update_mode=SubViewport.UPDATE_ONCE
	_layer.handle_input_locally=false
	add_child(_layer)
	var map=Control.new()
	map.size=_layer.size
	map.mouse_filter=Control.MOUSE_FILTER_IGNORE
	map.draw.connect(_print_beds.bind(map))
	_layer.add_child(map)
	_spray=Control.new()
	_spray.size=size
	_spray.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_spray.draw.connect(_draw_spray)
	add_child(_spray)

func _cell(x,y):
	return game.field.get(str(y*7+x),[-2,false])

func _crop(c):
	return c[2] if c.size()>2 and game.CROP.has(c[2]) else "seed"

func _sfx(id,pitch):
	if game.get("sounds")!=null:game.sounds.play(id,-13.,pitch)

func _say(text):
	_hint=text
	_until=_age+2.6
	queue_redraw()

func _afford(tier):
	if tier<=built:return true
	for id in COST[tier]:
		if game.stock(id)<COST[tier][id]:return false
	return true

func _plan():
	if smart:rows=DUCK.today(game,level)
	forecast="有雨    ·    全田停水" if game.day%5==3 else DUCK.forecast(game,rows,level,smart)
	queue_redraw()

func _valid():
	if not _afford(level):return false
	if not smart and level>built and rows.is_empty():return false
	return rows.size()<=level

func _change(i):
	_cursor=i
	var swapping=false
	if i in rows:
		rows.erase(i)
		_sfx("foot",.75)
	else:
		if rows.size()>=level:
			rows.pop_front()
			swapping=true
		rows.append(i)
		_sfx("water",.84+i*.09)
	var total=0
	for n in rows:total+=_dry[n]
	if rows.is_empty():_say("都关上了。点一行田，试试从哪里引水。")
	elif not i in rows:_say("关上第 %d 行，余下的水能浇到 %d 格苗。"%[i+1,total])
	elif _dry[i]>0:
		_say(("换了水路，" if swapping else "")+"通水时能补浇 %d 格苗。"%total)
	elif _wet[i]>0:_say("第 %d 行已浇过。明早还会再给幼苗送水。"%(i+1))
	elif _ripe[i]>0:_say("第 %d 行已经成熟。收完可以在这里播下一茬。"%(i+1))
	else:_say("第 %d 行还是空的。种下新苗，明早就能浇到。"%(i+1))

func _accept(id):
	if _done or id==-1:return
	if id==9 and CASK.unlocked(game):
		cask=not cask
		if cask:
			stored=rows.duplicate()
			rows=[]
		else:rows=stored.duplicate()
		_hint=""
		_sfx("foot",1.1)
		queue_redraw()
		return
	if cask and id==7:
		_done=true
		finished.emit({})
		return
	if cask:
		var state=CASK.status(game)
		if id in range(5) and state==1:
			if _dry[id]>0:
				rows=[id]
				_sfx("water",1.)
				_hint=""
				queue_redraw()
			else:_say("这行没有缺水的苗，换一行试试。")
		elif id==6:
			if state==-1 and (game.stock("clay")<1 or game.stock("fiber")<2):
				_say("洞口采灯芯草，青瓷窑边取陶泥。")
			elif state==0 or (state==1 and rows.is_empty()):_say("需要满桶水和一行缺水的苗。")
			else:
				_done=true
				finished.emit({"barrel":-1 if state==-1 else rows[0]})
		return
	if id==8 and DUCK.available(game):
		if smart:rows=fixed.duplicate()
		else:fixed=rows.duplicate()
		smart=not smart
		_sfx("seed",1.15)
		_say("每天先浇等得久的苗，再看哪行缺水的苗多。点任意一行改回手动。" if smart else "已切回手动，选好的水阀每天都会开。")
	elif id in range(5):
		if smart:
			smart=false
			rows=[]
		_change(id)
	elif id==5:
		if built==0 or built==3:return
		if level>built:
			level=built
			while rows.size()>level:rows.pop_back()
			_sfx("foot",.93)
			_say("保留原来的水口。现在能同时浇 %d 行。"%level)
		elif _afford(built+1):
			level=built+1
			_sfx("seed",1.15)
			_say("还能再开一行。确认扩建才会用掉材料。")
		else:_say(_shortfall(built+1))
	elif id==6:
		if not _valid():
			_say(_shortfall(level) if not _afford(level) else "先点一行田，试开一个水阀。")
			return
		_done=true
		_sfx("ding",.8+.1*level)
		finished.emit({"level":level,"rows":rows.duplicate(),"auto":smart})
	elif id==7:
		_done=true
		finished.emit({})
	if not _done:_plan()

func _shortfall(tier):
	if game.stock("clay")<2:return "还差陶泥。去青瓷坡的窑边看看。"
	if tier==3:return "往回声石窟深处走，晶洞里有铁矿和蓝晶。"
	return "回声石窟的苔井里，能挖到石料和铜矿。"

func _hit(p):
	if CASK.TAB.has_point(p) and CASK.unlocked(game):return 9
	if not cask and SWITCH.has_point(p) and DUCK.available(game):return 8
	if EXIT.has_point(p):return 7
	if APPLY.has_point(p):return 6
	if EXPAND.has_point(p) and built in [1,2]:return 5
	if Rect2(67,154,755,450).has_point(p):
		return floori((p.y-154.)/90.)
	return -1

func _reset():
	_down=-1
	_active=NONE
	_over=-1
	queue_redraw()

func _notification(kind):
	if kind in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_reset()

func _input(e):
	if _done or not is_visible_in_tree():return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if e.echo or not e.pressed:return
		if e.keycode==KEY_ESCAPE:_accept(7);return
		if _active!=NONE:return
		_keyboard=true
		_over=-1
		if e.keycode in [KEY_UP,KEY_W,KEY_DOWN,KEY_S,KEY_TAB]:
			_cursor=posmod(_cursor+(-1 if e.keycode in [KEY_UP,KEY_W] else 1),5)
			queue_redraw()
		elif e.keycode in [KEY_E,KEY_SPACE]:_accept(_cursor)
		elif e.keycode>=KEY_1 and e.keycode<=KEY_5:_accept(int(e.keycode)-KEY_1)
		elif e.keycode==KEY_R:_accept(9)
		elif e.keycode==KEY_D:_accept(8)
		elif e.keycode==KEY_U:_accept(5)
		elif e.keycode in [KEY_ENTER,KEY_KP_ENTER]:_accept(6)
		return
	if not (e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag):return
	get_viewport().set_input_as_handled()
	if e.device==InputEvent.DEVICE_ID_EMULATION:return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
	var id=-2 if e is InputEventMouse else e.index
	if _active!=NONE and _active!=id:return
	var t=_hit(get_global_transform_with_canvas().affine_inverse()*e.position)
	if _over!=t or _keyboard:
		_over=t
		_keyboard=false
		queue_redraw()
	if e is InputEventScreenDrag or e is InputEventMouseMotion:return
	if e.canceled:_reset()
	elif e.pressed and _active==NONE:
		_active=id
		_down=t
		queue_redraw()
	elif not e.pressed and _active==id:
		var action=_down if t==_down else -1
		_reset()
		_accept(action)

func _process(dt):
	if _done:return
	_age+=dt
	_cycle+=dt
	if _hint!="" and _age>=_until:
		_hint=""
		queue_redraw()
	for i in 5:
		var previous=_on[i]
		_on[i]=move_toward(previous,1. if i in rows else 0.,dt*(1.48 if i in rows else 2.8))
		if previous!=_on[i]:
			queue_redraw()
			if _on[i]==0.:_spray.queue_redraw()
	if _cycle>=.045 and (not rows.is_empty() or _on.max()>0.):
		_cycle=0.
		_spray.queue_redraw()

func _card(x,y,w,h,c,r=7):
	var key=[c,r]
	if not _styles.has(key):
		var b=StyleBoxFlat.new()
		b.bg_color=c
		b.set_corner_radius_all(r)
		b.anti_aliasing_size=.88
		_styles[key]=b
	draw_style_box(_styles[key],Rect2(x,y,w,h))

func _dot(x,y,r,c):draw_texture_rect(_disc,Rect2(x-r,y-r,2*r,2*r),false,c)
func _stroke(x,y,u,v,s,c):draw_line(Vector2(x,y),Vector2(u,v),c,s)
func _shape(coords,c):
	var a=PackedVector2Array()
	for i in range(0,coords.size(),2):a.append(Vector2(coords[i],coords[i+1]))
	draw_colored_polygon(a,c)
func _spark(x,y):
	_shape([x,y-8,x+2,y-2,x+7,y,x+2,y+2,x,y+8,x-2,y+2,x-7,y,x-2,y-2],Color("fffbde"))

func _text(x,y,w,t,sz,col=INK,center=false,bold=false):
	var fs=sz
	while fs>15 and FONT.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>w:fs-=1
	var p=Vector2(x,y+fs*.352)
	var align=HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	if bold:draw_string_outline(FONT,p,t,align,w,fs,1,col)
	draw_string(FONT,p,t,align,w,fs,col)

func _button(rect,id,t,main,enabled):
	var hot=_over==id
	var down=_down==id and hot
	var x=rect.position.x
	var y=rect.position.y+(2 if down else 0)
	var w=rect.size.x
	var h=rect.size.y
	var fill=(INK if hot else TEAL) if main else (Color("ffdc8e") if hot else Color("ffe2a5"))
	if not enabled:fill=Color("e7dfc9")
	_card(x,y+4,w,h,Color("dab380") if not main or not enabled else Color("0c483f"),19)
	_card(x,y,w,h,fill,19)
	_text(x,y+h*.5,w,t,25 if main else 22,(CREAM if main else INK) if enabled else Color("7e725f"),true,true)

# Soil, sprouts and fruit are painted at their actual positions in the save.
func _leaf(m,p,a,r,c):
	var d=Vector2.from_angle(a)*r
	var s=d.orthogonal()*.26
	m.draw_colored_polygon(PackedVector2Array([p,p+.38*d+s,p+.8*d+s*.73,p+d,p+.8*d-.73*s,p+.38*d-s]),c)
	m.draw_line(p+d*.1,p+d*.72,Color("436634bb"),1.5)

func _plant(m,p,c):
	var crop=_crop(c)
	var mature=c[0]>=game.CROP[crop][2]
	var large=c[0]>0
	var scale=1. if mature else (.83 if large else .64)
	m.draw_set_transform(p,0.,Vector2.ONE*scale)
	m.draw_circle(Vector2(0,6),17,Color("46281655"))
	if mature:
		if crop=="seed":
			m.draw_colored_polygon(PackedVector2Array([Vector2(-14,-4),Vector2(9,-6),Vector2(-9,20)]),Color("c15c2c"))
			m.draw_circle(Vector2(0,-1),14,Color("f5882f"))
			m.draw_line(Vector2(-6,1),Vector2(4,1),Color("ffb856"),3)
			m.draw_circle(Vector2(-5,-6),4,Color("ffd482"))
		elif crop=="psd":
			for i in [-1,1,0]:
				m.draw_circle(Vector2(i*9,-3),13,Color("e87515") if i else Color("ffa02a"))
		else:
			for i in [-1,1]:
				m.draw_circle(Vector2(i*8,-4+i*4),12,Color("d53c26"))
				m.draw_circle(Vector2(i*8,-6+i*4),10,Color("f04d2c" if crop=="tsd" else "e43236"))
				m.draw_circle(Vector2(i*8-3,-10+i*4),3,Color("ffc577"))
	var root=Vector2(0,-9 if mature else 3)
	for j in 5:
		_leaf(m,root,-3.42+j*.89,21.+(7. if j%2 else 0),[Color("469043"),Color("80bc38"),Color("9dd43d"),Color("6ca92e"),Color("8acb4b")][j])
	m.draw_circle(root,4,Color("d6ef74"))
	m.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)

func _print_beds(m):
	for r in 5:
		var y=47+r*90
		for j in 7:
			var x=115+j*72
			var c=_cell(j,r)
			m.draw_set_transform(Vector2(x,y),0.,Vector2(1.,.62))
			m.draw_circle(Vector2(0,9),35,Color("674022"))
			m.draw_circle(Vector2(0,-2),35,Color("db9b5c"))
			m.draw_circle(Vector2(0,1.5),35,Color("a86236") if c[0]>=-1 else Color("bb7545"))
			m.draw_circle(Vector2(.5,3),31,Color("a15c30") if c[0]>=-1 else Color("b36f40"))
			if c[0]>=0 and c[1]:m.draw_circle(Vector2.ZERO,34,Color("73432e"))
			if c[0]==-1:
				for a in [-1,0,1]:
					m.draw_line(Vector2(a*14-3,-20),Vector2(a*14+3,20),Color("713a22"),5.)
					m.draw_line(Vector2(a*14-1,-20),Vector2(a*14+5,20),Color("e29c59"),2.)
			for i in 9:
				var a=sin((x+y)*.17+i)*28
				var b=cos(i*2.3)*18
				m.draw_circle(Vector2(a,b),2.6,Color("6430167d") if i%2 else Color("ffca8669"))
			m.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
			if c[0]>=0:
				_plant(m,Vector2(x,y),c)
				if c[0]<game.CROP[_crop(c)][2]:
					m.draw_circle(Vector2(x+22,y+10),10,Color("473329"))
					m.draw_circle(Vector2(x+22,y+10),8,Color("5fe7e3" if c[1] else "ffe16c"))
					m.draw_circle(Vector2(x+20,y+8),2.2,Color("ffffff"))

func _drop(p,s,col):
	draw_set_transform(p,0.,Vector2.ONE*s)
	_shape([0,-17,9,-4,11,2,-11,2,-9,-4],col)
	_dot(0,2,11,col)
	_dot(-4,1,3,Color("ffffffaa"))
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)

func _draw_valve(i):
	var p=valve(i)
	var o=_on[i]
	var on=i in rows
	var hot=i==_over or _keyboard and _cursor==i
	# Blue-glazed gutter and soldered junction, separated from the plants.
	var y=p.y+32
	_stroke(720,y,763,y,15,Color("462c1f"))
	_card(134,y-8,628,16,Color("6b371f"),8)
	_card(137,y-6,623,10,Color("dda460"),5)
	_card(140,y-4,618,7,Color("75482e"),4)
	if o>0.:
		_card(756-o*615,y-4,o*615,7,Color("57d9d9"),3)
		for x in 7:
			var v=168+72*x
			if v<756-o*615:continue
			_stroke(v,y,v,y-9,4,FOAM)
			_dot(v,y-9,3,FOAM)
	if hot:_dot(773,p.y,41,HONEY)
	_dot(773,p.y+4,37,Color("503525"))
	_dot(773,p.y,37,Color("ffdb8d" if on else "d49550"))
	for k in 4:
		var small=Vector2.from_angle(PI/4+k*PI/2)*34
		_dot(p.x+small.x,p.y+small.y,2,Color("925326"))
	_dot(773,p.y,31,Color("99562f"))
	_dot(773,p.y,29,Color("267885" if on else "543929"))
	_dot(773,p.y-1,24,Color("41c6c4" if on else "885534"))
	draw_set_transform(p,lerpf(-PI/2,0.,smoothstep(0.,.5,o)),Vector2.ONE)
	_stroke(-24,4,24,4,16,Color("563a26"))
	_stroke(-26,0,26,0,15,Color("ffbd55"))
	_stroke(-26,-4,26,-4,4,Color("fff0a3"))
	_dot(0,0,10,Color("ef9941"))
	_dot(0,0,6,Color("fff1b5"))
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
	_card(72,p.y-25,52,47,TEAL if on else Color("69452e"),17)
	_text(72,p.y-2,52,str(i+1),24,FOAM if on else CREAM,true,true)
	var n=_dry[i]
	_card(647,p.y-22,75,43,Color("14555a" if on else "67422c"),14)
	if n>0:
		_drop(Vector2(668,p.y-1),.81,FOAM if on else HONEY)
		_text(683,p.y-1,36,str(n),24,FOAM if on else CREAM,true,true)
	else:
		var word="已浇" if _wet[i]>0 else ("可收" if _ripe[i]>0 else "空行")
		_text(648,p.y,73,word,19,FOAM if on else CREAM,true)

func _panel():
	_card(862,119,360,588,Color("092620b3"),34)
	_card(862,111,360,588,CREAM,34)
	var more=level>built
	var title="接上分水槽" if built==0 else ("再添一条水路" if more else "田边分水槽")
	_text(897,162,291,title,34,INK,false,true)
	_text(898,213,288,"同时可浇 %d 行   ·   已选 %d 行"%[level,rows.size()],21,TEAL)
	_stroke(897,249,1185,249,2,Color("d8c5a5"))
	if built<3:
		var tier=built+1
		_text(897,278,280,"建造用料" if built==0 else "扩到 %d 行用料"%tier,21,SOIL)
		_text(1067,278,115,"现有 / 需要",18,SOIL,true)
		var j=0
		for id in COST[tier]:
			var y=327+j*60
			var n=game.stock(id)
			var price=COST[tier][id]
			ART.icon(self,id,922,y,.76)
			draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
			_text(962,y,97,NAMES[id],23,INK)
			_text(1067,y,115,"%d  /  %d"%[n,price],23,TEAL if n>=price else RUST,true,true)
			if j<2:_stroke(898,y+31,1180,y+31,1.,Color("ead3ad"))
			j+=1
		if built==0:
			_text(894,526,295,"先把材料放进背包。" if not _afford(tier) else ("小鸭会在每天清早选行。" if smart else "选一行田。建好后还能改。"),21,TEAL,true)
		else:_button(EXPAND,5,"暂不扩建" if more else "扩建到 %d 行"%tier,false,_afford(tier) or more)
	else:
		_text(898,293,281,"三条水路都接好了",26,INK,true,true)
		for i in 3:
			var y=363+70*i
			var n=rows[i] if i<rows.size() else -1
			_drop(Vector2(929,y),1.04,Color("48beb8" if n>=0 else "d6bf9c"))
			var status="空闲" if n<0 else "第 %d 行   ·   补浇 %d 格"%[n+1,_dry[n]]
			_text(967,y,207,status,22,TEAL if n>=0 else SOIL)
	var label="建好并通水" if built==0 else ("扩建并通水" if more else ("确认关水" if rows.is_empty() else "确认通水"))
	if smart:label="建好并巡田" if built==0 else ("扩建并巡田" if more else "确认巡田")
	if not _afford(level):label="还缺材料"
	_button(APPLY,6,label,true,_valid())

func _rivet(x,y):
	_dot(x,y+1,5,Color("994c24"))
	_dot(x,y,4,Color("e08c43"))
	_dot(x-1,y-1.5,2,Color("ffedaa"))

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("072b2ae8"))
	for side in [-1,1]:
		var center=Vector2(640+side*711,754)
		for j in 6:
			draw_arc(center,129+j*16,PI*.5 if side==1 else -PI*.5,PI*1.5 if side==1 else PI*.5,34,Color("8aeed514"),2.4)
		for j in 3:
			draw_arc(Vector2(640-side*683,0),128+j*11,0.,PI,36,Color("8aeed514"),2.4)
	_card(47,32,158,58,Color("0e5045"),21)
	_drop(Vector2(78,62),.89,Color("70d3d1"))
	_text(102,61,100,"分水口",24,CREAM,false,true)
	if cask:
		_text(233,60,799,"雨桶单独放水，只浇这一次。日常水阀保持原样。",24,CREAM)
	elif DUCK.available(game):
		_card(222,24,255,70,HONEY if smart else Color("327264"),23)
		_dot(261,59,24,INK)
		_dot(259,58,17,Color("ffda68"))
		_dot(266,55,3,INK)
		_card(268,59,15,8,Color("ed872f"),4)
		_text(291,59,177,"小鸭巡田  ✓" if smart else "请小鸭巡田",24,INK if smart else CREAM,true,true)
	else:_text(232,59,255,"手动选行",24,CREAM)
	if not cask:_text(509,40,556,"今天    "+(DUCK.describe(rows,_dry) if rows else ("巡完了，先歇脚" if smart else "水阀关闭")),22,CREAM)
	if not cask:_text(509,77,556,"明早    "+(forecast if smart or rows else "水阀关闭"),22,FOAM)
	_card(1080,27,155,62,Color("5b8c7c") if _over==7 else Color("265950"),23)
	_text(1080,58,155,"×   离开",23,CREAM,true)
	_card(47,121,795,589,Color("08241e"),35)
	_card(47,111,795,589,Color("70432b"),35)
	_card(47,111,795,581,Color("da914b"),35)
	_card(52,115,785,569,Color("f1b96a"),31)
	_card(60,124,769,550,Color("955633"),27)
	for x in [70,817]:
		for y in [133,665]:_rivet(x,y)
	_card(64,130,761,537,Color("43754a"),24)
	_card(69,134,751,483,Color("8b633a"),19)
	for i in 5:
		var y=valve(i).y
		var col=Color("986039" if i%2 else "9c643a")
		if _over==i or _keyboard and _cursor==i:col=Color("b17b48")
		if _on[i]>0.:col=col.lerp(Color("5c4937"),_on[i])
		_card(70,y-49,674,85,col,20)
	draw_texture(_layer.get_texture(),Vector2(53,152))
	_card(752,142,41,475,Color("653523"),16)
	_card(755,142,35,471,Color("d09051"),14)
	_card(759,144,27,464,Color("10585b"),11)
	_card(762,144,21,462,Color("39bfc6"),9)
	_card(765,144,5,462,Color("98eee0"),3)
	for i in 5:_draw_valve(i)
	_dot(94,640,7,Color("ffe16c"))
	_text(112,640,117,"待浇的苗",19,CREAM)
	_dot(256,640,7,Color("5fe7e3"))
	_text(273,640,121,"浇过的苗",19,CREAM)
	var hint="1 至 5 调阀    回车确认" if built in [0,3] else "1 至 5 调阀    U 扩建    回车确认"
	if cask:hint="选一行补水" if CASK.status(game)==1 else "田里现在的样子"
	elif not _keyboard:hint="点田垄或转右侧的铜阀"
	_text(392,640,410,hint,20,CREAM,true)
	var unlocked=CASK.unlocked(game)
	if unlocked:
		var tab=["做一只雨桶","雨桶  ·  等雨","雨桶  ·  水满了"][CASK.status(game)+1]
		_button(CASK.TAB,9,("回分水槽" if cask else tab)+("   R" if _keyboard else ""),false,true)
	if cask:
		_barrel()
		return
	_panel()
	var text=_hint
	if text=="":
		if not _afford(level):text=_shortfall(level)
		elif smart:text="先照顾等水久的苗，同样久就先浇缺水多的行。点田地切回手动。"
		elif built==0:text="水滴旁的数字是待浇的苗数。先试试哪一行最缺水。"
		elif rows.size()>=level:text="水路都在用。点已选行可关水，点别行可换掉最早开的水阀。"
		else:text="点选一行来试水，确认后这些水阀会保持开启。"
	_text(56,748,786 if unlocked else 1164,text,20 if unlocked else 23,CREAM,true)

func _draw_spray():
	for i in 5:
		var flow=_on[i]
		if flow<=0.:continue
		var y=valve(i).y+31
		var w=615*flow
		for j in 7:
			var offset=fmod(j*88.+_age*121.,615.)
			if offset>w-10:continue
			_spray.draw_texture_rect(_disc,Rect2(747-offset,y-2,11,3),false,Color("edffffcb"))
		for j in 7:
			var x=168+j*72
			if x<756-w:continue
			var q=fmod(_age*1.3+j*.17,1.)
			var pt=Vector2(x+6.*q,y-9.-sin(q*PI)*11.)
			var r=3.2*(1.-q)
			_spray.draw_texture_rect(_disc,Rect2(pt-Vector2(r,r),2.*Vector2(r,r)),false,Color("ddfcff"))

func _barrel():
	var state=CASK.status(game)
	_card(862,119,360,588,Color("092620b3"),34)
	_card(862,111,360,588,CREAM,34)
	_text(878,165,328,"旧闸板雨桶",32,INK,true,true)
	_card(948,246,188,146,Color("804326"),27)
	for i in 7:_card(955+i*25,249,23,136,Color(["cd713a","f7ab54","dc8743"][i%3]),10)
	for y in [270,350]:
		_card(944,y,196,20,TEAL,7)
		for x in [962,1003,1081,1122]:_dot(x,y+9,4,HONEY)
	_card(1032,318,20,48,Color("89421c"),6)
	_card(1019,313,46,13,Color("d94726"),5)
	_dot(1042,360,15,Color("ffcf73"))
	_dot(1042,361,8,SOIL)
	_card(944,213,196,47,Color("f6b759"),23)
	_card(952,221,180,31,Color("49c3ce" if state==1 else "86432a"),15)
	if state==1:
		_card(976,229,64,6,FOAM,3)
		_drop(Vector2(1042,407),.83,TEAL)
	var title="赵伯的旧木板  ×  1"
	var line="灯芯草 %d / 2    陶泥 %d / 1"%[game.stock("fiber"),game.stock("clay")]
	var tip="用灯芯草扎紧木板，再用陶泥封住桶缝。"
	var label="箍桶并接水"
	var ok=game.stock("fiber")>=2 and game.stock("clay")>=1
	if state>=0:
		ok=state==1 and not rows.is_empty()
		title="满桶水  ·  能浇一行" if state else "雨桶空了"
		line="再过 %d 天有雨，能接满"%CASK.until_rain(game)
		tip="选左边的一行，确认后才会放水。" if state else "下雨时自动接水，不用回来等。"
		label=("浇第 %d 行  ·  %d 格"%[rows[0]+1,_dry[rows[0]]] if ok else "点选缺水的行") if state else "等待下雨"
	_text(880,463,324,title,24,INK,true,true)
	_text(880,523,324,line,21,TEAL,true)
	_button(APPLY,6,label,true,ok)
	_text(56,748,786,_hint if _hint!="" else tip,22,CREAM,true)
