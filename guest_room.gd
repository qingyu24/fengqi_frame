extends Node3D
const Visit=preload("res://cup_visit.gd")
## A visitor is never a solid obstacle for the player. The route belongs
## to this actor alone, so giving way cannot break the host's current path.
const Resident=preload("res://residents_actor.gd")
const PEOPLE=preload("res://town.gd").PEOPLE
const STEP=.125
const LIMITS=Rect2i(-40,-26,81,53)
const ROUNDS=[
	["table","photo","bench","mini","tv"],
	["bench","chest","table","closet","tv"],
	["plant","stove","photo","bench","mini"],
	["stove","bench","mini","plant","table"],
	["mini","plant","tv","photo","bench"],
	["plant","bed","table","stove","mini"],
	["mini","plant","photo","table","bench"],
	["table","plant","mini","chest","photo"],
	["photo","table","closet","bench","plant"],
	["tv","mini","chest","photo","table"],
	["chest","bench","table","plant","tv"],
	["table","photo","mini","tv","bench"]]
const ACTION={"bench":"摸摸靠垫","photo":"端详合影","tv":"看电视","mini":"看小鱼","plant":"欣赏陈列","closet":"看衣柜","table":"端详茶杯","chest":"看收纳箱","stove":"闻闻锅香","bed":"看绣花被","host":"向你招手","door":"刚到门口"}
const PUP_LINES=[
	"小麦，你也认得邮袋上那枚贝壳？","慢点闻，我袖口还沾着刨花呢。","别舔，手上是橘子皮的味儿。",
	"我就知道，你闻得出今天烤的是哪一炉。","认出我啦？上回那口面包，还是我掰的。","把爪子给我瞧瞧。嗯，刺已经掉了。",
	"你也听见窗外的小鹭了？咱们轻点。","这小爪印，印在杯底正合适。","别碰我的袖子，墨水还没干。",
	"我蹲低一点，你也能看见我了吧？","你摇尾巴的拍子，正好能伴一首曲子。","地图上还少一条路。你每天散步走哪儿？"]
var met_pup=false
var room
var actor
var index=-1
var guest_name=""
var heading=PI
var rest=0.
var goal=""
var phase="door"
var route=[]
var order=[]
var slot=0
var elapsed=0.
var last_host=Vector2.ZERO
var face_host=0.
var distance_walked=0.
var nav=AStarGrid2D.new()
var recheck=0.
var badge=Rect2()
var framing=false
var shot_from=Vector3.ZERO
var shot_basis=Basis.IDENTITY
var shot_turn=Basis.IDENTITY
var shot_focus=Vector3.ZERO
var shot_offset=Vector3.ZERO
var shot_actor=0.
var shot_host=0.
var shot_size=0.
var shot_goal=0.
var host_turn=0.
var chat_time=0.
var goodbye=0.

func meet(owner,id,entering):
	room=owner
	index=id
	guest_name=PEOPLE[index][0]
	actor=Resident.new()
	actor.name="VisitingNeighbour"
	add_child(actor)
	actor.build(id,room.compact)
	actor.scale*=.929
	actor.rotation.y=heading
	room.ball(self,0,.001,0,.819,.015,.537,"573c2b")
	order=ROUNDS[index].duplicate()
	if not Visit.old(room.game,index).is_empty() and Visit.on_table(room.game,index):
		order.erase("table")
		order.push_front("table")
	order.insert(1,"host")
	order.insert(5,"host")
	if room.pup_corner:order.push_front("pup")
	preload("res://ribbon_flower.gd").dress(room.game,{"id":id,"actor":actor})
	nav.region=LIMITS
	nav.cell_size=Vector2.ONE*STEP
	nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	nav.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	nav.update()
	if entering and room._xz().distance_to(room.entrance)<.02:
		# The player is already inside, holding one side of the doorway open.
		for p in [Vector2(.75,1.875),Vector2(.625,2.125),Vector2(.625,2.5)]:
			if room._free(p) and not room.grid.get_id_path(room._nearest_cell(room.entrance),room._nearest_cell(p)).is_empty():
				room.hero.position=room._vec(p)
				room.dst=room.hero.position
				room.body.rotation.y=-.64
				break
	last_host=room._xz()
	var side=-.5 if last_host.x>=0 else .5
	position=Vector3(side,.084,3.971)
	route=[Vector2(side,3.62),Vector2(side,3.125)]
	phase="door"
	goal="door"

