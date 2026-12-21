extends Node3D

# A hand pump on a stone plinth. Its flywheel also indicates whether
# water is reaching any of the five beds. Origin is the farm's origin.
const CENTER=Vector3(3.68,0.,0.)
const OXIDE="206b65"
const CELADON="49b8a3"
const GILT="ffc455"
const BRASS="cc772c"
const CLAY="bd6136"
const RIM="f9a855"
const EARTH="6e3f2c"
const JADE="50dfe1"
const FOAM="c3fff0"
var game
var wheel:Node3D
var drops=[]
var _time=0.
var _running=false
var _stamp=""
var _tint:StandardMaterial3D
var _acc=0.

func setup(g):
	game=g
	_tint=StandardMaterial3D.new()
	_tint.vertex_color_use_as_albedo=true
	_tint.vertex_color_is_srgb=true
	_tint.metallic_specular=.27
	_tint.roughness=.59
	_stamp=""
	refresh()

func _beam(a,pos,dims,color):
	return game.shape(a,pos,dims,color,0)
func _tube(a,x,y,z,width,height,color):
	return game.shape(a,Vector3(x,y,z),Vector3(width,height,width),color,12)
func _ball(a,x,y,z,w,h,d,color):
	return game.shape(a,Vector3(x,y,z),Vector3(w,h,d),color,-3)
func _rod(a,p,q,width,color):
	return game.rod(a,p,q,width,color)

# Share one batch per primitive between the five valves and the pump.
func _pack(a):
	var batches={}
	game.collect(a,Transform3D.IDENTITY,batches)
	for n in a.get_children():n.free()
	var groups={}
	for k in batches:
		var mesh=k[0]
		var col=k[1].albedo_color
		if not groups.has(mesh):groups[mesh]=[]
		for t in batches[k]:groups[mesh].append([t,col])
	for mesh in groups:
		var m=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.use_colors=true
		m.mesh=mesh
		m.instance_count=groups[mesh].size()
		for i in m.instance_count:
			m.set_instance_transform(i,groups[mesh][i][0])
			m.set_instance_color(i,groups[mesh][i][1])
		var b=MultiMeshInstance3D.new()
		b.multimesh=m
		b.material_override=_tint
		a.add_child(b)

func _make_hub(a,tier):
	var b=game.group(a,Vector3(.14,0.,-.19))
	# Brickwork over the water main.
	game.box(b,0,.105,0,.57,.21,.68,"978675")
	for i in [-1,1]:
		game.box(b,0,.214,i*.15,.52,.08,.276,"ebc68d")
	_tube(b,0,.294,0,.42,.09,EARTH)
	_tube(b,0,.353,0,.39,.063,BRASS)
	_tube(b,0,.498,0,.308,.278,OXIDE)
	_tube(b,0,.638,0,.287,.327,CELADON)
	_tube(b,0,.739,0,.318,.054,OXIDE)
	_tube(b,0,.75,0,.312,.021,GILT)
	_ball(b,0,.825,0,.272,.193,.271,CELADON)
	_tube(b,0,.901,0,.171,.04,OXIDE)
	for i in 4:
		var theta=i*TAU/4+.783
		_tube(b,.144*cos(theta),.389,.144*sin(theta),.042,.028,GILT)
	# Bent spout over a terracotta basin.
	_rod(b,Vector3(0,.683,.1),Vector3(0,.683,.365),.112,OXIDE)
	_ball(b,0,.68,.365,.13,.131,.13,OXIDE)
	_tube(b,0,.633,.365,.117,.099,CELADON)
	_tube(b,0,.59,.365,.14,.056,GILT)
	_tube(b,0,.563,.365,.095,.015,EARTH)
	_tube(b,0,.208,.405,.321,.18,CLAY)
	_tube(b,0,.285,.405,.387,.082,RIM)
	_tube(b,0,.316,.405,.322,.022,EARTH)
	_tube(b,0,.331,.405,.276,.018,JADE if _running else "207e85")
	if _running:
		_rod(b,Vector3(.001,.349,.402),Vector3(0,.566,.365),.064,JADE)
		_rod(b,Vector3(.023,.35,.42),Vector3(.023,.562,.384),.019,FOAM)
		_ball(b,0,.354,.407,.162,.068,.11,FOAM)
		_add_bubbles(b,Vector3(0,.35,.415),5)
	# Pump lever before the wheel is fitted.
	if tier==0:
		_rod(b,Vector3(-.042,.86,-.111),Vector3(.391,1.06,-.201),.066,EARTH)
		_rod(b,Vector3(.26,.996,-.173),Vector3(.474,1.089,-.215),.108,"e35130")
		_ball(b,.478,1.091,-.215,.105,.104,.106,"ff923e")
		_ball(b,0,.916,0,.137,.119,.137,GILT)
		return
	# Blue beads count the capacity of the valve chest.
	_rod(b,Vector3(-.152,.941,0),Vector3(.15,.941,0),.046,BRASS)
	for i in tier:
		_ball(b,(i-(tier-1.)*.5)*.113,.98,0,.108,.123,.109,"66eaff")
		_ball(b,(i-(tier-1.)*.5)*.113+.018,1.01,.038,.04,.036,.024,FOAM)
	_rod(b,Vector3(0,.61,0),Vector3(.36,.61,0),.066,EARTH)
	wheel=game.group(self,CENTER+Vector3(.404,.61,-.19))
	wheel.rotation.y=-.47
	for i in 10:
		var v=game.group(wheel)
		v.rotation.x=i*TAU/10
		_beam(v,Vector3(0,.137,0),Vector3(.042,.28,.051),BRASS)
		for side in [-1,1]:
			_beam(v,Vector3(.071*side,.254,0),Vector3(.034,.047,.182),EARTH)
			_beam(v,Vector3(.084*side,.26,0),Vector3(.024,.026,.168),GILT)
		_beam(v,Vector3(0,.259,.051),Vector3(.172,.085,.038),RIM)
	_rod(wheel,Vector3(-.098,0,0),Vector3(.098,0,0),.145,GILT)
	_rod(wheel,Vector3(.097,0,0),Vector3(.117,0,0),.098,OXIDE)
	_pack(wheel)

