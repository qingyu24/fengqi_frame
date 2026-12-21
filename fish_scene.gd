extends Node3D
const Bank=preload("res://fish_scene_bank.gd")
const Geo=preload("res://cave_shapes.gd")
const Farmer=preload("res://player.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const CATCH_SECONDS=3.05
const COLORS=["36949f","d4774c","da9620","419794","568db5","924e7a","387fa9","c15177","3e6592"]
var actor=Farmer.new()
var sun=DirectionalLight3D.new()
var fill=DirectionalLight3D.new()
var lamp=OmniLight3D.new()
var camera=Camera3D.new()
var rod=Node3D.new()
var bobber=Node3D.new()
var env=Environment.new()
var base=StandardMaterial3D.new()
var luminous
var bank
var bank_group
var prize
var prize_index=-1
var rod_type=-1
var spot=-1
var phase=-1
var lite=false
var sky=GradientTexture2D.new()
var aura=GradientTexture2D.new()
const ORIGIN=Vector2(400,190)
const SPAN=Vector2(630,146)
var flex=ShaderMaterial.new()
var underwater=Shader.new()
var schools=[]
var fish_cache={}
var last_mark=Vector2.ZERO
var drift=Vector2.ZERO
var rod_flex=0.
var coil=Node3D.new()
var pressure=0.
var raining=false
var region=""
var scene_transform=Transform2D.IDENTITY
var ready_pose=1.
var fish_mouth=Vector3(.359,-.025,.044)
var float_at=Vector2(560,245)
var water_mark=Vector2.ZERO
var end_pos=Vector2.ZERO
var cast_age=0.
var was="idle"
var caught=0.
var flipped=false
var progress=0.
var tip=Vector3.ZERO

func setup(panel,small):
	lite=small
	base.vertex_color_use_as_albedo=true
	base.vertex_color_is_srgb=true
	base.roughness=.78
	base.metallic_specular=.24
	luminous=base.duplicate()
	luminous.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_WIDTH
	camera.size=Bank.W/Bank.SCALE
	camera.current=true
	camera.position=Vector3(0,Bank.SLOPE,sqrt(1.-Bank.SLOPE*Bank.SLOPE))*27.
	camera.look_at(Vector3.ZERO)
	camera.far=58.
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color.TRANSPARENT
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	camera.environment=env
	add_child(sun)
	sun.position=Vector3(-3.,6.,2.93)
	sun.look_at(Vector3.ZERO)
	sun.shadow_enabled=not lite
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=39.
	sun.shadow_bias=.07
	sun.shadow_normal_bias=1.47
	sun.shadow_opacity=.51
	add_child(fill)
	fill.position=Vector3(2.2,3.,-3.858)
	fill.look_at(Vector3.ZERO)
	fill.light_energy=.7
	add_child(lamp)
	lamp.position=Bank.p(161,404,1.98)
	lamp.omni_range=4.95
	lamp.light_color=Color("ffdc9d")
	var profile=panel.game.get("profile")
	if profile is Dictionary:actor.avatar_gender=profile.get("gender","女")
	elif panel.game.get("avatar_gender")=="男":actor.avatar_gender="男"
	actor.outfit=panel.game.story.get("look",{})
	add_child(actor)
	actor.farmer()
	actor.hero.position=Bank.p(213,354,.345)
	actor.body.rotation.y=.981
	add_child(rod)
	rod.add_child(coil)
	coil.position=Vector3(.235,-.061,.132)
	var handle=Geo.new(lite)
	handle.tube(Vector3(.024,.012,0),Vector3(.024,-.055,.043),.022,"552d26",1.,6)
	handle.pod(Vector3(.025,-.063,.045),Vector3.ONE*.048,"c96536")
	handle.bake(coil,base)
	flex.shader=Shader.new()
	flex.shader.code=FLEX
	underwater.code=SWIM
	add_child(bobber)
	var q=Geo.new(lite)
	q.pod(Vector3.ZERO,Vector3(.104,.146,.104),"fff8c0",Vector3.ZERO,14)
	q.tube(-Y*.032,Y*.072,.11,"f44426",.926,13)
	q.pod(Y*.075,Vector3(.087,.069,.087),"ef3c21",Vector3.ZERO,12)
	q.tube(Y*.072,Y*.233,.017,"43251b")
	q.pod(Y*.23,Vector3.ONE*.036,"ffdf47")
	q.tube(-Y*.203,-Y*.112,.017,"a84423")
	q.bake(bobber,base)
	var a=Gradient.new()
	a.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.53),Color(1,1,1,.168),Color(1,1,1,0)])
	a.offsets=PackedFloat32Array([0.,.22,.55,1.])
	aura.width=96
	aura.height=96
	aura.fill=GradientTexture2D.FILL_RADIAL
	aura.fill_from=Vector2(.5,.5)
	aura.fill_to=Vector2(1.,.5)
	aura.gradient=a
	sky.width=32
	sky.height=154
	sky.fill_to=Vector2(0,1)
	refresh(panel)
	step(panel,0.)

