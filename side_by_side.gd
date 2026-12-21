extends RefCounted

# Work in the same X/Z metres as the walking grid. A shoulder is chosen at
# intervals; foot placement and the turn of the head still update each frame.
const SPACE=.89
const REAR=1.29
var last=Vector2.INF
var forward=Vector2.ZERO
var idle=0.
var side=0.
var offset=Vector2.ZERO
var sample=0.
var column=false
var path=PackedVector2Array()
var retry=0.
var glance=0.

func reset():
	last=Vector2.INF
	forward=Vector2.ZERO
	idle=0.
	side=0.
	offset=Vector2.ZERO
	sample=0.
	column=false
	path.clear()
	retry=0.
	glance=0.

# In a view along the road, walk level. On a road running across the screen
# drift half a step back, so both heads remain in view instead of overlapping.
func _shoulder(b,at,hero):
	var yaw=.217 if b.game.overview else b.game.angle
	var right=Vector2(cos(yaw),-sin(yaw))
	var across=absf(forward.dot(right))
	var behind=forward*(.18+.89*across*across)
	var wing=forward.orthogonal()*(1.43-.38*across)
	var ahead=hero+forward*.73
	# Fold before the rail or the stairs, not when a foot reaches the edge.
	var rail=Rect2(5.66,-2.25,6.04,2.)
	var stairs=Rect2(-1.21,-7.3,2.42,3.1)
	column=rail.has_point(hero) or rail.has_point(ahead) or stairs.has_point(hero) or stairs.has_point(ahead)
	if column:return
	var best=-INF
	var choice=0.
	# A partial shoulder along the verge is preferable to sprinting around
	# to the other side every time the road bends slightly.
	for k in 4:
		if k==2 and best>1.42:break
		var s=1. if k%2 else -1.
		var slot=wing*s-behind
		if absf(slot.dot(right))<1.05:
			if across>.85:slot-=forward*.34
			else:slot=wing*s
		if k>=2:slot=forward.orthogonal()*.57*s-forward*1.31
		# Keep an idle companion inside the conversation radius.
		slot=slot.limit_length(1.46)
		var spot=hero+slot
		if not b.can_walk(spot) or not b.can_walk(spot+forward*.5):continue
		if not b.straight(hero,spot):continue
		var score=2.4*minf(1.14,absf(slot.dot(right)))-.28*spot.distance_to(at)
		if k>=2:score-=.38
		if side==s:score+=.39
		# Avoid choosing a spot directly underneath a foreground crown.
		for group in [b.game.tree_centres,b.COUNTRY._trees,b.village_canopies]:
			for tree in group:
				var d=Vector2(tree.x,tree.y)-spot
				if d.length_squared()>24.:continue
				var front=right.cross(d)
				if front>.14 and front<3.2*tree.z and absf(d.dot(right))<1.34*tree.z:
					score-=1.33
					break
		for n in b.residents.all:
			if n.id==b.outing.partner or n.id==b.residents.housed:continue
			if n.at.distance_squared_to(spot)<.95:score-=1.48
		if score>best:
			best=score
			choice=s
			offset=slot
	column=choice==0.
	if not column:side=choice

func _aim(b,at,hero,dt):
	var delta=hero-last if last.is_finite() else Vector2.ZERO
	last=hero
	idle+=dt
	if delta.length_squared()>.000001:
		var ray=delta.normalized()
		if forward.dot(ray)<.66 or idle>.31:
			forward=ray
			sample=0.
			side=0.
			path.clear()
		else:
			forward=forward.lerp(ray,1.-exp(-dt*15.)).normalized()
		idle=0.
	var arm=at-hero
	# A newly joined walker may be in front of the first joystick stroke.
	if forward==Vector2.ZERO and arm.length_squared()<.75:
		forward=arm.normalized() if arm.length_squared()>.001 else Vector2.RIGHT
	if forward==Vector2.ZERO:return hero+arm.limit_length(1.35)
	# A stopped companion should keep a good foothold rather than shuffle
	# back and forth between the last open grid cell and a blocked verge.
	if idle>.29 and arm.length_squared()>.73 and arm.length_squared()<2.34:return at
	sample-=dt
	if sample<=0. and (idle<.16 or side==0.):
		_shoulder(b,at,hero)
		sample=.14
	if not column and b.can_walk(hero+offset):return hero+offset
	# Keep to the player's line on the bridge. If they double back, make
	# room to pass first, otherwise both people would wait at the rail.
	var tail=hero-forward*REAR
	if b.can_walk(tail):return tail
	if arm.length_squared()<REAR*REAR and arm.length_squared()>.72 and b.straight(hero,at):return at
	return hero+arm.limit_length(REAR) if b.straight(hero,hero+arm.limit_length(REAR)) else hero

