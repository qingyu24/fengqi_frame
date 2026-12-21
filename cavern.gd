extends Control
## Windfarm • nine rooms of the Echo Caves.
## Exit, rescue and fast travel discard the current room but never its receipts.
signal closed()
const Echo=preload("res://echo_duck.gd")
var duck
var game

const FONT=preload("res://NotoFarm.ttf")
const TITLES=["苔井","晶洞","潮心"]
const BOSSES=["苔冠长老","晶甲守卫","潮心灵鲸"]
const MINIONS=["软苔团","蓝晶灵","浪花兽"]
const NAMES={"stone":"石料","copper":"铜矿","slime":"凝露","fiber":"灯芯草","iron":"铁矿","crystal":"蓝晶","pearl":"潮珠","core":"回声核"}
const MINERALS=[["copper","stone","fiber","copper","stone"],["iron","crystal","copper","iron","stone"],["pearl","crystal","iron","pearl","copper"]]
const GEM={"stone":Color("e6dcc8"),"copper":Color("ff9a56"),"slime":Color("82e1bc"),"fiber":Color("b5e661"),"iron":Color("cfdeff"),"crystal":Color("59edff"),"pearl":Color("ffe2d1"),"core":Color("ffbd54")}
const WHITE=Color("fff8dc")
const AMBER=Color("ffca66")
const TEAL=Color("74f7ce")
const INK=Color("0f2034")
const RED=Color("ff7967")
const SHADOW=Color("06132679")
const ENTRY=Vector2(616,548)
const GATE=Vector2(1043,247)
const EXIT_RECT=Rect2(1146,22,111,56)
const MODE_RECT=Rect2(958,22,174,56)
const LIFT_RECT=Rect2(811,22,133,56)
const EAT_RECT=Rect2(424,696,177,79)
var SKIP_RECT=Rect2(617,696,160,79)
var ACT_RECT=Rect2(793,689,250,92)
var NEXT_RECT=Rect2(1059,696,193,79)
const RESUME_RECT=Rect2(481,508,318,69)
const STEP=Vector2(1.,.69)
const SKINS=[
	["0a2b35","1a5050","347165","5d9275","9ace72","c1f495","50cfb4"],
	["141d3e","313668","545783","6e77a0","a4ace5","96ecff","6fb4ff"],
	["0d203b","1e4363","296481","4b8c9d","75c8c4","ffca91","4ee8ec"]]
# Five hand-placed ore deposits and two or three encounters per room.
const LAYOUTS=[
	[225,496,473,392,228,273,847,516,762,256, 700,377,931,391],
	[262,305,428,513,830,284,655,389,1064,472, 313,400,528,249,922,365],
	[244,446,404,258,869,485,981,357,568,411, 682,270],
	[328,414,187,256,788,488,995,352,621,260, 462,274,732,392],
	[263,522,441,354,784,239,951,485,653,455, 191,333,595,278,997,354],
	[236,499,443,289,1041,455,848,338,385,457, 645,302],
	[284,297,375,509,628,250,826,443,1085,495, 245,417,553,356,938,294],
	[185,436,406,265,657,378,939,478,833,275, 371,386,750,488,1036,384],
	[203,383,451,519,937,373,835,511,482,241, 684,297]]
const ETCHINGS=[
	"井壁刻痕  ·  苔根追着脚印冒头，等它扎根再走",
	"矿工刻痕  ·  晶缝沿矿车轨道裂开，往左右让",
	"潮尺刻痕  ·  鲸身边的水最静，涨潮时靠近它"]
const MOVES=["扎根  ·  离开脚下红圈","晶裂  ·  向左右移出红带","回潮  ·  贴近灵鲸或退到外圈"]
const EYE=121.
var stage=1
var zone=0
var palette=[]
var location=ENTRY
var destination=ENTRY
var direction=Vector2(1,0)
var mode="play"
var peaceful=false
var active=false
var done=false
var hp=6
var mined=0
var tick=0.
var stride=0.
var attack=0.
var swing_is_pick=false
const PARRY_TIME=.24
const RIPOSTE_TIME=2.4
var riposte=0.
var travel_m=0.
var slide=0.
var slide_wait=0.
var slide_dir=Vector2.ZERO
var immune=0.
var damage_flash=0.
var mobs=[]
var rocks=[]
var aim={}
var strike_axis=Vector2.RIGHT
var strike_finger=-3
var gathered={}
var first_clear=false
var motes=[]
var tags=[]
var message=""
var message_time=0.
var door_seek=false
var touch=false
var stick=preload("res://thumbstick.gd").new()
var pad_id=-3
var pad_start=Vector2.ZERO
var pad_at=Vector2.ZERO
var brush:CanvasItem
const NOTES=[
	["井沿的红蘑菇","我把蘑菇画在地图上。每当菌盖泛起金光，","我就知道回程的矿车已经开到苔井。"],
	["会呼吸的石头","灯芯草总往铜矿旁边长。把耳朵贴上去，","有时能听见软苔团在石头缝里打呼噜。"],
	["苔冠的约定","长老头上的嫩芽每年只长一寸。","我放下短刃陪它坐了一会儿，脚下的震动就停了。"],
	["透明的矿道","晶洞的风常从矿车背后吹来。","这里的孩子用碎蓝晶做风铃，听声音就能找到车站。"],
	["晶灵的颜色","我见过一只趴在紫水晶上过夜的小晶灵。","清晨醒来，它的耳朵尖竟然也变成了紫色。"],
	["守卫的节拍","它敲了一下石板，铁轨间便亮起白线。","我横跨一步，脚下那条裂缝直通井口。"],
	["潮水倒流的夜晚","下到潮心，海浪声从脚底传来。","有一回，连熄灭的灯芯也飘出了几颗小气泡。"],
	["贝壳里的回信","潮珠靠在一起，会响起两种声音。","我总觉得一个人在问‘回来吗’，另一个说‘回来’。"],
	["最后一盏灯","灵鲸在礁石下睡了很久。等它醒来，","记得告诉它，码头最亮的那盏灯一直给它留着。"]]
var view=SubViewport.new()
var world=preload("res://cave_scene.gd").new()
var halo=GradientTexture2D.new()
var styles={}

func _prepare_world():
	var grad=Gradient.new()
	grad.offsets=PackedFloat32Array([0.,.24,.5,.77,1.])
	grad.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.674),Color(1,1,1,.298),Color(1,1,1,.079),Color(1,1,1,0)])
	halo.width=128
	halo.height=128
	halo.fill=GradientTexture2D.FILL_RADIAL
	halo.fill_from=Vector2(.5,.5)
	halo.fill_to=Vector2(1.,.5)
	halo.gradient=grad
	var small=OS.has_feature("mobile") or OS.has_feature("web") or RenderingServer.get_current_rendering_method()=="gl_compatibility"
	view.size=Vector2i(1040,416) if small else Vector2i(1280,512)
	view.world_3d=World3D.new()
	view.handle_input_locally=false
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.msaa_3d=Viewport.MSAA_DISABLED if small else Viewport.MSAA_2X
	add_child(view)
	view.add_child(world)
	world.setup(self)

func _stick_enabled():
	return game.has_method("uses_stick") and game.uses_stick()

# Physics stays in the original room. Expand the orthographic frustum around
# its centre and translate pointer input back into authored arena coordinates.
var margin=Vector2.ZERO
var scene_box=Rect2(0,100,1280,512)
var expanded=false

func _fit_cave():
	if not expanded or done:return
	var extra=((get_viewport().get_visible_rect().size-Vector2(1280,800))*.5).max(Vector2.ZERO)
	if extra==margin:return
	release_controls()
	margin=extra
	position=margin
	scene_box=Rect2(Vector2(0,100)-margin,Vector2(1280,512)+2.*margin)
	world.camera.size=scene_box.size.x/world.room.PX
	# Bound fragment cost on tall tablets and ultrawide phones.
	var scale_limit=.8125 if world.lite else 1.
	var max_pixels=535000. if world.lite else 920000.
	var factor=minf(scale_limit,sqrt(max_pixels/scene_box.get_area()))
	view.size=Vector2i((scene_box.size*factor).round())
	stick.edge=Vector2(maxf(0.,margin.x-66.),0.)
	stick.center=Vector2(144,657)-stick.edge
	stick.home=stick.center
	place_actions()
	queue_redraw()