func refresh(panel):
	var hour=panel.game.clock
	var period=2 if hour>=18. or hour<5. else (1 if hour>=16.5 else 0)
	var gear=2 if panel._borrow() else panel.life.rod
	if rod_type!=gear:_make_rod(gear)
	var place=panel.location.get("name","")
	if spot==panel.spot and phase==period and region==place:return
	region=place
	raining=panel.game.day%5==4
	spot=panel.spot
	phase=period
	was="idle"
	if bank_group:
		remove_child(bank_group)
		bank_group.queue_free()
	bank_group=Node3D.new()
	add_child(bank_group)
	bank=Bank.new(bank_group,spot,phase,lite,base,luminous,panel.location,panel.game.day)
	env.ambient_light_color=Color(["fcecd7","f2bac3","92acde"][phase])
	env.ambient_light_energy=[.44,.43,.39][phase]+(.16 if raining else 0.)
	sun.light_color=Color(["fff3d2","ffbd73","8eb4fc"][phase])
	sun.light_energy=[.96,.97,.63][phase]*(.66 if raining else 1.)
	fill.light_color=Color(["cdf5ff","ffd9ac","a8dcfa"][phase])
	fill.light_energy=[.67,.69,.53][phase]
	var g=Gradient.new()
	var start=Color(["5ebde0","ea8e84","123467"][phase])
	g.colors=PackedColorArray([start,Color(["fff1bf","ffdd85","675884"][phase])])
	if raining:
		g.colors=PackedColorArray([start.darkened(.17),Color("b9d5d0") if phase!=2 else Color("39486c")])
	sky.gradient=g
	last_mark=Vector2.ZERO

func _make_rod(level):
	rod_type=level
	for node in rod.get_children():
		if node!=coil:node.queue_free()
	var g=Geo.new(lite)
	var color=["a6652a","36734f","286081"][level]
	var accent=["ecb252","f4cc81","a8ffee"][level]
	g.tube(-X*.21,X*.475,.052,"864727",.93,9)
	for z in [-.211,-.118,.134,.368,.455]:g.tube(X*z,X*(z+.043),.061,accent,.95)
	g.tube(Vector3(.235,-.061,-.03),Vector3(.235,-.061,.101),.117,"424356",1.,11)
	g.tube(Vector3(.235,-.061,.101),Vector3(.235,-.061,.133),.089,accent,.89,10)
	var prev=X*.421
	for i in range(1,14):
		var t=i/13.
		var next=Vector3(.42+2.42*t,-.305*t*t+.117*t,.032*t)
		var r=.042-.023*t
		g.tube(prev,next,r,color,.96,7)
		if i%3==1:
			g.tube(prev,prev.lerp(next,.22),r+.004,accent,.9,8)
			g.pod(prev-Y*.036,Vector3(.018,.038,.024),"5f422a")
		prev=next
	tip=prev
	g.pod(tip,Vector3.ONE*.037,accent)
	g.bake(rod,flex).extra_cull_margin=1.

