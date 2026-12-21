extends RefCounted
const O=preload("res://plot_orders.gd")
const H=preload("res://hearth_table.gd")
var slot="user://qa_garden_%d.json"%OS.get_process_id()
var bad="user://qa_no_folder_%d/blocked.json"%OS.get_process_id()
var g
func advance(count=2800):
	for j in count:
		if not g.tour:break
		g._process(1./30.)

func place(p):
	g.hero.position=g.bay.flat(p)
	g.dst=g.hero.position
	g.bay.sync(.061)

func run(book):
	if not OS.has_feature("editor"):return
	g=book.game
	g.set_process(false)
	g.sounds.enabled=false
	g.save_path=slot
	g.mobile_ui=true
	g.story.minimal=true
	g.story.m=2
	g.story.choices=[0,0]
	assert(not O.sign(g,0))
	g.story.m=3
	g.story.choices.append(0)
	g.day=10
	g.field={"1":[-1,false],"6":[1,false]}
	g.seeds=3
	g.cargo=0
	place(Vector2(.1,.2))
	assert(g.journal.hit(Vector2(98,147))==16)
	g.trigger(16)
	await book.get_tree().process_frame
	var c=book.active
	c.pick_job(20)
	var s=c.sketch
	var from=Vector2(147,247)
	var to=Vector2(651,247)
	book.send_finger(5,from,"down")
	book.send_finger(5,to,"drag")
	assert(s.plan.size()==3 and not s.plan.has("6"))
	book.send_finger(5,to,"cancel")
	assert(s.plan.is_empty() and g.seeds==3)
	book.send_finger(4,from,"down")
	book.send_finger(4,to,"up")
	assert(s.plan.size()==3)
	book.send_finger(4,from,"down")
	book.send_finger(4,from,"up")
	assert(s.plan.size()==2)
	c.pick_job(31)
	book.send_finger(4,from,"down")
	book.send_finger(4,from,"up")
	assert(s.plan["0"]=="tsd")
	c.pick_job(11)
	await book.get_tree().process_frame
	await book.get_tree().process_frame
	assert(g.tour)
	while g.completed_jobs==0 and g.tour:advance(4)
	assert(g.completed_jobs==1 and g.field["2"][1])
	g.trigger(16)
	assert(g.seeds==2 and g.unfinished.size()==3)
	g.trigger(16)
	await book.get_tree().process_frame
	c=book.active
	c.pick_job(20)
	assert(c.sketch.plan.size()==2 and not c.sketch.plan.has("2"))
	c.pick_job(11)
	await book.get_tree().process_frame
	await book.get_tree().process_frame
	advance()
	assert(not g.tour and g.field["1"][1] and g.field["0"][1] and g.stock("tsd")==1 and g.seeds==1)
	assert(g.story.seed=="seed" and g.unfinished.is_empty())
	# One failed till must not result in an unpaid planting or duplicate seeds.
	g.save_path=bad
	g.begin_sowing({"3":"seed","1":"tsd","4":"seed","99":"bsd"})
	advance()
	assert(not g.tour and not g.field.has("3") and g.seeds==1)
	g.save_path=slot
	g.begin_sowing({"3":"seed","1":"tsd","4":"seed","99":"bsd"})
	advance()
	assert(g.seeds==0 and g.field["3"][1] and not g.field.has("4") and g.stock("tsd")==1)
	print("GARDEN_STROKE_OK line gaps, limits, cancel, repaint, mixed crops, stop and resume, disk error")
	g.field={"0":[4,false,"tsd",0],"2":[4,false,"bsd",1],"1":[4,false,"bsd",2]}
	g.begin_tour(2)
	advance()
	assert(g.field["0"]==[2,true,"tsd",1] and g.field["2"]==[2,true,"bsd",2] and g.field["1"]==[-1,false])
	assert(g.completed_jobs==3 and g.stock("tomato")==1 and g.stock("berry")==2)
	g.command(2)
	assert(int(g.field["0"][0])==3 and g.field["2"][0]==3)
	g.begin_tour(1)
	advance()
	g.command(2)
	assert(g.todo()[0].size()==2)
	g.begin_tour(0)
	advance()
	assert(not g.field["0"][1] and g.field["2"][0]==-1)
	print("GARDEN_REGROW_OK harvest-only leaves dry, full round waters repeaters, third fruit exhausts vine")
	g.field={}
	g.cargo=6
	g.save_path=bad
	assert(not O.sign(g,0) and O.current(g)==-1)
	g.save_path=slot
	assert(O.sign(g,0) and O.fresh(g,0)==0 and H.sale(g,"carrot")==6)
	assert(not O.sign(g,2))
	g.save_path=bad
	assert(not O.drop(g) and O.current(g)==0)
	g.save_path=slot
	assert(O.drop(g))
	g.cargo=0
	for j in 4:g.field[str(j)]=[2,false]
	g.begin_tour(0)
	advance()
	assert(O.sign(g,0) and O.fresh(g,0)==4 and H.sale(g,"carrot")==0)
	g.story.hearth={"pin":0}
	assert(H.surplus(g,"carrot")==2 and H.sale(g,"carrot")==0)
	g.command(2)
	g.restore()
	assert(O.current(g)==0 and O.fresh(g,0)==4 and O.picked(g,"carrot")==0)
	print("GARDEN_ORDER_OK stage gate, late signing, bought goods excluded, kitchen before market, saves across nights")
	var stall=g.bay.world_point(book.entrances.list[4])
	place(stall+Vector2(0.,.4))
	assert(book.market_here())
	book.open_page(4)
	var m=book.active
	await book.get_tree().process_frame
	assert(m.show_basket and m.tab==3 and not O.deliver(m))
	g.story.hearth={}
	place(Vector2.ZERO)
	assert(not O.deliver(m))
	place(stall+Vector2(0.,.4))
	g.save_path=bad
	var old=g.market_snapshot()
	assert(not O.deliver(m) and g.market_snapshot()==old)
	g.save_path=slot
	var before=g.gold
	var seeds=g.stock("tsd")
	assert(O.deliver(m) and not O.deliver(m) and g.cargo==0)
	assert(g.gold==before+76 and g.stock("tsd")==seeds+1 and m.ledger.receipts.size()==1)
	assert(not O.sign(g,1))
	m._close()
	for j in 3:await book.get_tree().process_frame
	g.restore()
	assert(O.done(g) and O.flags(g)==1 and g.story.shop.receipts.size()==1)
	print("GARDEN_LEDGER_OK check location, reserved stock, failed save, one seed gift and one receipt")
	for i in range(1,4):
		g.command(2)
		assert(not O.done(g) and O.sign(g,i))
		var id=O.item(g,i)
		var seed_id=O.SEEDS[i]
		var next=O.SEEDS[(i+1)%4]
		var amount=g.stock(next)
		g.field={}
		for j in O.NEED[i]:g.field[str(j)]=[g.CROP[seed_id][2],false,seed_id,0]
		g.begin_tour(0)
		advance()
		place(stall+Vector2(0.,.4))
		book.open_page(4)
		m=book.active
		before=g.gold
		await book.get_tree().process_frame
		assert(m.show_basket and O.deliver(m))
		assert(g.gold==before+O.GOLD[i] and g.stock(next)==amount+O.GIFTS[i])
		m._close()
		for j in 3:await book.get_tree().process_frame
	assert(O.flags(g)==4)
	g.restore()
	assert(O.flags(g)==4 and g.story.basket.total==4)
	print("GARDEN_CYCLE_OK all four crops, flags, replies, distinct gifts, day and season boundary")
	for end in ["",".bak",".tmp"]:
		if FileAccess.file_exists(slot+end):DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+end))
	book.get_tree().quit()
