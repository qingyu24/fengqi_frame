extends RefCounted

# Fish in the water the player can see. Reuse the rendered shore triangles:
# the height of a hillside or a sandbank can differ from the atlas contour.
const SEA=-.28
const REACH=2.67
const RANGE=6.75
const MIST=Color("a6f8db")
const DEPTH=Color("0b4b4a")
const BRIDGE=Rect2(6.,-2.73,5.32,2.96)
# Extra floors that cover the water plane. These match the farm, village
# foundations, ferry boardwalk, sluice and observatory in scenery / travel.
const FLOORS=[
	Rect2(-8.60,-7.30,15.70,15.30),BRIDGE,
	Rect2(-8.35,-27.15,16.70,8.19),Rect2(15.65,-27.15,16.70,8.19),
	Rect2(-8.35,16.50,16.70,12.75),Rect2(15.65,-8.75,16.70,12.75),
	Rect2(39.65,-8.75,16.70,12.75),Rect2(39.65,20.85,16.70,8.19),
	Rect2(15.80,19.60,16.40,10.40),
	Rect2(39.65,18.23,16.70,1.69),Rect2(21.68,17.41,4.98,2.27)]
# Solid silhouettes on the northern shore. A visible patch beyond one
# can be targeted from its side, never through its wall.
const WALLS=[
	Rect2(-7.67,-30.83,4.21,3.43),Rect2(-3.925,-30.15,3.08,3.06),
	Rect2(21.81,-29.56,4.66,2.38),
	Rect2(27.58,-30.03,3.61,2.38)]
var covers=FLOORS.duplicate()
var terrain:PackedVector3Array
var stride:int
var spacing:float
var corner:Vector2
var bank:Rect2
var last=Vector2.INF
var nearby={}
var last_direction=Vector2.ZERO

func setup(b,mesh):
	terrain=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	corner=b.xz(terrain[0])
	spacing=terrain[1].x-terrain[0].x
	bank=Rect2(corner,b.xz(terrain[-1])-corner)
	stride=roundi(bank.size.x/spacing)+1
	for i in b.PIER.DECKS.size():
		var at=b.PLACES[b.PIER.ZONES[i]]+b.PIER.SEATS[i]
		var depth=[2.18,1.93,2.31][i]
		var z=-.76 if i<2 else .76-depth
		covers.append(Rect2(at+Vector2(-1.33,z),Vector2(2.66,depth)))

func height(p:Vector2)->float:
	if not bank.has_point(p):return -1.
	var v=(p-corner)/spacing
	var cell=v.floor().min(bank.size/spacing-Vector2.ONE)
	var f=v-cell
	var i=int(cell.y)*stride+int(cell.x)
	var a=terrain[i].y
	var d=terrain[i+stride+1].y
	var c=terrain[i+(1 if f.x>f.y else stride)].y
	return a*(1.-maxf(f.x,f.y))+d*minf(f.x,f.y)+c*absf(f.x-f.y)

var raft_present=false
const RAFT=Rect2(8.46,1.78,2.10,1.27)
func covered(p:Vector2)->bool:
	if raft_present and RAFT.has_point(p):return true
	for r in covers:
		if r.has_point(p):return true
	return false

func wall(p:Vector2)->bool:
	if p.y> -26.7:return false
	for r in WALLS:
		if r.has_point(p):return true
	return false

func wet(p:Vector2)->bool:
	return p.is_finite() and height(p)<SEA and not covered(p) and not wall(p)

func local_name(p:Vector2):
	var x=p.x
	var z=p.y
	if x>5. and x<13. and z> -8. and z<10.:
		return [0,"农场东桥" if absf(z+1.25)<3.4 else ("磨坊溪潭" if z<0. else "萤草河滩")]
	if absf(x)<9. and z> -21. and z< -10.:return [0,"白鹭西潭" if x<0. else "白鹭东潭"]
	if x>16. and x<31. and z> -20. and z< -8.:return [1,"钟岬静湖"]
	if x>14. and x<36. and z>9. and z<24.:return [1,"浮灯内湖" if z<16.5 else "浮灯渡口"]
	if x> -10. and x<10. and z< -22.:return [0,"白鹭溪"]
	if x< -10.:return [2,"西风崖"]
	if z< -21. and x<35.:return [2,"钟岬北岸"]
	if z>11. and z<23. and x>38.:return [2,"双潮闸"]
	if z>25. and x<14.:return [2,"旧园南岸"]
	return [2,"青瓷外湾" if z<11. else "风栖外湾"]