func flat():
	return Vector2(position.x,position.z)

var noticed=false

func see_cup():
	if phase=="exit":return
	if phase=="look" and goal=="table":
		rest=5.8
		face_host=0.
		return
	var idx=order.find("table")
	if idx<0:
		idx=order.size()
		order.append("table")
	slot=idx
	if phase!="door":
		face_host=0.
		_choose()

func spot():
	if phase=="look" and goal=="table":return goal
	if room.pup_corner and phase=="look" and goal=="pup":return "pup"
	return _nearest(flat(),goal)

func _nearest(here,preferred):
	if absf(here.x)<.98 and here.y>=2.31:return "door"
	var best=INF
	var key="door"
	for k in room.home_decor.boxes:
		var r=room.home_decor.boxes[k]
		var d=here.distance_squared_to(here.clamp(r.position,r.end))
		if d<best-.0001 or (absf(best-d)<.0001 and k==preferred):
			best=d
			key=k
	return key

func _block(r,solid=true):
	var top=Vector2i((r.position/STEP).ceil())
	var bottom=Vector2i((r.end/STEP).ceil())
	var section=Rect2i(top,bottom-top).intersection(LIMITS)
	if not section.has_area():return
	if solid:nav.fill_solid_region(section,true)
	else:nav.fill_weight_scale_region(section,2.85)

func _map(clearance,host_radius):
	nav.fill_solid_region(LIMITS,false)
	nav.fill_weight_scale_region(LIMITS,1.)
	for r in room.home_decor.boxes.values():
		_block(r.grow(.64),false)
		_block(r.grow(clearance))
	if room.pup_corner:
		var bed=room.pup_corner.point.rect
		_block(bed.grow(.33 if clearance<=.31 else .53))
		# Prefer to pass behind the mat, leaving the sight line clear.
		var front=Rect2(bed.position+Vector2(-.32,.35),Vector2(1.82,2.3))
		_block(front,false)
	var here=flat()
	var hero=room._xz()
	var radius=minf(host_radius,here.distance_to(hero)-.106)
	if radius>.18:
		var q=Vector2i((hero/STEP).round())
		for z in range(-9,10):
			for x in range(-9,10):
				var id=q+Vector2i(x,z)
				if LIMITS.has_point(id) and (Vector2(id)*STEP).distance_squared_to(hero)<radius*radius:
					nav.set_point_solid(id)
	var start=Vector2i((here/STEP).round())
	if LIMITS.has_point(start):nav.set_point_solid(start,false)
	return start

func _candidates(k):
	var result=[]
	var hero=room._xz()
	if k=="pup":
		var dog=room.pup_corner.point.pos
		for side in [-1,1]:
			for offset in [-.44,.09,-.88,.51]:
				result.append(dog+Vector2(side*1.33,offset))
		return result
	if k=="host":
		# Prefer to stand shoulder-to-shoulder rather than in front of the host.
		var side=1. if flat().x>=hero.x else -1.
		for dir in [Vector2(side,0),Vector2(side,-.59),Vector2(-side,0),Vector2(-side,-.59),Vector2(.14,-1.),Vector2(side,.69),Vector2(-side,.69),Vector2(.11,1.)]:
			result.append(hero+dir.normalized()*1.39)
		return result
	var r=room.home_decor.boxes[k]
	var centre=r.get_center()
	if k in room.home_decor.stops:result.append(room.home_decor.stops[k])
	var facing=room.home_decor.pose(room.home_decor.initial,k)[2]
	for turn in [0,1,3,2]:
		var d=room.home_decor.DIR[(facing+turn)%4]
		var half=absf(d.dot(r.size))*.5
		var width=absf(d.orthogonal().dot(r.size))*.465
		for frac in [1.,-1.,0.]:
			result.append(centre+d*(half+.69)+d.orthogonal()*width*frac)
			if frac!=0.:
				result.append(centre+d*(half+.515)+d.orthogonal()*(width+.355)*frac)
	return result

