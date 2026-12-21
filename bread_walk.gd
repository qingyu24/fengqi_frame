extends RefCounted
const Line=preload("res://bread_line.gd")
const Meal=preload("res://skillet_rules.gd")
const OVEN=Vector2(-1.82,-2.22)
const DOORSTEP=Vector2(22.18,-3.47)
var point={"zone":"B","target":"loaves","title":"面包篮","pos":Vector3(-3.08,.04,-1.82),"node":null,"height":1.65}
var sound=preload("res://oven_sounds.gd").new()
var pose=preload("res://stoop_pose.gd").new()
var who=-1
var goal=Vector2.ZERO
var mode="quiet"
var phase=""
var elapsed=0.
var cool=0.
var refresh_time=0.
var close=false
var message=""
var speak=0.
var announced=false
var saved=false
var active=false
var previous=-1

func reset():
	who=-1
	previous=-1
	saved=false
	pose.clear()
	phase=""
	mode="quiet"
	refresh_time=0.
	speak=0.
	announced=false
	active=false
	cool=1.5
	sound.hush()

func _refresh(b):
	var g=b.game
	var pending=not Line.pending(g).is_empty()
	var served=Line.served(g)
	var hot=Meal.meeting(g)
	var was=mode
	if hot:mode="skillet"
	elif served:mode="sold"
	elif g.clock<18.5:mode="ready"
	else:mode="quiet"
	if mode!=was:announced=false
	point.title="挂着的面包" if pending else "窗下的布签" if not Line.flags(g).is_empty() else ("窗下的小篮" if g.story.m<3 else "留一份面包")
	if b.parts.has("B"):
		b.parts.B.hook.refresh(g)
	active=pending
	previous=int(Line.recent(g).get("who",-1))
	refresh_time=.33

func refresh(b):
	refresh_time=0.
	_refresh(b)

func _release(b,resume):
	pose.clear()
	if who>=0 and resume:
		var n=b.residents.all[who]
		b.residents._depart(b,n,b.residents._shift(who,b.game.clock))
	who=-1
	phase=""
	elapsed=0.
	cool=2.5
	saved=false

func _begin(b,hero):
	var best=INF
	var next=-1
	var dst=b.PLACES.B+Line.POST
	var known=preload("res://clockwork_book.gd").ledger(b.game)
	for n in b.residents.all:
		if n.p.zone!="B" or not Line.eligible(b,n.id) or n.still>.05:continue
		if b.pending.get("resident",-1)==n.id or (b.guiding() and b.trail.focus.get("resident",-1)==n.id):continue
		# After breakfast the same two neighbours are almost always closest.
		# Let a new neighbour stop by first when there is one on this street.
		var cost=n.at.distance_to(dst)+(12. if n.id==previous else 0.)+(24. if known.has(str(n.id)) else 0.)
		if cost<best:
			next=n.id
			best=cost
	if next<0:return
	var visitor=b.residents.all[next]
	var feet=b.PLACES.B+Vector2(-2.99,-1.89)
	# Approach from the unoccupied side of the window. Don't cut through the farmer.
	var candidates=[Vector2(-.74,-.18),Vector2(.62,-.18),Vector2(-.97,.21),Vector2(.91,.2)]
	var score=INF
	var chosen=Vector2.ZERO
	for d in candidates:
		var pt=feet+d
		if not b.can_walk(pt):continue
		var weight=pt.distance_to(visitor.at)*.36+d.length()+maxf(0.,1.12-pt.distance_to(hero))*9.
		for peer in b.residents.near:
			if peer!=visitor:weight+=maxf(0.,1.-peer.at.distance_to(pt))*6.
		if weight<score:
			score=weight
			chosen=pt
	if score==INF:return
	goal=chosen
	if not b.residents.street_walk(b,visitor,goal,hero):
		b.residents._depart(b,visitor,b.residents._shift(next,b.game.clock))
		return
	who=next
	saved=false
	phase="arrive"
	elapsed=0.

