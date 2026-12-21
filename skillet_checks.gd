extends RefCounted
const M=preload("res://skillet_rules.gd")
var g
var b
var bay
var slot="user://qa_skillet_%d.json"%OS.get_process_id()
var bad="user://qa_no_skillet_%d/out.json"%OS.get_process_id()
func frames(n=3):
	for k in n:await g.get_tree().process_frame
func tap(v,id):
	var point=v.zones[id].get_center()
	b.send_finger(5,point,"down")
	b.send_finger(5,point,"up")
func sale(id,i,d):
	return {"item":id,"who":i,"day":d,"gold":50,"time":456,"note":"试做"}
func batch():
	var meal=M.new()
	assert(meal.prepare(g))
	meal.active=true
	return meal
func cook(r,fps=30):
	for k in 3800:
		r.tick(1./fps)
		for j in 3:
			var p=r.pans[r.order[j]]
			if p.spin<=0. and p.face[p.down]>=(.94 if j==0 else .68):r.tap(j)
		if not r.active:break
	assert(r.cooked==3 and not r.active)
	for j in 3:assert(r.portion(j).feel==("脆" if j==0 else "软"))
func run(book):
	if not OS.has_feature("editor"):return
	b=book
	g=b.game
	bay=g.bay
	g.set_process(false)
	g.sounds.enabled=false
	g.mobile_ui=true
	g.save_path=slot
	g.story.m=3
	g.story.choices=[0,0,0]
	g.story.minimal=true
	g.day=12
	g.clock=9.
	bay.new_day()
	assert(not M.meeting(g) and bay.residents.zone(9)=="E")
	var gold=g.gold
	var food=g.stock("bread")
	var stamps=g.story.stamps
	g.story.stoop={"receipts":[sale("pumpkin",3,11),sale("carrot",9,11)]}
	bay.new_day()
	assert(M.meeting(g) and bay.residents.zone(9)=="B" and "看火" in bay.residents.activity(bay,9))
	bay.residents.housed=9
	assert(not M.meeting(g))
	bay.residents.housed=-1
	bay.outing.partner=3
	assert(not M.meeting(g))
	bay.outing.partner=-1
	bay.lunch.group=[9,7]
	assert(not M.meeting(g))
	bay.lunch.group=[]
	bay.stoop.who=3
	assert(not M.meeting(g))
	bay.stoop.who=-1
	g.clock=11.43
	assert(not M.meeting(g))
	g.clock=15.33
	assert(M.meeting(g))
	g.clock=16.05
	assert(not M.meeting(g))
	g.story.stoop.receipts=[sale("",3,12),sale("carrot",9,10)]
	g.clock=9.
	assert(not M.meeting(g))
	g.story.stoop.receipts=[sale("pumpkin",3,12)]
	assert(not M.meeting(g))
	g.clock=15.5
	assert(M.meeting(g))
	g.clock=9.
	print("SKILLET_SHIFT_OK two windows, overnight schedule, stale and declined purchases, four reservations")
	var samples=0
	for id in M.Goods.IDS:
		g.story.stoop.receipts=[sale(id,3,11),sale(id,9,11)]
		for fav in 3:
			for fps in [15,24,30,60]:
				for slow in [false,true]:
					var x=batch()
					x.slow=slow
					x.fav=fav
					cook(x,fps)
					samples+=1
	g.story.stoop.receipts=[sale("pumpkin",3,11),sale("carrot",9,11)]
	var meal=batch()
	assert(meal.serve(g,true).is_empty())
	for j in 7:meal.tick(.09)
	assert(meal.tap(0)=="flip" and meal.tap(0)=="" and not meal.swap(0,1))
	for j in 9:meal.tick(.09)
	var first=meal.pans[0].face.duplicate()
	assert(meal.swap(0,2) and not meal.swap(-1,0))
	assert(meal.order==[2,1,0] and meal.pans[meal.order[2]].face==first)
	for j in 380:meal.tick(.084)
	assert(meal.pans[0].face.max()==1.46 and not M.cooked_enough(meal.pans[0]))
	cook_partial(meal)
	assert(meal.portion(0).feel=="焦")
	print("SKILLET_HEAT_OK ",samples," heat curves, 2 sides, 3 fires, slow mode, burns and swaps")
	b.enter_house("oven")
	await frames(7)
	var h=b.active
	assert(h.range_table!=null)
	var start=h._nearest_cell(h._xz())
	var actions=[]
	var current=-1
	for j in h.points.size():
		var target=h.points[j]
		actions.append(target.action)
		if target.action=="skillet":current=j
		var path=h.grid.get_point_path(start,h._nearest_cell(target.approach))
		print("TABLE_ROUTE ",target.action," ",target.approach," ",path.size())
		assert(not path.is_empty() and target.approach.distance_to(target.approach.clamp(target.rect.position,target.rect.end))<=1.27)
		assert(h.zones.has(j))
		for k in h.zones.keys():
			if not k is int or k!=j:assert(not h.zones[k].has_point(h.zones[j].get_center()))
	for key in ["market","cook","note","gift:bread","skillet","imprint"]:assert(key in actions)
	var before=h.cam.transform
	h._interact(current)
	await frames(23)
	var v=h.skillet_ui
	assert(v.s.scene=="intro" and not h.hero.visible)
	tap(v,"start")
	tap(v,"slow")
	assert(v.r.slow and v.r.active)
	var at=v.zones.pan0.get_center()
	var dest=v.zones.pan1.get_center()
	b.send_finger(2,at,"down")
	tap(v,"pan2")
	assert(v.dragging==0 and v.r.pans[2].flips==0)
	b.send_finger(2,dest,"drag")
	b.send_finger(2,dest,"up")
	assert(v.r.order==[1,0,2])
	v._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var t=v.r.timer
	assert(v.paused and v.dragging==-1)
	await frames()
	assert(v.r.timer==t)
	tap(v,"resume")
	await frames(2)
	assert(v.r.timer>t)
	tap(v,"close")
	tap(v,"leave")
	assert(h.hero.visible and h.cam.transform==before and not h._panel_open() and M.meeting(g))
	h._exit()
	await frames(7)
	print("SKILLET_TOUCH_OK oven access, labels, swap, two fingers, focus, pause and camera")
	meal=batch()
	cook(meal)
	var old=g.market_snapshot()
	g.save_path=bad
	assert(meal.serve(g,true).is_empty() and g.market_snapshot()==old)
	g.save_path=slot
	var result=meal.serve(g,true)
	assert(result.match==2 and result.stamps==1 and not M.parcel(g).is_empty())
	assert(meal.serve(g,true).is_empty() and not M.meeting(g))
	g.story.skillet={}
	g.restore()
	assert(not M.parcel(g).is_empty() and not M.meeting(g))
	var recipient=bay.residents.all[0]
	g.hero.position=bay.flat(Vector2.ZERO)
	assert(M.deliver(g,0).is_empty())
	g.hero.position=bay.flat(recipient.at)
	assert(M.deliver(g,3).is_empty())
	old=g.market_snapshot()
	g.save_path=bad
	assert(M.deliver(g,0).is_empty() and g.market_snapshot()==old)
	g.save_path=slot
	assert(M.deliver(g,0).love==1 and M.deliver(g,0).is_empty())
	assert(g.gold==gold and g.story.stamps==stamps+2 and g.stock("bread")==food)
	g.day+=1
	assert(not M.later(g,0).is_empty() and M.later(g,7).is_empty() and not M.meeting(g))
	var oranges=g.stock("orange")
	old=g.market_snapshot()
	g.save_path=bad
	assert(M.receive(g,0)=="" and g.market_snapshot()==old)
	g.save_path=slot
	assert(M.receive(g,0)=="orange" and g.stock("orange")==oranges+1)
	assert(M.receive(g,0)=="" and M.later(g,0)=="")
	g.story.stoop.receipts=[sale("berry",9,g.day-1)]
	bay.new_day()
	meal=batch()
	cook(meal)
	assert(meal.serve(g,false).match==2 and g.stock("bread")==food+1)
	assert(M.parcel(g).is_empty() and meal.serve(g,false).is_empty())
	for i in 12:
		if i in M.PEOPLE:continue
		var id=M.RETURN[i]
		assert(id in M.Goods.IDS)
		var saved=g.stock(id)
		g.hero.position=bay.flat(bay.residents.all[i].at)
		g.story.skillet.parcel={"item":"bread","feel":M.TASTE[i],"a":.71,"b":.72}
		g.parcel_bag.follow(g,.05,.1,0.)
		assert(g.parcel_bag.shown)
		assert(not M.deliver(g,i).is_empty())
		g.parcel_bag.follow(g,.05,.2,0.)
		assert(not g.parcel_bag.shown and M.wrapped(g,i).is_empty())
		g.day+=3
		assert(M.later(g,i).length()>12)
		assert(M.receive(g,i)==id and g.stock(id)==saved+1)
		assert(M.receive(g,i)=="" and g.stock(id)==saved+1)
	print("SKILLET_WRAPPER_OK ten recipients, hand poses, three-day delay, no duplicate thank-you")
	print("SKILLET_SAVE_OK failure rollback, re-entry, carried parcel, in-person handoff, next-day reply, own share")
	for ext in ["",".bak",".tmp"]:
		if FileAccess.file_exists(slot+ext):DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+ext))
	await frames()
	g.get_tree().quit()
func cook_partial(meal):
	for k in 560:
		meal.tick(.05)
		for j in 3:
			var pan=meal.pans[meal.order[j]]
			if pan.face[pan.down]>=.67:meal.tap(j)
		if not meal.active:break
	assert(meal.cooked==3)