func context(at:Vector2,water:Vector2):
	var v=water-at
	var landing=at+v.limit_length(RANGE)
	var zone=local_name(water)
	var aim=Vector2(.5+.431*v.normalized().x,.93-.86*clampf((v.length()-.65)/(RANGE-.65),0.,1.))
	return {"spot":zone[0],"name":zone[1],"aim":aim,"origin":at,"water":water,"landing":landing,"far":v.length()>RANGE}

# Reaching over a short bank or jetty is fine. A second land crossing, a
# covered channel or a sandbar in the way means we need another bank.
func lane(at:Vector2,water:Vector2)->bool:
	# A discrete line walk can miss a corner of the northern huts. Reserve
	# room on both sides of the line to swing the rod and bring a fish in.
	if minf(at.y,water.y)<-27.:
		for wall_box in WALLS:
			var box=wall_box.grow(.184)
			var move=water-at
			if maxf(water.y,at.y)<box.position.y or minf(water.y,at.y)>=box.end.y:continue
			var left=0.
			var right=1.
			if absf(move.y)>.0001:
				var y0=(box.position.y-at.y)/move.y
				var y1=(box.end.y-at.y)/move.y
				left=clampf(minf(y0,y1),0.,1.)
				right=clampf(maxf(y0,y1),0.,1.)
			var low=at.x+left*move.x
			var high=at.x+right*move.x
			if minf(low,high)<box.end.x and maxf(low,high)>=box.position.x:return false
	var d=at.distance_to(water)
	if d>RANGE and not wet(at.move_toward(water,RANGE)):return false
	var steps=maxi(1,ceili(d/.235))
	var entered=false
	for i in range(1,steps):
		var here=at.lerp(water,float(i)/steps)
		if wall(here) or (raft_present and RAFT.has_point(here)):return false
		if wet(here):entered=true
		elif entered or (i+1)*d/steps>REACH+.235:return false
	return entered or d<=REACH

func close_by(b):
	var at=b.xz(b.game.hero.position)
	var facing=Vector2(sin(b.game.body.rotation.y),cos(b.game.body.rotation.y))
	if at==last and last_direction.dot(facing)>.99:return nearby
	last=at
	last_direction=facing
	nearby={}
	if b.COUNTRY._shore(at)>2.*REACH+.7:return nearby
	var best=INF
	var chosen=Vector2.ZERO
	for j in 16:
		var front=Vector2.from_angle(j*TAU/16.)
		for dist in [1.41,2.11,REACH]:
			var score=dist-.85*facing.dot(front)
			if score>=best:break
			var p=at+front*dist
			if not wet(p) or not lane(at,p):continue
			for extra in 3:
				if not wet(p+front*.37):break
				p+=front*.37
			best=score
			chosen=p
			break
	if best<INF:nearby=context(at,chosen)
	return nearby

func cast(b,info):
	if info.is_empty() or b.game.locked:return false
	var g=b.game
	b.clear()
	g.dst=g.hero.position
	g.mouse_farming=false
	g.selected=null
	last=info.origin
	nearby=info
	var d=info.landing-info.origin
	last_direction=d.normalized()
	g.body.rotation.y=atan2(d.x,d.y)
	g.book.open_fishing(info.spot,info)
	return true

func pier(b,i):
	var at=b.xz(b.game.hero.position)
	var mark=b.PLACES.get(b.PIER.ZONES[i],Vector2.ZERO)+b.PIER.SEATS[i]+b.xz(b.PIER.BOB_OFFSETS[0 if i<2 else 1])
	var chosen=context(at,mark)
	chosen.name=b.PIER.NAMES[i]
	return cast(b,chosen)

