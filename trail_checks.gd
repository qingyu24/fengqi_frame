extends RefCounted
# Test the arrow by feeding player-sized steps through the same terrain
# and neighbour collisions as the stick. The pin must never move an idle
# player or open a door, conversation or fishing screen on its own.
func _step(g):
	var bay=g.bay
	var v=(bay.trail.node-bay.xz(g.hero.position)).limit_length(.17)
	g.hero.position=bay.manual(Vector3(v.x,0,v.y))
	g.dst=g.hero.position
	bay.sync(.04)
	assert(not g.locked and bay.route.is_empty())
	assert(bay.can_walk(bay.xz(g.hero.position)))

func _follow(g):
	for i in 600:
		if not g.bay.guiding() or g.bay.trail.arrived:return
		_step(g)
	assert(false,"No arrival at "+g.bay.trail.focus.title)

func _doors(b):
	var g=b.game
	var bay=g.bay
	for pair in [["D",9],["I",10],["C",0]]:
		bay.teleport(pair[0])
		var p=bay.doors[pair[1]]
		assert(bay.mark_point(p))
		_follow(g)
		g.update_camera(1.)
		await b.capture("approach_"+p.room)
		assert(bay.trail.arrived and bay.at_point(p) and not g.locked)
		var doorstep=g.hero.position
		bay.trigger(34)
		assert(g.locked and b.active.room_id==p.room and not bay.guiding())
		b.active._exit()
		for i in 3:await b.get_tree().process_frame
		assert(not g.locked and g.hero.position.is_equal_approx(doorstep))
		assert(bay.at_point(p))
	print("TRAIL_THRESHOLD_OK port, kiln, home, doors require input and return outside")

func _retarget(b):
	var g=b.game
	var bay=g.bay
	bay.teleport("A")
	bay.walk_region("C")
	assert(not bay.route.is_empty())
	b.open_page(1)
	var atlas=b.root.get_child(-1)
	atlas._choose("D")
	atlas._go("walk")
	var before=g.hero.position
	assert(bay.trail.focus.zone=="D" and bay.route.is_empty() and bay.pending.is_empty())
	b.open_page(1)
	atlas=b.root.get_child(-1)
	atlas._choose("E")
	atlas._go("close")
	assert(bay.trail.focus.zone=="D")
	b.open_page(1)
	atlas=b.root.get_child(-1)
	atlas._go("quick")
	assert(not bay.guiding())
	for i in 10:g._process(.04)
	assert(before==g.hero.position and bay.route.is_empty())
	# A resident changes shifts after the map closes. Follow the person,
	# not a stale coordinate, and never hand over the parcel automatically.
	g.story.delivery={"state":"carrying","person":11,"baked":g.day}
	g.clock=10.03
	bay.sync(.01)
	b.open_page(1)
	atlas=b.root.get_child(-1)
	assert(atlas._show_errand() and atlas.errand.resident==11)
	atlas._go("walk")
	var old=bay.world_point(bay.trail.focus)
	g.clock=10.14
	for i in 40:bay.sync(.05)
	assert(bay.world_point(bay.trail.focus).distance_to(old)>1.)
	assert(before==g.hero.position and not g.locked)
	_follow(g)
	assert(bay.trail.arrived and bay.resident_near(11))
	assert(g.story.m==2 and b.parcel_person()==11)
	bay.unmark()
	g.story.delivery=false
	print("TRAIL_RETARGET_OK map cancel, replace, old path remains stopped, moving recipient")

func run(b):
	if not OS.has_feature("editor"):return
	var g=b.game
	var bay=g.bay
	g.sounds.enabled=false
	g.mobile_ui=true
	g.save_path="user://qa_trail22.json"
	g.story.controls="stick"
	g.story.minimal=true
	g.story.choices=[1,0]
	g.story.m=2
	g.cargo=1
	g.story.wet=true
	bay.teleport("A")
	b.open_page(1)
	var atlas=b.root.get_child(-1)
	assert(atlas.chosen=="B" and atlas._show_errand())
	await b.capture("atlas")
	var origin=g.hero.position
	atlas._go("walk")
	assert(bay.guiding() and bay.trail.focus==bay.doors[3])
	for i in 25:g._process(.04)
	assert(origin==g.hero.position and bay.route.is_empty() and not g.locked)
	await b.capture("east")
	for i in 44:_step(g)
	g.update_camera(1.)
	await b.capture("east2")
	_follow(g)
	g.update_camera(1.)
	await b.capture("door")
	assert(bay.trail.arrived and bay.at_point(bay.doors[3]))
	assert(bay.hit(Vector2(765,57))==34)
	origin=g.hero.position
	bay.trigger(31)
	assert(bay.guiding() and not bay.trail.arrived and origin==g.hero.position)
	g.update_camera(1.)
	await b.capture("return")
	_follow(g)
	g.update_camera(1.)
	await b.capture("home")
	assert(bay.trail.arrived and bay.at_point(bay.doors[0]))
	bay.trigger(35)
	assert(not bay.guiding())
	print("TRAIL_ATLAS_OK bakery and home, no automatic movement or activation")
	var journeys=0
	for k in bay.PLACES:
		for v in bay.PLACES:
			if k==v:continue
			bay.teleport(k)
			assert(bay.mark_region(v))
			_follow(g)
			assert(bay.active==v)
			journeys+=1
	print("TRAIL_ROADS_OK ",journeys," journeys")
	for v in ["B","C","D","E","F","G","H","I"]:
		bay.teleport("A")
		assert(bay.mark_site(v))
		_follow(g)
		assert(bay.at_site(v))
	for p in bay.doors:
		bay.teleport("A")
		assert(bay.mark_point(p))
		_follow(g)
		assert(bay.at_point(p))
	for i in 4:
		bay.teleport("A")
		assert(bay.mark_fishing(i))
		_follow(g)
		assert(bay.trail.arrived)
	for i in 12:
		bay.teleport("A")
		assert(bay.mark_resident(i))
		_follow(g)
		assert(bay.trail.arrived)
	print("TRAIL_DESTINATIONS_OK 8 sites, 13 doors, 4 piers, 12 residents")
	await _doors(b)
	_retarget(b)
	bay.teleport("A")
	assert(bay.mark_water(Vector2(23.,-14.7)))
	_follow(g)
	assert(bay.trail.arrived and not g.locked)
	bay.trigger(34)
	assert(g.locked and b.active.location.name=="钟岬静湖")
	print("TRAIL_BANK_OK ",b.active.location.name)
	b.get_tree().quit()
