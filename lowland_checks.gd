extends RefCounted
const L=preload("res://lowlands.gd")
const POST=preload("res://packet_service.gd")
const FILE="user://low24_qa.json"
const BAD="user://no_dir_low24/save.json"
var shots=false

func wait(b,n=3):
	for tick in n:await b.get_tree().process_frame

func tap(b,p):
	for s in ["down","up"]:b.send_finger(4,p,s)
func press(b,title):
	for c in b.root.get_children():
		if c is Button and title in c.text:
			c.pressed.emit()
			return
	assert(false,"missing "+title)
func snap(b,tag):
	if shots:await b.capture(tag)

func drag(b,a,z):
	b.send_finger(7,a,"down")
	for i in range(1,23):
		b.send_finger(7,a.lerp(z,i/22.),"drag")
	b.send_finger(7,z,"up")

func onward(b,key):
	b.story_mark() if b.state.m==6 else L.mark(b)
	assert(b.game.bay.guiding())
	b.walk_to_next_room()
	assert(L.near(b.game,key))
	await wait(b)
	if key!="tree":assert(is_instance_valid(b.active) and b.active.kind==key)

func drink(b,key):
	var v=b.active
	assert(v.kind==key)
	var p=v.PRESS.get_center()
	for n in 10:v._process(.05)
	b.send_finger(2,p,"down")
	for i in 78:
		v._process(.05)
		if v.level>=v.goal+.04:break
		if i==21:await snap(b,key+"_down")
	b.send_finger(2,p,"up")
	await snap(b,key)
	for n in 21:v._process(.05)
	await wait(b)

func dishes(b):
	press(b,"把水分到")
	await wait(b)
	var v=b.active
	for i in 3:
		var p=v.center(i)
		b.send_finger(3,p,"down")
		for j in 115:
			v._process(.04)
			if v.levels[i]>=.72:break
		b.send_finger(3,p,"up")
		if i==1:await snap(b,"china")
	assert(v.phase=="ready")
	tap(b,Vector2(1050,708))
	for i in 175:
		v._process(.05)
		if v.phase=="pick":break
	assert(v.phase=="pick")
	await snap(b,"salt")
	tap(b,v.center(v.order.find("well")))
	for i in 30:v._process(.05)
	assert(v.phase=="done")
	await snap(b,"answer")
	tap(b,Vector2(1050,708))
	await wait(b)
	assert(not is_instance_valid(b.active))

func net(b):
	press(b,"接过")
	await wait(b)
	var v=b.active
	var count=0
	for n in 190:
		if v.phase=="done":break
		if v.phase=="weave":
			tap(b,v.next_point())
			for k in 6:v._process(.05)
			count+=1
			if count==7:await snap(b,"thread")
		elif v.phase=="knot":
			var p=v.next_point()
			b.send_finger(4,p,"down")
			for i in 18:v._process(.05)
			b.send_finger(4,p,"up")
		v._process(.05)
	assert(v.phase=="done" and count>=8)
	await snap(b,"dropped")
	tap(b,v.next_point())
	await wait(b)
	assert(not is_instance_valid(b.active))

func ticket(b):
	press(b,"翻看旧")
	await wait(b)
	var v=b.active
	drag(b,Vector2(994,420),Vector2(257,420))
	for i in 44:v._process(.05)
	assert(v.phase=="align")
	await snap(b,"align")
	drag(b,v.grip(),v.destination())
	for i in 54:v._process(.05)
	assert(v.phase=="done")
	await snap(b,"names")
	tap(b,Vector2(1090,713))
	await wait(b)
	assert(not is_instance_valid(b.active))

func perform(b):
	if not OS.has_feature("editor"):return
	if b.here=="D":
		for key in ["river","rain","well"]:
			await onward(b,key)
			await drink(b,key)
			assert(not L.need(b.game,key))
		await onward(b,"tree")
		await dishes(b)
	else:
		await net(b)
		await ticket(b)

