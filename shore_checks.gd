extends RefCounted
# Runs against a fresh QA slot in the editor. No taps are sent to a user's game.
func tap(b,v):
	b.send_finger(4,v,"down")
	b.send_finger(4,v,"up")

func run(b):
	if not OS.has_feature("editor"):return
	var g=b.game
	var tree=b.get_tree()
	g.sounds.enabled=false
	g.mobile_ui=true
	g.save_path="user://qa_angler18.json"
	g.bay.teleport("A")
	g.story.controls="stick"
	for pos in [Vector2(5.39,-1.15),Vector2(-9.5,1.5),Vector2(8.65,-1.25)]:
		g.hero.position=g.bay.flat(pos)
		g.dst=g.hero.position
		g.bay.sync(.01)
		g.update_camera(1.)
		await b.capture("bridge" if pos.x>7. else ("east" if pos.x>0. else "west"))
		for sign in g.bay.signs:
			if sign[1] is String:assert(not sign[0].grow(-5).intersects(g.bay.clear_sight))
	g.bay.teleport("A")
	b.open_page(1)
	var a=b.root.get_child(-1)
	await b.capture("map")
	var water=Vector2(23.,-14.7)
	var pt=a._xy(water)
	print("HIT ",a._hit(pt))
	assert(a._hit(pt)=="bank")
	tap(b,pt)
	assert(not a.shore.is_empty() and a.shore.spot==1)
	await b.capture("plot")
	tap(b,Vector2(826,717))
	assert(not g.locked and g.bay.guiding() and g.bay.trail.focus.target=="bank")
	b.walk_to_next_room()
	var p=b.active
	p.set_process(false)
	if p.live_bank:
		for i in 16:p._process(.04)
	var s=p.sport
	assert(p.location.name=="钟岬静湖" and s.spot==1)
	print("ATLAS_OK",p.location)
	var at=g.hero.position
	await b.capture("lake")
	tap(b,Vector2(1161,124))
	assert(p.shore.top_view)
	for i in 20:p._process(.04)
	await b.capture("top")
	for uv in [Vector2(.07,.86),Vector2(.67,.12),Vector2(.28,.48)]:
		assert(p.angler.at(p.angler.project(uv)).distance_to(uv)<.001)
	tap(b,Vector2(1161,124))
	assert(not p.shore.top_view)
	for i in 20:p._process(.04)
	tap(b,Vector2(740,680))
	assert(s.bait==2)
	var f=s.schools[2]
	var goal=Vector2(.505+.402*sin(f.offset+(s.time+.66)*f.speed),f.pos.y)
	b.send_finger(1,p.angler.project(Vector2(.55,.72)),"down")
	b.send_finger(1,p.angler.project(goal),"drag")
	b.send_finger(1,p.angler.project(goal),"up")
	assert(goal.distance_to(s.aim)<.002)
	await b.capture("aim")
	assert(p.live_bank)
	var start=Vector2(1072,683)
	b.send_finger(3,start,"down")
	b.send_finger(3,start+Vector2(-64,-46),"drag")
	assert(p.thumb_cast and s.aim.distance_to(goal)>.09)
	b.send_finger(1,start,"down")
	b.send_finger(1,start,"up")
	assert(p.phase=="idle" and p.thumb_cast)
	await b.capture("thumb")
	b.send_finger(3,Vector2(315,704),"drag")
	b.send_finger(3,Vector2(315,704),"up")
	assert(s.aim.distance_to(goal)<.002 and p.phase=="idle")
	b.send_finger(2,start,"down")
	b.send_finger(2,start+Vector2(45,-21),"drag")
	b.send_finger(2,start,"cancel")
	assert(s.aim.distance_to(goal)<.002 and p.phase=="idle")
	b.send_finger(2,start,"down")
	p._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(not p.thumb_cast and p.phase=="idle")
	s.aim=goal+Vector2(.08,.12)
	b.send_finger(2,start,"down")
	b.send_finger(2,start-Vector2(.08,.12)*Vector2(205.,157.),"drag")
	b.send_finger(2,start,"up")
	assert(s.aim.distance_to(goal)<.002)
	print("THUMB_OK direct, relative aim, second finger, slide cancel, interrupted, cast")
	assert(p.phase=="wait")
	for i in 10:p._process(.041)
	await b.capture("cast")
	var first=true
	for i in 200:
		p._process(.04)
		if first and s.nibble>.6:
			first=false
			await b.capture("nibble")
		if p.phase!="wait":break
	assert(p.phase=="bite" and s.target==2)
	await b.capture("bite")
	var button=Vector2(1102,672)
	b.send_finger(5,button,"down")
	assert(p.phase=="fight" and s.reeling)
	b.send_finger(6,button,"down")
	b.send_finger(6,button,"up")
	assert(s.reeling)
	for frame in 14:p._process(.04)
	await b.capture("pull")
	b.send_finger(5,button,"cancel")
	assert(not s.reeling)
	tap(b,Vector2(1138,44))
	assert(p.paused)
	var before=s.stress
	p._process(.4)
	assert(s.stress==before)
	await b.capture("pause")
	tap(b,Vector2(636,423))
	assert(not p.paused)
	first=true
	for i in 650:
		var held=s.stress<.61 and not s.rush
		if held!=s.reeling:b.send_finger(5,button,"down" if held else "up")
		p._process(.04)
		if first and s.rush:
			first=false
			await b.capture("rush")
			if not s.reeling:b.send_finger(5,button,"down")
			var delta=-Vector2(91,0)*s.dart
			b.send_finger(5,button+delta,"drag")
			b.send_finger(5,button+delta,"up")
			assert(s.sweep_count==1 and not s.sweep(s.dart) and not s.reeling)
			p._process(.04)
			await b.capture("sweep")
		if p.phase!="fight":break
	print("ARRIVAL ",p.phase," ",p.last_species," ",g.stock("fish")," ",s.progress," ",p.toast)
	assert(p.phase=="landed" and p.last_species==5 and g.stock("fish")==0)
	for i in 23:p._process(.04)
	await b.capture("land")
	var file=g.save_path
	g.save_path="user://nonexistent_18/catch.json"
	tap(b,Vector2(958,609))
	assert(p.phase=="landed" and not g.story.life.has("banks") and g.stock("fish")==0 and p._left()==3)
	g.save_path=file
	tap(b,Vector2(958,609))
	assert(p.phase=="idle" and g.stock("fish")==1 and p._left()==2)
	tap(b,Vector2(958,609))
	assert(g.stock("fish")==1 and g.story.life.last_catch.sweeps==1)
	await b.capture("kept")
	print("ANGLER_INPUT_OK aim, lure, pointer ownership, cancel, pause, reel, rush, land, save retry")
	b.test_cast(0,false)
	b.test_cast(1,false)
	assert(p._left()==0)
	b.test_cast(1,true)
	assert(g.stock("fish")==3 and p._left()==0 and g.story.life.counts[1]==4)
	p._close()
	await tree.process_frame
	await tree.process_frame
	assert(at.distance_to(g.hero.position)<.01)
	g.restore()
	assert(g.story.life.kept[1]==3 and g.story.life.banks.size()==1)
	g.bay.teleport("A")
	b.open_page(1)
	a=b.root.get_child(-1)
	await b.capture("saved")
	tap(b,Vector2(485,59))
	await b.capture("history")
	assert(a.shore.name=="钟岬静湖" and a.shore.water.distance_to(water)<.001)
	tap(b,Vector2(826,717))
	b.walk_to_next_room()
	assert(at.distance_to(g.hero.position)<.01 and b.active._left()==0)
	p=b.active
	p.set_process(false)
	if p.live_bank:
		for i in 16:p._process(.04)
	await b.capture("full")
	tap(b,Vector2(734,46))
	assert(not p.life.assist)
	p.tap_delay=0.
	p._perform("cast")
	for i in 320:p._process(.04)
	assert(p.phase=="idle" and g.stock("fish")==3)
	print("ANGLER_REPEAT_OK released fourth catch, real repeat bank, saved quota, missed fish")
	await b.capture("miss")
	p._close()
	await tree.process_frame
	await tree.process_frame
	g.clock=20.2
	g._process(.01)
	assert(g.bay.walk_water(Vector2(51.65,30.84)))
	b.walk_to_next_room()
	g.mobile_ui=true
	for i in 18:b.active._process(.04)
	await b.capture("moon")
	b.active._close()
	await tree.process_frame
	await tree.process_frame
	tree.quit()