func _make_fish(id):
	if prize and prize_index==id:return
	if prize:prize.queue_free()
	prize_index=id
	var g=Geo.new(lite)
	var c=Color(COLORS[id])
	var light=c.lightened(.64)
	var dark=c.darkened(.31)
	var fin="ffbc53" if id in [1,2,5,7,8] else c.darkened(.13)
	if id==5:
		g.pod(Vector3.ZERO,Vector3(.361,.214,.121),c)
		g.pod(Vector3(0,-.046,.04),Vector3(.348,.151,.091),light)
		for side in [-1,1]:
			g.pod(Vector3(-.094,.177*side,0),Vector3(.297,.121,.067),c,Vector3(0,0,-side*.718),12)
			g.tube(Vector3(-.175,.251*side,0),Vector3(-.379,.45*side,0),.113,c,.05)
		g.tube(-X*.293,Vector3(-.706,-.082,0),.028,dark,.62)
		g.tube(Vector3(-.69,-.082,0),Vector3(-.84,.066,0),.018,dark,.1)
	else:
		var h=[.143,.221,.248,.181,.247,.24,.18,.24,.179][id]
		g.pod(Vector3.ZERO,Vector3(.407,h,.14),c,Vector3.ZERO,18)
		g.pod(Vector3(.027,-h*.413,0),Vector3(.347,h*.664,.134),light,Vector3.ZERO,16)
		for s in [-1,1]:
			g.pod(Vector3(-.421,.072*s,0),Vector3(.148,.071,.037),fin,Vector3(0,0,-.58*s),10)
			g.tube(Vector3(-.381,.07*s,0),Vector3(-.596,.18*s,.027),.059,fin,.012)
		g.pod(Vector3(-.084,h*.78,0),Vector3(.174,.09,.029),dark,Vector3(0,0,-.456),10)
		g.pod(Vector3(-.042,-.094,.129),Vector3(.107,.054,.029),fin,Vector3(0,0,.41))
		if id in [3,6]:
			for j in 2:g.pod(Vector3(-.093,.016+j*.061,.127-j*.009),Vector3(.173,.012,.009),light)
		if id in [1,4,7]:
			for j in 3:g.pod(Vector3(-.187+.121*j,.088,.12),Vector3(.03,.089,.018),dark,Vector3(0,0,-.24))
	if id in [2,5,7,8]:
		for i in 7:
			g.pod(Vector3(-.223+.083*(i%4),.109-.067*(i/4),.128),Vector3.ONE*.018,"ffe392",Vector3.ZERO,7)
	var eye=Vector3(.255,.047,.119)
	g.pod(eye,Vector3(.069,.071,.025),"fff5d0")
	g.pod(eye+Z*.019+X*.006,Vector3(.047,.054,.022),"102b36")
	g.pod(eye+Vector3(.008,.025,.039),Vector3.ONE*.014,"ffffff")
	g.pod(Vector3(.364,-.033,.044),Vector3(.046,.02,.058),"feaf89")
	prize=g.bake(self,base)

func _animate_actor(d,t,loading,cast,hook,catching,draw_in,pull,aim):
	actor.motion(d,t,false)
	var breathe=sin(t*2.8)
	var pump=sin(t*11.)*draw_in
	var lean=.165*pull-.039*pump
	var bend=.196*cast-.287*loading-.21*catching+.051*hook-lean
	var twist=.19*loading-.108*cast+.107*catching
	actor._pose(actor.chest,bend,twist,.016*breathe)
	actor._pose(actor.head,-.233+.137*cast-.192*catching,-.183+.047*sin(t*.78)+(.5-aim.y)*.27,.024*breathe)
	var grip=-.924-.052*breathe-.734*loading+.321*cast-.282*catching-.133*hook-.066*pump
	actor._pose(actor.arms[1][0],grip,-.245,.205)
	actor._pose(actor.arms[1][1],-.357+.087*cast)
	actor._pose(actor.arms[0][0],-.757-.566*hook-.662*catching-.639*loading-.107*pump,.526,-.187)
	actor._pose(actor.arms[0][1],-.51-.144*sin(t*8.)*hook+.125*pump)
	for i in 2:
		actor._pose(actor.legs[i][0],.17*lean-.15*cast,-.15+i*.305,.048*(i*2-1))
		actor._pose(actor.legs[i][1],.241*cast+.184*pull)
	var hand=actor.pilot.global_transform*actor.pilot.get_bone_global_pose(actor.arms[1][2])
	# Tip flex uses the same cubic displacement as the rod vertex shader.
	# Keep the line attached to the final guide even as the rod bends.
	var tilt=.48+.038*breathe+.521*loading-.4*cast-.127*hook+.451*catching+.299*pull-.05*pump
	tilt+=ready_pose*.678
	var depth=lerpf(clampf((.56-aim.y)*.44,-.28,.28),.463,ready_pose)
	rod.transform=Transform3D(Basis(Y,depth)*Basis(Z,tilt),hand.origin)
	rod_flex=lerpf(rod_flex,clampf(.18*hook+.865*pull-.15*loading+.17*cast,-.19,1.),1.-exp(-d*12.))
	flex.set_shader_parameter("load_factor",rod_flex)
	coil.rotation.z-=d*(draw_in*13.-pull*4.)
	var offset=Vector3(-.181*rod_flex*rod_flex,-.73*rod_flex,0)
	end_pos=Bank.screen(rod.transform*(tip+offset))

