extends CanvasLayer
const D=preload("res://town.gd")
const F=preload("res://NotoFarm.ttf")
const TEAL=Color("185e54")
const RED=Color("ae4e28")
const INK=Color("333c32")
const HINT=Color("756547")
const PAPER=Color("fff7e4")
const COUNCIL=preload("res://commons.gd")
const LABOR=preload("res://council_rules.gd")
const GARDEN=preload("res://civic.gd")
const TIDES=preload("res://sluice.gd")
const FLOW=preload("res://tide_marks.gd")
const BAY_LIFE=preload("res://lowlands.gd")
const FORGE=preload("res://furnace_letters.gd")
const WALK=preload("res://first_walk.gd")
var game
func parcel_person():return WALK.recipient(game)
func story_mark():
	if state.m in range(19,24):return COUNCIL.mark(self)
	if state.m in range(14,19):return GARDEN.mark(self)
	if state.m in [10,11,12,13]:return TIDES.mark(self)
	if state.m==8:return FLOW.mark(self,"G")
	if state.m==9:return FLOW.mark(self,"H")
	if state.m==6 and not state.sites.has("D"):return BAY_LIFE.mark(self)
	return WALK.mark(self)
func story_zone():return WALK.destination(self)

func tea_first():
	if layer!=83 or not is_instance_valid(active):return
	close()
	active.talk_guest(true)

func offer_loaf(i):
	if WALK.give(self,i):WALK.after_gift(self,i)
	else:
		close()
		game.say("面包还在。请走近后再递一次，或检查存储空间。")

func get_loaves(j):
	if not WALK.bake(self,j):
		close()
		game.say("没能交接，请带胡萝卜在面包房柜台重试。")
		return
	var i=parcel_person()
	game.sounds.play("ding")
	if WALK.at_baker(self):
		if is_instance_valid(active.parcel_model):
			active.parcel_model.hide()
			active.return_carrot.show()
		active._say("留下一只，另一只带给"+D.PEOPLE[i][0]+"。出门后看路标。")
	close()
	game.bay.mark_resident(i)
var root
var active
var gift
var page=-1
var visit=null
var next_forge=""
var request_day=-1
var house_note=""
var store_room

func _release_counter():
	if is_instance_valid(store_room):store_room.queue_free()
	store_room=null

func _resume_counter():
	active=store_room
	store_room=null
	game.locked=true
	game.visible=false
	game.hud.visible=false
	game.cursor.visible=false
	game.release_controls()
	active.resume_store()
var lights=preload("res://homecoming.gd").new()
var port_log=preload("res://harbor.gd").new()
var entrances=preload("res://doorways.gd").new()
var here="A"
var doing=false
var prior_tab=0
var days=["春","夏","秋","冬"]
var section
var head_note=""
var lock_input=false
var random=RandomNumberGenerator.new()
var state:
	get:return game.story

func _ready():
	layer=35

func place_gift():
	if gift or state.choices.size()<3 or state.sleep_until>game.day:return
	gift=game.group(game,Vector3(-2.06,.013,-1.655))
	game.tube(gift,0,.263,0,.11,.54,"884c2a")
	game.tube(gift,0,.555,0,.71,.078,"b9753f")
	if state.choices[2]==0:
		game.tube(gift,0,.697,0,.262,.196,"368580",1.85)
		game.tube(gift,0,.803,0,.458,.026,"b9e1c8")
	else:
		game.tube(gift,0,.799,0,.295,.413,"ffdf94",1.13)
		for i in 4:game.box(gift,.042,.679+i*.073,.149,.105,.018,.022,"47595d")

func blank(x,y,w,h,c,r=22,line=Color.TRANSPARENT):
	var p=Panel.new()
	var s=StyleBoxFlat.new()
	s.bg_color=c
	s.set_corner_radius_all(r)
	if line.a>0:
		s.set_border_width_all(2)
		s.border_color=line
	p.add_theme_stylebox_override("panel",s)
	p.position=Vector2(x,y)
	p.size=Vector2(w,h)
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(p)
	return p

func label(txt,x,y,w,h,px,col=INK,center=false):
	var a=Label.new()
	a.mouse_filter=Control.MOUSE_FILTER_IGNORE
	a.add_theme_font_override("font",F)
	a.add_theme_font_size_override("font_size",px)
	a.add_theme_color_override("font_color",col)
	a.add_theme_constant_override("line_spacing",5)
	a.position=Vector2(x,y)
	a.size=Vector2(w,h)
	a.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	a.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	if center:a.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	a.text=txt
	root.add_child(a)
	return a

func button(txt,x,y,w,h,fn,primary=true,px=21):
	var a=Button.new()
	a.position=Vector2(x,y)
	a.size=Vector2(w,h)
	a.focus_mode=Control.FOCUS_NONE
	a.text=txt
	a.add_theme_font_override("font",F)
	a.add_theme_font_size_override("font_size",px)
	for mode in ["normal","hover","pressed"]:
		var s=StyleBoxFlat.new()
		s.bg_color=(TEAL if primary else Color("f2dfbc")) if mode=="normal" else (Color("257967") if primary else Color("ffe2a0"))
		if mode=="pressed":s.bg_color=Color("c15c30")
		s.set_corner_radius_all(19)
		a.add_theme_stylebox_override(mode,s)
		a.add_theme_color_override("font_color" if mode=="normal" else "font_"+mode+"_color",PAPER if primary or mode=="pressed" else INK)
	a.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	a.pressed.connect(fn)
	root.add_child(a)
	return a

func image_at(tex,x,y,w,h):
	var a=TextureRect.new()
	a.position=Vector2(x,y)
	a.size=Vector2(w,h)
	a.texture=tex
	a.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	a.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	a.mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(a)
	return a

func person(idx,x,y,size):
	var i=[0,1,6,3,5,11,4,7,8,9,10,2][idx]
	var tex=AtlasTexture.new()
	tex.atlas=load("res://people1.png" if i<6 else "res://people2.png")
	var unit=tex.atlas.get_size()/Vector2(3,2)
	tex.region=Rect2(Vector2(i%3,(i%6)/3)*unit+Vector2.ONE*3,unit-Vector2.ONE*6)
	image_at(tex,x,y,size,size)

var work_camera
var work_hidden=[]
var rubbing
var street_chat
func _release_street():
	if is_instance_valid(rubbing):rubbing.dispose()
	rubbing=null
	if is_instance_valid(street_chat):street_chat.dispose()
	street_chat=null

func open_notes(i=-1,exact=-1):
	wipe()
	root.get_child(0).hide()
	street_chat=preload("res://paired_pages.gd").new()
	root.add_child(street_chat)
	street_chat.start(self,i,exact)

func chat_local(i,msg=""):
	wipe()
	root.get_child(0).hide()
	street_chat=preload("res://road_dialogue.gd").new()
	root.add_child(street_chat)
	street_chat.start(self,i,msg)

func seventh():
	return game.get_node_or_null("SeventhTree")

func wipe(keep_tree=false):
	var tree=seventh()
	if tree and not keep_tree:tree.release_view()
	_release_street()
	if is_instance_valid(root):
		root.visible=false
		root.queue_free()
	root=Control.new()
	add_child(root)
	root.size=Vector2(1280,800)
	blank(0,0,1280,800,Color("122c26aa"),0)
	game.locked=true
	game.cancel_tour()
	game.task=null
	game.dst=game.hero.position
	game.release_controls()

	game.cursor.visible=false
	game.journal.queue_redraw()

func close():
	if is_instance_valid(work_camera):
		game.cam.make_current()
		work_camera.queue_free()
		work_camera=null
		for actor in work_hidden:
			if is_instance_valid(actor):actor.show()
		work_hidden.clear()
	var tree=seventh()
	if tree:tree.release_view()
	_release_street()
	if is_instance_valid(root):
		root.visible=false
		root.queue_free()
	root=null
	page=-1
	game.journal.show()
	if layer==83 and is_instance_valid(active):
		layer=35
		active._close_panel()
		return
	game.locked=false
	game.update_tip()
	game.journal.queue_redraw()

func _unhandled_input(e):
	if game and game.bay and game.bay.outing.exposure:return
	if game.locked and is_instance_valid(root) and (not is_instance_valid(active) or layer==83) and e is InputEventKey and e.keycode==KEY_ESCAPE and e.pressed:
		get_viewport().set_input_as_handled()
		close()

func market_here():
	var bay=game.bay
	for door in entrances.list:
		if door.room in ["store","post","oven","kiln","port"] and bay.at_point(door):return true
	if is_instance_valid(visit):
		for spot in visit.points:
			if spot.target=="shop" and bay.xz(visit.position+spot.pos-game.hero.position).length()<=1.55:return true
	return false

func open_page(n):
	if is_instance_valid(active):return
	# Read notes and preview the day anywhere. Trade and descend at the fixtures.
	if n in [4,5] and not market_here():
		close()
		game.bay.mark_point(entrances.list[4])
		game.say("买卖在柜台办理。已标出烤炉街杂货铺。")
		return
	if n==6 and not game.bay.at_site("H"):
		close()
		game.bay.mark_site("H")
		return
	if n==14 and (here not in SITES or not game.bay.at_site(here)):
		close()
		game.bay.mark_site(here if here in SITES else (story_zone() if story_zone() in SITES else "C"))
		return
	if n==18 and here!="A":
		back_home()
		return
	mount_page(n)

func mount_page(n):
	if is_instance_valid(active):return
	wipe(n==0 and state.m<2)
	page=n
	match n:
		0:story_page()
		1:map_page(story_zone())
		2:album()
		3:directory()
		4,5:
			active=preload("res://market.gd").new()
			active.game=game
			active.from_store=is_instance_valid(store_room)
			active.start_tab=n-4
			if n==4 and next_forge!="" and game.bay.at_point(entrances.list[4]):
				if next_forge in ["pick","blade"] or request_day==game.day:
					active.start_tab=4 if next_forge in ["blade","pick"] else 3
					active.forge_focus=next_forge
				next_forge=""
			active.closed.connect(album_close,CONNECT_DEFERRED)
			root.add_child(active)
		6:
			display_activity("cavern")
		7:logbook()
		8:entrances.walk(self,0)
		9:seeds()
		10:routines()
		11:
			var water=game.bay.near_water()
			if water.is_empty():port_log.show_log(self)
			else:open_fishing(water.spot,water)
		12:display_activity("life","coop")
		13:display_activity("life","craft")
		14:activities()
		15:trail()
		16:fest()
		17:display_activity("wardrobe")
		20:open_hearth()
		18,19:
			active=preload("res://fieldbook.gd").new()
			active.game=game
			active.sleep_mode=n==19
			active.decided.connect(field_result,CONNECT_DEFERRED)
			root.add_child(active)

func switch_hearth(who,which,source):
	if not is_instance_valid(active) or who!=active:return
	_release_counter()
	active.set_process_input(false)
	active.mouse_filter=Control.MOUSE_FILTER_IGNORE
	active=null
	open_hearth(which,source)

func open_hearth(which=-1,source=""):
	if is_instance_valid(active):return
	if not is_instance_valid(root) or page!=20:wipe()
	page=20
	active=load("res://hearth.gd").new()
	active.game=game
	active.initial=which
	active.origin=source
	active.closed.connect(close_hearth.bind(source),CONNECT_DEFERRED)
	root.add_child(active)

func close_hearth(dest,recipe,source):
	active=null
	close()
	kitchen_trip(source if dest=="" and source!="" else dest,recipe)

func kitchen_trip(dest,recipe):
	if dest=="quick":
		open_page(13)
		active._perform("dish"+str(recipe))
	elif dest=="market":open_page(4)
	elif dest=="mine":open_page(6)
	elif dest.begins_with("sell/"):
		open_page(5)
		if not is_instance_valid(active):return
		active.selected=dest.substr(5)
		active._refresh()
	elif dest.begins_with("source/"):
		match dest.substr(7):
			"fish":
				open_page(1)
				root.get_child(-1).for_supper()
			"orange":game.bay.mark_region("D")
			"herb":game.bay.mark_region("C")
			"egg":open_page(12)
			_:open_page(18)

