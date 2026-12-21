extends Control

signal closed()
var game
var start_tab = "fish"
var start_spot=-1
const Shore=preload("res://fish_scene.gd")
var location={}
var sport=preload("res://angling.gd").new()
var angler=preload("res://angling_hud.gd").new()
var audio=preload("res://angler_sounds.gd").new()
var grip=-3
var aiming=false
var thumb_cast=false
var thumb_origin=Vector2.ZERO
var thumb_aim=Vector2.ZERO
var thumb_cancel=false
var last_grip=Vector2.ZERO
var paused=false
var caught_length=0
var fish_view:SubViewport
var shore
var live_bank=false
const ALBUM=preload("res://heron_album.gd")
var catalog=false
var last_perfect=false
var catch_note=""
var style_cache={}

const Items=preload("res://goods.gd")
const Art=preload("res://life_art.gd")
const FONT=preload("res://NotoFarm.ttf")
const PAPER=Color("fff4d9")
const PALE=Color("fffaec")
const HAZE=Color("f1e1bf")
const RULE=Color("dbc39a")
const BAY=Color("124c45")
const TEAL=Color("176c5f")
const INK=Color("293c34")
const MUTE=Color("79634c")
const COIN=Color("ffd66d")
const RED=Color("aa4627")
const SKY=Color("c5ede8")
const TABS=["fish","craft","coop"]
const LABELS=["溪海垂钓","厨房手作","鸡舍日常"]
const WATER=["白鹭溪","浮灯渡口","风栖外湾"]
const RODS=["竹钓竿","柳木竿","贝光竿"]
# Name, adult length in cm, natural history note.
const FISH=[
	["柳叶鱼",13,"顺流而下时，它们像一簇细柳叶。"],
	["橙鳍鲫",24,"常在白鹭脚边偷吃落水的草籽。"],
	["金线鲤",44,"逆着碎石浅滩，一闪便是金线。"],
	["青背鲻",28,"潮一涨，就游进船坞找小虾。"],
	["蓝条鲷",31,"人们照着它的纹路织渔网。"],
	["灯影鳐",57,"灯船经过，紫色的鳍就浮出水面。"],
	["银浪鲈",39,"追着浪尖下的小鱼群绕岛。"],
	["珊瑚鲷",32,"在贝壳沙滩外最红的礁石旁筑巢。"],
	["星点鲭",64,"一身的星光，像船长袖口的银扣。"]
]
const Table=preload("res://hearth_table.gd")
const RECIPES=Table.RECIPES
const Yard=preload("res://yard_log.gd")
const BIRDS=Yard.NAMES
var yard=preload("res://yard_care.gd").new()
const FEEDS=["seed","herb","carrot"]
const UNIQUE=["vase","lamp","bench"]
var life:Dictionary
var goods={}
var tab="fish"
var spot=0
var peek=0
var pattern=0
var qty=1
var index=0
var feed=0
var phase="idle"
var elapsed=0.
var bob=0.
var trophy=0.
var last_species=0
var tap_delay=0.
var hot=""
var pressed=""
var zones={}
var toast=""
var remaining=0.
var error=false
var done=false
var rng=RandomNumberGenerator.new()
var anim_step=0.
var touch_ui=false

func _ready():
	position=Vector2.ZERO
	size=Vector2(1280,800)
	process_mode=Node.PROCESS_MODE_ALWAYS
	mouse_filter=Control.MOUSE_FILTER_STOP
	touch_ui=game.mobile_ui or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	rng.randomize()
	if start_spot>=0 and start_spot<3:
		spot=int(start_spot)
		peek=spot*3
	for row in Items.LIST:goods[row[0]]=row
	_sync()
	_switch(start_tab)

func _sync():
	if not game.story.get("life") is Dictionary:game.story.life={}
	life=game.story.life
	life.merge({"rod":0,"assist":true,"release":false,"loan_week":0,"catch_day":0,"counts":[0,0,0],"records":{},"birds":[{},{},{},{}]})
	life.perfect_casts=maxi(0,int(life.get("perfect_casts",0)))
	life.rod=clampi(int(life.rod),0,2)
	life.loan_week=int(life.loan_week)
	if not (life.records is Dictionary):life.records={}
	for id in life.records:
		var row=life.records[id]
		if row is Array and row.size()==2:life.records[id]=[int(row[0]),int(row[1])]
		else:life.records[id]=[0,0]
	if int(life.catch_day)!=game.day or not (life.counts is Array) or life.counts.size()!=3:
		life.counts=[0,0,0]
		life.kept=[0,0,0]
	if not life.get("kept") is Array or life.kept.size()!=3:life.kept=life.counts.duplicate()
	life.catch_day=game.day
	for i in 3:
		life.counts[i]=clampi(int(life.counts[i]),0,99999)
		life.kept[i]=clampi(int(life.kept[i]),0,mini(5,life.counts[i]))
	Yard.settle(game)

func _yield_for(i):
	return Yard.tomorrow(life.birds[i],i)

func _sound(id,pitch=1.):
	if game.get("sounds")!=null:game.sounds.play(id,-17.,pitch)

func _notice(s,bad=false):
	toast=s
	remaining=3.6
	error=bad
	queue_redraw()