func _avoid_door(point):
	return absf(point.x)<1.04 and point.y>1.975

func _view_score(k,p):
	# Prefer an angled view of the object, leaving its front and the
	# visitor's face visible from the dollhouse camera.
	var to_camera=-room.cam.project_ray_normal(Vector2.ZERO)
	var viewer=Vector3(p.x,actor.scale.y*1.38,p.y)
	var score=.04*p.distance_to(flat())
	var at=room.label_at(Vector3(p.x,.83,p.y))
	if at.distance_to(Vector2(144,592))<161.:score+=22.
	if Rect2(1005,468,246,255).has_point(at):score+=21.
	for point in room.points:
		if point.bounds.intersects_ray(viewer,to_camera)!=null:
			score+=6.
			break
	if room.pup_corner:
		var diff=p-room.pup_corner.point.pos
		if diff.y>-.37 and diff.y<2.14 and absf(diff.x-.105*diff.y)<.98:score+=32.
		if k=="pup":return score+absf(diff.y+.38)
	if k=="host":
		var host=room._xz()
		score+=absf(p.y-host.y)
		if absf(p.x-host.x)<1.:score+=1.35
		return score
	var box=room.home_decor.boxes[k]
	var facing=room.home_decor.pose(room.home_decor.initial,k)[2]
	var d=room.home_decor.DIR[facing]
	var offset=p-box.get_center()
	var alignment=offset.normalized().dot(d)
	if _nearest(p,k)!=k:score+=8.
	if alignment<0. and k not in ["plant","bed"]:score+=4.
	elif alignment<.28 and k not in ["plant","bed"]:score+=1.6
	if alignment>.92:score+=.72
	if p.y>3.:score+=.67
	var object_gap=p.distance_to(p.clamp(box.position,box.end))
	score+=absf(object_gap-.736)*1.91
	if object_gap<.564:score+=.62
	for other in room.home_decor.boxes.values():
		if p.distance_to(p.clamp(other.position,other.end))<.535:score+=1.75
	if p.distance_to(room._xz())<1.24:score+=.79
	return score

func _route_to(k,start):
	if k not in ["host","pup"] and not room.home_decor.boxes.has(k):return false
	if not LIMITS.has_point(start):return false
	var candidates=[]
	for candidate in _candidates(k):
		var end=Vector2i((candidate/STEP).round())
		if not LIMITS.has_point(end) or nav.is_point_solid(end):continue
		var p=nav.get_point_position(end)
		if _avoid_door(p) or p.distance_squared_to(room._xz())<1.1:continue
		if k!="host" and p.distance_squared_to(flat())<.31:continue
		var score=_view_score(k,p)
		candidates.append([score,end])
	candidates.sort_custom(func(a,b):return a[0]<b[0])
	for candidate in candidates:
		var found=nav.get_point_path(start,candidate[1])
		if found.is_empty():continue
		goal=k
		route=Array(found)
		if route[0].distance_squared_to(flat())<.0025:route.pop_front()
		phase="walk"
		return true
	return false

func _choose():
	route.clear()
	rest=0.
	for clearance in [.414,.298]:
		var start=_map(clearance,1.021 if clearance>.35 else .843)
		for n in order.size():
			var next=(slot+n)%order.size()
			if _route_to(order[next],start):
				slot=(next+1)%order.size()
				return
	# In a very narrow layout let the host leave the passage before retrying.
	phase="wait"
	goal="host"
	rest=1.26

