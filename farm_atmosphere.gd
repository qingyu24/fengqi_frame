extends Node3D

# Local farm weather. The farm remains authoritative for time, lighting,
# the colour of foliage, wet soil and save data. No world RNG is consumed.
var game
var current=-1
var wet=false
var power=false
var time=0.
var _compact=false
var _day=-1
var _seed=RandomNumberGenerator.new()
var _batches={}
var _specs=[]
var _time_left=0.
var _ready_to_draw=false
var _sky
var _overcast
var _shadow_strength=0.
var _glow=0.
var _tint=1.
var _wing_fade=1.
var _brush:SurfaceTool
const AIR=preload("res://farm_atmosphere.gdshader")
const BEDS=[Vector3(-3.84,.82,1.59),Vector3(3.81,.79,2.63),Vector3(-2.27,.986,-1.792),Vector3(.678,.797,4.97),Vector3(4.54,1.36,-2.109),Vector3(-4.94,.99,4.44)]
const FALL=["petals","pollen","leaves","snow"]

func _ready():
	_seed.seed=536729
	# Stable distribution across all quality levels: expensive modes reveal
	# more instances rather than moving the existing ones on a mode switch.
	for i in 185:
		_specs.append(Vector4(_seed.randf(),_seed.randf(),_seed.randf(),_seed.randf()))
	_make_flowers()
	_make_leaves()
	_make_snow()
	_make_butterflies()
	_make_rain()
	var quad=QuadMesh.new()
	quad.size=Vector2.ONE
	_batch("lights",quad,37,true)
	_ready_to_draw=true
	_sync()
	_frame()

func _sync():
	current=int((int(game.day)-1)/14)%4
	wet=int(game.day)%5==4
	_day=int(game.day)
	power=int(game.story.get("render",0))==1
	_compact=bool(game.compact)
	for k in _batches:_count(k,0)
	_weather_light()
	var air=[_quality(69,43,19),_quality(25,16,8),_quality(36,23,12),_quality(158,96,49)][current]
	if wet:air=roundi(air*(.46 if current==3 else .18))
	_count(FALL[current],air)
	if wet:
		_count("drops",_quality(181,104,55))
		_count("ripples",_quality(36,24,11))
	if current==3:_count("frost",_quality(57,39,21))
	if current==2:_count("scatter",_quality(59,34,17))
	if current==0:_count("fallen_petals",_quality(47,29,13))
	_time_left=0.

func _weather_light():
	# Create a local camera environment on rainy days only. It continues to
	# receive the normal sunset / dawn animation from the farm and is retired
	# on dry days. Neither menu brightness nor the visiting camera is changed.
	if not wet:
		_clear_weather()
		return
	if _overcast!=null or game.cam.environment==null:return
	_sky=game.cam.environment
	_overcast=_sky.duplicate()
	_overcast.tonemap_exposure=_sky.tonemap_exposure*.894
	_overcast.adjustment_enabled=true
	_overcast.adjustment_contrast=.966
	_overcast.adjustment_saturation=.869
	_overcast.fog_density=_sky.fog_density+.00195
	game.cam.environment=_overcast
	_shadow_strength=game.sun.shadow_opacity
	game.sun.shadow_opacity=_shadow_strength*.614

func _clear_weather():
	if _overcast==null:return
	if is_instance_valid(game):
		if is_instance_valid(game.cam) and game.cam.environment==_overcast:
			game.cam.environment=_sky
		if is_instance_valid(game.sun):game.sun.shadow_opacity=_shadow_strength
	_sky=null
	_overcast=null

func _exit_tree():
	_clear_weather()

func _quality(full,handheld,saving):
	return saving if power else handheld if _compact else full

func _process(dt):
	if not _ready_to_draw or not is_visible_in_tree():return
	var dirty=_day!=int(game.day) or _compact!=bool(game.compact) or power!=(int(game.story.get("render",0))==1)
	if dirty:_sync()
	if game.locked and not game.angling_here:
		if dirty:_frame()
		return
	time+=minf(.1,dt)
	_time_left-=dt
	if _time_left>0. and not dirty:return
	var step=1./(21. if power else 34. if _compact else 60.)
	_time_left=clampf(_time_left+step,0.,step)
	_frame()

