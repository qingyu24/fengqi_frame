extends RefCounted
const F=preload("res://furnace_letters.gd")
const TABLE=preload("res://hearth_table.gd")

func wait(b,n=3):
	for tick in n:await b.get_tree().process_frame

func tap(b,p):
	for s in ["down","up"]:b.send_finger(4,p,s)

func press(b,title):
	for child in b.root.get_children():
		if child is Button and title in child.text:
			child.pressed.emit()
			return
	assert(false,"missing "+title)

func fire(b):
	press(b,"我来掌火")
	await wait(b)
	var v=b.active
	assert(is_instance_valid(v))
	await b.capture("oven")
	for frame in 320:
		var key=v.recommend()
		if key=="serve":break
		if key!="wait":tap(b,v.action_point(key))
		v._process(.055)
		if frame==60:await b.capture("dough")
	assert(v.phase=="served")
	await b.capture("browned")
	tap(b,v.action_point("serve"))
	await wait(b)
	assert(not is_instance_valid(b.active))

func rub(b):
	press(b,"拓下")
	await wait(b)
	var v=b.active
	for y in [520,395,260]:
		b.send_finger(7,Vector2(200,y),"down")
		for x in range(200,1081,22):b.send_finger(7,Vector2(x,y),"drag")
		b.send_finger(7,Vector2(1080,y),"up")
		if y==395:await b.capture("mark")
	assert(v._complete())
	await b.capture("imprint")
	tap(b,Vector2(1060,714))
	await wait(b)

func ring(b):
	press(b,"站到钟下")
	await wait(b)
	var v=b.active
	var paused=false
	for frame in 340:
		if v.phase=="done":break
		if v.phase=="wait" and not paused:
			paused=true
			await b.capture("rest")
			tap(b,v.target_center(2))
			assert(v.phase=="wait")
		if v.wanted()>=0 and v.beat_left<=.04:tap(b,v.target_center(v.wanted()))
		v._process(.09)
	assert(paused and v.phase=="done" and v.errors==0)
	await b.capture("rhythm")
	tap(b,Vector2(640,711))
	await wait(b)
	assert(not is_instance_valid(b.active))

func perform(b):
	if not OS.has_feature("editor"):return
	if b.here=="B":
		await fire(b)
		assert(F.pending(b.game))
		await rub(b)
	else:await ring(b)

