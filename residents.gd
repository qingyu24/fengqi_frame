extends RefCounted
const Launch=preload("res://launch_lights.gd")
const PierBread=preload("res://pier_bread.gd")
const Signals=preload("res://road_signals.gd")
# Timetables store departure hours, a district-local workbench and a short
# errand nearby. A resident can be intercepted anywhere along the shared road.
const ACTOR=preload("res://residents_actor.gd")
const PEOPLE=preload("res://town.gd").PEOPLE
const STOPS=[
	[[8.,"B",-4.85,.97,"验邮戳",-5.31,-.68],[10.2,"A",4.21,-1.12,"收田间信",4.36,.85],[15.5,"B",-4.46,-.59,"分拣晚邮",-2.92,.48]],
	[[8.,"B",3.67,1.16,"修木凳",2.33,2.03],[10.5,"F",-4.62,1.42,"加固扶手",-6.14,.32],[15.72,"B",3.05,2.64,"收木料",1.92,1.45]],
	[[8.,"D",-2.56,-.12,"看橘花",-3.72,1.47],[11.05,"D",3.48,.91,"挑甜橘",2.51,-.76],[15.33,"B",5.05,1.24,"分橘糖",4.3,-.44]],
	[[8.,"B",-1.34,.31,"试烤面包",-2.17,1.98],[11.42,"B",5.19,.34,"送午餐",4.56,1.99],[16.03,"F",-3.75,-.16,"卖热面包",-5.22,1.06]],
	[[8.,"F",-1.93,.65,"验船灯",-.97,-.84],[11.3,"I",1.14,-.86,"核对潮时",2.88,.43],[16.35,"F",1.18,-.52,"点亮船灯",-.76,-.84]],
	[[8.,"C",-3.48,.89,"给白鹭换药",-1.47,-.54],[10.51,"A",-4.49,3.48,"巡诊鸡舍",-4.55,1.3],[15.69,"B",-4.17,2.16,"备药箱",-3.11,3.21]],
	[[8.,"C",2.68,.31,"数白鹭",1.43,-.82],[10.99,"D",-.94,1.05,"查旧园鸟巢",-1.89,2.52],[15.27,"A",4.32,1.93,"记归鸟",4.56,3.69]],
	[[8.,"G",-3.07,.88,"试釉色",-1.79,-.49],[10.86,"F",3.77,2.15,"淘细泥",2.44,3.33],[15.84,"G",-2.22,1.83,"验灯盏",-.89,.57]],
	[[8.,"I",-3.74,.74,"核记录",-4.73,-.78],[11.19,"I",-2.22,-.27,"登记水位",-1.49,1.74],[15.91,"B",-.91,-.65,"校对账册",.71,.39]],
	[[8.,"E",3.04,.93,"试风向",4.38,-.58],[11.72,"E",5.55,1.43,"练旗语",3.81,2.82],[15.26,"B",1.85,1.51,"折纸灯",2.88,.18]],
	[[8.,"E",-3.44,.5,"校钟摆",-1.82,-.76],[11.14,"C",-2.61,.39,"听竹音",-.84,1.84],[16.52,"E",-1.45,.51,"敲晚钟",-.92,-1.02]],
	[[8.,"I",2.52,-.28,"量水位",1.37,1.22],[10.07,"A",-4.34,.61,"测田间水深",-4.44,-.63],[15.0,"B",3.11,-.84,"描水路图",1.79,-.57]]
]
const RAIN={
	1:[10.5,"F",-4.62,1.42,"修湿滑栈板",-6.14,.32],
	2:[11.05,"D",2.58,-.54,"收落果",3.81,1.16],
	4:[11.3,"I",1.14,-.86,"查涨潮线",2.88,.43],
	5:[10.51,"A",-4.49,3.48,"换干草",-4.55,1.3],
	6:[10.99,"D",1.86,2.71,"看雨后水洼",.68,1.03],
	7:[10.86,"F",3.77,2.15,"淘雨后泥",2.44,3.33],
	10:[11.14,"C",-2.61,.39,"听檐雨",-.84,1.84],
	11:[10.07,"A",-4.4,1.58,"验排水沟",-4.42,.09]
}
# Ordered junctions mirror the actual paths through the meadow. Keeping
# this graph small avoids A* on the 74k-cell player grid every frame.
const NODES=[Vector2(0,-1.25),Vector2(24,-1.25),Vector2(0,-24),Vector2(0,24),Vector2(24,-24),Vector2(24,24),Vector2(48,-1.25),Vector2(48,24),
	Vector2(14.2,-1.25),Vector2(14.2,24),Vector2(38.2,-1.25),Vector2(38.2,24),Vector2(33.8,-1.25),Vector2(33.8,-24),
	Vector2(-4.32,-1.25),Vector2(-4.32,12),Vector2(-9.8,12),Vector2(-9.8,24)]
