extends RefCounted
const D=preload("res://stoop.gd")
const Stand=preload("res://stoop_stand.gd")
const Pose=preload("res://stoop_pose.gd")
const HOME=Vector3(2.78,.035,-3.355)
const LISTEN=Vector2(1.19,-1.25)
var point={"title":"窗下小摊","target":"stoop","pos":Vector3(2.78,0,-1.47),"zone":"A","height":2.4,"node":null}
var stand
var who=-1
var phase=""
var elapsed=0.
var cool=0.
var pose=Pose.new()
var buy=Vector2(3.29,-1.35)
var receipt={}
var last_beat=-1
var watching=false
var strolled=false
var passing=false
var paused=false
var item=""
var fresh=false
var note=""
var wave=0.
var near=false
var active=false

func reset(b):
	pose.clear()
	who=-1
	phase=""
	elapsed=0.
	receipt={}
	watching=false
	strolled=false
	passing=false
	paused=false
	cool=1.65
	wave=0.
	active=D.enabled(b.game)
	if not is_instance_valid(stand):
		var g=b.game
		stand=Stand.new()
		g.add_child(stand)
		stand.position=HOME
		stand.scale=Vector3.ONE*1.235
		stand.build(g.compact or g.light_mode)
	refresh(b)

func refresh(b):
	var g=b.game
	var ids=D.slots(g)
	var trade=ids!=D.EMPTY and D.visits(g).size()<3
	stand.show_stock(ids if active else ["carrot","tomato","orange"],D.style(g),trade,D.till(g)>0)
	point.title="钱盒  +%d"%D.till(g) if D.till(g)>0 else ("小摊营业中" if trade else "窗下小摊")
	fresh=trade
	if trade:paused=false

func move(b,n,where):
	n.way.clear()
	n.still=0.
	n.wait=0.
	n.out=false
	var pts=b.grid.get_point_path(b.nearest_cell(n.at),b.nearest_cell(where))
	if pts.is_empty():return false
	for p in pts:b.residents._append(n,p)
	b.residents._append(n,where)
	return true

func enter_phase(action):
	phase=action
	elapsed=0.
	last_beat=-1

func _begin(b,i,listen_only):
	var g=b.game
	var n=b.residents.all[i]
	who=i
	item=""
	receipt={}
	passing=listen_only
	enter_phase("walk")
	var pos=b.xz(g.hero.position)
	buy=Vector2(3.41 if pos.x<2.83 else 2.11,-1.47)
	var dest=LISTEN if D.plays(g) else buy
	if not move(b,n,dest):
		who=-1
		cool=7.
		b.residents._depart(b,n,b.residents._shift(i,g.clock))

func _free(b,clear_path=true):
	pose.clear()
	if who>=0 and clear_path and who!=b.residents.housed and who!=b.outing.partner and who not in b.lunch.group:
		var n=b.residents.all[who]
		b.residents._depart(b,n,b.residents._shift(who,b.game.clock))
	who=-1
	cool=5.
	item=""
	enter_phase("")

func _leave(b,n,paid=false):
	var r=b.residents
	var slot=r._shift(n.id,b.game.clock)
	n.slot=slot
	var goal=r._anchor(b,r._row(who,slot),false)
	if not move(b,n,goal):_free(b);return
	enter_phase("carry" if paid else "away")

func tick(b,dt):
	var g=b.game
	if not active and D.enabled(g):
		active=true
		refresh(b)
	if not active:return
	var hero=b.xz(g.hero.position)
	near=hero.distance_squared_to(D.PORT)<90.
	if near:stand.step(dt)
	wave-=dt
	if who>=0:
		if not D.unlocked(g,who):
			_free(b)
		elif phase in ["walk","look","listen","shop"] and not passing and not fresh:
			_free(b)
		return
	if paused:return
	cool-=dt
	if cool>0.:return
	cool=1.2
	if not fresh and (strolled or not near or g.clock<8.55 or not D.plays(g)):return
	var order=D.lineup(g)
	if order.is_empty():return
	var i=order[0]
	if not fresh and (not D.hears(g,i) or not D.visits(g).is_empty()):return
	# The baker keeps his shared breakfast shift. Actual customers still come;
	# a casual walk to hear the window tune can wait until after breakfast.
	if not fresh and i in [3,9] and preload("res://skillet_rules.gd").meeting(g):return
	if b.loaves.who==i:return
	if b.guiding() and b.trail.focus.get("resident",-1)==i:return
	if b.residents.all[i].still>.05 or b.pending.get("resident",-1)==i:return
	_begin(b,i,not fresh)

func _walk(b,n,dt):
	var start=n.at
	var remaining=dt*(2.82 if who!=9 else 3.03)
	while remaining>0. and not n.way.is_empty():
		var target=n.way[0]
		var d=n.at.distance_to(target)
		n.at=n.at.move_toward(target,remaining)
		if d>remaining:break
		remaining-=d
		n.way.pop_front()
	if start!=n.at:
		n.heading=atan2(n.at.x-start.x,n.at.y-start.y)
		b.residents._rehome(b,n)
	return start.distance_to(n.at)/maxf(dt,.0001)