func tick(b,dt,here):
	var g=b.game
	var offset=here-DOORSTEP
	var dist=offset.length()
	close=dist<10.
	speak=maxf(0.,speak-dt)
	refresh_time-=dt
	if refresh_time<=0.:_refresh(b)
	sound.tick(g,dt,mode,offset)
	if dist>11.:announced=false
	if not announced and mode=="skillet" and dist<6.5 and b.active=="B" and g.msg_time<.65 and not g.photo and not g.tour and not b.guiding() and not b.ducks.focused():
		announced=true
		message="面包房里传来三声锅响。麦芽把凳子搬出来了。"
		speak=3.4
	if who>=0:
		var taken=who==b.residents.housed or who==b.outing.partner or who==b.stoop.who or who in b.lunch.group
		if taken or not Line.Goods.unlocked(g,who) or (not saved and not active):
			_release(b,not taken)
		return
	cool-=dt
	if not active or cool>0. or g.clock>=18.5:return
	cool=1.18
	_begin(b,here)

func step(b,n,dt,hero):
	var g=b.game
	var r=b.residents
	var pace=0.
	n.still=maxf(0.,n.still-dt)
	if n.still<=0.:
		elapsed+=dt
		match phase:
			"arrive":
				pace=r.street_step(b,n,dt)
				if n.way.is_empty():
					n.heading=atan2(b.PLACES.B.x-2.99-n.at.x,b.PLACES.B.y-2.716-n.at.y)
					phase="look"
					elapsed=0.
			"look":
				if elapsed>1.64:
					phase="pay"
					elapsed=0.
			"pay":
				if not saved and elapsed>=1.05:
					var receipt=Line.collect(b,n)
					if receipt.is_empty():
						_release(b,true)
						cool=8.
						if close:g.say("面包还在篮子里，没能记下这次领取。")
					else:
						saved=true
						refresh(b)
						if close:
							sound.effect(g,"paper")
							message=Line.Names.name_of(n.id)+"拿走了面包，把"+Line.STITCHES[int(receipt.cloth)]+"布签系在檐下。"
							speak=3.85
				if saved and elapsed>1.74:
					n.heading=atan2(hero.x-n.at.x,hero.y-n.at.y)
				if saved and elapsed>2.7:
					phase="carry"
					elapsed=0.
					var slot=r._shift(n.id,g.clock)
					n.slot=slot
					if not r.street_walk(b,n,r._anchor(b,r._row(n.id,slot),false),hero):_release(b,true)
			"carry":
				pace=r.street_step(b,n,dt)
				if n.way.is_empty() and elapsed>3.8:_release(b,true)
	var distance=n.at.distance_squared_to(hero)
	var view=distance<(560. if g.overview else 318.)
	if distance<100.:r.near.append(n)
	if view:
		if not n.built:r._build(b,n)
		if not n.seen:n.actor.rotation.y=n.heading
		n.actor.pose(dt,pace,n.heading,Vector3(0,0,6),false)
		if who==n.id:
			pose.step(n,phase,elapsed,dt,"bread" if saved else "",-1,g.compact or g.light_mode)
			if is_instance_valid(pose.purse):pose.purse.hide()
	elif n.seen:pose.clear()
	n.actor.visible=view
	n.seen=view

func open(b):
	var g=b.game
	if g.locked or not Line.nearby(g):return
	if b.guiding() and b.trail.focus==point:b.unmark()
	b.clear()
	var book=g.book
	book.wipe()
	book.root.get_child(0).hide()
	book.page=40
	book.active=load("res://bread_view.gd").new()
	book.root.add_child(book.active)
	book.active.start(book)

func paint(b,u):
	if b.active!="B" or not b.parts.has("B"):return
	var g=b.game
	var hook=b.parts.B.hook.global_position+Vector3.UP*.88
	if g.cam.is_position_behind(hook):return
	if b.world_point(point).distance_to(b.xz(g.hero.position))<4.25:
		var p=g.cam.label_at(hook)
		if not (g.story.m<3 and b.guiding() and b.trail.focus!=point):
			b.label(u,p-Vector2(44,69),point.title,point,b.MINT)
		var touch=Rect2(p-Vector2(39,47),Vector2(78,91)).intersection(Rect2(31,115,1211,507))
		if touch.has_area():b.signs.append([touch,point])