func _save(old,message,stamp=true,sfx="ding"):
	if stamp and game.story.m>=6 and game.day>game.story.last_stamp:
		game.story.last_stamp=game.day
		game.story.stamps+=1
		message+="   ·   今日邮票 +1"
	if not game.save_game():
		game.market_restore(old)
		_sync()
		_notice("未能保存，这次操作已撤销。",true)
		return false
	_sound(sfx)
	_notice(message)
	tap_delay=.17
	return true

func _switch(page):
	if tab=="coop":yard.pause()
	tab=page if page in TABS else "fish"
	_release_grip()
	paused=false
	if tab=="fish":
		audio.prepare(game)
		sport.setup(spot,game.day,game.clock,location)
	phase="idle"
	trophy=0.
	catalog=false
	remaining=0.
	pressed=""
	_fish_view(tab=="fish")
	if tab=="coop":
		var buddy=Yard.leader(game)
		if buddy>=0:index=buddy
		yard.open(self)
	queue_redraw()

func _close():
	if not done:
		done=true
		_fish_view(false)
		closed.emit()

func _left():
	return maxi(0,3+life.rod-life.kept[spot])

func _week():
	return int((game.day-1)/7)+1

func _borrow():
	var choices=game.story.get("choices",[])
	return life.rod<2 and life.loan_week!=_week() and game.clock>=18. and choices.size()>7 and int(choices[7])==1

func _release_grip():
	if thumb_cast:
		sport.aim=thumb_aim
		thumb_cast=false
		thumb_cancel=false
	grip=-3
	pressed=""
	aiming=false
	sport.reeling=false

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		menu_finger=-1
		if yard:yard.release()
		if tab!="fish" or catalog:pressed=""
		if tab=="fish" and not catalog and is_node_ready() and not done:
			_release_grip()
			if phase in ["wait","bite","fight"]:
				paused=true
				queue_redraw()

func _feedback():
	phase=sport.phase
	bob=sport.bob
	for event in sport.events:audio.cue(game,event)
	sport.events.clear()
	if sport.lost!="":
		_notice(sport.lost,true)
		sport.lost=""
		_release_grip()
		tap_delay=.19

func _fish_step(dt):
	var before=phase
	if phase!="landed":
		sport.advance(dt)
		_feedback()
	if phase=="fight":
		audio.tick(game,dt,sport.reeling,sport.stress)
	elif phase=="landed":
		if before!="landed":
			_release_grip()
			last_species=sport.schools[sport.target].species
			var factor=sport.schools[sport.target].size/[.81,1.,1.25][sport.target]
			caught_length=roundi(FISH[last_species][1]*factor*rng.randf_range(.83,1.14)+sport.rod*2+(2 if sport.perfect else 0))
			var record=life.records.get(str(last_species),[0,0])
			catch_note="新发现" if record[0]==0 else ("长度新纪录" if caught_length>record[1] else "成功钓获")
			last_perfect=sport.perfect
			trophy=Shore.CATCH_SECONDS
			tap_delay=.70 if live_bank else .41
			remaining=0.
		trophy=maxf(trophy,Shore.CATCH_SECONDS-.86)

func _resolve_catch(release):
	if phase!="landed" or tap_delay>0. or (not release and _left()==0):return
	var old=game.market_snapshot()
	var id=str(last_species)
	var record=life.records.get(id,[0,0])
	var loan=_borrow()
	life.records[id]=[record[0]+1,maxi(caught_length,record[1])]
	life.counts[spot]+=1
	if loan:life.loan_week=_week()
	life.release=release
	if release:
		preload("res://yard_keepsake.gd").remember(game,3)
		ALBUM.invite(game,spot,0)
	if not release:
		life.kept[spot]+=1
		game.change_item("fish",1)
	if last_perfect:life.perfect_casts+=1
	life.last_catch={"day":int(game.day),"spot":spot,"id":last_species,"length":caught_length,"released":release,
		"bank":location.get("name",WATER[spot]),"bait":sport.bait,"perfect":last_perfect,"sweeps":sport.sweep_count}
	if location.has("water") and location.has("name"):
		var banks=life.get("banks",[])
		if not banks is Array:banks=[]
		var short_list=[{"x":float(location.water.x),"y":float(location.water.y),"name":location.name,"fish":FISH[last_species][0],"length":caught_length}]
		for row in banks:
			if row is Dictionary and short_list.size()<6 and row.get("name","")!=location.name:short_list.append(row)
		life.banks=short_list
	var outcome="已放流" if release else "鲜鱼 +1"
	if release and live_bank and not shore.album.bird:outcome+="   ·   白鹭来了，点观鸟"
	if loan:outcome+="   ·   已归还贝光竿"
	if not _save(old,"%s   %s  %d 厘米   ·   %s"%[catch_note,FISH[last_species][0],caught_length,outcome]):
		_notice("保存失败，鱼还在这里。请重试或离开。",true)
		return
	if live_bank:shore.album.spawn(shore,self)
	peek=last_species
	if last_perfect:_sound("coin",1.24)
	sport.refresh_size(sport.target)
	sport.schools[sport.target].offset+=1.51
	sport.reset()
	_feedback()
	_release_grip()
	trophy=1.41
	tap_delay=.70 if live_bank else .22
	shore.step(self,0.)