func _listen(b,n):
	var g=b.game
	var speed=D.Music.TEMPO[D.Music.speed(g)]
	var k=int(elapsed/speed)
	if k<8 and k!=last_beat:
		last_beat=k
		if near and not g.photo:
			var notes=D.Music.stored(g)
			if notes.size()==24:
				for row in 3:
					var pitch=notes[8*row+k]
					if pitch>=0:b.rain.audio.tap(row,pitch,.68)
	if k>=8:
		strolled=true
		if passing and not fresh:_leave(b,n)
		else:
			passing=false
			enter_phase("shop")
			if not move(b,n,buy):_free(b)

func _pay(b,n):
	var g=b.game
	receipt=D.pay(b,n)
	if receipt.is_empty():
		paused=true
		g.say("这笔没记上，货还在。回小摊重新开张。")
		_free(b)
		return
	item=receipt.item
	enter_phase("skip" if item=="" else "pay")
	refresh(b)
	if item!="":
		stand.sell(int(receipt.slot))
		if near:g.sounds.play("coin",-15.)
	note=D.Names.name_of(who)+"  ·  "+(D.name(item)+"  +"+str(receipt.gold)+" 金" if item!="" else receipt.note)
	wave=3.9

func step(b,n,dt,hero):
	var g=b.game
	var pace=0.
	if n.still>0.:n.still=maxf(0.,n.still-dt)
	if n.still<=0. or watching:
		elapsed+=dt
		match phase:
			"walk","shop":
				pace=_walk(b,n,dt)
				if n.way.is_empty():
					if phase=="walk" and n.at.distance_to(LISTEN)<.2 and D.plays(g):
						b.rain.house_roll=-1
						n.heading=-1.8
						enter_phase("listen")
					elif n.at.distance_to(buy)<.18:
						enter_phase("look")
						n.heading=atan2(D.PORT.x-buy.x,-.85)
						if near:g.sounds.play("ding",-22.)
					elif passing and not fresh:_leave(b,n)
					else:
						enter_phase("shop")
						if not move(b,n,buy):_free(b)
			"listen":_listen(b,n)
			"look":
				if elapsed>=2.45:_pay(b,n)
			"pay","skip":
				if elapsed>.63:n.heading=-1.28 if buy.x>2.8 else 1.28
				if elapsed>=(1.86 if phase=="pay" else 2.27):_leave(b,n,phase=="pay")
			"carry","away":
				pace=_walk(b,n,dt)
				if n.way.is_empty() or elapsed>6.7:_free(b,false)
	var distance=n.at.distance_squared_to(hero)
	var view=distance<(560. if g.overview else 318.)
	if distance<100.:b.residents.near.append(n)
	if view:
		if not n.built:b.residents._build(b,n)
		if not n.seen:n.actor.rotation.y=n.heading
		n.actor.pose(dt,pace,n.heading,Vector3(0,0,6),false)
		if who==n.id:pose.step(n,phase,elapsed,dt,item,last_beat,g.compact or g.light_mode)
	elif n.seen:pose.clear()
	n.actor.visible=view
	n.seen=view

func activity():
	match phase:
		"listen":return "听窗前的曲子"
		"look":return "在小摊挑菜"
		"pay":return "往钱盒里放钱"
		"carry":return "提着"+D.name(item)
		"away","skip":return "回去上工"
	return "正去农舍小摊"

func open(b):
	var g=b.game
	if g.locked or not D.at(g):return
	b.unmark()
	b.clear()
	var book=g.book
	book.wipe()
	book.root.get_child(0).hide()
	book.page=36
	book.active=load("res://stoop_view.gd").new()
	book.root.add_child(book.active)
	book.active.start(book)

func draw(b,u):
	if not active or b.active!="A" or not is_instance_valid(stand):return
	var g=b.game
	var p=stand.global_position
	if g.cam.is_position_behind(p):return
	var pin=g.cam.label_at(p+Vector3.UP*1.55)
	if pin.x<25 or pin.x>1252:return
	var close=D.at(g)
	var top=Vector2(clampf(pin.x,140.,1140.),clampf(pin.y-18,123.,540.))
	if g.tour:return
	if b.guiding() and b.trail.focus!=point and not close:return
	b.label(u,top,("摆摊" if close and not fresh and D.till(g)==0 else point.title),point,b.GOLD if close or D.till(g)>0 else b.MINT)
	var lower=g.cam.label_at(p+Vector3.UP*.34)
	var size=clampf(lower.distance_to(pin)*1.42,43.,120.)
	var rect=Rect2(lower.x-size,pin.y-size*.52,size*2.,absf(lower.y-pin.y)+size*.55).intersection(Rect2(45,121,1190,455))
	if rect.has_area():b.signs.append([rect,point])
	if wave>0. and near and not g.photo:
		u.pill(431,595,417,62,Color("153e37ee"),25,b.GOLD)
		u.text(640,632,note,22,b.PAPER)