# Shared meshes for a school's moving silhouettes. Each individual has its own
# swimming phase; only changes to species allocate a new geometry, once.
func _fish_mesh(id):
	if fish_cache.has(id):return fish_cache[id]
	var g=Geo.new(true)
	var tone=Color(COLORS[id]).darkened(.31)
	var fins=Color("d18436") if id in [1,2,5,7,8] else tone.darkened(.21)
	var h=[.085,.129,.142,.112,.153,.084,.116,.135,.095][id]
	var w=.307 if id!=5 else .255
	g.pod(Vector3.ZERO,Vector3(w,h,.136),tone,Vector3.ZERO,12)
	g.pod(Vector3(.017,-h*.398,0),Vector3(w*.92,h*.668,.125),tone.lightened(.29))
	# Ray's wings lie horizontally, not in the plane of the tail.
	for side in [-1.,1.]:
		if id==5:
			g.pod(Vector3(-.054,0,.172*side),Vector3(.229,.044,.198),tone,Vector3(0,.722*side,0))
			g.tube(Vector3(-.158,0,.27*side),Vector3(-.331,.037,.419*side),.076,tone,.031,6)
		else:
			g.pod(Vector3(-.332,.061*side,0),Vector3(.157,.056,.035),fins,Vector3(0.,0.,-.539*side),8)
			g.tube(Vector3(-.295,.051*side,0),Vector3(-.495,.159*side,0),.062,fins,.08,6)
			g.pod(Vector3(-.031,-h*.21,.11*side),Vector3(.116,.027,.072),fins,Vector3(-.42*side,.55*side,0))
		g.pod(Vector3(.187,.035,.102*side),Vector3.ONE*.028,"ffe898",Vector3.ZERO,7)
		g.pod(Vector3(.197,.04,.118*side),Vector3.ONE*.018,"162938",Vector3.ZERO,7)
	if id==5:
		g.tube(-X*.152,-X*.665,.024,tone,.209,6)
	else:
		g.pod(Vector3(-.07,h*.81,0),Vector3(.133,.068,.022),tone,Vector3(0,0,-.48),8)
		if id in [1,4,7]:
			for j in 3:g.pod(Vector3(-.136+.109*j,.03,0),Vector3(.028,h*.864,.139),tone.darkened(.43),Vector3(0,0,-.24),8)
		if id in [2,3,6]:
			g.pod(Vector3(-.012,.049,.0),Vector3(.178,.012,.138),"fff3ae",Vector3.ZERO,8)
		if id==8:
			for j in 4:g.pod(Vector3(-.179+.085*j,.067,0),Vector3(.012,.018,.121),"fff1ab",Vector3.ZERO,6)
	var mesh=g.bake(self,base,false)
	fish_cache[id]=mesh.mesh
	remove_child(mesh)
	mesh.free()
	return fish_cache[id]

func _swim(panel,d):
	var s=panel.sport
	var t=panel.elapsed
	while schools.size()<s.schools.size():
		var n=MeshInstance3D.new()
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.material_override=ShaderMaterial.new()
		n.material_override.shader=underwater
		n.extra_cull_margin=.32
		add_child(n)
		schools.append(n)
	for i in schools.size():
		var fish=schools[i]
		fish.visible=i<s.schools.size() and not (i==s.target and panel.phase=="landed")
		if not fish.visible:continue
		var row=s.schools[i]
		var busy=i==s.target and panel.phase in ["fight","bite"]
		var id=int(row.species)
		var resource=_fish_mesh(id)
		var heading=0. if row.face>=0. else PI
		var scale_factor=clampf(row["size"],.75,1.4)
		if fish.mesh!=resource:
			fish.mesh=resource
			fish.rotation.y=heading
		fish.material_override.set_shader_parameter("dusk",float(phase)*.5)
		var where=ORIGIN+SPAN*row.pos
		# Lift an active fish to the surface. Depth compensation keeps its
		# orthographic centre at the actual hit point selected by the player.
		var depth=(-.065 if busy else -.291+.041*cos(t*2.19+i))*scale_factor
		var yaw=lerp_angle(fish.rotation.y,heading,1.-exp(-d*14.))
		fish.rotation=Vector3(.11*sin(i+t*3.),yaw,(.177 if busy else .069)*sin(i+t*3.97))
		fish.position=Bank.p(where.x,where.y+depth*Bank.HEIGHT,depth)
		fish.scale=Vector3.ONE*scale_factor
		var cadence=t*5.6+i*1.59
		if busy:cadence+=t*(12. if s.rush else 4.7)
		fish.material_override.set_shader_parameter("pulse",cadence)

