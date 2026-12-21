extends Node3D
# Direct, single-viewport angling on the outdoor map.
const WATER=preload("res://fishing_water.gd")
const SEA=-.28
var field=WATER.new()
var album=preload("res://heron_album.gd").new()
var actor
var shoal
var cam
var game
var original
var old_target
var old_pitch
var old_blur
var old_body
var facing
var pitch=.79
var distance=10.
var focus
var base_back
var top_view=false
var overhead=0.
var water_focus=Vector3.ZERO
var active=false
var intro=0.
var lift=0.
var catch_zoom=0.
var current=Vector3.ZERO
var elapsed=0.
var cast_age=0.
var shade
var shade_visible=false
var rests=[]
var hidden_groves=[]
var centres=PackedVector3Array()
var lantern
var night=0.

func setup(p):
	game=p.game
	if not field.setup(game.bay.coast,p.location):return false
	active=true
	game.bank_out.clear()
	game.angling_here=true
	old_body=game.body.rotation.y
	game.add_child(self)
	cam=game.cam
	original=cam.transform
	old_pitch=game.elevation
	old_target=game.camera_target
	old_blur=game.attributes.dof_blur_amount
	game.attributes.dof_blur_amount=0.
	if is_instance_valid(game.book.root) and game.book.root.get_child_count()>0:
		shade=game.book.root.get_child(0)
		shade_visible=shade.visible
		shade.visible=false
	for pier in game.get_tree().get_nodes_in_group("shore_rod"):
		if game.is_ancestor_of(pier) and pier.visible and pier.global_position.distance_squared_to(game.hero.position)<90.:
			rests.append(pier)
			pier.visible=false
	p.location.aim=field.aim
	p.sport.aim=field.aim
	p.sport.last_cast=field.aim
	facing=Vector3(field.side.x,0.,field.side.y)
	base_back=Vector3(field.back.x,0.,field.back.y)
	frame(p)
	screen()
	night=smoothstep(16.5,20.5,game.clock)
	if night>.06:
		lantern=OmniLight3D.new()
		add_child(lantern)
		lantern.position=game.hero.position+Vector3.UP*2.35+facing*1.12+base_back*.9
		lantern.light_color=Color("ffcf90")
		lantern.light_energy=1.73*night
		lantern.omni_range=7.4
		lantern.shadow_enabled=false
	actor=preload("res://bank_actor.gd").new()
	add_child(actor)
	actor.setup(p)
	shoal=preload("res://bank_shoal.gd").new()
	add_child(shoal)
	shoal.setup(p)
	album.spawn(self,p)
	step(p,0.)
	return true

func frame(p):
	var pos=game.hero.position
	var mid=field.world(Vector2(.5,.5))
	var span=mid-pos
	# Centre the visible water and leave room at the bottom for the reel.
	var x=span.dot(facing)
	var y=span.dot(base_back)
	var centre_x=(x+field.patch.size.x*.5-1.11)*.5
	var centre_y=y*.58
	focus=pos+facing*centre_x+base_back*(centre_y+.08)
	focus.y=lerpf(pos.y,SEA,.5)+.48
	pitch=clampf(.54+maxf(0.,.22+y*.05)*.25,.57,.79)
	if p.location.name in ["农场东桥","磨坊溪潭","萤草河滩","双潮闸","白鹭溪","浮灯渡口","白鹭西潭","白鹭东潭","钟岬北岸"]:pitch=.79
	distance=fit(pitch)
	# The overhead view frames the playable surface. Leave the top controls
	# and the bottom touch panel clear, even at the closest edge of the pool.
	var height=1.29
	var half=field.patch.size*.5
	var b=tan(deg_to_rad(cam.fov*.5))
	var extent=maxf(half.x/1.02,half.y*sin(height)/.393)
	overhead=maxf(5.65,extent/b+half.y*cos(height))
	var high=Vector3.UP*cos(height)-base_back*sin(height)
	water_focus=mid-(high*.121+facing*.135)*(overhead*b)

func screen():
	# Leave the casting lane clear. Do not let the wildlife serve as a target.
	for bird in game.bay.ducks.team:
		if bird.visible:
			bird.hide()
			rests.append(bird)
	for obj in get_tree().get_nodes_in_group("shore_cover"):
		if not game.is_ancestor_of(obj) or not obj.visible:continue
		var off=obj.global_position-focus
		if absf(off.dot(facing))>distance*.46+2.5 or off.dot(base_back)<-2.8 or off.dot(base_back)>8.:continue
		obj.visible=false
		rests.append(obj)
	for obj in get_tree().get_nodes_in_group("bay_trees"):
		if not game.is_ancestor_of(obj):continue
		var m=obj.multimesh
		for i in m.instance_count:
			var tf=m.get_instance_transform(i)
			var off=obj.to_global(tf.origin)-focus
			if off.length_squared()>110. or off.dot(base_back)<-1.72:continue
			if absf(off.dot(facing))>distance*.39+1.32:continue
			hidden_groves.append([m,i,tf])
			var down=tf
			down.origin.y-=8.
			m.set_instance_transform(i,down)

