extends RefCounted

# All distances here are metres in the farm's world, X east, Z south.
const PLACES={"A":Vector2.ZERO,"B":Vector2(24,-1.25),"C":Vector2(0,-24),
	"D":Vector2(0,24),"E":Vector2(24,-24),"F":Vector2(24,24),
	"G":Vector2(48,-1.25),"I":Vector2(48,24)}
const PIER=preload("res://fishing_pier.gd")
var loaves=preload("res://bread_walk.gd").new()
var stoop=preload("res://stoop_lane.gd").new()
var rain=preload("res://rain_lane.gd").new()
var lunch=preload("res://lunch_street.gd").new()
var shells=preload("res://boot_shore.gd").new()
var brook=PIER.point(3)
var coast=preload("res://coast_fishing.gd").new()
const DISTRICT=preload("res://travel.gd")
const PATHS=[
	[5.,-1.25,48.,-1.25],[0.,-24.,33.8,-24.],[-9.8,24.,48.,24.],
	[14.2,-1.25,14.2,24.],[38.2,-1.25,38.2,24.],[33.8,-24.,33.8,-1.25],
	[-4.32,4.85,-4.32,12.],[-9.8,12.,-4.32,12.],[-9.8,12.,-9.8,24.],
	[0.,-24.,0.,-1.29]]
const FARMLAND=Rect2(-5.56,-1.69,11.03,6.94)
const STEP=.25
const WIDTH=.93
const DESK=Rect2(25.43,21.29,2.91,.84)
const MILL=Rect2(.66,-6.96,2.21,.92)
const COUNTRY=preload("res://bay_bridges.gd")
var extra=PackedByteArray()
var doors=[]
var letters=preload("res://pages_in_grass.gd").new()
var game
var porch
var ducks=preload("res://brook_family.gd").new()
var outing=preload("res://outing.gd").new()
var residents=preload("res://residents.gd").new()
var parts={}
var village_canopies=[]
var surfaces=[]
var active=""
var grid=AStarGrid2D.new()
var route=[]
var pending={}
var goal=""
var last_day=0
var signs=[]
var target=""
var ETA=0.
var map_queue=[]
var warm=0.

func _init(g):
	game=g
	grid.region=Rect2i(-62,-116,308,241)
	grid.cell_size=Vector2.ONE*STEP
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	grid.fill_solid_region(grid.region,true)
	doors=game.book.entrances.list
	# Bake the meadow mask once. Reuse it for taps, movement and pathfinding.
	extra.resize(grid.region.size.x*grid.region.size.y)
	for y in range(grid.region.position.y,grid.region.end.y):
		for x in range(grid.region.position.x,grid.region.end.x):
			var id=Vector2i(x,y)
			if COUNTRY.open_ground(Vector2(id)*STEP):
				grid.set_point_solid(id,false)
				extra[index_at(id)]=1
	add_surface(FARMLAND)
	add_surface(MILL)
	add_surface(Rect2(-9.24,-1.86,4.04,1.32))
	for k in PLACES:
		if k=="A":continue
		add_surface(Rect2(PLACES[k]+Vector2(-7.42,-2.46),Vector2(14.84,7.04)))
		# The dam ends at the water. Trim the half-tile that continued past
		# its eastern quay, where there is no path to another district.
		add_surface(Rect2(PLACES[k]+Vector2(-8.62,-1.12),Vector2(16.94 if k=="I" else 17.24,2.44)))
		if k in ["B","C","E","G"]:
			add_surface(Rect2(PLACES[k]+Vector2(-1.12,4.22),Vector2(2.24,1.55)))
	for i in PIER.DECKS.size():
		var deck=PIER.DECKS[i]
		add_surface(Rect2(PLACES[PIER.ZONES[i]]+deck.position,deck.size))
	for a in PATHS:
		var start=Vector2(a[0],a[1])
		var width=WIDTH if a[0] in [0.,5.,-4.32] else 1.29
		add_surface(Rect2(start,Vector2(a[2],a[3])-start).grow(width))
	# The centre staircase is deliberately narrow so the avatar stays between rails.
	var country=COUNTRY.new()
	country.build(g)
	coast.setup(self,country._mesh.land)
	PIER.new().build(g,g,3)
	letters.create(g,self)
	porch=preload("res://porch.gd").new()
	porch.create(g)
	residents.create(self)
	loaves.sound.setup(g)
	new_day()

func index_at(cell):
	var v=cell-grid.region.position
	return v.y*grid.region.size.x+v.x

func add_surface(r):
	surfaces.append(r)
	var corner=Vector2i((r.position/STEP).ceil())
	var last=Vector2i((r.end/STEP).floor())
	grid.fill_solid_region(Rect2i(corner,last-corner+Vector2i.ONE),false)

func new_day():
	loaves.reset()
	outing.start_day()
	ducks.start_day(self)
	unmark()
	for town in parts.values():
		town.visible=false
		town.queue_free()
	parts.clear()
	village_canopies.clear()
	porch.refresh()
	residents.reset(self)
	meadow.populate(self)
	for r in surfaces:
		var a=Vector2i((r.position/STEP).ceil())
		grid.fill_solid_region(Rect2i(a,Vector2i((r.end/STEP).floor())-a+Vector2i.ONE),false)
	grid.fill_solid_region(Rect2i(102,86,12,3),true)
	grid.fill_solid_region(Rect2i(158,29,9,6),true)
	lunch.reset(self)
	rain.reset(self)
	stoop.reset(self)
	last_day=game.day
	active="A"
	game.book.visit=null
	game.book.here="A"
	map_queue=["B","C","D","F","E","G","I"]
	clear()

func district(k):
	if parts.has(k):return parts[k]
	var town=DISTRICT.new()
	town.zone=k
	town.game=game
	town.position=flat(PLACES[k])
	town.position.y=0
	town.visible=false
	parts[k]=town
	map_queue.erase(k)
	game.add_child(town)
	if k=="B":town._spot("靴尖动了","boots",.97,-1.4,1.15)
	for p in town.tree_centres:village_canopies.append(Vector3(p.x+PLACES[k].x,p.y+PLACES[k].y,p.z))
	residents.register_town(k,town)
	return town

func xz(v):return Vector2(v.x,v.z)
func name_of(k):return "风栖农场" if k=="A" else ("回声石窟" if k=="H" else DISTRICT.NAMES.get(k,"风栖原野"))