func step(panel,d):
	refresh(panel)
	var t=panel.elapsed
	bank.tick(t)
	lamp.light_energy=[.39,1.16,2.176][phase]+.077*cos(t*4.7)
	var action=panel.phase
	var s=panel.sport
	if action=="wait" and was!="wait":cast_age=0.
	if action=="bite" and was!="bite":cast_age=maxf(cast_age,.676)
	cast_age+=d
	was=action
	var loading=sin(PI*clampf(cast_age/.291,0.,1.)) if action=="wait" else 0.
	var cast=sin(PI*clampf((cast_age-.191)/.491,0.,1.)) if action=="wait" else 0.
	var hooked=0.
	var wind=0.
	var pull=0.
	if action=="bite":hooked=.697+.296*sin(panel.bob*12.)
	elif action=="wait":hooked=s.nibble*.327
	elif action=="fight":
		wind=1. if s.reeling else 0.
		pull=.178+.71*s.stress
		if s.rush:pull+=.187
		hooked=.41+.27*sin(t*(18. if s.rush else 8.))
	caught=panel.trophy
	var lifted=0.
	if caught>0.:
		progress=clampf((CATCH_SECONDS-caught)/.677,0.,1.)
		lifted=sin(PI*.75*progress)*smoothstep(0.,.38,caught)
	pressure=lerpf(pressure,pull,1.-exp(-d*12.))
	if action=="idle" and caught<=0.:
		ready_pose=lerpf(ready_pose,1.,1.-exp(-d*12.))
	elif action=="wait":
		ready_pose=minf(ready_pose,1.-smoothstep(0.,.14,cast_age))
	else:ready_pose=0.
	_animate_actor(d,t,loading,cast,hooked,lifted,wind,pressure,s.aim)
	water_mark=ORIGIN+SPAN*s.aim
	if last_mark==Vector2.ZERO:last_mark=water_mark
	if d>.0001:drift=drift.lerp(((water_mark-last_mark)/d).limit_length(250.),1.-exp(-d*10.))
	last_mark=water_mark
	var resting=end_pos+Vector2(4+9*sin(t*2.07),56.+4*sin(t*1.5))
	var water_pos=water_mark+Vector2(0,-6.+1.62*cos(t*3.416))
	float_at=resting
	flipped=false
	if prize:prize.visible=false
	if action=="wait":
		var u=clampf((cast_age-.195)/.453,0.,1.)
		float_at=resting.lerp(water_pos+Vector2(0,7.*s.nibble),u)-Vector2(0,74.*sin(PI*u))
	elif action=="bite":
		float_at=water_pos+Vector2(3.2*sin(panel.bob*8.78),10.3+sin(panel.bob*11.8)*4.1)
	elif action=="fight":
		float_at=water_pos+Vector2(-drift.x*.04,6.7+sin(t*17.)*4.8)
	elif caught>0.:
		_make_fish(panel.last_species)
		prize.visible=true
		var u=progress
		var dest=Vector2(448+5.*sin(t*2.),236+5.*cos(t*4.1))
		var fx=water_mark.lerp(dest,1.-(1.-u)*(1.-u))-Vector2(0,118.*sin(PI*u))
		var drop=1.-smoothstep(.02,.58,caught)
		if panel.life.release:
			fx=fx.lerp(water_mark,drop)-Vector2(0,57.*sin(PI*drop))
		else:fx=fx.lerp(Vector2(194,285),drop)
		flipped=drop>.976
		var zoom=(1.08+.46*u)*(1.-.91*drop)
		prize.scale=Vector3.ONE*zoom
		prize.position=Bank.p(fx.x,345.,(345.-fx.y)/Bank.HEIGHT)
		prize.rotation=Vector3(-.296,.091*sin(t*4.6),.224+.247*sin(t*9.6))
		float_at=Bank.screen(prize.transform*fish_mouth)-Vector2(0,36)
	bobber.visible=not flipped
	var base_y=maxf(water_mark.y,float_at.y+8.) if caught>0. or action=="idle" else water_mark.y
	bobber.position=Bank.p(float_at.x,base_y,(base_y-float_at.y)/Bank.HEIGHT)
	bobber.rotation.z=sin(t*4.)*.095+hooked*.21-cast*.52
	if action=="fight":bobber.rotation.z+=drift.x*.0021
	_swim(panel,d)

func _glow(p,v,r,color,power):
	p.draw_texture_rect(aura,Rect2(v-Vector2.ONE*r,Vector2.ONE*r*2.),false,Color(color,power))

func _ripples(p,v,t,energy):
	var color=Color("fff8c7") if phase!=2 else Color("9fe8fa")
	p.draw_set_transform_matrix(scene_transform*Transform2D(0,Vector2(1.,.346),0,v))
	for i in (2 if lite else 3):
		var u=fposmod(t*.74+float(i)/(2. if lite else 3.),1.)
		p.draw_arc(Vector2.ZERO,11+u*59.*energy,.293+i*2.,5.74+i*2.,27,Color(color,.84*(1.-u)),1.54+energy,true)
	p.draw_set_transform_matrix(scene_transform)

