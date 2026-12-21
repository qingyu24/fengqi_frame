extends "res://tide_checks.gd"
const S=preload("res://sluice.gd")
const BOAT=preload("res://packet_service.gd")
const SLOT="user://sluice26_qa.json"
const BROKEN="user://no_path_sluice26/save.json"

func stage(v,label):
	for i in 110:
		if v.phase==label:return
		v._process(.05)
	assert(false,v.phase+" expected "+label)

func work(b,m,mode=0,fail=false):
	var g=b.game
	var k=S.KEYS[m-10]
	S.start(b,k,mode)
	await wait(b,4)
	var v=b.active
	assert(is_instance_valid(v))
	await snap(b,k+"_start")
	match m:
		10:
			drag(b,v.HANDLE,v.HANDLE+Vector2.UP*112)
			stage(v,"tide")
			drag(b,v.FLOAT,v.FLOAT+Vector2.UP*125)
			stage(v,"jam")
			if mode==0:
				tap(b,v.PUSH)
				tick(v,17)
			await snap(b,"model_jam")
			drag(b,v.WOOD,v.WOOD+Vector2.RIGHT*172)
			stage(v,"done")
		11:
			tap(b,v.center((v.correct()+1)%5))
			assert(v.done.is_empty() and v.misses==1)
			for i in 5:
				if i%2:tap(b,v.center(v.correct()))
				else:drag(b,v.center(v.correct()),v.TARGET)
				tick(v,17)
				assert(v.done.size()==i+1)
		12:
			drag(b,Vector2(1030,375),Vector2(267,375))
			stage(v,"back")
			tap(b,v.NEXT.get_center())
			stage(v,"align")
			drag(b,v.grip(),v.socket())
			stage(v,"trace")
			for i in [4,0,1,2,3]:
				tap(b,v.knot(i))
				tick(v,6)
			stage(v,"done")
		13:
			for i in 2:
				var a=v.angles[i]
				b.send_finger(3,v.grip(i),"down")
				for j in range(1,37):
					b.send_finger(3,v.wheel(i,lerpf(a,0.,j/36.)),"drag")
					tick(v,1)
				b.send_finger(3,v.wheel(i,0.),"up")
				tick(v,6)
			stage(v,"lift")
			await snap(b,"winch_lift")
			drag(b,v.log_grip(),v.tray())
			stage(v,"done")
	tick(v,16)
	await snap(b,k+"_done")
	if fail:g.save_path=BROKEN
	tap(b,v.NEXT.get_center())
	await wait(b)
	if fail:
		assert(not S.data(g).has(k))
		g.save_path=SLOT
		press(b,"重新保存")
	assert(not is_instance_valid(b.active))
	if m==g.story.m:assert(S.can_reply(g,mode if m in [10,11] else 0))