func _fish_action(key):
	if live_bank and not paused and phase=="idle" and shore.album.action(self,key):
		queue_redraw()
		return true
	if key=="perspective" and live_bank and not paused and phase=="idle":
		shore.top_view=not shore.top_view
		_sound("seed")
		return true
	if key=="pause":
		paused=not paused
		_release_grip()
		queue_redraw()
		return true
	if paused:
		if key=="abort":
			sport.reset()
			_feedback()
			paused=false
			remaining=0.
			trophy=0.
			queue_redraw()
		elif key=="close":_close()
		return true
	if key=="close":
		if phase!="idle":_fish_action("pause")
		else:_close()
		return true
	if phase=="landed":
		if key=="release" or key=="keep":_resolve_catch(key=="release")
		return true
	if key=="soup" and phase=="idle" and game.stock("fish")>0:
		done=true
		_fish_view(false)
		game.book.switch_hearth(self,Table.soup(game),"")
		return true
	if key=="cast":
		if phase=="idle":
			if tap_delay>0.:return true
			trophy=0.
			remaining=0.
			sport.cast(life.assist,2 if _borrow() else life.rod)
			shore.cast_age=0.
		elif phase in ["wait","bite"]:sport.strike()
		elif phase=="fight":sport.reeling=true
		_feedback()
	elif phase!="idle":return true
	elif key.begins_with("lure"):
		sport.bait=clampi(int(key.right(1)),0,2)
		remaining=0.
		_sound("seed")
	elif key=="assist":
		var old=game.market_snapshot()
		life.assist=not life.assist
		_save(old,"舒缓模式延长提竿时间，张力增长较慢。仍需收放线。" if life.assist else "挑战模式别砸中鱼。快提竿、别进红区可达成完美。",false,"seed")
	else:return false
	queue_redraw()
	return true

func _fish_key(event):
	if event.echo:return
	var k=event.keycode
	if thumb_cast:
		if k==KEY_ESCAPE:
			_release_grip()
			queue_redraw()
		return
	if not event.pressed:
		if grip==-2 and k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:_release_grip()
		return
	if live_bank and not paused and phase=="idle":
		if k==KEY_B:
			_perform("watch")
			return
		if shore.album.mode:
			if k in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]:_perform("shutter")
			if k in [KEY_ESCAPE,KEY_BACKSPACE]:_perform("close")
			if k in [KEY_V,KEY_Z]:_perform("lens")
			return
	if k==KEY_ESCAPE:
		_perform("pause" if paused else "close")
		return
	if k==KEY_P:
		_perform("pause")
		return
	if paused:return
	if phase=="landed":
		if k==KEY_F:_perform("release")
		if k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:_perform("keep" if _left()>0 else "release")
		return
	if phase=="fight" and k in [KEY_LEFT,KEY_RIGHT]:
		sport.sweep(-1 if k==KEY_LEFT else 1)
		return
	if k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER] and grip==-3:
		grip=-2
		pressed="cast"
		_perform("cast")
		if phase=="fight":sport.reeling=true
	elif k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN] and phase in ["idle","wait"]:
		var d={KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_UP:Vector2.UP,KEY_DOWN:Vector2.DOWN}[k]
		sport.set_aim(sport.aim+d*Vector2(.059,.125))
	elif k==KEY_K and phase=="idle":_perform("soup")
	elif k==KEY_V:_perform("perspective")
	elif k==KEY_G:_perform("catalog")
	elif k==KEY_A:_perform("assist")
	elif k==KEY_R:_perform("rod")
	elif k==KEY_TAB:_perform("craft")
	elif k>=KEY_1 and k<=KEY_3:_perform("lure"+str(k-KEY_1))

func _fish_input(event):
	if event is InputEventKey:
		touch_ui=false
		get_viewport().set_input_as_handled()
		_fish_key(event)
		return
	var mouse=event is InputEventMouse
	var touch=event is InputEventScreenTouch or event is InputEventScreenDrag
	if not mouse and not touch:return
	get_viewport().set_input_as_handled()
	if mouse and event.device==InputEvent.DEVICE_ID_EMULATION:return
	if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT:return
	if touch:touch_ui=true
	var id=-1 if mouse else event.index
	var pos=event.position
	var key=_hit(pos)
	# A second finger can land before the next draw following resume.
	if not paused and phase in ["wait","bite","fight"] and Rect2(928,579,321,193).has_point(pos):key="cast"
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if thumb_cast and grip==id:
			thumb_cancel=pos.x<594. and pos.y>546.
			if not thumb_cancel and pos.distance_to(thumb_origin)>10.:
				# Relative dragging keeps the lure visible under the other thumb.
				# Reversing direction at the edge moves it back immediately.
				var delta=pos-last_grip
				sport.set_aim(sport.aim+delta/Vector2(205.,157.))
			last_grip=pos
		elif aiming and grip==id:sport.set_aim(angler.at(pos))
		if phase=="fight" and grip==id and pressed in ["cast","water"]:
			if not (sport.rush or sport.warning):last_grip=pos
			elif absf(pos.x-last_grip.x)>57.:
				sport.sweep(signf(pos.x-last_grip.x))
				last_grip=pos
		if mouse:
			hot=key
			mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hot else Control.CURSOR_ARROW
		queue_redraw()
		return
	if event.pressed:
		if grip!=-3 or key=="":return
		grip=id
		last_grip=pos
		pressed=key
		if key=="water" and not paused and not (live_bank and shore.album.mode):
			if phase in ["idle","wait"]:
				aiming=phase=="idle"
				sport.set_aim(angler.at(pos))
				if phase=="idle":
					trophy=0.
					remaining=0.
			elif phase=="bite":_perform("cast")
			elif phase=="fight":sport.reeling=true
		elif key=="cast" and not paused:
			if live_bank and phase=="idle":
				if tap_delay<=0. and not shore.album.mode:
					thumb_cast=true
					thumb_aim=sport.aim
					thumb_origin=pos
					aiming=true
					trophy=0.
					remaining=0.
			else:
				_perform("cast")
				if phase=="fight":sport.reeling=true
	elif grip==id:
		if thumb_cast:
			var cancel=(touch and event.canceled) or (pos.x<594. and pos.y>546.) or not Rect2(0,0,1280,800).has_point(pos)
			var goal=sport.aim
			_release_grip()
			if not cancel:
				sport.aim=goal
				_perform("cast")
			queue_redraw()
			return
		var fire=key==pressed and key not in ["","cast","water"] and not (touch and event.canceled)
		_release_grip()
		if fire:_perform(key)
	queue_redraw()

