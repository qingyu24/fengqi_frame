extends RefCounted

# The fishing area lives on the same X/Z shoreline as navigation. A map tap
# stays at its world position. Only a distant or obstructed cast is moved.
const LEVEL=-.28
const STRIDE=.215
const MARGIN=.075
var coast
var origin=Vector2.ZERO
var seed=Vector2.ZERO
var side=Vector2.RIGHT
var back=Vector2.DOWN
var patch=Rect2()
var ready=false
var aim=Vector2.ZERO
var adjusted=false
var score=0.
var rays={}

func world(uv:Vector2)->Vector3:
	var p=seed+side*(patch.position.x+patch.size.x*uv.x)+back*(patch.position.y+patch.size.y*uv.y)
	return Vector3(p.x,LEVEL,p.y)

func uv_of(p:Vector2):
	var d=p-seed
	return (Vector2(d.dot(side),d.dot(back))-patch.position)/patch.size

func inside(p):
	return p.distance_squared_to(origin)<45.575 and p.distance_squared_to(origin)>1.15 and coast.wet(p)

func valid(q):
	var p=seed+side*q.x+back*q.y
	if not inside(p):return false
	# Test intermediate points of the line, not just where the float ends.
	var delta=p-origin
	var ray=roundi(delta.angle()*36.)
	var reach=rays.get(ray,0.)
	if reach<0.:return false
	if reach==0.:
		var direct=Vector2.from_angle(ray/36.)
		var entered=false
		reach=-1.
		for i in range(1,31):
			var sample_pos=origin+direct*i*.225
			if coast.wet(sample_pos):
				entered=true
				reach=i*.225+.135
			elif entered or i>12 or coast.wall(sample_pos):break
		rays[ray]=reach
	return delta.length()<=reach

func grow_area():
	var a=Vector2.ZERO
	var b=Vector2.ZERO
	var stopped=[false,false,false,false]
	for ring in 28:
		var added=false
		for k in [1,2,0,3]:
			if stopped[k]:continue
			var axis=k%2
			var ortho=1-axis
			if (b-a)[axis]+STRIDE>(5.54 if axis==0 else 3.49):
				stopped[k]=true
				continue
			var step_point=a
			step_point[axis]=a[axis]-STRIDE if k<2 else b[axis]+STRIDE
			var count=roundi((b-a)[ortho]/STRIDE)
			for j in count+1:
				step_point[ortho]=a[ortho]+j*STRIDE
				if not valid(step_point):
					stopped[k]=true
					break
			if stopped[k]:continue
			if k<2:a[axis]-=STRIDE
			else:b[axis]+=STRIDE
			added=true
		if not added:break
	var trim=Vector2(MARGIN,MARGIN)
	if minf(b.x-a.x,b.y-a.y)<.62:trim*=.28
	return Rect2(a+trim,b-a-2*trim)

func setup(water,bank):
	coast=water
	origin=bank.origin
	seed=bank.landing
	var direction=origin.direction_to(seed)
	if direction==Vector2.ZERO:direction=Vector2.RIGHT
	var target=seed
	var best={}
	for pass_id in 2:
		if pass_id==1 and score>3.2:break
		if pass_id==1:
			var candidate=target
			var depth=-1.
			for j in 20:
				var d=direction.rotated(float((j+1)/2)*.268*(-1 if j%2 else 1))
				for r in [2.65,3.6,4.8,5.9,1.72]:
					var u=origin+d*r
					if u.distance_to(target)>4.7 or not inside(u) or not coast.lane(origin,u):continue
					var rank=0.
					for h in 8:
						if not inside(u+Vector2.from_angle(h*TAU/8)*.83):continue
						rank+=1.
					rank-=u.distance_to(target)*.71
					if rank>depth:
						depth=rank
						candidate=u
			seed=candidate
			direction=origin.direction_to(seed)
		if not inside(seed) or not coast.lane(origin,seed):continue
		for turn in [.29,.68,.02,-.27,1.04]:
			side=direction.rotated(turn)
			back=Vector2(-side.y,side.x)
			var r=grow_area()
			if minf(r.size.x,r.size.y)<.32:continue
			var mid=seed+side*r.get_center().x+back*r.get_center().y
			var front=origin.direction_to(mid)
			var quality=r.get_area()*(.88+.12*front.dot(side))-.73*absf(turn-.29)
			quality-=maxf(0.,1.8-minf(r.size.x,r.size.y))*1.4
			quality-=absf(front.dot(back)+.22)*2.1
			if pass_id==1:quality-=1.12
			if best.is_empty() or quality>score:
				score=quality
				best={"r":r,"axis":side,"seed":seed}
			if score>12.9 or (score>5.2 and turn==.02):break
	if best.is_empty():
		# A very oblique line may only graze a headland. Look along the
		# adjacent rays from this exact stand before giving up on it.
		direction=origin.direction_to(target)
		for j in 63:
			if not best.is_empty():break
			var d=direction.rotated(float((j+1)/2)*.058*(-1 if j%2 else 1))
			for radius in [4.5,3.45,5.7,2.33,1.54,6.25]:
				var pos=origin+d*radius
				if not inside(pos) or not coast.lane(origin,pos):continue
				if coast.local_name(pos)[0]!=bank.spot:continue
				seed=pos
				side=d.rotated(.29)
				back=Vector2(-side.y,side.x)
				var r=grow_area()
				if minf(r.size.x,r.size.y)<.38:continue
				best={"r":r,"axis":side,"seed":seed}
				break
	if best.is_empty():return false
	patch=best.r
	side=best.axis
	back=Vector2(-side.y,side.x)
	seed=best.seed
	aim=uv_of(target).clamp(Vector2.ZERO,Vector2.ONE)
	var projected=world(aim)
	adjusted=Vector2(projected.x,projected.z).distance_to(target)>.21
	ready=true
	return true
