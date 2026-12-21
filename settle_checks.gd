extends RefCounted
# QA uses a dedicated farm, never a player's slot.
func settle(b,n=4):
	for j in n:await b.get_tree().process_frame

func touch(b,point):
	b.send_finger(1,point,"down")
	b.send_finger(1,point,"up")

func run(b):
	if not OS.has_feature("editor"):return
	var g=b.game
	g.save_path="user://qa_two_rooms_108.json"
	g.sounds.enabled=false
	g.mobile_ui=true
	g.bay.teleport("A")
	g.story.m=1
	g.story.choices=[1]
	g.cargo=0
	g.story.wet=false
	g.update_tip()
	g.update_camera(1.)
	await settle(b,10)
	for t in 2:
		var hit=g.journal.guide_rect
		assert(hit.has_area())
		assert(g.journal.hit(hit.get_center())==17)
		touch(b,hit.get_center())
		for j in 130:
			g._process(.044)
			if not g.task and g.busy<=0:break
		assert(not g.locked)
		await settle(b,5)
	assert(g.story.wet and g.cargo>0 and g.journal.hit(Vector2(831,60))==22)
	g.story.m=2
	g.story.choices=[1,0]
	b.walk_resident(3)
	b.walk_to_next_room()
	assert(g.bay.resident_near(3))
	var file=g.save_path
	g.save_path="user://no_folder_test21/rollback.json"
	g.story.m=2
	var bread=g.stock("bread")
	var cargo=g.cargo
	b.choose(1)
	assert(g.stock("bread")==bread and g.cargo==cargo and g.story.m==2)
	g.save_path=file
	b.choose(0)
	b.walk_to_next_room()
	b.offer_loaf(2)
	assert(g.stock("bread")==bread+1 and g.cargo==cargo-1 and g.story.m==3)
	b.close()
	print("FIRST_STEPS_OK guide, story, rollback, bread inventory")
	b.entrances.walk(b,0)
	b.walk_to_next_room()
	await settle(b,10)
	var h=b.active
	assert(h and not h.bedroom and not h.home_decor.reset_on_load)
	for key in ["passage","photo","chest","stove","table","tv","bench"]:assert(h.home_decor.stops.has(key))
	b.use_home_furniture("chest")
	h.storage._select(0,"seed")
	h.storage._commit()
	h.storage._close()
	await settle(b,12)
	await b.capture("hall")
	var tomorrow=g.day+1
	for j in 3:
		h=b.active
		h._swap()
		await settle(b,12)
		var r=b.active
		assert(r.bedroom and not r.home_decor.reset_on_load and g.locked)
		for key in ["return_door","bed","desk","closet","bench"]:assert(r.home_decor.stops.has(key))
		if j==0:
			await b.capture("bed")
			b.use_home_furniture("sleep")
			r.bedtime.pick_job(-1)
			await settle(b)
			assert(g.day<tomorrow and b.active==r and not r._panel_open())
			b.use_home_furniture("sleep")
			g.save_path="user://no_folder_test21/rollback.json"
			r.bedtime.pick_job(3)
			await settle(b)
			assert(g.day<tomorrow and not r._panel_open())
			g.save_path=file
			b.use_home_furniture("sleep")
			r.bedtime.pick_job(3)
			await settle(b,16)
			assert(g.day==tomorrow and b.active==r and not r._panel_open())
			await b.capture("bed_wake")
		r._swap()
		await settle(b,10)
		assert(not b.active.bedroom and b.active.cam.current and g.locked)
	b.active._exit()
	await settle(b)
	assert(not g.locked and g.cam.current)
	g.restore()
	assert(g.day==tomorrow and g.story.chest.seed==1)
	print("TWO_ROOMS_OK 3 returns, chest, cancel, failed save, waking, reload")
	b.get_tree().quit()
