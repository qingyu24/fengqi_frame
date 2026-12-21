extends Node3D
# All distances are relative to the working plane, with +Z towards the diner.
const Room=preload("res://hearth_prop_room.gd")
const Stove=preload("res://hearth_prop_stove.gd")
const Ember=preload("res://hearth_prop_fire.gdshader")
var pan_fire=ShaderMaterial.new()
var oven_fire=ShaderMaterial.new()
var ember
const Wood=preload("res://hearth_prop_wood.gdshader")
var top=ShaderMaterial.new()
var mat
const Shade=preload("res://hearth_prop_shade.gdshader")
const Mist=preload("res://hearth_prop_smoke.gdshader")
var window=ShaderMaterial.new()
var lamps=[]
var night_lamp
var shadow=ShaderMaterial.new()
var steam=ShaderMaterial.new()
var contact=[]
var pan
var vapor:MeshInstance3D
var shift=0.
var shift_start=0.
var old_turn=0.
var spare
const Shape=preload("res://hearth_prop.gd")
const O=Vector3.ZERO
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
var cam:Camera3D
var glaze=StandardMaterial3D.new()
var metal=StandardMaterial3D.new()
var compact=false
var recipe=-1
var phase=""
var food
var cooker
var spoon
var oven
var block
var placemat
var focus=O

func setup(small:bool):
	if cam:return
	compact=small
	cam=Camera3D.new()
	add_child(cam)
	cam.near=.03
	cam.far=28.
	cam.current=true
	for m in [glaze,metal]:
		m.vertex_color_use_as_albedo=true
		m.vertex_color_is_srgb=true
		m.roughness=.76 if m==glaze else .32
		m.metallic_specular=.19 if m==glaze else .47
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fff2e3")
	env.ambient_light_energy=.542
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("d5e8df")
	cam.environment=env
	for j in 2:
		var sun=DirectionalLight3D.new()
		add_child(sun)
		lamps.append(sun)
		sun.rotation_degrees=[Vector3(-47,-137,0),Vector3(-39,13,0)][j]
		sun.light_color=Color("fff0cf" if j==0 else "f1f6ff")
		sun.light_energy=[1.14,.43][j]*.77
		if j==0 and not small:
			sun.shadow_enabled=true
			sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
			sun.directional_shadow_max_distance=13.
			sun.shadow_opacity=.46
			sun.shadow_bias=.018
	shadow.shader=Shade
	window.shader=preload("res://hearth_prop_window.gdshader")
	night_lamp=OmniLight3D.new()
	add_child(night_lamp)
	night_lamp.position=Vector3(-.62,2.32,.39)
	night_lamp.light_color=Color("ffbc6c")
	night_lamp.omni_range=4.86
	night_lamp.visible=false
	_counter()
	_utensils()
	food=preload("res://hearth_food.gd").new()
	add_child(food)
	food.setup(small)
	step(0.,{"recipe":0,"phase":"preview","time":0.,"turn":0.,"progress":0.,"flash":0.,"heat":0.})

func centre()->Vector2:
	if not cam:return Vector2(400.,267.)
	var sz=get_viewport().get_visible_rect().size
	return cam.unproject_position(focus)*Vector2(800.,534.)/sz.max(Vector2.ONE)

func _counter():
	top.shader=Wood
	var a=Room.new(compact)
	a.block(Vector3(0,-.112,-.28),Vector3(10,.19,8.3),"c78839")
	a.bake(self,top,false)
	a=Room.new(compact)
	a.set_table()
	a.accents()
	a.bake(self,window)
	a=Room.new(compact)
	a.table_shadows()
	a.bake(self,shadow,false)
	a=Room.new(compact)
	a.meal_accents()
	spare=a.bake(self,glaze)
	a=Room.new(compact)
	a.napkin()
	a.block(-Y*.012,Vector3(3.16,.004,5.96),"bea33e")
	for i in 33:
		var z=i*.146-2.33
		for side in [1,-1]:
			a.tube(Vector3(1.57*side,-.012,z),Vector3((1.57+.069+.021*cos(i))*side,-.014,z+.025*sin(i)),.007,"fff4da",.5,5)
	mat=a.bake(self,glaze,false)
	a=Room.new(compact)
	a.block(-Y*.007,Vector3(3.16,.005,5.97),"f2e9bd")
	var fabric=top.duplicate()
	fabric.set_shader_parameter("wood_kind",2.)
	a.bake(mat,fabric,false)

