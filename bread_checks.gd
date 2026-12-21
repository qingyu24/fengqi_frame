extends RefCounted
const L=preload("res://bread_line.gd")
var slot="user://qa_loaves_%d.json"%OS.get_process_id()
var bad="user://qa_no_loaves_%d/out.json"%OS.get_process_id()
var g
var b
var bay
var lane
var here

func frames(n=3):
	for k in n:await g.get_tree().process_frame
func place(p):
	g.hero.position=bay.flat(p)
	g.dst=g.hero.position
	bay.sync(.016)
	g.update_camera(1.)
func begin():
	lane.refresh(bay)
	lane.cool=0.
	lane.tick(bay,.02,here)
func advance():
	for i in 530:
		lane.tick(bay,.04,here)
		bay.residents.update(bay,.04)
		if lane.who<0 or lane.saved:return
	assert(false)
func tap(v,k):
	var pos=v.zones[k].get_center()
	b.send_finger(1,pos,"down")
	b.send_finger(1,pos,"up")
func run(book):
	if not OS.has_feature("editor"):return
	b=book
	g=b.game
	g.set_process(false)
	g.sounds.enabled=false
	g.mobile_ui=true
	bay=g.bay
	lane=bay.loaves
	here=bay.PLACES.B+L.POST
	g.save_path=slot
	g.day=12
	g.clock=9.
	g.story.m=3
	g.story.choices=[0,0,0]
	g.story.minimal=true
	g.story.bag.bread=5
	g.gold=75
	bay.new_day()
	assert(not L.hang(g,0,false,g.day))
	place(here)
	assert(L.nearby(g) and bay.nearest().target=="loaves" and bay.can_walk(here))
	for door in bay.doors:
		if door.zone=="B":assert(bay.can_walk(bay.world_point(door)))
	assert(lane.mode=="ready")
	g.clock=19.
	lane.refresh(bay)
	assert(lane.mode=="quiet")
	g.clock=9.
	g.story.stoop={"receipts":[{"gold":50,"time":456,"note":"试做","day":11,"who":3,"item":"pumpkin"},{"gold":50,"time":456,"note":"试做","day":11,"who":9,"item":"carrot"}]}
	bay.new_day()
	place(here)
	lane.refresh(bay)
	assert(lane.mode=="skillet")
	g.story.erase("stoop")
	print("WINDOW_STREET_OK walkable shop doors, hook, morning, breakfast and evening")
	var old=g.market_snapshot()
	g.save_path=bad
	assert(not L.hang(g,0,false,g.day) and old==g.market_snapshot())
	g.save_path=slot
	assert(not L.hang(g,3,false,g.day) and not L.hang(g,1,true,g.day-1))
	assert(L.hang(g,0,false,g.day) and g.stock("bread")==4)
	assert(not L.hang(g,1,true,g.day))
	old=g.market_snapshot()
	g.save_path=bad
	assert(not L.retrieve(g) and old==g.market_snapshot())
	g.save_path=slot
	assert(L.retrieve(g) and not L.retrieve(g) and g.stock("bread")==5)
	assert(L.hang(g,1,true,g.day) and g.gold==57)
	assert(L.retrieve(g) and not L.retrieve(g) and g.gold==75)
	g.story.loaf_line={"flags":[null,{"day":1,"cloth":0,"paid":true,"who":0},{"who":2,"day":42,"collected":42,"cloth":1,"paid":false}],"pending":{"day":12,"cloth":2,"paid":0}}
	assert(L.flags(g).is_empty() and L.pending(g).is_empty())
	g.story.erase("loaf_line")
	print("WINDOW_LEDGER_OK stock, coins, double taps, malformed records, date and failed save rollback")
	var camera=g.cam.transform
	var visible=g.hero.visible
	bay.activate(lane.point)
	var v=b.active
	await frames()
	assert(v.page=="give")
	var start=v.zones.cloth2.get_center()
	var end=Vector2(322,468)
	b.send_finger(1,start,"down")
	b.send_finger(1,end,"drag")
	b.send_finger(2,end,"up")
	b.send_finger(1,end,"cancel")
	assert(v.choice==0)
	b.send_finger(1,start,"down")
	b.send_finger(1,end,"drag")
	b.send_finger(1,end,"up")
	assert(v.choice==2)
	tap(v,"leave")
	assert(v.page=="wait" and g.stock("bread")==4)
	tap(v,"undo")
	assert(v.page=="take")
	v.back()
	assert(v.page=="wait")
	tap(v,"watch")
	v.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await frames()
	assert(v.on_watch==0.)
	v.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	v.back()
	v.back()
	await frames()
	assert(not g.locked and g.hero.visible==visible and g.cam.transform==camera)
	print("WINDOW_FOCUS_OK cancelled second touch, cloth drag, back, watch pause, camera restore")
	g.clock=19.
	begin()
	assert(lane.who==-1)
	g.clock=9.
	g.day+=1
	bay.new_day()
	place(here)
	bay.residents.housed=0
	begin()
	assert(lane.who==1)
	bay.residents.housed=-1
	bay.outing.partner=1
	lane.tick(bay,.01,here)
	assert(lane.who<0)
	bay.outing.partner=-1
	begin()
	assert(lane.who==0 and L.collect(bay,bay.residents.all[0]).is_empty())
	g.save_path=bad
	advance()
	assert(not L.pending(g).is_empty() and L.flags(g).is_empty())
	g.save_path=slot
	begin()
	advance()
	assert(L.served(g) and lane.mode=="sold" and not L.hang(g,1,true,g.day))
	assert(not L.retrieve(g) and L.latest(g,0)==L.LETTERS[0][2])
	assert(L.recent(g).day==12 and L.recent(g).collected==13)
	g.gold=180
	for d in range(14,21):
		g.day=d
		bay.new_day()
		place(here)
		assert(L.hang(g,d%3,true,d))
		begin()
		advance()
		assert(L.served(g))
	assert(L.flags(g).size()==6 and L.flags(g)[0].collected==15 and g.gold==54)
	var restore=JSON.parse_string(FileAccess.get_file_as_string(slot))
	assert(restore[6].loaf_line.flags.size()==6 and restore[6].loaf_line.flags[5].collected==20)
	print("WINDOW_NEIGHBOURS_OK reserved actors, overnight, arrival, retry, six saved flags and daily limit")
	for ext in ["",".bak",".tmp"]:
		if FileAccess.file_exists(slot+ext):DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+ext))
	await frames()
	g.get_tree().quit()