func flat(pt):
	var h=.05
	if MILL.has_point(pt):h=1.09
	elif absf(pt.x)<1.25 and pt.y< -4.25 and pt.y> -18.8:
		h+=minf(clampf((-pt.y-4.26)/1.98,0.,1.),clampf((pt.y+18.8)/11.4,0.,1.))*1.04
	elif FARMLAND.has_point(pt):
		h=.121 if pt.y>=-.5 and pt.y<=4.5 and absf(pt.x)<=3.5 else .021
	else:h=COUNTRY.ground_height(pt)
	return Vector3(pt.x,h,pt.y)

func area_at(p):
	if FARMLAND.has_point(p) or MILL.has_point(p):return "A"
	for i in PIER.DECKS.size():
		var k=PIER.ZONES[i]
		if PIER.DECKS[i].has_point(p-PLACES[k]):return k
	for k in PLACES:
		if k=="A":continue
		var d=p-PLACES[k]
		if absf(d.x)<7.9 and d.y>=-2.55 and d.y<=4.96:return k
	return ""

func can_walk(p):
	if rain.blocked(game,p):return false
	if lunch.enabled and lunch.L.RECT.has_point(p):return false
	if DESK.has_point(p) or outing.BLUFF.CART.has_point(p):return false
	for r in surfaces:
		if r.has_point(p):return true
	var cell=Vector2i((p/STEP).round())
	if not grid.is_in_boundsv(cell):return false
	if extra[index_at(cell)]!=0:return true
	# The meadow mesh is continuous across a half-cell seam at the village edge.
	return COUNTRY.open_ground(p)

var pup=preload("res://harbour_walk.gd").new()
var water_post=preload("res://paper_tide.gd").new()
var meadow=preload("res://roadside.gd").new()
var trail=preload("res://trail.gd").new()

func guiding():
	return not trail.focus.is_empty()

func unmark():
	trail.clear()

func world_point(p):
	if p.has("resident"):return residents.all[p.resident].at
	if p.target=="bank":return p.context.origin
	return PLACES.get(p.zone,Vector2.ZERO)+xz(p.pos)

func at_point(p):
	if p.is_empty():return false
	if p.has("resident"):return resident_near(p.resident)
	var here=xz(game.hero.position)
	var d=here.distance_to(world_point(p))
	if p.target=="south_print":return active=="F" and d<.78
	if p.target=="scent":return pup.scent(self) and pup.near(self)
	if p.target=="puppy":return pup.near(self)
	if p.target=="porch_mail":return d<1.12 and water_post.at_home(self)
	if p.target=="raft":return d<1.1 and is_instance_valid(water_post.garden.raft)
	if p.target=="river_letter":return d<1.15 and water_post.stage(game) in [0,2]
	if p.target=="loaves":return loaves.Line.nearby(game)
	if p.target=="stoop":return stoop.D.at(game)
	if p.target=="rain":return rain.S.close(game,p.stop)
	if p.target=="lunch":return lunch.at(self)
	if p.target=="outing":return outing.near(game)
	if p.target=="drip":return active=="A" and d<.85
	if p.target=="bloom":return active=="" and d<1.62 and meadow.fresh(self,p)
	if p.target=="sample:river":return d<.73 and not game.book.BAY_LIFE.river(game).is_empty()
	if p.target.begins_with("sample:"):return active=="D" and d<.81
	if p.target=="bank":return d<.87 and coast.lane(here,p.context.landing)
	if p.zone!=active:return false
	match p.target:
		"wind":return d<2.26
		"region":return d<1.88
		"site","cave":return d<1.45
		"fish":return d<.78
	return d<1.41

func _link(k,kind):
	if not k in PLACES or k=="A":return {}
	for p in district(k).points:
		if p.target==kind:
			p.zone=k
			return p
	return {}

func _portal():
	var best={}
	var cost=INF
	for k in ["C","G"]:
		var p=_link(k,"cave")
		if p.is_empty():continue
		var steps=grid.get_point_path(nearest_cell(xz(game.hero.position)),nearest_cell(world_point(p))).size()
		if steps>0 and steps<cost:
			cost=steps
			best=p
	return best

func at_site(k):
	if k=="H":return active in ["C","G"] and at_point(_link(active,"cave"))
	return active==k and at_point(_link(k,"site"))

func mark_point(p):
	return trail.pin(self,p)

func mark_region(k):
	if k=="A":return mark_point(doors[0])
	if k=="H":return mark_point(_portal())
	if not PLACES.has(k):return false
	return mark_point({"target":"region","title":name_of(k),"zone":k,"pos":Vector3(0,0,2.52)})

func mark_site(k):
	if k in ["A","H"]:return mark_region(k)
	return mark_point(_link(k,"site"))

func mark_resident(index:int):
	if index<0 or index>=residents.all.size():return false
	refresh_tea()
	if index==residents.housed:return mark_tea()
	return mark_point(residents.all[index].p)

func mark_fishing(spot:int):
	if spot<0 or spot>=PIER.SEATS.size():return false
	return mark_point(PIER.point(spot))

func mark_water(world):
	if not coast.wet(world):return false
	var ctx=coast.approach(self,xz(game.hero.position),world)
	if ctx.is_empty():
		game.say("这段岸边没有落脚处，换个钓位试试")
		return false
	return mark_point({"target":"bank","title":ctx.name,"zone":area_at(ctx.origin),"context":ctx})

func mark_tea():
	refresh_tea()
	if porch.status=="waiting":return mark_point(porch.point)
	return mark_region("A")

func mark_nightboat():
	return mark_point(_link("F","nightboat"))

func clear():
	route.clear()
	pending={}
	goal=""
	target=""
	ETA=0.

func manual(delta):
	if not goal.is_empty() or not route.is_empty():clear()
	var from=xz(game.hero.position)
	var v=from
	# Axis sliding on narrow bridges keeps a diagonal thumb movement useful.
	var steps=maxi(1,ceili(delta.length()/.135))
	var d=xz(delta)/steps
	for i in steps:
		var next=v+d
		if not can_walk(next):
			next=v
			if can_walk(v+Vector2(d.x,0)):next.x+=d.x
			elif can_walk(v+Vector2(0,d.y)):next.y+=d.y
		for person in residents.near:
			var away=next-person.at
			if away.length_squared()>=.5476:continue
			if away.length_squared()<.0001:away=-d
			var edge=person.at+away.normalized()*.746
			if (edge-v).length()>.15:edge=v.move_toward(edge,.15)
			next=edge if can_walk(edge) else v
		v=next
	return flat(v)