func tea_page():
	game.tea.outside(self)

var print_slip={}
func enter_house(room):
	if is_instance_valid(active) or is_instance_valid(root):return
	if room!="store":next_forge=""
	game.cancel_tour()
	game.task=null
	game.selected=null
	game.dst=game.hero.position
	game.bay.clear()
	game.release_controls()
	game.locked=true
	if room in ["oven","post","store"]:game.bay.loaves.sound.effect(game,"door")
	if room=="home" and game.tea.status(game)=="invited":
		if not game.tea.arrange(game,"visiting"):
			close()
			game.say("进屋前未能保存邀约，请检查存储空间再试。")
			return
	game.visible=false
	game.hud.visible=false
	game.cursor.visible=false
	active=load("res://interior.gd").new()
	active.game=game
	active.room_id=room
	active.print_slip=print_slip
	print_slip={}
	active.leave.connect(leave_house,CONNECT_DEFERRED)
	game.get_parent().add_child(active)
	house_note=entrances.first_visit(game,room)

func leave_house(action):
	if action is String and action in ["bedroom","living"] and is_instance_valid(active) and active.room_id=="home":
		# Keep the world and outdoor input suspended across the internal door.
		var old=active
		old.process_mode=Node.PROCESS_MODE_DISABLED
		# On GLES let the old 3D pass finish before replacing its camera and
		# textures. A short fade covers that frame while outdoor input stays locked.
		var veil:CanvasLayer
		var shade:ColorRect
		if old.gl_mode and DisplayServer.get_name()!="headless":
			veil=CanvasLayer.new()
			veil.layer=96
			add_child(veil)
			shade=ColorRect.new()
			shade.color=Color("192e37")
			shade.modulate.a=0.
			shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
			veil.add_child(shade)
			shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			await create_tween().tween_property(shade,"modulate:a",1.,.096).finished
			if not is_instance_valid(old) or old!=active:
				veil.queue_free()
				return
		old.hud.visible=false
		old.hide()
		old.queue_free()
		if veil:await RenderingServer.frame_post_draw
		active=load("res://interior.gd").new()
		active.game=game
		active.room_id="home"
		active.bedroom=action=="bedroom"
		active.from_hall=true
		active.leave.connect(leave_house,CONNECT_DEFERRED)
		game.get_parent().add_child(active)
		if veil:
			var reveal=create_tween()
			reveal.tween_property(shade,"modulate:a",0.,.129)
			reveal.tween_callback(veil.queue_free)
		return
	if is_instance_valid(active):
		if active.room_id=="oven" and active.range_table and active.range_table.scene=="done":
			game.bay.residents.after_breakfast(game.bay)
		active.visible=false
		active.process_mode=Node.PROCESS_MODE_DISABLED
		if active.room_id=="store" and action in ["shop","market"] and game.bay.at_point(entrances.list[4]):
			store_room=active
			active.hud.hide()
		else:active.queue_free()
	active=null
	game.visible=true
	game.hud.visible=true
	game.cam.make_current()
	game.release_controls()
	game.refresh_decor()
	close()
	if house_note!="":game.say(house_note)
	if action is String and action=="outing":
		game.bay.outing.guide(self)
		return
	if action is String and action=="tea":
		tea_page()
		return
	if action is Dictionary and action.has("find_worker"):
		game.bay.mark_resident(action.find_worker)
		return
	if action is Dictionary and action.has("field_job"):
		field_result(action.field_job)
		return
	if action is Dictionary:
		kitchen_trip(action.dest,action.recipe)
		return
	var pages={"market":4,"shop":4,"craft":13,"cook":13,"wardrobe":17,"sleep":19,"album":2,"story":0,"fish":11,"coop":12}
	if action.begins_with("fishing_"):
		game.bay.mark_fishing(int(action.right(1)))
	elif pages.has(action):open_page(pages[action])

func open_fishing(spot=0,context={}):
	if is_instance_valid(active):return
	wipe()
	page=11
	active=load("res://life.gd").new()
	active.game=game
	active.start_tab="fish"
	active.location=context.duplicate(true)
	active.start_spot=clampi(int(spot),0,2)
	active.closed.connect(finish_fishing.bind(port_log.total(game)),CONNECT_DEFERRED)
	root.add_child(active)

func finish_fishing(start_count):
	album_close()
	if port_log.total(game)>start_count:
		game.say(port_log.result(game))

func open_aquarium():
	if is_instance_valid(active):return
	wipe()
	active=load("res://aquarium.gd").new()
	active.game=game
	active.closed.connect(back_to_tide,CONNECT_DEFERRED)
	active.fish.connect(aquarium_trip,CONNECT_DEFERRED)
	root.add_child(active)

func aquarium_trip(spot):
	active=null
	close()
	game.bay.mark_fishing(spot)

func back_to_tide():
	active=null
	port_log.show_log(self)

func improve_rod():
	open_page(13)
	active._perform("rod")

func fish_recipe():
	open_hearth(preload("res://hearth_table.gd").soup(game))

func fish_sale():
	open_page(5)
	if is_instance_valid(active) and game.stock("fish")>0:
		active.selected="fish"
		active.qty=1
		active._refresh()

func field_result(n):
	var cell=active.focus_cell if n==14 and is_instance_valid(active) else -1
	var plots=active.sketch.plan.duplicate() if n==11 and is_instance_valid(active) else {}
	active=null
	close()
	if n==14:game.tend_one(cell)
	elif n in [83,84,85]:open_hearth(n-80)
	elif n in [3,9]:back_home()
	elif n==4:open_page(9)
	elif n==5:open_page(0)
	elif n==6:open_page(17)
	elif n==7:open_page(20)
	elif n==10:FLOW.water(self)
	elif n==11:game.begin_sowing(plots)
	elif n==13:
		var buyer=game.Orders.buyer(game)
		if buyer>=0 and game.Orders.ready(game):game.bay.mark_resident(buyer)
	elif n==12:
		game.bay.mark_point(entrances.list[4])
		game.say("沿箭头去杂货铺，进店找买卖柜台")
	elif n>=0:game.begin_tour(n)

func display_activity(file,start=""):
	active=load("res://"+file+".gd").new()
	active.game=game
	if start!="":active.start_tab=start
	active.closed.connect(album_close,CONNECT_DEFERRED)
	root.add_child(active)
	
func sheet(exit_label=""):
	blank(62,56,1156,688,PAPER,44,Color("f8d696"))
	blank(76,70,1128,660,Color.TRANSPARENT,32,Color("e9ce9c"))
	button(exit_label if exit_label!="" else "收起",1046,88,127,51,close,false,19)

func index_of_person(n):
	for i in 12:
		if D.PEOPLE[i][0]==n:return i
	return 0

func line(s):
	var ch=state.choices
	if "{names}" in s:
		var reg=preload("res://river_registry.gd")
		s=s.replace("{names}",reg.summary(reg.labels(GARDEN.data(game).get("bowls",{}),ch[15] if ch.size()>15 else 1)))
	return s.replace("{name}",game.profile.name).replace("{dish}","许婆把带缺口的青碗摆上桌" if ch.size()>2 and ch[2]==0 else "你还记得那只有两道盐圈的刻度杯吗").replace("{record}","赵伯读完了自己的漏检记录" if ch.size()>4 and ch[4]==0 else "备案手令上，是我自己的印章").replace("{keepsake}","江渡在旧船票背面写了「回来也算一程」" if ch.size() and ch[0]==0 else "那根红绳，今天系在第一捆七号接穗上")

func story_page():
	if state.m in range(19,24):
		COUNCIL.letter(self)
		return
	if state.m in range(14,19):
		GARDEN.letter(self)
		return
	if state.m in [10,11,12,13]:
		TIDES.letter(self)
		return
	if state.m in [8,9]:
		FLOW.letter(self)
		return
	if state.m in [6,7]:
		BAY_LIFE.letter(self)
		return
	if state.m in [4,5]:
		FORGE.letter(self)
		return
	if state.m<4:
		WALK.show(self)
		return
	sheet()
	ending()

func relief():
	game.seeds+=2
	game.save_game()
	close()
	game.say("收到两粒种子，试着种在空地上")

func tomorrow():
	if not OS.has_feature("editor"):return
	close()
	game.command(2)
	open_page(0)

func choose(j):
	var m=int(state.m)
	if m in range(19,23) or (m==23 and not COUNCIL.desk(self)):return
	if state.sleep_until>game.day or (m==1 and (not state.wet or not game.cargo)):return
	if m==2:
		get_loaves(j)
		return
	complete(j)

func complete(j,survey=false):
	var m=int(state.m)
	if m in range(19,23) or (m==23 and (j not in [0,1] or not COUNCIL.desk(self))):return
	var prev=state.duplicate(true)
	if m==2 or m>=24 or state.sleep_until>game.day:return
	if m in [3,4,5,6,7,8,13] and not state.sites.has(D.MAIN[m][4]):return
	if m in range(14,19) and not GARDEN.reply(game,j):return
	if m in [10,11,12,13] and not TIDES.can_reply(game,j):return
	if m==8 and not FLOW.has_plate(game):return
	if m==9 and (not FLOW.rescued(game) or j!=int(state.mine.duck.choice)):return
	if m==8 and survey:state.porcelain.channel=j
	state.choices.append(j)
	state.m+=1
	if m==5:state.stamps+=5
	if m in [11,17]:state.stamps+=2
	if not game.save_game():
		game.story=prev
		if m==23 or (m==8 and survey):return
		close()
		return
	game.sounds.play("ding")
	if state.m>=24:
		COUNCIL.after(self)
		return
	var result=D.LINES[m][3+j] if j<2 else "已投递长桌公社提案。"
	if m<=1:
		wipe(true)
		if seventh():seventh().look()
		if m==0:
			WALK.panel(self,4,"渡口   /   一年的租约",line(result),"许婆留了便条，叫你先看看田里的苗。")
			if j==0:preload("res://keepsake_slip.gd").new().place(self,false)
			button("读许婆的便条",803,655,356,68,open_page.bind(0))
		else:
			WALK.panel(self,2,"下湾旧园   /   七号枝牌",line(result),"带好拓印和胡萝卜，过东桥去烤炉街。")
			preload("res://keepsake_slip.gd").new().place(self,true)
			button("标出面包房",803,655,356,68,story_mark)
		return
	if m in range(14,19):
		for t in game.bay.parts.values():t.deeds.update(t)
		GARDEN.receipt(self,m,result)
		return
	if m in [10,11,12,13]:
		TIDES.receipt(self,m,result)
		return
	if m in [8,9]:
		FLOW.receipt(self,m,result)
		return
	if m in [6,7]:
		BAY_LIFE.receipt(self,m,result)
		return
	if m in [3,4,5]:
		FORGE.receipt(self,m,result)
		return
	elif m in [11,17]:result+="\n另收到 2 枚邮票。"
	wipe()
	sheet()
	image_at(load("res://map.png"),110,103,411,571)
	label("风栖湾    /    回执   %02d"%state.m,575,146,512,55,21,RED)
	label(D.MAIN[m][2],575,214,579,68,39,TEAL)
	label(result,575,285,573,215,24)
	if state.sleep_until>game.day:
		button("标出农舍",575,568,256,75,back_home)
		button("再逛一会儿",850,568,258,75,close,false)
	else:
		button("继续读信",575,568,256,75,open_page.bind(0))
		button("收起",850,568,258,75,close,false)

