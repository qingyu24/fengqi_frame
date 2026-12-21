extends RefCounted
const Table=preload("res://hearth_table.gd")
const Fire=preload("res://hearth_fire.gd")
func tap(b,v):
	b.send_finger(1,v,"down")
	b.send_finger(1,v,"up")
func wait(b):
	for i in 3:await b.get_tree().process_frame
func capture(b,k,tag):
	k._render(.03)
	await b.capture(tag)
func run(b):
	if not OS.has_feature("editor"):return
	var g=b.game
	g.sounds.enabled=false
	g.mobile_ui=true
	g.bay.teleport("A")
	g.save_path="user://qa_kitchen20.json"
	g.story.erase("hearth")
	g.story.shop={}
	g.story.m=0
	g.day=1
	g.gold=119
	g.cargo=1
	g.story.bag={"bread":1,"fish":1}
	if "--stream20" in OS.get_cmdline_user_args():
		await stream(b)
		return
	if "--service20" in OS.get_cmdline_user_args():
		await service(b)
		return
	b.open_page(20)
	var k=b.active
	k.set_process(false)
	for i in [0,2,1,5,3,4]:
		k._pick(i)
		await capture(b,k,"meal"+str(i))
		if i==0:
			k._do("cart")
			await b.capture("cart")
			k._do("back")
			k._do("find/carrot")
			await b.capture("source")
			k._do("back")
			k._do("letters")
			await b.capture("letters")
			k._do("back")
			k._do("cart")
			k._do("pay")
		if i==2:
			k._do("cart")
			k._do("pay")
		if i not in [0,2]:continue
		k._do("start")
		assert(k.fire.phase=="prep")
		k._stroke_prep()
		k._process(.068)
		await capture(b,k,"prep"+str(i))
		while not k.fire.completing:k._stroke_prep()
		for f in 12:k._process(.039)
		for f in 600:
			var a=k.fire
			k.key_fire=a.heat<a.target()
			k.key_turn=true
			if a.shift_window():a.rotate_pan()
			k._process(.032)
			if f==114:await capture(b,k,"cook"+str(i))
			if a.phase=="plate":break
		print("MEAL ",i," ",k.fire.phase," ",k.fire.score)
		assert(k.fire.phase=="plate")
		for f in 14:k._process(.04)
		await capture(b,k,"plate"+str(i))
		k._serve(i==0)
		await capture(b,k,"served"+str(i))
	k._finish()
	await wait(b)
	b.mount_page(4)
	await b.capture("shop")
	b.active._action("book")
	await b.capture("receipts")
	b.album_close()
	b.open_page(13)
	await b.capture("quick")
	print("KITCHEN_VISUAL_OK")
	b.get_tree().quit()