func _enter_cave():
	if game.testing or game.qa or game.showcase or game.preview:return
	expanded=true
	get_viewport().size_changed.connect(_fit_cave)
	get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	_fit_cave()

func _leave_cave():
	if not expanded:return
	expanded=false
	get_viewport().size_changed.disconnect(_fit_cave)
	if is_instance_valid(game) and game.locked:
		get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP

func _exit_tree():
	_leave_cave()

func _local_input(e):
	if margin==Vector2.ZERO:return e
	if not (e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag):return e
	var d=margin
	if mode=="play":
		# Keep newly exposed strips of rock outside the toolbar hot zones.
		if e.position.y<101.:d.y=0.
		elif e.position.y>=610.+2.*margin.y:d.y=2.*margin.y
		elif e.position.y-margin.y<101.:d.y=e.position.y-102.
		elif e.position.y-margin.y>=610.:d.y=e.position.y-609.
	return e.xformed_by(Transform2D(0.,-d))

func place_actions():
	if _stick_enabled():
		NEXT_RECT=Rect2(617,696,193+stick.edge.x*.37,79)
		SKIP_RECT=Rect2(826+stick.edge.x*.53,696,160+stick.edge.x*.47,79)
		ACT_RECT=Rect2(1002+stick.edge.x,689,250,92)

func _ready():
	size=Vector2(1280,800)
	mouse_filter=Control.MOUSE_FILTER_STOP
	touch=game.get("mobile_ui")==true
	stick.center=Vector2(144,657)
	stick.floating=game.story.get("floating_stick",false)
	place_actions()
	if not game.story.get("mine") is Dictionary:game.story.mine={}
	var mine=game.story.mine
	peaceful=bool(mine.get("peace",false))
	_prepare_world()
	_enter_cave()
	var first_visit=Echo.available(game) and int(game.story.m)==9
	_load_floor(1 if first_visit else _deepest())
	if stage>1 and Echo.available(game):
		_info("矿车带来一片绒羽。可以乘车回苔井一层，听听水边的动静。",5.8)
	elif not duck:_info("点击矿脉或潮影自动靠近，红圈亮起时离开",5.)

func _deepest():
	return 1+3*clampi(int(game.story.mine.get("best",0))/3,0,2)

func _load_floor(level):
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	stage=clampi(level,1,9)
	zone=(stage-1)/3
	palette=[]
	for hex in SKINS[zone]:palette.append(Color(hex))
	location=ENTRY
	destination=ENTRY
	direction=Vector2.RIGHT
	mode="play"
	door_seek=false
	active=false
	mined=0
	aim={}
	attack=0.
	slide=0.
	slide_wait=0.
	riposte=0.
	travel_m=0.
	damage_flash=0.
	immune=1.5
	release_controls()
	mobs.clear()
	rocks.clear()
	motes.clear()
	tags.clear()
	var cells=LAYOUTS[stage-1]
	for i in 5:
		var id=MINERALS[zone][(i+stage-1)%5]
		var strength=2+zone+int(id=="crystal" or id=="pearl")
		rocks.append({"type":"ore","pos":Vector2(cells[i*2],cells[i*2+1]),"id":id,"hp":strength,"cap":strength,"flash":0.})
	if stage%3==2:
		rocks[[4,2,0][zone]].engraved=true
	for i in range(10,cells.size(),2):
		var boss=stage%3==0
		var power=10+zone*4 if boss else 3+zone
		var start=Vector2(cells[i],cells[i+1])
		mobs.append({"type":"enemy","pos":start,"home":start,"boss":boss,"hp":power,"cap":power,"flash":0.,"wait":.42+(i-10)*.32,"cast":0.,"center":start,"phase":i*1.8,"cycle":0,"radius":0.})
	duck=null
	world.load_level(self)
	if stage==1 and Echo.available(game):
		duck=Echo.new()
		duck.setup(self)
	elif stage%3==2:
		_info("旧刻痕已收进营地手记" if game.story.mine.get("etch"+str(zone),false) else "金色菱形标着旧刻痕  ·  敲开矿石读一读",4.)
	elif stage%3==0:
		_info((BOSSES[zone]+"   ·   "+("可用铜铃安抚" if peaceful else MOVES[zone])),4.)
	else:_info("采集两处矿脉，清除或安抚潮影",2.6)
	queue_redraw()

func _sfx(id,db=-17.,pitch=1.):
	if game.get("sounds")!=null:game.sounds.play(id,db,pitch)

func _info(txt,seconds=1.7):
	message=txt
	message_time=seconds

func _checkout(items:Dictionary,updates:Dictionary={}):
	# Only mutate room state after the inventory and checkpoint save succeeds.
	var before=game.market_snapshot()
	var mine_before=game.story.mine.duplicate(true)
	for key in items:
		if int(game.stock(key))+int(items[key])<0:return false
	for key in items:game.change_item(key,int(items[key]))
	game.story.mine.merge(updates,true)
	if not game.save_game():
		game.market_restore(before)
		game.story.mine=mine_before
		aim={}
		destination=location
		door_seek=false
		_info("未能存档，操作已撤销。请检查设备可用空间",3.)
		return false
	for key in items:
		if items[key]>0:gathered[key]=int(gathered.get(key,0))+int(items[key])
	return true

func _close():
	if done:return
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	done=true
	_leave_cave()
	set_process(false)
	set_process_input(false)
	closed.emit()

func _meal():
	# Use the smaller ration first unless a bowl could restore four or five hearts.
	return "soup" if game.stock("soup")>0 and (hp<=2 or game.stock("bread")==0) else "bread"

func _eat():
	if hp==6:
		_info("体力已满")
		return
	var meal=_meal()
	if game.stock(meal)<1:
		_info("可以带面包或鱼汤进洞，回家点灶台就能做")
		return
	if _checkout({meal:-1}):
		var recovered=mini(5 if meal=="soup" else 3,6-hp)
		_tag(location,("鱼汤  +" if meal=="soup" else "体力  +")+str(recovered),TEAL)
		hp+=recovered
		_sfx("ding")

func _tag(p,txt,c):
	tags.append([p,txt,c,0.])

func _burst(p,c,amount=10):
	for i in amount:
		var theta=TAU*i/amount
		motes.append([p,Vector2(cos(theta)*98,sin(theta)*79-80),c,.42+sin(i*3.49)*.12])

func _walkable(p):
	return Vector2(clampf(p.x,128,1150),clampf(p.y,236,573))

func _len(delta):return (delta/STEP).length()
func _radius(item):return 114. if item.get("boss",false) else 87.
func _open():return mined>=2 and mobs.is_empty()

func _clear_aim():
	aim={}
	door_seek=false
	destination=location

func _move_toward(p,goal,speed):
	return (p/STEP).move_toward(goal/STEP,speed)*STEP

# Walk to the nearer shoulder, leaving the boss and its wind-up visible.
func _approach(item,d):
	var goal=item.pos
	if item.get("boss",false):
		var side=1. if location.x>goal.x else -1.
		if goal.x<232.:side=1.
		elif goal.x>1046.:side=-1.
		goal=_walkable(goal+Vector2(104.*side,12.))
		if absf(item.pos.x-location.x)<94. or _len(item.pos-location)>111.:
			location=_move_toward(location,goal,d*257.)
			return
	elif _len(item.pos-location)>_radius(item)-9:
		location=_move_toward(location,goal,d*257.)
		return
	if attack<=0.:_swing()

func _steering():
	return stick.owner!=stick.FREE or pad_id!=-3

func _can_strafe():
	return not peaceful and not mobs.is_empty() and not (duck and (duck.quiet or duck.offer(self)))

# A short release can mine one nearby rock. Holding always guards against
# enemies, even when a rock passes within reach during the hold.
var tap_ore={}
var tap_started=0.
func _ore_in_reach():
	if riposte>0. or slide>0. or attack>0.:return {}
	for mob in mobs:
		if _len(mob.pos-location)<=_radius(mob):return {}
	var target={}
	var best=INF
	for rock in rocks:
		var d=_len(rock.pos-location)
		if d<=_radius(rock) and d<best:
			best=d
			target=rock
	return target

func _release_strike(e):
	strike_finger=-3
	var item=tap_ore
	tap_ore={}
	if e.canceled or mode!="play" or item.is_empty() or tick-tap_started>.25:return
	if not ACT_RECT.has_point(e.position) or not is_same(item,_ore_in_reach()):return
	aim=item
	active=true
	_swing()
	_clear_aim()

