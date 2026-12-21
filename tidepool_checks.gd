extends RefCounted
const T=preload("res://tide_exchange.gd")
const O=preload("res://plot_orders.gd")
var slot="user://qa_beach_%d.json"%OS.get_process_id()
var bad="user://qa_beach_block_%d/blocked.json"%OS.get_process_id()
var g
func frames(n):
	for j in n:await g.get_tree().process_frame
func place(v):
	g.hero.position=g.bay.flat(v)
	g.dst=g.hero.position
	g.bay.sync(.03)
	g.update_camera(1.)
func push(m,d,rate):
	var old=m.at
	var shots=m.count
	var predicted=m.preview(d)
	assert(m.at==old and shots==m.count)
	assert(m.launch(d))
	assert(not m.launch(d))
	for f in 450:
		if not m.moving:break
		m.step(1./rate)
	assert(not m.moving and m.at.distance_to(predicted[-1])<.0001)
	return m.at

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
	g.day=14
	var bay=g.bay
	place(T.START)
	var boots=bay._link("B","boots")
	assert(bay.hidden_sample(boots) and not T.ready(g) and not T.adopt(g))
	g.story.basket={"flags":1,"last":0,"paid":14}
	assert(O.lines(g,0,true)==O.REPLY[0] and O.lines(g,0,false)==O.NEXT[0])
	assert("靴子" in O.memory(g,3) and O.memory(g,8)=="")
	place(T.END)
	assert(not T.adopt(g))
	place(T.START)
	g.save_path=bad
	assert(not T.adopt(g) and not T.rescued(g))
	g.save_path=slot
	bay.activate(boots)
	await frames(19)
	assert(g.locked and not g.hero.visible and book.active.street)
	g.go_back()
	await frames(2)
	assert(not g.locked and g.hero.visible and not T.rescued(g))
	assert(T.adopt(g) and not T.adopt(g))
	g.restore()
	assert(T.carry(g) and bay.hidden_sample(boots) and "提篮" in O.memory(g,3))
	print("BEACH_STORY_OK  early, far, leave, rollback, basket restore, letters")
	bay.shells.pin(bay)
	assert(bay.guiding() and not bay.trail.arrived)
	place(T.END)
	assert(bay.trail.arrived and bay.at_point(bay.shells.point))
	assert(bay.nearest().target=="shells" and bay._keep_action(bay.nearest()))
	assert(not bay.coast.close_by(bay).is_empty())
	bay.trigger(34)
	await frames(21)
	var v=book.active
	var m=v.m
	var p=v.project(T.GLASS[0][0])
	book.send_finger(2,v.project(m.at),"down")
	book.send_finger(2,p,"drag")
	book.send_finger(4,p,"down")
	book.send_finger(4,p,"up")
	assert(m.count==0 and v.finger_id==2 and not v.path.is_empty())
	book.send_finger(2,p,"cancel")
	assert(m.count==0 and v.finger_id==-1)
	book.send_finger(1,p,"down")
	book.send_finger(1,p,"up")
	await frames(39)
	assert(m.count==1 and m.tint==1 and v.last.is_finite())
	var undo=v.UNDO.get_center()
	book.send_finger(5,undo,"down")
	book.send_finger(5,undo,"up")
	assert(m.tint==0 and m.at==T.INIT and m.count==1)
	var wrong=v.project(T.HOMES[0][2])
	book.send_finger(5,wrong,"down")
	book.send_finger(5,wrong,"up")
	await frames(36)
	assert(m.stage==0 and m.hit==2 and not m.exchange(g))
	g.go_back()
	await frames(2)
	assert(not g.locked and g.hero.visible)
	print("BEACH_TOUCH_OK  two fingers, cancel, undo, wrong size, separate fishing, return")
	for l in 4:
		for j in 3:
			var end=Vector2.INF
			for fps in [15,24,30,60,120]:
				var sim=T.new()
				sim.layout=l
				sim.at=T.INIT if not j else T.shell_place(l,j-1)
				sim.stage=j
				for k in 6:
					push(sim,T.HOMES[l][j],fps)
					if sim.hit==j:break
				assert(sim.hit==j)
				if end.is_finite():assert(end.distance_to(sim.at)<.00001)
				end=sim.at
	print("BEACH_MOTION_OK  all 12 handovers at five simulation rates agree with preview")
	var coupons=g.story.stamps
	var shells=g.stock("shell")
	for n in 5:
		g.day=14+n
		place(T.END)
		m=T.new()
		m.setup(g)
		assert(m.stage==0 and m.layout==n%4)
		if n<3:push(m,T.GLASS[m.layout][n%2],30)
		for j in 3:
			var d=T.HOMES[m.layout][j]
			for attempt in 12:
				push(m,d,30)
				if m.hit==j:break
				if attempt==6:m.at=T.INIT if not j else T.shell_place(m.layout,j-1)
			assert(m.hit==j)
			var previous=g.story.duplicate(true)
			g.save_path=bad
			assert(not m.exchange(g) and g.story==previous and m.stage==j)
			g.save_path=slot
			assert(m.exchange(g))
			assert(not m.exchange(g))
			var old=m
			g.restore()
			m=T.new()
			m.setup(g)
			assert(m.stage==old.stage and m.layout==n%4)
			if j<2:assert(m.count==old.count and m.tint==old.tint)
		assert(T.today(g) and T.visits(g)==n+1 and not m.launch(Vector2.ZERO))
		assert(g.stock("shell")==shells+n+1 and g.story.stamps==coupons+mini(n+1,3))
		place(Vector2(-2.72,-1.45))
		assert(bay.shells.notes.size()==mini(n+1,3))
		bay.activate(bay.shells.bell)
		await frames(16)
		assert(g.locked and book.active.score.size()==mini(n+1,3))
		g.go_back()
		await frames(2)
	assert(O.sign(g,0) and O.data(g).repeat and O.lines(g,0,true)==O.AGAIN[0])
	print("BEACH_PROGRESS_OK  15 save failures and retries, reloads, five tides, chimes, receipt")
	for end in ["",".bak",".tmp"]:
		if FileAccess.file_exists(slot+end):DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+end))
	g.get_tree().quit()