func nearest_cell(pt):
	var c=Vector2i((pt/STEP).round())
	if grid.is_in_boundsv(c) and not grid.is_point_solid(c):return c
	var best=c
	var dist=INF
	for i in range(-5,6):
		for j in range(-5,6):
			var p=c+Vector2i(i,j)
			if not grid.is_in_boundsv(p) or grid.is_point_solid(p):continue
			var d=grid.get_point_position(p).distance_squared_to(pt)
			if d<dist:
				dist=d
				best=p
	return best

func straight(a,b):
	var count=maxi(1,ceili(a.distance_to(b)/.08))
	var prev=Vector2i((a/STEP).round())
	for j in range(1,count+1):
		var p=a.lerp(b,float(j)/count)
		var cell=Vector2i((p/STEP).round())
		if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell) or not can_walk(p):return false
		if prev.x!=cell.x and prev.y!=cell.y:
			if grid.is_point_solid(Vector2i(prev.x,cell.y)) or grid.is_point_solid(Vector2i(cell.x,prev.y)):return false
		prev=cell
	return true

func navigate(point,key="",object={}):
	var from=xz(game.hero.position)
	var dest=point
	if not can_walk(point):
		var dist=INF
		for r in surfaces:
			var closest=point.clamp(r.position+Vector2.ONE*.04,r.end-Vector2.ONE*.04)
			if closest.distance_to(point)<dist:
				dist=closest.distance_to(point)
				dest=closest
	if key=="H":
		for k in ["C","G"]:district(k)
	elif key!="" and key!="A":district(key)
	var occupied=residents.occupy(self,object.get("resident",-1),dest,from)
	var path=grid.get_point_path(nearest_cell(from),nearest_cell(dest))
	if path.is_empty() and not occupied.is_empty():
		for cell in occupied:grid.set_point_solid(cell,false)
		occupied.clear()
		path=grid.get_point_path(nearest_cell(from),nearest_cell(dest))
	if path.is_empty():
		game.say("这边没有通路，试着沿地图标出的路走")
		return false
	clear()
	game.task=null
	game.selected=null
	game.cancel_tour()
	game.mouse_farming=false
	game.stick.reset()
	game.dst=game.hero.position
	goal=key
	pending=object
	target=object.title if not object.is_empty() else (name_of(key) if key!="" else "")
	var a=from
	var last=from
	for p in path:
		if p==last:continue
		if not straight(a,p):
			route.append(last)
			a=last
		last=p
	if object.is_empty() and straight(last,dest):last=dest
	route.append(last)
	for cell in occupied:grid.set_point_solid(cell,false)
	return true

func walk_region(k):
	if k=="H":
		var entry={}
		var distance=INF
		for town in ["C","G"]:
			for p in district(town).points:
				if p.target!="cave":continue
				var point=PLACES[town]+xz(p.pos)
				var cost=grid.get_point_path(nearest_cell(xz(game.hero.position)),nearest_cell(point)).size()
				if cost>0 and cost<distance:
					entry=p
					distance=cost
					entry["zone"]=town
		if not entry.is_empty():navigate(PLACES[entry.zone]+xz(entry.pos),"H",entry)
		return
	navigate(PLACES[k]+(Vector2(0,-1.24) if k=="A" else Vector2(0,2.52)),k)

func walk_fishing(spot:int):
	if spot<0 or spot>=PIER.SEATS.size():return false
	var p=PIER.point(spot)
	return navigate(PLACES.get(p.zone,Vector2.ZERO)+xz(p.pos),p.zone,p)

func near_water():
	return coast.close_by(self)

func fish_here():
	return coast.cast(self,near_water())

func walk_water(world_xz):
	return coast.walk(self,world_xz)

func tap_water(screen_point):
	return coast.tap(self,screen_point)

func refresh_tea():
	porch.refresh()
	residents.set_guest(self,porch.indoor())

func walk_tea():
	refresh_tea()
	if porch.status=="waiting":
		return navigate(xz(porch.point.pos),"A",porch.point)
	if residents.housed>=0:
		for door in doors:
			if door.room=="home":return navigate(xz(door.pos),"A",door)
	return false

func resident_zone(index:int)->String:
	return residents.zone(index)

func resident_action(index:int)->String:
	return residents.activity(self,index)

func resident_plan(index:int)->String:
	return residents.schedule(self,index)

func resident_line(index:int)->String:
	return residents.line(index,game)

func resident_position(index:int)->Vector3:
	if index<0 or index>=residents.all.size():return Vector3.ZERO
	return flat(residents.all[index].at)

func resident_near(index:int)->bool:
	if index<0 or index>=residents.all.size() or index==residents.housed:return false
	return xz(game.hero.position).distance_squared_to(residents.all[index].at)<2.4025

func walk_resident(index:int):
	if index<0 or index>=residents.all.size():return false
	refresh_tea()
	if index==residents.housed:return walk_tea()
	var n=residents.all[index]
	return navigate(n.at,n.p.zone,n.p)

func walk_nightboat():
	for p in district("F").points:
		if p.target=="nightboat":
			p.zone="F"
			return navigate(PLACES.F+xz(p.pos),"F",p)
	return false

func interact(p):
	if p.target=="tea":
		refresh_tea()
		if porch.status!="waiting":
			walk_tea()
			return
	if p.has("resident"):
		if resident_near(p.resident):
			clear()
			game.dst=game.hero.position
			activate(p)
		else:walk_resident(p.resident)
		return
	var at=PLACES.get(p.zone,Vector2.ZERO)+xz(p.pos)
	if xz(game.hero.position).distance_to(at)<(.31 if p.target=="fish" else 1.41) and active==p.zone:
		clear()
		game.dst=game.hero.position
		activate(p)
	else:navigate(at,p.zone,p)

