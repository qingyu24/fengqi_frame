extends RefCounted
const D=preload("res://yard_log.gd")
const Bird=preload("res://yard_bird.gd")
const HOME=[Vector2(-4.63,1.47),Vector2(4.94,1.27),Vector2(-4.52,3.46),Vector2(5.15,3.43)]
var actors=[null,null,null,null]
var tap={}
var previous=-1
var flock_day=-1
var last=Vector2.INF
var steps=[]
var hang=0.
var call_delay=-1.
var elapsed=0.
var calls=preload("res://yard_calls.gd").new()

func ready(g):
	flock_day=g.day
	D.settle(g)
	for i in 4:
		if g.story.life.birds[i].owned:_spawn(g,i)
func _spawn(g,i):
	var a=Bird.new()
	g.add_child(a)
	a.build(g,i,true)
	a.scale=Vector3.ONE*(.69 if i!=2 else .61)
	a.position=Vector3(HOME[i].x,.015,HOME[i].y)
	a.rotation.y=.65 if i%2==0 else -.65
	a.wear(D.Pin.worn(D.Pin.record(g,i)))
	actors[i]=a
	return a

func step(b,dt):
	var g=b.game
	var i_lead=D.leader(g)
	# Only reset the physical flock after the overnight save has succeeded.
	# Without this a bird left at the pier walks back across the water.
	if flock_day!=g.day:
		flock_day=g.day
		previous=-1
		last=Vector2.INF
		steps.clear()
		call_delay=-1.
		tap.clear()
		for j in 4:
			if actors[j] and j!=i_lead:
				actors[j].position=Vector3(HOME[j].x,.015,HOME[j].y)
				actors[j].rotation.y=.65 if j%2==0 else -.65
	if call_delay>=0.:
		call_delay-=dt
		if call_delay<0. and i_lead>=0:
			calls.play(g,i_lead,"whistle")
			calls.play(g,i_lead,"greet")
	var pt=b.xz(g.hero.position)
	var d=g.story.get("life")
	if not d is Dictionary or not d.get("birds") is Array or d.birds.size()!=4:
		D.settle(g)
		d=g.story.life
	elapsed+=dt
	if previous!=i_lead or pt.distance_to(last)>2.6:
		previous=i_lead
		steps.clear()
		last=pt
		hang=0.
		if i_lead>=0:
			var a=actors[i_lead]
			if not a:a=_spawn(g,i_lead)
			if b.active!="A" or a.position.distance_to(g.hero.position)>8.:
				var behind=pt-Vector2(sin(g.body.rotation.y),cos(g.body.rotation.y))*.83
				a.position=b.flat(behind if b.can_walk(behind) else pt)
		steps.append(pt)
	elif i_lead>=0 and last.distance_to(pt)>.095:
		steps.append(pt)
		last=pt
		if steps.size()>68:steps.pop_front()
	for i in 4:
		var a=actors[i]
		var owned=d.birds[i].get("owned",false)
		if not owned:
			if a:a.hide()
			continue
		if not a:a=_spawn(g,i)
		var wearing=D.Pin.worn(d.birds[i])
		if a.wearing!=wearing:a.wear(wearing)
		var follow=i==i_lead
		a.visible=(follow or HOME[i].distance_squared_to(pt)<17.*17.) and b.ducks.lens<=0.
		if not a.visible:continue
		var u=elapsed*.83+1.39*i
		var idle=smoothstep(.54,.82,absf(sin(u)))
		var peck=idle*pow(maxf(0.,sin(elapsed*7.4+i)),2.)
		var pace=0.
		var flap=0.
		var heading=a.rotation.y
		var xz=b.xz(a.position)
		if follow:
			# Use actual footfalls. A shortcut to the player can cross a stream
			# when they turn off either end of a narrow bridge.
			while steps.size()>1 and xz.distance_to(steps[0])<.09:steps.pop_front()
			var gap=xz.distance_to(pt)
			if (gap>1.08 or steps.size()>14) and not steps.is_empty():
				var target=steps[0]
				if b.active=="A" and not b.straight(xz,target):
					var path=b.grid.get_point_path(b.nearest_cell(xz),b.nearest_cell(target))
					if path.size()>1:target=path[1]
				var next=xz.move_toward(target,minf(.1,dt)*minf(6.8,3.9+gap*.91))
				if next.distance_to(xz)>.001:
					heading=atan2(next.x-xz.x,next.y-xz.y)
					pace=1.
				a.position=b.flat(next)
				peck=0.
				hang=0.
				flap=.59 if gap>1.78 else .12
			else:
				hang+=dt
				if hang<1.3:
					heading=atan2(pt.x-xz.x,pt.y-xz.y)
					peck=0.
			if b.guiding() and b.trail.focus.get("target")=="bird_walk" and b.trail.arrived:
				peck=.7+.3*sin(g.t*8.)
				flap=.15
		else:
			var moving=smoothstep(-.78,.78,sin(u))-.5
			var target=HOME[i]+Vector2(.48,.78)*moving
			if b.pending.get("target")=="poultry" and b.pending.get("bird")==i:target=xz
			var next=xz.move_toward(target,minf(.1,dt)*1.75)
			var delta=next-xz
			if delta.length()>.001:
				heading=atan2(delta.x,delta.y)
				pace=minf(1.,delta.length()/maxf(.0001,dt)*1.43)
			a.position=Vector3(next.x,.015,next.y)
		a.rotation.y=lerp_angle(a.rotation.y,heading,1.-exp(-dt*9.))
		a.pose(elapsed+i*.63,pace,peck,0.,flap)

