extends RefCounted
const L=preload("res://lunch.gd")
const O=preload("res://plot_orders.gd")
var slot="user://qa_lunch_%d.json"%OS.get_process_id()
var bad="user://qa_no_table_%d/blocked.json"%OS.get_process_id()
var g
var b
var bay
var street

func place(p):
	g.hero.position=bay.flat(p)
	g.dst=g.hero.position
	bay.sync(.016)
	g.update_camera(1.)

func geometry():
	var n=0
	for k in 72:
		for i in range(1,81):
			var r=L.recipe(i,k,i%27,i%5)
			var m=L.measure(r.bits,r.axis,r.offset)
			var other=L.measure(r.bits,r.axis,r.offset,true)
			assert(is_equal_approx(m.part+other.part,1.) and m.count+other.count==7)
			assert(m.clean and m.count in [3,4] and L.score(m,r)==2)
			assert(L.score(other,r)<2 and r.bits==L.recipe(i,k,i%27,0).bits)
			for a in 7:
				assert(r.bits[a].length()<=.762)
				for j in a:assert(r.bits[j].distance_to(r.bits[a])>.266)
			n+=1
	assert(is_equal_approx(L.fraction(0.),.5))
	print("LUNCH_SPLIT_OK ",n," seeded loaves, cuts clear of all 7 toppings, area, opposite plate and request")

func here(k=57):
	assert(L.reserve(g,k))
	street.refresh(bay)
	assert(street.group==L.people(g,k))
	for j in 130:street.cook_time(bay,.05)
	assert(street.arriving(bay)==1.)
	for j in 2:assert(bay.residents.all[street.group[j]].at.distance_to(L.SEAT[j])<.12)

func settle(k,f=1,flipped=false):
	var r=L.recipe(g.day,k,int(L.data(g).get("meals",0)),f)
	return L.serve(g,k,f,1,r.axis,r.offset,flipped)

func advance():
	g.day+=1
	g.clock=8.
	bay.new_day()
	place(L.CORNER)
	assert(L.ticket(g)<0 and street.group.is_empty() and street.at(bay))

func frames(n=2):
	for j in n:await g.get_tree().process_frame

func press(v,key):
	var p=v.zones[key].get_center()
	b.send_finger(3,p,"down")
	b.send_finger(3,p,"up")

func mouse(p,down):
	var e=InputEventMouseButton.new()
	e.position=p
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=down
	g.get_viewport().push_input(e,true)