const TOWNS=["A","B","C","D","E","F","G","I"]
const ROADS=[[0,8,1,12,10,6],[2,4,13,12],[17,3,9,5,11,7],[8,9],[10,11],[2,0,14,15,16,17]]
var graph=AStar2D.new()
var all=[]
var rain=false
var cook_together=false
var time=0.
var last_clock=8.
var near=[]
var housed=-1
var factory:Node3D
var host
var mail_stop
var duty=0

func create(b):
	host=b.game
	mail_stop=b.water_post
	factory=Node3D.new()
	factory.name="BayNeighbours"
	b.game.add_child(factory)
	for i in NODES.size():graph.add_point(i,NODES[i])
	for road in ROADS:
		for j in range(1,road.size()):graph.connect_points(road[j-1],road[j])
	for i in STOPS.size():
		var name=PEOPLE[i][0]
		var actor=ACTOR.new()
		factory.add_child(actor)
		actor.name="Neighbour"+str(i)
		actor.visible=false
		var p={"title":name,"target":"resident:"+name,"resident":i,"npc":actor,"node":null,"pos":Vector3.ZERO,"zone":"","height":2.78}
		all.append({"id":i,"actor":actor,"p":p,"at":Vector2.ZERO,"way":[],"slot":0,"heading":0.,"rest":0.,"out":false,"seen":false,"built":false,"still":0.,"wait":0.})

func _desk_duty():
	if not host:return 0
	if host.story.m in [19,20,21,22]:return host.story.m
	if not host.story.m in [14,17]:return 0
	var entry=host.story.get("register",{})
	if host.story.m==17 and entry.has("route"):return 2+int(entry.route)
	return 1

func after_breakfast(b):
	if not cook_together:return
	cook_together=false
	for i in [3,9]:
		var n=all[i]
		n.still=0.
		_depart(b,n,_shift(i,b.game.clock))

const Ferry=preload("res://floating_garden.gd")
func _row(i,slot):
	if i==0 and slot==1 and host and mail_stop:
		var address=mail_stop.record(host)
		if Ferry.due(host,address):
			var stop=Ferry.landing(address)
			return [10.2,"A",stop.x,stop.y,"给木牌送信",4.21,-1.12]
	if cook_together and slot==0:
		if i==9:return [8.,"B",.46,-1.37,"陪哥哥看火",.22,-.55]
		if i==3:return [8.,"B",-1.14,-1.06,"搬两张凳子",-1.58,-.46]
	if duty==19 and i==11:return [8.,"D",-2.21,3.5,"试摆公地",-3.14,2.51]
	if duty==20 and i==4:return [8.,"I",1.33,3.49,"守夜班",.47,2.71]
	if duty==21 and i==10:return [8.,"E",3.46,-1.64,"等船回音",2.66,-.91]
	if duty==22 and i==0:return [8.,"B",-3.45,-1.38,"等最后一封信",-4.37,-.47]
	if i==8 and duty in [1,2,3]:
		return [[],[8.,"B",2.98,-1.38,"查退件",2.95,-.31],[8.,"B",-3.78,-1.38,"送更正信",-4.63,-.69],[8.,"B",-1.91,3.32,"等公示",-3.42,3.17]][duty]
	if rain and slot==1 and RAIN.has(i):return RAIN[i]
	return STOPS[i][slot]