func _splash(p,mark,t,power):
	for i in (6 if lite else 9):
		var u=fposmod(t*1.52+i*.371,1.)
		var v=mark+Vector2((i-3.)*(4.+u*7.),7.+u*8.-sin(u*PI)*(16.+i%3*4.)*power)
		p._dot(v.x,v.y,(1.95+power)*(1.-u)+.7,Color("e2fff7"))
	_ripples(p,mark,t*1.522,power)

func _aim(p,mark,t):
	var pulse=sin(t*3.9)
	# A broken trajectory indicates aim. Only the solid line is actually taut.
	var start=Bank.screen(bobber.transform*(Y*.23))
	var distance=start.distance_to(mark)
	var segments=clampi(roundi(distance/24.),4,24)
	for i in range(1,segments):
		var f=float(i)/segments
		var v=start.lerp(mark,f)-Vector2(0,minf(89.,distance*.28)*sin(PI*f))
		if v.distance_to(mark)<44.:continue
		p.draw_circle(v,2.03,Color("fffad2c8"))
	p.draw_set_transform_matrix(scene_transform*Transform2D(0,Vector2(1.,.619),0,mark))
	var r=32.+2.*pulse
	p.draw_arc(Vector2.ZERO,r,0.,TAU,42,Color("0f434775"),6.,true)
	for i in 4:
		var a=i*PI*.5+.13
		p.draw_arc(Vector2.ZERO,r,a,a+1.31,10,Color("ffef98"),3.3,true)
		var v=Vector2.from_angle(a-.13)
		p.draw_line(v*(r-8.),v*(r+8.),Color("fffce7"),3.,true)
	p.draw_set_transform_matrix(scene_transform)
	p.draw_circle(mark,5.,Color("124c45"))
	p.draw_circle(mark,3.54,Color("ffdf62"))

func _sky(p,t):
	p.draw_texture_rect(sky,Rect2(0,0,Bank.W,164),false)
	var hot=Vector2(739.,62.)
	if not raining:
		_glow(p,hot,78,Color("fff4a3"),.714)
		p.draw_circle(hot,23.,Color("ffffcc"),true,-1.,true)
	else:
		for i in 8:
			var u=106.+129.*i+8.*sin(t*.124+i)
			var v=24.+14.*sin(i*2.3)
			var c=Color("bacad7") if phase!=2 else Color("263962")
			p._oval(u,v,92.+13.*sin(i*3.5),19.+7.*cos(i*1.7),c)
			p._oval(u+43.,v+9.,41.,18.,c)
			p._oval(u-22.,v-13.,49.,17.,c)
		return
	if phase==2:
		for i in 39:
			var v=Vector2(23+(i*149)%1091,14+(i*87)%105)
			p.draw_circle(v,1.+i%2*.4,Color(1.,.918,.71,.56+.34*sin(t*1.7+i)))
	else:
		for i in 5:
			var n=Vector2(101.+i*225.+21*sin(t*.081+i),47.+25.*sin(i*3.8))
			for j in 5:
				p._oval(n.x+j*18.-38.,n.y+3.*sin(j),18.+j%3*6.,7.+j%3*5.,Color("fff9dfb4"))
		for i in 3:
			var b=Vector2(fposmod(343.+t*29.+i*32.,1320.)-64.,26.+10.*sin(t*.71+i*2.))
			for side in [-1.,1.]:
				var wing=b+Vector2(side*9.,-4.+3.7*cos(t*4.91-i))
				p.draw_polyline(PackedVector2Array([b,b.lerp(wing,.57)-Vector2(0,1.7),wing]),Color("235167a1"),2.1,true)

