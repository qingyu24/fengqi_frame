extends Node3D
## Outdoor shoal, anchored to the active bank in world coordinates.
## One mesh per fish. All wakes, spray and ripples share one transparent batch.
const GEO=preload("res://cave_shapes.gd")
const SWIM=preload("res://bank_fish.gdshader")
const FOAM=preload("res://bank_foam.gdshader")
const COLOURS=["36949f","d4774c","da9620","419794","568db5","924e7a","387fa9","c15177","3e6592"]
const FINS=["75be8a","ff8045","f18f24","366c81","30769d","ffbf74","2079a3","fc7762","5aafe4"]
const THICK=[.098,.141,.148,.107,.143,.082,.115,.141,.104]
const HEIGHT=[.081,.153,.158,.115,.141,.084,.113,.149,.099]
const UP=Vector3.UP
const RIGHT=Vector3.RIGHT
const ORIGIN=Vector3.ZERO
const RING_LIFE=.865
const RINGS=8
const BURSTS=3
const MAX_DROPS=10
static var models={}
var fish=[]
var batch:MultiMesh
var ripples=[]
var sprays=[]
var drops=MAX_DROPS
var index=0
var splash_index=0
var count=0
var age=0.
var ripple_at=0.
var spray_at=0.
var last_phase=""
var last_mark=Vector3.INF
var tapped=Vector3.INF
var last_nibble=0.
var last_rush=false
var wet=false
var was_splash=false
var caught=-1
var space=1.

func setup(panel):
	if batch:return
	drops=6 if panel.game.compact else MAX_DROPS
	# The same shoal can inhabit a metre-wide creek or open sea.
	var field=get_parent().get("field") if get_parent()!=null else null
	if field is RefCounted and field.get("patch") is Rect2:
		var span=field.patch.size
		space=clampf(minf(span.x*.387,span.y*.607),.54,1.)
	batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	var sheet=PlaneMesh.new()
	sheet.size=Vector2(2.,2.)
	batch.mesh=sheet
	batch.instance_count=6+RINGS+BURSTS*drops
	batch.visible_instance_count=0
	var foam=MultiMeshInstance3D.new()
	foam.multimesh=batch
	foam.material_override=ShaderMaterial.new()
	foam.material_override.shader=FOAM
	foam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(foam)
	for i in RINGS:ripples.append({"start":-9.,"p":ORIGIN,"size":0.,"alpha":0.})
	for i in BURSTS:sprays.append({"start":-9.,"p":ORIGIN,"size":0.,"twist":0.})
	for i in 3:
		var node=MeshInstance3D.new()
		node.material_override=ShaderMaterial.new()
		node.material_override.shader=SWIM
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin=.26
		node.visible=false
		add_child(node)
		fish.append({"node":node,"id":-1,"last":Vector3.INF,"yaw":0.,"tail":2.34*i,"burst":0.,"speed":0.,"rise":1.})