func _shift(i,hour):
	if hour>=STOPS[i][2][0]:return 2
	if hour>=STOPS[i][1][0]:return 1
	return 0

func _anchor(b,r,walk):
	return b.PLACES[r[1]]+(Vector2(r[5],r[6]) if walk else Vector2(r[2],r[3]))

func _rehome(b,n):
	var old=n.p.zone
	var current=b.area_at(n.at)
	if old!=current:
		if b.parts.has(old):b.parts[old].points.erase(n.p)
		n.p.zone=current
		if b.parts.has(current):b.parts[current].points.append(n.p)
	var point=b.flat(n.at)
	n.actor.position=point
	var origin=b.PLACES.get(current,Vector2.ZERO)
	n.p.pos=point-Vector3(origin.x,0,origin.y)

func register_town(k,town):
	for n in all:
		if n.id!=housed and n.p.zone==k:town.points.append(n.p)

func reset(b):
	cook_together=preload("res://skillet_rules.gd").home(b.game)
	duty=_desk_duty()
	housed=-1
	all[3].actor.set_tray(-1)
	for town in b.parts.values():
		for n in all:town.points.erase(n.p)
	rain=int(b.game.day)%5==4
	time=0.
	last_clock=b.game.clock
	for n in all:
		var i=n.id
		n.slot=_shift(i,b.game.clock)
		n.way.clear()
		n.heading=.29*sin(2.1*i)
		n.actor.rotation.y=n.heading
		n.actor.visible=false
		if n.built:preload("res://ribbon_flower.gd").dress(b.game,n)
		n.out=false
		n.seen=false
		n.p.zone=""
		n.rest=4.15+fmod(i*5.7,17.)
		n.still=0.
		n.wait=0.
		n.at=_anchor(b,_row(i,n.slot),false)
		_rehome(b,n)
	near.clear()
	if b.porch!=null:set_guest(b,b.porch.indoor())

# The interior owns the visible model while tea is being served. Remove
# every outdoor reference, including collision probes and tap targets.
func set_guest(b,index):
	if index==housed:return
	if housed>=0:
		var old=all[housed]
		old.slot=_shift(old.id,b.game.clock)
		old.at=_anchor(b,_row(old.id,old.slot),false)
		old.p.zone=""
		old.way.clear()
		old.out=false
		old.rest=5.1
		old.wait=0.
		old.still=0.
		_rehome(b,old)
	housed=index
	if housed<0:return
	var n=all[housed]
	if b.parts.has(n.p.zone):b.parts[n.p.zone].points.erase(n.p)
	near.erase(n)
	n.actor.visible=false
	n.seen=false
	n.way.clear()
	n.at=Vector2(-4.,-1.61)
	n.p.zone="A"
	n.p.pos=b.flat(n.at)
	n.actor.position=n.p.pos

func zone(i):
	if i<0 or i>=all.size():return "A"
	var n=all[i]
	return n.p.zone if n.p.zone!="" else _row(i,n.slot)[1]

func activity(b,i):
	if i<0 or i>=all.size():return ""
	if i==b.loaves.who:return "带着热面包" if b.loaves.saved else "去窗下看面包篮"
	if i==b.stoop.who:return b.stoop.activity()
	if i in b.lunch.group:return "在街角吃饭" if all[i].way.is_empty() else "正去街角餐桌"
	if i==b.outing.partner:return "和你一起散步"
	if i==housed:return "在农舍等你喝茶"
	var n=all[i]
	var r=_row(i,n.slot)
	if n.p.zone!=r[1]:return "正去"+b.name_of(r[1])
	if i==3 and n.slot==2 and PierBread.left(b.game)==0:
		return "在看客船靠岸" if Launch.alongside(b.game) else "晚船面包已售完"
	return r[4]

func shift_at(i,slot):
	return _row(i,slot)

func on_errand(b,i):
	return i==housed or i==b.loaves.who or i==b.stoop.who or i in b.lunch.group or i==b.outing.partner