func _frame():
	# Keep the moving weather and small wings around the actual traveller.
	position=Vector3(game.hero.position.x,0,game.hero.position.z) if game.get("hero")!=null else Vector3.ZERO
	var evening=smoothstep(16.5,20.5,float(game.clock))
	_glow=smoothstep(16.81,19.54,float(game.clock))
	_tint=lerpf(1.095,.282,evening)*(.867 if wet else 1.)
	_wing_fade=1.-smoothstep(16.71,18.68,float(game.clock))
	var wings=[_quality(5,3,2),_quality(6,4,2),_quality(3,2,1),0][current]
	if wet or _wing_fade<=.01 or game.raft_view.active:wings=0
	_count("wings",wings*2)
	var sparks=[21,37,17,0][current]
	if wet or _glow<=.01:sparks=0
	_count("lights",roundi(sparks*_quality(1.,.72,.35)))
	for key in _batches:
		var layer=_batches[key]
		if not layer.visible:continue
		var m=layer.material_override
		var energy=_tint
		if key=="lights":energy=1.39
		elif key in ["drops","ripples","snow"]:energy=lerpf(1.16,.677,evening)
		m.set_shader_parameter("brightness",energy)
		if key=="wings":m.set_shader_parameter("opacity",_wing_fade)
		if key=="lights":m.set_shader_parameter("opacity",_glow)
	_fall()
	if wet:_drizzle()
	if wings>0:_butterflies()
	if sparks>0:_fireflies()

func _batch(id,mesh,capacity,lantern=false):
	var group=MultiMeshInstance3D.new()
	group.name="Farm_"+id
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=mesh
	mm.instance_count=capacity
	mm.visible_instance_count=0
	# Never rebuild bounds when only a few leaves shift in a gust.
	mm.custom_aabb=AABB(Vector3(-12,-.3,-9),Vector3(24,9,19))
	group.multimesh=mm
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	var pigment=ShaderMaterial.new()
	pigment.shader=AIR
	pigment.set_shader_parameter("lantern",lantern)
	group.material_override=pigment
	group.visible=false
	add_child(group)
	_batches[id]=group
	for i in capacity:mm.set_instance_color(i,Color.WHITE)
	return mm

func _count(id,total):
	var layer=_batches[id]
	if layer.multimesh.visible_instance_count==total:return
	layer.multimesh.visible_instance_count=total
	layer.visible=total>0

func _start():
	_brush=SurfaceTool.new()
	_brush.begin(Mesh.PRIMITIVE_TRIANGLES)

func _tri(a,b,c,tint):
	_brush.set_color(Color(tint))
	_brush.add_vertex(a)
	_brush.add_vertex(b)
	_brush.add_vertex(c)

func _finish():
	_brush.index()
	var mesh=_brush.commit()
	_brush=null
	return mesh

func _make_flowers():
	# A notched tip, curved edges and a tinted crease read at 4-9 pixels.
	_start()
	for s in [-1,1]:
		var a=Vector3(0,0,-.59)
		var b=Vector3(.308*s,.073,-.017)
		var c=Vector3(.301*s,.162,.313)
		var d=Vector3(.121*s,.126,.512)
		var e=Vector3(0,.059,.361)
		var f=Vector3.ZERO
		_tri(a,b,f,"f8718e")
		_tri(b,c,f,"ffb0c7")
		_tri(c,d,f,"ffdbd8")
		_tri(d,e,f,"fff4cf")
	var petal=_finish()
	var mm=_batch("petals",petal,69)
	for i in 69:mm.set_instance_color(i,Color(["fff4fb","ffd8de","fffaf0","ffb8d5"][i%4]))
	var loose=_batch("fallen_petals",petal,47)
	for i in 47:
		var a=_specs[i]
		var along=(i%5)*.871-.167
		var x=(3.759+a.x*.836)*(-1. if i%2 else 1.)
		var z=along+.838*a.y
		if i%4==0:
			x=-4.853+a.x*3.331
			z=-1.831+1.138*a.y
		var p=Vector3(x,.063,z)
		var basis=Basis(Vector3.UP,a.z*TAU).scaled(Vector3.ONE*(.087+.054*a.w))
		loose.set_instance_transform(i,Transform3D(basis,p))
	_start()
	for s in [-1,1]:
		for j in 5:
			var theta=j*TAU/5.
			var tip=Vector3(cos(theta)*.43,0,sin(theta)*.43)
			var next=tip.rotated(Vector3.UP,TAU/5.)
			_tri(tip,Vector3.UP*s*.5,next,"fff09cb9" if j%2 else "fffae6cc")
	_batch("pollen",_finish(),25)