func _utensils():
	var a=Shape.new(compact)
	a.slab(-Y*.009,3.43,2.38,.149,.208,"e6ad63")
	var maple=top.duplicate()
	maple.set_shader_parameter("wood_kind",1.)
	block=a.bake(self,maple)
	a=Shape.new(compact)
	a.tube(-Y*.01,-Y*.002,1.465,"b2753a",1.009,64)
	for i in 4:a.bead(O,1.463-.033*i,-.012,.021,["d49b4c","78401b","eeba6e","d79744"][i],64)
	a.bead(O,1.473,-.012,.006,"fed794",64)
	placemat=a.bake(self,glaze,false)

	a=Stove.new(compact)
	a.casserole()
	cooker=a.bake(self,metal)
	a=Stove.new(compact)
	a.paddle()
	spoon=a.bake(self,glaze)
	a=Stove.new(compact)
	a.kiln()
	oven=a.bake(self,glaze)
	a=Stove.new(compact)
	a.slide()
	pan=a.bake(self,glaze)
	_contact_shadows()
	steam.shader=Mist
	vapor=MeshInstance3D.new()
	vapor.mesh=QuadMesh.new()
	vapor.mesh.size=Vector2(1.88,1.34)
	vapor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vapor.material_override=steam
	add_child(vapor)
	for bake in [false,true]:
		var fire=oven_fire if bake else pan_fire
		fire.shader=Ember
		fire.set_shader_parameter("base",.451 if bake else .28)
		a=Stove.new(compact)
		a.fire(bake)
		a.bake(oven if bake else cooker,fire,false)
	ember=OmniLight3D.new()
	ember.light_color=Color("ff7729")
	ember.omni_range=2.54
	ember.omni_attenuation=1.52
	ember.shadow_enabled=false
	add_child(ember)

func _contact_shadows():
	for i in 13:
		var a=Shape.new(compact)
		var top_face=Y*.433
		match i:
			0:
				a.penumbra(top_face,.97,.937,.655)
			4:
				for s in [-1,1]:a.penumbra(top_face+Vector3(s*.582,0.,-s*.196),.63,.596,.653)
			5:
				for j in 6:a.penumbra(top_face+Vector3((j%3-1)*.765,0.,(1.-(j/3)*2)*.376),.399,.41,.712)
			6:
				a.penumbra(Y*.002,1.137,1.024,.807)
				a.penumbra(Y*.002+X*.19+Z*.14,1.375,1.172,.446)
			1,2,3:a.penumbra(Y*.003,1.411,1.38,.681)
			_:
				var idx=i-7
				var board=Y*.143
				a.penumbra(board+Z*.125,1.35,.731,.37)
				if idx in [0,4,5]:
					a.penumbra(board+Vector3(-1.166,0,-.62),.237,.193,.54)
					a.penumbra(board+Vector3(-1.156,0,.483),.347,.331,.55)
					if idx==5:
						a.penumbra(board+Vector3(-.746,0,-.78),.234,.221,.511)
						a.penumbra(board+Vector3(1.033,0,-.62),.449,.372,.612)
					elif idx==4:
						for k in 3:a.penumbra(board+Vector3(-.617+k*.547,0,-.74),.245,.241,.632)
					else:a.penumbra(board+Vector3(-.037,0,-.74),.554,.214,.548)
				else:
					if idx==1:
						for pos in [Vector2(-.996,-.621),Vector2(-.413,-.744),Vector2(.953,-.643)]:
							a.penumbra(board+Vector3(pos.x,0,pos.y),.351,.345,.581)
					else:
						a.penumbra(board+Vector3(-.376,0.,-.59),.738,.34,.573)
						a.penumbra(board+Vector3(.97,0.,-.58),.338,.284,.567)
					a.penumbra(board+Vector3(-1.115,0.,.517),.308,.238,.426)
					a.penumbra(board+Vector3(1.14,0.,.542),.357,.32,.499)
		var n=a.bake(pan if i in [0,4,5] else self,shadow,false)
		n.visible=false
		contact.append(n)