func _get_recipe():
	if pattern==7 and life.rod>0:
		return ["rod","改良钓竿",1,{"wood":5,"shell":3,"copper":2},0,"贝光竿鱼线更稳，最容易等到收竿时机。"]
	return RECIPES[pattern]

func _available(r):
	if r[0] in UNIQUE and game.stock(r[0])>0:return 0
	if r[0]=="rod" and life.rod>=2:return 0
	var total=1 if r[0] in UNIQUE or r[0]=="rod" else 9
	for k in r[3]:total=mini(total,int(game.sellable(k)/r[3][k]))
	if r[4]>0:total=mini(total,int(game.gold/r[4]))
	return total

func _craft():
	var r=_get_recipe()
	if qty<1 or qty>_available(r):
		_notice("请核对制作上限、可用材料与金币。",true)
		return
	var old=game.market_snapshot()
	for k in r[3]:game.change_item(k,-qty*r[3][k])
	game.gold-=r[4]*qty
	var result=""
	if r[0]=="rod":
		life.rod+=1
		result=RODS[life.rod]+" 完成，收竿范围已扩大"
	else:
		game.change_item(r[0],qty*r[2])
		if r[0]=="jam":preload("res://yard_keepsake.gd").remember(game,1)
		result="制成 %s × %d"%[goods[r[0]][1],qty*r[2]]
		if r[0] in UNIQUE:result+="   ·   已摆放"
	if pattern in [3,4,5]:
		var count=0
		for dish in qty:
			if preload("res://seed_letters.gd").cook(game,pattern)!="":count+=1
		if count:result+="  ·  田务里有 %d 封回信"%count
	if pattern<6 and Table.pin(game)==pattern:game.story.hearth.pin=-1
	if _save(old,result):
		trophy=.8
		qty=1

func _adoption_cost(i):
	return 38 if i<2 else 72

func _tend(action):
	var b=life.birds[index]
	var old=game.market_snapshot()
	var nickname=BIRDS[index]
	var meal=FEEDS[feed]
	if not b.owned:
		if action!="adopt":return
		if game.gold<_adoption_cost(index):
			_notice("金币不足，先到集市卖些收成吧。",true)
			return
		game.gold-=_adoption_cost(index)
		b.owned=true
		if _save(old,nickname+" 住进了鸡舍，今天可以喂食。",false,"bird"):trophy=.7
		return
	match action:
		"pet":
			if b.pet==game.day:return
			b.pet=game.day
			b.love+=1
			if _save(old,nickname+" 很开心，亲密度 +1",false,"bird"):trophy=1.15
		"feed":
			if b.fed==game.day:return
			if game.sellable(meal)<1:
				_notice("这种饲料不够，请换一种。",true)
				return
			game.change_item(meal,-1)
			b.fed=game.day
			if index==2 and meal=="herb":preload("res://yard_keepsake.gd").remember(game,2)
			if _save(old,nickname+" 吃饱了，睡一晚就能捡蛋。",false,"seed"):trophy=.82
		"collect":
			if b.eggs<=0:return
			var amount=b.eggs
			game.change_item("egg",amount)
			b.eggs=0
			if _save(old,"从 "+nickname+" 的窝里收获鸡蛋 × "+str(amount)):trophy=.8

func _perform(key):
	if done:return
	if tab=="coop" and yard.action(self,key):return
	if tab=="fish" and not catalog and _fish_action(key):return
	remaining=0.
	if key=="close":_close();return
	if key=="catalog" and tab=="fish" and phase=="idle":
		catalog=not catalog
		trophy=0.
		_fish_view(not catalog)
		queue_redraw()
		return
	if key.begins_with("visit") and catalog:
		var other=clampi(int(key.right(1)),0,2)
		if spot!=other:location={}
		spot=other
		sport.setup(spot,game.day,game.clock,location)
		catalog=false
		_fish_view(true)
		queue_redraw()
		return
	if key in ["hearth","open_hearth"] and tab=="craft":
		game.book.switch_hearth(self,pattern if pattern<6 else -1,"quick")
		return
	if key in TABS:_switch(key);return
	if key=="rod":
		pattern=7
		qty=1
		_switch("craft")
		return
	if key.begins_with("peek"):peek=int(key.right(1))
	elif key.begins_with("dish"):
		pattern=int(key.right(1))
		qty=1
		trophy=0.
	elif key.begins_with("bird"):
		index=int(key.substr(4,1))
		trophy=0.
		if tab=="coop":yard.pick(self)
	elif key.begins_with("meal"):feed=int(key.right(1))
	elif key in ["more","less","max"]:
		var upper=maxi(1,_available(_get_recipe()))
		qty=clampi(qty+(1 if key=="more" else -1),1,upper) if key!="max" else upper
	elif tap_delay<=0.:
		if key=="make":_craft()
		elif tab=="coop":
			_tend(key)
			if not error and remaining>0.:yard.react(self,key)
	queue_redraw()