func _make_leaves():
	_start()
	# Five lobes with a folded midrib and a short woody stem.
	for s in [-1,1]:
		var center=Vector3(0,0,-.117)
		var edge=[Vector3(0,.069,-.317),Vector3(.382*s,.021,-.309),Vector3(.211*s,.037,-.071),Vector3(.494*s,.069,.154),Vector3(.161*s,.047,.121),Vector3(0,.163,.637)]
		for j in edge.size()-1:_tri(center,edge[j],edge[j+1],"ffd596" if (j+s+1)%3==0 else "fff3cf")
		if s==1:_tri(Vector3(-.042,0,-.529),Vector3(.013,0,-.539),center,"ba6c35")
		_tri(Vector3(.044*s,.004,-.295),Vector3(0,.025,-.259),Vector3(0,.172,.576),"b96128")
	var maple=_finish()
	var mm=_batch("leaves",maple,36)
	for i in 36:mm.set_instance_color(i,Color(["ff8a24","f65216","ffc741","db4c1a","ffc942"][i%5]))
	var ground=_batch("scatter",maple,59)
	for i in 59:
		var a=_specs[i]
		var x=(3.719+a.x*2.167)*(-1. if i%2 else 1.)
		var z=a.y*6.418-1.68
		if i%3==0:
			x=a.x*7.-3.5
			z=4.696+a.y*.613 if i%2==0 else -1.715+a.y*.857
		var tint=Color(["fe8438","ffa716","f4ba37","dd4223"][i%4])
		ground.set_instance_color(i,tint)
		var tr=Basis(Vector3.UP,a.w*TAU).scaled(Vector3.ONE*(.122+a.z*.171))
		ground.set_instance_transform(i,Transform3D(tr,Vector3(x,.052,z)))

func _make_snow():
	_start()
	for s in [-1,1]:
		for j in 6:
			var tip=Vector3(.527,0,0).rotated(Vector3.UP,TAU*j/6.)
			_tri(Vector3(0,.366*s,0),tip,tip.rotated(Vector3.UP,TAU/6.),"e1f5ff" if j%2 else "ffffff")
	_batch("snow",_finish(),158)
	var mound=SphereMesh.new()
	mound.radial_segments=9
	mound.rings=4
	var mm=_batch("frost",mound,57)
	for i in 57:
		var spec=_specs[i]
		var p=Vector3.ZERO
		var wide=Vector3(.257,.109,.263)
		if i<12:
			p=Vector3(-6.22 if i%2==0 else 5.74,.942,(-.31 if i%2==0 else .17)+1.18*(i/2))
			if i==11:p=Vector3(-1.46,1.571,-2.072);wide=Vector3(.59,.131,.712)
		elif i<18:
			p=Vector3(-3.27+1.18*(i-12),.937,5.71)
		elif i<27:
			p=Vector3(-4.,4.094,-5.884+(i-18)*.454)
			wide=Vector3(.547,.18,.839)
		elif i<40:
			p=Vector3(-6.443+.364*(i-27),.096,5.936+spec.x*.32)
			wide=Vector3(.669,.241,.573)*(.69+.51*spec.w)
		else:
			p=Vector3(-5.89 if i%2==0 else 5.948,.088,spec.z*4.985)
			wide=Vector3(.544,.295,.764)*(.611+spec.x*.61)
		mm.set_instance_transform(i,Transform3D(Basis.from_scale(wide),p))
		mm.set_instance_color(i,Color("deebff"))