# The body narrows at the caudal peduncle, with a distinct flattened ray body.
# All parts share one deforming local X axis. Positive X points at the snout.
func _mesh(id,carrier):
	if models.has(id):return models[id]
	var g=GEO.new(true)
	var base=Color(COLOURS[id])
	var dorsal=base.darkened(.32)
	var belly=base.lightened(.58)
	var fin=Color(FINS[id])
	var h=HEIGHT[id]
	var w=THICK[id]
	if id==5:
		g.pod(ORIGIN,Vector3(.28,.091,.222),base,ORIGIN,14)
		g.pod(Vector3(0,.029,0),Vector3(.175,.082,.081),dorsal)
		for side in [-1.,1.]:
			# Broad flexible pectoral wings with tapered golden edges.
			g.pod(Vector3(-.045,0,.193*side),Vector3(.227,.064,.173),base,Vector3(0,-side*.56,0),12)
			g.tube(Vector3(-.158,0,.27*side),Vector3(-.329,.03,.436*side),.078,base,.018,8)
			g.tube(Vector3(-.296,.031,.418*side),Vector3(-.343,.036,.448*side),.018,fin,.01,6)
			for j in 4:
				var q=Vector3(.122-.089*j,.075-.007*j,(.116+.049*j)*side)
				g.pod(q,Vector3(.024,.013,.024),"ffdc91")
		g.tube(Vector3(-.139,0,0),Vector3(-.516,.004,0),.037,dorsal,.37,7)
		g.tube(Vector3(-.516,.004,0),Vector3(-.707,.028,0),.014,fin,.085,6)
	else:
		g.pod(ORIGIN,Vector3(.31,h,w),base,ORIGIN,16)
		g.pod(Vector3(.015,-.33*h,0),Vector3(.271,.704*h,w*.93),belly,ORIGIN,12)
		g.tube(Vector3(-.2,0,0),Vector3(-.366,0,0),.71*w,base,.37)
		g.pod(Vector3(-.055,.84*h,0),Vector3(.141,.031,.059),dorsal,Vector3(0,0,-.064),10)
		g.pod(Vector3(-.079,1.02*h,0),Vector3(.125,.055,.012),fin,Vector3(0,0,-.21),9)
		for side in [-1.,1.]:
			var tail=Vector3(-.513,.077*side,.133*side)
			g.tube(Vector3(-.333,0.,0.),tail,.047,fin,.07,7)
			g.pod(Vector3(-.387,.028*side,.047*side),Vector3(.116,.042,.043),fin,Vector3(0,.596*side,-.37*side),10)
			g.pod(Vector3(.012,-.015,(w+.04)*side),Vector3(.105,.025,.046),fin,Vector3(.21*side,.58*side,0))
			if id in [0,2,3,6]:
				var stripe="ffd353" if id==2 else "eaffd3"
				g.pod(Vector3(.002,h*.684,w*.703*side),Vector3(.229,.013,.017),stripe,ORIGIN,10)
			if id==2:
				g.tube(Vector3(.279,0.,.044*side),Vector3(.342,-.065,.116*side),.012,fin,.09,5)
			if id in [1,4,7]:
				for j in 3:
					var z=side*w*(.576+j*.073)
					var tone=Color("8fe9ff") if id==4 else dorsal
					g.pod(Vector3(-.171+j*.103,h*.66,z),Vector3(.021,.033,w*.329),tone,Vector3(side*.77,side*.37,0))
			if id==8:
				for j in 4:
					g.pod(Vector3(-.152+.092*j,.078,(.056+j*.004)*side),Vector3(.021,.016,.021),"f5ffc1")
	for side in [-1.,1.]:
		var eye=Vector3(.195,h*.53,w*.57*side)
		if id==5:eye=Vector3(.147,.073,.064*side)
		g.pod(eye,Vector3(.04,.035,.031),"ffe48d",ORIGIN,9)
		g.pod(eye+Vector3(.008,.012,.012*side),Vector3.ONE*.026,"0b2434")
		g.pod(eye+Vector3(.013,.034,.012*side),Vector3.ONE*.011,"fff8be")
	var holder=g.bake(carrier,null,false)
	models[id]=holder.mesh
	holder.free()
	return models[id]

func _sheet(pos,basis,params):
	batch.set_instance_transform(count,Transform3D(basis,pos))
	batch.set_instance_custom_data(count,params)
	count+=1

func _ring(p,radius,alpha):
	var r=ripples[index]
	r.start=age
	r.p=p
	r.size=radius
	r.alpha=alpha
	index=(index+1)%RINGS

func _spray(p,power):
	var burst=sprays[splash_index]
	burst.p=p
	burst.start=age
	burst.size=power
	burst.twist=fposmod(age*9.17,TAU)
	splash_index=(splash_index+1)%BURSTS
	_ring(p,power*.83,.88)

func _surface(camera):
	for r in ripples:
		var t=(age-r.start)/RING_LIFE
		if t>=1.:continue
		var radius=.084+r.size*(1.71*t-.71*t*t)
		var weight=r.alpha*(1.-t*t)
		var width=clampf(.016/radius,.006,.12)
		_sheet(r.p+UP*.038,Basis.IDENTITY.scaled(Vector3(radius,1.,radius)),Color(.69,weight,t,width))
	var basis=camera.global_transform.basis
	for burst in sprays:
		var t=age-burst.start
		if t>.71:continue
		for j in drops:
			# Ballistic parabolas. Large splashes have faster initial velocity.
			var angle=j*2.39996+burst.twist
			var dir=Vector3(sin(angle),0,cos(angle))
			var velocity=(1.61+.388*(j%4))*sqrt(burst.size)
			var y=t*(velocity-4.905*t)
			if y<0.:continue
			var p=burst.p+dir*(.068+burst.size*t*(.72+.29*(j%3)))+UP*(.032+y)
			var radius=(.024+.009*(j%3))*sqrt(burst.size)
			var alpha=clampf(.23+8.*y,0.,.97)
			var plane=Basis(basis.x*radius,basis.z,-basis.y*radius*(1.+absf(velocity-9.81*t)*.37))
			_sheet(p,plane,Color(1.,alpha,0.,0.))