func activate(p):
	if guiding() and trail.focus==p:unmark()
	game.task=null
	game.cancel_tour()
	if p.target=="south_print":preload("res://south_print.gd").show_card(game,false)
	elif p.target in ["puppy","scent"]:pup.open(self)
	elif p.target in ["river_letter","porch_mail"]:water_post.open(self)
	elif p.target=="raft":game.raft_view.enter(game)
	elif p.target=="poultry":game.flock.show_panel(self,p.bird)
	elif p.target=="bird_walk":
		if game.flock.D.leader(game)==p.bird and not game.flock.D.found(game):game.flock.show_panel(self,p.bird,true)
	elif p.target=="loaves":loaves.open(self)
	elif p.target=="stoop":stoop.open(self)
	elif p.target=="rain":rain.open(self,p.stop)
	elif p.target=="lunch":lunch.open(self)
	elif p.target in ["boots","shells","wind"]:shells.open(self,p.target)
	elif p.target=="outing":outing.hill(game.book)
	elif p.target=="tea":
		refresh_tea()
		if porch.status=="waiting":
			porch.ring()
			game.book.tea_page()
		elif residents.housed>=0:walk_tea()
	elif p.has("resident"):
		if p.resident==residents.housed:
			walk_tea()
			return
		var n=residents.all[p.resident]
		n.still=2.3
		var heading=n.at-xz(game.hero.position)
		if heading.length_squared()>.002:
			game.body.rotation.y=atan2(heading.x,heading.y)
			n.actor.rotation.y=game.body.rotation.y+PI
		if p.resident==outing.friend_id(game):outing.talk(game.book)
		else:game.book.meet(p.resident)
	elif p.target in ["council","watch","chime","commons"]:game.book.COUNCIL.link(game.book,p.target)
	elif p.target=="story" and active=="B" and game.story.m==22:game.book.COUNCIL.link(game.book,"post")
	elif p.target in ["drawer","board","bowls","graft","lamps"]:game.book.GARDEN.link(game.book,p.target)
	elif p.target=="story" and active=="B" and game.story.m==17 and game.book.GARDEN.task(game)=="mail":game.book.GARDEN.link(game.book,"mail")
	elif p.target in ["model","pool","photo"]:game.book.TIDES.approach(game.book,p.target)
	elif p.target=="story" and active=="B":game.book.TIDES.approach(game.book,"postmark")
	elif p.target=="drip":game.book.FLOW.water(game.book)
	elif p.target=="bloom":meadow.gather(self,p)
	elif p.target.begins_with("sample:"):game.book.BAY_LIFE.start(game.book,p.target.substr(7))
	elif p.target=="fish":coast.pier(self,p.spot)
	elif p.target=="coast":coast.cast(self,p.context)
	elif p.target=="door":game.book.enter_house(p.room)
	elif p.target=="wild":letters.open_letter(p.page_id)
	elif parts.has(active):parts[active].use_point(p)

func nearby_door():
	for p in doors:
		if p.zone==active and xz(game.hero.position).distance_to(PLACES[active]+xz(p.pos))<1.38:return p
	return {}

func step(dt):
	var now=xz(game.hero.position)
	while not route.is_empty() and now.distance_to(route[0])<.001:route.pop_front()
	if pending.has("resident") and pending.resident==residents.housed:
		walk_tea()
		return
	if pending.has("resident"):
		var person=residents.all[pending.resident]
		if now.distance_squared_to(person.at)<1.89:
			var point=person.p
			clear()
			game.dst=game.hero.position
			activate(point)
			return
		# Keep the long leg of a walk. Replan only the last few metres
		# when the person leaves the original meeting place.
		if route.is_empty() or (now.distance_squared_to(route[-1])<18.5 and route[-1].distance_squared_to(person.at)>1.):
			if not walk_resident(person.id):
				clear()
				game.dst=game.hero.position
				return
	elif pending.get("target","")=="coast":
		if now.is_equal_approx(pending.context.origin):
			activate(pending)
			return
	elif not pending.is_empty() and pending.zone==active and now.distance_to(PLACES.get(active,Vector2.ZERO)+xz(pending.pos))<(.31 if pending.target=="fish" else 1.16):
		var item=pending
		clear()
		game.dst=game.hero.position
		activate(item)
		return
	if route.is_empty():
		if goal!="":game.say("抵达  ·  "+name_of(goal))
		clear()
		game.dst=game.hero.position
		return
	var next=now.move_toward(route[0],dt*4.8)
	game.dst=flat(next)
	ETA=now.distance_to(route[0])
	for i in range(1,route.size()):ETA+=route[i-1].distance_to(route[i])

func teleport(k):
	unmark()
	clear()
	game.release_controls()
	game.task=null
	game.cancel_tour()
	game.selected=null
	game.mouse_farming=false
	game.overview=false
	if k!="A":district(k)
	game.hero.position=flat(PLACES[k]+(Vector2(0,-1.24) if k=="A" else Vector2(0,2.52)))
	game.dst=game.hero.position
	sync(0.)
	game.update_camera(1.)

func sync(dt):
	var here=xz(game.hero.position)
	if game.day!=last_day:new_day()
	game.flock.step(self,dt)
	refresh_tea()
	porch.advance(dt)
	outing.begin_step(self)
	ducks.step(self,dt,here)
	lunch.refresh(self)
	rain.update(self,dt,here)
	stoop.tick(self,dt)
	loaves.tick(self,dt,here)
	residents.update(self,dt)
	shells.step(self,dt,here)
	outing.update_world(self,dt)
	meadow.advance(self,dt)
	water_post.tick(self,dt,here)
	pup.tick(self,dt,here)
	warm+=dt
	if not map_queue.is_empty() and warm>.27:
		warm=0.
		district(map_queue[0])
	var k=area_at(here)
	if k!=active:
		show_hand=false
		hand_key=""
		signs.clear()
		cast_rect=Rect2()
		water_rect=Rect2()
		active=k
		game.book.here=k if k!="" else "road"
		game.book.visit=null
		if k!="" and k!="A":
			game.book.visit=district(k)
			if game.story.travel.get(k,-1)!=game.day:
				game.story.travel[k]=game.day
				game.save_game()
		if k!="":game.say("抵达  ·  "+name_of(k))
		else:game.msg_time=0
	for zone in PLACES:
		if zone=="A":continue
		var dist=PLACES[zone]-here
		var show=absf(dist.x)<(23 if game.overview else 19) and dist.y> -24 and dist.y<14.5
		if show and not parts.has(zone):district(zone)
		if not parts.has(zone):continue
		var town=parts[zone]
		town.visible=show
		if show:town.advance(dt)
	if guiding():trail.update(self,dt)