func ending():
	var j=int(state.choices[22])
	var plan=D.ENDINGS[j]
	label("第十三封回信    /    "+game.profile.name+"  写于  "+game.profile.farm,110,90,923,55,21,RED)
	image_at(load("res://map.png"),111,172,436,371)
	button("标出"+COUNCIL.WEST[j],111,552,436,63,COUNCIL.mark_work.bind(self))
	label(plan[0]+"  ·  明年见",586,151,577,68,36,TEAL)
	var days=LABOR.complete(game)
	var desc="   ".join([LABOR.KIND[j][0]+str(days[0]),LABOR.KIND[j][1]+str(days[1]),LABOR.KIND[j][2]+str(days[2])])
	label(desc+"\n"+LABOR.PLEDGE[LABOR.pledge(game)]+"    ·    "+LABOR.tally(j,days),586,227,559,115,22)
	label(D.LINES[23][3+int(state.choices[23])],586,340,563,92,22)
	label("「"+plan[4]+"」",586,443,565,101,23,RED)
	label(("早班船装满了橘子。" if state.choices[7]==0 else "晚班船上飘着饭香。")+("陆笙的笛声飘过窗台。" if state.choices[21]==0 else "麦芽送来了一幅钟楼画。"),586,535,565,85,20,HINT)
	button("东岸野餐  ·  相册",111,462,436,68,game.bay.outing.route.bind(self),false)
	button("十二封来信",111,638,249,60,open_page.bind(3),false)
	button("潮印邮局",380,638,223,60,open_page.bind(2),false)
	button("每周公地轮值",622,638,241,60,weekly)
	button("继续经营农场",887,638,255,60,back_home)

func area(k):
	for r in D.AREAS:
		if r[0]==k:return r
	return D.AREAS[0]

func map_page(k):
	var atlas=preload("res://bay_atlas.gd").new()
	atlas.book=self
	atlas.chosen=k if k!="road" else "A"
	root.add_child(atlas)

func walk_region(k):
	close()
	game.bay.mark_region(k)

func open_map(k):
	wipe()
	map_page(k)

func letters():
	return 12 if state.m>=22 else int(state.m/6)*3

func read_bundle(person=-1):
	if letters()<3 or is_instance_valid(active):return
	wipe()
	game.journal.hide()
	var view=preload("res://letter_window.gd").new()
	root.add_child(view)
	view.start(self,person)

func directory(i=0):
	sheet()
	label("镇民行程   ·   已收 %d 封信"%letters(),110,87,342,55,24,TEAL)
	if letters()>=3:
		button("前三封回信",416,87,161,55,read_bundle.bind(i),true,19)
		button("街坊剪贴簿",589,87,161,55,open_notes,false,19)
	else:button("街坊剪贴簿",460,87,249,55,open_notes,true,21)
	label("%02d:%02d  ·  %s"%[int(game.clock),int(game.clock*60)%60,"雨天" if game.day%5==4 else "晴天"],768,87,245,55,22,HINT,true)
	for n in 12:
		var entry=D.PEOPLE[n]
		var name_tag=entry[0]+("  ·  信" if int(entry[2])<=letters() else "")
		button(name_tag+"\n"+game.bay.name_of(game.bay.resident_zone(n)),109+(n%3)*162,168+(n/3)*108,151,97,inspect_person.bind(n),n==i,19)
	var p=D.PEOPLE[i]
	blank(613,168,549,153,Color("f3e6ca"))
	person(i,626,179,130)
	label(p[0]+"   ·   "+p[1],774,179,374,59,21,TEAL)
	label(game.bay.resident_action(i),774,235,370,75,19,RED)
	label(game.bay.resident_plan(i),621,328,526,81,19,TEAL)
	label(p[4],621,412,530,97,20)
	var received=int(p[2])<=letters()
	label("「"+p[7]+"」" if received else "故事推进后，会有一封写给你的信。",621,512,531,86,20,RED)
	button("回到故事",110,625,214,64,open_page.bind(0),false)
	button("查看地图",339,625,244,64,open_page.bind(1),false)
	button("归灯夜航",617,625,204,64,lights.show.bind(self),false)
	button("标出位置  "+p[0],835,625,322,64,walk_resident.bind(i))

func walk_resident(i):
	close()
	game.bay.mark_resident(i)

func inspect_person(i):
	wipe()
	directory(i)

func album():
	if state.m<6:
		sheet()
		image_at(load("res://tide.png"),111,160,496,495)
		label("潮印邮局",658,218,464,71,44,TEAL)
		label("第六封回执后开放。\n收集镇上画师寄来的六张潮印卡。\n只用游戏内邮票，不影响剧情和战斗。",658,321,494,165,23)
		button("去读回信",658,545,334,68,open_page.bind(0))
		return
	active=preload("res://album.gd").new()
	active.game=game
	active.closed.connect(album_close,CONNECT_DEFERRED)
	root.add_child(active)
func album_close():
	if is_instance_valid(store_room):
		if is_instance_valid(active) and active.get("resume_store")==true:
			active=null
			close()
			_resume_counter()
			return
		_release_counter()
	var order=""
	var mine=false
	var client=""
	if is_instance_valid(active):
		if active.get("forge_order") in ["pick","blade"]:order=active.forge_order
		if active.get("job_order") is String and active.job_order in preload("res://market.gd").REPLIES:order=active.job_order
		if active.get("find_client") is String:client=active.find_client
		mine=active.get("mark_mine")==true
	game.refresh_decor()
	active=null
	close()
	if order!="" and game.bay.mark_point(entrances.list[4]):
		next_forge=order
		request_day=game.day
		if order in ["pick","blade"]:game.say("已标记杂货铺，进店使用柜台锻造"+("矿镐" if order=="pick" else "铃刃"))
		else:game.say("已标记杂货铺，进店到柜台交付委托")
	elif client!="":game.bay.mark_resident(index_of_person(client))
	elif mine:game.bay.mark_region("H")

func capture(tag):
	if not game.showcase:
		if game.qa:
			for i in 3:await get_tree().process_frame
		return
	for i in 6:await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var base=OS.get_environment("FARM_PREVIEW_DIR")
	if base!="":get_viewport().get_texture().get_image().save_png(base+"/"+tag+".png")

func test_path(show):
	if "--flock43" in OS.get_cmdline_user_args():
		await load("res://yard_checks.gd").new().run(self)
		return
	if "--row42" in OS.get_cmdline_user_args():
		await load("res://row_checks.gd").new().run(self)
		return
	if "--box41" in OS.get_cmdline_user_args():
		await load("res://clockwork_checks.gd").new().run(self)
		return
	if "--window40" in OS.get_cmdline_user_args():
		await load("res://bread_checks.gd").new().run(self)
		return
	if "--skillet38" in OS.get_cmdline_user_args():
		await load("res://skillet_checks.gd").new().run(self)
		return
	if "--print37" in OS.get_cmdline_user_args():
		await load("res://print_checks.gd").new().run(self)
		return
	if "--stoop36" in OS.get_cmdline_user_args():
		await load("res://stoop_checks.gd").new().run(self)
		return
	if "--rain35" in OS.get_cmdline_user_args():
		await load("res://rain_checks.gd").new().run(self)
		return
	if "--lunch34" in OS.get_cmdline_user_args():
		await load("res://lunch_checks.gd").new().run(self)
		return
	if "--talk33" in OS.get_cmdline_user_args():
		await load("res://street_checks.gd").new().run(self)
		return
	if "--shells32" in OS.get_cmdline_user_args():
		await load("res://tidepool_checks.gd").new().run(self)
		return
	if "--garden31" in OS.get_cmdline_user_args():
		await load("res://garden_checks.gd").new().run(self)
		return
	if "--brook30" in OS.get_cmdline_user_args():
		await load("res://brook_checks.gd").new().run(self)
		return
	if "--outing29" in OS.get_cmdline_user_args():
		await load("res://outing_checks.gd").new().run(self)
		return
	if "--commons28" in OS.get_cmdline_user_args():
		await load("res://commons_checks.gd").new().run(self)
		return
	if "--civic27" in OS.get_cmdline_user_args():
		await load("res://civic_checks.gd").new().run(self)
		return
	if "--sluice26" in OS.get_cmdline_user_args():
		await load("res://sluice_checks.gd").new().run(self)
		return
	if "--flow25" in OS.get_cmdline_user_args():
		await load("res://tide_checks.gd").new().run(self)
		return
	if "--low24" in OS.get_cmdline_user_args():
		await load("res://lowland_checks.gd").new().run(self)
		return
	if "--embers23" in OS.get_cmdline_user_args():
		await load("res://furnace_checks.gd").new().run(self)
		return
	if "--trail22" in OS.get_cmdline_user_args():
		await load("res://trail_checks.gd").new().run(self)
		return
	if "--walk22" in OS.get_cmdline_user_args():
		await load("res://walk_checks.gd").new().run(self)
		return
	if "--town21" in OS.get_cmdline_user_args():
		await load("res://settle_checks.gd").new().run(self)
		return
	if "--kitchen20" in OS.get_cmdline_user_args():
		await load("res://hearth_checks.gd").new().run(self)
		return
	if "--egret19" in OS.get_cmdline_user_args():
		await load("res://heron_checks.gd").new().run(self)
		return
	if "--bank19" in OS.get_cmdline_user_args():
		await load("res://bank_checks.gd").new().run(self)
		return
	if "--coast18" in OS.get_cmdline_user_args():
		await load("res://coast_qa.gd").new().run(self)
		return
	if "--shore18" in OS.get_cmdline_user_args():
		await load("res://shore_checks.gd").new().run(self)
		return
	if "--teatest" in OS.get_cmdline_user_args():
		await load("res://tea_checks.gd").new().run(self)
		return
	if "--repeat16" in OS.get_cmdline_user_args():
		await check_cycle16()
		return
	if "--nighttest" in OS.get_cmdline_user_args():
		await lights.check(self)
		return
	if "--fishtest" in OS.get_cmdline_user_args():
		await check_fishing()
		return
	if "--tidetest" in OS.get_cmdline_user_args():
		await check_tide()
		return
	if "--hometest" in OS.get_cmdline_user_args():
		await check_homes()
		return
	if "--baytest" in OS.get_cmdline_user_args():
		await check_bay()
		return
	if "--sticktest" in OS.get_cmdline_user_args():
		await check_controls()
		return
	if "--fieldtest" in OS.get_cmdline_user_args():
		await check_fieldwork(show)
		return
	if not OS.has_feature("editor"):return
	game.sounds.enabled=false
	open_page(0)
	await capture("letter")
	choose(0)
	close()
	game.act(Vector3(-3,0,0))
	game.act(Vector3(-2,0,0))
	assert(game.cargo==1 and state.wet)
	open_page(0)
	choose(0)
	walk_resident(3)
	walk_to_next_room()
	assert(game.bay.resident_near(3))
	choose(1)
	walk_to_next_room()
	assert(parcel_person()==11 and game.bay.resident_near(11))
	offer_loaf(11)
	open_page(0)
	assert(game.cargo==0 and game.stock("bread")==2 and state.sleep_until==game.day+1)
	tomorrow()
	assert(is_instance_valid(gift))
	for i in range(3,22):
		if i in [3,4,5,6,7,8,13]:
			travel_to(D.MAIN[i][4])
			walk_to_next_room()
			await get_tree().process_frame
			assert(game.locked and is_instance_valid(visit) and game.bay.active==here and game.bay.at_site(here))
			if i==4:await capture("street")
			assert(page==14)
			if here=="C":
				for tick in 180:
					active._process(.055)
					if active.can_record():break
				active.record()
				active.depart()
			elif here=="G":
				await load("res://tide_checks.gd").new().plate(self)
			elif here in ["D","F"]:
				await load("res://lowland_checks.gd").new().perform(self)
			elif here in ["B","E"]:
				await load("res://furnace_checks.gd").new().perform(self)
			elif here=="I":await load("res://sluice_checks.gd").new().work(self,13)
			assert(state.sites[here]==game.day)
			if i==4:
				close()
				walk_resident(0)
				walk_to_next_room()
				assert(game.locked and game.bay.resident_near(0))
				respond(0,1)
				assert(state.friends["叶舟"].done==1)
				await capture("friends")
			close()
		open_page(0)
		if i==4:await capture("receipt")
		if i in [19,20,21]:
			await load("res://commons_checks.gd").new().play_story(self,i,1 if i>19 else 0)
		if i in [10,11,12]:
			story_mark()
			walk_to_next_room()
			await load("res://sluice_checks.gd").new().work(self,i)
			if i==12:await capture("clues")
		if i in range(14,19):
			story_mark()
			walk_to_next_room()
			await load("res://civic_checks.gd").new().work(self,i)
		if i==9:
			choose(0)
			assert(state.m==9)
			story_mark()
			walk_to_next_room()
			await load("res://tide_checks.gd").new().rescue(self,1)
			await capture("battle")
			active._close()
			for tick in 3:await get_tree().process_frame
			open_page(0)
		if i<19:choose(1 if i in [4,9] else 0)
		assert(state.m==i+1)
		if i==5:
			assert(state.stamps==8 and letters()==3)
			if show:
				open_page(2)
				await capture("album")
				active._send(5)
				active.result_time=2.
				await capture("draw")
				active._accept()
				album_close()
				mount_page(4)
				await capture("shop")
				album_close()
				mount_page(6)
				await capture("cave")
				album_close()
		if i==16:await capture("fall")
		await get_tree().process_frame
	assert(letters()==12)
	open_page(1)
	await capture("map")
	open_page(3)
	await capture("people")
	var prior=state.duplicate(true)
	for i in 3:
		for j in 2:
			game.story=prior.duplicate(true)
			await load("res://commons_checks.gd").new().ending(self,i,j)

			assert(state.m==24 and state.choices[22]==i and state.choices[23]==j)
			game.restore()
			assert(game.story.m==24 and game.story.stamps==(13 if show else 18))
			if i==1 and j==1:
				open_page(0)
				await capture("finish")
			await get_tree().process_frame
	print("BAY_TEST_OK: 24 scenes; 6 endings; save/load; inventory; residents")
	close()
	var original=game.gold
	var stones=game.stock("stone")
	mount_page(6)
	assert(active._checkout({"stone":9,"copper":2,"crystal":1,"slime":1},{"best":3}))
	album_close()
	mount_page(5)
	active.selected="stone"
	active.qty=3
	active._commit()
	assert(game.gold==original+6 and game.stock("stone")==stones+6)
	active._switch(2)
	active.selected="stone"
	active.qty=2
	active._commit()
	assert(game.stock("stone")==stones+8)
	active._switch(4)
	active.selected="bench"
	active._commit()
	assert(game.stock("bench")==1 and game.stock("stone")==stones+2)
	await capture("smith")
	var balance=game.gold
	album_close()
	game.restore()
	assert(game.stock("bench")==1 and game.gold==balance and state.mine.best==3 and game.decorations.get_child_count()>0)
	for p in [7,9,10,11,12,13,15,16]:
		open_page(p)
		await capture("page"+str(p))
		if is_instance_valid(active):album_close()
		else:close()
	var gifts=state.stamps
	var count=game.seeds
	donate()
	donate()
	assert(state.stamps==gifts+2 and game.seeds==count-1)
	close()
	for k in game.CROP:
		var v=Vector3(3,0,4)
		game.field[game.tile(v)]=[-1,false]
		game.change_item(k,1)
		state.seed=k
		game.act(v)
		var spec=game.CROP[k]
		count=game.stock(spec[1])
		for n in spec[3]:
			for t in (spec[2] if n==0 else 2):
				game.act(v)
				game.command(2)
			game.act(v)
		assert(game.stock(spec[1])==count+spec[3])
		game.restore()
		assert(game.stock(spec[1])==count+spec[3])
	for t in 2:
		for k in SITES:
			game.bay.teleport(k)
			for i in 12:
				if ROUTES[i]!=k:continue
				if i==0 and t==0:continue
				walk_resident(i)
				walk_to_next_room()
				assert(game.locked and game.bay.resident_near(i))
				respond(i,2)
				respond(i,ERRANDS[i][t][3])
				assert(state.friends[D.PEOPLE[i][0]].done==t+1)
				close()
			close()
			await get_tree().process_frame
		game.command(2)
	game.restore()
	assert(state.friends.size()==12)
	for j in 3:
		state.choices[22]=j
		state["public_week"]=-1
		game.change_item(WEEKLY[j][int((game.day-1)/7)%2][2],1)
		var original_stamps=state.stamps
		COUNCIL.refresh(game)
		COUNCIL.mark_work(self)
		walk_to_next_room()
		assert(COUNCIL.work_near(game))
		work_day()
		work_day()
		assert(state.stamps==original_stamps+1)
		close()
	print("TOWN_OK: cave, buyback, bench, shared inventory, 4 crops, 24 errands, festival, persistence")
	get_tree().quit()