func adapt():
	# Rebuild against the committed floorplan after an edit. Preserve our
	# old position if reachable, even if the original destination moved.
	var here=flat()
	var start=room._nearest_cell(room.entrance)
	var finish=room._nearest_cell(here)
	if (room.pup_corner and room.pup_corner.point.rect.grow(.43).has_point(here)) or not room._free(here) or room.grid.get_id_path(start,finish).is_empty() or here.distance_to(room._xz())<.92:
		var replacement=room.entrance
		var closest=INF
		for p in room.home_decor.stops.values()+_candidates("host"):
			if not room._free(p) or _avoid_door(p) or p.distance_to(room._xz())<1.02:continue
			if room.pup_corner and room.pup_corner.point.rect.grow(.48).has_point(p):continue
			if p.distance_to(here)>=closest:continue
			if room.grid.get_id_path(start,room._nearest_cell(p)).is_empty():continue
			closest=p.distance_to(here)
			replacement=p
		position=room._vec(replacement)
	last_host=room._xz()
	face_host=0.
	_choose()
	show()

func _give_way(velocity):
	# Try the shorter lateral step first. Never change the floor's collision
	# grid or stop the player's movement, including during a furniture route.
	var here=flat()
	var hero=room._xz()
	var d=here-hero
	var normal=d.normalized() if d.length_squared()>.0001 else Vector2.RIGHT
	var along=velocity.normalized()
	var tangent=along.orthogonal() if along.length_squared()>.01 else normal.orthogonal()
	if tangent.dot(normal)<0:tangent=-tangent
	var start=_map(.32,.965)
	if not LIMITS.has_point(start):return
	var best=-INF
	var path=PackedVector2Array()
	for dir in [tangent,-tangent,normal,(tangent+normal).normalized(),(-tangent+normal).normalized(),-along,Vector2.UP,Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN]:
		for amount in [.75,1.25,1.625]:
			var id=Vector2i(((here+dir*amount)/STEP).round())
			if not LIMITS.has_point(id) or nav.is_point_solid(id):continue
			var pos=nav.get_point_position(id)
			if _avoid_door(pos) or pos.distance_to(hero)<.94:continue
			if room.pup_corner:
				var offset=pos-room.pup_corner.point.pos
				if absf(offset.x)<.94 and offset.y>0 and offset.y<1.88:continue
			var gap=pos.distance_to(hero+velocity.limit_length(3.)*.36)
			var score=minf(gap,1.58)*2.-amount*.51
			if score<best:continue
			var trial=nav.get_point_path(start,id)
			if trial.is_empty() or trial.size()>19:continue
			if trial.size()>1 and trial[1].distance_to(hero)<d.length()-.059:continue
			best=score
			path=trial
	if not path.is_empty():
		route=Array(path)
		goal="host"
		phase="aside"
		rest=0.
	recheck=.36

func greet():
	face_host=1.35
	heading=atan2(room.hero.position.x-position.x,room.hero.position.z-position.z)
	actor.rotation.y=heading
	actor.pose(.08,0.,heading,Vector3(sin(heading),0,cos(heading)),false)

func _arrive():
	if phase=="exit":return
	if phase=="door":
		_choose()
		return
	if phase=="aside":rest=.67
	else:rest=2.84 if goal=="host" else 3.72+fmod(index*.486+slot*.753,1.98)
	phase="look"
	if goal=="pup":
		var toward=room.pup_corner.point.pos-flat()
		heading=atan2(toward.x,toward.y)
		room.pup_corner.dog.cheer=1.65
		if not met_pup:
			met_pup=true
			if room.msg_timer<=0.:room._say(guest_name+"　"+PUP_LINES[index])
	elif goal!="host":
		if goal!="table":goal=_nearest(flat(),goal)
		if not room.home_decor.boxes.has(goal):return
		if goal=="table" and not noticed and Visit.on_table(room.game,index) and not Visit.old(room.game,index).is_empty():
			noticed=true
			rest=6.4
			if room.msg_timer<=0.:room._say(guest_name+"　咱们那只杯子还在这儿呢。")
		var delta=room.home_decor.boxes[goal].get_center()-flat()
		heading=atan2(delta.x,delta.y)

