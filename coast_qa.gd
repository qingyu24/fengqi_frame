extends RefCounted
const LIST=[
Vector2(8.8,-5.2),Vector2(8.73,.93),Vector2(8.54,4.9),
Vector2(-5.3,-16.73),Vector2(5.23,-16.79),Vector2(1.2,-30.88),
Vector2(25.45,15.82),Vector2(27.7,19.03),Vector2(23.,-14.7),
Vector2(-15.,.3),Vector2(4.,32.),Vector2(27.25,-32.08),
Vector2(63.,-15.),Vector2(47.96,16.12),Vector2(51.65,30.84)]
func touch(b,pt):
	b.send_finger(11,pt,"down")
	b.send_finger(11,pt,"up")
func leave(b):
	var tree=b.get_tree()
	for i in 3:await tree.process_frame
	assert(b.active.live_bank)
	assert(not b.active.location.is_empty() and b.active.location.origin==b.game.bay.xz(b.game.hero.position))
	assert(b.active.sport.aim==b.active.location.aim)
	var at=b.game.hero.position
	var ctx=b.active.location.duplicate()
	print("leaving ",ctx.name," at ",at," aim ",ctx.aim)
	touch(b,Vector2(1138,43))
	for i in 3:await tree.process_frame
	assert(not b.game.locked and b.game.hero.position==at)
	assert(not b.game.bay.near_water().is_empty())
func run(b):
	if not OS.has_feature("editor"):return
	var g=b.game
	var tree=g.get_tree()
	g.save_path="user://qa_coast_integration18.json"
	g.mobile_ui=true
	g.sounds.enabled=false
	g.story.controls="stick"
	var bay=g.bay
	var c=bay.coast
	for area in bay.PLACES:
		if area!="A":bay.district(area)
	bay.teleport("A")
	for n in bay.residents.all:
		if not n.built:bay.residents._build(bay,n)
	# Like towns and residents, the east picnic ground is loaded on first
	# approach and retained. Visit it once before measuring bank lifetime.
	for f in 10:await tree.process_frame
	var before_hill=Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	for attempt in 2:
		g.hero.position=bay.flat(bay.outing.SPOT)
		g.dst=g.hero.position
		bay.sync(.04)
		assert(is_instance_valid(bay.outing.bluff))
		bay.teleport("A")
		for f in 10:await tree.process_frame
		var nodes=Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
		if attempt==0:
			print("Before first visit ",before_hill," after ",nodes)
			before_hill=nodes
		else:assert(nodes==before_hill)
	var names={}
	var samples=[]
	for spot in LIST:
		assert(bay.walk_water(spot))
		b.walk_to_next_room()
		assert(g.locked and b.active.location.water==spot)
		names[b.active.location.name]=true
		await leave(b)
		samples.append(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	print("ALL_SHORE_SCENES_OK ",names)
	for i in 4:
		assert(bay.walk_fishing(i))
		b.walk_to_next_room()
		assert(g.locked and b.active.spot==(i if i<3 else 0))
		await leave(b)
	assert(samples.max()==samples.min() and Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)==0)
	print("ALL_PIERS_OK ",samples," orphans ",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	bay.teleport("A")
	g.hero.position=bay.flat(Vector2(-9.5,1.5))
	g.dst=g.hero.position
	bay.sync(.01)
	g.update_camera(1.)
	for i in 8:await tree.process_frame
	var pt=g.cam.label_at(Vector3(-16.8,c.SEA,1.56))
	touch(b,pt)
	assert(not g.locked and bay.guiding() and bay.trail.focus.target=="bank")
	b.walk_to_next_room()
	assert(g.locked and b.active.location.name=="西风崖")
	await leave(b)
	g.update_camera(1.)
	for i in 6:await tree.process_frame
	touch(b,bay.cast_rect.get_center())
	assert(g.locked and b.active.location.name=="西风崖")
	await leave(b)
	print("REOPEN_OK")
	g.story.life={"catch_day":g.day,"counts":[3,2,0],"records":{"2":[1,26]},"rod":0}
	assert(g.save_game())
	g.restore()
	b.open_fishing(0)
	var panel=b.active
	panel.set_process(false)
	assert(panel._left()==0 and panel.life.records["2"]==[1,26])
	b.test_cast(0,true)
	assert(panel._left()==0 and g.stock("fish")==0)
	panel._close()
	for i in 3:await tree.process_frame
	g.day+=1
	b.open_fishing(0)
	panel=b.active
	panel.set_process(false)
	assert(panel._left()==3 and panel.life.counts[0]==0 and b.port_log.species(g)==2)
	var s=panel.sport
	key(b,KEY_2,true)
	key(b,KEY_2,false)
	assert(s.bait==1)
	s.aim=Vector2(.262,.62)
	key(b,KEY_RIGHT,true)
	key(b,KEY_RIGHT,false)
	assert(s.aim.x>.31)
	var f=s.schools[1]
	s.aim=Vector2(.505+.402*sin(f.offset+(s.time+.66)*f.speed),f.pos.y)
	key(b,KEY_SPACE,true)
	key(b,KEY_SPACE,false)
	assert(s.phase=="wait")
	for i in 180:
		panel._process(.04)
		if s.phase=="bite":break
	assert(s.phase=="bite")
	key(b,KEY_SPACE,true)
	assert(s.phase=="fight" and s.reeling)
	panel._notification(Control.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(panel.paused and not s.reeling)
	key(b,KEY_SPACE,false)
	key(b,KEY_ESCAPE,true)
	assert(not panel.paused)
	for frame in 700:
		var hold=not s.rush and s.stress<.54
		if hold!=s.reeling:key(b,KEY_SPACE,hold)
		panel._process(.04)
		if panel.phase=="landed":break
	key(b,KEY_SPACE,false)
	assert(panel.phase=="landed")
	for j in 23:panel._process(.04)
	key(b,KEY_ENTER,true)
	key(b,KEY_ENTER,false)
	assert(g.stock("fish")==1 and panel._left()==2)
	print("LEGACY_ANGLING_KEYS_OK catch, day, records, arrows, space, focus, enter")
	tree.quit()


func key(b,k,down):
	var event=InputEventKey.new()
	event.keycode=k
	event.pressed=down
	b.get_viewport().push_input(event,true)