func _ambient(p,t):
	if phase>0:
		for v in bank.bulbs:_glow(p,v,19.+5*sin(t*3.+v.x),Color("ffad49"),.566)
		if spot==2:
			var beacon=bank.bulbs[1]
			var end=Vector2(487,142.+19.*sin(t*1.45))
			p.draw_colored_polygon(PackedVector2Array([beacon,end-Vector2(0,27),end+Vector2(0,27)]),Color("fffaba42"))
	if raining:
		# Staggered drops and expanding impact rings over the water, not the banks.
		for j in (24 if lite else 48):
			var u=fposmod(j*.633+t*1.79,1.)
			var v=Vector2(60.+(j*143)%1024-39.*u,u*(174.+(j*73)%163))
			p.draw_line(v,v+Vector2(-2.,12.),Color(.93,.99,1.,.44*sin(PI*u)),1.4,true)
		for j in (5 if lite else 9):
			var u=fposmod(t*1.4+j*.44,1.)
			var v=Vector2(385.+(j*143)%627,212.+(j*61)%136)
			p.draw_set_transform_matrix(scene_transform*Transform2D(0,Vector2(1.,.31),.0,v))
			p.draw_arc(Vector2.ZERO,3.+u*19.,.3,5.98,17,Color(.88,1.,.99,.61*(1.-u)),1.91,true)
		p.draw_set_transform_matrix(scene_transform)
	for j in (0 if raining else (13 if lite else 21)):
		var f=fposmod(j*.315+t*.144,1.)
		var v=Vector2(372+(j*119)%674+14*sin(t*.66+j),175+(j*83)%185+7*cos(t*1.067+j))
		if phase==2:
			_glow(p,v,11.,Color("ffeb86"),.339*sin(PI*f))
			p._dot(v.x,v.y,1.7,Color(1.,.91,.38,sin(PI*f)))
		elif f>.3 and f<.57:
			p._spark(v.x,v.y)
	if spot==0 or bank.fallen:
		for j in (4 if lite else 8):
			var a=j*2.188+t*.799
			var v=Vector2(1030.-fposmod(t*17.+j*389.,666.),203.+(j*79)%149+4.*sin(a))
			p._leaf(v.x,v.y,.71*sin(a)-.23,10.+3.*sin(a),Color(["ffc6aa","bec961","ffa239","eef4d9"][bank.season]))
	for j in p.sport.schools.size():
		if p.phase=="landed" and j==p.sport.target:continue
		var row=p.sport.schools[j]
		var v=ORIGIN+row.pos*SPAN
		# Two short trails of air around each swimming fish.
		for n in 2:
			var f=fposmod(t*1.1+j*.387+n*.33,1.)
			var a=v-Vector2(row.face*(19.+16.*f),f*14.+n*4.)
			p.draw_arc(a,1.+2.1*f,0.,TAU,9,Color(.85,1.,.99,.55*(1.-f)),1.13,true)

func _line(p,t):
	var start=end_pos
	var end=Bank.screen(bobber.transform*(Y*.232))
	var pts=PackedVector2Array()
	var fight=p.phase=="fight"
	var tension=p.sport.stress if fight else (.765 if p.phase=="bite" else .0)
	var slack=lerpf(minf(17.,start.distance_to(end)*.17),1.1,tension)
	for i in 19:
		var f=i/18.
		var q=start.lerp(end,f)+Vector2(sin(t*1.217)*4,slack)*sin(f*PI)
		pts.append(q)
	if caught>0.:
		var mouth=Bank.screen(prize.transform*fish_mouth)
		p.draw_line(float_at+Vector2(0,9),mouth,Color("fff7bf"),1.35,true)
	var c=Color("fff9d5")
	if fight:
		if p.sport.stress>.75:c=Color("ff694b")
		elif p.sport.rush or p.sport.warning:c=Color("ffbe5b")
		elif p.sport.reeling:c=Color("a7ffcf")
	p.draw_polyline(pts,Color("16384477"),4. if fight else 3.,true)
	p.draw_polyline(pts,c,2.27 if fight else 1.55,true)
	if fight and (p.sport.reeling or p.sport.rush):
		for j in 3:
			var u=fposmod(t*(.83 if p.sport.rush else -.83)+j*.3333,1.)
			var a=u*17.99
			var q=pts[int(a)].lerp(pts[int(a)+1],a-int(a))
			p.draw_circle(q,2.95,c)