func step(dt:float,state:Dictionary):
	if not cam:return
	var p=state.phase
	var r=int(state.recipe)
	var bake=p=="cook" and r in [0,4,5]
	var stir=p=="cook" and not bake
	var prep=p=="prep"
	var view=3 if bake else (2 if stir else (1 if prep else 0))
	_visit(state.time,view==0)
	cooker.visible=stir
	spoon.visible=stir
	oven.visible=bake
	pan.visible=bake
	spare.visible=prep or stir
	if phase!=p or recipe!=r:
		shift=0.
		old_turn=0.
		for n in contact:n.visible=false
		if bake:contact[r].visible=true
		elif prep:contact[7+r].visible=true
		elif view==0:contact[6 if r in [2,3] else 1].visible=true
	block.visible=prep
	placemat.visible=view==0
	mat.visible=view==0
	if recipe!=r or phase!=p:top.set_shader_parameter("stage",float(view))
	var pitch=[.513,1.07,1.031,.592][view]
	var yaw=[.083,.0,.0,.0][view]
	var height=[.342,.23,.95,.66][view]
	var span=[3.44,3.37,3.52,3.36][view]
	var distance=7.9
	focus=Y*height
	var opening=0.
	if bake:
		if absf(old_turn-float(state.turn))>1.7:
			shift=1.
			shift_start=old_turn
			old_turn=state.turn
		shift=maxf(0.,shift-dt*1.31)
		opening=smoothstep(0.,.32,shift)*(1.-smoothstep(.68,1.,shift))
		pan.rotation.y=lerpf(old_turn,shift_start,smoothstep(.23,.77,shift))
		pan.position=Vector3(0.,.78*opening,1.384*opening)
		focus+=pan.position*.94+Z*.137*opening
		pitch+=opening*.58
		span+=opening*1.204
	cam.fov=rad_to_deg(2.*atan(span*.5/distance))
	cam.position=focus+Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*distance
	cam.look_at(focus,Y)
	if stir:
		var ang=float(state.turn)
		var radius=.75+sin(3.*ang)*.055
		spoon.position=Vector3(cos(ang)*radius,.965+.038*sin(ang*3.3),sin(ang)*radius)
		spoon.rotation.y=atan2(cos(ang),sin(ang))
	ember.visible=stir or bake
	if ember.visible:
		var air=clampf(state.heat,0.,1.)
		var energy=air*(1.+.054*sin(9.41*float(state.time)))
		var fire=oven_fire if bake else pan_fire
		fire.set_shader_parameter("heat",energy)
		fire.set_shader_parameter("t",state.time)
		ember.position=Vector3(0,1.04,-.656) if bake else Vector3(0,.349,.993)
		ember.light_energy=energy*(3.18 if bake else 1.619)
	vapor.visible=not prep and (p!="preview" or r!=1)
	if vapor.visible:
		vapor.rotation=cam.rotation
		var level=(1.073 if stir else .882 if bake else (.76 if r in [2,3] else .574))
		vapor.position=Y*level+cam.basis.y*.557+(pan.position if bake else O)
		steam.set_shader_parameter("hot",.39+float(state.heat)*.784 if bake or stir else (.467 if r in [2,3] else .262))
		steam.set_shader_parameter("spice",.434 if bake else 0.)
		steam.set_shader_parameter("t",state.time)
	if food:
		food.position=Y*[0.,.14,.95,.43][view]+(pan.position if bake else O)
		food.rotation.y=pan.rotation.y if bake else 0.
		food.step(dt,state)
	phase=p
	recipe=r

# One of the four seasonal garden birds visits the sill when the room
# is warm. Its legs stay on the ledge rather than following the outdoor route.
var visitor
var after_dark=false
var quarter=-1
func set_day(day,hour):
	var next=int((int(day)-1)/14)%4
	after_dark=hour>=18.5
	var dusk=smoothstep(15.75,19.65,hour)
	var wet=day%5==4
	window.set_shader_parameter("dusk",dusk)
	window.set_shader_parameter("rain",1. if wet else 0.)
	window.set_shader_parameter("season",next)
	var gl=RenderingServer.get_current_rendering_method()=="gl_compatibility"
	lamps[0].light_energy=(.79 if wet else 1.14)*(1.-dusk*.817)*.77
	lamps[1].light_energy=.43*(1.-dusk*.42)*.77
	lamps[0].light_color=Color("f8f8ff" if wet else "fff0cf").lerp(Color("809aea"),dusk)
	lamps[1].light_color=Color("f1f6ff").lerp(Color("ffc894"),dusk)
	cam.environment.ambient_light_color=Color("fff2e3").lerp(Color("969cd3"),dusk)
	cam.environment.ambient_light_energy=(.61 if gl else .507)-.147*dusk
	night_lamp.visible=dusk>.015
	night_lamp.light_energy=(3.45 if gl else 2.966)*dusk
	if quarter==next:
		if visitor:visitor.visible=not after_dark
		return
	quarter=next
	if visitor:visitor.free()
	visitor=preload("res://porch_bird.gd").new()
	add_child(visitor)
	visitor.create(1,quarter,int(day),compact)
	visitor.scale=Vector3.ONE*.99
	visitor.rotation.y=-1.044
	visitor.position=Vector3(1.115,.339,-2.273)
	visitor.visible=not after_dark

func _visit(t,on_sill):
	window.set_shader_parameter("t",t)
	if not visitor:return
	visitor.visible=on_sill and not after_dark
	if not visitor.visible:return
	visitor.time=t+.825
	var hop=maxf(0.,sin(fposmod(t,7.243)*10.21))*float(fposmod(t,7.243)<.313)
	var peck=maxf(0.,sin(t*1.4-.823))**12
	visitor.position.x=-.789 if recipe==1 else 1.115
	visitor.rotation.y=1.023 if recipe==1 else -1.044
	visitor.position.y=.339+hop*.082
	visitor._pose(0.,0.,0.,hop,peck)