# Search the actual navigation boundary on the tapped shore. Adjacent cells
# follow the shoreline every 25 cm, including both sides of the east bridge.
func find_bank(b,water:Vector2,at:Vector2):
	var grid=b.grid
	var center=Vector2i((water/b.STEP).round()).clamp(grid.region.position,grid.region.end-Vector2i.ONE)
	var radius=ceili((RANGE+1.0)/b.STEP)
	var bounds=Rect2i(center-Vector2i.ONE*radius,Vector2i.ONE*(radius*2+1)).intersection(grid.region)
	var best=INF
	var stand=Vector2.INF
	for y in range(bounds.position.y,bounds.end.y):
		for x in range(bounds.position.x,bounds.end.x):
			var cell=Vector2i(x,y)
			if grid.is_point_solid(cell):continue
			var p=grid.get_point_position(cell)
			var d=p.distance_to(water)
			var score=p.distance_to(at)+.86*d+maxf(0.,d-RANGE)*2.5
			if score>=best:continue
			var ahead=cell+Vector2i((water-p).normalized().round())
			if grid.is_in_boundsv(ahead) and not grid.is_point_solid(ahead):continue
			if not b.can_walk(p) or not lane(p,water):continue
			best=score
			stand=p
	return stand

# Beside a breakwater the desired point may only be approachable from
# behind a wall. Slide the bobber to a neighbouring patch on that same
# surface instead of taking the player to a different pond.
func approach(b,at:Vector2,water:Vector2):
	if lane(at,water):return context(at,water)
	var stand=find_bank(b,water,at)
	if stand.is_finite():return context(stand,water)
	for radius in [.68,1.55,2.75,4.55,6.25]:
		for j in 8:
			var side=water+Vector2.from_angle(j*PI*.25)*radius
			if not wet(side):continue
			var unobstructed=true
			for k in range(1,ceili(radius/.25)):
				if not wet(water.move_toward(side,k*.25)):
					unobstructed=false
					break
			if not unobstructed:continue
			stand=find_bank(b,side,at)
			if stand.is_finite():
				var ctx=context(stand,side)
				var place=local_name(water)
				if place[0]!=ctx.spot:continue
				ctx.name=place[1]
				ctx.water=water
				ctx.shifted=true
				return ctx
	return {}

func walk(b,water:Vector2):
	if b.game.locked or not wet(water):return false
	if b.game.day!=b.last_day:b.new_day()
	var at=b.xz(b.game.hero.position)
	var ctx=approach(b,at,water)
	if ctx.is_empty():
		b.game.say("这里被挡住了，换个方向点水面试试")
		return true
	var stand=ctx.origin
	if at.is_equal_approx(stand):return cast(b,ctx)
	var zone=b.area_at(stand)
	var destination={"target":"coast","zone":zone,"title":"去"+ctx.name+"钓鱼","context":ctx}
	if b.navigate(stand,zone,destination):
		if ctx.get("shifted",false):b.game.say("前面有遮挡，往旁边挪一点抛竿")
		elif ctx.far:b.game.say("那里太远了，沿岸找个能抛到的落点")
	return true

func water_under(b,m)->Vector2:
	var cam=b.game.cam
	var origin=cam.ray_start(m)
	var dir=cam.ray_direction(m)
	var point=Plane(Vector3.UP,SEA).intersects_ray(origin,dir)
	if point==null:return Vector2.INF
	var w=b.xz(point)
	return w if wet(w) and visible_from(b,w,dir) else Vector2.INF

func tap(b,m):
	return tap_at(b,water_under(b,m))

func tap_at(b,w:Vector2):
	if not w.is_finite():return false
	var at=b.xz(b.game.hero.position)
	if lane(at,w):return cast(b,context(at,w))
	b.mark_water(w)
	return true