const Goods=preload("res://goods.gd")
const ROUTES=["B","B","D","B","F","C","C","G","I","E","E","I"]
func back_home():
	close()
	game.bay.mark_point(entrances.list[0])

func travel_to(k):
	close()
	if k in SITES or k=="H":game.bay.mark_site(k)
	else:game.bay.mark_region(k)

func on_depart(dest):
	if dest=="nightboat" and not is_instance_valid(root):
		lights.show(self,true)
		return
	if not is_instance_valid(visit) or is_instance_valid(root):return
	var dests={"map":1,"shop":4,"cave":6,"fish":11,"craft":13,"story":0,"site":14,"coop":12}
	if dest=="home":back_home()
	elif dest.begins_with("resident:"):
		meet(index_of_person(dest.substr(9)))
	elif dests.has(dest):open_page(dests[dest])

func morning():
	if game.day%14==1:game.say("换季了！点「日常」参加当季庆典")
	elif game.day%5==4:game.say("夜里下过雨，昨天的幼苗已经浇过水了")

func season():
	return int((game.day-1)/14)%4

func date_str():
	return "第 %d 年   %s  •  %d 日     %s"%[1+(game.day-1)/56,days[season()],1+(game.day-1)%14,"雨后" if game.day%5==4 else "晴"]

func title_screen():
	if not game.save_game():
		back_home()
		return
	back_home()
	get_tree().reload_current_scene.call_deferred()

func logbook():
	sheet()
	label("手账     /     %s   ·   %s   /   存档 %d"%[game.profile.farm,game.profile.name,game.profile.get("slot",1)],110,89,591,52,22,TEAL)
	button("街坊剪贴簿",730,87,252,56,open_notes,true,21)
	blank(107,168,485,392,Color("f4e3c0"))
	label(date_str(),139,187,421,60,28,TEAL)
	label("第十三封回信      %02d / 24"%state.m,139,255,412,53,22,RED)
	var target="已完结，欢迎常回镇上看看。" if state.m>=24 else ("下一封    "+D.MAIN[state.m][2]+"  ·  "+area(story_zone())[1])
	if state.m>=24:button(game.bay.outing.prompt(game),133,307,431,68,game.bay.outing.route.bind(self),true,21)
	else:label(target,139,316,425,60,22)
	var owned=0
	for copies in state.deck.get("counts",[]):
		if copies>0:owned+=1
	var total=0
	for n in state.friends.values():total+=int(n.get("done",0))
	label("镇民心愿   %d / 24       潮印   %d / 6\n洞窟通过   %d / 9 层     邮票   %d"%( [total,owned,state.mine.get("best",0),state.stamps] ),139,388,420,102,21,TEAL)
	BAY_LIFE.journal(self)
	label("今日手账",637,177,194,55,31,TEAL)
	button("串门手记",831,171,166,62,entrances.page.bind(self),true,19)
	button("试衣镜",1008,171,139,62,open_page.bind(17),false,19)
	var advice=port_log.today(self)
	label(advice[0],639,251,492,75,21,TEAL)
	button(advice[1],637,341,240,65,advice[2],true,20)
	button("水族箱    %d / 9"%port_log.species(game),893,341,258,65,open_aquarium,false,20)
	button("今日渔讯    ·    "+port_log.demand(game),637,419,514,65,port_log.show_log.bind(self),false,20)
	var letters_ready=game.tea.mail(game).size()
	var tea_label="茶后信 × %d"%letters_ready if letters_ready>0 else ("陶杯与约定" if game.tea.status(game) in ["finished","declined"] else "来客  ·  "+D.PEOPLE[game.tea.guest(game)][0])
	button("门前的风铃     /     "+tea_label,637,497,514,64,tea_page,true,20)
	for i in 5:
		button(["背包","镇民册","读回信","操作与设置","存档换人"][i],109+i*215,604,202,76,[open_page.bind(15),open_page.bind(3),open_page.bind(0),settings,title_screen][i],i<3)

func settings():
	wipe()
	sheet()
	label("手账    /    操作与设置",112,90,665,51,24,TEAL)
	blank(106,161,1069,208,Color("f2e4c5"),27)
	var controls=state.get("controls","auto")
	label("移动方式",137,176,260,55,30,TEAL)
	label("当前使用左侧摇杆，右手可耕作或互动，也能点按走路。" if game.uses_stick() else "轻点地面走路，点田格耕作。电脑始终可以用键盘移动。",329,180,825,48,20,INK)
	for i in 3:
		var value=["auto","stick","tap"][i]
		var chosen=controls==value
		button(["跟随设备","左侧摇杆","点按移动"][i]+("   ·   当前" if chosen else ""),137+i*341,244,319,68,control_mode.bind(value),chosen)
	label("跟随设备时，手机和平板默认显示摇杆。选择会保存在这个角色的存档里。",138,318,990,39,17,HINT)
	label("画面",136,382,182,54,28,TEAL)
	label("省电模式降低三维分辨率，帧率上限为 30。",330,384,735,50,20)
	var mode=int(state.get("render",0))
	for i in 3:
		button(["自动","省电","清晰"][i]+("   ·   当前" if mode==i else ""),137+i*341,451,319,65,render_mode.bind(i),mode==i)
	label("声音",136,533,178,55,28,TEAL)
	label("浮动模式下，左下方按住滑动即可走路。",331,532,487,55,19,HINT)
	button("摇杆位置  ·  "+("浮动" if state.get("floating_stick",false) else "固定"),819,531,319,55,toggle_float,state.get("floating_stick",false),20)
	button("声音已关  ·  开启" if game.sounds.muted else "声音已开  ·  关闭",137,602,319,69,toggle_audio)
	button("配乐   ·   "+("开" if game.sounds.music else "关"),478,602,319,69,toggle_music,false)
	button("返回手账",819,602,319,69,open_page.bind(7),false)

func control_mode(value):
	var previous=state.get("controls","auto")
	state["controls"]=value
	if not game.save_game():state["controls"]=previous
	settings()

func toggle_music():
	game.sounds.music=not game.sounds.music
	state["music"]=game.sounds.music
	game.save_game()
	settings()

func toggle_audio():
	game.sounds.muted=not game.sounds.muted
	state["mute"]=game.sounds.muted
	game.save_game()
	settings()

func toggle_float():
	var previous=state.get("floating_stick",false)
	state.floating_stick=not previous
	if not game.save_game():state.floating_stick=previous
	game.stick.reset()
	game.stick.floating=state.floating_stick
	settings()

func apply_options():
	game.stick.reset()
	game.stick.floating=state.get("floating_stick",false)
	var mode=int(state.get("render",0))
	Engine.max_fps=[40 if game.compact else 60,30,60][mode]
	get_viewport().scaling_3d_scale=[.82 if game.compact else 1.,.68,1.][mode]
	game.sun.shadow_enabled=mode!=1
	game.sounds.muted=state.get("mute",false)
	game.sounds.music=state.get("music",true)
func render_mode(n):
	state["render"]=n
	apply_options()
	game.save_game()
	settings()

func item_name(id):
	for entry in Goods.LIST:
		if id==entry[0]:return entry[1]
	return id