func _advance_path(dt):
	var here=flat()
	var walking=phase in ["door","walk","aside","exit"]
	if not walking:
		rest-=dt
		if rest<=0.:_choose()
		return
	if route.is_empty():
		_arrive()
		return
	var pace=2.91 if phase=="aside" else (2.26 if phase=="exit" else (1.874 if index==9 else 1.51))
	var budget=pace*dt
	while budget>.00001 and not route.is_empty():
		var to=route.front()
		var step=here.move_toward(to,budget)
		budget-=here.distance_to(step)
		here=step
		if here.distance_squared_to(to)<.000001:route.pop_front()
	var motion=here-flat()
	if motion.length_squared()>.00001:heading=atan2(motion.x,motion.y)
	distance_walked+=motion.length()
	position=Vector3(here.x,.048+smoothstep(3.33,3.74,here.y)*.068,here.y)
	if route.is_empty():_arrive()

func advance(delta):
	if not visible or not actor:return
	var dt=clampf(delta,.0001,.075)
	elapsed+=dt
	face_host-=dt
	recheck-=dt
	var hero=room._xz()
	var velocity=((hero-last_host)/dt).limit_length(3.58)
	last_host=hero
	var old=flat()
	var distance=hero.distance_to(old)
	var heading_here=(old-hero).dot(velocity)>.24 and old.distance_to(hero+velocity*.32)<1.04
	if phase!="door" and recheck<=0.:
		if distance<.95 or (distance<1.79 and heading_here):_give_way(velocity)
		elif not route.is_empty() and route[mini(route.size()-1,4)].distance_to(hero)<.79:
			_choose()
			recheck=.32
	if face_host<=0. or phase in ["door","aside"]:_advance_path(dt)
	var speed=flat().distance_to(old)/dt
	var to_host=hero-flat()
	if goal=="pup" and phase=="look" and face_host<=0. and rest>.97:
		var look=room.pup_corner.dog.global_position-actor.global_position
		look.y=-.64
		actor.talk_pose(dt,heading,look,"happy",.41,.46+.33*sin(elapsed*4.))
		return
	if goal=="table" and phase=="look" and face_host<=0. and rest>.97 and is_instance_valid(room.tea_cup):
		var look=room.tea_cup.global_position-actor.global_position
		heading=lerp_angle(heading,atan2(look.x,look.z),1.-exp(-dt*6.))
		look.y=-.48
		actor.talk_pose(dt,heading,look,"happy",.16,.28+.26*sin(elapsed*2.8))
		return
	var greeting=face_host>0. or (phase in ["look","wait"] and (goal=="host" or rest<.99))
	if greeting:
		heading=atan2(to_host.x,to_host.y)
		if distance<.82 or distance>2.8:to_host=to_host.normalized()*1.2
	else:to_host=to_host.normalized()*4.
	actor.pose(dt,speed,heading,Vector3(to_host.x,0,to_host.y),phase=="look" and goal=="table")
	if phase=="look" and goal!="host" and not greeting:
		var pitch=.24 if goal in ["mini","table","chest","bench","bed"] else -.028
		var q=actor.rig.get_bone_pose_rotation(actor.head)
		var angle=sin(elapsed*2.35)*.115
		actor.rig.set_bone_pose_rotation(actor.head,q*Quaternion.from_euler(Vector3(pitch,angle,angle*.34)))

func status():
	if phase=="door":return "进门了"
	if phase=="aside":return "给你让路"
	if face_host>0.:return "向你招手"
	if goal=="pup":return "去看小麦" if phase=="walk" else "和小麦打招呼"
	if goal=="table" and is_instance_valid(room.tea_cup):return "去看杯子" if phase=="walk" else "端详陶杯"
	if goal=="table" and phase=="look":return "看看茶几"
	if phase=="walk":return "来找你" if goal=="host" else "四处看看"
	if goal=="mini" and not room.home_decor.aquarium:return "看看矮柜"
	return ACTION.get(goal,"在客厅")