func run(book):
	if not OS.has_feature("editor"):return
	g=book.game
	g.set_process(false)
	g.sounds.enabled=false
	g.save_path=slot
	g.story.m=3
	g.story.choices=[0,0,0]
	g.story.minimal=true
	g.mobile_ui=true
	g.day=10
	b=book
	bay=g.bay
	street=bay.lunch
	geometry()
	place(Vector2.ZERO)
	assert(not street.enabled and not L.allowed(g,57))
	g.story.sides={"54":{"who":9,"peer":10,"heard":9},"56":{"who":9,"peer":3,"heard":9},"57":{"who":9,"peer":3,"heard":10}}
	assert(not L.allowed(g,54) and L.allowed(g,56) and L.allowed(g,57))
	bay.residents.housed=3
	assert(not L.reserve(g,57))
	bay.residents.housed=-1
	bay.outing.partner=9
	assert(not L.reserve(g,57))
	bay.outing.partner=-1
	var base=g.market_snapshot()
	g.save_path=bad
	assert(not L.reserve(g,57) and base==g.market_snapshot())
	g.save_path=slot
	assert(L.reserve(g,56))
	street.refresh(bay)
	assert(not street.at(bay) and settle(56,0).is_empty())
	g.save_path=bad
	assert(not L.cancel(g) and L.ticket(g)==56)
	g.save_path=slot
	assert(L.cancel(g))
	street.refresh(bay)
	assert(street.group.is_empty() and not bay.can_walk(L.PLACE))
	place(L.CORNER)
	assert(street.at(bay) and L.reserve(g,57))
	street.refresh(bay)
	assert(street.arriving(bay)<.99 and settle(57,0).is_empty())
	here()
	print("LUNCH_ROAD_OK uninvited, occupied, failed booking, away, cancelled, waiting, walked, two seats")
	var plain=g.market_snapshot()
	g.change_item("berry",1-g.stock("berry"))
	g.story.hearth={"pin":4}
	assert(L.enough(g,0) and not L.enough(g,1) and settle(57).is_empty())
	g.story.hearth={}
	g.change_item("berry",1)
	assert(O.sign(g,2))
	g.story.stats.berry=g.story.stats.get("berry",0)+2
	assert(O.keep(g,"berry")==2 and not L.enough(g,1) and settle(57).is_empty())
	g.market_restore(plain)
	g.change_item("berry",2-g.stock("berry"))
	assert(not L.enough(g,5) and not L.enough(g,-1))
	assert(L.serve(g,57,1,1,Vector2.ZERO,0.,false).is_empty())
	assert(L.serve(g,57,1,1,Vector2.RIGHT,NAN,false).is_empty())
	assert(L.serve(g,57,1,1,Vector2.RIGHT,L.recipe(g.day,57,0,1).bits[0].x,false).is_empty())
	assert(settle(56).is_empty())
	g.save_path=bad
	var before=g.market_snapshot()
	assert(settle(57).is_empty() and before==g.market_snapshot())
	g.save_path=slot
	print("LUNCH_STOCK_OK free almond, kitchen, order, wrong plate, wrong meal and failed write")
	street.open(bay)
	var v=b.active
	await frames()
	press(v,"go")
	await frames(26)
	assert(v.phase=="cut")
	press(v,"hint")
	assert(v.guide and v.measure.clean)
	var n=v.puzzle.axis
	var a=v.stage.screen(n*v.puzzle.offset-n.orthogonal()*.93)
	var z=v.stage.screen(n*v.puzzle.offset+n.orthogonal()*.93)
	b.send_finger(2,a,"down")
	b.send_finger(4,z,"up")
	assert(v.finger==2)
	b.send_finger(2,z,"drag")
	b.send_finger(2,z,"cancel")
	assert(v.phase=="cut" and v.finger==-2)
	b.send_finger(2,a,"down")
	b.send_finger(2,a,"up")
	assert(v.phase=="cut" and before==g.market_snapshot())
	mouse(z,true)
	mouse(a,false)
	assert(v.phase=="split" and v.L.score(v.measure,v.puzzle)==2)
	g.go_back()
	assert(v.phase=="cut")
	b.send_finger(5,a,"down")
	b.send_finger(5,z,"up")
	assert(v.phase=="split")
	await frames(13)
	press(v,"swap")
	assert(v.flipped)
	press(v,"again")
	mouse(a,true)
	mouse(z,false)
	assert(not v.flipped and v.phase=="split" and before==g.market_snapshot())
	await frames(13)
	var loaf=g.stock("bread")
	press(v,"serve")
	assert(v.phase=="toast" and v.result.grade==2 and v.result.stamps==1 and g.stock("berry")==1 and g.stock("bread")==loaf)
	var saved=g.market_snapshot()
	assert(settle(57).is_empty() and not L.cancel(g) and not L.reserve(g,54))
	g.go_back()
	press(v,"again_watch")
	press(v,"skip")
	press(v,"next")
	press(v,"next")
	press(v,"memory")
	assert(v.phase=="memory")
	press(v,"review")
	press(v,"skip")
	press(v,"next")
	press(v,"next")
	press(v,"today")
	assert(v.phase=="after" and saved==g.market_snapshot())
	press(v,"end")
	assert(not g.locked)
	print("LUNCH_INPUT_OK touch, cancel, extra finger, reverse mouse, hint, recut, swap, serve once, replay")
	g.restore()
	bay.new_day()
	place(L.CORNER)
	assert(L.paid(g) and L.data(g).patch==1 and L.previous(g,3)!="" and L.active(g)==[3,9])
	assert(L.report(g,57).grade==2)
	street.open(bay)
	v=b.active
	assert(v.phase=="after")
	press(v,"memory")
	press(v,"today")
	press(v,"end")
	g.clock+=1.
	street.refresh(bay)
	assert(street.group.is_empty())
	advance()
	assert(L.previous(g,3)!="" and L.allowed(g,54))
	g.story.m=21
	assert(not L.reserve(g,54))
	g.story.m=3
	here(54)
	g.change_item("bread",-g.stock("bread"))
	assert(settle(54,0).is_empty())
	g.change_item("bread",3)
	g.change_item("orange",2-g.stock("orange"))
	var result=settle(54,3,true)
	assert(result.grade<2 and result.stamps==0 and g.stock("orange")==1 and g.stock("bread")==2)
	advance()
	here(54)
	assert(settle(54,3).stamps==1 and L.report(g,54).grade==2)
	advance()
	here(54)
	assert(settle(54,0).stamps==0 and L.data(g).album.size()==2)
	g.restore()
	assert(L.data(g).meals==4 and g.stock("bread")==0)
	advance()
	street.open(bay)
	v=b.active
	assert(v.phase=="menu")
	press(v,"memory")
	assert(v.k==54 and v.memory==0)
	press(v,"forward")
	assert(v.k==57 and v.memory==1)
	press(v,"prev")
	press(v,"today")
	assert(v.phase=="menu" and v.k==57 and not v.seated)
	press(v,"leave")
	here(56)
	g.change_item("bread",1)
	assert(settle(56,0).grade==2 and L.data(g).patch==0)
	print("LUNCH_DAYS_OK load, leave, new pair, duty, low grade, best result, first stamp per choice, album, both pockets")
	for end in ["",".bak",".tmp"]:
		if FileAccess.file_exists(slot+end):DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+end))
	await frames()
	g.get_tree().quit()