func seeds():
	sheet()
	label("种子袋     /     选好后点空田播种",112,90,817,58,24,TEAL)
	for i in 4:
		var key=game.CROP.keys()[i]
		var spec=game.CROP[key]
		var x=109+i*268
		blank(x,190,252,349,[Color("f8dfb8"),Color("f8d5bb"),Color("f4d3cd"),Color("f5e5a9")][i])
		label(spec[0],x,214,252,65,31,INK,true)
		label("剩余  %d  粒"%game.stock(key),x,284,252,55,23,TEAL,true)
		label("浇水 %d 天   ·   %d 摘"%[spec[2],spec[3]],x,343,252,55,19,HINT,true)
		button("已选中" if key==state.seed else "选择播种",x+24,428,204,75,pick_seed.bind(key),key==state.seed)
	label("多次采收的作物，首摘后再浇两天水就能收下一茬。",113,586,710,64,21,HINT)
	button("去买种子",868,585,286,74,open_page.bind(4))
func pick_seed(k):
	state.seed=k
	game.save_game()
	close()
	game.say("已选 "+item_name(k)+"  × "+str(game.stock(k)))

func routines():
	sheet()
	label(date_str(),110,90,248,52,19,TEAL)
	button("小灶",390,88,110,51,open_page.bind(20),true,20)
	button("来客",514,88,108,51,tea_page,false,19)
	var items=[
		[11,"岸边垂钓","点水选岸，看鱼影下竿"],[12,"鸡舍","领养、喂食与收蛋"],[13,"灶台与陶窑","把食材与陶土做成好物"],
		[4,"晚风集市","采购、回购、接单与锻造"],[6,"回声矿洞","九层探险与守卫挑战"],[16,"四季节会","参加当季的集体活动"],
		[9,"种子袋","换一种作物播种"],[1,"环湾散步","探访七处聚落与地标"],[8,"客厅电视","回到家，点电视玩三款游戏"]]
	button("归灯夜航",635,88,170,51,lights.show.bind(self),true,19)
	button("渔讯与水族箱",820,88,212,51,port_log.show_log.bind(self),false,18)
	for i in items.size():
		var x=110+(i%3)*358
		var y=173+(i/3)*174
		var r=items[i]
		blank(x,y,339,155,Color("f6e7c9"))
		button(r[1],x+12,y+12,315,78,open_page.bind(r[0]),true,25)
		label(r[2],x+4,y+91,331,58,18,HINT,true)
func _shore_pin():
	close()
	game.bay.shells.pin(game.bay)

func trail():
	sheet()
	label("随身背包     /     金币 %d     邮票 %d"%( [game.gold,state.stamps] ),109,87,570,62,24,TEAL)
	if parcel_person()>=0:button("纸包  ·  给"+D.PEOPLE[parcel_person()][0],711,88,288,54,story_mark,true,20)
	elif game.Orders.ready(game) and game.bay.residents.housed!=game.Orders.buyer(game):
		var buyer=game.Orders.buyer(game)
		button("菜篮  ·  找"+D.PEOPLE[buyer][0],711,88,288,54,walk_resident.bind(buyer),true,20)
	elif game.bay.shells.available(game):button(game.bay.shells.caption(game)+"  ·  指路",711,88,288,54,_shore_pin,true,20)
	for i in Goods.LIST.size():
		var entry=Goods.LIST[i]
		var v=game.stock(entry[0])
		var x=107+(i/8)*270
		var y=171+(i%8)*55
		blank(x,y,254,46,Color("e4ebcf" if v else "f6eacf"),13)
		label(entry[1]+"   × "+str(v),x+15,y,239,46,20,TEAL if v else HINT)
	button("卖给集市" if market_here() else "标出杂货铺",919,615,233,68,open_page.bind(5))
	button("去制作",673,615,228,68,open_page.bind(13),false)
	button("返回手账",111,615,225,68,open_page.bind(7),false)

# Each resident offers a pair of connected errands, one per in-game day.
const ERRANDS=[
[["包裹写着「蓝窗帘」。门环下是白窗，狗窝旁是黄窗。该投到哪？","门环下","巷尾第三户",1,"你看，窗帘真的能做门牌。"],["夜里船会挪窝，给船屋送信得认什么？","船舷的涂色","岸上木桩",0,"蓝漆边描一条白线。以后我也认得她了。"]],
[["三张凳子高 12、9、12 寸。哪一张是给孩子垫脚的？","中间那张","最后一张",0,"他站上去才够得着面团。"],["码头装扶手，推小车的人想腾出一只手。","加高门槛","沿坡装低扶手",1,"这块旧门板还能陪船走好多年。"]],
[["三个人分甜、酸、苦。两人已选甜、酸，许婆留了哪一片？","甜皮","苦皮",1,"回甘得等一会儿，就像回信。"],["圆叶树挂着尖叶牌，尖叶树挂着圆叶牌。","交换枝牌","只改第一张",0,"这两枝都送去公圃，谁也别藏。"]],
[["三副盘子只剩焦黑的边，下一炉怎么办？","提前出炉","再添柴",0,"今天连面包边也有人抢啦。"],["六把椅子有五个师傅，谁最懂新摘的橘皮？","收银员","果园采摘工",1,"他把橘油直接揉进面团了。"]],
[["左舷已有 4 斤货。右舷的 1 斤空桶该配多少药材？","4 斤","3 斤",1,"船平了，药瓶也不会碰碎。"],["客船周一、三、五，货船周二、四、六。留哪天休息？","周日","周三",0,"请帮我把这一天也印在票背上。"]],
[["鸡窝温暖，水碗半空，一串脚印通到草垛。去哪里找蛋？","水井","草垛",1,"藏了六个！它比我还会存粮。"],["两只幼鸭，一只怕冷。今晚怎么安置？","留可进出的暖窝","整晚放在水里",0,"我终于能放心休一天假了。"]],
[["岸边有三窝鸟蛋。怎样给后来人指路？","沿外围插路标","把窝搬到一起",0,"明天小鸟也会记得这条路。"],["树荫 22 度，水面 28 度。想让鱼乘凉，把浮岛放在哪？","树荫下","日晒的水面",1,"你瞧，已经游过来了。"]],
[["给手小的客人挑一只容易捧住的碗。","宽口大汤碗","小口双耳碗",1,"两只小手一边一只耳朵。"],["做碗的人不愿公开姓名，展签该怎么办？","先问能否用纹样","直接刻上名字",0,"碗底那圈空白，也是他的决定。"]],
[["三张退单分别盖着七日、五日、六日的章。最早是哪张？","第二张","第三张",0,"原来第一张退单比暴雨还早一天。"],["晚班的人也想知道钱花在哪儿。","只让白班签字","会后张贴明细",1,"这回把账本挂在街角，不锁了。"]],
[["纸鸢的尾巴连续三次飘向海面。风从哪边来？","海面","陆地",1,"我会在背面画一条长尾巴。"],["雾里很难分出灯的颜色，怎么区分两道航路？","一圆一三角","同形换颜色",0,"闭着一只眼我也能认出来。"]],
[["竹叶按低、中、高依次抖动，第三根管子是哪一音？","高音","低音",0,"最后半拍是风吹出来的。"],["三个人都不敢独奏，怎样演完这首歌？","让新人独奏","各敲一拍轮流接",1,"我也可以坐下来听听了。"]],
[["图上西边那条废径有一串新脚印，去哪里复测？","旧西径","东侧大门",0,"那是送早饭的人天天走的路。"],["两把水尺只差一厘米。怎么让住在堤下的人也能核实？","收起一把","同处标零再公示",1,"这一厘米，关系着谁家先开闸。"]]]
const PRESENTS=["shell","wood","orange","egg","bread","herb","fiber","clay","tomato","berry","copper","stone"]
func meet(i,msg=""):
	if game.bay.resident_near(i):
		if state.m==2 and i==3 and parcel_person()<0 and game.cargo>0 and msg=="":
			open_page(0)
		else:chat_local(i,msg)
		return
	wipe()
	sheet()
	var p=D.PEOPLE[i]
	var key=p[0]
	var rec=state.friends.get(key,{"done":0,"love":0})
	var j=int(rec.done)
	var place=game.bay.resident_zone(i)
	label("镇民心愿    /    "+game.bay.name_of(place)+"    ·    交情 %d / 10"%rec.love,110,87,855,61,23,TEAL)
	person(i,125,190,320)
	label(key,118,523,335,55,34,INK,true)
	label(p[1],106,581,362,60,21,HINT,true)
	label(p[5+j].split(" · ")[0] if j<2 else "回信的朋友",500,179,653,60,33,TEAL)
	if not game.bay.resident_near(i):
		label(key+"正在"+game.bay.name_of(place)+"附近。\n"+game.bay.resident_plan(i),502,248,634,163,22)
		button("标出位置  "+key,504,429,330,75,walk_resident.bind(i))
		button("翻阅来信",507,604,253,65,inspect_person.bind(i),false)
		return

func respond(i,k):
	if not game.bay.resident_near(i):
		meet(i)
		return
	if not is_instance_valid(street_chat) or not street_chat.has_method("do_wish") or street_chat.i!=i:chat_local(i)
	if k==2:street_chat.show_topic()
	elif k==3:street_chat.review_gift()
	else:street_chat.do_wish(k)

const SITES={
"B":["公共烤炉","帮何满掌火，看看炉边的长凳。","","","","","bread"],
"C":["白鹭栖地","记录白鹭的清晨，按它们从醒来到吃饱的次序画下来。","叼鱼","睁眼","下水","120","herb"],
"D":["老橘树","取三瓶水，查清白印的来处。","","","","","orange"],
"E":["钟亭","听旧谱，跟着钟绳的起落试钟。","","","","","fiber"],
"F":["浮灯船","补好船网，在旧票上找一找船记。","","","","","shell"],
"G":["青瓷窑","沿着青花修好旧盘，核对窑墙的蓝线。","","","","","clay"],
"I":["双潮闸","对齐两只绞盘的白线，卸下水压再捞起漂木。","","","","","copper"]}
func activities():
	if here=="I":
		TIDES.site(self)
		return
	if here=="G":
		FLOW.site(self)
		return
	if here in ["D","F"]:
		BAY_LIFE.site(self)
		return
	if here in ["B","E"]:
		FORGE.site(self)
		return
	if here=="C" and int(state.sites.get("C",0))<game.day:
		active=preload("res://reed_watch.gd").new()
		root.add_child(active)
		active.enter(self)
		return
	site_round()
func site_round():
	var r=SITES[here]
	wipe()
	sheet()
	label("风栖湾地标     /     "+area(here)[1],112,90,747,55,24,TEAL)
	var shot=preload("res://heron_album.gd").image_of(state.get("reed_watch",{})) if here=="C" else null
	if shot:
		blank(105,208,405,359,Color("efe2c5"))
		var view=image_at(shot,115,222,385,265)
		view.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		label("第 %d 天  ·  "%state.reed_watch.day+state.reed_watch.source,116,493,383,60,23,TEAL,true)
	else:image_at(load("res://map.png"),107,175,388,507)
	label(r[0],539,169,579,69,39,TEAL)
	label("观察记录收好了。明早再来看看，水线还会不会挪动。",539,250,568,119,23)
	label("今日已完成",540,378,566,63,22,RED)
	if here=="C":
		var album=preload("res://heron_album.gd")
		button("旧沟三瞬    %d / 3"%album.series(state).size(),540,466,301,66,album.contact_sheet.bind(self),false,22)
	button("拆开主线回信",540,599,275,72,open_page.bind(0))
	button("区域地图",841,599,264,72,open_page.bind(1),false)
