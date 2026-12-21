extends RefCounted

func settle(b,n=5):
	for tick in n:await b.get_tree().process_frame

func run(b):
	if not OS.has_feature("editor"):return
	var g=b.game
	var bay=g.bay
	var file="user://walk22_qa.json"
	g.save_path=file
	g.mobile_ui=true
	g.story.minimal=true
	g.sounds.enabled=false
	g.story.controls="stick"
	await settle(b,12)
	g.trigger(22)
	await b.capture("contract")
	b.choose(1)
	b.open_page(0)
	await b.capture("letter")
	b.close()
	g.act(Vector3(-3,0,0))
	g.act(Vector3(-2,0,0))
	assert(g.cargo and g.story.wet)
	b.open_page(0)
	b.choose(0)
	await b.capture("tag")
	assert(g.story.m==2)
	var where=g.hero.position
	b.story_mark()
	for i in 42:g._process(.04)
	assert(g.hero.position==where and bay.guiding() and bay.route.is_empty())
	g.update_camera(1.)
	await b.capture("way")
	for key in [4,5,6,14]:
		b.open_page(key)
		assert(bay.guiding() and not g.locked and bay.route.is_empty() and g.hero.position==where)
	b.back_home()
	assert(bay.guiding() and bay.trail.focus.room=="home" and g.hero.position==where)
	bay.unmark()
	b.choose(1)
	assert(g.story.m==2 and g.cargo==1 and b.parcel_person()==-1)
	var snapshot=g.market_snapshot()
	for j in [1,0]:
		g.market_restore(snapshot.duplicate(true))
		bay.teleport("A")
		if j==0:
			bay.letters.find_page(1)
			b.walk_to_next_room()
			assert(g.story.scraps.has("1"))
			b.close()
		b.story_mark()
		b.walk_to_next_room()
		var h=b.active
		assert(h and h.room_id=="oven")
		await settle(b,12)
		await b.capture("bakery")
		b.use_home_furniture("baker")
		assert(h._panel_open() and b.layer==83)
		await b.capture("bake"+str(j))
		b.close()
		assert(g.locked and not h._panel_open() and b.layer==35)
		g.save_path="user://missing_path_22/slot.json"
		b.use_home_furniture("baker")
		b.choose(j)
		assert(g.cargo==1 and g.stock("bread")==1 and b.parcel_person()==-1)
		g.save_path=file
		b.use_home_furniture("baker")
		b.choose(j)
		var id=[2,11][j]
		assert(g.cargo==0 and g.stock("bread")==2 and b.parcel_person()==id and g.story.m==2)
		assert(not b.WALK.bake(b,j) and not b.WALK.give(b,3))
		h._exit()
		await settle(b,5)
		bay.unmark()
		g.restore()
		print("RELOAD_PARCEL ",g.story.delivery," ",b.parcel_person()," ",g.cargo," ",g.stock("bread"))
		assert(b.parcel_person()==id and g.cargo==0 and g.stock("bread")==2)
		b.open_page(15)
		await b.capture("parcel")
		b.close()
		if j==1:
			g.command(2)
			assert(b.parcel_person()==id)
		b.story_mark()
		b.walk_to_next_room()
		assert(g.locked and g.bay.resident_near(id))
		await settle(b,12)
		await b.capture("offer"+str(j))
		g.save_path="user://missing_path_22/slot.json"
		assert(not b.WALK.give(b,id))
		assert(b.parcel_person()==id and g.story.m==2)
		g.save_path=file
		b.offer_loaf(id)
		assert(not b.WALK.give(b,id))
		g.restore()
		assert(g.story.m==3 and g.story.choices[2]==j and g.story.sleep_until==g.day+1 and b.parcel_person()==-1)
		await b.capture("cue"+str(j))
		var start=g.hero.position
		b.back_home()
		for tick in 25:g._process(.04)
		assert(g.hero.position==start and bay.guiding() and bay.route.is_empty())
		b.open_page(19)
		b.field_result(9)
		assert(g.story.sleep_until==g.day+1 and bay.guiding())
		b.walk_to_next_room()
		assert(b.active.room_id=="home")
		b.active._exit()
		await settle(b)
		g.command(2)
		assert(g.story.sleep_until==g.day)
	print("LOAF_OK two destinations, detour, no remote actions, abort, reload, sleep, rollback on both transfers")
	b.open_page(0)
	await b.capture("reply")
	b.story_mark()
	b.walk_to_next_room()
	assert(bay.at_site("C") and b.active.bird)
	var a=b.active
	a.set_process(false)
	a.record()
	assert(not g.story.sites.has("C"))
	for frame in 42:a._process(.04)
	await b.capture("watch")
	a.depart()
	await settle(b)
	assert(g.hero.visible and not g.locked and not g.story.sites.has("C"))
	b.open_page(14)
	a=b.active
	a.set_process(false)
	for frame in 110:
		a._process(.04)
		if a.can_record() and a.bird._meal>1.28:break
	assert(a.can_record())
	await settle(b,8)
	await b.capture("minnow")
	var stamps=g.story.stamps
	var herbs=g.stock("herb")
	g.save_path="user://missing_path_22/watch.json"
	a.record()
	assert(stamps==g.story.stamps and not g.story.sites.has("C"))
	g.save_path=file
	a.wait=0
	a.record()
	a.record()
	assert(g.story.stamps==stamps+1 and g.stock("herb")==herbs+2)
	a.depart(true)
	assert(g.hero.visible and not is_instance_valid(b.active))
	await b.capture("proof")
	b.choose(1)
	assert(g.story.m==4)
	b.close()
	b.open_page(14)
	assert(b.active==null and g.story.stamps==stamps+1)
	b.close()
	var image=Image.create(48,32,false,Image.FORMAT_RGB8)
	image.fill(Color.BLUE)
	g.story.egret={"0":{"frame":Marshalls.raw_to_base64(image.save_jpg_to_buffer())}}
	g.story.sites.erase("C")
	b.open_page(14)
	assert(b.active.has_picture(g))
	b.active.submit(true)
	assert(g.story.reed_watch.source=="溪边照片")
	b.active.depart()
	await settle(b)
	print("REEDS_OK live bird, early and late, restore camera, archived photo, rollback, no double reward")
	g.market_restore(snapshot.duplicate(true))
	bay.teleport("A")
	g.story.delivery={"state":"carrying","person":2,"baked":g.day}
	g.story.teatime={"guest":2,"day":g.day,"state":"invited"}
	bay.refresh_tea()
	b.story_mark()
	assert(bay.guiding() and bay.trail.focus.room=="home")
	b.walk_to_next_room()
	await settle(b)
	var room=b.active
	assert(room.visitor.index==2)
	room.talk_guest()
	assert(b.layer==83 and b.WALK.guest_here(b,2))
	b.offer_loaf(2)
	assert(g.story.m==3 and g.story.delivery.state=="given")
	b.tea_first()
	assert(room._panel_open() and b.layer==35)
	room.hud.get_child(-1).finish()
	await settle(b)
	room._exit()
	await settle(b)
	assert(not g.locked)
	print("TABLE_PARCEL_OK actual living room visitor, gift then tea")
	g.get_tree().quit()