func paint(panel,rect,texture):
	var t=panel.elapsed
	scene_transform=Transform2D(0.,rect.size/Vector2(Bank.W,Bank.H),0.,rect.position)
	panel.draw_set_transform_matrix(scene_transform)
	_sky(panel,t)
	panel.draw_texture_rect(texture,Rect2(0,0,Bank.W,Bank.H),false)
	_ambient(panel,t)
	var s=panel.sport
	var mark=ORIGIN+s.aim*SPAN
	if panel.phase=="idle" and caught<=0.:
		# Bait hangs below the float until the cast. Its colors match the HUD.
		var anchor=Bank.screen(bobber.transform*(-Y*.191))
		var lure=anchor+Vector2(4.*sin(t*3.),17.)
		panel.draw_line(anchor,lure,Color("fff3c9"),1.25,true)
		var ring=Color("255452")
		if s.bait==0:
			panel._dot(lure.x,lure.y,4.87,ring)
			panel._dot(lure.x,lure.y,3.23,Color("f5b050"))
			panel._leaf(lure.x+2,lure.y-2,-.61,5.7,Color("9be765"))
		elif s.bait==1:
			for n in 5:
				var v=lure+Vector2.from_angle(-2.55+n*.91)*4.3
				panel._dot(v.x,v.y,3.5-n*.29,Color("ff9f59") if n%2==0 else Color("dc5033"))
			panel._dot(lure.x-5,lure.y-3,1.14,ring)
		else:
			panel._stroke(lure.x+3,lure.y-4,lure.x-3,lure.y+4,7.,Color("28949f"))
			panel._stroke(lure.x+2,lure.y-3,lure.x-3,lure.y+4,2.57,Color("dcffff"))
			panel._dot(lure.x-4,lure.y+6,2.48,Color("f36c36"))
		_aim(panel,mark,t)
	elif panel.phase=="fight":
		var rush=s.rush or s.stress>.75
		if rush or s.warning:
			# Telegraph the impulse at the hook before the fish dashes.
			var c=Color("ff9a56") if s.stress<=.75 else Color("ff6746")
			for j in 3:
				var a=Vector2.from_angle(-PI*.5+(j-1)*.51)
				var start=mark+a*(24.+3.*sin(t*16.))
				panel.draw_line(start,start+a*12.,Color("4e3937ba"),6.,true)
				panel.draw_line(start,start+a*12.,c,3.8,true)
		var a=drift.normalized()
		if drift.length()>34.:
			for side in [-1.,1.]:
				var v=mark-a*(30.+drift.length()*.117)+a.orthogonal()*side*13.
				panel.draw_line(mark,v,Color("dbfff6c4"),1.82,true)
		_splash(panel,mark,t,1.45 if rush else .79)
	elif panel.phase=="wait" and cast_age>.62:
		_ripples(panel,mark,t,.68+.47*s.nibble)
		if cast_age<.899:_splash(panel,mark,t,1.)
		if s.nibble>.12:
			for side in [-1.,1.]:
				var v=mark+Vector2(18.*side,-15.)
				panel.draw_line(v,v+Vector2(9.*side,-6.)*s.nibble,Color("fff5cc"),2.3,true)
	if caught>0. and progress<1.:_ripples(panel,mark,t*2.,1.2)
	if not flipped:_line(panel,t)
	if panel.phase=="bite":
		_splash(panel,mark,t,1.23)
		var v=mark-Vector2(0,63.+sin(t*8.)*3.)
		_glow(panel,v,49.,panel.COIN,.61)
		panel._dot(v.x,v.y,23.,panel.BAY)
		panel._dot(v.x,v.y,20.,Color("ffca52"))
		panel._text(v.x-21,v.y,42,"!",29,panel.BAY,true,true)
	if caught>0. and not flipped:
		var v=Bank.screen(prize.position)
		for i in 7:
			var a=i*TAU/7.+t*.484
			var q=v+Vector2(cos(a)*72.,sin(a)*47.)
			if q.y>13 and q.y<Bank.H-9:panel._spark(q.x,q.y)
	panel.draw_set_transform_matrix(Transform2D.IDENTITY)

const FLEX="""
shader_type spatial;
uniform float load_factor;
void vertex() {
	float u=clamp((VERTEX.x-.42)/2.42,0.,1.);
	VERTEX.xy-=vec2(.181*load_factor*load_factor*u*u*u,.73*load_factor*u*u);
}
void fragment() {
	ALBEDO=OUTPUT_IS_SRGB?COLOR.rgb:pow(COLOR.rgb,vec3(2.2));
	ROUGHNESS=.62;
}
"""

const SWIM="""
shader_type spatial;
uniform float pulse;
uniform float dusk;
void vertex() {
	float u=1.-smoothstep(-.61,.23,VERTEX.x);
	VERTEX.z+=sin(pulse+VERTEX.x*7.5)*u*u*.164;
	VERTEX.y+=.064*sin(pulse+VERTEX.z*5.)*smoothstep(.16,.43,abs(VERTEX.z));
}
void fragment() {
	vec3 albedo=OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	ALBEDO=albedo*vec3(.84,.967,1.);
	float rim=1.-max(0.,dot(NORMAL,VIEW));
	vec3 sheen=mix(vec3(.13,.72,.9),vec3(.53,.93,.86),dusk);
	EMISSION=sheen*(OUTPUT_IS_SRGB?.8:.47)*dusk*(.061+.81*rim*rim);
	ROUGHNESS=.32;
}
"""