func _detour(b,at,target):
	path=b.grid.get_point_path(b.nearest_cell(at),b.nearest_cell(target))
	while path.size()>1 and path[0].distance_to(at)<.18:path.remove_at(0)
	for k in range(mini(8,path.size()-1),0,-1):
		if b.straight(at,path[k]):
			path=path.slice(k)
			break
	retry=.17

func _clear(b,p):
	var cell=Vector2i((p/b.STEP).round())
	return b.grid.is_in_boundsv(cell) and not b.grid.is_point_solid(cell) and b.can_walk(p)

func _pass(b,at,hero,goal,length):
	var arm=at-hero
	var radius=arm.length()
	var normal=arm/radius if radius>.001 else Vector2.RIGHT
	var tangent=normal.orthogonal()
	if tangent.dot(goal-hero)<0.:tangent=-tangent
	var out=maxf(0.,SPACE-radius)
	for s in [1.,-1.]:
		var q=at+(tangent*s*length+normal*out).limit_length(length)
		if _clear(b,q):return q
	return at

func _walk(b,at,hero,target,dt,seat):
	var gap=target.distance_to(at)
	retry-=dt
	if retry<=0.:path.clear()
	if dt<=0. or gap<(.024 if idle>.08 else .001):return at
	# A matching gait in formation, smoother braking on arrival. Only pay
	# for a grid search when a step actually runs up against an obstruction.
	var pace=clampf(gap*6.5,.44,7.1)
	if idle<.08 and not seat:pace=maxf(pace,4.95)
	var left=minf(gap,dt*pace)
	var p=at
	while left>.0001:
		var goal=target if path.is_empty() else path[0]
		var length=minf(.105,left)
		var q=p.move_toward(goal,length)
		if not _clear(b,q):
			if not path.is_empty():break
			_detour(b,p,target)
			if path.is_empty():break
			goal=path[0]
			q=p.move_toward(goal,length)
			if not _clear(b,q):break
		if q.distance_squared_to(hero)<SPACE*SPACE and q.distance_squared_to(hero)<p.distance_squared_to(hero):
			q=_pass(b,p,hero,target,length)
			path.clear()
		left-=length
		if not path.is_empty() and q.distance_squared_to(path[0])<.0001:path.remove_at(0)
		if q==p:break
		p=q
	return p

func step(b,n,dt,hero,home,seat,look=Vector2.INF):
	var before=n.at
	var target=_aim(b,before,hero,dt)
	if home:
		var arm=seat-hero
		if arm.length_squared()<SPACE*SPACE:
			# The player can stand on the edge of the blanket.
			var beside=hero+arm.normalized()*(SPACE+.05)
			if b.can_walk(beside):target=beside
		else:target=seat
	n.at=_walk(b,before,hero,target,dt,home)
	var motion=n.at-before
	var speed=motion.length()/maxf(dt,.0001)
	var toward=(look if look.is_finite() else hero)-n.at
	if motion.length_squared()>.00000001:
		n.heading=atan2(motion.x,motion.y)
		b.residents._rehome(b,n)
	elif idle>.1:
		n.heading=-.44 if home and not look.is_finite() else atan2(toward.x,toward.y)
	if not n.built:b.residents._build(b,n)
	n.actor.visible=true
	n.seen=true
	var actor=n.actor
	# The resident gait normally describes a 1.6 m/s walk. On the player's
	# 4.65 m/s run, lengthen the stride to match their 15 rad/s leg cycle.
	var cadence=minf(speed,1.62+.2*maxf(speed-1.62,0.))
	actor.pose(dt,cadence,n.heading,Vector3(toward.x,0.,toward.y),false)
	var turn=0.
	if look.is_finite():
		turn=clampf(angle_difference(actor.rotation.y,atan2(toward.x,toward.y)),-.86,.86)
	glance=lerpf(glance,turn,1.-exp(-dt*9.))
	if absf(glance)>.005:
		var bone=actor.head
		var basis=actor.rig.get_bone_pose_rotation(bone)
		actor.rig.set_bone_pose_rotation(bone,Quaternion(Vector3.UP,glance)*basis)
	b.residents.near.append(n)
