extends RefCounted
const D=preload("res://yard_log.gd")
var g
var b
var bay
var slot="user://qa_flock_%d.json"%OS.get_process_id()
var bad="user://no_yard_%d/none.json"%OS.get_process_id()
func frames(n=3):
	for i in n:await g.get_tree().process_frame
func tap(c,key):
	assert(c.zones.has(key))
	var pos=c.zones[key].get_center()
	b.send_finger(3,pos,"down")
	b.send_finger(3,pos,"up")
func place(here):
	g.hero.position=bay.flat(here)
	g.dst=g.hero.position
	bay.sync(.03)
	g.update_camera(1.)
func run(book):
	if not OS.has_feature("editor"):return
	b=book
	g=b.game
	bay=g.bay
	g.sounds.enabled=false
	g.set_process(false)
	g.mobile_ui=true
	g.save_path=slot
	g.story.m=3
	g.story.choices=[0,0,0]
	g.day=6
	g.story.life={"birds":[{"owned":true,"fed":1,"pet":1,"eggs":2,"love":3},false,{"owned":true,"fed":4,"pet":0,"love":9},"oops"],"outing_bird":{"day":6,"bird":2.5}}
	var r=D.settle(g)
	assert(r.size()==4 and r[0].eggs==4 and r[2].eggs==2 and r[1].owned==false and r[3].owned==false)
	assert(D.leader(g)==-1)
	for n in 6:D.settle(g)
	assert(r[0].eggs==4 and r[2].eggs==2 and r[0].fed==0)
	print("FLOCK_LEGACY_OK 4 records, mixed bad data, missed days and one-time settlement")
	g.gold=500
	g.story.life={}
	g.story.m=1
	g.story.choices=[0]
	g.cargo=1
	g.seeds=4
	r=D.settle(g)
	bay.teleport("A")
	await frames()
	assert(g.flock.actors[0].visible and (not g.flock.actors[2] or not g.flock.actors[2].visible))
	place(Vector2(-4.63,1.7))
	assert(g.hand_action()=="照料")
	g.tend_here()
	await frames()
	var c=b.active
	assert(g.locked and c.tab=="coop" and c.index==0)
	assert(not D.go(g,0))
	var at=c.zones.pat.get_center()
	b.send_finger(4,at,"down")
	b.send_finger(5,at,"down")
	b.send_finger(5,at,"up")
	b.send_finger(4,at,"cancel")
	assert(r[0].love==0)
	tap(c,"pat")
	assert(r[0].love==1)
	await frames(7)
	tap(c,"pat")
	assert(r[0].love==1)
	c._perform("meal2")
	c._perform("feed")
	assert(r[0].fed==0 and g.cargo==1)
	var p=c.zones.meal0.get_center()
	b.send_finger(2,p,"down")
	b.send_finger(2,at,"drag")
	c._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	b.send_finger(2,at,"up")
	assert(g.seeds==4 and r[0].fed==0)
	b.send_finger(2,p,"down")
	b.send_finger(2,at,"drag")
	b.send_finger(2,at,"up")
	assert(g.seeds==3 and r[0].fed==g.day)
	await frames(7)
	c._perform("feed")
	assert(g.seeds==3)
	print("FLOCK_CARE_OK right hand, cancel, second touch, pet, reserved carrot, lost focus and drag feed")
	for j in range(1,4):
		c._perform("bird"+str(j))
		await frames()
		var gold=g.gold
		g.save_path=bad
		c._perform("adopt")
		g.save_path=slot
		assert(not c.life.birds[j].owned and g.gold==gold)
		c._perform("adopt")
		assert(c.life.birds[j].owned and g.gold==gold-(38 if j==1 else 72))
		await frames(7)
		c._perform("adopt")
		c._perform("pet")
		await frames(7)
		c._perform("feed")
		await frames(7)
		assert(c.life.birds[j].fed==6 and c.life.birds[j].love==1)
	assert(g.gold==318 and g.seeds==0)
	c._perform("craft")
	await frames()
	assert(c.yard.done and c.yard.view.render_target_update_mode==SubViewport.UPDATE_DISABLED)
	c._perform("coop")
	await frames()
	assert(not c.yard.done)
	c._close()
	await frames()
	assert(not g.locked)
	bay.sync(.03)
	for j in 4:assert(g.flock.actors[j].visible)
	print("FLOCK_HOME_OK 4 world actors, adoption prices, failed writes, single charge, switched tabs")
	g.story.m=3
	g.story.choices=[0,0,0]
	for j in 4:
		place(Vector2(-4.5,.9))
		g.day=6+j
		var rec=D.settle(g)
		rec[j].pet=g.day
		g.save_path=bad
		assert(not D.go(g,j) and D.leader(g)==-1)
		g.save_path=slot
		assert(D.go(g,j) and D.leader(g)==j)
		var dest=D.place(bay,j)
		assert(not D.collect(g,j))
		assert(bay.mark_point(dest) and bay.guiding() and bay.route.is_empty())
		assert(D.stop(g) and not bay.guiding() and D.leader(g)==-1)
		assert(D.go(g,j))
		place(bay.world_point(dest))
		assert(bay.at_point(dest))
		var n=g.stock(D.ITEMS[j])
		var story=g.story.duplicate(true)
		g.save_path=bad
		assert(not D.collect(g,j) and g.stock(D.ITEMS[j])==n and g.story==story)
		g.save_path=slot
		assert(not D.stop(g))
		var old=g.cam.transform
		var where=g.hero.position
		bay.activate(dest)
		await frames()
		var scene=b.street_chat
		assert(scene and scene.zones.has("present") and g.locked)
		tap(scene,"item")
		assert(g.stock(D.ITEMS[j])==n+D.COUNT[j] and D.found(g))
		assert(not D.collect(g,j))
		await frames()
		tap(scene,"again")
		await frames()
		assert(not g.locked and g.cam.transform==old and g.hero.position==where)
		g.restore()
		assert(D.leader(g)==j and D.found(g))
		assert(not D.collect(g,j))
	print("FLOCK_WALKS_OK four destinations, no remote pickup, camera restoration, return, saved flags and rollback")
	# Test ending the day while the companion is still at the pier.
	place(bay.world_point(D.place(bay,3)))
	var duck=g.flock.actors[3]
	var pier=duck.position
	assert(bay.xz(pier).distance_to(g.flock.HOME[3])>6.)
	g.story.life.birds[3].fed=g.day
	g.story.life.birds[3].pet=g.day
	g.story.life.birds[3].love=3
	var eggs=g.story.life.birds[3].eggs
	var before=g.story.duplicate(true)
	g.save_path=bad
	g.command(2)
	bay.sync(.03)
	assert(g.day==9 and before==g.story and duck.position.distance_to(pier)<.4)
	g.save_path=slot
	g.command(2)
	assert(g.day==10 and D.leader(g)==-1 and g.story.life.birds[3].eggs==eggs+3)
	bay.sync(.03)
	assert(bay.xz(duck.position).distance_to(g.flock.HOME[3])<.8)
	assert(not D.collect(g,-1))
	b.open_page(12)
	await frames()
	c=b.active
	c._perform("bird3")
	await frames()
	var n=g.stock("egg")
	g.save_path=bad
	tap(c,"basket")
	assert(g.stock("egg")==n and c.life.birds[3].eggs==eggs+3)
	g.save_path=slot
	tap(c,"basket")
	assert(g.stock("egg")==n+eggs+3 and c.life.birds[3].eggs==0)
	c._close()
	await frames()
	g.restore()
	assert(g.story.life.birds[3].eggs==0 and g.stock("egg")==n+eggs+3)
	print("FLOCK_MORNING_OK overnight rollback, back from pier, duck bonus, single pick and reload")
	var v=Vector3(-3,0,0)
	g.field["0"]=[-1,false]
	g.field["1"]=[2,false]
	g.story.seed="seed"
	g.seeds=2
	D.Packet.receive(g,false)
	g.save_path=bad
	g.act(v)
	assert(g.seeds==2 and g.field["0"][0]==-1 and not D.Packet.marked(g,"0"))
	g.save_path=slot
	g.act(v)
	assert(D.Packet.marked(g,"0") and g.seeds==1)
	g.act(Vector3(-2,0,0))
	assert(not D.Packet.ready(g))
	g.act(v)
	g.command(2)
	g.act(v)
	g.command(2)
	g.restore()
	assert(D.Packet.marked(g,"0") and g.field["0"][0]==2)
	g.save_path=bad
	g.act(v)
	assert(not D.Packet.ready(g) and D.Packet.marked(g,"0"))
	g.save_path=slot
	g.act(v)
	g.restore()
	assert(D.Packet.ready(g) and not D.Packet.marked(g,"0"))
	print("WINDOW_SEED_OK failed sow and harvest, adjacent crop, two nights and reload")
	for j in 2:
		place(Vector2(-4,.5))
		g.story.life.birds[0].pet=g.day
		assert(D.go(g,0))
		var door=D.place(bay,0)
		place(bay.world_point(door))
		bay.activate(door)
		await frames()
		var page=b.street_chat
		assert(page.special and page.zones.has("seeds"))
		var bread=g.stock("bread")
		var seeds=g.seeds
		g.save_path=bad
		tap(page,"present")
		assert(page.error!="" and D.Packet.ready(g) and not D.found(g) and g.stock("bread")==bread)
		g.save_path=slot
		tap(page,"packet" if j==0 else "item")
		assert(D.found(g) and not D.collect(g,0,true))
		assert(g.seeds==seeds+2*(1-j) and g.stock("bread")==bread+j)
		tap(page,"again")
		await frames()
		g.restore()
		assert(D.Packet.ready(g)==(j==0))
		g.command(2)
	g.change_item("seed",-g.seeds)
	g.change_item("seed",1)
	assert(not D.Packet.plant(g,"0","seed"))
	print("CHICK_ROLL_OK two choices, failed save, double claim, spent seed, reload")
	assert(D.Pin.worn(D.Pin.record(g,0)))
	for j in [1,2,3]:assert(not D.Pin.worn(D.Pin.record(g,j)))
	var table=preload("res://hearth_table.gd")
	place(Vector2(-4,.5))
	g.change_item("orange",3)
	g.save_path=bad
	assert(table.serve(g,1,2,false,g.day).error!="" and not D.Pin.record(g,1).get("recall",false))
	g.save_path=slot
	assert(table.serve(g,1,2,false,g.day).error=="" and D.Pin.record(g,1).recall)
	b.open_page(12)
	await frames()
	c=b.active
	c._perform("bird2")
	c._perform("meal1")
	g.change_item("herb",1)
	g.save_path=bad
	c._tend("feed")
	assert(not D.Pin.record(g,2).get("recall",false))
	g.save_path=slot
	c._tend("feed")
	assert(D.Pin.record(g,2).recall)
	c._switch("fish")
	c.phase="landed"
	c.sport.target=0
	c.tap_delay=0.
	c.caught_length=14
	g.save_path=bad
	c._resolve_catch(true)
	assert(not D.Pin.record(g,3).get("recall",false))
	g.save_path=slot
	c._resolve_catch(true)
	assert(D.Pin.record(g,3).recall)
	c._close()
	await frames()
	g.restore()
	print("PIN_MEMORY_OK jam, herb meal, release and failed saves")
	for j in [1,2,3]:
		place(Vector2(-4,.5))
		g.story.life.birds[j].pet=g.day
		assert(D.go(g,j))
		var door=D.place(bay,j)
		place(bay.world_point(door))
		g.save_path=bad
		assert(not D.collect(g,j) and not D.Pin.worn(D.Pin.record(g,j)))
		g.save_path=slot
		assert(D.collect(g,j))
		g.restore()
		assert(D.Pin.worn(D.Pin.record(g,j)))
		b.open_page(12)
		await frames()
		c=b.active
		assert(c.yard.bird.wearing)
		g.save_path=bad
		tap(c,"keepsake")
		assert(c.yard.bird.wearing and D.Pin.worn(D.Pin.record(g,j)))
		g.save_path=slot
		tap(c,"keepsake")
		assert(not c.yard.bird.wearing)
		c._close()
		await frames()
		g.restore()
		bay.sync(.03)
		assert(not g.flock.actors[j].wearing and not D.Pin.worn(D.Pin.record(g,j)))
		g.command(2)
	var bun=D.Pin.record(g,0)
	bun.erase("keepsake")
	bun.erase("wearing")
	D.settle(g)
	assert(D.Pin.worn(bun))
	bun.wearing=false
	D.settle(g)
	assert(not D.Pin.worn(bun))
	print("PIN_WEAR_OK 4 earned, 3 toggles, reload, rollback, world rig")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(slot+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
	g.get_tree().quit()