func _guard_swing():
	if strike_finger==-3 or attack>0. or slide>0.:return
	var closest=INF
	var target={}
	for mob in mobs:
		var distance=_len(mob.pos-location)
		if distance<=_radius(mob) and distance<closest:
			closest=distance
			target=mob
	if target.is_empty():return
	aim=target
	active=true
	_swing()
	_clear_aim()

func _choose_nearest():
	var near={}
	var best=INF
	for item in (mobs if riposte>0. and not mobs.is_empty() else mobs+rocks):
		var dist=_len(item.pos-location)
		if dist<=_radius(item):dist*=.1
		if dist<best:
			near=item
			best=dist
	return near

func _swing():
	if aim.is_empty() or attack>0. or slide>0.:return
	var item=aim
	var delta=item.pos-location
	if _len(delta)>_radius(item):return
	if delta.length()>1.:direction=delta.normalized()
	strike_axis=direction
	swing_is_pick=item.type=="ore"
	attack=.39 if swing_is_pick else .41
	item.flash=.16
	var strength=1+int(game.stock("pick" if swing_is_pick else "blade"))
	if peaceful and not swing_is_pick:strength=6 if item.boss else item.cap
	var echo=peaceful and not swing_is_pick
	var counter=riposte>0. and not peaceful and not swing_is_pick
	if counter:strength+=1
	var p=item.pos+Vector2(0,-32)
	_sfx("hoe" if swing_is_pick else ("ding" if echo else "seed"),-16.,1.05 if swing_is_pick else .86)
	_burst(p,GEM[item.id] if swing_is_pick else (TEAL if echo else AMBER),6)
	if item.hp>strength:
		if counter:_counter_hit(p)
		item.hp-=strength
		_tag(p,"安抚" if echo else "−"+str(strength),WHITE)
		return
	var id=item.id if swing_is_pick else ("core" if item.boss else "slime")
	var count=2 if id=="stone" else 1
	var loot={}
	loot[id]=count
	var etched=item.get("engraved",false)
	var first=etched and not game.story.mine.get("etch"+str(zone),false)
	var receipt={}
	if first:
		receipt["etch"+str(zone)]=true
		count+=1
		loot[id]=count
	if not _checkout(loot,receipt):return
	if counter:_counter_hit(p)
	if swing_is_pick:
		rocks.erase(item)
		mined+=1
	else:mobs.erase(item)
	_tag(p,NAMES[id]+"  +"+str(count),GEM[id])
	_burst(p,GEM[id],14)
	_clear_aim()
	_sfx("coin",-19.,.8)
	if etched:
		_info(ETCHINGS[zone],6.)
		_sfx("ding",-18.,1.+.12*zone)
	elif _open():_info("矿道已开，点右下角继续，或留下采矿",2.3)

func _advance():
	if mode!="play" or done:return
	if not _open():
		_info("还需敲开 %d 处矿脉、安顿 %d 只潮影"%[maxi(0,2-mined),mobs.size()])
		return
	var best=int(game.story.mine.get("best",0))
	var loot={"core":1} if stage==9 and best<9 else {}
	if not _checkout(loot,{"best":maxi(best,stage)}):return
	_sfx("ding",-12.,.92)
	var completed=stage
	if stage==9:
		first_clear=best<9
		mode="won"
		_plan_return()
		release_controls()
		view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		_clear_aim()
		return
	_load_floor(stage+1)
	if completed%3==0:
		hp=6
		_info("已开通第 %d 层捷径，体力恢复"%stage,3.)

func _gate():
	if not _open():
		_advance()
		return
	_clear_aim()
	door_seek=true
	destination=GATE
	active=true

func _counter_hit(p):
	riposte=0.
	_sfx("ding",-14.,1.34)
	_burst(p,AMBER,12)

# Damage, input assists and the timed dodge share the telegraphed footprint.
func _inside(m):
	match m.get("pattern",0):
		2:return absf(location.x-m.center.x)<m.radius
		3:return _len(location-m.center)>EYE and _len(location-m.center)<m.radius
	return _len(location-m.center)<m.radius

func _escape(m):
	var away=(location-m.center)/STEP
	if m.get("pattern",0)==2:
		var side=signf(away.x)
		if m.center.x<220.:side=1.
		elif m.center.x>1058.:side=-1.
		elif side==0.:side=1. if location.x<640. else -1.
		return Vector2(side,0.)
	if m.get("pattern",0)==3:
		if away.length()<(EYE+m.radius)*.5:return -away
		var end=_walkable(location+away.normalized()*STEP*171.55)
		if _len(end-m.center)<m.radius:return -away
	return away

func _timed(m):
	return not peaceful and m.cast>0. and m.cast<=PARRY_TIME and _inside(m)

func _roll():
	if slide_wait>0.:return
	for m in mobs:
		if _timed(m):m.dodged=true
	attack=0.
	var escape=_move_vector()
	if escape.length()<.1:
		for m in mobs:
			if m.cast>0. and _inside(m):
				escape=_escape(m)
				break
	if escape.length()<.1:escape=direction/STEP
	if escape.length()<.1:escape=Vector2.RIGHT
	strike_finger=-3
	slide_dir=escape.normalized()*STEP
	slide=.235
	slide_wait=1.06
	immune=maxf(immune,.42)
	_clear_aim()
	_sfx("water",-23.,1.27)
	active=true

func _initiative():
	if duck and duck.act(self):return
	if duck and duck.offer(self):
		_info("按 1 摇铜铃，按 2 带淡水。",1.6)
		return
	if aim.is_empty():
		door_seek=false
		aim=_choose_nearest()
	if aim.is_empty():_gate()
	else:
		active=true
		_swing()

func _attack_player(m,dt):
	if peaceful or not active or hp<=0 or (duck and duck.quiet):return
	m.wait=maxf(0,m.wait-dt)
	if m.cast>0.:
		m.cast-=dt
		if m.cast<=0.:
			if m.get("pattern",0)==2:
				for y in [242,326,410,494,570]:_burst(Vector2(m.center.x,y),GEM.crystal,4)
			elif m.get("pattern",0)==3:
				for j in 10:_burst(m.center+Vector2.RIGHT.rotated(TAU*j/10.)*STEP*196.,TEAL,3)
			else:_burst(m.center,RED,16 if m.boss else 9)
			if m.get("dodged",false):
				m.dodged=false
				riposte=RIPOSTE_TIME
				_tag(location,"巧避",AMBER)
				_burst(location,TEAL,9)
				_sfx("ding",-17.,1.16)
			elif immune<=0. and _inside(m):
				hp-=1
				damage_flash=.34
				immune=1.12
				_sfx("hoe",-12.,.56)
				_tag(location,"−1",RED)
				if hp<=0:
					mode="lost"
					_clear_aim()
					release_controls()
			m.wait=.85 if m.boss else 1.43
		return
	var d=_len(m.pos-location)
	var can_see=d<395 or m.boss or aim==m
	if not can_see:return
	var special=m.boss and m.cycle%2==1
	if m.wait<=0. and (d<(130. if m.boss else 83.) or special):
		m.cast=1.06-.055*zone if m.boss else .91
		m.dodged=false
		m.pattern=zone+1 if special else 0
		if m.pattern>=2:m.cast=1.22
		m.duration=m.cast
		m.center=location if special else m.pos
		m.radius=(117. if special else 157.) if m.boss else 103.
		if m.pattern==2:m.radius=82.
		elif m.pattern==3:
			m.center=m.pos
			m.radius=286.
		m.cycle+=1
	elif d>(101. if m.boss else 46.):
		m.pos=_move_toward(m.pos,location,dt*(72+10*zone if m.boss else 66+zone*8))
		# Keep overlapping sprites selectable on a narrow touchscreen.
		for other in mobs+rocks:
			if other==m:continue
			var gap=(m.pos-other.pos)/STEP
			var separation=79. if m.boss else 62.
			if gap.length()<separation:
				var away=Vector2.RIGHT if gap.length()<.01 else gap.normalized()
				m.pos=_walkable(m.pos+away*STEP*(separation-gap.length())*minf(1.,dt*12.))


func release_controls():
	strike_finger=-3
	pad_id=-3
	stick.reset()

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		release_controls()