func hidden_sample(p):
	if p.target=="boots":return not shells.discover(game)
	if not p.target.begins_with("sample:"):return false
	return not game.book.BAY_LIFE.testing(game) or not game.book.BAY_LIFE.need(game,p.target.substr(7))

func nearest():
	if active=="":
		if outing.near(game):return outing.point
		if shells.near(self):return shells.point
		var flower=meadow.near(self)
		if not flower.is_empty():return flower
		var item=letters.near(game.hero.position)
		var passer=residents.closest(self,4.5)
		if not passer.is_empty() and (item.is_empty() or game.hero.position.distance_to(resident_position(passer.resident))<game.hero.position.distance_to(item.pos)):item=passer
		var distance=game.hero.position.distance_to(brook.pos)
		var other=INF if item.is_empty() else xz(game.hero.position).distance_to(PLACES.get(item.zone,Vector2.ZERO)+xz(item.pos))
		if distance<minf(5.6,other):return brook
		return item
	if stoop.D.at(game):return stoop.point
	var music=rain.at(self)
	if not music.is_empty():return music
	if lunch.at(self):
		var guest=residents.closest(self,.83)
		if not guest.is_empty():return guest
		return lunch.location
	if active=="B" and xz(game.hero.position).distance_to(world_point(loaves.point))<1.12 and game.hero.position.x<21.54:return loaves.point
	var near=nearby_door()
	if not near.is_empty():return near
	if not parts.has(active):return {}
	var closest={}
	var d=INF
	var items=parts[active].points.duplicate()
	for door in doors:
		if door.zone==active:items.append(door)
	for p in items:
		if hidden_sample(p):continue
		var distance=(PLACES[active]+xz(p.pos)).distance_to(xz(game.hero.position))
		if distance<d:
			p["zone"]=active
			closest=p
			d=distance
	return closest

const WAYMARKS=[
	["B",5.96,-1.25,"东"],["C",0.,-4.15,"北"],["D",-4.3,5.48,"南"],
	["A",16.05,-1.25,"西"],["G",31.88,-1.25,"东"],["F",14.2,1.25,"南"],
	["B",40.1,-1.25,"西"],["E",33.8,-3.8,"北"],["I",38.2,1.23,"南"],
	["C",16.04,-24.,"西"],["E",7.9,-24.,"东"],["A",0.,-18.88,"南"],
	["B",33.8,-21.44,"南"],["D",16.08,24.,"西"],["F",7.9,24.,"东"],
	["F",40.1,24.,"西"],["I",31.88,24.,"东"],["A",-9.8,21.48,"北"],
	["B",14.2,21.48,"北"],["G",38.2,21.48,"北"]]
const MAP=Rect2(913,26,150,63)
const HOME=Rect2(1078,26,173,63)
var HAND:Rect2:
	get:return Rect2(Vector2(948,674)+game.thumb_reach(),Vector2(301,89))
var CAST:Rect2:
	get:return Rect2(Vector2(1009,589)+game.thumb_reach(),Vector2(240,68))
var FARM_CAST:Rect2:
	get:return Rect2(Vector2(832,598)+game.thumb_reach(),Vector2(234,68))
var clear_sight=Rect2()
var partner_sight=Rect2()
var cast_rect=Rect2()
var water_rect=Rect2()
var show_hand=false
var hand_key=""
var passing=0.

# Brief stick reversals and gaps between drag events are still one walk.
func pace(moving,dt):
	passing=.25 if moving else maxf(0.,passing-dt)

func on_way():
	return passing>0. or not route.is_empty()

func following():
	return on_way() and guiding() and not trail.arrived

func fishing_goal():
	return guiding() and trail.focus.target in ["bank","fish","sample:river"]

func hand_token(p,arrived):
	if p.is_empty():return ""
	var mode="arrived" if arrived else ("use" if at_point(p) else "pin")
	if p.has("resident"):return mode+"/person/"+str(p.resident)
	return mode+"/"+p.target+"/"+str(p.get("zone",""))+"/"+str(p.get("pos",""))+"/"+p.title

const STOP=Rect2(472,25,346,62)
const INK=Color("153e37ee")
const PAPER=Color("fff4d2")
const GOLD=Color("ffcf6b")
const MINT=Color("abefd1")

const Launch=preload("res://launch_lights.gd")
func hit(at):
	if Launch.HOT.has_point(at) and Launch.panel(self):return 63 if Launch.allowed(self) else 64
	var extra=choice.hit(at)
	if extra>=0:return extra
	if pup.hot.has_point(at) and pup.near(self):return 54
	if rain.tab(self).has_point(at):return 45
	var duck=ducks.hit(self,at)
	if duck>=0:return duck
	if guiding() and route.is_empty():
		var pin=trail.hit(at)
		if pin>=0:return pin
	var tree=game.book.seventh()
	if tree and tree.hot.has_point(at) and tree.letter_waiting():return 52
	if water_post.hot.has_point(at) and water_post.available(self):return 50
	if game.raft_view.hot.has_point(at) and game.raft_view.available(game):return 51
	if water_rect.has_point(at):return 37
	if cast_rect.has_point(at):return 33
	if not route.is_empty() and STOP.has_point(at):return 30
	if active!="A":
		if not game.journal.simple() and MAP.has_point(at):return 8
		if not game.journal.simple() and HOME.has_point(at):return 31
		if show_hand and HAND.has_point(at):return 32
		if not game.journal.simple() and Rect2(24,27,263,66).has_point(at):return 11
	for i in signs.size():
		if signs[i][0].has_point(at) and (signs[i][1] is String or not signs[i][1].is_empty()):return 100+i
	if active=="A" and not game.tour and not game.valid(game.pick(at)):
		for i in game.flock.tap:
			if game.flock.tap[i].has_point(at):return 46+i
	return -1