func run(b):
	if not OS.has_feature("editor"):return
	var g=b.game
	var file="user://embers23_qa.json"
	var bad="user://no_dir_embers23/save.json"
	g.save_path=file
	g.mobile_ui=true
	g.story.minimal=true
	g.story.controls="stick"
	g.sounds.enabled=false
	await wait(b,11)
	g.story.m=4
	g.story.choices=[1,0,0,1]
	g.story.sites.C=g.day
	g.story.stamps=1
	g.change_item("bread",1)
	assert(F.recipe(g)==-1)
	var base=g.market_snapshot()
	var origin=g.hero.position
	g.trigger(22)
	await b.capture("request")
	b.choose(0)
	assert(g.story.m==4)
	b.story_mark()
	for i in 12:g._process(.04)
	assert(g.hero.position==origin and g.bay.guiding() and g.bay.route.is_empty())
	F.start(b,"fire")
	assert(not is_instance_valid(b.active))
	b.walk_to_next_room()
	await wait(b)
	assert(F.near(b,"B") and b.page==14)
	await b.capture("baker")
	press(b,"我来掌火")
	await wait(b)
	b.active._finish({})
	await wait(b)
	assert(not g.locked and not g.story.has("workshop"))
	g.trigger(22)
	g.save_path=bad
	await fire(b)
	assert(not F.pending(g) and g.stock("bread")==2 and not g.story.sites.has("B"))
	await b.capture("retry")
	g.save_path=file
	press(b,"重新保存")
	await b.capture("bench")
	assert(F.pending(g) and g.stock("bread")==2)
	press(b,"拓下")
	await wait(b)
	tap(b,Vector2(1144,50))
	await wait(b)
	assert(g.locked and b.page==14 and not is_instance_valid(b.active) and F.pending(g))
	press(b,"收起")
	assert(not g.locked and F.pending(g))
	g.restore()
	assert(F.pending(g) and not g.story.sites.has("B"))
	g.command(2)
	g.trigger(22)
	b.story_mark()
	b.walk_to_next_room()
	assert(F.near(b,"B"))
	g.save_path=bad
	await rub(b)
	assert(F.pending(g) and g.stock("bread")==2 and g.story.stamps==1 and not g.story.sites.has("B"))
	g.save_path=file
	press(b,"重新保存")
	assert(g.story.workshop.first=="铅笔记号" and not F.pending(g))
	assert(g.story.stamps==2 and g.stock("bread")==5)
	await b.capture("pay")
	b.open_page(7)
	await b.capture("journal")
	press(b,"翻看拓片")
	await b.capture("review")
	tap(b,Vector2(1060,714))
	await wait(b)
	assert(b.page==7 and not is_instance_valid(b.active))
	b.open_page(0)
	await b.capture("choices")
	press(b,"叶舟")
	assert(g.story.m==5)
	await b.capture("registry")
	b.close()
	g.trigger(22)
	await b.capture("wind")
	b.story_mark()
	b.walk_to_next_room()
	await wait(b)
	assert(F.near(b,"E"))
	g.save_path=bad
	await ring(b)
	assert(not g.story.sites.has("E") and g.story.stamps==2)
	g.save_path=file
	press(b,"重新保存")
	assert(g.story.stamps==3 and g.stock("fiber")==3)
	var fiber=g.stock("fiber")
	await wait(b)
	press(b,"再练一次")
	await wait(b)
	b.active._finish({"quality":3})
	await wait(b)
	assert(g.stock("fiber")==fiber and g.story.stamps==3)
	press(b,"陆笙")
	await b.capture("hands")
	press(b,"等风停")
	await b.capture("salt")
	press(b,"拆开程汐")
	await b.capture("bowl")
	g.restore()
	assert(g.story.m==6 and g.story.stamps==8 and g.story.choices[4]==1 and g.story.choices[5]==1)
	b.close()
	print("FURNACE_OK guard, cancel, cross-day, 3 failed writes, readback, handprint, timing, mail, practice")
	b.travel_to("B")
	b.walk_to_next_room()
	g.market_restore(base.duplicate(true))
	g.change_item("berry",1)
	g.change_item("egg",1)
	assert(TABLE.serve(g,4,2,false,g.day).error=="")
	g.restore()
	assert(F.recipe(g)==4)
	var bread=g.stock("bread")
	b.open_page(14)
	await b.capture("recipe")
	press(b,"借他抄")
	assert(F.pending(g) and g.story.workshop.batch.dish=="莓果餐包" and g.stock("bread")==bread)
	await b.capture("shared")
	await rub(b)
	assert(g.stock("bread")==bread+2 and g.story.stamps==2)
	b.open_page(0)
	press(b,"赵伯")
	assert(g.story.m==5 and g.story.choices[4]==0)
	b.close()
	g.command(2)
	b.travel_to("B")
	b.walk_to_next_room()
	await fire(b)
	assert(g.stock("bread")==bread+5 and g.story.stamps==2 and not F.pending(g))
	b.close()
	g.market_restore(base.duplicate(true))
	g.story.sites.B=g.day
	g.story.sites.E=g.day
	b.open_page(0)
	b.choose(0)
	press(b,"陆笙")
	b.choose(0)
	assert(g.story.m==6 and g.story.stamps==6 and not F.data(g).has("first"))
	b.open_page(14)
	var old_day=g.story.sites.B
	var saved_bread=g.stock("bread")
	press(b,"补拓旧闸板")
	await wait(b)
	for y in [260,395,520]:
		b.send_finger(7,Vector2(200,y),"down")
		b.send_finger(7,Vector2(1080,y),"drag")
		b.send_finger(7,Vector2(1080,y),"up")
	tap(b,Vector2(1060,714))
	await wait(b)
	assert(F.data(g).has("first") and g.story.sites.B==old_day and g.story.stamps==6 and g.stock("bread")==saved_bread)
	press(b,"翻看拓片")
	await b.capture("proof_legacy")
	tap(b,Vector2(1060,714))
	await wait(b)
	assert(b.page==7)
	print("WORKSHOP_OK prior recipe, real inventory, alternate letter, daily bread only, legacy credit")
	b.close()
	b.get_tree().quit()