func _move_vector():
	if stick.owner!=stick.FREE:return stick.axis
	if pad_id!=-3:return ((pad_at-pad_start)/58.).limit_length()
	return Vector2(
		int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))).limit_length()

func _process(dt):
	if done:return
	var d=minf(dt,.066)
	tick+=d
	message_time-=d
	if mode!="play":
		queue_redraw()
		return
	attack=maxf(0,attack-d)
	immune=maxf(0,immune-d)
	damage_flash=maxf(0,damage_flash-d)
	slide_wait=maxf(0,slide_wait-d)
	riposte=maxf(0.,riposte-d)
	var before=location
	var axes=_move_vector()
	if slide>0.:
		location=_walkable(location+slide_dir*730.*minf(slide,d))
		slide=maxf(0,slide-d)
		destination=location
	elif axes.length()>(.001 if stick.owner!=stick.FREE else .09):
		active=true
		location=_walkable(location+axes*STEP*289.*d)
		_clear_aim()
	elif not aim.is_empty():
		_approach(aim,d)
	else:
		location=_move_toward(location,destination,d*269.)
		if door_seek and _len(GATE-location)<33.:
			_advance()
			queue_redraw()
			return
	_guard_swing()
	travel_m=_len(location-before)/60.
	if before.distance_to(location)>.18:
		direction=(location-before).normalized()
		stride+=d*13.
	else:stride=0.
	if duck:duck.step(self,d)
	for item in rocks+mobs:
		item.flash=maxf(0,item.flash-d)
		if item.type=="enemy":_attack_player(item,d)
	for i in range(motes.size()-1,-1,-1):
		var m=motes[i]
		m[0]+=m[1]*d
		m[1].y+=279*d
		m[3]-=d
		if m[3]<=0.:motes.remove_at(i)
	for i in range(tags.size()-1,-1,-1):
		var label=tags[i]
		label[3]+=d
		if label[3]>.94:tags.remove_at(i)
	world.step(self,d)
	if duck:duck.parts.tick(self,duck,d)
	queue_redraw()

func _popup_rect(i):
	return Rect2(271+i*250,288,236,163)

func _mode_window():
	if mode=="pack" and packing_after_clear:
		mode="won"
		packing_after_clear=false
		orders_open=false
		queue_redraw()
		return
	mode="lift" if mode=="play" else "play"
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS if mode=="play" else SubViewport.UPDATE_DISABLED
	release_controls()
	_clear_aim()

func _tap_world(p):
	strike_finger=-3
	active=true
	if duck and duck.tap(self,p):return
	var nearest={}
	var dist=INF
	for item in mobs+rocks:
		var pos=item.pos-Vector2(0,40 if item.get("boss",false) else 22)
		var r=pos.distance_to(p)
		if r<(82 if item.get("boss",false) else 61) and r<dist:
			nearest=item
			dist=r
	_clear_aim()
	if not nearest.is_empty():
		aim=nearest
		_swing()
	elif (GATE-Vector2(0,44)).distance_to(p)<79:_gate()
	else:destination=_walkable(p)

func _toggle_peace():
	if not _checkout({},{"peace":not peaceful}):return
	strike_finger=-3
	peaceful=not peaceful
	riposte=0.
	for m in mobs:
		m.cast=0.
		m.wait=1.4
	_info("已开启安抚，潮影不再攻击，点击它们送回水里" if peaceful else "已切回战斗，注意避开红圈",2.75)

const Smith=preload("res://market.gd")
const GEAR=Rect2(274,55,229,42)
const BACK=Rect2(201,620,263,65)
const LEAVE=Rect2(814,620,263,65)
const SOURCE={"stone":"苔井","copper":"苔井","slime":"潮影","iron":"晶洞","crystal":"晶洞"}
const TOOLS=["pick","blade"]
var forge_order=""

const BOARD=Rect2(494,620,292,65)
const ORIGIN={"fiber":"苔井","stone":"苔井","copper":"苔井","slime":"潮影","iron":"晶洞","crystal":"晶洞","pearl":"潮心","core":"首领"}
var orders_open=false
var job_order=""

func _requests():
	var list=[]
	for row in Smith.jobs_on(game.day).values():
		if NAMES.has(row[0]):list.append(row)
	return list

func _pack_jobs():
	var list=_requests()
	for i in list.size():
		var row=list[i]
		var id=row[0]
		var x=410+i*459
		var n=Smith.Table.sale(game,id)
		var paid=Smith.delivered(game,id)
		var ready=n>=row[1] and not paid
		_pill(Rect2(x-211,283,422,224),Color("1d4156"),22,Color("416676"))
		_label(x-120,326,row[3],25,WHITE,true)
		_label(x+120,326,"%d 金"%row[2],23,AMBER,true)
		_label(x,365,row[4],19,TEAL)
		_line(Vector2(x-180,385),Vector2(x+180,385),2,Color(WHITE,.18))
		_gem(Vector2(x-163,419),11,27,GEM[id],5)
		_label(x-83,426,NAMES[id]+" × "+str(row[1]),20,WHITE,true)
		_label(x+106,426,"可用 %d"%n,19,TEAL if ready else WHITE)
		var note="还差 %d 份   ·   "%(row[1]-n)+ORIGIN[id]
		if paid:note="今天的委托已交付"
		elif ready:note=Smith.consequence(game,row)
		_label(x,478,note,19,AMBER if "缺料" in note else WHITE,true)
		_button(_forge_rect(i),"已交付" if paid else "标记柜台  ·  "+row[3],"",TEAL if ready else Color("315870"))

const JOBS_AFTER=Rect2(241,508,216,69)
const FORGE_AFTER=Rect2(823,508,216,69)
var packing_after_clear=false
var job_hint=""
var smith_hint=""

func _plan_return():
	var open_jobs=0
	var ready_jobs=[]
	for row in _requests():
		if Smith.delivered(game,row[0]):continue
		open_jobs+=1
		if Smith.Table.sale(game,row[0])>=row[1]:ready_jobs.append(row)
	job_hint="今日已交齐" if open_jobs==0 else "查看还缺什么"
	if ready_jobs.size()==1:
		var row=ready_jobs[0]
		job_hint="%s  ·  可领 %d 金"%[row[3],row[2]]
	elif ready_jobs.size()>1:job_hint="有 %d 单可交付"%ready_jobs.size()
	var finished=0
	var upgrades=[]
	for id in TOOLS:
		var level=int(game.stock(id))
		if level>=Smith.SMITH[id].size():
			finished+=1
			continue
		var plan=Smith.SMITH[id][level]
		if game.gold<plan[0]:continue
		var enough=true
		for material in plan[1]:
			if game.sellable(material)<plan[1][material]:enough=false
		if enough:upgrades.append("矿镐" if id=="pick" else "铃刃")
	smith_hint="两件均已满级" if finished==TOOLS.size() else "查看材料和工费"
	if upgrades.size()==1:smith_hint=upgrades[0]+"可升级"
	elif upgrades.size()==2:smith_hint="矿镐或铃刃可升"

func _packing(jobs=false):
	packing_after_clear=mode=="won"
	orders_open=jobs
	mode="pack"
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	release_controls()
	_clear_aim()
	queue_redraw()

func _forge_rect(i):
	return Rect2(200+459*i,518,421,64)

func _pack_press(p):
	if BOARD.has_point(p):
		orders_open=not orders_open
		queue_redraw()
	elif BACK.has_point(p):
		_mode_window()
	elif LEAVE.has_point(p):_close()
	else:
		for i in 2:
			if not _forge_rect(i).has_point(p):continue
			if orders_open:
				var key=_requests()[i][0]
				if Smith.delivered(game,key):return
				job_order=key
				_close()
				return
			if game.stock(TOOLS[i])<2:
				forge_order=TOOLS[i]
				_close()
				return