func hit_distance(origin,direction):
	var footprint=AABB(position-Vector3(.415,0,.366),Vector3(.83,actor.scale.y*2.16,.732))
	var point=footprint.intersects_ray(origin,direction)
	return INF if point==null else origin.distance_squared_to(point)

func head_point():
	return room.label_at(position+Vector3.UP*actor.scale.y*1.51)

func obscures(a,b):
	var head=head_point()
	var body=room.label_at(position+Vector3.UP*.71)
	return Geometry2D.get_closest_point_to_segment(head,a,b).distance_to(head)<54. or Geometry2D.get_closest_point_to_segment(body,a,b).distance_to(body)<39.

func passes_stick():
	var p=room.label_at(position+Vector3.UP*.83)
	return p.distance_squared_to(room.stick.center)<22201.

func paint_button(c):
	var rect=Rect2(1039,519,206,86)
	room.zones["guest"]=rect
	var hover=room.hover is String and room.hover=="guest"
	room._card(c,1039,523,206,86,"102a2a77",23)
	room._card(c,1039,519,206,86,"ffcf6e" if hover else "ffe4a1",23,Color("fffae7"),2)
	# White porcelain, a foot and a curl of steam.
	c.draw_circle(Vector2(1073,562),24,Color("205953"),true,-1.,true)
	c.draw_arc(Vector2(1082,564),5.,-PI*.6,PI*.6,15,Color("fff0ce"),3.,true)
	room._card(c,1061,559,21,13,"fff4da",6)
	room._card(c,1060,558,23,4,"e9a052",2)
	room._card(c,1059,573,25,3,"fff2d5",2)
	for j in 2:
		var pts=PackedVector2Array()
		for i in 10:pts.append(Vector2(1069+j*7+sin(i*.62+elapsed*4.)*1.26,555-i*.95))
		c.draw_polyline(pts,Color("f8f2d0dd"),1.9,true)
	room._text(c,1101,546,133,"和"+guest_name+"聊聊",22,"1f4339",true)
	room._text(c,1103,580,130,status(),17,"79522c")

func paint_label(c):
	var anchor=room.label_at(position+Vector3.UP*actor.scale.y*2.25)
	var owner=room.label_at(room.hero.position+Vector3.UP*1.3)
	var w=guest_name.length()*18.+54.
	var found=false
	var pick=Vector2.ZERO
	for extra in [Vector2(0,-29),Vector2(71,-13),Vector2(-71,-13),Vector2(0,-84),Vector2(127,32),Vector2(-127,32),Vector2(151,-57),Vector2(-151,-57)]:
		var centre=(anchor+extra).clamp(Vector2(73,122),Vector2(1206,644))
		var r=Rect2(centre-Vector2(w*.5+4.,26),Vector2(w+8,52))
		if r.grow(21.).has_point(owner) or r.intersects(Rect2(8,493,282,248)):continue
		var ok=true
		for zone in room.zones.values():
			if r.intersects(zone):
				ok=false
				break
		if ok:
			pick=centre
			badge=r
			found=true
			break
	if not found:
		badge=Rect2()
		return
	room.zones["visitor"]=badge
	var end=anchor+Vector2(0,3.)
	c.draw_line(pick,end,Color("f6d48d"),2.2,true)
	c.draw_circle(end,3.5,Color("f8d677"),true,-1.,true)
	var x=pick.x-w*.5
	var y=pick.y
	room._card(c,x,y-20,w,39,"764529" if room.hover is String and room.hover=="visitor" else "15534b",17,Color("ffda8b"),2)
	for i in 3:c.draw_circle(Vector2(x+14+i*6,y),1.94,Color("ffd977"),true,-1.,true)
	room._text(c,x+31,y,w-36,guest_name,18,"fff4d7",true)