func run(b):
	if not OS.has_feature("editor"):return
	shots=true
	var g=b.game
	g.save_path=SLOT
	g.mobile_ui=true
	g.sounds.enabled=false
	g.story.minimal=true
	g.story.m=10
	g.story.choices=[1,0,0,1,0,0,0,0,1,0]
	g.story.sites={"C":1,"B":1,"D":1,"E":1,"F":1,"G":1}
	g.story.stamps=11
	assert(g.save_game())
	await wait(b,8)
	for m in range(10,14):
		var k=S.KEYS[m-10]
		var old=g.hero.position
		b.open_page(1)
		var atlas=b.root.get_child(-1)
		assert(atlas._show_errand() and atlas.errand==S.point(g,k))
		if m==11:await snap(b,"mail_atlas")
		atlas._go("walk")
		assert(g.hero.position==old and g.bay.guiding() and g.bay.trail.focus==S.point(g,k))
		g.bay.unmark()
		b.open_page(0)
		assert(not S.can(g,k))
		b.choose(0)
		assert(g.story.m==m)
		press(b,"标出")
		assert(g.hero.position==old and g.bay.route.is_empty() and g.bay.guiding() and not g.locked)
		b.walk_to_next_room()
		assert(S.near(g,k) and g.locked)
		S.start(b,k)
		await wait(b)
		tap(b,(b.active.CLOSE if k=="photo" else b.active.EXIT).get_center())
		await wait(b)
		assert(not g.locked and not S.data(g).has(k))
		b.open_page(0)
		await work(b,m,1,true)
		g.restore()
		assert(g.story.m==m and S.data(g).has(k))
		if m in [10,11]:
			b.choose(0)
			assert(g.story.m==m)
		if m==12:assert(g.story.tides.photo.first=="归雁号" and g.story.tides.photo.route==1)
		b.close()
		b.open_page(0)
		press(b,S.REPLY[m-10])
		assert(g.story.m==m+1)
		b.close()
	print("LETTERS_OK physical, cancel, alternate choices, save retry, reload, reverse trace")
	assert(g.story.stamps==14 and not BOAT.inbox_ready(g))
	for n in 2:
		g.story.choices[7]=n
		for j in 5:
			assert(BOAT.favourite(g,j) in range(BOAT.CARGO[n].size()))
	g.story.choices[7]=0
	var ore=g.stock("copper")
	assert(not S.can(g,"winch"))
	b.open_page(7)
	press(b,"沿途旧物")
	press(b,"丰收旧照")
	await wait(b)
	assert(b.active.phase=="done" and b.active.review)
	tap(b,b.active.CLOSE.get_center())
	await wait(b)
	b.close()
	g.change_item("fiber",1)
	var fiber=g.stock("fiber")
	S.tend(b,"open","seed",g.day)
	assert(g.stock("fiber")==fiber)
	S.mark(b,"pool")
	b.walk_to_next_room()
	assert(S.state_of(g)=="open" and S.near(g,"pool"))
	await snap(b,"pool_early")
	press(b,"养珠")
	await wait(b)
	var v=b.active
	drag(b,v.ends[0],Vector2(600,513))
	assert(v.anchor==-1)
	tap(b,v.EXIT.get_center())
	await wait(b)
	assert(g.stock("fiber")==fiber and not is_instance_valid(b.active))
	g.save_path=BROKEN
	press(b,"养珠")
	await wait(b)
	v=b.active
	drag(b,v.ends[1],v.ends[0])
	await wait(b)
	assert(g.stock("fiber")==fiber and S.state_of(g)=="open")
	g.save_path=SLOT
	press(b,"养珠")
	await wait(b)
	v=b.active
	tap(b,v.ends[0])
	await snap(b,"fasten")
	tap(b,v.ends[1])
	await wait(b)
	S.tend(b,"open","seed",g.day)
	assert(g.stock("fiber")==fiber-1 and S.state_of(g)=="empty")
	await wait(b)
	b.close()
	await wait(b)
	assert(g.hero.visible and g.cam.current)
	g.command(2)
	assert(S.state_of(g)=="growing" and BOAT.inbox_ready(g))
	S.inbox(b)
	await snap(b,"letter_inbox")
	press(b,"翻开船单")
	await snap(b,"letter_cargo")
	assert(not BOAT.valid(g,1,g.day))
	press(b,"标出浮灯船")
	b.walk_to_next_room()
	b.close()
	g.change_item("berry",2)
	var gold=g.gold
	assert(BOAT.favourite(g,BOAT.house(g))==1 and BOAT.price(g,1)==58)
	BOAT.send(b,1,g.day)
	b.close()
	g.restore()
	assert(g.story.ferry.crate.premium==12)
	g.command(2)
	assert(g.gold==gold+58 and BOAT.house(g)==1 and BOAT.settle(g)==0)
	S.mark(b,"pool")
	b.walk_to_next_room()
	await snap(b,"pool_pearl")
	var pearls=g.stock("pearl")
	press(b,"收一颗")
	g.restore()
	S.tend(b,"ready","pearl",g.day)
	assert(g.stock("pearl")==pearls+1)
	b.close()
	await wait(b)
	assert(g.hero.visible and g.cam.current)
	print("NURSERY_OK planting, rollback, two mornings, pearl, cargo+12, once, camera")
	S.mark(b,"winch")
	b.walk_to_next_room()
	await work(b,13)
	b.close()
	assert(g.story.stamps==14 and g.stock("copper")==ore+3)
	g.command(2)
	g.story.erase("tides")
	S.mark(b,"pool")
	b.walk_to_next_room()
	var n=g.stock("shell")
	press(b,"捡两枚")
	assert(g.stock("shell")==n+2 and S.state_of(g)=="empty")
	b.close()
	await wait(b)
	print("DAM_OK legacy archive and pool, daily calibrations, stamp once")
	b.get_tree().quit()