func _pack_draw():
	_pill(Rect2(157,82,966,636),Color("10283e"),34,Color("75959c"))
	_label(640,141,"今日矿材委托" if orders_open else "出洞前的行囊",34,WHITE,true)
	_label(640,178,"次晨换单   ·   到杂货铺柜台确认交付，标记不会扣除材料" if orders_open else "可用余额   %d 金    ·    选好装备可标记烤炉街杂货铺，到柜台再锻造"%game.gold,18,TEAL)
	if gathered.is_empty():
		_label(640,235,"这趟还没有新收获，可用背包里的材料",20,WHITE)
	else:
		for i in gathered.size():
			var id=gathered.keys()[i]
			var point=Vector2(300+(i%4)*222,213+(i/4)*38)
			_gem(point+Vector2(-64,4),9,23,GEM[id],4)
			_label(point.x+9,point.y+8,NAMES[id]+"  +"+str(gathered[id]),19,GEM[id],true)
	if orders_open:_pack_jobs()
	else:_pack_upgrades()
	_button(BACK,"返回结算" if packing_after_clear else "继续探险","",Color("32536b"))
	_button(LEAVE,"直接出洞","",AMBER)
	_button(BOARD,"查看装备" if orders_open else "今日矿材委托","",Color("286c73"))

func _pack_upgrades():
	for i in 2:
		var x=410+459*i
		var id=TOOLS[i]
		var level=game.stock(id)
		var name_text="矿镐" if i==0 else "铃刃"
		var stat="破岩" if i==0 else "伤害"
		_pill(Rect2(x-211,283,422,224),Color("1d4156"),22,Color("416676"))
		_label(x-109,328,name_text+"   "+str(level)+" 级",24,WHITE,true)
		if level>=2:
			_label(x,416,stat+" 3   ·   已达最高等级",23,TEAL)
			_button(_forge_rect(i),"已完成","",Color("304453"))
			continue
		var plan=Smith.SMITH[id][level]
		_label(x+90,327,stat+"   %d → %d"%[level+1,level+2],21,TEAL,true)
		_line(Vector2(x-181,346),Vector2(x+181,346),2,Color(WHITE,.18))
		var j=0
		var ready=game.gold>=plan[0]
		for k in plan[1]:
			var y=375+j*43
			var have=game.sellable(k)
			var need=plan[1][k]
			_gem(Vector2(x-164,y),9,24,GEM[k],5)
			_label(x-103,y+7,NAMES[k],20,WHITE)
			_label(x+12,y+7,"%d / %d"%[have,need],19,TEAL if have>=need else AMBER)
			_label(x+126,y+7,"齐备" if have>=need else "缺%d · %s"%[need-have,SOURCE[k]],17,TEAL if have>=need else AMBER)
			ready=ready and have>=need
			j+=1
		_label(x-105,481,"工费  %d 金"%plan[0],20,WHITE)
		_label(x+98,481,"还差 %d 金"%(plan[0]-game.gold) if game.gold<plan[0] else ("可以升级" if ready else "待补材料"),19,TEAL if ready else AMBER,true)
		_button(_forge_rect(i),"标记工坊  ·  "+name_text,"",TEAL if ready else Color("315870"))


func _press(p,id):
	if mode=="pack":
		_pack_press(p)
		return
	if mode=="won" and (JOBS_AFTER.has_point(p) or FORGE_AFTER.has_point(p)):
		_packing(JOBS_AFTER.has_point(p))
		return
	if mode=="play" and GEAR.has_point(p):
		_packing()
		return
	if EXIT_RECT.has_point(p if mode=="play" else p+Vector2(0,margin.y)):
		if mode=="play" and duck==null and not gathered.is_empty():_packing()
		else:_close()
		return
	if mode!="play":
		if RESUME_RECT.has_point(p):
			if mode=="lost":
				hp=6
				_load_floor(1+zone*3)
			elif mode=="won":_close()
			else:_mode_window()
		elif mode=="lift":
			for i in 3:
				if _popup_rect(i).has_point(p) and 1+3*i<=_deepest():
					hp=6
					_load_floor(1+i*3)
					return
		return
	if duck and duck.press(self,p):return
	if MODE_RECT.has_point(p):_toggle_peace()
	elif LIFT_RECT.has_point(p) or Rect2(318,105,104,94).has_point(p):_mode_window()
	elif Rect2(145,105,105,96).has_point(p):
		mode="camp"
		view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		release_controls()
		_clear_aim()
	elif EAT_RECT.has_point(p):_eat()
	elif SKIP_RECT.has_point(p):_roll()
	elif ACT_RECT.has_point(p):
		if _steering() and _can_strafe():
			if strike_finger==-3:
				strike_finger=id
				tap_started=tick
				tap_ore=_ore_in_reach()
				_clear_aim()
				_guard_swing()
		else:_initiative()
	elif NEXT_RECT.has_point(p):_gate()
	elif p.y>132 and p.y<609 and p.x>=0. and p.x<=1280.:
		_tap_world(p)
		pad_start=p
		pad_at=p
		pad_id=id

func _input(e):
	if done or not is_visible_in_tree():return
	# A thumb can cross the edge of the toolbar. Keep its origin fixed
	# for the full gesture, independent of the world / HUD hit regions.
	var pad_event=e
	if margin!=Vector2.ZERO and (e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag):
		pad_event=e.xformed_by(Transform2D(0.,-Vector2(margin.x,margin.y*2.)))
	e=_local_input(e)
	if e is InputEventScreenTouch:
		touch=true
		if game.get("mobile_ui")!=null:game.mobile_ui=true
		place_actions()
	if e is InputEventScreenTouch and (e.canceled or not e.pressed) and e.index==strike_finger:_release_strike(e)
	if e is InputEventScreenDrag and e.index==strike_finger and not ACT_RECT.grow(25.).has_point(e.position):strike_finger=-3
	if e is InputEventMouseButton and not e.pressed and strike_finger==-1:_release_strike(e)
	if mode=="play" and _stick_enabled() and stick.consume(pad_event):
		if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:_clear_aim()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventScreenTouch:
		if e.pressed and not e.canceled:_press(e.position,e.index)
		elif e.index==pad_id:pad_id=-3
	elif e is InputEventScreenDrag and e.index==pad_id:pad_at=e.position
	elif e is InputEventMouseButton and e.device!=InputEvent.DEVICE_ID_EMULATION and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed:_press(e.position,-1)
		elif pad_id==-1:pad_id=-3
	elif e is InputEventMouseMotion and e.device!=InputEvent.DEVICE_ID_EMULATION and pad_id==-1:pad_at=e.position
	elif e is InputEventKey and e.pressed and not e.echo:
		if mode=="play" and duck and duck.key(self,e.keycode):pass
		elif e.keycode==KEY_ESCAPE:
			if mode in ["lift","camp","pack"]:_mode_window()
			else:_close()
		elif mode=="play":
			match e.keycode:
				KEY_SPACE,KEY_E,KEY_J:_initiative()
				KEY_SHIFT,KEY_K:_roll()
				KEY_B:_eat()
				KEY_F:_gate()
				KEY_P:_toggle_peace()
				KEY_TAB:_mode_window()
		elif mode=="lift" and e.keycode==KEY_TAB:_mode_window()
		elif mode=="pack":return
		elif e.keycode in [KEY_ENTER,KEY_SPACE]:_press(RESUME_RECT.get_center(),-1)
		elif mode=="lift" and e.keycode in [KEY_1,KEY_2,KEY_3]:_press(_popup_rect(e.keycode-KEY_1).get_center(),-1)
	if is_inside_tree():get_viewport().set_input_as_handled()

func _pill(rect,c,r=18,border=Color.TRANSPARENT):
	var key=[c,r,border]
	if not styles.has(key):
		var style=StyleBoxFlat.new()
		style.bg_color=c
		style.set_corner_radius_all(r)
		if border.a>0.:
			style.set_border_width_all(2)
			style.border_color=border
		styles[key]=style
	brush.draw_style_box(styles[key],rect)