func near(g):
	if not g.bay or g.bay.active!="A" or g.nearby()!=null:return -1
	var best=-1
	var dist=1.32
	for i in 4:
		var a=actors[i]
		if not a or not a.visible:continue
		var gap=a.position.distance_to(g.hero.position)
		if gap<dist:
			dist=gap
			best=i
	return best

func point(b,i):
	var p=actors[i].position
	return {"zone":"A","target":"poultry","title":D.NAMES[i],"bird":i,"pos":Vector3(p.x,0,p.z)}

func show_panel(b,i,find=false):
	var g=b.game
	if i not in range(4) or not g.story.life.birds[i].owned or g.locked:return
	if not find and b.active!="A":return
	b.clear()
	g.dst=g.hero.position
	if find:
		var book=g.book
		book.wipe()
		book.root.get_child(0).hide()
		book.street_chat=preload("res://yard_find.gd").new()
		book.root.add_child(book.street_chat)
		book.street_chat.start(book,i)
		return
	g.book.open_page(12)
	var c=g.book.active
	if is_instance_valid(c) and c.get("tab")=="coop":
		c._perform("bird"+str(i))

func press(b,i):
	var a=actors[i]
	if not a or not a.visible or b.active!="A":return
	if b.game.hero.position.distance_to(a.position)<1.43:show_panel(b,i)
	else:b.navigate(b.xz(a.position),"A",point(b,i))

func paint(b,u):
	tap.clear()
	var g=b.game
	if g.photo or g.tour or g.furrow.drawing or not b.route.is_empty() or b.active!="A" or b.ducks.lens>0.:return
	var label=-1
	var best=6.2
	for i in 4:
		var a=actors[i]
		if not a or not a.visible or g.cam.is_position_behind(a.position):continue
		var at=g.cam.label_at(a.position+Vector3.UP*.39)
		if not Rect2(208,206,851,451).has_point(at):continue
		if g.valid(g.pick(at)):continue
		var box=Rect2(at-Vector2(36,36),Vector2(72,75))
		if not b.clear_sight.has_point(at):tap[i]=box
		var score=a.position.distance_to(g.hero.position)
		if g.story.life.birds[i].eggs>0:score-=.83
		if score<best and (g.story.m>=1 or score<2.25):
			label=i
			best=score
	if label<0 or b.guiding() or g.busy>0. or g.task!=null:return
	var p=g.cam.label_at(actors[label].position+Vector3.UP*.96)
	if b.clear_sight.intersects(Rect2(p-Vector2(54,21),Vector2(108,42))):return
	if p.x<245 and p.y>487:return
	var r=g.story.life.birds[label]
	var egg=r.eggs>0
	var text=D.NAMES[label]+(" · 蛋" if egg else "")
	var w=114 if egg else 85
	var tag=Rect2(p.x-w*.5,p.y-22,w,41)
	u.pill(tag.position.x,tag.position.y,w,41,Color("ffda87") if egg else Color("164437ef"),20)
	u.text(p.x,p.y+6,text,18,Color("3b371e") if egg else Color("fff5d7"),true,0)
	tap[label]=tag.merge(tap.get(label,tag))