func schedule(b,i):
	if i<0 or i>=all.size():return ""
	if i==b.loaves.who:return activity(b,i)+"。一会儿还得回去上工。"
	if i==b.stoop.who:return b.stoop.activity()+"。一会儿就回去上工。"
	if i in b.lunch.group:return "今天留了两个位子。到烤炉街南边靠花篱的餐桌碰面。"
	if i==b.outing.partner:return "今天结伴出门。可以随时道别，明天各自回去上工。"
	if i==housed:return "今天应邀做客。进农舍招待，喝过茶后再继续原来的行程。"
	var result=[]
	for j in 3:
		var r=_row(i,j)
		result.append(["早","午","晚"][j]+" "+b.name_of(r[1])+r[4])
	return "  ·  ".join(result)

func _append(n,p):
	var start=n.at if n.way.is_empty() else n.way.back()
	if start.distance_squared_to(p)>.005:n.way.append(p)

func _depart(b,n,slot):
	var r=_row(n.id,slot)
	var dest=_anchor(b,r,false)
	n.slot=slot
	n.way.clear()
	n.out=false
	n.wait=0.
	if n.p.zone!=r[1]:
		var first=TOWNS.find(n.p.zone)
		if first<0:first=graph.get_closest_point(n.at)
		var last=TOWNS.find(r[1])
		var points=graph.get_point_path(first,last)
		# Cross the farm by the post road, leaving every planted row free.
		if first==0 and n.at.y>-.5:_append(n,Vector2(n.at.x,-1.25))
		for p in points:
			# Stop at the eastern lamp on the way in, before the centre junction.
			if n.id==0 and r[4]=="给木牌送信" and p==NODES[0] and points.size()>1 and points[-2]==NODES[8]:continue
			_append(n,p)
		if last==0:_append(n,Vector2(dest.x,-1.25))
	_append(n,dest)
	n.rest=14.+fmod(n.id*4.73,11.)

# Space for passing on a narrow lane, with the moving person yielding first.
func _detour(b,n,peer):
	# One of the path junctions may be occupied for minutes by a farmer.
	# Round that corner one cell early, then rejoin the marked road.
	while n.way.size()>1 and n.way[0].distance_squared_to(peer)<1.47:n.way.pop_front()
	if n.way[0].distance_squared_to(peer)<.99 and n.at.distance_squared_to(n.way[0])<2.4:
		n.way.pop_front()
		n.rest=5.
		return
	var goal=n.at.move_toward(n.way[0],2.88)
	if not b.can_walk(goal):goal=n.way[0]
	var held=[]
	var anchor=Vector2i((peer/b.STEP).round())
	var start=b.nearest_cell(n.at)
	for j in range(-4,5):
		for k in range(-4,5):
			var cell=anchor+Vector2i(j,k)
			if cell==start or not b.grid.is_in_boundsv(cell) or b.grid.is_point_solid(cell):continue
			if b.grid.get_point_position(cell).distance_squared_to(peer)<.702:
				held.append(cell)
				b.grid.set_point_solid(cell)
	var path=b.grid.get_point_path(start,b.nearest_cell(goal))
	for cell in held:b.grid.set_point_solid(cell,false)
	if path.size()<2:return
	var original=n.way[0]
	if original.distance_to(goal)<.05:n.way.pop_front()
	for j in range(path.size()-1,0,-1):
		if j+1<path.size() and path[j]-path[j-1]==path[j+1]-path[j]:continue
		n.way.push_front(path[j])