func run_dish(b,k,i):
	k.set_process(false)
	assert(k.fire.recipe==i and k.fire.phase=="preview")
	await wait(b)
	var g=b.game
	var pre=g.market_snapshot()
	tap(b,Vector2(1050,645))
	var f=k.fire
	assert(f.phase=="prep")
	await wait(b)
	b.send_finger(5,k._centre()+f.point(),"down")
	assert(f.strokes==1)
	b.send_finger(4,k._centre()+f.point(),"down")
	b.send_finger(4,k._centre()+f.point(),"up")
	assert(f.strokes==1)
	for step in 5:k._process(.04)
	for n in range(1,f.GOALS[i]):
		b.send_finger(5,k._centre()+f.point(),"drag")
		assert(f.strokes==n+1)
		for frame in 4:k._process(.04)
		if n==1 and i in [0,2]:await capture(b,k,"cut"+str(i))
	b.send_finger(5,Vector2(392,370),"up")
	for j in 12:k._process(.04)
	assert(f.phase=="cook")
	await wait(b)
	var button=Vector2(1055,677)
	var push=false
	var marker=0.
	var t=0.
	var touched=false
	var stir=false
	var turned=false
	for frame in 650:
		var holding=f.heat<f.target()+(.067 if push else -.067)
		if holding!=push:
			b.send_finger(11,button,"down" if holding else "up")
			push=holding
		if f.shift_window():
			await wait(b)
			tap(b,Vector2(1036,550))
			turned=true
		if not f.baking() and f.stir_amount()<1.:
			var loc=k._centre()+Vector2(163.*cos(marker),130.*sin(marker))
			b.send_finger(6,loc,"drag" if stir else "down")
			stir=true
			marker+=.14
		elif stir:
			b.send_finger(6,k._centre(),"up")
			stir=false
		k._process(1./30.)
		t+=1./30.
		if frame==26 and i==2:
			k._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			var p=f.progress
			k._process(.96)
			assert(k.modal=="pause" and is_equal_approx(p,f.progress))
			await capture(b,k,"hold")
			await wait(b)
			tap(b,Vector2(818,613))
			assert(k.modal=="" and k.pointer==-9)
			push=false
			stir=false
			await wait(b)
		if not touched and f.progress>.35 and i in [0,2]:
			touched=true
			await capture(b,k,"bake"+str(i))
		if f.phase=="plate":break
	if push:b.send_finger(11,button,"up")
	if stir:b.send_finger(6,k._centre(),"up")
	print("FOOD ",i," ",f.phase," stars ",f.score," sec ",t," shifts ",f.shifts," turns ",f.turns)
	assert(f.phase=="plate" and f.score==3)
	assert(g.market_snapshot()==pre)
	for n in 16:k._process(.04)
	await wait(b)

