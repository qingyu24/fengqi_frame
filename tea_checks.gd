extends RefCounted
const PAINT=preload("res://teacup_paint.gd")
const BAD="user://missing_folder_17/no_save.json"

func panel(h):
	return h.hud.get_child(-1)

func tap(b,x,y):
	b.send_finger(3,Vector2(x,y),"down")
	b.send_finger(3,Vector2(x,y),"up")

func run(b):
	if not OS.has_feature("editor"):return
	if "--tealoop" in OS.get_cmdline_user_args():
		await cycle(b)
		return
	var g=b.game
	var tree=b.get_tree()
	var t=g.tea
	var path="user://qa_tea17.json" if not g.showcase else "user://show_tea17.json"
	g.save_path=path
	g.sounds.enabled=false
	g.mobile_ui=true
	g.bay.teleport("A")
	assert(t.guest(g)==0 and t.status(g)=="waiting" and t.mail(g).is_empty())
	assert(g.save_game())
	g.restore()
	await b.capture("farm")
	b.open_page(7)
	await b.capture("book")
	b.close()
	assert(g.bay.walk_tea())
	b.walk_to_next_room()
	var ui=b.active
	assert(g.locked and ui.mode=="porch")
	await b.capture("invite")
	ui.decline()
	assert(t.status(g)=="declined" and g.bay.residents.housed==-1)
	ui.calendar()
	ui.book(7)
	assert(t.guest(g)==0)
	await b.capture("calendar")
	ui.porch()
	g.save_path=BAD
	ui.invite()
	assert(t.status(g)=="declined" and g.locked)
	g.save_path=path
	ui.invite()
	assert(not g.locked and t.is_hosting(g) and g.bay.residents.housed==0)
	g.restore()
	assert(t.status(g)=="invited" and not g.bay.resident_near(0))
	b.walk_to_next_room()
	var h=b.active
	assert(h.room_id=="home" and h.visitor.index==0 and t.status(g)=="visiting")
	assert(t.data(g).visits["0"]==1)
	await tree.process_frame
	for n in 18:h._process(.05)
	await b.capture("door")
	for n in 90:h._process(.05)
	await b.capture("guest")
	h.talk_guest()
	var popup=panel(h)
	assert(popup.mode=="table" and h.panel_active)
	for f in 12:h._process(.045)
	await b.capture("chat")
	popup.tray()
	await b.capture("tray")
	popup.tray(1)
	await b.capture("bread")
	var before=g.todo()[1].size()
	var loaves=g.stock("bread")
	assert(loaves>0 and before>=3)
	assert(not t.serve(g,2))
	g.save_path=BAD
	popup.serve(1)
	assert(not t.served(g) and g.stock("bread")==loaves and g.todo()[1].size()==before)
	g.save_path=path
	popup.serve(1)
	assert(t.served(g) and g.stock("bread")==loaves-1 and g.todo()[1].size()==before-3 and not t.serve(g,0))
	await b.capture("served")
	popup.table()
	print("SERVE_OK ingredients, save failure, field water, no double spend")
	popup.story()
	await b.capture("ask")
	var stamps=g.story.stamps
	g.save_path=BAD
	popup.answer(0)
	assert(not t.answered(g) and g.story.stamps==stamps)
	g.save_path=path
	popup.answer(0)
	assert(t.answered(g) and g.story.stamps==stamps+1 and g.story.friends["叶舟"].love==1)
	assert(not t.answer(g,1) and t.mail(g).is_empty())
	await b.capture("answered")
	print("TEA_VISIT_OK chime, decline, reservation, retry, actual entrance, letter, reward limit")
	popup.paint()
	assert(popup.wheel.guest==0)
	await b.capture("wheel")
	tap(b,105,67)
	for n in 2:await tree.process_frame
	assert(popup.wheel==null and h.visible and not t.data(g).has("cups"))
	popup.paint()
	var ed=popup.wheel
	await tree.process_frame
	tap(b,964,312)
	b.send_finger(3,Vector2(235,390),"down")
	for point in [Vector2(251,407),Vector2(259,370),Vector2(270,396),Vector2(277,377)]:b.send_finger(3,point,"drag")
	b.send_finger(3,Vector2(277,377),"up")
	assert(ed.paint.data.marks.size()==2)
	tap(b,935,497)
	tap(b,449,419)
	assert(ed.paint.data.marks.size()==3)
	tap(b,447,719)
	assert(ed.paint.data.marks.size()==2)
	tap(b,449,419)
	assert(ed.paint.data.marks.size()==3)
	await b.capture("brush")
	tap(b,1152,55)
	assert(ed.paint.data.marks.size()>3)
	await b.capture("together")
	tap(b,1105,721)
	assert(ed.mode=="fire")
	await b.capture("kiln")
	g.save_path=BAD
	tap(b,999,550)
	for n in 2:await tree.process_frame
	assert(not t.data(g).has("cups") and popup.mode=="retry")
	g.save_path=path
	popup.fired(popup.pending)
	assert(popup.mode=="shelf" and t.data(g).display.guest==0 and t.data(g).display.marks.size()>3)
	print("CUP_TOUCH_OK fired, cancel, ink, stamp, undo, retry")
	await b.capture("shelf")
	var yaw=popup.cup.rotation.y
	b.send_finger(2,Vector2(798,338),"down")
	b.send_finger(2,Vector2(907,338),"drag")
	b.send_finger(2,Vector2(907,338),"up")
	assert(popup.manual and absf(popup.cup.rotation.y-yaw)>1.)
	popup.finish()
	await tree.process_frame
	assert(not h.panel_active and is_instance_valid(h.tea_cup))
	for n in 48:h._process(.05)
	h.show_labels=false
	await b.capture("teahome")
	h.show_labels=true
	h.open_decor()
	assert(not h.visitor.visible)
	h.decor_ui.act("back")
	for n in 3:await tree.process_frame
	assert(h.visitor.visible and is_instance_valid(h.tea_cup))
	b.leave_house("")
	await tree.process_frame
	assert(t.status(g)=="visiting" and g.bay.residents.housed==0)
	b.walk_resident(0)
	b.walk_to_next_room()
	h=b.active
	assert(is_instance_valid(h.visitor) and t.data(g).visits["0"]==1 and is_instance_valid(h.tea_cup))
	h.talk_guest()
	popup=panel(h)
	popup.goodbye()
	await b.capture("goodbye")
	popup.depart()
	assert(t.status(g)=="finished" and not is_instance_valid(h.visitor))
	assert(g.bay.residents.housed==-1)
	for n in 122:h._process(.05)
	h.open_shelf()
	assert(panel(h).mode=="shelf" and panel(h).shelf_only)
	panel(h).back()
	assert(not h.panel_active)
	b.leave_house("")
	await tree.process_frame
	b.back_home()
	g.command(2)
	g.restore()
	assert(t.status(g)=="waiting" and t.guest(g)==7)
	assert(t.mail(g).size()==1 and t.data(g).display.guest==0)
	b.tea_page()
	ui=b.active
	ui.letters()
	await b.capture("letter")
	var oranges=g.stock("orange")
	g.save_path=BAD
	ui.receive("0-0")
	assert(t.mail(g).size()==1 and g.stock("orange")==oranges)
	g.save_path=path
	ui.receive("0-0")
	assert(t.mail(g).is_empty() and g.stock("orange")==oranges+1 and not t.open_letter(g,"0-0"))
	ui.porch()
	await b.capture("day2")
	ui.invite()
	b.walk_to_next_room()
	h=b.active
	assert(h.visitor.index==7 and h.tea_cup!=null)
	h.talk_guest()
	panel(h).tray(2)
	await b.capture("fruit")
	panel(h).finish()
	await tree.process_frame
	assert(t.keep(g,PAINT.recipe(7)))
	h.refresh_tea()
	assert(int(h.cup_pattern.guest)==7)
	h.talk_guest()
	popup=panel(h)
	popup.shelf(7)
	await b.capture("two")
	popup.display(0)
	popup.finish()
	await tree.process_frame
	assert(int(h.cup_pattern.guest)==0)
	b.leave_house("")
	g.restore()
	assert(t.data(g).cups.size()==2 and t.data(g).display.guest==0)
	assert(t.mail(g,true).size()==1 and g.stock("orange")==oranges+1)
	print("TEA_HOME_OK cupboard, decorate, re-enter, send-off, mail rollback, item, switch, reload")
	for index in 12:
		for choice in 2:
			if index==0 and choice==0:continue
			assert(t.book_next(g,index))
			g.day+=1
			assert(t.guest(g)==index)
			assert(t.arrange(g,"invited") and t.arrange(g,"visiting"))
			assert(t.answer(g,choice) and not t.answer(g,1-choice))
			assert(t.keep(g,PAINT.recipe(index)))
			assert(t.arrange(g,"finished"))
	g.day+=1
	g.bay.new_day()
	var all=t.mail(g)
	assert(all.size()==23 and t.data(g).cups.size()==12)
	for note in all:
		assert(t.open_letter(g,note[0]))
		assert(not t.open_letter(g,note[0]))
	g.restore()
	assert(t.mail(g).is_empty() and t.mail(g,true).size()==24)
	b.tea_page()
	b.active.shelf(7)
	await b.capture("full")
	b.active.finish()
	g.story.lantern={"last_day":g.day-1,"recent":3}
	assert(t.guest(g)==3)
	print("TEA_LETTERS_OK 24 distinct gifts and notes, 12 saved cups, previous voyage, reload")
	await tree.process_frame
	tree.quit()

