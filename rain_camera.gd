extends RefCounted
const S=preload("res://rain_score.gd")
const Voice=preload("res://rain_voice.gd")
var g
var origin
var dest
var focus
var zoom
var blur
var far_begin
var far_fade
var near_clip
var near_blur
var gone=[]
var boxes=[]
var root
var lights=[]
var kind=-1
var age=0.

func start(game,i):
	g=game
	kind=i
	origin=g.cam.transform
	near_clip=g.cam.near
	blur=g.attributes.dof_blur_amount
	far_begin=g.attributes.dof_blur_far_distance
	far_fade=g.attributes.dof_blur_far_transition
	near_blur=g.attributes.dof_blur_near_enabled
	for node in [g.hero,g.get_node_or_null("GardenWeather"),g.cursor]+g.bay.residents.all.map(func(n):return n.actor):
		if is_instance_valid(node) and node.visible:
			gone.append(node)
			node.hide()
	root=g.group(g)
	var pitch=.401
	var light=OmniLight3D.new()
	root.add_child(light)
	light.light_color=Color("ffe8bf")
	light.omni_range=3.75
	light.light_energy=1.1+.6*smoothstep(16.,20.,g.clock)
	var offset=Vector3(0.,sin(pitch),cos(pitch))
	if kind==3:
		_build_home()
		zoom=7.8
		focus=root.position+Vector3(0,-.44,.34)
		light.position=Vector3(-.2,2.,1.2)
	else:
		var voice=g.bay.rain.props[i]
		boxes.append(voice)
		root.position=voice.global_position
		focus=root.position+Vector3(.841,.967,.115)
		zoom=5.32
		light.position=Vector3(-.81,1.91,1.41)
	dest=Transform3D(Basis.looking_at(-offset),focus+zoom*offset)
	g.attributes.dof_blur_far_distance=zoom+.71
	g.attributes.dof_blur_far_transition=2.52
	g.attributes.dof_blur_near_enabled=false
	g.attributes.dof_blur_amount=.195

func _build_home():
	root.position=Vector3(-3.824,.74,-.413)
	var fixed=g.group(root)
	for j in 4:
		g.box(fixed,0,-.054,-.401+.274*j,4.97,.10,.265,["b46f3e","ac673d","b97547","c8804d"][j])
	g.box(fixed,0,-.171,0,4.76,.192,.95,"7e3f24")
	g.box(fixed,0,-.178,.49,4.72,.021,.034,"ffcf7f")
	for side in [-1,1]:
		for z in [-.36,.36]:g.box(fixed,2.17*side,-.377,z,.174,.61,.187,"82452c")
	for i in 3:
		var x=(i-1)*1.491
		var color=S.COLORS[i] if S.earned(g,i) else "a89677"
		g.box(fixed,x,.018,.013,1.423,.032,1.063,color)
		for a in 10:
			g.box(fixed,x-.643+.144*a,-.059,.564,.094,.124,.027,color)
			g.box(fixed,x-.643+.144*a,-.126,.565,.092,.017,.029,"ffe6ac")
		if S.earned(g,i):
			var v=Voice.new()
			v.raining=S.wet(g)
			root.add_child(v)
			v.position=Vector3(x,.041,0.)
			v.scale=Vector3.ONE*.498
			v.build(i,g.compact or g.light_mode)
			boxes.append(v)
		else:
			g.box(fixed,x,.074,0,.82,.082,.46,"b67c46")
			g.box(fixed,x,.119,0,.694,.013,.38,"fee0a6")
			g.ball(fixed,x,.159,.031,.098,.033,.076,"619498")
			boxes.append(null)
	g.batch(fixed)

func ping(i,strength=1.):
	var v=boxes[i if kind==3 else 0]
	if is_instance_valid(v):v.ping(strength)

func step(dt):
	age+=dt
	var target=dest
	target.origin.x+=sin(age*.73)*.029
	g.cam.near=lerpf(near_clip,zoom-1.32,smoothstep(.0,.423,age))
	g.cam.transform=origin.interpolate_with(target,smoothstep(.0,.423,age))
	for v in boxes:
		if is_instance_valid(v):v.step(dt)

func finish():
	if not is_instance_valid(g) or not is_instance_valid(root):return
	root.hide()
	root.queue_free()
	g.cam.transform=origin
	g.cam.near=near_clip
	g.attributes.dof_blur_amount=blur
	g.attributes.dof_blur_far_distance=far_begin
	g.attributes.dof_blur_far_transition=far_fade
	g.attributes.dof_blur_near_enabled=near_blur
	for node in gone:
		if is_instance_valid(node):node.show()
	gone=[]
