extends Node3D
const L=preload("res://lunch.gd")
const Table=preload("res://lunch_table.gd")
const Diners=preload("res://lunch_neighbours.gd")
const Bread=preload("res://lunch_loaf.gd")
var cam=Camera3D.new()
var table
var garden
var guests
var loaf
var parent_view
var items
var style=-1
var f=-1
var patch=-2
var small=false
var rotation_start=0.
var actor_key=""
var gl=false
var clock=0.

func start(view):
	parent_view=view
	small=view.small
	gl=RenderingServer.get_current_rendering_method()=="gl_compatibility"
	var night=view.g.clock>=18.
	add_child(cam)
	cam.current=true
	cam.fov=32.
	cam.near=.08
	cam.far=50.
	var sky=Environment.new()
	cam.environment=sky
	sky.background_mode=Environment.BG_COLOR
	sky.background_color=Color("40456e") if night else Color("a4d8e6")
	sky.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color=Color("c9c4fb") if night else Color("fff6e9")
	sky.ambient_light_energy=(.55 if gl else .78)*(.77 if night else 1.)
	sky.tonemap_mode=Environment.TONE_MAPPER_FILMIC if not gl else Environment.TONE_MAPPER_LINEAR
	sky.tonemap_white=1.43
	sky.fog_enabled=true
	sky.fog_light_color=Color("6b719f") if night else Color("ffe7c5")
	sky.fog_density=.0038 if not gl else .0055
	if not gl and not small:
		var a=CameraAttributesPractical.new()
		a.dof_blur_far_enabled=true
		a.dof_blur_far_distance=9.44
		a.dof_blur_far_transition=2.72
		a.dof_blur_amount=.082
		cam.attributes=a
	var sun=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-52,-32,0)
	sun.light_color=Color("ffdfac") if night else Color("ffeacd")
	sun.light_energy=.69 if gl else 1.12
	sun.shadow_enabled=not small
	sun.directional_shadow_max_distance=16.
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_bias=.041
	sun.shadow_normal_bias=.5
	var bounce=DirectionalLight3D.new()
	add_child(bounce)
	bounce.rotation_degrees=Vector3(-30,123,0)
	bounce.light_color=Color("fdf3ca")
	bounce.light_energy=.14 if gl else .31
	if night:
		var warm=OmniLight3D.new()
		add_child(warm)
		warm.position=Vector3(-.5,2.48,.24)
		warm.light_color=Color("ffb467")
		warm.light_energy=.61 if gl else 1.15
		warm.omni_range=5.2
	loaf=Bread.new()
	add_child(loaf)
	loaf.position.y=.052
	update_table()
	pose(0.,0.,0.,0.)

func update_table():
	var v=parent_view
	var style_changed=v.style!=style
	if v.food!=f or style_changed:
		style=v.style
		f=v.food
		if is_instance_valid(table):table.free()
		table=Table.new()
		add_child(table)
		table.build(small,L.FOOD[f],style)
		if style_changed and ResourceLoader.exists("res://lunch_garden.gd"):
			if is_instance_valid(garden):garden.free()
			garden=load("res://lunch_garden.gd").new()
			add_child(garden)
			garden.build(small,style,v.g.clock>=18.)
	whole()
	update_guests()

func update_guests():
	var v=parent_view
	var key=str([v.pair,v.food,v.patch])
	if key==actor_key:return
	actor_key=key
	if is_instance_valid(guests):guests.free()
	guests=Diners.new()
	add_child(guests)
	guests.setup(v.pair[0],v.pair[1],small,L.FOOD[f],v.patch)

func whole():
	loaf.bake(L.FOOD[f],parent_view.puzzle.bits,small)

func halve():
	var v=parent_view
	loaf.split(v.normal,v.h)

func pose(dt,top,spread,deliver):
	var v=parent_view
	clock+=dt
	var tilt=lerpf(.237,PI*.5-.0001,top)
	var dest=Vector3(0,lerpf(.71,.485,top),0.)
	var dist=lerpf(7.42,5.58,top)
	var wobble=sin(.53*clock)*.059*(1.-top)
	cam.position=dest+Vector3(wobble,dist*sin(tilt),dist*cos(tilt))
	cam.look_at(dest,Vector3.UP if top<.997 else Vector3.FORWARD)
	if is_instance_valid(table):table.step(clock)
	if is_instance_valid(guests):
		guests.visible=v.seated and top<.97
		if guests.visible:guests.step(dt,v.speaker,v.mood)
	if not is_instance_valid(loaf.right):return
	for sign_x in [-1,1]:
		var p=loaf.left if sign_x<0 else loaf.right
		var side=-sign_x if v.flipped else sign_x
		var d=Vector3(v.normal.x,0,v.normal.y)
		var center=v.h*.61+sign_x*.426
		var size_k=lerpf(1.,.473,deliver)
		var toward=Vector3(side*1.67,0,.20)
		var angle=(v.normal.angle()+PI*.5)*deliver
		var pivot=(d*center).rotated(Vector3.UP,angle)*size_k
		var pos=(d*sign_x*.283*spread).lerp(toward-pivot,deliver)
		pos.y=.065*deliver+.263*sin(PI*deliver)
		p.rotation=Vector3(0.,angle,0.)
		p.position=pos
		p.scale=Vector3.ONE*size_k

func screen(p:Vector2,y=.52):
	return cam.unproject_position(Vector3(p.x,y,p.y))*1280./get_viewport().size.x

func local(at:Vector2):
	var p=at*get_viewport().size.x/1280.
	var ray=cam.project_ray_normal(p)
	var eye=cam.project_ray_origin(p)
	var q=eye+ray*((.52-eye.y)/ray.y)
	return Vector2(q.x,q.z)