func _advance(b,n,dt,hero):
	var before=n.at
	var towards=n.way[0]-before
	var dist=towards.length()
	if dist<.014:
		n.way.pop_front()
		return 0.
	var step=towards/dist
	var speed=1.72+.09*(n.id%4)
	if n.id in [1,2]:speed=1.56
	if n.id==9:speed=2.04
	var stride=minf(speed*dt,dist)
	var next=before+step*stride
	var peer=hero
	var yield_time=.27
	var spacing=.754
	var closest=next.distance_squared_to(hero)
	for other in all:
		if other.id==n.id or other.id==housed:continue
		var gap=other.at.distance_squared_to(next)
		if gap<closest:
			peer=other.at
			# Break symmetry when two walkers approach head-on. One waits
			# for the other to go around, instead of both choosing the same side.
			yield_time=1.89 if other.id<n.id and not other.way.is_empty() else .23
			closest=gap
			spacing=.744
	if closest<spacing*spacing and next.distance_squared_to(peer)<before.distance_squared_to(peer):
		n.wait+=dt
		if n.wait>yield_time:
			n.wait=0.
			_detour(b,n,peer)
		return 0.
	else:n.wait=0.
	if not b.can_walk(next):
		# Recover from a blocked verge without skipping across water.
		var dx=Vector2(step.x,0.)*stride
		var dz=Vector2(0.,step.y)*stride
		if dx.length_squared()>.000001 and b.can_walk(before+dx):next=before+dx
		elif dz.length_squared()>.000001 and b.can_walk(before+dz):next=before+dz
		else:return 0.
	n.at=next
	n.heading=atan2(next.x-before.x,next.y-before.y)
	if n.at.distance_to(n.way[0])<.014:
		n.way.pop_front()
		if n.way.is_empty():n.heading=.42*sin(n.id*1.98+float(n.slot)*1.78)
	return next.distance_to(before)/maxf(dt,.0001)

# A stop at the bread window stays on the town grid. Temporarily reserve
# the farmer's footprint when routing the neighbour, even on a narrow approach.
func street_walk(b,n,goal,hero):
	var held=occupy(b,n.id,goal,n.at)
	var start=b.nearest_cell(n.at)
	var finish=b.nearest_cell(goal)
	var key=Vector2i((hero/b.STEP).round())
	for x in range(-3,4):
		for y in range(-3,4):
			var cell=key+Vector2i(x,y)
			if not b.grid.is_in_boundsv(cell) or cell in [start,finish] or b.grid.is_point_solid(cell):continue
			if b.grid.get_point_position(cell).distance_squared_to(hero)<.52:
				held.append(cell)
				b.grid.set_point_solid(cell)
	var path=b.grid.get_point_path(start,finish)
	for i in held:b.grid.set_point_solid(i,false)
	if path.is_empty():return false
	n.way.clear()
	n.still=0.
	n.wait=0.
	n.out=false
	for pt in path:_append(n,pt)
	_append(n,goal)
	return true

func street_step(b,n,dt):
	var origin=n.at
	var remaining=dt*(1.55 if n.id in [1,2] else 1.92)
	while remaining>0. and not n.way.is_empty():
		var next=n.way[0]
		var d=n.at.distance_to(next)
		n.at=n.at.move_toward(next,remaining)
		if d>remaining:break
		remaining-=d
		n.way.pop_front()
	if n.at!=origin:
		n.heading=atan2(n.at.x-origin.x,n.at.y-origin.y)
		_rehome(b,n)
	return origin.distance_to(n.at)/maxf(dt,.0001)

func _build(b,n):
	n.actor.build(n.id,b.game.compact,false,true)
	n.built=true
	preload("res://ribbon_flower.gd").dress(b.game,n)

# A deliberate time cut under a full-screen postcard can finish a shift.
# Keep anyone on a personal errand, lunch or home visit with their host.
func settle_after_wait(b):
	for n in all:
		var index=n.id
		if on_errand(b,index):continue
		var slot=_shift(index,b.game.clock)
		if slot==n.slot and n.way.is_empty():continue
		var dest=_anchor(b,_row(index,slot),false)
		if dest.distance_to(b.xz(b.game.hero.position))<1.1:continue
		n.slot=slot
		n.at=dest
		n.way.clear()
		n.out=false
		n.still=0.
		n.wait=0.
		n.rest=7.+index*.74
		n.heading=.0
		n.actor.rotation.y=0.
		_rehome(b,n)

