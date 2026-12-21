extends RefCounted
const L=preload("res://lunch.gd")
const N=preload("res://shared_notes.gd")
const Guests=preload("res://lunch_neighbours.gd")
const Table=preload("res://lunch_table.gd")
var stage
var tray
var enabled=false
var placed=""
var last_day=-1
var group=[]
var steps={}
var pace=[]
var location={"title":"街角餐桌","target":"lunch","zone":"B","pos":Vector3(1.42,.05,3.41),"height":1.1,"node":null,"npc":null}
var patch_seen=-2

func reset(b):
	enabled=false
	last_day=b.game.day
	group=[]
	steps.clear()
	placed=""
	patch_seen=-2
	refresh(b)
	if L.paid(b.game):
		for j in group.size():
			var n=b.residents.all[group[j]]
			n.at=L.SEAT[j]
			n.way.clear()
			b.residents._rehome(b,n)

func at(b):
	if not enabled or b.active!="B":return false
	var foot=b.xz(b.game.hero.position)
	return foot.distance_to(L.CORNER)<1.23 or L.RECT.grow(.87).has_point(foot)

func _table(b):
	var g=b.game
	var d=L.data(g)
	var style=int(d.get("style",1))
	var filled=L.paid(g)
	var key="%d/%s/%s"%[style,filled,not group.is_empty()]
	if key==placed and is_instance_valid(stage):return
	placed=key
	if is_instance_valid(stage):
		stage.hide()
		stage.queue_free()
	stage=g.group(g,b.flat(L.PLACE)+Vector3.UP*.65)
	stage.scale=Vector3.ONE*.58
	var board=Table.new()
	stage.add_child(board)
	board.build(true,L.FOOD[int(d.receipt.f)] if filled else "plain",style)
	var detail=g.group(stage)
	for s in [-1.,1.]:
		if filled:
			g.ball(detail,s*1.67,.139,.18,.57,.16,.42,"c17b37")
			for j in 3:g.ball(detail,s*1.67+.1*(j-1),.213,.18,.032,.033,.211,"fee19b")
		else:
			g.box(detail,s*1.69,.105,.18,.45,.06,.32,"e7733e").rotation.y=.3*s
			g.box(detail,s*1.69,.143,.18,.34,.018,.21,"ffe3a6").rotation.y=.3*s
			g.ball(detail,s*1.69,.184,.18,.098,.06,.098,"c33d24")
	# Two pennants stay on the flower fence after the plates have been cleared.
	var progress=int(d.get("meals",0))
	for j in mini(progress,6):
		var x=-1.63+j*.666
		var cloth=["d65338","2a8891","ecb24d"][j%3]
		g.rod(detail,Vector3(x,-1.1,1.47),Vector3(x,-.27,1.47),.055,"88502c")
		g.box(detail,x+.187,-.41,1.47,.395,.248,.054,cloth)
		g.ball(detail,x+.18,-.41,1.503,.123,.125,.04,"fff1cc")
	g.batch(detail)

func refresh(b):
	var g=b.game
	if not enabled and not L.opened(g):return
	var r=b.residents
	if not enabled:
		enabled=true
		b.grid.fill_solid_region(Rect2i(103,8,13,7),true)
	var expected=L.active(g)
	if expected.has(r.housed) or expected.has(b.outing.partner) or (not expected.is_empty() and not L.paid(g) and L.busy(g,L.ticket(g))!=""):expected=[]
	if expected!=group:
		var previous=group
		group=expected
		steps.clear()
		for i in previous:
			if i not in group and i!=r.housed and i!=b.outing.partner:r._depart(b,r.all[i],r._shift(i,g.clock))
		for j in group.size():
			var n=r.all[group[j]]
			n.way.clear()
			n.still=0.
			var route=b.grid.get_point_path(b.nearest_cell(n.at),b.nearest_cell(L.SEAT[j]))
			for p in route:r._append(n,p)
			r._append(n,L.SEAT[j])
			steps[n.id]=maxi(1,n.way.size())
	location.title="街角餐桌" if not L.paid(g) else "桌上的留言"
	var patch=int(L.data(g).get("patch",-1))
	if r.all[3].built and patch_seen!=patch:
		Guests.attach_pocket(r.all[3].actor,patch)
		patch_seen=patch
	if b.xz(g.hero.position).distance_squared_to(L.PLACE)<255.:
		_table(b)
		stage.show()
	elif is_instance_valid(stage):stage.hide()

func arriving(b):
	if group.size()!=2:return 0.
	var remaining=0.
	for i in group:remaining+=float(b.residents.all[i].way.size())/float(steps[i])
	return clampf(1.-remaining*.5,0.,1.)

func advance(b,n,dt):
	var was=n.at
	var length=dt*(2.92 if n.id not in [1,2] else 2.24)
	while not n.way.is_empty() and length>.0:
		var d=n.at.distance_to(n.way[0])
		n.at=n.at.move_toward(n.way[0],length)
		if d>length:break
		length-=d
		n.way.pop_front()
	if n.way.is_empty():n.heading=.35 if n.id==group[0] else -.35
	elif n.at!=was:n.heading=atan2(n.at.x-was.x,n.at.y-was.y)
	if was!=n.at:b.residents._rehome(b,n)
	return was.distance_to(n.at)/maxf(.00001,dt)

func cook_time(b,dt):
	for i in group:advance(b,b.residents.all[i],minf(.10,dt)*6.)

func draw(b,u):
	if not enabled or b.active!="B" or not is_instance_valid(stage):return
	var focus=b.guiding() and b.trail.focus==location
	if not focus and b.xz(b.game.hero.position).distance_to(L.PLACE)>5.:return
	var cam=b.game.cam
	var top=stage.global_position+Vector3.UP*.87
	if cam.is_position_behind(top):return
	var pin=cam.label_at(top)
	b.label(u,pin,location.title,location,b.GOLD)
	var screen=cam.label_at(stage.global_position)
	var w=clampf(screen.distance_to(cam.label_at(stage.global_position+Vector3.RIGHT*1.28)),46.,140.)
	var rect=Rect2(screen-Vector2(w,.4*w),Vector2(2*w,.988*w)).intersection(Rect2(30,122,1220,537))
	if rect.has_area():b.signs.append([rect,location])

func pin(book,key):
	var b=book.game.bay
	var g=book.game
	if not L.paid(g):
		var why=L.busy(g,key)
		if why!="":
			book.close()
			g.say(why)
			return false
		if not L.reserve(g,key):
			book.close()
			g.say("没能记下约定，请稍后再试。")
			return false
	book.close()
	refresh(b)
	b.mark_point(location)
	if not L.paid(g):
		var pair=L.people(g,key)
		g.say(N.name_of(pair[0])+"和"+N.name_of(pair[1])+"会自己走到街角餐桌。")
	return true

func open(b):
	var g=b.game
	if g.locked or not at(b):return
	b.unmark()
	b.clear()
	var book=g.book
	book.wipe()
	book.root.get_child(0).hide()
	book.page=34
	book.active=load("res://lunch_view.gd").new()
	book.root.add_child(book.active)
	book.active.start(book)
