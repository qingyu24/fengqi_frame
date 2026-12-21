extends RefCounted
const A=preload("res://heron_album.gd")
func tap(b,v):
	b.send_finger(1,v,"down")
	b.send_finger(1,v,"up")
func run(b):
	if not OS.has_feature("editor"):return
	var g=b.game
	var tree=g.get_tree()
	g.save_path="user://qa_egret_19.json"
	g.mobile_ui=true
	g.sounds.enabled=false
	g.bay.teleport("A")
	g.day=1
	g.story.erase("egret")
	g.story.erase("tide_sent")
	g.story.erase("life")
	g.story.controls="stick"
	assert(A.available(g,0) and not A.available(g,1))
	b.port_log.show_log(b)
	await b.capture("paper")
	tap(b,Vector2(692,114))
	await b.capture("letter")
	for k in [0,1,2,2]:
		var again=A.count(g)==3
		var old_stamps=int(g.story.stamps)
		if not again:tap(b,Vector2(274+359*k,580))
		else:A.visit(b,k)
		b.walk_to_next_room()
		print("VISIT ",k," ",g.locked," ",g.info)
		var p=b.active
		assert(p!=null and p.live_bank and p.spot==k)
		p.set_process(false)
		var album=p.shore.album
		for i in 18:p._process(.04)
		print("AT ",p.location.name," k ",k," bird ",album.bird)
		if k==1:
			assert(not album.bird)
			b.test_cast(1,true)
			for i in 29:p._process(.04)
			assert(album.bird and A.available(g,1))
		if k==2 and not again:
			assert(not album.bird)
			b.test_cast(1,false)
			p._close()
			for i in 4:await tree.process_frame
			g.update_camera(1.)
			b.port_log.show_log(b)
			var file=g.save_path
			g.save_path="user://no_dir_egret/unwritable.json"
			b.port_log.send_report(b)
			assert(not A.available(g,2) and A.invitation(g,2)==0)
			g.save_path=file
			b.port_log.send_report(b)
			assert(not A.available(g,2) and A.invitation(g,2)==g.day+1)
			await b.capture("reply")
			b.close()
			g.day+=1
			g.save_game()
			g.restore()
			g.bay.sync(0.)
			assert(A.available(g,2))
			assert(g.bay.walk_water(A.TARGETS[2]))
			b.walk_to_next_room()
			p=b.active
			p.set_process(false)
			album=p.shore.album
			for i in 18:p._process(.04)
		assert(album.bird)
		await b.capture("see"+str(k))
		tap(b,Vector2(917,126))
		assert(album.mode)
		for i in 20:p._process(.04)
		if k>0:
			await b.capture("wait"+str(k))
			tap(b,Vector2(1069,721))
			assert(not album.shot)
			for i in 100:
				p._process(.04)
				if album.valid:break
			for i in (14 if k==1 else 36):p._process(.04)
		assert(album.valid)
		await b.capture("view"+str(k))
		tap(b,Vector2(1069,721))
		assert(album.shot and album.shot.get_width()==480)
		await b.capture("review"+str(k))
		if k==0:
			var file=g.save_path
			g.save_path="user://no_dir_egret/unwritable.json"
			tap(b,Vector2(1069,721))
			assert(album.shot and not A.count(g))
			g.save_path=file
		tap(b,Vector2(1069,721))
		assert(not album.mode and A.count(g)==k+1)
		if k==2:assert(int(g.story.stamps)==old_stamps+(0 if again else 3))
		for i in 16:p._process(.04)
		assert(not album.shot)
		p._close()
		for i in 3:await tree.process_frame
		assert(not g.angling_here)
		g.update_camera(1.)
		g.restore()
		assert(A.count(g)==k+1 and A.image_of(g.story.egret[str(k)]))
		print("SAVED ",k," bytes ",g.story.egret[str(k)].frame.length()," repeat ",again)
		g.day+=1
		# Simulate the world refresh normally performed by sleeping.
		g.bay.sync(0.)
		A.page(b)
		await b.capture("book"+str(k))
	b.close()
	g.bay.teleport("A")
	for door in b.entrances.list:
		if door.room!="home":continue
		g.bay.interact(door)
		b.walk_to_next_room()
		assert(b.active.room_id=="home")
		await b.capture("wall")
		b.use_home_furniture("photo")
		var family=b.active.family
		var original=family.mounted
		assert(family.prints.size()==3 and family.page==-1)
		await b.capture("prints")
		tap(b,Vector2(1028,493))
		assert(family.page==0)
		await tree.process_frame
		await tree.process_frame
		tap(b,Vector2(1105,543))
		assert(family.page==1)
		await b.capture("framed")
		family._close()
		assert(family.page==-1 and family.visible and family.mounted==original)
		family._close()
		assert(not family.visible)
		print("HOME_PRINTS_OK 3 mementos, read note, existing portrait preserved")
		break
	print("EGRET_OK habitat, live shutter, rollback, next day, reload, one-time award")
	tree.quit()