func trigger(id):
	if id==64:return
	if id==63:
		if parts.has("F"):parts.F.south_boat.signal_from_shore(self)
		return
	if id in [60,61,62,65,66]:
		choice.use(self,id)
		return
	if id==54:pup.open(self)
	elif id==53:preload("res://pocket_routes.gd").open(self)
	elif id==52:game.book.seventh().read_hint()
	elif id==51:game.raft_view.enter(game)
	elif id==50:water_post.open(self)
	elif id in range(46,50):game.flock.press(self,id-46)
	elif id==45:rain.open(self)
	elif id in range(38,45):ducks.press(self,id)
	elif id==30:
		clear()
		game.dst=game.hero.position
	elif id==31:mark_region("A")
	elif id==34:trail.use(self)
	elif id==35:unmark()
	elif id==36:game.say("跟着路上的箭头走，点右边的叉收起标记")
	elif id==33:fish_here()
	elif id==37:game.book.BAY_LIFE.start(game.book,"river")
	elif id==32:
		if guiding() and trail.arrived and trail.use(self):return
		if following():return
		var p=nearest()
		if not on_way() and not _keep_action(p) and fish_here():return
		if on_way() and (p.is_empty() or p.target=="fish" or not at_point(p)):return
		if guiding() and not at_point(p):return
		if p.is_empty():game.book.open_page(1)
		else:_touch_point(p)
	elif id>=100 and id-100<signs.size():
		var item=signs[id-100][1]
		if item is String:mark_region(item)
		else:_touch_point(item)

# Only a nearby object accepts a direct interaction. Distant names become
# pins, leaving the route and the decision to enter to the player.
func _touch_point(p):
	if at_point(p):
		clear()
		game.dst=game.hero.position
		activate(p)
	else:mark_point(p)

var choice=preload("res://street_choice.gd").new()
var street=preload("res://street_labels.gd").new()

func label(u,where,title,action,color):
	if following():
		if action is String:return
		if action!=trail.focus and action.get("target","") not in ["boots","shells","loaves","wild","tea","rain","lunch"]:return
	if active!="A":
		street.offer(self,where,title,action,color)
		return
	if guiding() and action is Dictionary:
		if trail.focus==action and trail.arrived and not action.has("resident"):return
		if trail.focus!=action and action.target not in ["wild","tea"]:
			if world_point(action).distance_to(xz(game.hero.position))>2.2:return
	var w=u.font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+34
	var p=where.round()
	if active=="A" and action is String:
		if p.x< -55. or p.x>1335. or p.y< -50. or p.y>796.:return
		p.x=clampf(p.x,180.+w*.5,1135.-w*.5)
		p.y=clampf(p.y,204. if p.x<550. else 142.,652.)
		if p.x<265 and p.y>466:p.x=264+w*.5
	if p.x<20+w*.5 or p.x>1260-w*.5 or p.y<115 or p.y>673:return
	if active=="A" and (p.x<148 or p.x>1140 or (p.y<200 and p.x<544)):return
	if game.uses_stick() and p.x<256 and p.y>474:return
	var r=Rect2()
	var placed=false
	for offset in [Vector2.ZERO,Vector2(0,-54),Vector2(0,54),Vector2(-w*.65,0),Vector2(w*.65,0),Vector2(-w*.57,-54),Vector2(w*.57,-54)]:
		var at=p+offset
		if at.y<123 or at.y>658 or at.x<20+w*.5 or at.x>1260-w*.5:continue
		if active=="A" and (at.x<146 or at.x>1138 or (at.y<202 and at.x<550)):continue
		if game.uses_stick() and at.x<256 and at.y>474:continue
		r=Rect2(at.x-w*.5,at.y-22,w,43)
		if r.intersects(clear_sight) or (partner_sight.has_area() and r.intersects(partner_sight)):continue
		if r.intersects(HAND.grow(6)) or (cast_rect.has_area() and r.intersects(cast_rect.grow(6))):continue
		placed=true
		for entry in signs:
			if entry[0].intersects(r.grow(3)):
				placed=false
				break
		if placed:
			p=at
			break
	if not placed:return
	signs.append([r.grow(4),action])
	u.pill(r.position.x,r.position.y,w,43,INK,19,color)
	u.text(p.x,p.y+6,title,19,color,true,0)
	u.draw_colored_polygon(PackedVector2Array([p+Vector2(-8,20),p+Vector2(8,20),p+Vector2(0,28)]),color)

# Pin the label above the player's hat at close range and below the
# toolbar on distant shores. The float doubles as a direct touch target.
func _fish_sign(u,p):
	var seat=flat(PLACES.get(p.zone,Vector2.ZERO)+xz(p.pos))
	if game.cam.is_position_behind(seat):return
	var base=game.cam.label_at(seat)
	if base.x< -30 or base.x>1310 or base.y<57 or base.y>850:return
	var pin=game.cam.label_at(seat+Vector3.UP*p.height)
	var hat=game.cam.label_at(game.hero.position+Vector3.UP*2.46)
	var feet=game.cam.label_at(game.hero.position)
	if absf(pin.x-hat.x)<(.4*absf(feet.y-hat.y)+100) and pin.y<feet.y+47:
		pin.y=minf(pin.y,hat.y-36)
	pin.y=clampf(pin.y,129.,645.)
	pin.x=clampf(pin.x,119.,1106. if active=="A" else 1160.)
	label(u,pin,"东桥 · 钓鱼" if p.spot==3 else p.title,p,MINT)

func _float_hit(p):
	# Once in reach, a tap beside a float should choose the water underneath.
	# The sign above a pier still explicitly walks to the original platform.
	if cast_rect.has_area():return
	var seat=flat(PLACES.get(p.zone,Vector2.ZERO)+xz(p.pos))
	var v=seat+PIER.BOB_OFFSETS[0 if p.spot<2 else 1]
	if game.cam.is_position_behind(v):return
	var center=game.cam.label_at(v)
	if not Rect2(83,133,1114,565).has_point(center):return
	if HAND.grow(36).has_point(center):return
	if active=="A" and (center.x>1090 or center.y>570):return
	if game.uses_stick() and center.x<262 and center.y>475:return
	signs.append([Rect2(center-Vector2(34,34),Vector2(68,68)),p])

func _resident_marker(u,n):
	if n.id==0 and water_post.garden.recent>0. and not following():return
	if following() and not (trail.focus.has("resident") and trail.focus.resident==n.id):return
	if n.id==outing.partner and (outing.quiet<.4 or outing.timer>0 or ducks.focused()):return
	var p=n.p
	var pos=n.actor.position
	if game.cam.is_position_behind(pos):return
	var foot=game.cam.label_at(pos)
	if foot.x<24 or foot.x>1256 or foot.y<117 or foot.y>786:return
	if active!="A":
		var anchor=game.cam.label_at(pos+Vector3.UP*(2.25*n.actor.scale.x))
		label(u,anchor-Vector2(0,34),p.title,p,MINT)
		return
	var above=game.cam.label_at(pos+Vector3.UP*(2.56*n.actor.scale.x))
	var pin=above-Vector2(0,23)
	var hat=game.cam.label_at(game.hero.position+Vector3.UP*2.47)
	if absf(pin.x-hat.x)<126 and absf(pin.y-hat.y)<121:pin.y=minf(pin.y,hat.y-32)
	pin.y=clampf(pin.y,124.,646.)
	var name=p.title
	var close=game.hero.position.distance_to(pos)<3.0
	if close and n.id!=outing.partner:name+="   "+street.comment(self,n.id)
	var w=185. if close else 82.
	pin.x=clampf(pin.x,w,1280.-w)
	label(u,pin,name,p,MINT if close or pending.get("resident",-1)==n.id else PAPER)