const FESTS=[
	["春风交换会","给新住户准备一小袋种子，许婆的摊位会送来回礼。","seed","bsd",3],
	["夏夜放灯","江渡缺做灯芯的草。去钟亭帮一次忙，或者问问晚风集市。","fiber","bread",3],
	["橘园餐桌","把旧园的果实放进铜锅，和镇民分享这一年最香的一餐。","orange","jam",1],
	["暖炉守岁","用一块热面包换一碗暖汤，陪夜班的人等第一班船。","bread","soup",2]]
func fest():
	sheet()
	var r=FESTS[season()]
	var done=state.season_gifts.has(str((game.day-1)/14))
	label("节会     /     "+date_str(),111,86,803,63,23,TEAL)
	image_at(load("res://bay.png"),111,175,492,497)
	label(r[0],648,192,509,71,37,TEAL)
	label(r[1],650,280,483,145,23)
	label("回礼    "+item_name(r[3])+" × "+str(r[4])+"    邮票 × 2",649,443,491,58,23,RED)
	if done:label("你已经参加过这季的活动了，下季再会。",648,538,467,105,21)
	elif game.sellable(r[2])>0:button("捐出 "+item_name(r[2])+" × 1",652,545,430,76,donate)
	else:button("缺 "+item_name(r[2])+"  ·  去集市",652,545,430,76,open_page.bind(4))
	button("归灯夜航   ·   每晚开放",652,638,430,56,lights.show.bind(self),false)

func donate():
	var r=FESTS[season()]
	var k=str((game.day-1)/14)
	if state.season_gifts.has(k) or game.sellable(r[2])<1:return
	var old=game.market_snapshot()
	game.change_item(r[2],-1)
	game.change_item(r[3],r[4])
	state.stamps+=2
	state.season_gifts[k]=true
	if not game.save_game():game.market_restore(old)
	else:game.sounds.play("ding")
	open_page(16)

const WEEKLY=[
	[["接枝留种","给苗圃留一枚橘子，邻居会捎来金瓜种。","orange","psd",2],["给鸟留果","把一份草莓放进树下的浅盘，换下一季的果种。","berry","bsd",3]],
	[["请白鹭回家","送一尾鲜鱼到水边，护林员会留下两份蓝晶。","fish","crystal",2],["清理潮池","把收来的贝壳拼成浮岛路标，船工会带回潮珠。","shell","pearl",1]],
	[["第六副碗筷","带热面包招待新邻居，回家时别忘了拿橘子酱。","bread","jam",1],["夜班的饭桌","码头需要一份鱼汤，厨房为你留了六个鸡蛋。","soup","egg",6]]]
func weekly(failed=false,move=-1):
	if state.m!=24:return
	wipe()
	sheet()
	var j=int(state.choices[22])
	var week=int((game.day-1)/7)
	var row=WEEKLY[j][week%2]
	var done=int(state.get("public_week",-1))>=week
	var near=COUNCIL.work_near(game)
	if done:move=LABOR.current_move(game)
	elif not near:move=-1
	var base=LABOR.complete(game)
	var a=LABOR.shift(base,move)
	if a.is_empty():a=base;move=-1
	var gifts=LABOR.shares(j,a,LABOR.pledge(game))
	label("公地轮值    /    "+LABOR.NAMES[j]+"    /    第 %d 周"%(week+1),112,90,870,54,23,TEAL)
	var model=load("res://council_model.gd").new()
	model.position=Vector2(111,159)
	model.scale=Vector2(.67,.67)
	model.set_plan(j,a,done)
	root.add_child(model)
	blank(111,474,489,216,Color("204f46"),24)
	label(LABOR.PLEDGE[LABOR.pledge(game)]+"    /    "+LABOR.tally(j,a),130,483,455,47,24,Color("fff0d5"),true)
	var jobs=[]
	for k in 3:jobs.append(LABOR.KIND[j][k]+" "+str(a[k]))
	label("    ".join(jobs),126,530,461,42,21,Color("fee29b"),true)
	label(LABOR.shortfall(j,a),118,571,475,48,20,Color("fff0d5"),true)
	label(LABOR.feedback(j,base,a),122,619,467,61,20,Color("c2e8ce"),true)
	label(row[0]+("    ·    已签收" if done else ""),644,144,511,57,32,TEAL)
	label(row[1],646,202,501,74,22)
	blank(639,283,522,176,Color("f2e4c4"),21)
	var lines=[("已交" if done else "交付")+"    "+item_name(row[2])+" × 1","回礼    "+item_name(row[3])+" × %d    邮票 × 1"%row[4]]
	var extras=[]
	for item in gifts:extras.append(item_name(item)+" × "+str(gifts[item]))
	lines.append("分成    "+("    ".join(extras) if extras else "这次没有余量"))
	for k in 3:label(lines[k],665,292+52*k,486,54,22,RED if k==0 else TEAL)
	var shift_text="本周照原案" if move<0 else "调 5 天    "+LABOR.transfer(j,move)
	if done:
		label(shift_text,644,469,510,61,22,RED,true)
		var next=WEEKLY[j][1-week%2]
		label("下周  "+next[0]+"    /    留一份"+item_name(next[2]),641,537,520,63,22,TEAL,true)
		if move>=0:
			button("去找"+D.PEOPLE[LABOR.CREW[j]][0],648,619,242,65,walk_resident.bind(LABOR.CREW[j]),false)
			button("收好回执",905,619,244,65,close)
		else:button("收好回执",648,620,501,62,close)
	elif not near:
		label("到公地可临时调 5 个工日，原案照旧。",640,480,522,65,22,HINT,true)
		button("标出"+COUNCIL.WEST[j],648,576,501,79,COUNCIL.mark_work.bind(self))
	else:
		label(shift_text,635,470,321,70,20,TEAL,true)
		button("试调工日" if move<0 else "重新试调",955,475,200,61,_rota.bind(move),false,22)
		var count=game.sellable(row[2])
		var status="交付后排班生效，下周恢复原案。"
		if failed:status="没能保存，物品还在。可以重试。"
		elif count<1:status="还缺一份"+item_name(row[2])+"，离开后试排会重置。"
		label(status,640,544,525,53,20,RED if failed else HINT,true)
		if count>0:button(("重试    " if failed else "")+"交出 "+item_name(row[2])+" × 1",648,610,501,72,work_day.bind(move,week,j))
		else:button("打开日常",648,610,501,72,open_page.bind(10))

func _rota(move=-1):
	if not COUNCIL.work_near(game) or int(state.get("public_week",-1))>=int((game.day-1)/7):return
	var j=int(state.choices[22])
	var base=LABOR.complete(game)
	wipe()
	sheet()
	label("试调工日    /    "+LABOR.NAMES[j],112,89,800,58,28,TEAL)
	var model=load("res://council_model.gd").new()
	model.position=Vector2(111,161)
	model.scale=Vector2(.67,.67)
	root.add_child(model)
	blank(111,479,489,205,TEAL,23)
	var title=label("",121,490,469,47,24,PAPER,true)
	var gap=label("",120,538,471,51,21,Color("ffdc95"),true)
	var voice=label("",120,590,471,79,21,PAPER,true)
	label("从一处借 5 天，补到另一处。",638,152,516,54,26,TEAL)
	var jobs=label("",638,208,525,48,21,INK)
	var options=[]
	for m in LABOR.MOVES.size():
		var ok=not LABOR.shift(base,m).is_empty()
		var opt=button(LABOR.transfer(j,m) if ok else LABOR.KIND[j][LABOR.MOVES[m][0]]+" 无人可调",638+(m%2)*266,267+int(m/2)*82,252,70,func():pass,false,20)
		opt.disabled=not ok
		if not ok:opt.modulate.a=.5
		options.append(opt)
	var forecast=label("",636,516,535,60,22,RED)
	var reset=button("恢复原案",638,598,177,76,func():pass,false)
	var selection=[move]
	var apply=button("带回轮值单",831,598,325,76,func():weekly(false,selection[0]))
	var show_move=func(m):
		var a=LABOR.shift(base,m)
		if a.is_empty():return
		selection[0]=m
		model.set_plan(j,a,true)
		title.text=LABOR.tally(j,a)+"   /   原案 %d"%LABOR.output(base)
		gap.text=LABOR.shortfall(j,a)
		voice.text=LABOR.feedback(j,base,a)
		forecast.text=LABOR.forecast(j,a,LABOR.pledge(game))
		var summary=[]
		for k in 3:summary.append(LABOR.KIND[j][k]+" "+str(a[k]))
		jobs.text="    ".join(summary)
		for k in options.size():
			options[k].text=("选 " if k==m else "")+LABOR.transfer(j,k) if not options[k].disabled else options[k].text
			options[k].modulate=Color("ffca76") if k==m else Color.WHITE if not options[k].disabled else Color("ffffff80")
		apply.text="照原案轮值" if m<0 else "带回轮值单"
	for k in options.size():options[k].pressed.connect(show_move.bind(k))
	reset.pressed.connect(show_move.bind(-1))
	show_move.call(move)

func work_day(move=-1,expected_week=-1,plan=-1):
	if not COUNCIL.work_near(game):return
	var w=int((game.day-1)/7)
	var j=int(state.choices[22])
	if expected_week!=-1 and (expected_week!=w or plan!=j):return
	var a=LABOR.shift(LABOR.complete(game),move)
	if not LABOR.valid(a):return
	var r=WEEKLY[j][w%2]
	if game.sellable(r[2])<1 or int(state.get("public_week",-1))>=w:return
	var old=game.market_snapshot()
	game.change_item(r[2],-1)
	game.change_item(r[3],r[4])
	var extra=LABOR.shares(j,a,LABOR.pledge(game))
	for item in extra:game.change_item(item,extra[item])
	state.stamps+=1
	state["public_week"]=w
	var ledger=LABOR.book(game)
	ledger.rota={"week":w,"plan":j,"move":move}
	state.commons=ledger
	if not game.save_game():
		game.market_restore(old)
		weekly(true,move)
		return
	game.sounds.play("ding")
	game.say("轮值已签收   ·   "+LABOR.tally(j,a))
	COUNCIL.refresh(game)
	weekly()

func check_fieldwork(show):
	if not OS.has_feature("editor"):return
	game.sounds.enabled=false
	game.save_path="user://qa_field_hands.json"
	open_page(0)
	choose(0)
	close()
	await capture("guide")
	assert(game.guide!=null)
	assert(game.journal.hit(Vector2(70,260))==16)
	assert(game.journal.hit(Vector2(70,361))==15)
	assert(game.journal.hit(Vector2(1084,98))==13)
	game.trigger(16)
	await capture("chores")
	assert(active.chores[0].size()==6)
	var n=active.chores[1].size()
	assert(n==5)
	field_result(2)
	assert(game.tour)
	await capture("queued")
	for i in 780:
		if not game.tour:break
		game._process(.03333)
	assert(not game.tour and game.cargo==6 and state.wet)
	assert(game.todo()[0].is_empty() and game.todo()[1].is_empty())
	game.restore()
	assert(int(state.today_pick)==6 and game.cargo==6)
	game.trigger(2)
	await capture("close_day")
	assert(active.sleep_mode)
	field_result(9)
	assert(game.day==1 and game.bay.guiding())
	game.bay.unmark()
	game.command(2)
	assert(game.day==2 and game.todo()[0].size()==5)
	game.begin_tour(1)
	game.trigger(16)
	assert(not game.tour and game.task==null)
	if show:
		for day in [4,31,48]:
			game.day=day
			game.season_palette()
			game.msg_time=0
			for i in 14:await get_tree().process_frame
			await capture("season"+str(day))
	game.trigger(15)
	await get_tree().process_frame
	await capture("mirror")
	active._act("kit:1")
	active._act("tab:2")
	await capture("accessories")
	active._act("save")
	await get_tree().process_frame
	await get_tree().process_frame
	assert(not game.locked and state.look.hat==1)
	game.restore()
	assert(state.look.cloth==1)
	game.bay.teleport("B")
	await get_tree().process_frame
	assert(int(game.outfit.hat)==1 and visit==game.bay.parts["B"])
	close()
	mount_page(4)
	active._action("special")
	await capture("prices")
	active._action("back")
	active._switch(0)
	active.selected="seed"
	active._commit()
	active._action("book")
	await capture("receipts")
	assert(state.shop.receipts.size()==1)
	album_close()
	await get_tree().process_frame
	game.trigger(16)
	game.go_back()
	await get_tree().process_frame
	await get_tree().process_frame
	assert(not game.locked)
	print("WARDROBE_MARKET_OK: avatar save and travel, current deals, receipts, mobile back")
	print("FIELD_WORK_OK harvest, water, save, sleep, cancellation, hit markers")
	get_tree().quit()

