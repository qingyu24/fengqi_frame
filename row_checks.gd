extends RefCounted
const L=preload("res://bread_line.gd")
const W=preload("res://first_walk.gd")
var slot="user://qa_rows_%d.json"%OS.get_process_id()
var bad="user://qa_missing_rows_%d/data.json"%OS.get_process_id()
var g
var b
var bay

func bed(x,z=2):
	return g.cam.label_at(Vector3(x,.1,z))
func prepare():
	g.release_controls()
	g.cancel_tour()
	g.selected=null
	g.task=null
	g.hero.position=Vector3(0,.05,-.6)
	g.dst=g.hero.position
	g.busy=0.
	g.bed_camera=true
	g.zoom=17.65
	g.field={}
	g.redraw()
	g.update_camera(1.)
func stroke(a,c,release=true):
	b.send_finger(2,a,"down")
	b.send_finger(2,c,"drag")
	if release:b.send_finger(2,c,"up")
func finish():
	for i in 640:
		g._process(1./24.)
		if not g.tour and g.task==null and g.busy<=0.:return true
	return false
func mouse(at,down):
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=down
	e.position=at
	g.get_viewport().push_input(e,true)
func frames(n=3):
	for k in n:await g.get_tree().process_frame

func run(book):
	if not OS.has_feature("editor"):return
	b=book
	g=b.game
	g.set_process(false)
	g.sounds.enabled=false
	g.mobile_ui=true
	g.save_path=slot
	bay=g.bay
	g.day=1
	g.clock=9.
	g.story.m=3
	g.story.choices=[0,0,0]
	g.story.minimal=true
	g.story.controls="stick"
	g.seeds=6
	bay.new_day()
	prepare()
	await frames()
	var a=bed(-2)
	var c=bed(2)
	stroke(a,c,false)
	assert(g.furrow.drawing and g.furrow.cells.size()==5 and not g.tour and g.field.is_empty())
	b.send_finger(2,bed(0),"drag")
	assert(g.furrow.cells.size()==3)
	b.send_finger(2,bed(0),"up")
	assert(g.tour and g.task==Vector3(-2,0,2) and g.field.is_empty())
	assert(finish() and g.completed_jobs==3 and g.field.size()==3)
	assert(g.nearby()==Vector3(0,0,2) and g.hand_action()=="播种")
	g.seeds=2
	stroke(bed(0),bed(-2),false)
	assert(g.furrow.mode==-1 and g.furrow.shortage and g.furrow.cells.size()==2 and g.seeds==2)
	b.send_finger(2,bed(-2),"up")
	assert(finish() and g.seeds==0 and g.completed_jobs==2 and g.field["15"][0]==-1)
	assert(g.hand_action()=="浇水")
	stroke(bed(-1),bed(1))
	assert(finish() and g.completed_jobs==2 and g.field["16"][1] and g.field["17"][1] and not g.field.has("18"))
	assert(g.hand_action()=="已浇")
	var before=g.market_snapshot()
	stroke(bed(-2),bed(0))
	assert(not g.tour and g.task==null and before==g.market_snapshot())
	print("FURROW_SOIL_OK interpolation, undo, preview, reach, stock cap, watering and empty seed bag")
	prepare()
	g.field={"15":[2,false],"16":[0,false],"17":[4,false,"tsd",0],"18":[1,true],"19":[2,false]}
	g.redraw()
	var cargo=g.cargo
	var tomatoes=g.stock("tomato")
	stroke(bed(2),bed(-2))
	assert(g.task==Vector3(2,0,2) and g.work_queue==[Vector3(0,0,2),Vector3(-2,0,2)])
	assert(finish() and g.completed_jobs==3 and g.cargo==cargo+2 and g.stock("tomato")==tomatoes+1)
	assert(g.field["16"]==[0,false] and g.field["17"]==[2,false,"tsd",1] and g.field["18"][1])
	var saved=JSON.parse_string(FileAccess.get_file_as_string(slot))
	assert(saved[3]==g.cargo and saved[4]["17"][3]==1)
	print("FURROW_PICK_OK ordered harvest, skip gaps, regrowing plant, stock saved")
	prepare()
	a=bed(-2)
	c=bed(2)
	stroke(a,c,false)
	b.send_finger(2,c,"cancel")
	stroke(a,c,false)
	b.send_finger(2,Vector2(900,27),"up")
	assert(g.field.is_empty() and not g.tour and g.task==null and not g.locked)
	stroke(a,c,false)
	b.send_finger(3,Vector2(921,440),"down")
	b.send_finger(3,Vector2(989,432),"drag")
	b.send_finger(3,Vector2(989,432),"up")
	b.send_finger(2,c,"up")
	assert(not g.tour and g.zoom!=17.65 and not g.pinching and g.touches.is_empty())
	stroke(a,c,false)
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	b.send_finger(2,c,"up")
	assert(g.field.is_empty() and not g.tour and g.task==null and not g.furrow.drawing)
	stroke(a,c)
	for i in 100:
		if g.completed_jobs==1:break
		g._process(.05)
	assert(g.completed_jobs==1 and g.furrow.running)
	b.send_finger(8,g.journal.HAND,"down")
	b.send_finger(8,g.journal.HAND,"up")
	assert(not g.tour and finish() and g.field.size()==1)
	stroke(bed(-1),bed(2))
	assert(g.tour)
	b.send_finger(5,g.stick.center,"down")
	b.send_finger(5,g.stick.center,"up")
	assert(not g.furrow.running and not g.tour and g.field.size()==1)
	print("FURROW_PAUSE_OK cancel, off-board, pinch, focus, pause, manual controls")
	prepare()
	g.seeds=4
	g.field={"16":[-1,false],"17":[-1,false],"18":[-1,false]}
	g.save_path=bad
	stroke(bed(-1),bed(1))
	assert(finish() and not g.furrow.running and g.seeds==4 and g.field["16"][0]==-1 and g.completed_jobs==0)
	g.save_path=slot
	stroke(bed(-1),bed(1))
	g.story.seed="tsd"
	assert(finish() and g.completed_jobs==0 and g.seeds==4 and g.field["16"][0]==-1)
	g.story.seed="seed"
	g.mobile_ui=false
	g.story.controls="tap"
	mouse(bed(-1),true)
	mouse(bed(1),false)
	assert(g.tour and finish() and g.seeds==1 and g.completed_jobs==3)
	mouse(bed(0),true)
	mouse(bed(0),false)
	assert(not g.tour and g.task!=null and finish() and g.field["17"][1] and not g.field["16"][1])
	g.mobile_ui=true
	print("FURROW_GUARD_OK failed save, changed seed, mouse sweep, single click")
	for n in [0,1,2]:
		g.story.bag.bread=n
		assert(L.invite(g)==(n==2))
	g.story.loaf_line={"flags":[{"who":2,"day":1,"collected":1,"cloth":0,"paid":false}]}
	assert(not L.invite(g))
	g.story.erase("loaf_line")
	g.hero.position=bay.flat(bay.PLACES.B+L.POST)
	g.dst=g.hero.position
	bay.sync(.016)
	g.update_camera(1.)
	for i in [2,11]:
		g.story.m=2
		g.story.choices=[0,0]
		g.story.delivery={"state":"carrying","person":i,"baked":1}
		g.story.bag.bread=2
		assert(bay.mark_resident(i) and W.recipient(g)==i)
		bay.loaves.refresh(bay)
		assert(not L.invite(g) and bay.loaves.point.title=="窗下的小篮")
		bay.activate(bay.loaves.point)
		await frames()
		assert(b.page==40 and b.active.page=="give")
		if i==11:b.active.act("leave")
		b.active.act("close")
		await frames()
		assert(bay.guiding() and bay.trail.focus.resident==i and W.recipient(g)==i)
		if i==11:
			assert(not L.pending(g).is_empty() and g.stock("bread")==1)
			assert(L.retrieve(g))
		var hook=g.hero.position
		g.hero.position=bay.flat(bay.residents.all[i].at)
		g.save_path=bad
		assert(not W.give(b,i) and W.recipient(g)==i and bay.guiding())
		g.save_path=slot
		assert(W.give(b,i) and g.stock("bread")==2 and L.invite(g))
		g.hero.position=hook
	print("FIRST_BASKET_OK stock threshold, no repeats, both addresses preserved, failed handoff and retry")
	for ext in ["",".bak",".tmp"]:
		if FileAccess.file_exists(slot+ext):DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+ext))
	await frames()
	g.get_tree().quit()