func _resident_hit(n):
	if active!="A":
		street.resident(self,n)
		return
	var pos=n.actor.position
	if game.cam.is_position_behind(pos):return
	var foot=game.cam.label_at(pos)
	if not Rect2(-72,68,1424,915).has_point(foot):return
	var top=pos+Vector3.UP*2.24*n.actor.scale.x
	if game.cam.is_position_behind(top):return
	var above=game.cam.label_at(top)
	if above.y>=foot.y:return
	var w=clampf((foot.y-above.y)*.305,28.,72.)
	var r=Rect2(foot.x-w,above.y,w*2.,foot.y-above.y+6.)
	r=r.intersection(Rect2(164,196,946,438))
	if r.has_area():signs.append([r,n.p])

# Keep doors, neighbours, pickups and boats within reach. The fishing
# action gets its own button whenever another action is in range.
func _keep_action(p):
	if p.get("target","")=="bloom":return at_point(p)
	if p.is_empty() or p.target=="fish":return false
	return xz(game.hero.position).distance_to(PLACES.get(p.zone,Vector2.ZERO)+xz(p.pos))<1.55

func draw(u):
	choice.reset()
	street.begin(self,u)
	signs.clear()
	game.flock.tap.clear()
	var feet=game.cam.label_at(game.hero.position)
	var hat=game.cam.label_at(game.hero.position+Vector3.UP*2.14)
	var space=clampf(absf(feet.y-hat.y)*.43,39.,89.)
	clear_sight=Rect2(feet.x-space,minf(hat.y,feet.y)-7.,2.*space,absf(feet.y-hat.y)+10.)
	if game.cam.is_position_behind(game.hero.position):clear_sight=Rect2()
	partner_sight=Rect2()
	if outing.partner>=0:
		var mate=residents.all[outing.partner].actor
		if mate.visible and not game.cam.is_position_behind(mate.position):
			var head=game.cam.label_at(mate.position+Vector3.UP*2.16*mate.scale.x)
			var base=game.cam.label_at(mate.position)
			partner_sight=Rect2(head-Vector2(space,5.),Vector2(space*2.,maxf(0.,base.y-head.y+8.)))
	var quick=nearest() if active!="A" else {}
	show_hand=false
	var arrived=guiding() and trail.arrived
	if following() or (on_way() and quick.get("target","")=="fish"):quick={}
	# Water taps remain live. Only the unsolicited shortcut waits for a pause.
	var shore=near_water() if not on_way() and not arrived else {}
	hand_key=""
	cast_rect=Rect2()
	water_rect=Rect2()
	if game.tour and active=="A":return
	if not shore.is_empty():
		cast_rect=FARM_CAST if active=="A" else (CAST if _keep_action(quick) else HAND)
	if not route.is_empty():
		var a=xz(game.hero.position)
		var covered=0.
		var next=.7+fmod(game.t*1.2,.71)
		for b in route:
			var length=a.distance_to(b)
			while next<length and covered+next<10.:
				var dot=game.cam.label_at(flat(a.move_toward(b,next))+Vector3.UP*.14)
				if Rect2(12,118,1256,560).has_point(dot):
					u.dot(dot.x,dot.y,7,INK)
					u.dot(dot.x,dot.y,4,GOLD)
				next+=.71
			next-=length
			covered+=length
			if covered>10.:break
			a=b
		u.pill(472,25,346,62,INK,30,GOLD)
		u.text(608,63,("步行" if target=="" else target)+"    "+str(ceili(ETA))+" 米",21,PAPER)
		u.text(767,63,"停止",19,GOLD)
	if ducks.immersed():
		cast_rect=Rect2()
		ducks.paint(self,u)
		return
	if guiding() and route.is_empty():trail.draw(self,u)
	if ducks.focused():ducks.paint(self,u)
	outing.draw(self,u)
	if active!="A":street.reserve(signs)
	for row in WAYMARKS:
		var pt=Vector2(row[1],row[2])
		if active=="A" and not row[0] in ["B","C","D"]:continue
		if active=="" and row[0]=="A" and game.hero.position.z< -6.3 and game.hero.position.z> -12.5:continue
		if active=="A" and row[0]=="D" and game.hero.position.z<1.55:continue
		if ducks.focused() or (guiding() and route.is_empty() and row[0]!=trail.focus.get("zone","")):continue
		if row[0]==active or xz(game.hero.position).distance_to(pt)>(2.55 if active=="A" else 3.4):continue
		var dest=flat(pt)
		if game.cam.is_position_behind(dest):continue
		label(u,game.cam.label_at(dest+Vector3.UP*1.05),row[3]+" · "+name_of(row[0]),row[0],GOLD)
	shells.paint(self,u)
	lunch.draw(self,u)
	rain.paint(self,u)
	var near_brook=active in ["","A"] and brook.pos.distance_to(game.hero.position)<4.75
	if near_brook and (not on_way() or fishing_goal()):_fish_sign(u,brook)
	if active=="":
		meadow.paint(self,u)
		for item in letters.points:
			if item.pos.distance_to(game.hero.position)>(2.25 if ducks.focused() or guiding() else 4.8):continue
			var seen=game.story.get("scraps",{}).has(str(item.page_id))
			var where=game.cam.label_at(item.pos+Vector3.UP*2.)
			label(u,where,("重读  " if seen else "拾信  ")+item.title,item,MINT)
			var foot=game.cam.label_at(item.pos)
			signs.append([Rect2(foot-Vector2(41,81),Vector2(82,95)),item])
	loaves.paint(self,u)
	var portals=[]
	for p in doors:
		if p.zone!=active and not (active=="" and p.room=="mill"):continue
		var threshold=flat(PLACES[p.zone]+xz(p.pos))
		if threshold.distance_to(game.hero.position)>(5.8 if guiding() and trail.focus==p else 3.3):continue
		var marker=game.cam.label_at(threshold+Vector3.UP*1.48)
		var at=game.cam.label_at(threshold)
		if p.room=="mill" and game.hero.position.z> -2. and not game.overview:continue
		if p.room=="home":marker.x+=10.
		if active!="A" and at.y>119 and marker.y<124:marker.y=124
		if active=="A":
			marker.x=clampf(marker.x,216.,1030.)
			if p.room=="home" and threshold.distance_to(game.hero.position)<1.5 and marker.x>576.:
				var top=game.cam.label_at(game.hero.position+Vector3.UP*2.48)
				marker.y=clampf(minf(marker.y,top.y-34.),128.,600.)
			else:marker.y=clampf(marker.y,211.,600.)
		if p.room=="oven":marker.x+=37.
		var sign=p.title
		if p.room=="oven" and preload("res://skillet_rules.gd").meeting(game):sign+="  ·  烙饼"
		label(u,marker,("进  " if at_point(p) else "")+sign,p,Color("ffe9af"))
		portals.append([Rect2(at-Vector2(54,141),Vector2(108,154)),p])
	if active=="A":
		var intake=game.book.FLOW.SPOUT
		if game.hero.position.distance_to(intake.pos)<2.35 and not (guiding() and trail.focus==intake):
			var valve=game.cam.label_at(intake.pos+Vector3.UP*1.12)
			label(u,valve,"调水" if game.story.has("canal") else "田边水口",intake,MINT)
		var early=game.story.m<=1 and game.story.get("minimal",false)
		if not early or game.hero.position.distance_to(porch.point.pos)<1. or guiding() and trail.focus==porch.point:
			porch.badge(self,u)
	pup.paint(self,u)
	var actors=[]
	for actor in residents.near:
		if actor.actor.position.distance_to(game.hero.position)<(6.3 if guiding() and trail.focus==actor.p else 3.5):
			_resident_marker(u,actor)
			actors.append(actor)
		elif active!="A" and actor.actor.position.distance_to(game.hero.position)<6.3:
			actors.append(actor)
	if near_brook and (not on_way() or fishing_goal()):_float_hit(brook)
	if active=="A":
		for n in actors:_resident_hit(n)
		stoop.draw(self,u)
		game.flock.paint(self,u)
		signs.append_array(portals)
		porch.hit_model(self)
		water_post.paint(self,u)
		_draw_shore(u,shore)
		return
	if parts.has(active):
		var village=parts[active]
		for p in village.points:
			if p.has("resident") or hidden_sample(p):continue
			p["zone"]=active
			if xz(game.hero.position).distance_to(world_point(p))>(6.2 if guiding() and trail.focus==p else (3.2 if p.node!=null else 4.3)):continue
			var h=1.02 if p.node!=null else (p.height if p.target in ["nightboat","boots"] else 2.51)
			if p.target=="fish":
				if not on_way() or fishing_goal():_fish_sign(u,p)
				continue
			var dest=village.position+p.pos+Vector3.UP*h
			if game.cam.is_position_behind(dest):continue
			var pin=game.cam.label_at(dest)
			if p.node==null and pin.y<124 and game.cam.label_at(village.position+p.pos).y>118:pin.y=124
			label(u,pin,p.title,p,MINT if p.node!=null else GOLD if p.target in ["site","nightboat"] else PAPER)
		for n in actors:_resident_hit(n)
		signs.append_array(portals)
		for p in village.points:
			if p.has("resident") or hidden_sample(p):continue
			if p.target=="fish":
				if on_way() and not fishing_goal():continue
				_float_hit(p)
			var base=game.cam.label_at(village.position+p.pos)
			var height=115 if p.node==null else 49
			signs.append([Rect2(base.x-36,base.y-height,72,height+13),p])
	else:
		for n in actors:_resident_hit(n)
	if active=="":water_post.paint(self,u)
	choice.prepare(self,u,quick)
	street.paint(self,u,quick,shore)
	choice.paint(self,u)
	_draw_shore(u,shore)
	street.toolbar(self,u)
	if active=="F":Launch.paint(self,u)
	if game.uses_stick():u.paint_stick()
	show_hand=cast_rect!=HAND and ((guiding() and trail.arrived) or (not quick.is_empty() and
		(at_point(quick) or not on_way() and not guiding() and world_point(quick).distance_to(xz(game.hero.position))<3.25)))
	if show_hand:
		hand_key=hand_token(trail.focus if arrived else quick,arrived)
		u.draw_set_transform(game.thumb_reach())
		street.hand(self,u,quick)
		u.draw_set_transform(Vector2.ZERO)
	if u.down==32 and u.pressed_hand!=hand_key:u.down=street.CANCELLED
	var hint="路牌可以标记方向，靠近后再互动"
	if guiding():hint="脚下的箭头指向下一个转弯"
	if game.uses_stick():hint=""
	if guiding() and trail.arrived:hint=""
	if not shore.is_empty() and not guiding():hint="点水面选落点    ·    轻触「钓鱼」原地抛竿"
	elif pending.get("target","")=="coast":hint="正走向岸边    ·    推摇杆或点停止可取消"
	if game.msg_time>0:hint=game.info
	elif loaves.speak>0. and active=="B" and loaves.close and not guiding():hint=loaves.message
	if hint=="" or (ducks.focused() and not ducks.passing_by(self)):return
	var w=u.font.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+50
	u.pill(640.-w*.5,716,w,55,INK,23)
	u.text(640,751,hint,19,PAPER,true,0)

func _draw_shore(u,shore):
	if not shore.is_empty() and cast_rect.has_area():
		coast.draw_ripple(self,u,shore,false)
		coast.button(u,cast_rect,shore,cast_rect==HAND)
		if shore.spot==0 and game.book.BAY_LIFE.wants_river(game):
			water_rect=Rect2(cast_rect.end.x-224.,cast_rect.position.y-77.,224.,66.)
			u.pill(water_rect.position.x,water_rect.position.y,224,66,MINT,24,INK)
			u.text(water_rect.get_center().x,water_rect.position.y+42,"系瓶取河水",23,INK)
	elif pending.get("target","")=="coast":
		coast.draw_ripple(self,u,pending.context,true)
