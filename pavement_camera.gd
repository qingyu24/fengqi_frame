extends RefCounted
# Street dialogue shares the world, farmer's outfit, sky and lights with
# play. Frame the listener on the left. Keep both navigation nodes intact.
const HEIGHTS=[2.18,2.04,2.21,2.29,2.31,2.18,2.22,2.01,2.01,2.04,2.19,2.19]
var game
var actor
var active=false
var speaker=0
var farmer=Vector3.ZERO
var partner=Vector3.ZERO
var centre=Vector3.ZERO
var yaw=0.
var right=Vector3.RIGHT
var front=Vector3.BACK
var timer=0.
var beat=0.
var pass_age=0.
var receiving_food=false
var wrapper=preload("res://skillet_bag.gd").new()
var old_camera
var old_body
var old_actor
var old_lens
var old_sky
var old_near=0.
var old_actor_vis=true
var original_poses=[]
var hidden=[]
var groves=[]
var lights=[]
var old_time=[]
var crop=0.

func _hide(node):
	if is_instance_valid(node) and node.visible:
		hidden.append(node)
		node.hide()

func _save(rig):
	var bones=[]
	for j in rig.get_bone_count():
		bones.append([rig.get_bone_pose_position(j),rig.get_bone_pose_rotation(j),rig.get_bone_pose_scale(j)])
	original_poses.append([rig,bones])

func _light(at,col,energy,radius):
	var lamp=OmniLight3D.new()
	game.add_child(lamp)
	lamp.position=at
	lamp.light_color=Color(col)
	lamp.omni_range=radius
	lamp.light_energy=energy
	lamp.shadow_enabled=false
	lights.append(lamp)

var with_bird=false

func setup(g,i):
	if active:restore()
	game=g
	if not is_instance_valid(g) or i<0 or i>=g.bay.residents.all.size():return false
	var n=g.bay.residents.all[i]
	if not n.built:g.bay.residents._build(g.bay,n)
	actor=n.actor
	speaker=i
	old_camera=g.cam.transform
	old_body=g.body.transform
	old_actor=actor.transform
	old_actor_vis=actor.visible
	old_lens=g.cam.attributes
	old_sky=g.cam.environment
	old_near=g.cam.near
	old_time=[actor.idle,actor.stride,actor.gait,actor.task,actor.hello,actor.waved,actor.wave_time,actor.talking_for]
	_save(g.pilot)
	_save(actor.rig)
	active=true
	timer=0.
	beat=0.
	pass_age=0.
	# Leave other townspeople on their own routes, clear the foreground.
	for other in g.bay.residents.all:
		if other.id!=i:_hide(other.actor)
	_hide(g.get_node_or_null("GardenWeather"))
	_hide(g._tool_socket)
	_hide(g.cursor)
	actor.show()
	var night=smoothstep(16.4,20.,g.clock)
	var light=.68 if g.light_mode else 1.
	_block(g,n)
	_clear_path(g)
	var sky=old_sky.duplicate()
	sky.background_mode=Environment.BG_COLOR
	sky.background_color=Color("a9dcea").lerp(Color("526f9f"),night)
	sky.fog_light_color=Color("ffeccc").lerp(Color("91adce"),night)
	sky.fog_density=.0078
	# Compatibility devices lack optical depth of field. Reserve a clear
	# foreground and soften distant shop signs with light aerial haze.
	if g.light_mode:
		sky.fog_mode=Environment.FOG_MODE_DEPTH
		sky.fog_depth_begin=6.85
		sky.fog_depth_end=22.
		sky.fog_depth_curve=.56
		sky.fog_density=.63
		sky.fog_light_color=Color("bbd5cd").lerp(Color("6b7ca2"),night)
	sky.ambient_light_energy+=.083+.089*night
	g.cam.environment=sky
	var lens=old_lens.duplicate()
	lens.dof_blur_far_distance=6.78
	lens.dof_blur_far_transition=2.83
	lens.dof_blur_near_enabled=false
	lens.dof_blur_amount=.187
	g.cam.attributes=lens
	_light(centre+right*.3+Vector3.UP*1.21+front*2.02,"ffe5bd",light*(1.32+2.22*night),4.7)
	if not g.compact:_light(centre+right*.15+Vector3.UP*1.61-front*1.41,"ffda95",1.83+2.32*night,3.5)
	tick(.0,"warm",0.,0.)
	return true