func _hit(p):
	for k in zones:
		if zones[k].has_point(p):return k
	return ""


var menu_finger=-1
func _gui_input(event):
	if done or (tab=="fish" and not catalog):return
	if tab=="coop" and yard.gesture(self,event):
		accept_event()
		return
	if event is InputEventScreenTouch:
		accept_event()
		if event.pressed:
			if menu_finger!=-1:return
			menu_finger=event.index
		elif menu_finger==event.index:
			menu_finger=-1
			if event.canceled:
				pressed=""
				queue_redraw()
				return
		else:return
		var click=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.position=event.position
		click.pressed=event.pressed
		event=click
	elif event is InputEventMouse and (event.device==InputEvent.DEVICE_ID_EMULATION or menu_finger!=-1):return
	if event is InputEventMouseMotion:
		var id=_hit(event.position)
		if hot!=id:
			hot=id
			mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hot else Control.CURSOR_ARROW
			queue_redraw()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		var key=_hit(event.position)
		if event.pressed:pressed=key
		else:
			var valid=pressed==key and key!=""
			pressed=""
			if valid:_perform(key)
		queue_redraw()

func _input(event):
	if done:return
	if tab=="fish" and not catalog:
		_fish_input(event)
		return
	if event is InputEventScreenTouch and not touch_ui:
		touch_ui=true
		queue_redraw()
	if not event is InputEventKey or not event.pressed or event.echo or done:return
	touch_ui=false
	get_viewport().set_input_as_handled()
	var k=event.keycode
	if tab=="coop" and k==KEY_V and zones.has("walk"):_perform("walk")
	elif tab=="coop" and k==KEY_S and zones.has("stay"):_perform("stay")
	elif tab=="craft" and k==KEY_K:_perform("hearth")
	elif tab=="fish" and k==KEY_G:_perform("catalog")
	elif catalog and k==KEY_ESCAPE:_perform("catalog")
	elif catalog and k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
		var offset=1 if k in [KEY_RIGHT,KEY_DOWN] else -1
		peek=posmod(peek+offset*(3 if k in [KEY_UP,KEY_DOWN] else 1),9)
		queue_redraw()
	elif catalog and k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:_perform("visit"+str(peek/3))
	elif catalog and k in [KEY_A,KEY_F]:return
	elif k==KEY_ESCAPE:_close()
	elif k==KEY_TAB:_switch(TABS[(TABS.find(tab)+(2 if event.shift_pressed else 1))%3])
	elif k>=KEY_1 and k<=KEY_3:_switch(TABS[k-KEY_1])
	elif k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
		var d=1 if k in [KEY_RIGHT,KEY_DOWN] else -1
		match tab:
			"craft":_perform("dish"+str((pattern+(2 if k in [KEY_DOWN,KEY_UP] else 1)*d+10)%10))
			"coop":_perform("bird"+str((index+d+4)%4))
	elif k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
		if tab=="craft":_perform("make")
		else:
			var b=life.birds[index]
			if not b.owned:_perform("adopt")
			elif b.eggs>0:_perform("collect")
			elif b.pet!=game.day:_perform("pet")
			elif b.fed!=game.day:_perform("feed")
	elif tab=="coop" and k==KEY_F:_perform("meal"+str((feed+1)%3))
	elif tab=="craft" and k in [KEY_EQUAL,KEY_MINUS]:_perform("less" if k==KEY_MINUS else "more")

func _process(dt):
	if done or paused:return
	var animating=(tab!="craft" and not catalog) or trophy>0.
	tap_delay=maxf(0.,tap_delay-dt)
	trophy=maxf(0.,trophy-dt)
	if remaining>0.:
		remaining-=dt
		if remaining<=0.:queue_redraw()
	elapsed+=dt
	if tab=="fish" and not catalog and not (live_bank and shore.album.mode):
		_fish_step(minf(dt,.12))
	anim_step+=dt
	if animating and anim_step>=.033:
		if tab=="coop":yard.step(self,minf(.1,anim_step))
		if tab=="fish" and not catalog:
			shore.step(self,anim_step)
			if not live_bank:fish_view.render_target_update_mode=SubViewport.UPDATE_ONCE
		anim_step=0.
		queue_redraw()
func _card(x,y,w,h,fill,rounding=16,outline=Color.TRANSPARENT,edge=1):
	var key=[fill,rounding,outline,edge]
	if not style_cache.has(key):
		var s=StyleBoxFlat.new()
		s.bg_color=fill
		s.set_corner_radius_all(rounding)
		if outline.a>0:
			s.set_border_width_all(edge)
			s.border_color=outline
		if style_cache.size()>256:style_cache.clear()
		style_cache[key]=s
	draw_style_box(style_cache[key],Rect2(x,y,w,h))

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