func service(b):
	var g=b.game
	var tree=b.get_tree()
	var file=g.save_path
	var bad="user://nonexistent_windfarm20/refused.json"
	var start=Vector3(-2,0,2)
	g.field[g.tile(start)]=[2,true,"seed",0]
	g.act(start)
	assert(g.cargo==2)
	b.open_page(18)
	await wait(b)
	await b.capture("field")
	tap(b,Vector2(889,92))
	await wait(b)
	var k=b.active
	assert(k!=null and k.has_method("_serve"))
	k.set_process(false)
	k._pick(0)
	await wait(b)
	tap(b,Vector2(742,168))
	assert(Table.pin(g)==0)
	await wait(b)
	tap(b,Vector2(1115,722))
	await wait(b)
	assert(not g.locked and g.bay.guiding() and g.bay.trail.focus.room=="store")
	b.walk_to_next_room()
	assert(b.active.room_id=="store")
	b.active._exit("shop")
	await wait(b)
	assert(b.active.tab==0)
	var shop=b.active
	shop._switch(1)
	shop.selected="carrot"
	shop._refresh()
	assert(shop._limit("carrot")==0)
	shop._switch(3)
	assert(shop._limit("carrot")==0)
	g.change_item("carrot",3)
	shop._switch(1)
	shop.selected="carrot"
	shop._refresh()
	assert(shop._limit("carrot")==2)
	shop.qty=2
	await b.capture("protected")
	await wait(b)
	tap(b,Vector2(956,681))
	assert(g.cargo==3 and g.gold==153 and shop.ledger.receipts.size()==1)
	tap(b,Vector2(435,75))
	await wait(b)
	k=b.active
	k.set_process(false)
	assert(k.fire.recipe==0)
	await wait(b)
	tap(b,Vector2(1041,640))
	assert(k.modal=="cart" and k.basket.size()==1 and k.basket[0][0]=="egg")
	await wait(b)
	g.save_path=bad
	tap(b,Vector2(650,622))
	assert(g.gold==153 and g.story.shop.receipts.size()==1 and g.stock("egg")==0)
	assert(k.modal=="cart")
	g.save_path=file
	await wait(b)
	tap(b,Vector2(650,622))
	assert(g.stock("egg")==1 and g.gold==139 and g.story.shop.receipts.size()==2)
	print("PINNED_OK maturity, reserve story + recipe, sell, order, cart rollback and retry")
	await run_dish(b,k,0)
	var before=g.market_snapshot()
	g.save_path=bad
	tap(b,Vector2(1044,588))
	assert(before==g.market_snapshot() and k.fire.phase=="plate" and k.note.contains("保存"))
	g.save_path=file
	await wait(b)
	tap(b,Vector2(1044,588))
	assert(Table.seats(g)==1 and g.stock("carrot")==1 and Table.pin(g)==-1)
	assert(g.stock("egg")==1 and not Table.can_host(g))
	var submitted=g.market_snapshot()
	k._serve(true)
	assert(submitted==g.market_snapshot())
	for frame in 30:k._process(.04)
	await capture(b,k,"first")
	k._finish()
	await wait(b)
	assert(b.active.tab==0)
	b.active._close()
	await wait(b)
	g.restore()
	assert(Table.seats(g)==1 and g.story.friends["何满"].love==1)
	g.change_item("herb",2)
	g.save_game()
	b.open_hearth(2)
	k=b.active
	await run_dish(b,k,2)
	tap(b,Vector2(1040,682))
	assert(g.stock("soup")==1 and g.stock("fish")==0)
	for frame in 12:k._process(.04)
	await wait(b)
	await capture(b,k,"lunch")
	tap(b,Vector2(953,716))
	await wait(b)
	assert(not g.locked and g.bay.guiding() and g.bay.trail.focus.target=="cave")
	b.walk_to_next_room()
	var cavern=b.active
	assert(cavern.has_method("_eat"))
	cavern.hp=1
	cavern._eat()
	assert(cavern.hp==6 and g.stock("soup")==0 and g.stock("bread")==1)
	await b.capture("mine")
	cavern._close()
	await wait(b)
	print("TAKEAWAY_OK two fingers, focus, soup, cave heal")
	g.restore()
	assert(g.stock("soup")==0)
	var home
	for door in b.entrances.list:
		if door.room=="home":home=door
	g.bay.teleport("A")
	g.bay.interact(home)
	b.walk_to_next_room()
	b.use_home_furniture("cook")
	await wait(b)
	var room=b.active
	var at=room.hero.position
	assert(room.stove_ui!=null and room._panel_open())
	tap(b,Vector2(1132,54))
	await wait(b)
	assert(b.active==room and not room._panel_open() and at==room.hero.position)
	b.use_home_furniture("cook")
	await wait(b)
	tap(b,Vector2(962,714))
	await wait(b)
	await wait(b)
	assert(b.active.tab=="craft")
	tap(b,Vector2(610,173))
	await wait(b)
	assert(b.active.has_method("_serve"))
	b.active._finish()
	await wait(b)
	assert(b.active.tab=="craft")
	b.album_close()
	print("STOVE_OK kitchen close preserves room position, alternate quick screen")
	for i in range(1,6):
		g.day+=1
		g.bay.sync(.02)
		var r=Table.RECIPES[i]
		for id in r[3]:g.change_item(id,r[3][id])
		var before_stock=g.stock(r[0])
		var before_stamps=g.story.stamps
		b.open_hearth(i)
		k=b.active
		await run_dish(b,k,i)
		k._serve(true)
		assert(k.fire.phase=="served" and int(k.result.made)==r[2]-1)
		assert(g.stock(r[0])==before_stock+r[2]-1 and Table.seats(g)==i+1)
		assert(g.story.stamps==before_stamps+(4 if i==5 else (0 if i==2 else 1)))
		for frame in 32:k._process(.04)
		await capture(b,k,"dinner"+str(i))
		if i==5:
			var lead=k.VIEW.position+k.table.at(1)
			tap(b,lead)
			assert(k.chair==1)
			for frame in 35:k._process(.04)
			await capture(b,k,"guest")
			k._do("again")
			k._do("letters")
			k.chosen=5
			await b.capture("pages")
			tap(b,Vector2(751,149))
			assert(k.table and k.history)
			for frame in 22:k._process(.04)
			await capture(b,k,"return")
			tap(b,Vector2(1134,39))
			assert(not k.table and k.fire.phase=="preview")
		k._finish()
		await wait(b)
		g.restore()
		assert(Table.seats(g)==i+1)
	var stamps=g.story.stamps
	var qty=g.stock("egg")
	g.day=7
	assert(Table.fav(g)==0)
	g.change_item("carrot",2)
	g.change_item("egg",1)
	var last=Table.serve(g,0,3,true,g.day)
	assert(last.error=="" and g.story.stamps==stamps and g.stock("egg")==qty)
	assert(Table.seats(g)==6 and not Table.can_host(g))
	g.restore()
	assert(Table.seats(g)==6 and not Table.can_host(g))
	print("LONGTABLE_OK 6 episodes, same-day limit, later visit, first-only rewards, save/reload")
	tree.quit()