func _label(x,y,txt,sz,c=WHITE,strong=false):
	var w=FONT.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	var q=Vector2(round(x-w*.5),round(y))
	if strong:brush.draw_string_outline(FONT,q,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,1,c)
	brush.draw_string(FONT,q,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func _line(a,b,w,c):
	brush.draw_line(a,b,c,w,true)

func _dot(x,y,r,c):
	brush.draw_circle(Vector2(x,y),r,c,true,-1.,true)

func _poly(v,c):
	brush.draw_colored_polygon(PackedVector2Array(v),c)

func _oval(x,y,w,h,c):
	var v=PackedVector2Array()
	for i in 19:
		var t=i*TAU/19
		v.append(Vector2(x+w*cos(t),y+h*sin(t)))
	brush.draw_colored_polygon(v,c)

func _gem(p,w,h,c,bend=0.):
	var a=p+Vector2(-w,0)
	var b=p+Vector2(-w+bend*.71,-h*.74)
	var tip=p+Vector2(bend,-h)
	var right=p+Vector2(w+bend*.71,-h*.71)
	var foot=p+Vector2(w,0)
	var center=p+Vector2(bend*.67,-h*.6)
	_poly([a,b,tip,right,foot],c.darkened(.16))
	_poly([b,tip,right,center],c.lightened(.33))
	_poly([a,b,center,p],c)
	_poly([center,right,foot,p],c.darkened(.29))
	_line(b,tip,maxf(1.,w*.164),WHITE)
	_line(center,p,1.2,c.lightened(.38))

func _star(p,r,c):
	# Below a pixel the inset vertices can round to a single point.
	if r<.82:return
	_poly([p+Vector2.UP*r,p+Vector2(.18,-.14)*r,p+Vector2.RIGHT*r*.75,p+Vector2(.18,.14)*r,p+Vector2.DOWN*r,p+Vector2(-.18,.14)*r,p+Vector2.LEFT*r*.75,p+Vector2(-.18,-.14)*r],c)

# The scene uses the same camera projection as the original walking plane.
# Paint only light effects and readable UI into the 2D layer.
func _light_at(p,r,c,power=1.):
	if power<=0.:return
	brush.draw_texture_rect(halo,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.),false,Color(c,power))

func _atmosphere():
	var scene=world.room
	var glow=palette[5]
	for pt in scene.lanterns:
		_light_at(pt,57.,AMBER,.346+.065*sin(tick*5.+pt.x))
		_light_at(pt,13.,WHITE,.716)
	for pt in scene.sprouts:
		_light_at(pt,53.,palette[6],.18+.094*sin(tick*2.66+pt.x))
	for pt in scene.nooks:
		_light_at(pt,77.,Color("ff9137"),.52+.082*cos(tick*10.01))
		for i in 8:
			var u=fmod(i*.293+tick*(.687+.043*i),1.)
			var p=pt+Vector2(9*sin(i*3.4+u*5.)+u*12,6-u*43)
			_dot(p.x,p.y,2.64-u*1.89,Color(AMBER,1.-u))
	for i in 4:
		var x=68+319*i+52*sin(i+stage*3.)
		_poly([Vector2(x,100),Vector2(x+53,100),Vector2(x-16,428),Vector2(x-164,496)],Color(glow,.026))
		_poly([Vector2(x+5,100),Vector2(x+19,100),Vector2(x-61,407),Vector2(x-87,385)],Color(glow,.026))
	for i in (22 if world.lite else 38):
		var x=67+fmod(i*89.7,1153)+sin(i+tick*.76)*17
		var y=599-fmod(tick*(9+i%7)+i*79,489)
		var k=sin(i+tick*2.)
		var p=Vector2(x,y)
		var c=glow if i%3 else palette[6]
		if i%3==0:_light_at(p,13.+k*5,c,.33+.116*k)
		_dot(x,y,1.+i%3*.49,Color(c,.65+.316*k))
	for s in [-1,1]:
		for i in 3:
			var center=Vector2(640+s*(526+i*4),353+i*52)
			var t=fmod(tick*.748+i*.38,1.)
			brush.draw_set_transform(center,0.,Vector2(1.,.37))
			brush.draw_arc(Vector2.ZERO,9.+t*22,0.,TAU,22,Color(palette[6],.54*(1.-t)),1.7,true)
			brush.draw_set_transform(Vector2.ZERO)
	for pt in [Vector2(0,100),Vector2(1280,100),Vector2(0,616),Vector2(1280,616)]:
		_light_at(pt,272.,Color("041b2a"),.65)
	if stage%3==0 and not mobs.is_empty():
		var center=Vector2(652,304)
		for j in 9:
			var a=TAU*j/9.
			var v=Vector2(sin(a),cos(a)*.54)
			var p=center+v*213.
			_light_at(p,23.,AMBER,.196+.178*sin(j+tick*2.9))
			_star(p,2.64+.98*sin(j+tick*2.86),Color(AMBER,.87))
	# Optional interactions are above the walking plane, away from ore taps.
	_pill(Rect2(148,111,96,29),Color("0b2436e4"),13,Color(AMBER,.66))
	_label(196,132,"营地手记",16,AMBER,true)
	_pill(Rect2(329,111,82,29),Color("0b2436e4"),13,Color(TEAL,.55))
	_label(370,132,"矿车",16,TEAL,true)

func _gate_art():
	var x=GATE.x
	var y=GATE.y
	var open=_open()
	var c=TEAL if open else AMBER
	_pill(Rect2(x-45,y-114,90,34),INK,12,c)
	_label(x,y-90,"出口" if open else "封印",18,c,true)
	if open:
		_light_at(GATE-Vector2(0,42),93.,TEAL,.423+.071*cos(tick*3.))
		for i in 9:_star(Vector2(x+sin(i*2.4+tick)*42,y-8-fmod(tick*21+i*18,60)),3.5,TEAL)
	else:_light_at(GATE-Vector2(0,34),26.,AMBER,.315)

func _ore(o):
	var p=o.pos
	var c=GEM[o.id]
	var f=sin(tick*2.16+p.x)
	var top=p-Vector2(0,49+f*3)
	_light_at(top,52.,c,.279+f*.089)
	if o.get("engraved",false):
		var q=top-Vector2(0,18)
		var tint=TEAL if game.story.mine.get("etch"+str(zone),false) else AMBER
		_poly([q+Vector2(0,-16),q+Vector2(14,0),q+Vector2(0,16),q-Vector2(14,0)],tint)
		_dot(q.x,q.y,9,INK)
		_star(q,7.,tint)
	else:_star(top+Vector2(11,-6),5.+f*2.6,WHITE)
	if o.flash>0.:_light_at(p-Vector2(0,32),74.,WHITE,o.flash*4.3)
	if o.hp<o.cap or aim==o:_bar(p.x,p.y-80,74,o.hp/float(o.cap),AMBER)
	else:
		if absf(location.x-p.x)<80 and location.y>p.y+10. and location.y<p.y+156.:return
		_pill(Rect2(p.x-35,p.y+10,70,25),Color("0a2233d0"),12)
		_label(p.x,p.y+29,NAMES[o.id],16,c)

func _bar(x,y,w,ratio,c):
	# Keep the player's face visible even when a spirit rushes close.
	if absf(x-location.x)<w*.5+38. and y>location.y-126. and y<location.y-32.:
		x=clampf(location.x+(-1. if x<location.x else 1.)*(w*.5+46.),w*.5+8.,1272.-w*.5)
	_pill(Rect2(x-w*.5-2,y-2,w+4,11),INK,6)
	_pill(Rect2(x-w*.5,y,maxf(3.,w*ratio),7),c,4)

func _ring(p,r,c,width):
	brush.draw_set_transform(p,0.,STEP)
	brush.draw_arc(Vector2.ZERO,r,0.,TAU,46,c,width,true)
	brush.draw_set_transform(Vector2.ZERO)

func _enemy(m):
	var p=m.pos
	var k=1.54 if m.boss else .957
	if m.flash>0.:_light_at(p-Vector2(0,36.*k),66*k,TEAL if peaceful else WHITE,m.flash*3.9)
	if m.cast>0.:_light_at(p-Vector2(0,35*k),59*k,RED,.36)
	if peaceful:_star(p-Vector2(20,61)*k,4.7+1.29*sin(tick*4.3),TEAL)
	_bar(p.x,maxf(112.,p.y-(94. if m.boss else 84.)*k),82*k,m.hp/float(m.cap),TEAL if peaceful else RED)
	if m.boss:
		if absf(location.x-p.x)<119 and location.y>p.y+10. and location.y<p.y+172.:return
		_pill(Rect2(p.x-72,p.y+15,144,31),INK,15,Color(AMBER,.464))
		_label(p.x,p.y+38,BOSSES[zone],19,AMBER,true)