func _make_butterflies():
	_start()
	# A single half is mirrored about the thorax. Dark outer edge and
	# creamy spots keep the wing visible against green and yellow leaves.
	var silhouette=[Vector3(0,0,-.4),Vector3(.441,.074,-.779),Vector3(.897,.145,-.857),Vector3(1.015,.096,-.61),Vector3(.771,.064,-.154),Vector3(.48,.018,.013),Vector3(.706,.041,.285),Vector3(.598,.09,.611),Vector3(.351,.023,.679),Vector3(.262,.018,.854),Vector3(.209,0,.605),Vector3(0,0,.248)]
	var pivot=Vector3(.027,.006,.019)
	for i in silhouette.size()-1:
		var a=silhouette[i]
		var b=silhouette[i+1]
		var inner=a.lerp(pivot,.172)
		var next=b.lerp(pivot,.172)
		_tri(pivot,inner,next,"ffdf94" if i in [0,3,6] else "fff6db")
		_tri(a,b,inner,"351936")
		_tri(inner,b,next,"422749")
		if i in [1,2,3,6]:
			_tri(a.lerp(b,.217),a.lerp(b,.652),inner.lerp(next,.522),"fffcd8")
	_tri(Vector3(-.05,0,-.49),Vector3(.084,0,-.449),Vector3(0,0,.592),"341b2e")
	_tri(Vector3.ZERO,Vector3(.131,.173,-.657),Vector3(.181,.173,-.678),"411f31")
	var mm=_batch("wings",_finish(),12)
	for i in 6:
		var tint=Color(["ffac36","52e7ff","ff9396","fdd44b","78dfff","ffac36"][i])
		for side in 2:mm.set_instance_color(i*2+side,tint)

func _make_rain():
	_start()
	for axis in [Vector3.RIGHT,Vector3.BACK]:
		_tri(Vector3.ZERO,-axis*.5+Vector3.UP,axis*.5+Vector3.UP,"d8f3ff95")
	_batch("drops",_finish(),181)
	_start()
	for j in 14:
		var a=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/14.)
		var b=a.rotated(Vector3.UP,TAU/14.)
		if j%5!=3:
			_tri(a,b,b*.885,"d8fcffbc")
			_tri(a,b*.885,a*.885,"d8fcffbc")
		if j%4==0:
			_tri(a*.707,a*.924,a*.986+Vector3.UP,"e2f8ffe0")
	_batch("ripples",_finish(),36)

func _fall():
	var mm=_batches[FALL[current]].multimesh
	var gust=sin(time*.836)*.356+cos(time*.335)*.185
	var breeze=[.63,.27,.771,.322][current]
	var drift=[.55,.41,.683,.741][current]
	var span=[.21,.046,.274,.08][current]
	for i in mm.visible_instance_count:
		var a=_specs[i]
		var phase=a.w*TAU
		var age=fposmod(a.y+time*drift*(.14+.087*a.z),1.)
		var offset=(age-.5)*breeze*6.4
		var swing=sin(phase+time*1.78+age*3.14)
		var x=-9.+18.*a.x+offset+.371*swing+gust
		var z=-5.99+13.736*a.z+.422*cos(phase+time*1.391)
		var y=.062+(1.-age)*5.47
		if current==1:y=.452+age*2.443+.211*cos(phase+time)
		var scale=span*(.558+.611*a.w)
		scale*=minf(smoothstep(.001,.082,age),1.-smoothstep(.902,.997,age))
		if absf(x)<2.41 and z>-.32 and z<4.67:scale*=.728
		var p=Vector3(x,y,z)
		var spin=Basis.IDENTITY
		if current in [0,2]:
			spin=Basis(Vector3.UP,phase+time*(.708+a.z))
			spin*=Basis(Vector3.FORWARD,swing*1.227+.394)
			spin*=Basis(Vector3.RIGHT,sin(phase+time*1.411)*.847)
		mm.set_instance_transform(i,Transform3D(spin.scaled(Vector3.ONE*maxf(.0001,scale)),p))