# Camera translations are reversible and owned only for the duration of the
# conversation. No tween survives an Escape, an edit, or a guest change.
func begin_chat():
	if framing:return
	framing=true
	chat_time=0.
	var camera=room.cam
	shot_from=camera.position
	shot_size=camera.size
	host_turn=room.body.rotation.y
	var host=room.hero.position
	var visitor_eyes=position+Vector3.UP*(actor.scale.y*1.412)
	var host_eyes=host+Vector3.UP*1.421
	shot_basis=camera.basis
	# An axial view can hide the guest behind the farmer's brim. Orbit
	# toward the nearest side just enough to separate their silhouettes.
	var yaw=atan2(shot_basis.z.x,shot_basis.z.z)
	var diff=visitor_eyes-host_eyes
	var turn=wrapf(atan2(-diff.z,diff.x)-yaw,-PI*.5,PI*.5)
	turn=clampf(turn*.83,-1.09,1.09)
	shot_turn=Basis(Vector3.UP,turn)*shot_basis
	shot_actor=lerp_angle(heading,yaw+turn,.161)
	shot_host=lerp_angle(heading+PI,yaw+turn,.161)
	var v_gap=absf(shot_turn.y.dot(diff))
	var h_gap=absf(shot_turn.x.dot(diff))
	shot_goal=clampf(maxf((v_gap+2.39)*1.86,(h_gap+2.6)*.78),5.76,shot_size)
	shot_focus=visitor_eyes.lerp(host_eyes,.5)
	shot_offset=shot_basis.inverse()*(shot_focus-shot_from)

func chat(dt):
	if not framing:return
	chat_time+=minf(dt,.085)
	var w=smoothstep(0.,.369,chat_time)
	var axes=shot_basis.slerp(shot_turn,w)
	var local=shot_offset.lerp(Vector3(0,shot_goal*.187,shot_offset.z),w)
	room.cam.transform=Transform3D(axes,shot_focus-axes*local)
	room.cam.size=lerpf(shot_size,shot_goal,w)
	if room.seated==-1:
		room.body.rotation.y=lerp_angle(host_turn,shot_host,w)
		room.motion(dt,room.anim_time+chat_time,false)
	var look=Vector3(sin(shot_actor),0,cos(shot_actor))
	actor.pose(dt,0.,shot_actor,look*lerpf(1.,3.25,smoothstep(.56,1.35,chat_time)),false)
	var q=actor.rig.get_bone_pose_rotation(actor.head)
	actor.rig.set_bone_pose_rotation(actor.head,q*Quaternion(Vector3.RIGHT,.119+.069*sin(chat_time*3.42)))

func stop_chat():
	if not framing:return
	room.cam.transform=Transform3D(shot_basis,shot_from)
	room.cam.size=shot_size
	room.body.rotation.y=host_turn
	framing=false

func go_home():
	stop_chat()
	greet()
	goodbye=.85
	phase="exit"
	route.clear()
	var side=.50 if room._xz().x<0. else -.50
	if position.z<3.25:
		for attempt in 3:
			var start=_map([.414,.306,.294][attempt],[.98,.696,0.][attempt])
			var end=Vector2i(int(side/STEP),26)
			if not LIMITS.has_point(start) or nav.is_point_solid(end):continue
			route=Array(nav.get_point_path(start,end))
			if not route.is_empty():break
		if route.is_empty():
			var origin=room._nearest_cell(flat())
			route=Array(room.grid.get_point_path(origin,room._nearest_cell(room.entrance)))
	route.append(Vector2(side,3.61))
	route.append(Vector2(side*.83,4.155))

func depart_step(delta):
	var dt=minf(delta,.083)
	if goodbye>0.:
		goodbye-=dt
		actor.pose(dt,0.,heading,Vector3(sin(heading),0,cos(heading)),false)
		return false
	_advance_path(dt)
	actor.pose(dt,2.26,heading,Vector3(0,0,4.),false)
	return route.is_empty()
