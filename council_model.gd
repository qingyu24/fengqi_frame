extends Control
## A model of the public allotment. Each 5-day tile contributes one
## complete miniature, revealed by changing per-batch instance limits.
const Studio=preload("res://council_model_studio.gd")
const SIZE=Vector2i(730,460)
var _bay:SubViewport
var _camera:Camera3D
var _sun:DirectionalLight3D
var _env:Environment
var _studio:Node3D
var _plan=-1
var _layout=[]
var _night=false
var _azimuth=.275
var _t=0.
var _interval=0.
var _set=[0,[60,25,15],false]

func _ready():
	size=Vector2(SIZE)
	clip_contents=true
	mouse_filter=MOUSE_FILTER_IGNORE
	_bay=SubViewport.new()
	_bay.size=SIZE
	_bay.own_world_3d=true
	_bay.gui_disable_input=true
	_bay.msaa_3d=Viewport.MSAA_2X
	_bay.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(_bay)
	var surface=TextureRect.new()
	surface.texture=_bay.get_texture()
	surface.mouse_filter=MOUSE_FILTER_IGNORE
	surface.size=size
	add_child(surface)
	_camera=Camera3D.new()
	_camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	_camera.size=10.59
	_camera.near=1.
	_camera.far=55.
	_env=Environment.new()
	_env.background_mode=Environment.BG_COLOR
	_env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	_env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	_camera.environment=_env
	_bay.add_child(_camera)
	_sun=DirectionalLight3D.new()
	_sun.rotation_degrees=Vector3(-56,-38,0)
	_sun.shadow_enabled=true
	_sun.directional_shadow_max_distance=44
	_sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.shadow_bias=.092
	_sun.shadow_normal_bias=1.45
	_sun.shadow_blur=.75
	_bay.add_child(_sun)
	_position_camera()
	set_plan(_set[0],_set[1],_set[2])

func _position_camera():
	var focus=Vector3(0,.662,0)
	_camera.position=focus+Vector3(sin(_azimuth),.587,cos(_azimuth))*23.
	_camera.look_at(focus)

func turn(amount:float):
	_azimuth=wrapf(_azimuth+amount*.006,-PI,PI)
	if _camera:
		_position_camera()
		_bay.render_target_update_mode=SubViewport.UPDATE_ONCE

func set_plan(index:int,days:Array,evening:bool):
	if not _bay:
		_set=[index,days.duplicate(),evening]
		return
	if days.size()!=3:return
	index=clampi(index,0,2)
	var tiles=[]
	for n in days:tiles.append(clampi(int(n)/5,0,20))
	if _plan==index and _layout==tiles and _night==evening:return
	var change=_plan!=index
	if change:
		if _studio:
			_bay.remove_child(_studio)
			_studio.queue_free()
		_studio=Studio.new()
		_bay.add_child(_studio)
		_studio.build(index)
		_plan=index
		_azimuth=[.182,-.155,.235][index]
		_position_camera()
	if _night!=evening or change:
		_night=evening
		_sun.light_color=Color("ffecd0") if not evening else Color("a1bcff")
		var gl=RenderingServer.get_current_rendering_method()=="gl_compatibility"
		_sun.light_energy=(.443 if not evening else .414) if gl else (1.21 if not evening else .85)
		_env.ambient_light_color=Color("ffe9d2") if not evening else Color("b6b7ec")
		_env.ambient_light_energy=(.417 if not evening else .268) if gl else (.60 if not evening else .34)
		_env.background_color=Color("61b5b5") if not evening else Color("254360")
		_studio.dusk(evening)
	_studio.show_count(tiles,[] if change else _layout)
	_layout=tiles
	_studio.animate(_t,0.)
	_bay.render_target_update_mode=SubViewport.UPDATE_ONCE

func _process(delta):
	if not is_visible_in_tree() or not _studio:return
	_interval+=delta
	if _interval<.046:return
	_t+=_interval
	_studio.animate(_t,_interval)
	_interval=0.
	_bay.render_target_update_mode=SubViewport.UPDATE_ONCE