# Run in the editor with --storytest --sticktest, always using a QA save.
func send_finger(id,at,kind):
	var e=InputEventScreenDrag.new() if kind=="drag" else InputEventScreenTouch.new()
	e.index=id
	e.position=at
	if kind!="drag":
		e.pressed=kind=="down"
		e.canceled=kind=="cancel"
	get_viewport().push_input(e,true)

func check_controls():
	game.sounds.enabled=false
	game.save_path="user://qa_stick.json"
	game.mobile_ui=false
	assert(not game.uses_stick())
	var base=game.stick.center
	var hand=game.journal.HAND
	var start=game.hero.position
	# A walk past the east bank must not orbit, zoom or drift after stopping.
	game.update_camera(2.)
	var initial=game.cam.transform
	for i in range(1,121):
		var point=Vector3(i*.1,start.y,1.8)
		var step=point-game.hero.position
		game.hero.position=point
		game.update_camera(1./40.,step)
		assert(game.cam.basis.is_equal_approx(initial.basis))
		assert((game.cam.position-point).distance_to(initial.origin-start)<.001)
	var stop=game.cam.position
	game.update_camera(.25)
	assert(game.cam.position.distance_to(stop)<.001)
	game.hero.position=start
	game.update_camera(2.)
	send_finger(3,base,"down")
	send_finger(3,base+Vector2(4,4),"drag")
	assert(game.uses_stick() and game.stick.axis==Vector2.ZERO)
	send_finger(3,base+Vector2(37,0),"drag")
	assert(game.stick.axis.length()>.4 and game.stick.axis.length()<.6)
	send_finger(3,base+Vector2(155,0),"drag")
	game._process(.05)
	assert(game.hero.position.x>start.x+.17 and game.stick.axis.is_equal_approx(Vector2.RIGHT))
	send_finger(3,base+Vector2(220,5),"cancel")
	assert(game.stick.axis.is_zero_approx() and game.touches.is_empty())
	game.hero.position=Vector3(0,.121,2)
	game.dst=game.hero.position
	game.msg_time=0
	await capture("farm_stick")
	send_finger(4,base,"down")
	send_finger(4,base+Vector2(42,-18),"drag")
	send_finger(8,hand,"down")
	send_finger(8,hand,"up")
	assert(game.stick.owner==4 and game.touches.is_empty() and game.field["17"][0]==-1)
	send_finger(4,Vector2(650,280),"up")
	assert(game.stick.axis.is_zero_approx() and game.task==null)
	game.busy=0
	send_finger(2,hand,"down")
	send_finger(2,hand,"up")
	assert(game.field["17"][0]==0)
	game.busy=0
	send_finger(2,hand,"down")
	send_finger(2,hand,"up")
	assert(game.field["17"][1])
	game.busy=0
	game.hero.position=Vector3(-3,.121,0)
	game.dst=game.hero.position
	var total=game.cargo
	send_finger(2,hand,"down")
	send_finger(2,hand,"up")
	assert(game.cargo==total+1)
	game.busy=0
	send_finger(7,base+Vector2(1,61),"down")
	game._process(.04)
	assert(game.stick.owner==7)
	game._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(game.stick.axis.is_zero_approx())
	send_finger(5,base+Vector2(1,61),"down")
	send_finger(1,Vector2(642,744),"down")
	send_finger(1,Vector2(642,744),"up")
	assert(game.locked and game.stick.axis.is_zero_approx())
	settings()
	await capture("controls")
	control_mode("tap")
	assert(not game.uses_stick())
	state.controls="stick"
	game.restore()
	assert(not game.uses_stick())
	close()
	send_finger(2,base,"down")
	assert(game.touches.has(2) and game.stick.owner==game.stick.FREE)
	send_finger(2,base,"cancel")
	control_mode("stick")
	close()
	assert(game.uses_stick())
	var zoom=game.zoom
	send_finger(2,Vector2(500,350),"down")
	send_finger(1,Vector2(780,350),"down")
	send_finger(1,Vector2(840,350),"drag")
	send_finger(2,Vector2(500,350),"up")
	send_finger(1,Vector2(840,350),"up")
	assert(game.zoom<zoom and game.task==null)
	game.trigger(5)
	send_finger(6,base,"down")
	assert(game.photo and game.stick.owner==game.stick.FREE)
	send_finger(6,base,"up")
	assert(not game.photo)
	print("STICK_FARM_OK deadzone, analog, two fingers, cancel, 4 actions, menu, save, pinch, photo")
	for k in ["B","C","D","E","F","G","I"]:
		game.bay.teleport(k)
		var pos=game.hero.position
		send_finger(6,base+Vector2(-70,0),"down")
		game._process(.04)
		assert(game.hero.position.x<pos.x and game.stick.owner==6)
		send_finger(6,Vector2(10,517),"up")
		var stopped=game.hero.position
		game._process(.04)
		assert(game.hero.position==stopped)
		if k=="B":
			await capture("travel_stick")
			send_finger(8,base+Vector2(-63,0),"down")
			send_finger(2,game.bay.HAND.get_center(),"down")
			send_finger(2,game.bay.HAND.get_center(),"up")
			assert(not game.bay.pending.is_empty() or game.msg_time>0)
		open_page(1)
		assert(game.stick.axis.is_zero_approx())
		close()
	close()
	print("STICK_TRAVEL_OK 7 maps, action, menu, stop")
	mount_page(6)
	var cave=active
	var c=cave.stick.center
	var prev=cave.location
	send_finger(3,c+Vector2(52,0),"down")
	cave._process(.04)
	assert(cave.location.x>prev.x)
	send_finger(5,cave.SKIP_RECT.get_center(),"down")
	send_finger(5,cave.SKIP_RECT.get_center(),"up")
	assert(cave.slide>0 and cave.slide_dir.x>.95 and cave.stick.owner==3)
	send_finger(3,c+Vector2(55,0),"up")
	assert(cave.stick.axis.is_zero_approx())
	await capture("cave_stick")
	cave.slide=0
	cave.location=cave.rocks[0].pos+Vector2(30,0)
	send_finger(2,c+Vector2(0,-45),"down")
	send_finger(7,cave.ACT_RECT.get_center(),"down")
	send_finger(7,cave.ACT_RECT.get_center(),"up")
	assert(cave.attack>0 and cave.stick.owner==2)
	cave._mode_window()
	assert(cave.stick.axis.is_zero_approx())
	print("STICK_CAVE_OK move, roll, attack, modal")
	get_tree().quit()

func check_bay():
	game.sounds.enabled=false
	game.save_path="user://qa_bay_walk.json"
	game.mobile_ui=true
	var bay=game.bay
	for k in bay.PLACES:
		if k!="A":bay.district(k)
	bay.teleport("A")
	await capture("garden")
	open_page(1)
	open_map("I")
	await capture("atlas")
	close()
	var stick=game.stick.center
	var east=Vector2(cos(game.angle),sin(game.angle))*68.
	send_finger(4,stick,"down")
	send_finger(4,stick+east,"drag")
	for j in 48:game._process(.04)
	var end=game.hero.position
	assert(end.x>8 and end.x<10 and absf(end.z+1.25)<.16 and bay.active=="")
	send_finger(4,stick+east,"up")
	await capture("east")
	send_finger(4,stick+east,"down")
	for j in 58:game._process(.04)
	send_finger(4,stick+east,"up")
	assert(here=="B")
	await capture("bakery")
	var item={}
	for p in visit.points:
		if p.target=="get:bread":item=p
	item.zone="B"
	var count=game.stock("bread")
	bay.interact(item)
	for j in 150:
		game._process(.05)
		if bay.route.is_empty():break
	assert(game.stock("bread")==count+1 and not visit.points.has(item))
	bay.teleport("A")
	bay.walk_region("C")
	for j in 44:game._process(.04)
	assert(game.hero.position.y>.74)
	await capture("stairs")
	for j in 150:
		if bay.route.is_empty():break
		game._process(.05)
	assert(here=="C")
	await capture("grove")
	bay.walk_region("H")
	for j in 120:
		game._process(.04)
		if game.locked:break
	assert(game.locked and is_instance_valid(active) and active.has_method("_load_floor"))
	active.queue_free()
	active=null
	close()
	print("CROSSING_OK direct stick bridge, pickup, stair height, forest, cave")
	var pairs=0
	for start in bay.PLACES:
		for finish in bay.PLACES:
			if start==finish:continue
			bay.teleport(start)
			bay.walk_region(finish)
			assert(not bay.route.is_empty())
			var previous=game.hero.position
			for i in 850:
				if bay.route.is_empty():break
				bay.step(.05)
				game.hero.position=game.dst
				if previous.distance_to(game.hero.position)>.37 or not bay.can_walk(bay.xz(game.hero.position)):
					print("bad step ",start," ",finish," ",previous," to ",game.hero.position)
					assert(false)
				previous=game.hero.position
				bay.sync(.05)
			if not bay.route.is_empty() or here!=finish:
				print("failed ",start," -> ",finish," ",game.hero.position," ",here)
				assert(false)
			pairs+=1
	bay.teleport("A")
	bay.walk_region("I")
	send_finger(2,stick+east,"down")
	assert(bay.route.is_empty() and game.stick.owner==2)
	send_finger(2,stick,"cancel")
	assert(game.stick.axis.is_zero_approx())
	print("BAY_WALK_OK ",pairs," ordered surface journeys, collision & interruption")
	get_tree().quit()

func walk_to_next_room(expect_panel=true):
	if not OS.has_feature("editor"):return
	var bay=game.bay
	if bay.guiding() and bay.route.is_empty():
		for tick in 1400:
			if game.locked or not bay.guiding():break
			if bay.trail.arrived:
				bay.trigger(34)
				break
			var delta=(bay.trail.node-bay.xz(game.hero.position)).limit_length(.17)
			game.hero.position=bay.manual(Vector3(delta.x,0,delta.y))
			game.dst=game.hero.position
			bay.sync(.04)
	for i in 900:
		if game.locked or game.bay.route.is_empty():break
		game.bay.step(.05)
		game.hero.position=game.dst
		game.bay.sync(.05)
	game.update_camera(1.)
	if expect_panel and not game.locked:print("failed entry ",game.hero.position," ",here," ",game.bay.pending)

func use_home_furniture(key):
	for i in active.points.size():
		if active.points[i].action==key:
			active._target(i)
			for step in 150:
				if active._panel_open():break
				active._process(.05)
			assert(active._panel_open())
			return
	assert(false)