func update(b,delta):
	var dt=clampf(delta,0.,.1)
	time+=dt
	near.clear()
	var hero=b.xz(b.game.hero.position)
	var hour=b.game.clock
	if on_errand(b,3):all[3].actor.set_tray(-1)
	var following=b.pending.get("resident",-1)
	var jump=absf(hour-last_clock)>1.
	var work=_desk_duty()
	if work!=duty:
		duty=work
		if housed!=8:_depart(b,all[8],_shift(8,hour))
	last_clock=hour
	for n in all:
		var i=n.id
		if i==housed:continue
		if i==b.outing.partner:
			b.outing.step_with(b,n,dt,hero)
			continue
		if i in b.lunch.group:
			var pace=b.lunch.advance(b,n,dt)
			var dist=n.at.distance_squared_to(hero)
			if dist<100.:near.append(n)
			var visible=dist<(560. if b.game.overview else 318.)
			if visible:
				if not n.built:_build(b,n)
				n.actor.pose(dt,pace,n.heading,b.game.hero.position-n.actor.position,false)
			n.actor.visible=visible
			n.seen=visible
			continue
		if i==b.stoop.who:
			b.stoop.step(b,n,dt,hero)
			continue
		if i==b.loaves.who:
			b.loaves.step(b,n,dt,hero)
			continue
		var slot=_shift(i,hour)
		var dist=n.at.distance_squared_to(hero)
		if slot!=n.slot:
			_depart(b,n,slot)
			# Time skips can settle both endpoints offscreen. A visible
			# traveller always finishes the walk, including when followed.
			if jump and following!=i and dist>625. and n.way.size()>0 and n.way[-1].distance_squared_to(hero)>625.:
				n.at=n.way[-1]
				n.way.clear()
				_rehome(b,n)
				dist=n.at.distance_squared_to(hero)
		var pace=0.
		n.still=maxf(0.,n.still-dt)
		var meeting=(following==i and dist<7.84) or (n.still>0. and dist<6.25)
		if not meeting and dt>0.:
			if not n.way.is_empty():
				pace=_advance(b,n,dt,hero)
				if pace>0.:_rehome(b,n)
			elif i==3 and n.slot==2 and n.p.zone=="F" and hour>=17.85 and hour<Launch.CAST_OFF and PierBread.left(b.game)==0:
				var post=b.PLACES.F+Vector2(-2.02,4.02)
				if hero.distance_squared_to(post)<1.24:post.x-=2.94
				if n.at.y<b.PLACES.F.y+3.39 and n.at.distance_squared_to(post)>.16:
					_append(n,post)
				n.rest=1.
			elif dist>5.29:
				n.rest-=dt
				if n.rest<=0.:
					n.out=not n.out
					_append(n,_anchor(b,_row(i,n.slot),n.out))
					n.rest=16.4+fmod(i*7.8+time*.617,17.6)
		if dist<100.:near.append(n)
		var visible=dist<(560. if b.game.overview else 318.)
		if visible:
			if not n.built:_build(b,n)
			if i==3:
				n.actor.set_tray(PierBread.left(b.game) if PierBread.open(b) else -1)
				if n.actor.rolls>=0 and n.way.is_empty():
					n.heading=.45*sin(time*.65)
					if n.actor.rolls==0 and Launch.alongside(b.game):
						n.heading=atan2(20.53-n.at.x,31.17-n.at.y)
						if not Launch.answered(b.game):n.heading+=.16*sin(time*.76)
			if not n.seen:n.actor.rotation.y=n.heading
			n.actor.pose(dt,pace,n.heading,b.game.hero.position-n.actor.position,i in [0,5,7,8])
			if i==3 and n.actor.rolls==0 and n.way.is_empty() and dist>1.2 and Launch.alongside(b.game) and b.parts.has("F"):
				var boat=b.parts.F.south_boat
				if boat.started>=0.:Signals.pose(n.actor,0,b.parts.F.time-boat.started)
			if dist<13. and n.actor.wave_time<1.72:
				Signals.pose(n.actor,Signals.style(b.game,i),n.actor.wave_time)
		if visible!=n.seen:
			n.actor.visible=visible
			n.seen=visible