func _waves(p,mark,splash):
	var phase=p.phase
	var s=p.sport
	if last_phase!=phase:
		if phase=="wait":wet=false
		elif phase=="bite":_spray(mark,.85)
		elif phase=="fight":_spray(mark,1.12)
		elif phase=="landed":
			_spray(mark,1.)
			caught=s.target
		elif phase=="idle" and last_phase in ["bite","fight","wait"]:_ring(last_mark,.62,.77)
		last_phase=phase
		ripple_at=age+.23
		spray_at=age+.31
		tapped=mark
	if phase=="idle":
		if p.trophy<=0.:
			if tapped.distance_squared_to(mark)>.037 and age>=ripple_at:
				_ring(mark,.354,.69)
				tapped=mark
				ripple_at=age+.149
			caught=-1
	elif phase=="wait":
		if not wet and s.bob>=.65:
			_spray(mark,.67)
			wet=true
			ripple_at=age+.42
		if wet:
			if s.nibble>.12 and last_nibble<=.12:
				_ring(mark,.39,.96)
				ripple_at=age+.327
			elif age>=ripple_at:
				_ring(mark,.27,.67)
				ripple_at=age+.65
			elif last_mark.distance_squared_to(mark)>.053:_ring(mark,.352,.63)
	elif phase in ["bite","fight"]:
		if s.rush and not last_rush:
			_spray(mark,1.14)
			spray_at=age+.189
		elif age>=spray_at:
			_spray(mark,.77 if s.rush else .42)
			spray_at=age+(.21 if s.rush else .43)
		if age>=ripple_at:
			_ring(mark,.61 if s.rush else .43,.675)
			ripple_at=age+.241
	if splash>0. and not was_splash:
		_spray(mark,clampf(splash,.62,1.28))
	was_splash=splash>0.
	last_mark=mark
	last_nibble=s.nibble
	last_rush=s.rush

func step(panel,dt,centres:PackedVector3Array,mark:Vector3,splash:float):
	var s=panel.sport
	age+=dt
	count=0
	_waves(panel,mark,splash)
	var camera=panel.game.cam
	var night=smoothstep(16.5,20.25,panel.game.clock)
	var right=camera.global_transform.basis.x
	for i in fish.size():
		var f=fish[i]
		var n=f.node
		if i>=centres.size() or i>=s.schools.size() or not centres[i].is_finite():
			n.visible=false
			f.last=Vector3.INF
			continue
		var row=s.schools[i]
		var pos=centres[i]
		var id=int(row.species)
		if i==caught and (panel.phase=="landed" or panel.trophy>.22):
			n.visible=false
			f.rise=0.
			f.last=Vector3.INF
			continue
		n.visible=true
		if f.id!=id:
			f.id=id
			n.mesh=_mesh(id,self)
			f.last=Vector3.INF
		var initial=not f.last.is_finite()
		var delta=right*row.face if initial else pos-f.last
		f.last=pos
		var speed=clampf(delta.length()/maxf(dt,.001),0.,4.) if not initial else .28
		f.speed=lerpf(f.speed,speed,1.-exp(-10.*dt))
		var engaged=i==s.target and panel.phase in ["bite","fight"]
		var hurry=engaged and s.rush
		var goal=1. if hurry else (.58 if engaged else 0.)
		f.burst=lerpf(f.burst,goal,1.-exp(-14.*dt))
		if i==s.target and panel.phase in ["wait","bite"] and pos.distance_squared_to(mark)>.00004:
			delta=mark-pos
		if delta.length_squared()>.000001:
			var heading=atan2(-delta.z,delta.x)
			f.yaw=heading if initial else lerp_angle(f.yaw,heading,1.-exp(-dt*(15. if engaged else 8.)))
		f.tail=fposmod(f.tail+dt*(4.61+f.speed*1.647+f.burst*9.1),TAU*100.)
		f.rise=minf(1.,f.rise+dt*2.52)
		var k=clampf(row["size"],.72,1.44)*(.93 if id==5 else 1.)*maxf(.01,f.rise)*space
		var basis=Basis(UP,f.yaw)
		# The simulation tracks the hook during the fight. Align the snout,
		# and ease towards it on the last approach while the float bobs.
		if engaged or (i==s.target and panel.phase=="wait"):
			var contact=mark-basis.x*k*(.258 if id==5 else .292)
			var near=1.-smoothstep(.2,.47,pos.distance_to(mark))
			pos=pos.lerp(contact,1. if engaged else near*(.72+.28*s.nibble))
		n.transform=Transform3D(basis*Basis(RIGHT,.123*sin(f.tail)) * k,pos)
		n.material_override.set_shader_parameter("swim",Vector4(f.tail,f.burst,night,1. if id==5 else 0.))
		var width=.49 if id==5 else .292
		_sheet(pos+UP*.004-basis.x*k*.085,basis*Basis.IDENTITY.scaled(Vector3(k*.587,1.,width*k)),Color(0.,.41,0.,0.))
		var opacity=clampf(f.speed*.54+f.burst*.43,.054,.91)*f.rise
		if opacity>.036:
			var wake_length=k*(.49+f.burst*.16)
			var wake_width=k*(width+.066+.037*sin(f.tail)+f.burst*.131)
			_sheet(pos+UP*.038-basis.x*(wake_length-k*.21),basis*Basis.IDENTITY.scaled(Vector3(wake_length,1.,wake_width)),Color(.32,opacity,0.,0.))
	_surface(camera)
	batch.visible_instance_count=count