func _avatar():
	var p=location
	if slide>0.:
		var trail=location-slide_dir*22.
		for k in range(1,5):
			var v=trail-slide_dir*(k*12.)+Vector2(0,-21+sin(k*1.66)*10)
			_light_at(v,11.+k*2.6,TEAL,.65-.098*k)
			_star(v,6.-k,TEAL)
	elif stride>0. and not world.lite:
		for i in 3:
			var u=fmod(tick*2.51+i*.333,1.)
			var pt=location-direction*(9+u*41)+direction.orthogonal()*sin(i+tick*3.2)*8-Vector2(0,u*9)
			_oval(pt.x,pt.y,3.+u*5.,2.+u*2.,Color(WHITE,.364*(1.-u)))
	if attack>.016 and slide<=0.:
		var u=1.-clampf(attack/(.39 if swing_is_pick else .41),0.,1.)
		var center=p-Vector2(0,31)
		var c=TEAL if peaceful and not swing_is_pick else AMBER
		var a=strike_axis.angle()
		var power=sin(PI*u)
		if swing_is_pick:
			_light_at(center+strike_axis*49,33,c,power*.64)
		else:
			var start=a-1.44+u*1.8
			var end=start+maxf(.02,power*1.71)
			brush.draw_arc(center,61,start,end,21,Color(c,.81*power),4.5,true)
			brush.draw_arc(center,53,start+.091,end+.091,21,Color(WHITE,.61*power),2.3,true)
			_star(center+Vector2.from_angle(end)*61,2.+power*8,WHITE)
	if immune>0. and active:_ring(p,42,Color(WHITE,.55),2)

func _button(rect,title,sub,base):
	var p=rect.get_center()
	var c=INK if base==AMBER or base==TEAL else WHITE
	_pill(Rect2(rect.position+Vector2(0,4),rect.size),Color("081924"),19)
	_pill(rect,base,19,Color(WHITE,.34))
	_label(p.x,p.y+(8 if sub.is_empty() else 0),title,20 if rect.size.y<62 else 23,c,true)
	if not sub.is_empty():_label(p.x,p.y+23,sub,15,Color(c,.88))

func _hud():
	brush.draw_set_transform(Vector2(0,-margin.y),0.)
	brush.draw_rect(Rect2(-margin.x,0,1280+2*margin.x,101),Color("091b2ef8"))
	_line(Vector2(-margin.x,100),Vector2(1280+margin.x,100),2,Color(AMBER,.56))
	_gem(Vector2(54,72),13,47,palette[5],5)
	_label(163,48,TITLES[zone]+"  /  "+str(stage)+" 层",25,WHITE,true)
	_label(163,75,("首领  "+BOSSES[zone]) if stage%3==0 else "回声矿洞",16,palette[5])
	for i in 6:
		var x=302+i*35
		var col=RED if i<hp else Color("45536a")
		_dot(x-5,41,7.7,col)
		_dot(x+5,41,7.7,col)
		_poly([Vector2(x-12,44),Vector2(x+12,44),Vector2(x,58)],col)
	_pill(Rect2(274,60,229,34),Color("224655"),15)
	_label(388,83,"行囊   ·   镐 %d    刃 %d   ›"%[game.stock("pick"),game.stock("blade")],17,TEAL,true)
	_label(656,45,"矿脉   %d / 2      潮影   %d"%[mini(mined,2),mobs.size()],21,TEAL if _open() else WHITE,true)
	for j in 9:
		var x=544+j*25+(j/3)*7
		var tone=TEAL if stage>j+1 else (AMBER if stage==j+1 else Color("35475b"))
		if j%3==2:_star(Vector2(x,71),10,tone)
		else:_pill(Rect2(x-9,68,19,6),tone,3)
	_button(LIFT_RECT,"矿车捷径","",Color("23506a"))
	_button(MODE_RECT,"和平安抚  ·  开" if peaceful else "和平安抚  ·  关","",TEAL if peaceful else Color("285669"))
	_button(EXIT_RECT,"离开矿洞","",Color("273f52"))
	brush.draw_set_transform(Vector2(0,margin.y),0.)
	brush.draw_rect(Rect2(-margin.x,610,1280+2*margin.x,190),Color("0b2033f5"))
	_line(Vector2(-margin.x,610),Vector2(1280+margin.x,610),2,palette[4])
	var text="点击矿脉或小兽自动靠近并连续行动，拖动地面可走位" if touch else "WASD 走位   ·   点选目标自动行动   ·   避开红圈   ·   P 切换安抚"
	if _stick_enabled():text="左手走位，右手闪避或挥击，点目标可自动靠近"
	if _open():text="矿道已开，点击出口继续探险，或在这里多采一些矿石"
	if duck and duck.phase!="safe":text=duck.hint(self)
	if message_time>0:text=message
	var danger=false
	var ready=false
	for mob in mobs:
		if mob.cast>0. and mob.get("pattern",0)>0:text=MOVES[zone]
		if mob.cast>0. and _inside(mob):
			danger=true
			if _timed(mob) and slide_wait<=0.:ready=true
	if mode=="play" and not peaceful and hp>0 and not _open():
		if ready:text="现在闪避！"
		elif danger and slide_wait<=0. and not (stage%3==0 and mobs[0].get("pattern",0)>0):text="离开红圈，或等内圈变金时闪避"
		elif riposte>0.:text="巧避成功   ·   下一次短刃命中伤害 +1"
	_label(832 if _stick_enabled() else 640,646,text,21 if margin.x>120. else 19,AMBER if message_time>0 else WHITE,true)
	var joystick=_stick_enabled()
	var spread=clampf(stick.edge.x/154.,0.,1.) if joystick else 0.
	_line(Vector2(420 if joystick else 32,670),Vector2(1248+stick.edge.x,670),1,Color("ffffff35"))
	for j in 8:
		var id=NAMES.keys()[j]
		var x=42+(j%4)*94
		var y=718+(j/4)*43
		if joystick:
			x=249+(j%2)*(86+38*spread)-stick.edge.x*.64
			y=631+(j/2)*41
		_gem(Vector2(x,y+6),6+2*spread,20+4*spread,GEM[id],2)
		_label(x+34+7*spread,y+3+2*spread,NAMES[id],14+roundi(4*spread),Color("d5e4e9"))
		_label(x+70+22*spread,y+4+spread,str(game.stock(id)) if game.stock(id)<1000 else "999+",(15 if game.stock(id)<100 else 12)+roundi(4*spread),GEM[id],true)
	if duck and duck.actions(self):return
	var food=_meal()
	_button(EAT_RECT,("鱼汤 × " if food=="soup" else "面包 × ")+str(game.stock(food)),("" if touch else "B    ")+("恢复 5 心" if food=="soup" else "恢复 3 心"),Color("774939"))
	_button(SKIP_RECT,"巧避！" if ready else ("闪避" if slide_wait<=0. else "%.1f 秒"%slide_wait),"快速翻滚" if touch else "Shift   /   K",AMBER if ready else (Color("285a70") if slide_wait<=0. else Color("304453")))
	var title="安抚 / 敲矿" if peaceful else "挥击 / 敲矿"
	if not aim.is_empty():title="敲矿中" if aim.type=="ore" else ("安抚中" if peaceful else "挥击中")
	if (_steering() or strike_finger!=-3) and _can_strafe():
		var holding=strike_finger!=-3
		if not _ore_in_reach().is_empty() and (not holding or (tick-tap_started<=.25 and not tap_ore.is_empty())):
			_button(ACT_RECT,"轻点敲矿","长按防守",AMBER)
		else:
			_button(ACT_RECT,("反击 +1" if riposte>0. else ("连击中" if holding else "按住挥击")),"只打近身目标",TEAL if holding else AMBER)
	else:
		var charged=riposte>0. and (aim.is_empty() or aim.type=="enemy")
		_button(ACT_RECT,"反击 +1" if charged else title,("%.1f 秒"%riposte) if charged else ("最近目标" if touch else "空格   /   E"),TEAL if charged else AMBER)
	_button(NEXT_RECT,"返回洞口" if stage==9 else "前往下层",("出口已开" if touch else "F    出口已开") if _open() else "封印中",TEAL if _open() else Color("283e54"))

func _etch_hint():
	for i in 3:
		if not game.story.mine.get("etch"+str(i),false):
			return "%s第 %d 层还有一道刻痕，找找带金色菱形的矿石"%[TITLES[i],2+i*3]
	return ""