func check_homes():
	game.sounds.enabled=false
	game.save_path="user://qa_homes14.json"
	if FileAccess.file_exists("user://qa_homes14_family.jpg"):DirAccess.remove_absolute("user://qa_homes14_family.jpg")
	game.mobile_ui=true
	game.bay.teleport("A")
	var previous=state.stamps
	var total=0
	for door in entrances.list:
		game.bay.interact(door)
		walk_to_next_room()
		assert(is_instance_valid(active) and active.room_id==door.room and game.locked)
		var before=game.hero.position
		if total<12:
			print("entered ",door.room," ",active.points.size())
			await capture(door.room)
		if door.room=="home":
			use_home_furniture("photo")
			var f=active.family
			assert(f.visible and not f.custom and f.mounted.resource_path=="res://family.png")
			assert(f.mounted.get_size()==Vector2(1536,1024))
			await capture("family")
			f._decode(PackedByteArray([1,2,3]))
			assert(not f.preview)
			var pic=Image.create(160,400,false,Image.FORMAT_RGB8)
			pic.fill(Color.RED)
			f._decode(pic.save_png_to_buffer())
			assert(f.preview and f.preview.get_width()==1080)
			f._decode(pic.save_webp_to_buffer())
			assert(f.original.get_height()==400)
			f._decode(pic.save_jpg_to_buffer())
			assert(f.original.get_width()==160)
			f.original.rotate_90(CLOCKWISE)
			f.cover=true
			f._compose()
			f._apply()
			assert(f.custom and FileAccess.file_exists(f.path))
			f._close()
			assert(not active._panel_open())
			use_home_furniture("chest")
			var c=active.storage
			var count=game.seeds
			c._select(0,"seed")
			c._commit()
			assert(game.seeds==count-1 and state.chest.seed==1)
			await capture("chest")
			c._close()
			assert(not active._panel_open())
		if door.room in ["home","arcade"]:
			use_home_furniture("tv")
			var tv_spot=active.hero.position
			assert(active.tv_arcade.page=="lobby")
			if door.room=="home":await capture("television")
			active.tv_arcade._select_game(0)
			active.tv_arcade._start(1)
			assert(active.tv_arcade.page=="play")
			active.tv_arcade._pause()
			active.tv_arcade._lobby()
			active.tv_arcade._leave()
			await get_tree().process_frame
			await get_tree().process_frame
			assert(not active._panel_open() and active.hero.position==tv_spot and game.locked)
			print("TV_RETURN_OK ",door.room)
		active._exit()
		await get_tree().process_frame
		await get_tree().process_frame
		assert(not game.locked and not is_instance_valid(active) and game.cam.current and game.hero.position.distance_to(before)<.001)
		total+=1
	assert(state.guestbook.size()==12 and state.stamps==previous+4)
	game.restore()
	assert(state.guestbook.size()==12 and state.chest.seed==1)
	game.bay.teleport("A")
	assert(game.journal.hit(Vector2(884,749))==12)
	game.trigger(game.journal.hit(Vector2(884,749)))
	walk_to_next_room()
	assert(active.family.custom)
	use_home_furniture("photo")
	active.family._reset()
	assert(not active.family.custom and not FileAccess.file_exists(active.family.path))
	assert(active.family.mounted.resource_path==active.family.DEFAULT and active.family.hint.contains("雨后归家"))
	active.family._close()
	use_home_furniture("chest")
	active.storage._select(1,"seed")
	active.storage._commit(true)
	assert(game.seeds==6 and state.chest.is_empty())
	active.storage._close()
	active._exit()
	await get_tree().process_frame
	await get_tree().process_frame
	print("HOMES_OK 13 doors / 12 homes, camera, arrival, 4 stamps, storage, photo import, local persistence and reset")
	entrances.page(self)
	await capture("guests")
	var mail=game.bay.letters
	for i in 6:
		mail.find_page(i)
		walk_to_next_room()
		assert(game.locked and state.scraps.has(str(i)))
		if i==3:await capture("letter14")
		var n=game.stock(mail.PAGES[i][6])
		mail.open_letter(i)
		assert(game.stock(mail.PAGES[i][6])==n)
	assert(state.stamps==previous+6)
	mail.shelf()
	await capture("shelf14")
	close()
	print("WILD_OK six letters, reread, collection bonus")
	get_tree().quit()

func check_tide():
	game.save_path="user://qa_tides15.json"
	game.mobile_ui=true
	game.sounds.enabled=false
	game.bay.teleport("A")
	assert(game.journal.hit(Vector2(70,451))==19)
	await capture("today")
	game.trigger(19)
	assert(game.locked)
	await capture("request")
	close()
	open_page(7)
	await capture("log")
	close()
	state.life={"catch_day":game.day,"counts":[1,0,0],"records":{"0":[1,14]},"last_catch":{"day":game.day,"spot":0,"id":0,"length":14,"released":true}}
	port_log.show_log(self)
	var good_path=game.save_path
	game.save_path="user://invalid_folder_farm_qa/test.json"
	port_log.send_report(self)
	assert(not port_log.completed(game) and game.stock("herb")==0 and not state.friends.has("林岫"))
	game.save_path=good_path
	port_log.send_report(self)
	port_log.send_report(self)
	assert(port_log.completed(game) and game.stock("herb")==2 and state.friends["林岫"].love==1)
	assert(game.stock("fish")==0)
	assert(port_log.greeting(self,6,"")!="" and int(state.friends["林岫"].love)==1)
	await capture("note")
	close()
	game.restore()
	assert(port_log.completed(game) and port_log.total(game)==1)
	game.day=2
	assert(not port_log.completed(game) and not port_log.observed(game,0))
	game.change_item("fish",2)
	game.bay.teleport("B")
	game.bay.mark_point(entrances.list[4])
	walk_to_next_room()
	active._exit()
	await get_tree().process_frame
	await get_tree().process_frame
	fish_sale()
	assert(active.selected=="fish" and active.tab==1)
	await capture("sale")
	album_close()
	fish_recipe()
	assert(active.fire.recipe==2)
	active._do("quick")
	await get_tree().process_frame
	await get_tree().process_frame
	assert(active.pattern==2)
	active._perform("make")
	assert(game.stock("soup")==1 and game.stock("fish")==1)
	album_close()
	mount_page(6)
	active.hp=1
	active._eat()
	assert(active.hp==6 and game.stock("soup")==0 and game.stock("bread")==1)
	active.hp=4
	active._eat()
	assert(active.hp==6 and game.stock("bread")==0)
	album_close()
	print("TIDE_OK offer, report rollback, gift, day reset, stock, soup, cave meal")
	get_tree().quit()

func test_cast(index,release):
	var n=port_log.total(game)
	var s=active.sport
	var f=s.schools[index]
	active.tap_delay=0.
	s.aim=Vector2(.505+.402*sin(f.offset+(s.time+.66)*f.speed),f.pos.y)
	active._perform("lure"+str(index))
	active._perform("cast")
	assert(active.phase=="wait")
	for j in 232:
		active._process(.04)
		if active.phase!="wait":break
	assert(active.phase=="bite" and s.target==index)
	active._perform("cast")
	assert(active.phase=="fight")
	for frame in 820:
		s.reeling=not s.rush and s.stress<.61
		active._process(.04)
		if active.phase!="fight":break
	assert(active.phase=="landed" and port_log.total(game)==n)
	for frame in 22:active._process(.04)
	active._perform("release" if release else "keep")
	assert(port_log.total(game)==n+1)
	assert(int(state.life.last_catch.spot)==active.spot and state.life.last_catch.id==active.spot*3+index)
	assert(state.life.last_catch.released==release)

func check_fishing():
	game.sounds.enabled=false
	game.save_path="user://qa_fish_wind15.json"
	game.mobile_ui=true
	game.bay.teleport("A")
	await capture("front")
	open_page(1)
	await capture("places")
	close()
	for id in [3,0,1,2]:
		if id==3:
			open_aquarium()
			assert(active.count==0)
			await capture("empty")
			active._act("close")
			await get_tree().process_frame
			await get_tree().process_frame
			assert(game.locked and not is_instance_valid(active))
			port_log._walk(self,3)
		elif id==1:
			open_aquarium()
			active._act("slot3")
			active._act("go")
			await get_tree().process_frame
			await get_tree().process_frame
		else:game.bay.mark_fishing(id)
		walk_to_next_room()
		var spot=0 if id==3 else id
		assert(game.locked and is_instance_valid(active) and active.spot==spot)
		var arrival=game.hero.position
		assert(active.life.assist)
		await capture("angler%d"%id)
		var trips=1 if id==3 else active._left()
		for j in trips:
			test_cast(int(active.life.counts[spot])%3,id==2 and j==2)
			if j==0:await capture("catch%d"%id)
			for frame in 60:active._process(.04)
		active._close()
		await get_tree().process_frame
		await get_tree().process_frame
		assert(not game.locked and game.hero.position.distance_to(arrival)<.005)
		game.update_camera(1.)
		await capture("dock%d"%id)
		print("FISHING_PATH_OK ",id," spot ",spot," catch ",port_log.total(game))
	assert(port_log.species(game)==9 and game.stock("fish")==8 and state.life.last_catch.released)
	port_log.show_log(self)
	await capture("complete")
	port_log.send_report(self)
	assert(game.stock("herb")==2)
	close()
	open_page(19)
	await capture("dayend")
	active.queue_free()
	active=null
	close()
	game.restore()
	assert(port_log.species(game)==9)
	open_aquarium()
	assert(active.count==9)
	active._act("feed")
	await capture("aquarium")
	active._act("wide")
	active._act("night")
	await capture("full")
	active._act("close")
	await get_tree().process_frame
	await get_tree().process_frame
	close()
	game.bay.teleport("A")
	entrances.walk(self,0)
	walk_to_next_room()
	assert(active.home_decor.aquarium and active.home_decor.models.has("mini") and active.home_decor.stops.has("passage") and not active.home_decor.models.has("bed"))
	await capture("trophy")
	active._exit()
	await get_tree().process_frame
	await get_tree().process_frame
	print("ANGLING_OK 4 approaches, 9 species, aquarium navigation, held vs released, reward, reloaded display")
	get_tree().quit()

func check_cycle16():
	game.save_path="user://qa_repeat_movement_16.json"
	game.sounds.enabled=false
	game.mobile_ui=true
	game.bay.teleport("A")
	state.life={"records":{"0":[1,14],"1":[1,27],"2":[1,44]}}
	state.lantern={"guest":0,"sailings":1,"hue":0,"best":11,"pages":{}}
	state.home_decor={"display":2}
	var counts=[]
	for key in game.bay.PLACES:
		if key!="A":game.bay.district(key)
	for i in 6:await get_tree().process_frame
	assert(game.bay.map_queue.is_empty())
	game.clock=19.
	game.bay.residents.reset(game.bay)
	game.bay.teleport("F")
	for n in game.bay.residents.all:
		if not n.built:game.bay.residents._build(game.bay,n)
	for cycle in 12:
		lights.show(self,true)
		lights.board(self)
		await get_tree().process_frame
		assert(active and active.phase=="dock")
		active._start()
		for j in 5:active._process(.1)
		active._leave()
		await get_tree().process_frame
		await get_tree().process_frame
		assert(not active)
		close()
		for section in range(3):
			open_fishing(section)
			await get_tree().process_frame
			active._perform("cast")
			for i in 3:await get_tree().process_frame
			active._close()
			await get_tree().process_frame
			await get_tree().process_frame
			assert(not game.locked)
		open_aquarium()
		active._act("feed")
		await get_tree().process_frame
		active._act("close")
		await get_tree().process_frame
		await get_tree().process_frame
		close()
		enter_house("home")
		await get_tree().process_frame
		assert(active.home_decor.aquarium and active.home_decor.models.has("mini") and active.home_decor.stops.has("passage") and not active.home_decor.models.has("bed"))
		active.open_decor()
		active.decor_ui.act("preview")
		await get_tree().process_frame
		active.decor_ui.act("preview")
		active.decor_ui.act("back")
		await get_tree().process_frame
		active._exit()
		await get_tree().process_frame
		await get_tree().process_frame
		mount_page(6)
		await get_tree().process_frame
		active.queue_free()
		active=null
		close()
		for fp in 4:await get_tree().process_frame
		assert(game.cam.current and not game.locked)
		var count=int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		counts.append(count)
		print("LOOP ",cycle,"  scene nodes ",count," objects ",Performance.get_monitor(Performance.OBJECT_COUNT)," orphan ",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	assert(counts[-1]==counts[2] and Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)==0.)
	print("REENTRY_OK")
	get_tree().quit()