func _add_bubbles(parent,at,n):
	var point=parent.position+at
	if parent.get_parent()!=self:point+=parent.get_parent().position
	var splash=game.group(self,point)
	for i in n:
		var a=i*2.39
		var r=.054+.013*sin(a)
		_ball(splash,cos(a)*r,i*.013,sin(a)*r,.036,.043,.036,FOAM)
	_pack(splash)
	drops.append([splash,point.y,drops.size()*1.76])

func _make_race(a,rows):
	# Open trough, glazed inside and fired clay outside.
	_beam(a,Vector3(.136,.169,2.262),Vector3(.247,.106,3.85),CLAY)
	for side in [-1,1]:
		_beam(a,Vector3(.136+.108*side,.243,2.266),Vector3(.045,.119,3.92),RIM)
	_beam(a,Vector3(.136,.231,2.258),Vector3(.171,.052,3.87),"278d92")
	_beam(a,Vector3(.136,.26,2.258),Vector3(.121,.023,3.87),JADE)
	for i in 5:
		var active=i in rows
		var b=game.group(a,Vector3(0.,0.,i+.137))
		if i>0:
			game.box(b,.123,.111,0,.37,.169,.287,"c4a175")
			_rod(b,Vector3(.14,.226,.081),Vector3(.14,.226,-.084),.307,CLAY)
			for f in [-1,1]:
				_rod(b,Vector3(.14,.229,.108*f),Vector3(.14,.229,.076*f),.326,RIM)
			_tube(b,.14,.384,0,.109,.118,BRASS)
			_tube(b,.14,.445,0,.185,.057,OXIDE if active else EARTH)
			_tube(b,.14,.473,0,.152,.032,JADE if active else BRASS)
			_beam(b,Vector3(.14,.495,0),Vector3(.238,.049,.05),GILT).rotation.y=0. if active else 1.57
		var y=.321 if i==0 else .279
		_rod(b,Vector3(.09,y,.045),Vector3(-.151,y,.045),.096,CLAY)
		_rod(b,Vector3(-.113,y,.045),Vector3(-.18,y,.045),.147,GILT if active else RIM)
		if active:
			_rod(b,Vector3(-.181,y,.045),Vector3(-.292,.147,.045),.066,JADE)
			_ball(b,-.311,.134,.045,.23,.047,.196,JADE)
			_add_bubbles(b,Vector3(-.303,.146,.045),3)
		for j in 2:
			if i==4:break
			_beam(b,Vector3(.171,.277,.313+j*.406),Vector3(.024,.012,.14),FOAM)
	_beam(a,Vector3(.133,.213,4.241),Vector3(.266,.197,.106),RIM)

func refresh():
	if game==null:return
	var state=game.story.get("canal",{})
	if not state is Dictionary:state={}
	var tier=clampi(int(state.get("level",0)),0,3)
	var rows=[]
	if state.get("rows") is Array:
		for id in state.rows:
			if typeof(id) in [TYPE_FLOAT,TYPE_INT] and int(id)==id and int(id)>=0 and int(id)<5 and not int(id) in rows and rows.size()<tier:rows.append(int(id))
	rows.sort()
	var fill=preload("res://rain_cask.gd").status(game)
	var stamp=str([tier,rows,fill])
	if stamp==_stamp:return
	_stamp=stamp
	_running=tier>0 and not rows.is_empty()
	wheel=null
	drops.clear()
	for c in get_children():c.free()
	var a=game.group(self,CENTER)
	_make_hub(a,tier)
	if tier>0:_make_race(a,rows)
	if fill>=0:preload("res://rain_cask.gd").model(self,a,fill==1)
	_pack(a)
	set_process(_running)

func _process(dt):
	_acc+=dt
	if _acc<.033:return
	if not is_visible_in_tree() or (game.hero.position-CENTER).length_squared()>320.:
		_acc=0.
		return
	var delta=minf(_acc,.09)
	_acc=0.
	_time+=delta
	wheel.rotation.x=fmod(wheel.rotation.x-delta*1.33,TAU)
	for d in drops:
		var q=fposmod(_time*2.11+d[2],1.)
		d[0].position.y=d[1]+.082*sin(PI*q)
		d[0].rotation.y=_time*5.8
		d[0].scale=Vector3.ONE*(1.-.89*q)