func run(b):
	if not OS.has_feature("editor"):return
	shots=true
	var g=b.game
	g.save_path=FILE
	g.mobile_ui=true
	g.story.minimal=true
	g.story.controls="stick"
	g.sounds.enabled=false
	await wait(b,12)
	g.story.m=6
	g.story.choices=[1,0,1,1,0,0]
	g.story.sites={"C":1,"B":1,"E":1}
	g.story.stamps=8
	assert(g.save_game())
	g.trigger(22)
	await snap(b,"letter")
	var before=g.hero.position
	b.choose(0)
	assert(g.story.m==6 and not L.can(g,"well") and not L.can(g,"river") and not L.can(g,"ticket"))
	b.story_mark()
	for i in 25:g._process(.04)
	assert(before==g.hero.position and g.bay.guiding() and g.bay.route.is_empty())
	b.walk_to_next_room()
	await wait(b)
	assert(b.active.kind=="river")
	var p=b.active.PRESS.get_center()
	b.send_finger(3,p,"down")
	b.send_finger(3,p,"cancel")
	assert(not b.active.pouring)
	tap(b,Vector2(1160,56))
	await wait(b)
	assert(L.need(g,"river") and not g.locked)
	await snap(b,"river_choice")
	assert(L.near(g,"river"))
	g.bay.trigger(37)
	g.save_path=BAD
	await drink(b,"river")
	assert(L.need(g,"river"))
	g.save_path=FILE
	press(b,"重新保存")
	assert(not L.need(g,"river"))
	b.close()
	g.restore()
	assert(not L.need(g,"river") and L.source(g)=="rain")
	g.command(2)
	g.trigger(22)
	assert(g.day==2 and L.source(g)=="rain")
	await onward(b,"rain")
	await drink(b,"rain")
	await onward(b,"well")
	await drink(b,"well")
	await onward(b,"tree")
	await snap(b,"tree")
	g.save_path=BAD
	await dishes(b)
	assert(g.stock("orange")==0 and g.story.stamps==8 and not g.story.sites.has("D"))
	g.save_path=FILE
	press(b,"重新保存")
	assert(g.story.stamps==9 and g.stock("orange")==3 and g.story.orchard.proof.cup)
	await snap(b,"citrus")
	print("SALT_OK river, cancel, carry overnight, well, barrel, recipe, failed saves, same day")
	press(b,"程汐")
	b.choose(1)
	assert(g.story.m==7)
	b.story_mark()
	b.walk_to_next_room()
	await wait(b)
	assert(g.bay.at_site("F"))
	g.save_path=BAD
	await net(b)
	assert(not L.data(g,"F").has("mend") and g.stock("shell")==0)
	g.save_path=FILE
	press(b,"重新保存")
	b.close()
	g.restore()
	assert(g.story.ferry.has("mend") and not g.story.sites.has("F"))
	b.open_page(14)
	g.save_path=BAD
	await ticket(b)
	assert(g.story.ferry.has("mend") and not g.story.sites.has("F"))
	g.save_path=FILE
	press(b,"重新保存")
	assert(g.story.stamps==10 and g.stock("shell")==3 and g.story.ferry.has("stub"))
	press(b,"听江渡")
	var history=g.market_snapshot()
	var gold=g.gold
	b.choose(0)
	press(b,"看看船单")
	await snap(b,"sailing")
	POST.confirm(b,0,g.day)
	g.save_path=BAD
	press(b,"贴封签")
	assert(g.stock("orange")==3 and not g.story.ferry.has("crate"))
	g.save_path=FILE
	POST.send(b,0,g.day)
	assert(g.stock("orange")==0 and g.story.ferry.has("crate") and g.gold==gold)
	POST.send(b,0,g.day)
	await snap(b,"sealed")
	b.close()
	g.restore()
	assert(g.story.ferry.has("crate"))
	g.save_path=BAD
	g.command(2)
	assert(g.day==2 and g.gold==gold and g.story.ferry.has("crate"))
	g.save_path=FILE
	g.command(2)
	assert(g.day==3 and g.gold==gold+66 and not g.story.ferry.has("crate"))
	g.restore()
	assert(POST.settle(g)==0 and g.gold==gold+66)
	assert(not POST.valid(g,0,g.day))
	b.open_page(7)
	await snap(b,"archive")
	press(b,"盐碟")
	await wait(b)
	assert(b.active.review and b.active.phase=="done" and b.active.order==g.story.orchard.proof.order)
	tap(b,Vector2(1050,708))
	await wait(b)
	assert(b.page==7)
	press(b,"船票")
	await wait(b)
	assert(b.active.review and b.active.phase=="done")
	tap(b,Vector2(1090,713))
	await wait(b)
	assert(b.page==7 and g.story.stamps==10)
	press(b,"船单")
	await snap(b,"mail")
	print("PASSAGE_OK ticket save, restart, cargo confirmation, restore once, overnight failure, duplicate rejected")
	b.travel_to("D")
	b.walk_to_next_room()
	press(b,"摘橘子")
	await wait(b)
	var v=b.active
	for i in 14:v._process(.05)
	await snap(b,"pick")
	tap(b,v.fruit_point(v.green[0]))
	assert(v.miss==1)
	for i in 3:
		tap(b,v.fruit_point(v.ripe()))
		for n in 12:v._process(.05)
	for i in 19:v._process(.05)
	await wait(b)
	assert(g.stock("orange")==3 and g.story.orchard.care==1 and not L.can(g,"pick"))
	await snap(b,"shoot")
	b.close()
	g.market_restore(history)
	b.travel_to("F")
	b.walk_to_next_room()
	b.open_page(0)
	b.choose(1)
	g.change_item("bread",1)
	var before_boat=g.gold
	g.story.hearth={"pin":2}
	g.change_item("fish",1)
	g.change_item("herb",2)
	assert(POST.TABLE.sale(g,"fish")==0)
	assert(not POST.valid(g,1,g.day))
	POST.open(b)
	await snap(b,"night")
	POST.send(b,0,g.day)
	assert(g.story.ferry.crate.id=="bread" and g.story.ferry.crate.gold==25)
	b.close()
	b.back_home()
	b.walk_to_next_room()
	await wait(b,10)
	b.active._swap()
	await wait(b,12)
	assert(b.active.bedroom)
	b.use_home_furniture("sleep")
	await snap(b,"before_sleep")
	b.active.bedtime.pick_job(3)
	await wait(b,24)
	await snap(b,"waking")
	assert(g.gold==gold+25 and before_boat==gold)
	b.active._swap()
	await wait(b,10)
	b.active._exit()
	await wait(b)
	assert(not g.locked)
	g.restore()
	assert(g.story.ferry.last.id=="bread" and POST.settle(g)==0)
	b.open_page(7)
	press(b,"船单")
	await snap(b,"eveningmail")
	b.close()
	b.travel_to("F")
	b.walk_to_next_room()
	var tickets=g.story.stamps
	var stub=g.story.ferry.stub.duplicate()
	var shells=g.stock("shell")
	await net(b)
	assert(g.story.stamps==tickets and g.stock("shell")==shells+3 and g.story.ferry.stub==stub)
	b.close()
	# Prior releases have site dates without the new evidence.
	g.story.ferry={}
	g.story.orchard={}
	b.open_page(14)
	press(b,"补记船票")
	await wait(b)
	var v2=b.active
	drag(b,Vector2(994,420),Vector2(257,420))
	for i in 44:v2._process(.05)
	drag(b,v2.grip(),v2.destination())
	for i in 51:v2._process(.05)
	tap(b,Vector2(1090,713))
	await wait(b)
	assert(g.story.stamps==tickets and g.stock("shell")==shells+3 and g.story.ferry.has("stub"))
	var prior=g.stock("orange")
	b.travel_to("D")
	b.walk_to_next_room()
	press(b,"补记三碟水")
	b.walk_to_next_room()
	await wait(b)
	await drink(b,"river")
	for k in ["well","rain"]:
		b.close()
		g.bay.mark_point(L.point(g,k))
		b.walk_to_next_room()
		await wait(b)
		await drink(b,k)
	await onward(b,"tree")
	await dishes(b)
	assert(g.story.stamps==tickets and g.stock("orange")==prior and g.story.orchard.has("proof"))
	print("RETURN_OK two archives, real bedroom, repeat net, legacy dates, reversed well and rain")
	print("ORCHARD_OK fruit, daily, plot, evening dispatch")
	b.get_tree().quit()