func _echo_seal():
	var center=Vector2(640,137)
	for side in [-1,1]:
		for j in 3:
			var x=640+side*(77+28*j)
			_line(Vector2(x,140),Vector2(x+side*150,140),2,Color(AMBER,.24))
			_star(Vector2(x,134),9-j*2,AMBER)
	_dot(640,136,57,AMBER)
	_dot(640,136,54,INK)
	_light_at(center,100,TEAL,.55)
	for j in 3:
		var dx=(j-1)*22
		_gem(Vector2(640+dx,161),14,36,Color(SKINS[j][5]),dx*.52)
	_gem(Vector2(640,167),20,68,AMBER,2)
	_star(Vector2(659,110),12,WHITE)
	_star(Vector2(614,123),7,TEAL)

func _overlay():
	brush.draw_rect(Rect2(-margin,Vector2(1280,800)+2.*margin),Color("061427ab"))
	if mode=="pack":
		_pack_draw()
		return
	_pill(Rect2(211,146,858,489),Color("123149"),36,Color("fed496"))
	brush.draw_set_transform(Vector2(0,-margin.y),0.)
	_button(EXIT_RECT,"离开矿洞","",Color("284c65"))
	brush.draw_set_transform(Vector2.ZERO)
	if mode=="camp":
		var entry=NOTES[stage-1]
		_label(640,218,"营地手记   /   第 %d 页"%stage,24,AMBER,true)
		_line(Vector2(307,247),Vector2(971,247),2,Color(AMBER,.4))
		_label(640,320,entry[0],38,WHITE,true)
		_label(640,395,entry[1],24,TEAL)
		_label(640,440,entry[2],24,TEAL)
		if game.story.mine.get("etch"+str(zone),false):
			_label(640,484,ETCHINGS[zone],19,AMBER,true)
		_button(RESUME_RECT,"合上手记", "",AMBER)
	elif mode=="lift":
		_label(640,217,"矿车站",35,AMBER,true)
		_label(640,258,"选择起点会重置当前房间，已收集的材料照常保留",19,WHITE)
		for i in 3:
			var q=_popup_rect(i)
			var pos=q.get_center()
			var allowed=_deepest()>=1+i*3
			var c=Color(SKINS[i][5]) if allowed else Color("7893a4")
			_pill(q,Color(SKINS[i][1]) if allowed else Color("243a49"),21,c)
			_gem(pos+Vector2(0,-20),13,39,c,6)
			_label(pos.x,pos.y+17,"%s  ·  第 %d 层"%[TITLES[i],1+i*3],21,WHITE,true)
			_label(pos.x,pos.y+51,"乘车前往" if allowed else "通过第 %d 层解锁"%(i*3),17,c)
		var clue=_etch_hint()
		_label(640,485,clue if clue!="" else "三道刻痕已收齐，营地手记里可以重读",20,TEAL)
		_button(RESUME_RECT,"返回当前房间","",AMBER)
	else:
		var won=mode=="won"
		if won:
			_echo_seal()
			_button(JOBS_AFTER,"街坊委托",job_hint,Color("236360"))
			_button(FORGE_AFTER,"工坊锻造",smith_hint,Color("315870"))
			_label(640,237,"潮心回响" if first_clear else "重返潮心",34,AMBER,true)
			var clue=_etch_hint()
			_label(640,278,clue if clue!="" else "三道刻痕连成了回家的路。井口的风里，还听得见鲸鸣。",21,WHITE)
		else:
			_label(640,218,"矿灯快熄灭了",34,AMBER,true)
			_label(640,263,"救援矿车赶到了，材料和已开通捷径全部保留",19,WHITE)
		_label(640,321,"本次收获   ·   已含首次通关奖励  回声核 ×1" if won and first_clear else "本次收获",20,TEAL,true)
		if gathered.is_empty():_label(640,393,"还没采到矿物，下次试试和平安抚吧",19,WHITE)
		else:
			for i in gathered.size():
				var key=gathered.keys()[i]
				var x=388+(i%4)*167
				var y=367+(i/4)*59
				_gem(Vector2(x-60,y+8),8,25,GEM[key],3)
				_label(x+12,y+5,NAMES[key]+"  ×"+str(gathered[key]),19,GEM[key],true)
		_button(RESUME_RECT,"带着收获返回洞口" if won else "从第 %d 层重试"%(zone*3+1),"",AMBER)

func _draw():
	if palette.is_empty():return
	brush=self
	brush.draw_texture_rect(view.get_texture(),scene_box,false)
	_atmosphere()
	_gate_art()
	if duck:duck.paint(self)
	for m in mobs:
		if m.cast<=0.:continue
		var p=m.center
		var r=m.radius
		var ready=_timed(m) and slide_wait<=0.
		var progress=clampf(1.-m.cast/m.duration,0.,1.)
		var edge=AMBER if ready else WHITE
		if m.get("pattern",0)==2:
			brush.draw_rect(Rect2(p.x-r,192,r*2,410),Color("ff543b49"))
			for side in [-1,1]:
				var x=p.x+side*r
				var inner=p.x+side*r*(1.-progress)
				_line(Vector2(x,192),Vector2(x,602),4,RED)
				_line(Vector2(inner,192),Vector2(inner,602),6 if ready else 3,edge)
				for y in range(220,600,68):
					_poly([Vector2(x,y-8),Vector2(x+side*12,y),Vector2(x,y+8)],edge)
			continue
		if m.get("pattern",0)==3:
			_ring(p,(r+EYE)*.5,Color("ff543b44"),r-EYE)
			_ring(p,r,RED,4)
			_ring(p,EYE,TEAL,5)
			_ring(p,lerpf(r,EYE,progress),edge,7 if ready else 3)
			for j in 12:
				var v=Vector2.RIGHT.rotated(j*TAU/12.)*STEP
				_line(p+v*(EYE-12.),p+v*EYE,3,TEAL)
			continue
		_oval(p.x,p.y,r,r*STEP.y,Color("ff543b33"))
		_ring(p,r,RED,4)
		_ring(p,r*clampf(1.-m.cast/m.duration,.04,1.),AMBER if ready else Color("ffce9dbb"),6 if ready else 3)
		if ready:
			for j in 8:
				var v=Vector2.RIGHT.rotated(j*PI/4.)*STEP
				_line(p+v*(r+4.),p+v*(r+12.),4,AMBER)
		_label(p.x,p.y+12,"!",29,WHITE,true)
	if not aim.is_empty():_ring(aim.pos,45+sin(tick*7)*3,AMBER,3)
	elif destination.distance_to(location)>3. and slide<=0.:
		_ring(destination,17+sin(tick*6)*3,WHITE,2)
		_dot(destination.x,destination.y,4,AMBER)
	var objects=rocks+mobs+[{"type":"player","pos":location}]
	objects.sort_custom(func(a,b):return a.pos.y<b.pos.y)
	for o in objects:
		match o.type:
			"enemy":_enemy(o)
			"ore":_ore(o)
			"player":_avatar()
	for m in motes:
		_star(m[0],minf(7.,m[3]*23),m[2])
	for tag in tags:
		var p=tag[0]-Vector2(0,48+tag[3]*72)
		var combat=tag[1].begins_with("−") or tag[1]=="安抚"
		var txt=tag[1]
		var n=24 if combat else 18
		var w=FONT.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x
		if absf(p.x-location.x)<w*.5+48. and p.y>location.y-141. and p.y<location.y+10.:
			p.x=location.x+(-1. if p.x<location.x else 1.)*(w*.5+60.)
		p.y=maxf(146.,p.y)
		if combat:
			brush.draw_string_outline(FONT,Vector2(p.x-w*.5,p.y+2),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,n,6,INK)
		else:
			_pill(Rect2(p.x-w*.5-15,p.y-22,w+30,32),Color("0a243aec"),16)
		_label(p.x,p.y+2,txt,n,tag[2],true)
	if damage_flash>0.:
		brush.draw_rect(Rect2(-margin,Vector2(1280,800)+2.*margin),Color(RED,.32*damage_flash))
	if pad_id!=-3 and pad_at.distance_to(pad_start)>15:
		_dot(pad_start.x,pad_start.y,48,Color("ffffff42"))
		var dot=pad_start+(pad_at-pad_start).limit_length(47.)
		_dot(dot.x,dot.y,19,Color("ffedc6c2"))
	_hud()
	if _stick_enabled() and mode=="play":stick.paint(brush)
	brush.draw_set_transform(Vector2.ZERO)
	if mode!="play":_overlay()