func stream(b):
	var g=b.game
	var tree=b.get_tree()
	var key=InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_J
	g._unhandled_input(key)
	assert(b.page==0 and g.locked)
	b.close()
	await wait(b)
	key.keycode=KEY_K
	g._unhandled_input(key)
	assert(b.page==20 and b.active.fire.phase=="preview")
	b.active._finish()
	await wait(b)
	print("HEARTH_KEY_OK J letters, K hearth")
	g.story.bag={"tomato":1,"herb":2}
	g.story.life={"catch_day":g.day,"counts":[3,0,0],"kept":[3,0,0],"rod":0,"assist":true,"records":{}}
	b.open_hearth(3)
	await wait(b)
	tap(b,Vector2(982,355))
	await wait(b)
	assert(b.active.modal=="source")
	await b.capture("fish_source")
	tap(b,Vector2(638,625))
	await wait(b)
	var atlas=b.root.get_child(-1)
	assert(atlas.looking_for_fish and not atlas.shore.is_empty() and atlas.shore.spot!=0)
	await b.capture("fishing_map")
	atlas._select_water(Vector2(8.73,.93))
	assert(atlas.shore.spot==0 and b.port_log.capacity(g,0)==0)
	await b.capture("fullbank")
	tap(b,atlas._xy(Vector2(23.,-14.7)))
	assert(atlas.shore.spot==1)
	tap(b,Vector2(826,717))
	b.walk_to_next_room()
	var p=b.active
	p.set_process(false)
	assert(p.live_bank and p.spot==1 and Table.pin(g)==3)
	var at=g.hero.position
	var s=p.sport
	s.setup(1,g.day,g.clock,p.location,203)
	for i in 25:p._process(.04)
	p._perform("assist")
	p.remaining=0.
	for j in 150:
		p._process(.04)
		if s.schools[1].feeding>.94 and s.schools[1].pos.x>.31:break
	await b.capture("feeding")
	tap(b,Vector2(1157,120))
	for j in 23:p._process(.04)
	assert(p.shore.top_view)
	await b.capture("pool")
	assert(not p.life.assist)
	var index=2
	var t=s.time
	s.time+=.68
	s.swim()
	var point=s.schools[index].pos
	s.time=t
	s.swim()
	s.aim=point
	p._perform("cast")
	for i in 17:p._process(.04)
	assert(s.scattering_until>s.time and s.target==-1)
	for i in 4:p._process(.04)
	await b.capture("splash")
	p._perform("cast")
	assert(p.phase=="idle")
	for i in 50:p._process(.04)
	p._perform("assist")
	b.test_cast(2,false)
	for i in 46:p._process(.04)
	assert(g.stock("fish")==1)
	await b.capture("supper")
	tap(b,Vector2(334,135))
	await wait(b)
	var k=b.active
	assert(k and k.fire.recipe==3 and Table.purchases(g,3).is_empty())
	await b.capture("ready")
	await run_dish(b,k,3)
	k._serve(false)
	assert(g.stock("fish")==0 and g.stock("tomato")==0 and g.stock("herb")==2 and g.stock("soup")==1)
	k._finish()
	await wait(b)
	assert(not g.locked and g.hero.position.distance_to(at)<.005 and g.cam.current)
	g.restore()
	assert(g.stock("soup")==1 and Table.pin(g)==-1 and g.stock("fish")==0)
	print("STREAM_OK map selection, full creel, scared fish, supper preference, shore camera and reload")
	tree.quit()