func _butterflies():
	var mm=_batches.wings.multimesh
	for i in mm.visible_instance_count/2:
		var a=_specs[i]
		var t=time*(.878+a.x*.453)+i*2.23
		var flit=.5+.5*sin(.67*t)
		var c=BEDS[i]
		var perch=smoothstep(.869,.998,sin(time*.473+i*2.091))
		var pos=c+Vector3((.61+.541*flit)*sin(t),.286*sin(t*2.17)+.23*flit,(.761+.258*flit)*cos(t*.861))
		pos.y+=.053*cos(7.04*t)+.216
		if i<2:pos=pos.lerp(Vector3(-3.72 if i==0 else 3.7,.396,c.z),perch)
		var base=Basis(Vector3.UP,atan2(-cos(t),.821*sin(t*.861)))
		base*=Basis(Vector3.RIGHT,.118+.209*cos(t*2.17))
		base*=Basis(Vector3.FORWARD,.243*sin(t*2.86))
		var open=.59+.771*sin(time*(27.41+a.z*4.11)+i*3.43)
		if i<2:open=lerpf(open,1.177+.133*sin(time*7.37),perch)
		var r=.207+.055*a.y
		for side in 2:
			var signum=side*2-1
			var flap=Basis(Vector3.BACK,signum*open)*Basis.from_scale(Vector3(signum*r,r,r))
			mm.set_instance_transform(i*2+side,Transform3D(base*flap,pos))

func _fireflies():
	var mm=_batches.lights.multimesh
	var orient=game.cam.global_transform.basis.orthonormalized()
	for i in mm.visible_instance_count:
		var a=_specs[i]
		var phase=TAU*a.z+time*(.832+a.w*.588)
		var bank=Vector3(3.95 if i%2 else -3.92,.662,2.48)
		if i%3==1:bank=Vector3(5.891,1.117,-1.661)
		if i%5==1:bank=Vector3(-2.314,1.112,-1.445)
		if i%4==1:bank=Vector3(.138,.596,5.02)
		var pos=bank+Vector3((a.x-.5)*4.06,1.196*a.y,(a.z-.5)*3.18)
		pos+=Vector3(.478*sin(phase),.328*cos(phase*1.5),.341*sin(phase*1.11))
		var flash=smoothstep(-.712,.956,sin(phase*2.07+a.x*TAU))
		var r=.077+(.216+.181*a.y)*flash
		mm.set_instance_transform(i,Transform3D(orient.scaled(Vector3.ONE*r),pos))

func _drizzle():
	# Use the same fall cycle for each splash and its parent raindrop.
	# Respect the soil height, stone path, cottage roof and canvas stall.
	var drops=_batches.drops.multimesh
	var rings=_batches.ripples.multimesh
	for i in drops.visible_instance_count:
		var a=_specs[i]
		var t=time*(1.247+.48*a.z)+a.w
		var u=fposmod(t,1.)
		var loop=floorf(t)
		var x=-8.359+17.529*fposmod(a.x+.619*loop,1.)
		var z=-4.914+12.61*fposmod(a.y+.372*loop,1.)
		var base=.024
		if z< -2.048 and absf(x+4.)<2.573:base=4.053-.652*absf(x+4.)
		elif z< -2.397 and z> -4.341 and absf(x-2.823)<1.765:base=2.237-(z+3.334)*.268
		elif absf(x)<3.56 and z>-.474 and z<4.58:base=.13
		elif absf(z+1.28)<.42:base=.046
		elif x>7.21:base=.051
		var height=maxf(0.,1.-u/.74)*5.21
		var pos=Vector3(x-height*.128,base+height,z-.033*height)
		var length=(.171+.17*a.z) if u<.74 else .0001
		var basis=Basis(Vector3.BACK,.127)*Basis.from_scale(Vector3(.015,length,.015))
		drops.set_instance_transform(i,Transform3D(basis,pos))
		if i<rings.visible_instance_count:
			var p=clampf((u-.74)/.26,0.,1.)
			var radius=(.038+.175*p) if p>0. and base<1. else .0001
			var h=.15*sin(PI*p) if radius>.01 else .0001
			rings.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(radius,maxf(.0001,h),radius)),Vector3(x,base+.017,z)))