func fit(angle):
	var high=Vector3.UP*cos(angle)-base_back*sin(angle)
	var look=Vector3.UP*sin(angle)+base_back*cos(angle)
	var d=10.75
	var b=tan(deg_to_rad(cam.fov*.5))
	var points=[game.hero.position+Vector3.UP*2.31,game.hero.position,field.world(Vector2.ZERO),field.world(Vector2(0,1)),field.world(Vector2(1,0)),field.world(Vector2.ONE)]
	for pt in points:
		var s=pt-focus
		var v=s.dot(high)
		var horizontal=absf(s.dot(facing))/(1.01 if s.dot(facing)<0. else 1.36)
		var vertical=v/.62 if v>0 else -v/.38
		d=maxf(d,maxf(horizontal,vertical)/b+s.dot(look))
	return d

func update_camera(p,dt):
	intro=minf(1.,intro+dt*2.28)
	lift=lerpf(lift,1. if top_view else 0.,1.-exp(-dt*7.))
	catch_zoom=lerpf(catch_zoom,1. if p.phase=="landed" else 0.,1.-exp(-dt*4.85))
	if intro<1. and p.phase!="idle":intro=minf(1.,intro+dt*3.)
	var high=lerpf(pitch,1.29,lift)
	var tilt=lerpf(high,.49,catch_zoom)
	var zoom=lerpf(distance,overhead,lift)
	zoom=lerpf(zoom,6.65,catch_zoom)
	var portrait=game.hero.position+Vector3.UP*.87+facing*.21+base_back*.13
	var at=focus.lerp(water_focus,lift).lerp(portrait,catch_zoom)
	if album.fade>0.:
		var shot=album.view(self,at,tilt,zoom,dt)
		at=shot[0]
		tilt=shot[1]
		zoom=shot[2]
	var k=smoothstep(0.,1.,intro)
	var in_view=original.origin-old_target
	var yaw=lerp_angle(atan2(in_view.x,in_view.z),atan2(base_back.x,base_back.z),k)
	var height=lerpf(old_pitch,tilt,k)+sin(PI*k)*.192
	var radius=lerpf(in_view.length(),zoom,k)
	var look=Vector3(sin(yaw)*cos(height),sin(height),cos(yaw)*cos(height))
	var point=old_target.lerp(at,k)
	cam.position=point+look*radius
	cam.look_at(point)
	game.camera_target=point
	game.elevation=height

func project(uv):
	return cam.unproject_position(field.world(uv))

func at(point):
	var hit=Plane(Vector3.UP,SEA).intersects_ray(cam.project_ray_origin(point),cam.project_ray_normal(point))
	if hit==null:return field.aim
	return field.uv_of(Vector2(hit.x,hit.z))

func step(p,dt):
	elapsed+=dt
	cast_age+=dt
	var s=p.sport
	current=field.world(s.aim)
	album.step(self,p,dt)
	update_camera(p,dt)
	if actor:actor.visible=album.fade<.36
	if actor:actor.pose(p,dt,current)
	centres.resize(s.schools.size())
	for i in s.schools.size():centres[i]=field.world(s.schools[i].pos.clamp(Vector2.ZERO,Vector2.ONE))
	if shoal:
		var splash=actor.splash if actor else 0.
		shoal.step(p,dt,centres,actor.splash_pos if splash>0. else current,splash)
	for town in game.bay.parts.values():
		if town.visible:town.advance(dt)
	game.t+=dt
	game.breathe(game.t,dt,night)

func restore(smooth=false):
	if not active:return
	active=false
	game.angling_here=false
	if is_instance_valid(actor):actor.restore()
	game.body.rotation.y=old_body
	game.attributes.dof_blur_amount=old_blur
	if is_instance_valid(shade):shade.visible=shade_visible
	for obj in rests:
		if is_instance_valid(obj):obj.visible=true
	rests.clear()
	for row in hidden_groves:row[0].set_instance_transform(row[1],row[2])
	hidden_groves.clear()
	if smooth and game.is_inside_tree():
		var v=cam.position-game.camera_target
		game.bank_out={"at":game.camera_target,"dist":v.length(),"yaw":atan2(v.x,v.z),"pitch":game.elevation,"time":0.}
	else:
		cam.transform=original
		game.elevation=old_pitch
		game.camera_target=old_target
	visible=false