func _draw():
	zones.clear()
	if done:return
	if tab=="coop":
		yard.paint(self)
		return
	if tab=="fish" and not catalog:
		angler.draw(self)
		return
	draw_rect(Rect2(0,0,1280,800),Color("0d242bb0"))
	_card(52,44,1176,726,Color("4129128a"),34)
	_card(52,33,1176,726,PAPER,34,Color("fffbed"),5)
	_card(57,38,1166,86,BAY,28)
	draw_rect(Rect2(57,88,1166,36),BAY)
	draw_rect(Rect2(57,124,1166,5),COIN)
	_dot(114,80,29,Color("2c7365"))
	if tab=="fish":Art.fish(self,114,80,2,.77)
	elif tab=="craft":Art.icon(self,"soup",114,80,.79)
	else:Art.icon(self,"egg",114,80,.79)
	_text(157,80,190,"风栖小日子",30,PAPER,false,true)
	for i in 3:
		var x=353+164*i
		var rect=Rect2(x,53,154,54)
		zones[TABS[i]]=rect
		var focus=tab==TABS[i]
		if focus or hot==TABS[i]:_card(x,53,154,54,PAPER if focus else TEAL,27)
		_text(x,80,154,LABELS[i],22,BAY if focus else PAPER,true,focus)
	_text(852,80,99,"第 %d 天"%game.day,18,SKY,true)
	_coin(979,79,14)
	_text(1003,80,93,"%d 金"%game.gold,20,COIN)
	_pill("close",1100,54,94,53,"离开",false,20)
	match tab:
		"fish":_fish_catalog()
		"craft":_craft_ui()
	_card(86,688,1108,50,(Color("f8dcbf") if error else Color("dfeccb")) if remaining>0. else Color("f5e7c6"),19)
	if remaining>0.:
		_text(100,712,1080,toast,20,RED if error else BAY,true,true)
	else:
		var note={
			"fish":"方向键选择鱼种   ·   回车前往水域   ·   G / Esc 返回",
			"craft":"方向键选配方   ·   加减键改数量   ·   空格制作   ·   主线预留材料不参与制作",
			"coop":"轻点鸡鸭或用方向键选择   ·   空格捡蛋、抚摸、投喂   ·   F 切换饲料"
		}[tab]
		if touch_ui:
			note={
				"fish":"点鱼种查看习性，点右下按钮前往对应水域",
				"craft":"点配方选手作，再点加减调整份数。主线预留材料不参与制作。",
				"coop":"点鸡鸭切换照料对象。先选一种饲料，再点投喂。"
			}[tab]
		_text(99,712,1082,note,18,MUTE,true)

func _exit_tree():
	if yard:yard.pause()
	if live_bank and is_instance_valid(shore):
		shore.restore()
		shore.queue_free()
		live_bank=false

func _fish_view(active):
	if live_bank:
		shore.restore(done)
		shore.queue_free()
		shore=null
		angler.bank=null
		live_bank=false
	if not active:
		if fish_view:fish_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		return
	if location.has("landing") and is_instance_valid(game.bay):
		var visit=preload("res://bank_session.gd").new()
		if visit.setup(self):
			shore=visit
			angler.bank=visit
			live_bank=true
			return
		visit.free()
	if not fish_view:
		var small=OS.has_feature("mobile") or OS.has_feature("web") or RenderingServer.get_current_rendering_method()=="gl_compatibility"
		fish_view=SubViewport.new()
		fish_view.size=Vector2i(849,288) if small else Vector2i(1132,384)
		fish_view.world_3d=World3D.new()
		fish_view.transparent_bg=true
		fish_view.handle_input_locally=false
		fish_view.gui_disable_input=true
		fish_view.msaa_3d=Viewport.MSAA_DISABLED if small else Viewport.MSAA_2X
		add_child(fish_view)
		shore=Shore.new()
		fish_view.add_child(shore)
		shore.setup(self,small)
	else:shore.step(self,0.)
	fish_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS

func _fish_catalog():
	_card(80,141,1120,535,PALE,27,RULE,2)
	_text(109,186,264,"风栖鱼类图鉴",30,BAY,false,true)
	_text(397,186,453,"已遇 %d / 9     ·     完美收竿 %d 次"%[life.records.size(),life.perfect_casts],21,TEAL,false,true)
	_pill("catalog",1012,154,164,61,"返回钓点",true,21)
	for i in 9:
		var x=104+(i%3)*208
		var y=231+int(i/3)*139
		var id="peek"+str(i)
		zones[id]=Rect2(x,y,197,127)
		var have=life.records.has(str(i))
		_card(x,y,197,127,Color("e0f1d5") if peek==i else (Color("ffe8ac") if id==hot else Color("f5ecd2")),19,TEAL if peek==i else RULE,3 if peek==i else 1)
		Art.fish(self,x+100,y+49,i,1.64,have)
		_text(x,y+98,197,FISH[i][0] if have else "未记录",20,BAY if have else MUTE,true,have)
	var record=life.records.get(str(peek),[0,0])
	var seen=record[0]>0
	var area=peek/3
	_card(743,231,431,406,Color("e1f1e2"),23,Color("9dbb90"),2)
	_text(761,268,394,WATER[area]+"   ·   第 %02d 号"%(peek+1),22,BAY,true,true)
	Art.fish(self,961,355,peek,2.93,seen)
	_text(760,451,394,FISH[peek][0]+"    %d 尾 · 最长 %d 厘米"%record if seen else "这尾鱼还没遇见",22,BAY,true,true)
	_text(760,494,394,FISH[peek][2],19,MUTE,true)
	_text(760,531,394,sport.BAITS[peek%3]+"   ·   "+sport.HABIT[peek%3],18,TEAL,true)
	_pill("visit"+str(area),812,559,294,57,"去"+WATER[area]+"钓鱼",true,21)