func cycle(b):
	var g=b.game
	var tree=b.get_tree()
	g.save_path="user://qa_tealoop17.json"
	g.sounds.enabled=false
	g.mobile_ui=true
	g.bay.teleport("A")
	for k in g.bay.PLACES:
		if k!="A":g.bay.district(k)
	for n in g.bay.residents.all:
		if not n.built:g.bay.residents._build(g.bay,n)
	for f in 9:await tree.process_frame
	var cups={}
	for n in 12:cups[str(n)]={"day":g.day,"pattern":PAINT.recipe(n)}
	var counts=[]
	for i in 12:
		g.story.teatime={"day":g.day,"guest":i,"state":"invited","cups":cups,"display":PAINT.recipe(0)}
		g.bay.refresh_tea()
		b.enter_house("home")
		var h=b.active
		assert(h.visitor.index==i)
		h.talk_guest()
		var ui=panel(h)
		ui.tray(1)
		await tree.process_frame
		ui.table()
		ui.open_studio()
		await tree.process_frame
		ui.cancel()
		ui.shelf(i)
		await tree.process_frame
		ui.depart()
		b.leave_house("")
		for f in 4:await tree.process_frame
		counts.append(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
		print("VISITOR ",i," nodes ",counts[-1]," orphan ",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	assert(counts[-1]<=counts[3]+4 and Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)==0)
	print("VISIT_CYCLE_OK 12 guests, full rack, tray, studio, house exit")
	tree.quit()