func visible_from(b,w,dir):
	# The passenger boat occludes projected fish markers, not adjacent casts.
	if w.y>27. and b.parts.has("F") and b.parts.F.visible:
		var boat=b.parts.F.south_boat
		if boat and boat.hull.visible:
			var p=w-b.xz(boat.hull.global_position)
			var ray=b.xz(dir)/dir.y
			if (p+ray*.34).length_squared()<11. and ((p+ray*.34)/Vector2(2.86,1.39)).length_squared()<1.:return false
			if Rect2(-2.1,-.99,2.03,1.98).has_point(p+ray*1.69):return false
	# A tap on the upper edge of the bridge must still mean 'walk'.
	for level in [-.15,.025,.36,.72,1.18]:
		var p=w+b.xz(dir)*((level-SEA)/dir.y)
		if wall(p) or height(p)>level or (level<.1 and covered(p)) or (level<=.72 and BRIDGE.has_point(p)):return false
	return true

# A low ripple and a darting shadow hint at the nearest open water.
func draw_ripple(b,u,info,walking):
	var g=b.game
	var landing=info.landing
	var water=Vector3(landing.x,SEA,landing.y)
	if g.cam.is_position_behind(water):return
	var p=g.cam.label_at(water)
	if not Rect2(64,122,1152,540).has_point(p):return
	if g.uses_stick() and p.x<270 and p.y>455:return
	if not walking and b.game.raft_view.hot.grow(16.).has_point(p):return
	if not visible_from(b,landing,g.cam.ray_direction(p)):return
	for mark in b.signs:
		if mark[0].grow(8.).has_point(p):return
	var t=g.t
	var depth=g.cam.label_at(water+g.cam.global_transform.basis.x*.41).distance_to(p)
	var scale=clampf(depth/32.,.55,1.29)
	var dir=Vector2.from_angle(t*.91)
	var color=Color("ffe098") if walking else Color("d8ffdc")
	u.draw_set_transform(p,0.,Vector2(scale,scale*.58))
	for i in 2:
		var wave=fposmod(.72*t+.5*i,1.)
		u.draw_arc(Vector2.ZERO,8.+wave*32.,dir.angle()+2.8*i,dir.angle()+2.8*i+5.57,28,Color(color,.86*(1.-wave)),3.,true)
	if walking:
		u.dot(0.,0.,8.,DEPTH)
		u.dot(0.,0.,5.,color)
	else:
		var tilt=t*1.31
		var tail=sin(8.*t)*2.6
		u.draw_set_transform(p+Vector2(12.*cos(tilt),5.*sin(tilt))*scale,atan2(.47*cos(tilt),-sin(tilt)),Vector2(scale,scale*.45))
		u.draw_colored_polygon(PackedVector2Array([Vector2(-8.,0.),Vector2(-17.,tail-6.),Vector2(-17.,tail+6.)]),Color("0e4254aa"))
		u.dot(0.,0.,10.,Color("0e4254aa"))
		u.dot(4.,-2.,1.8,MIST)
	u.draw_set_transform(Vector2.ZERO)

func button(u,rect,info,main):
	var size=rect.size
	var p=rect.get_center()
	var x=rect.position.x+size.x*.16
	var y=p.y
	u.pill(rect.position.x,rect.position.y+4.,size.x,size.y,Color("10312c5e"),29.)
	u.pill(rect.position.x,rect.position.y,size.x,size.y,Color("8ce8be") if main else DEPTH,29.,Color("fff4d2") if main else MIST)
	var ink=DEPTH if main else Color("fff4d2")
	u.dot(x,y,22.,DEPTH if main else MIST)
	var fish=Color("fff2bf") if main else DEPTH
	u.draw_colored_polygon(PackedVector2Array([Vector2(x-4.,y),Vector2(x-14.,y-7.),Vector2(x-14.,y+7.)]),fish)
	u.draw_set_transform(Vector2(x+3.,y),-.22,Vector2(1.,.72))
	u.dot(0.,0.,11.,fish)
	u.dot(5.,-1.,2.,DEPTH if main else MIST)
	u.draw_set_transform(Vector2.ZERO)
	u.text(p.x+size.x*.09,y+8.,info.name+" · 钓鱼",24 if main else 19,ink)