func _oval(x,y,w,h,col):
	var p=PackedVector2Array()
	for i in 24:
		var angle=TAU*i/24.
		p.append(Vector2(x+cos(angle)*w,y+sin(angle)*h))
	draw_colored_polygon(p,col)

func _sky(sunset=false):
	var night=game.clock>=18.
	var sky=Color("374d76") if night else (Color("ffd5ac") if sunset else Color("bfe4e5"))
	_card(0,0,658,267,sky,21)
	var sun=Color("ffdaa0") if sunset else Color("e9efd4")
	_dot(542,54,49,Color("506085") if night else sun)
	_dot(542,54,35,Color("fff2b8"))
	_dot(542,54,29,Color("fff9dc"))
	if night:
		_dot(529,46,4,Color("f6eabc"))
		_dot(536,36,6,Color("f6eabc"))
		_dot(562,62,8,Color("f6eabc"))
		for i in 31:
			var sx=22+(i*133)%606
			var sy=9+(i*17)%64
			if abs(sx-542)<47:continue
			if i%6==1:_spark(sx,sy)
			else:_dot(sx,sy,1.6+sin(elapsed+i)*.51,PALE)
	for i in (0 if night else 3):
		var x=83+194*i+sin(elapsed*.15+i)*10
		var y=45+sin(i*6.4+1.2)*17-i*9
		_stroke(x-40,y,x+37,y,13,PALE)
		_dot(x-16,y-4,17,PALE)
		_dot(x-1,y-9,21,PALE)
		_dot(x+20,y-3,13,PALE)
	for i in (0 if night else 3):
		var x=147+i*24+sin(1.+elapsed*.22)*31
		var y=34+i*6+3*sin(elapsed*1.6+i)
		var b=cos(elapsed*3.+i)*3
		_stroke(x-8,y-3-b,x,y+1,2.5,TEAL)
		_stroke(x,y+1,x+8,y-3-b,2.5,TEAL)
	_shape([0,101,63,72,128,90,216,64,261,85,313,74,369,102,412,95,458,64,502,97,587,87,624,59,658,67,658,137,0,137],Color("57818e") if night else Color("8dbfb0"))
	_shape([0,105,51,93,135,111,178,93,268,104,328,96,397,115,535,91,611,87,658,75,658,142,0,142],Color("486977") if night else Color("70a594"))

func _tree(x,y,s,c):
	_stroke(x,y,x,y-24*s,5*s,Color("805330"))
	_dot(x,y-25*s,19*s,c)
	_dot(x+13*s,y-25*s,12*s,c)
	_dot(x-7*s,y-37*s,13*s,c.lightened(.13))
	_dot(x+6*s,y-41*s,7*s,c.lightened(.27))

func _label(id):
	return goods[id][1] if id in goods else ("钓竿" if id=="rod" else id)

