extends RefCounted
const D=preload("res://stoop.gd")
var slot="user://qa_stoop_%d.json"%OS.get_process_id()
var bad="user://qa_no_stoop_%d/fail.json"%OS.get_process_id()
var g
var b
var bay
var lane

func place(p):
	g.hero.position=bay.flat(p)
	g.dst=g.hero.position
	bay.sync(.016)
	g.update_camera(1.)
func frames(n=3):
	for k in n:await g.get_tree().process_frame
func tap(v,key):
	var p=v.zones[key].get_center()
	b.send_finger(5,p,"down")
	b.send_finger(5,p,"up")
func advance(n):
	for i in n:
		lane.tick(bay,.1)
		bay.residents.update(bay,.1)
func until(action,limit=810):
	for t in limit:
		if lane.phase==action:return true
		advance(1)
	return false
func run(book):
	if not OS.has_feature("editor"):return
	b=book
	g=b.game
	g.set_process(false)
	g.sounds.enabled=false
	g.save_path=slot
	g.story.m=2
	g.story.choices=[0,0]
	g.story.minimal=true
	g.mobile_ui=true
	bay=g.bay
	lane=bay.stoop
	g.day=20
	bay.new_day()
	place(D.PORT)
	assert(not D.at(g) and not D.stock(g,D.EMPTY,D.MID,0))
	g.story.m=3
	g.story.choices=[0,0,0]
	g.cargo=7
	g.story.hearth={"pin":0}
	g.story.basket={"who":0,"start":0}
	g.story.stats.carrot=4
	place(D.PORT)
	assert(D.at(g) and D.spare(g,"carrot")==1)
	assert(not D.stock(g,["carrot","carrot",""],D.MID,0))
	var old=g.market_snapshot()
	g.save_path=bad
	assert(not D.stock(g,["carrot","",""],D.MID,0) and old==g.market_snapshot())
	g.save_path=slot
	assert(not D.stock(g,["slime","",""],D.MID,0))
	assert(not D.stock(g,["carrot","",""],[3,0,1],0))
	assert(D.stock(g,["carrot","",""],D.MID,1) and g.cargo==6)
	assert(D.stock(g,["","","carrot"],D.MID,2) and g.cargo==6)
	assert(D.stock(g,D.EMPTY,D.MID,2) and g.cargo==7)
	print("STOOP_PANTRY_OK recipe, order, bogus item, stock rollback, move and withdraw")
	g.story.hearth={}
	g.story.basket={}
	g.story.bag.berry=4
	g.story.bag.pumpkin=2
	var before=g.cam.transform
	lane.open(bay)
	var v=b.active
	await frames()
	var p=v.zones.add0.get_center()
	var a=v.zones.slot1.get_center()
	b.send_finger(1,p,"down")
	b.send_finger(1,a,"drag")
	b.send_finger(2,a,"down")
	b.send_finger(2,a,"up")
	v.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	v.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	b.send_finger(1,a,"up")
	assert(v.bag==D.EMPTY)
	b.send_finger(1,p,"down")
	b.send_finger(1,a,"drag")
	b.send_finger(1,a,"up")
	assert(v.bag==["","carrot",""])
	tap(v,"slot1")
	tap(v,"tag2")
	tap(v,"cloth")
	tap(v,"close")
	assert(v.mode=="confirm")
	tap(v,"cancel")
	tap(v,"close")
	tap(v,"discard")
	assert(not g.locked and g.cargo==7 and g.hero.visible and D.slots(g)==D.EMPTY and g.cam.transform.is_equal_approx(before))
	print("STOOP_TOUCH_OK drag, second finger, focus, cloth, confirmation, discard and camera")
	var matrix=0
	for day in range(4,64):
		g.day=day
		for i in 12:
			var wishes=D.wish(g,i)
			assert(wishes[0]!=wishes[1])
			assert(D.choose(g,i,[wishes[1],wishes[0],""],D.MID)==1)
			assert(D.choose(g,i,[wishes[1],wishes[0],""],[2,2,2])==-1)
			assert(D.choose(g,i,["fish","",""],[0,0,0])==0)
			matrix+=1
		var list=D.lineup(g)
		assert(list.size()==3 and list[0]!=list[1] and list[0]!=list[2] and list[1]!=list[2])
	g.day=19
	bay.new_day()
	place(D.PORT)
	var first=D.lineup(g).front()
	bay.outing.partner=first
	assert(first not in D.lineup(g))
	bay.outing.partner=-1
	bay.residents.housed=first
	assert(first not in D.lineup(g))
	bay.residents.housed=-1
	bay.lunch.group=[first]
	assert(first not in D.lineup(g))
	bay.lunch.group=[]
	g.story.m=21
	assert(not D.unlocked(g,10))
	g.story.m=3
	print("STOOP_TASTE_OK ",matrix," shopping forecasts, rain, dry, tea, lunch, outing and duty")
	var initial=g.gold
	assert(D.stock(g,["carrot","carrot","carrot"],[0,0,0],0))
	lane.refresh(bay)
	place(Vector2(23.6,-1.29))
	assert(not D.at(g) and not D.stock(g,D.EMPTY,D.MID,0))
	assert(until("look"))
	g.save_path=bad
	old=g.market_snapshot()
	advance(34)
	assert(old==g.market_snapshot() and lane.paused and D.till(g)==0 and D.visits(g).is_empty())
	g.save_path=slot
	lane.refresh(bay)
	advance(1730)
	assert(D.slots(g)==D.EMPTY and D.till(g)==33 and g.gold==initial and g.cargo==4)
	assert(D.visits(g).size()==3 and D.history(g).size()==3 and not D.collect(g))
	advance(720)
	assert(D.till(g)==33 and D.history(g).size()==3)
	place(D.PORT)
	old=g.market_snapshot()
	g.save_path=bad
	assert(D.collect(g)==0 and old==g.market_snapshot())
	g.save_path=slot
	assert(D.collect(g)==33 and g.gold==initial+33 and not D.collect(g))
	g.restore()
	assert(D.till(g)==0 and g.gold==initial+33 and D.visits(g).size()==3)
	print("STOOP_TILL_OK away trading, three visits, failed sale, failed payout, reload, exactly once")
	assert(D.stock(g,["berry","",""],[2,0,0],0))
	lane.refresh(bay)
	advance(340)
	assert(D.till(g)==0 and g.stock("berry")==3 and D.slots(g)[0]=="berry")
	g.day+=1
	bay.new_day()
	place(D.PORT)
	assert(D.visits(g).is_empty() and D.slots(g)[0]=="berry")
	advance(1830)
	assert(D.visits(g).size()==3 and D.till(g)==0 and D.slots(g)[0]=="berry")
	assert(D.stock(g,D.EMPTY,D.MID,0) and g.stock("berry")==4)
	g.story.rain_song={"flags":1,"notes":[0,1,2,3,4,3,2,1]+D.Music.blank().slice(8),"day":20,"chime":true}
	g.day=21
	g.clock=8.7
	bay.new_day()
	place(D.PORT)
	assert(D.hears(g,3) and D.lineup(g)[0]==3)
	assert(until("listen"))
	advance(70)
	assert(lane.strolled and D.visits(g).is_empty() and D.till(g)==0)
	assert(D.stock(g,["pumpkin","",""],[0,0,0],0))
	lane.refresh(bay)
	advance(740)
	assert(D.visits(g)==[3] and D.till(g)==64 and D.history(g)[0].heard)
	g.day=22
	assert("金瓜" in D.memory(g,3))
	assert(D.regular(g,3)>=1)
	print("STOOP_DAYS_OK retained stock, refusal, next day, idle listener, melody, memory")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(slot+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
	await frames()
	g.get_tree().quit()