# Pull slightly away from the edges of the street, where the cart, trees
# and farm lamps stand. Only the two models move, never their waypoints.
func _block(g,n):
	var b=g.bay
	var here=b.xz(g.hero.position)
	var point=n.at.lerp(here,.38)
	var street=b.area_at(n.at)
	if street=="A":
		point=point.clamp(Vector2(-2.88,-1.36),Vector2(2.88,4.33))
	elif street!="":
		var offset=point-b.PLACES[street]
		point=b.PLACES[street]+offset.clamp(Vector2(-4.42,-1.5),Vector2(4.42,3.88))
	else:
		# On the track keep the road signs to one side.
		for post in b.COUNTRY.SIGNS:
			var gap=point-post
			if absf(gap.x)<2.28 and absf(gap.y)<1.81:
				point.x=post.x+2.28*(1. if gap.x>0. else -1.)
		if n.at.y>5.2 and n.at.y<9.4 and absf(n.at.x+4.32)<1.2:point.x=maxf(point.x,-3.21)
		if absf(n.at.x)<1.27 and n.at.y< -4.25 and n.at.y> -18.8:point.x=0.
	yaw=clampf((here.y-n.at.y)*.21,-.28,.28)
	right=Vector3.RIGHT.rotated(Vector3.UP,yaw)
	front=Vector3.BACK.rotated(Vector3.UP,yaw)
	var side=b.xz(right*1.02-front*.069)
	partner=b.flat(point+side)
	farmer=b.flat(point-side)
	g.body.position=farmer-g.hero.position
	g.body.rotation.y=yaw+.90
	actor.position=partner
	actor.rotation.y=yaw-.704
	crop=maxf(2.30+farmer.y-partner.y,HEIGHTS[n.id]*actor.scale.x)
	centre=farmer.lerp(partner,.545)
	centre.y=partner.y+crop-1.334

# A road can run right under the canopy. Move just those tree instances
# crossing the shot below ground, leaving the rest of the grove visible.
func _clear_path(g):
	for obj in g.get_tree().get_nodes_in_group("shore_cover"):
		if not g.is_ancestor_of(obj) or not obj.visible:continue
		var d=obj.global_position-centre
		if absf(d.dot(right))<2.63 and absf(d.dot(front)-1.)<1.91:_hide(obj)
	for obj in g.get_tree().get_nodes_in_group("bay_trees"):
		if not g.is_ancestor_of(obj):continue
		var m=obj.multimesh
		for k in m.instance_count:
			var tree=m.get_instance_transform(k)
			var d=obj.to_global(tree.origin)-centre
			if absf(d.dot(right))>3.34 or absf(d.dot(front)-1.)>2.21:continue
			groves.append([m,k,tree])
			tree.origin.y-=9.
			m.set_instance_transform(k,tree)

func _listener(dt,receive):
	var g=game
	var t=timer+g.t
	var breath=sin(t*3.15)
	var blink=clampf(absf(fposmod(t+1.11,3.764)-.155)*12.,.049,1.)
	var down=clampf((farmer.y+1.49-partner.y-1.425*actor.scale.x)*.392,-.14,.135)
	for eye in g.eyes:g.pilot.set_bone_pose_scale(eye,Vector3(1.,blink,1.))
	g.pilot.set_bone_pose_position(g.pelvis,Vector3(.0,.512,.002))
	g.pilot.set_bone_pose_position(g.chest,Vector3(0.,.058+.007*breath,0.))
	g._pose(g.pelvis,0.,0.,0.)
	g.body.position=farmer-g.hero.position+(right*.194+front*.034)*receive
	g._pose(g.chest,.016+.088*receive,-.032+.29*receive,.023*sin(t*1.81))
	var nod=.079*pow(maxf(0.,sin(t*4.)),3.)*beat
	g._pose(g.head,-.102+down+nod+.023*breath-.046*receive,.082-.18*receive+.033*cos(t*1.29),sin(t*1.83)*.024)
	for j in 2:
		var side=j*2-1
		g._pose(g.legs[j][0],0.,.095*side,.018*side)
		g._pose(g.legs[j][1],0.)
		g._pose(g.legs[j][2],0.,.036*side)
		g._pose(g.arms[j][0],lerpf(-.09-.034*breath,-1.067,receive),-side*.075,side*lerpf(.18+.03*breath,-.131,receive))
		g._pose(g.arms[j][1],lerpf(-.155-.056*breath,-.55,receive))
		g._pose(g.arms[j][2],.068+.11*receive)
		if j<g.curls.size():g._pose(g.curls[j],.05*cos(3.*t),0.,side*.173)