func _craft_ui():
	_text(89,169,258,"配方手帖",26,BAY,false,true)
	_text(260,170,264,"共用农场背包",17,MUTE,true)
	_pill("open_hearth",525,142,217,53,"风栖小灶   K",true,21)
	for i in RECIPES.size():
		var r=RECIPES[i]
		var x=87+(i%2)*335
		var y=203+int(i/2)*94
		var key="dish"+str(i)
		zones[key]=Rect2(x,y,322,85)
		var focus=pattern==i
		var made=(r[0]=="rod" and life.rod>=2) or (r[0] in UNIQUE and game.stock(r[0])>0)
		_card(x,y,322,85,Color("e3efda") if focus else (Color("ffecba") if key==hot else PALE),18,TEAL if focus else RULE,3 if focus else 1)
		_dot(x+46,y+42,32,Color("ffebba") if focus else Color("f3e8cb"))
		Art.icon(self,r[0],x+46,y+43,.95)
		if i in [3,4,5]:Art.icon(self,["tomato","berry","pumpkin"][i-3],x+67,y+55,.48)
		_text(x+92,y+27,188,r[1],21,INK,false,true)
		var subtitle="制成 "+_label(r[0])+" × "+str(r[2])
		if r[0]=="rod":subtitle="当前  "+RODS[life.rod]
		if r[0] in UNIQUE:subtitle="家具   ·   限一件"
		_text(x+92,y+58,191,subtitle,16,MUTE)
		if made or focus:
			_dot(x+288,y+43,13,TEAL if focus else Color("c59552"))
			if made:
				_stroke(x+282,y+43,x+287,y+48,2.8,PALE)
				_stroke(x+287,y+48,x+294,y+37,2.8,PALE)
			else:
				_stroke(x+286,y+37,x+292,y+43,3,PALE)
				_stroke(x+292,y+43,x+286,y+49,3,PALE)
	var r=_get_recipe()
	var n=_available(r)
	var id=r[0]
	var is_tool=id=="rod"
	var is_one=id in UNIQUE or is_tool
	var capped=life.rod>=2 if is_tool else (id in UNIQUE and game.stock(id)>0)
	_card(766,151,428,514,PALE,24,RULE,2)
	_card(782,167,396,106,Color("f3e7c7"),18)
	_dot(843,219,43,PALE)
	Art.icon(self,id,843,219,1.29+.32*sin(trophy*PI/.8))
	if trophy>0.:
		_spark(883,198+sin(elapsed*3.)*14)
		_spark(804,230+cos(elapsed*3.)*14)
	_text(905,199,245,r[1],26,BAY,false,true)
	if is_tool:_text(905,241,245,RODS[life.rod]+"  /  %d 级"%life.rod,18,MUTE)
	else:_text(905,241,245,_label(id)+"  ·  已有 %d 件"%game.stock(id),18,MUTE)
	_text(791,301,377,r[5],18,INK)
	draw_dashed_line(Vector2(792,330),Vector2(1166,330),RULE,2.,6.)
	if capped:
		_text(791,393,375,"已升至最高等级" if is_tool else "已在农场安放",22,BAY,true,true)
		_text(791,438,375,"去外湾试一试新钓竿吧。" if is_tool else "这件家具只需要做一次。",17,MUTE,true)
	else:
		_text(793,352,210,"制作材料",18,BAY,false,true)
		_text(1001,352,167,"可用 / 所需",17,MUTE,true)
		var j=0
		for part in r[3]:
			var y=389+40*j
			Art.icon(self,part,812,y,.56)
			var need=r[3][part]*qty
			var amount=game.sellable(part)
			_text(844,y,143,_label(part),18,INK)
			_text(1001,y,167,"%d / %d"%[amount,need],19,TEAL if amount>=need else RED,true,true)
			j+=1
	if is_one:
		if not capped:
			_text(790,515,367,("下一级   "+RODS[life.rod+1]) if is_tool else ("另付 %d 金币"%r[4] if r[4]>0 else "无需额外金币"),19,TEAL,true,true)
	else:
		_text(793,504,96,"份数",19,MUTE)
		_pill("less",869,479,57,50,"−",false,23,qty>1)
		_text(926,504,71,str(qty),23,BAY,true,true)
		_pill("more",996,479,57,50,"+",false,23,qty<n)
		_pill("max",1065,479,103,50,"最多",false,18,qty<n)
	var line="材料或金币不足，可在集市与探索地补充。"
	if capped:line="配方已完成"
	elif n>0:line="将获得  "+(RODS[life.rod+1] if is_tool else (_label(id)+" × "+str(qty*r[2])))
	_text(792,561,374,line,18,TEAL if n>0 or capped else RED,true)
	if pattern<6:
		_pill("make",790,587,162,59,"快速制作",false,20,n>0)
		_pill("hearth",963,587,207,59,"亲手做一份" if n>0 else "去小灶备料",true,20)
	else:_pill("make",790,587,379,59,"已完成" if capped else ("改良钓竿" if is_tool else "确认制作"),true,22,n>0)

func _heart(x,y,s):
	var red=Color("ea5960")
	_dot(x-.38*s,y-.3*s,.61*s,red)
	_dot(x+.38*s,y-.3*s,.61*s,red)
	_shape([x-.94*s,y,x+.94*s,y,x,y+s],red)
	_dot(x-.48*s,y-.47*s,.19*s,PALE)

func _bird(x,y,i,s,dir,lit):
	draw_set_transform(Vector2(x,y),0,Vector2(s*dir,s))
	var coat=Color(["fff3cb","f9af52","ffdf59","faf3d6"][i]) if lit else Color("cdbdaf")
	var feather=Color(["db9c5d","d06b33","e3a132","70998a"][i]) if lit else Color("aa9988")
	var comb=Color("cb4e2b") if lit else Color("967f66")
	var beak=Color("f08c27") if lit else Color("997d5d")
	var ink=Color("343b34")
	var duck=i>=2
	var head=Color("287c73") if lit and i==3 else coat
	for j in [-1,1]:
		_stroke(j*12,12,j*12,35,5,beak)
		_stroke(j*12,35,j*12+11,35,5,beak)
	if not duck:
		_dot(17,-34,8,comb)
		_dot(9,-30,6,comb)
		_dot(26,-31,6,comb)
		_dot(31,3,7,comb)
		_stroke(-22,0,-43,-16,15,feather)
		_stroke(-20,5,-47,-5,13,feather.lightened(.12))
	else:
		_stroke(-17,10,-43,-6,14,feather)
	_oval(-5,6,35,24,feather)
	_oval(-4,3,35,23,coat)
	_dot(18,-12,22,head)
	_oval(-15,3,20,14,feather)
	_oval(-11,1,17,10,feather.lightened(.2))
	if duck:
		_card(32,-12,24,12,beak,6)
		_stroke(38,-8,50,-8,3,COIN if lit else HAZE)
	else:_shape([35,-14,51,-9,35,-3],beak)
	if not lit or fmod(elapsed+i*1.82,4.1)>.14:
		_dot(25,-17,4.4,ink)
		_dot(26,-18,1.4,PALE)
	else:_stroke(21,-16,28,-16,2,ink)
	_oval(17,-6,5.4,3.2,Color("efac88") if lit else HAZE)
	draw_set_transform(Vector2.ZERO)