func closest(b,limit):
	var hero=b.xz(b.game.hero.position)
	var best={}
	var max_d=limit*limit
	for n in near:
		var d=hero.distance_squared_to(n.at)
		if d<max_d:
			best=n.p
			max_d=d
	return best

# Only idle feet block the player's route. Record the original walkable
# cells so a departure never opens a new path through a fence or water.
func occupy(b,skip,goal,start):
	var held=[]
	for n in all:
		if n.id==b.outing.partner or n.id==housed or n.id==skip or not n.way.is_empty():continue
		if n.at.distance_squared_to(goal)<1.44 or n.at.distance_squared_to(start)<.99:continue
		var cell=Vector2i((n.at/b.STEP).round())
		for x in range(-3,4):
			for z in range(-3,4):
				var key=cell+Vector2i(x,z)
				if b.grid.is_point_solid(key):continue
				if b.grid.get_point_position(key).distance_squared_to(n.at)<.676:
					held.append(key)
					b.grid.set_point_solid(key)
	return held

const LINES=[
	["这封信的收件人画了只鸭子。还好我认得。","我来取信。你家门口那只鸡又跟了我一路。","今晚的船邮还没封袋。要不要添一张明信片？"],
	["这条板凳有点摇。你先坐另一头，我听听哪儿响。","扶手低了半掌，麦芽现在自己就能上船了。","木屑我留了些，明早烤炉引火用得上。"],
	["橘花开得密也得留空。给蜜蜂转个身嘛。","挑个丑点的橘子尝尝，向阳那面最甜。","把这块糖含一会儿，苦味过去才有橘香。"],
	["第一炉烤深了一点。要不要尝尝脆边？","刚送完学舍那一篮。还留着一只热的。","这摊子离船近。灯一晃，我就知道该添面包了。"],
	["船灯没坏，是灯罩里住进一只小飞蛾。","闸边那道白线看见没？早上水还在那儿。","船头那盏灯给你留着。今晚一起看岸上亮起来。"],
	["那只白鹭肯踩地了。今天少走两步就好。","鸡舍里有一只很会装睡。你一扭头它就睁眼。","我在多备一套药箱，哪天也能放心歇一晚。"],
	["数到第七只白鹭时，它又把头藏起来了。","这窝雏鸟刚学会跳。路过时替我绕一小步吧。","它们认得你家的屋顶。再等等，最后一只快到了。"],
	["这层釉得薄一点，灯点起来才透得出蓝。","你听，细泥在水里沉下去，最后才安静。","这只杯子有点歪，握在手里倒正合适。"],
	["今天这份记录，谁都能来看，也能挑错。","水尺旁有两笔不同的数。我想让两个人都签名。","这页先留白。明早得把渡口的意见也记上。"],
	["你看鱼尾朝哪边？今天的风有点调皮。","站远一点，试试你还能不能认出我的旗子。","我把纸灯折成了鱼。这样隔着雾也能认得。"],
	["晨钟晚了半拍。我想给刚睡着的人多留一会儿。","风从竹缝穿过去，正好补上那一个音。","听见回声了吗？那是对岸和我们一起敲的。"],
	["水尺要读两次。第二次我会站去另一边。","水往哪儿走，得蹲下来跟着田埂看一遍。","我在图上多添了一条小路。是大家踩出来的。"]
]

func line(i,g=null):
	if i<0 or i>=all.size():return ""
	if i==housed:return "门边的风铃真好听。进来一起喝杯茶吧。"
	if g:
		var previous=preload("res://lunch.gd").previous(g,i)
		if previous!="":return previous
	var n=all[i]
	if n.p.zone!=_row(i,n.slot)[1]:return "正往下一站走呢。遇见你，刚好歇一小会儿。"
	if rain and i==6 and n.slot==1:return "雨一停，这片水洼就成了白鹭的小饭桌。"
	if rain and i==11 and n.slot==1:return "昨夜的雨把旧水沟描出来了。你看那道亮线。"
	if g and g.story.m>=3 and i in preload("res://plot_orders.gd").PEOPLE:
		var words=preload("res://plot_orders.gd").memory(g,i)
		if words!="":return words
	return LINES[i][n.slot]