func tick(dt,mood:String,speaking:float,gesture:float):
	if not active:return
	timer+=dt
	beat=lerpf(beat,clampf(speaking,0.,1.),1.-exp(-dt*7.))
	pass_age=pass_age+dt if mood=="receive" else 0.
	# Two palms steady the gift until it is on its way. Keep a little
	# extra room below the hands throughout the movement.
	var hold=smoothstep(0.,.141,pass_age)*(1.-smoothstep(.57,1.08,pass_age))
	if receiving_food:hold=smoothstep(.18,.62,pass_age)*(1.-smoothstep(1.26,1.77,pass_age))
	_listener(dt,hold)
	if game.story.has("skillet") or game.parcel_bag.shown:
		game.parcel_bag.follow(game,dt,timer+game.t,0.,hold>0.,true)
	var look=farmer+Vector3.UP*1.46-partner-Vector3.UP*1.425*actor.scale.x
	actor.talk_pose(dt,yaw-.704,look,mood,speaking,gesture)
	if game.story.has("skillet"):wrapper.offer(game,actor,timer,hold>0.)
	var giving=smoothstep(0.,.23,pass_age)*(1.-smoothstep(1.22,1.86,pass_age))
	var intro=1.-smoothstep(0.,.59,timer)
	var at=centre+right*(.05*beat+.014*sin(timer*.75)-.064*intro)-Vector3.UP*(.09+.05*smoothstep(2.30,2.46,crop))*giving
	var tilt=.208+.051*intro
	var dist=6.36+.54*maxf(0.,crop-2.30)+.78*intro-.062*beat+.179*giving
	var cam=game.cam
	if with_bird:
		at.y-=.29
		dist+=1.07
	cam.near=dist-1.44
	if game.light_mode:cam.environment.fog_depth_begin=dist+.49
	cam.position=at+(front.rotated(Vector3.UP,.042*intro)*cos(tilt)+Vector3.UP*sin(tilt))*dist
	cam.look_at(at)

func focus()->Vector2:
	if not active:return Vector2.ZERO
	return game.cam.label_at(partner+Vector3.UP*HEIGHTS[speaker]*actor.scale.x)

func exchange()->Vector3:
	return farmer.lerp(partner,.5)+Vector3.UP*(1.145-.20*(1.-actor.scale.x))+front*.265

func restore():
	wrapper.clear()
	if not active:return
	active=false
	if is_instance_valid(game):
		game.cam.transform=old_camera
		game.cam.near=old_near
		game.cam.attributes=old_lens
		game.cam.environment=old_sky
		game.body.transform=old_body
	if is_instance_valid(actor):
		actor.end_talk()
		actor.transform=old_actor
		actor.visible=old_actor_vis
		actor.idle=old_time[0]
		actor.stride=old_time[1]
		actor.gait=old_time[2]
		actor.task=old_time[3]
		actor.hello=old_time[4]
		actor.waved=old_time[5]
		actor.wave_time=old_time[6]
		actor.talking_for=old_time[7]
	for pair in original_poses:
		var rig=pair[0]
		if not is_instance_valid(rig):continue
		for j in pair[1].size():
			var bone=pair[1][j]
			rig.set_bone_pose_position(j,bone[0])
			rig.set_bone_pose_rotation(j,bone[1])
			rig.set_bone_pose_scale(j,bone[2])
	for row in groves:row[0].set_instance_transform(row[1],row[2])
	groves.clear()
	for obj in hidden:
		if is_instance_valid(obj):obj.show()
	for lamp in lights:
		if is_instance_valid(lamp):
			lamp.hide()
			lamp.queue_free()
	original_poses.clear()
	hidden.clear()
	lights.clear()
