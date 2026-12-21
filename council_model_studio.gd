extends Node3D
# One MultiMesh per primitive and trade. Counts refer to prefixes of these arrays.
const OAK="945036"
const DARK="653836"
const PINE="c47a44"
const SAND="e8b86a"
const LINEN="fff1c6"
const MOSS="649d41"
const LEAF="8ec549"
const JADE="327a5c"
const RED="cd4534"
const COPPER="f06536"
const GOLD="ffa530"
const STEEL="36475c"
const GLASS="efba62"
const CREAM="fff7dc"
const SEA="228789"
const CLAY="cb8651"
const TEA="4baf90"
const UP=Vector3.UP

var primitive=[]
var batches={}
var limits=[[],[],[]]
var lamp_material
var colors={}
var _water
var _lamps=[]
var _puffs=[]
var _smoke
var _boat
var _boat_at=0.
var _pose=Transform3D.IDENTITY
var _part=-1
var _count=0
var _lights=false
var _new=[]
var _growth=0.
var _seed=RandomNumberGenerator.new()
var selected
var plan

func _init():
	var b=BoxMesh.new()
	b.size=Vector3.ONE
	var s=SphereMesh.new()
	s.radial_segments=9
	s.rings=4
	var c=CylinderMesh.new()
	c.top_radius=.5
	c.bottom_radius=.5
	c.height=1.
	c.radial_segments=12
	var w=CylinderMesh.new()
	w.top_radius=.5
	w.bottom_radius=.5
	w.height=1.
	w.radial_segments=72
	var q=CylinderMesh.new()
	q.top_radius=.01
	q.bottom_radius=.5
	q.height=1.
	q.radial_segments=10
	var m=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.roughness=.85
	m.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
	lamp_material=m.duplicate()
	lamp_material.emission_enabled=true
	lamp_material.emission=Color("ffbf59")
	var bulb=s.duplicate()
	primitive=[b,s,c,w,q,bulb]
	for shape in primitive:shape.material=m
	bulb.material=lamp_material
	_seed.seed=28481

func _put(kind,p,scale3,shade,rotation=Basis.IDENTITY):
	var key=(_part+1)*8+kind
	if not batches.has(key):
		batches[key]=[[],[],[]]
	if not colors.has(shade):
		colors[shade]=Color(shade) if RenderingServer.get_current_rendering_method()=="gl_compatibility" else Color(shade).srgb_to_linear()
	var list=batches[key]
	list[0].append(_pose*Transform3D(rotation.scaled_local(scale3),p))
	list[1].append(colors[shade])
	list[2].append(_count)

func _make_batch(data,shape,target):
	var holder=MultiMeshInstance3D.new()
	var m=MultiMesh.new()
	m.mesh=shape
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_colors=true
	m.instance_count=data[0].size()
	for i in m.instance_count:
		m.set_instance_transform(i,data[0][i])
		m.set_instance_color(i,data[1][i])
	holder.multimesh=m
	target.add_child(holder)
	return m

func _finish():
	for key in batches:
		var part=(key>>3)-1
		var data=batches[key]
		var target=self
		if part==-2:target=_boat
		var m=_make_batch(data,primitive[key&7],target)
		if part<0:continue
		var edges=[]
		var at=0
		for i in 21:
			while at<m.instance_count and data[2][at]<=i:at+=1
			edges.append(at)
		limits[part].append([m,edges,data[0]])
	batches.clear()

func _group(x=0.,y=0.,z=0.,yaw=0.,size_factor=1.):
	_pose=Transform3D(Basis(UP,yaw).scaled(Vector3.ONE*size_factor),Vector3(x,y,z))

func box(x,y,z,w,h,d,col,ax=0.,ay=0.,az=0.):
	_put(0,Vector3(x,y,z),Vector3(w,h,d),col,Basis.from_euler(Vector3(ax,ay,az)))

func ball(x,y,z,w,h,d,col,ay=0.,az=0.):
	_put(1,Vector3(x,y,z),Vector3(w,h,d),col,Basis.from_euler(Vector3(0,ay,az)))

func tub(x,y,z,w,h,d,col,kind=2,ax=0.,az=0.):
	_put(kind,Vector3(x,y,z),Vector3(w,h,d),col,Basis.from_euler(Vector3(ax,0,az)))

func rod(a,b,w,col):
	var d=b-a
	_put(2,(a+b)*.5,Vector3(w,d.length(),w),col,Basis(Quaternion(UP,d.normalized())))

func _light(x,y,z,w,h,d):
	_put(5,Vector3(x,y,z),Vector3(w,h,d),GLASS)

func build(which):
	plan=which
	_ocean()
	_bank()
	match which:
		0:_orchard()
		1:_tide()
		2:_commons()
	_finish()

func _stop_spring():
	for r in _new:
		for i in range(r[1],r[2]):
			r[0].set_instance_transform(i,r[3][i])
	_new.clear()

func show_count(tiles,prev):
	_stop_spring()
	selected=tiles
	if plan==2:
		for p in _puffs:p.visible=tiles[0]>0
		_lamps[0].visible=_lights and tiles[0]>0
	for k in 3:
		var n=tiles[k]
		for row in limits[k]:
			row[0].visible_instance_count=row[1][n]
			if not prev.is_empty() and n>prev[k]:
				_new.append([row[0],row[1][prev[k]],row[1][n],row[2]])
	_growth=0.
	if _boat and prev.is_empty():_boat_at=tiles[1]

func dusk(night):
	_lights=night
	lamp_material.emission_energy_multiplier=2.1 if night else 0.
	_water.set_shader_parameter("dusk",night)
	for l in _lamps:l.visible=night

func animate(t,delta):
	_water.set_shader_parameter("clock",t)
	if not _new.is_empty():
		_growth+=delta
		if _growth>=.31:_stop_spring()
		else:
			var k=1.-exp(-_growth*13.)*cos(_growth*16.)*.765
			for r in _new:
				for i in range(r[1],r[2]):
					var tr:Transform3D=r[3][i]
					tr.origin.y+=(1.-k)*.374
					tr.basis=tr.basis.scaled(Vector3.ONE*k)
					r[0].set_instance_transform(i,tr)
	if _boat:
		_boat_at=lerpf(_boat_at,float(selected[1]),1.-exp(-delta*11.))
		_boat.position=Vector3(.21+.1*cos(t*1.2),-.349+.042*sin(t*1.6),3.341+_boat_at*.138)
		_boat.rotation=Vector3(.056*cos(t*1.9),-.114+.06*sin(t),.05*sin(t*1.85))
	for i in _puffs.size():
		var p=_puffs[i]
		var f=fposmod(t*.475+i*.247,1.)
		p.position=_smoke+Vector3(.612*f*f+.09*sin(t*2.+i),f*1.051,-f*.35)
		p.scale=Vector3.ONE*(.018+sin(f*PI)*(.254+.138*f))

func _ocean():
	var water=MeshInstance3D.new()
	var surface=PlaneMesh.new()
	surface.size=Vector2(48.,48.)
	water.mesh=surface
	water.position.y=-.514
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_water=ShaderMaterial.new()
	_water.shader=Shader.new()
	_water.shader.code="""
shader_type spatial;
render_mode unshaded;
uniform bool dusk;
uniform float clock;
uniform vec3 shore;
varying vec2 point;
float hash(vec2 p) {return fract(sin(dot(p,vec2(18.43,61.718)))*145.27);}
void vertex(){point=VERTEX.xz;}
void fragment(){
	float dis=length(point-shore.xy)-shore.z;
	float x=SCREEN_UV.x,y=SCREEN_UV.y;
	float t=clock*.84;
	float edge=dis+.052*sin(t+point.x*3.)+.024*sin(point.y*7.+t*1.4);
	float l=clamp((1.-y)*.93+.13*cos(2.5*x),0.,1.);
	vec3 sea=mix(vec3(.014,.25,.33),vec3(.21,.718,.646),l);
	vec3 night=mix(vec3(.012,.04,.092),vec3(.055,.169,.261),l);
	vec3 color=dusk?night:sea;
	float shallow=1.-smoothstep(-.1,.88,edge);
	float rim=1.-smoothstep(.0,.065,abs(edge-.17-.031*sin(2.*t)));
	float illum=sin(point.x*2.+point.y*2.8+t)*.5+.5;
	color+=vec3(.089,.235,.17)*shallow*(dusk?.22:1.);
	color+=vec3(.44,.46,.385)*(rim+1.-smoothstep(.0,.041,abs(edge-.39)))*(.25+.75*illum)*(dusk?.4:1.);
	vec2 tile=vec2(x*14.+.27*sin(21.*y+t*.31),y*30.);
	float r=hash(floor(tile));
	vec2 f=fract(tile)-.5;
	float lum=clamp(sin(t*1.4+r*360.)*.8+.33,0.,1.);
	float d=length(vec2(f.x*4.2,f.y*16.));
	float glint=max(1.-smoothstep(.2,1.,d),r>.965?1.-smoothstep(.0,.49,length(vec2(f.x*26.,f.y*1.7))):0.);
	color+=(dusk?vec3(.22,.32,.48):vec3(.732,.823,.667))*glint*lum*step(.28,r);
	if(OUTPUT_IS_SRGB){color=pow(color,vec3(.45455));}
	ALBEDO=color;
}
"""
	var small=plan==1
	_water.set_shader_parameter("shore",Vector3(0.,-2.01 if small else 0.,4.8 if small else 6.47))
	water.material_override=_water
	add_child(water)

func _bank():
	var r=4.8 if plan==1 else 6.47
	var z=-2.01 if plan==1 else 0.
	for row in [[-.403,.31,.0,"944931"],[-.278,.226,.01,"c4764b"],[-.172,.155,.066,"edad68"],[-.086,.145,-.02,"b18345"],[-.048,.14,-.115,"8aaf47"],[.004,.064,-.222,"b2c75a"]]:
		tub(0,row[0],z,(r+row[2])*2.,row[1],(r+row[2])*2.,row[3],3)
	for i in 60:
		_group()
		var a=i*TAU/60.
		var p=r+_seed.randf_range(.028,.238)
		var x=p*cos(a)
		var dz=z+p*sin(a)
		if plan==1 and dz>-.5:continue
		var w=.197+_seed.randf()*.522
		if i%3!=0:ball(x,-.39,dz,w,.62*w,w*.897,["d69865","a97352","fabd73","db9058"][i%4])
		if i%5==1:
			_group((r-.4)*cos(a),.042,z+(r-.4)*sin(a),a)
			_bush(.63)
	_group()
	# Fine dabs of wild clover around the rim and sand in the shallows.
	for i in 88:
		var a=TAU*(i+.76*cos(i*.167))/88.
		var dist=r-.315-_seed.randf()*.634
		var x=dist*cos(a)
		var dz=z+dist*sin(a)
		if plan==1 and dz>.114:continue
		if plan!=1 and absf(x)<1.02 and dz>0.:continue
		if i%4==0:
			rod(Vector3(x,.031,dz),Vector3(x-.039,.183,dz),.036,JADE)
			ball(x-.039,.178,dz,.139,.135,.131,CREAM if i%3==1 else GOLD)
			ball(x+.075,.112,dz,.107,.142,.093,LEAF,.0,-.39)
		else:ball(x,.04,dz,.187+.052*cos(a),.025,.142,"90b240" if i%3==0 else "d9da67",a)
	_group()

func _bush(s):
	for i in 3:
		var w=s*(1.0-.165*i)
		ball((i-1)*.294*s,w*.234,0,w,w*.8,w,["477d48","72a743","a8c53d"][i])
	for i in 4:
		ball((.3-i*.199)*s,(.48+.062*sin(i*4.))*s,.19*s,.115,.126,.104,CREAM if i%2==0 else GOLD)

func _lantern(x,y,z):
	tub(x,y+.622,z,.098,1.227,.098,DARK)
	tub(x,y+.124,z,.181,.245,.181,PINE)
	tub(x,y+1.18,z,.39,.078,.39,DARK)
	tub(x,y+1.686,z,.537,.263,.537,JADE,4)
	_light(x,y+1.391,z,.363,.441,.363)
	for s in [-1,1]:box(x+s*.168,y+1.4,z,.03,.4,.03,DARK)

func _glow(x,y,z,r=4.):
	var l=OmniLight3D.new()
	l.position=Vector3(x,y,z)
	l.omni_range=r
	l.light_color=Color("ff993a")
	l.light_energy=.73 if RenderingServer.get_current_rendering_method()=="gl_compatibility" else 2.
	l.light_specular=0.
	_lamps.append(l)
	add_child(l)

func _steam(x,y,z):
	_smoke=Vector3(x,y,z)
	var smoke=SphereMesh.new()
	smoke.radial_segments=7
	smoke.rings=3
	var m=StandardMaterial3D.new()
	m.albedo_color=Color("fff8de97")
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke.material=m
	for i in 4:
		var p=MeshInstance3D.new()
		p.mesh=smoke
		p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		_puffs.append(p)


func _pine():
	tub(0,.51,0,.196,1.,.196,DARK)
	for i in 3:
		var r=1.85-i*.355
		tub(0,.99+i*.494,0,r,1.54-.09*i,r,["24604a","3b8151","58934d"][i],4)

func _orange(scale_factor=1.):
	var home=_pose
	_pose=_pose.scaled_local(Vector3.ONE*scale_factor)
	tub(0,.434,0,.142,.826,.142,OAK)
	rod(Vector3(0,.416,0),Vector3(.243,.8,.023),.085,DARK)
	ball(.032,.986,.025,1.,.852,.942,"337442")
	ball(-.2,1.081,.025,.736,.76,.79,"599641")
	ball(.183,1.198,.012,.805,.718,.793,"80b739")
	ball(-.07,1.369,-.072,.783,.566,.78,"a6c948")
	for i in 7:
		var a=TAU*i/7.
		var x=.495*cos(a)
		var z=.486*sin(a)
		var y=.916+.195*(i%3)
		ball(x,y,z,.217,.209,.222,GOLD if i%3!=1 else "ff7b1b")
		if i%3!=2:ball(x-.033,y+.09,z,.099,.058,.084,JADE,a,.528)
	_pose=home

func _cottage(roofs):
	# Raised sill, plaster infill and exposed oak framing.
	box(0,.188,0,4.685,.288,2.585,DARK)
	box(0,.32,0,4.758,.165,2.635,PINE)
	box(0,1.10,0.,4.359,1.523,2.19,LINEN)
	box(0,.579,.029,4.551,.471,2.329,OAK)
	for i in 5:
		for s in [-1,1]:
			box((i-2)*1.096,1.118,1.108*s,.128,1.647,.132,DARK)
			if i%2==1:
				var x=(i-2)*1.163
				var z=s*1.143
				box(x,1.25,z,.87,.917,.109,OAK)
				_light(x,1.257,z+s*.043,.906,.962,.073)
				box(x,1.25,z+s*.104,.041,.876,.053,DARK)
				box(x,1.25,z+s*.104,.86,.046,.053,DARK)
				box(x,.818,z+s*.091,1.025,.11,.212,PINE)
	for s in [-1,1]:
		box(s*2.183,1.11,0,.112,1.521,2.27,"ecd6a1")
		box(s*2.263,1.03,.137,.102,1.33,.996,OAK)
		for j in 5:box(s*2.32,1.03,-.216+j*.18,.042,1.238,.169,TEA if j%2==0 else SEA)
		box(0,.793,s*1.165,4.64,.11,.105,DARK)
		box(0,1.782,s*1.165,4.69,.265,.147,DARK)
		for i in 5:
			var w=2.45-i*.46
			box(s*2.20,1.995+i*.202,0,.125,.248,w,"f2c181")
	# A gentle kick to the eaves and rows of glazed pantiles.
	for s in [-1,1]:
		box(0,2.238,.767*s,5.15,.193,1.929,DARK,s*.508)
		for i in 5:
			var z=.17+.337*i
			var y=2.769-.248*i+.011*i*i
			var slope=.586-.061*i
			var tile=roofs[(i+1)%3]
			box(0,y-.045,z*s,5.157,.12,.48,tile,s*slope)
			for j in 15:
				var x=(j-7)*.341
				var color=roofs[(j*3+i+int(i*j%5==2))%3]
				box(x,y,z*s,.325,.101,.434,color,s*slope)
				tub(x+.147,y+.033,z*s,.101,.463,.095,color,2,PI*.5+s*slope)
		box(s*2.592,2.313,.777,.12,.164,2.118,"ffe7ad",.527)
		box(s*2.592,2.313,-.777,.12,.164,2.118,"ffe7ad",-.527)
		ball(2.53*s,2.954,0,.229,.222,.284,GOLD)
	tub(0,2.889,0,.211,5.267,.223,roofs[0],2,0,PI*.5)
	for j in 15:
		tub(-2.454+j*.35,2.889,0,.243,.036,.25,roofs[1],2,0,PI*.5)
	box(0,1.032,1.227,.818,1.458,.124,DARK)
	for j in 4:box(-.312+j*.206,1.001,1.291,.193,1.349,.051,JADE if j%2 else SEA)
	ball(.246,.899,1.346,.087,.099,.083,GOLD)
	for j in 3:box(0,.305-j*.109,1.408+j*.21,1.552+j*.113,.171,.349,PINE)
	for i in [-1,1]:
		ball(i*.57,1.59,1.306,.282,.35,.264,RED)
		_light(i*.57,1.589,1.33,.293,.268,.292)
		rod(Vector3(i*.57,1.49,1.267),Vector3(i*.57,1.953,1.267),.042,DARK)
		tub(i*.57,1.394,1.294,.139,.047,.132,GOLD)
	# Gable badge.
	tub(0,2.241,1.468,.781,.136,.781,DARK,2,PI/2.)
	tub(0,2.241,1.553,.681,.08,.681,SAND,2,PI/2.)
	tub(0,2.241,1.611,.608,.054,.608,JADE,2,PI/2.)
	if plan==0:
		ball(0,2.183,1.67,.348,.341,.118,GOLD)
		ball(.097,2.403,1.67,.218,.121,.089,LEAF,0,.376)
	if plan==1:
		ball(0,2.24,1.664,.337,.216,.109,LINEN)
		for s in [-1.,1.]:ball(.179,2.243+.056*s,1.675,.18,.1,.061,LINEN,0,s*.688)
		ball(-.082,2.255,1.719,.066,.072,.05,STEEL)
	if plan==2:
		ball(0,2.157,1.663,.395,.204,.079,LINEN)
		box(0,2.241,1.675,.466,.046,.062,GOLD)
		for i in [-1,0,1]:box(i*.093,2.365,1.67,.029,.129,.033,CREAM,0,0,-.17)
	box(1.447,2.791,-.645,.557,.915,.535,OAK)
	for i in 3:box(1.447,2.616+i*.217,-.645,.564,.055,.569,"e4b86f")
	box(1.447,3.247,-.645,.706,.173,.702,RED)

func _fence(x,z,length,yaw):
	_group(x,0,z,yaw)
	for s in [0,1]:
		box(length/2.,.298+s*.28,0,length,.115,.091,"ffecbb")
	for i in 5:
		box(i*length/4.,.438,0,.149,.84,.152,LINEN)
		tub(i*length/4.,.912,0,.197,.147,.197,SAND,4)
	_group()

func _box_fruit(x,y,z,seed=false):
	box(x,y+.145,z,.576,.255,.575,OAK)
	for j in 2:
		box(x,y+.121+j*.14,z,.641,.102,.604,SAND if j else PINE)
	for i in [-1,1]:
		for j in [-1,1]:
			box(x+.28*i,y+.163,z+.281*j,.075,.308,.073,"f3b874")
			var u=x+.136*i
			var v=z+.136*j
			ball(u,y+.329,v,.239,.241,.24,MOSS if seed else GOLD)
			if seed:ball(u+.055*i,y+.432,v,.162,.275,.118,LEAF,.0,-.49*i)

func _crate():
	_box_fruit(0,0,0)
	ball(0,.426,0,.253,.251,.237,"ff8833")

func _egret():
	tub(0,.028,0,.66,.044,.666,"6eb4a1")
	for s in [-1,1]:rod(Vector3(.07*s,.025,.045*s),Vector3(.052*s,.413,0),.031,GOLD)
	ball(0,.416,0,.312,.296,.524,CREAM)
	for s in [-1,1]:ball(.123*s,.429,-.064,.11,.181,.413,"e5e8de")
	rod(Vector3(0,.44,.185),Vector3(0,.607,.151),.103,CREAM)
	rod(Vector3(0,.607,.151),Vector3(0,.742,.228),.104,CREAM)
	ball(0,.781,.257,.191,.192,.217,CREAM)
	rod(Vector3(0,.784,.332),Vector3(0,.757,.596),.061,GOLD)
	for s in [-1,1]:ball(.078*s,.815,.313,.052,.045,.046,STEEL)
	for j in 3:
		var a=Vector3(-.276+.062*j,.031,-.183)
		rod(a,a+Vector3(.063*(j-1),.277-j*.041,0),.042,MOSS)

func _orchard():
	_group(.03,0,-3.114)
	_cottage(["c64030","df502b","f27937"])
	_group()
	_steam(1.477,3.303,-3.77)
	_glow(.03,1.369,-.824,4.8)
	for s in [-1,1]:
		_group(4.01*s,0,-2.648,.28*s,1.06)
		_pine()
		_group(5.098*s,0,-1.436,0,.931)
		_pine()
		_group(3.045*s,0,-3.39,0,.736)
		_pine()
		_fence(2.401*s,-1.41,2.408,s*.365+(.0 if s==1 else PI))
	_group()
	for i in 7:
		tub(-.258+.14*cos(i*3.),.064,-.803+i*.875,1.146,.054,1.122,"eac172")
	for i in 3:
		var z0=-.525+i*1.594
		box(-2.911,.096,z0,3.985,.151,1.387,"845033")
		box(-2.913,.185,z0,3.969,.044,1.32,"bd7749")
		for s in [-1,1]:box(-2.914,.21,z0+.663*s,4.015,.117,.075,"f5bc75")
	for i in 2:
		box(-2.382,.118,4.049+i*.632,2.465,.123,.57,"a26640")
		box(-2.379,.189,4.049+i*.632,2.438,.049,.547,CLAY)
	for i in 7:
		box(1.781,.109,.066+i*.482,2.934,.11,.461,SAND if i%3 else "dd984d")
	for s in [-1,1]:
		box(1.781+s*1.373,.189,1.481,.11,.112,3.455,OAK)
	# A sorting station with a miniature scale.
	box(1.699,.196,-.697,2.661,.266,.754,OAK)
	box(1.699,.39,-.697,2.883,.154,.801,SAND)
	_box_fruit(1.021,.463,-.703,true)
	tub(2.395,.596,-.721,.408,.267,.405,SEA)
	tub(2.395,.817,-.721,.632,.149,.654,RED)
	for j in 4:
		var a=j*PI*.5
		ball(2.395+.153*cos(a),.952,-.721+.16*sin(a),.24,.233,.237,GOLD)
	tub(4.274,.068,1.047,2.792,.114,4.392,"ead697",3)
	tub(4.274,.133,1.047,2.609,.079,4.131,"469b95",3)
	tub(4.129,.079,2.827,1.965,.092,2.399,"60b6a1")
	tub(3.58,.082,3.69,1.857,.072,1.75,"5ba5a4")
	_lantern(-.829,.062,4.637)
	_lantern(2.753,.062,3.477)
	_glow(.482,1.278,3.854,4.42)
	_glow(4.018,1.361,1.778,3.424)
	_group(1.317,.06,4.332)
	_bush(1.14)
	_group()
	# Back rows fill first, then short saplings in the nursery nearest shore.
	_part=0
	for i in 20:
		_count=i+1
		if i<12:
			_group(-4.39+(i%4)*.99,.22,-.532+int(i/4)*1.608,i*.743,.908+.09*cos(i*5.27))
			_orange()
		else:
			_group(-3.262+(i%4)*.59,.223,4.069+int((i-12)/4)*.63,i*.687,.487)
			_orange()
	_part=1
	for i in 20:
		_count=i+1
		_group(.751+(i%4)*.687,.17+int(i/16)*.504,.113+(int(i/4)%4)*.812,.024*sin(i))
		_crate()
	_part=2
	for i in 20:
		_count=i+1
		if i<3:
			_group([4.056,4.683,3.809][i],.163,[.237,1.235,2.24][i],[-.811,.964,-.51][i],1.27)
			_egret()
		else:
			var a=(i-3)*.371
			_group(4.134+1.133*sin(a),.186,1.244+1.825*cos(a),a,.664)
			if i in [4,8,11,15,19]:_egret()
			else:_bush(.551)


func _beacon():
	# Hand-painted red bands on a tapered little harbour tower.
	tub(0,.179,0,1.673,.345,1.673,STEEL)
	for i in 6:
		var w=1.36-.086*i
		tub(0,.519+.369*i,0,w,.38,w,RED if i%2 else CREAM)
		if i in [1,3]:tub(0,.541+.369*i,.007+w*.5,.257,.062,.259,STEEL,2,PI/2.)
	tub(0,2.627,0,1.419,.109,1.419,DARK)
	_light(0,3.018,0,.827,.933,.827)
	for i in 9:
		var a=i*TAU/9.
		tub(.624*sin(a),2.818,.624*cos(a),.046,.351,.046,STEEL)
		if i%2==1:tub(.387*sin(a),3.035,.387*cos(a),.061,.87,.055,DARK)
		rod(Vector3(.625*sin(a),2.989,.625*cos(a)),Vector3(.625*sin(a+TAU/9.),2.989,.625*cos(a+TAU/9.)),.045,STEEL)
	tub(0,3.477,0,1.236,.449,1.236,RED,4)
	ball(0,3.708,0,.183,.254,.183,GOLD)
	box(0,.697,.671,.475,.769,.056,OAK)
	box(0,.702,.712,.344,.667,.044,SEA)

func _sloop():
	_part=-2
	_boat=Node3D.new()
	add_child(_boat)
	for j in 5:
		var a=.723+j*.079
		tub(0,.068*j,0,3.545*a,.073,1.484*a,[OAK,RED,RED,LINEN,DARK][j])
	tub(0,.302,0,3.512,.072,1.379,SAND)
	for i in [-1,1]:
		box(0,.39,i*.629,1.909,.095,.083,DARK)
		for j in 3:box(-.746+j*.691,.264,i*.747,.148,.164,.091,SEA)
	for j in 3:
		box((j-1)*1.052,.389,0,.301,.09,1.154,PINE)
	for j in [-1,0,1]:
		var a=.895+j*.081
		tub(0,.338+j*.038,0,3.559*a,.062,1.411*a,OAK if j==0 else RED)
	tub(0,.407,0,3.216,.078,1.265,SAND)
	box(-.375,.537,0,1.369,.291,1.12,SEA)
	for s in [-1,1]:
		for j in [-1,1]:
			tub(-.375+j*.615,.808,.482*s,.061,.79,.064,DARK)
		for i in 7:
			box(-1.075+i*.223,1.205,.316*s,.231,.079,.75,RED if i%2==0 else LINEN,s*.291)
			ball(-1.075+i*.223,1.051,.649*s,.242,.226,.083,RED if i%2==0 else LINEN)
		tub(-.235,.673,.712*s,.416,.091,.416,LINEN,2,PI/2.)
		tub(-.235,.669,.767*s,.24,.048,.24,RED,2,PI/2.)
	_light(-.379,.954,.017,.293,.322,.295)
	_box_fruit(.884,.441,-.057,true)
	tub(1.42,.998,0,.057,1.249,.053,DARK)
	for i in 5:
		box(1.469+i*.097,1.463-.018*i,.049*sin(i*.81),.11,.247-.034*i,.039,GOLD if i%3==0 else RED)
	ball(1.416,1.662,0,.117,.127,.117,GOLD)
	rod(Vector3(.214,.564,.693),Vector3(1.193,-.076,1.314),.049,OAK)
	ball(1.13,-.011,1.27,.495,.066,.205,PINE,-.592,-.37)

func _lotus(i):
	var a=float(i)*1.218
	tub(0,.019,0,.886,.056,.827,"2c7c62")
	tub(0,.058,0,.824,.04,.781,"6cb64d" if i%3 else "4ba450")
	for j in 3:
		var k=TAU*j/3.+a
		ball(.239*sin(k),.083,.239*cos(k),.183,.028,.306,"95c851",k)
	rod(Vector3(.07,.033,-.071),Vector3(.07,.166,-.079),.039,MOSS)
	for j in 6:
		var k=TAU*j/6.+a
		var p=Vector3(.072+.113*cos(k),.165,-.073+.113*sin(k))
		_put(1,p,Vector3(.26,.131,.161),["ef6897","f78c9b",CREAM,"ffafb1"][i%4],Basis(UP,-k)*Basis(Vector3.BACK,.562))
	ball(.071,.221,-.073,.172,.136,.168,GOLD)

func _float_plant():
	for s in [-1,1]:
		box(.346*s,.012,0,.087,.166,.831,DARK)
		tub(.361*s,.166,-.308,.091,.295,.091,OAK)
	box(0,.049,0,.797,.117,.736,PINE)
	_box_fruit(0,.092,0,true)
	ball(0,.671,0,.211,.21,.225,LEAF)
	ball(.124,.626,0,.175,.131,.142,LINEN)

func _tide():
	_group(.713,0.,-3.3,.039,.875)
	_cottage(["21636d","227e7e","439d98"])
	_group(-2.782,.042,-2.37,0.,1.081)
	_beacon()
	_group(3.365,0.,-2.263,.192,1.05)
	_pine()
	_group(3.987,0.,-1.72,.192,.641)
	_pine()
	_fence(1.824,-.288,2.06,.314)
	_group()
	_glow(-2.677,2.8,-1.11,3.58)
	_glow(.523,1.483,-1.198,4.35)
	_glow(.167,1.134,3.09,4.)
	_steam(1.929,2.871,-3.935)
	for i in 5:tub(.221+.136*sin(i*3.),.039,-1.246+i*.487,1.392,.058,.806,"e9bc6f")
	for i in 6:
		var z0=.944+i*.255
		box(.227,.12,z0,2.155,.166,.235,SAND if i%3 else CLAY)
		if i==0 or i==5:
			for s in [-1,1]:
				tub(.225+.988*s,-.092,z0,.176,1.311,.171,DARK)
				tub(.225+.988*s,.533,z0,.21,.085,.214,SAND)
				tub(.225+.988*s,.362,z0,.207,.164,.195,LINEN)
	for s in [-1,1]:
		_lantern(.227+1.069*s,.197,1.376)
		_group(2.052*s,.06,.323,.243*s,1.18)
		_bush(.942)
		_group()
	_group(-3.571,.043,-.529,-.761,1.06)
	_egret()
	_group(-1.361,.053,-1.087,1.075,.88)
	_egret()
	_group()
	_sloop()
	_part=0
	for i in 20:
		_count=i+1
		var u=i%4
		var v=int(i/4)
		_group(-5.361+u*.941+.23*v,-.493,-.315+.976*u+.937*v-.042*u*v,float(i)*.869,.972-.069*cos(i*1.6))
		_lotus(i)
	_part=1
	_group()
	for i in 20:
		_count=i+1
		var z0=2.458+.144*i
		box(.221,.12,z0,1.907,.113,.137,CLAY if i%3 else SAND)
		if i%4==0:
			for s in [-1,1]:
				tub(.221+.887*s,-.133,z0,.129,1.063,.133,OAK)
				tub(.221+.887*s,.362,z0,.143,.067,.145,SAND)
	_part=2
	for i in 20:
		_count=i+1
		var u=int(i/5)
		var v=i%5
		_group(5.32-.917*u-.052*v,-.362,-.237+.832*v+u*1.047,-.037)
		_float_plant()


func _pot(cx,cz):
	_group(cx,.04,cz,0,.996)
	tub(0,.232,0,2.265,.47,2.265,DARK)
	for k in 13:
		var a=TAU*k/13.
		if sin(a)>.68:continue
		for i in 3:
			var b=a+i*.038
			box(.918*cos(b),.205+i*.25,.918*sin(b),.372,.225,.43,PINE if (i+k)%3==0 else OAK,0,-b)
	for j in 4:
		var a=float(j)*.475
		rod(Vector3(.273*cos(a*4.),.148,.533),Vector3(.61*cos(a*4.),.146,1.061),.178,PINE)
		_part=0
		_count=1
		tub(-.379+.238*j,.466,.893,.288,.371+.29*cos(j*.46),.281,COPPER,4)
		_light(-.232+.148*j,.416,1.023,.202,.423,.18)
		_part=-1
	ball(0,.992,0,2.037,.733,2.071,"294650")
	for s in [-1,1]:box(1.*s,1.242,0,.557,.171,.191,STEEL)
	tub(0,1.278,0,2.045,.197,2.041,STEEL)
	tub(0,1.374,0,2.088,.091,2.079,"597271")
	tub(0,1.422,0,1.895,.026,1.895,STEEL)
	_part=0
	_count=1
	tub(0,1.423,0,1.867,.063,1.869,"e89f3b")
	for j in 11:
		var a=1.88*j
		ball(.659*cos(a),1.472,.598*sin(a),.187,.132,.234,[CREAM,COPPER,LEAF][j%3],a)
	ball(.012,1.435,0,.61,.093,.619,SAND)
	rod(Vector3(-.377,1.38,-.173),Vector3(-1.141,2.383,-.291),.12,PINE)
	ball(-1.141,2.383,-.291,.189,.188,.177,OAK)
	_part=-1
	_group()
	_steam(cx,1.52,cz)
	_glow(cx,.686,cz+1.229,4.12)

func _table(cx,cz):
	_group(cx,.04,cz)
	for s in [-1,1]:
		for j in [-1,1]:
			box(1.722*s,.399,.607*j,.175,.769,.182,DARK)
			box(1.667*s,.221,1.146*j,.137,.433,.119,OAK)
		box(0,.458,1.146*s,4.133,.117,.35,PINE)
		box(0,.662,.737*s,4.02,.178,.105,OAK)
	for j in 5:
		box(0,.806,-.716+.357*j,4.301,.14,.338,SAND if j%2 else "e39a54")
	box(.338,.898,0,.396,.045,1.83,RED)
	for s in [-1,1]:
		box(.338,.775,s*.928,.458,.29,.036,RED)
		box(.338,.684,s*.949,.458,.032,.019,LINEN)
	tub(.338,1.024,0,.286,.277,.282,SEA)
	tub(.338,1.179,0,.219,.104,.229,TEA)
	for j in 3:
		rod(Vector3(.338,1.216,0),Vector3(.114+j*.211,1.445+.213*sin(2.287*j),-.06),.023,MOSS)
		ball(.114+j*.211,1.48+.213*sin(2.287*j),-.06,.175,.156,.169,LINEN if j==0 else GOLD)
	_group()

func _soup():
	tub(0,.027,0,.296,.062,.292,SEA)
	ball(0,.126,0,.551,.207,.529,SEA)
	tub(0,.188,0,.536,.068,.539,CREAM)
	tub(0,.228,0,.491,.039,.488,"e27229")
	ball(.058,.252,.058,.096,.069,.115,MOSS)
	ball(-.07,.247,-.044,.154,.072,.108,LINEN)
	for i in [0,1]:
		rod(Vector3(.271+.078*i,.052,-.311),Vector3(.316+i*.074,.051,.299),.027,OAK)

func _pottery():
	for j in 2:
		var x=-.12+j*.24
		ball(x,.112,0,.221,.171,.218,"319298")
		tub(x,.204,0,.229,.035,.23,LINEN)
		tub(x,.223,0,.158,.017,.155,SEA)
		tub(x,.049,0,.135,.069,.135,TEA)

func _commons():
	# Flat rooftop beds over a timber workshop, alongside an open kitchen.
	_group(-1.845,.023,-2.754,-.125,.808)
	_cottage(["164e52","287365","378a77"])
	_group()
	box(1.655,.925,-2.323,3.65,1.831,2.703,"f3c58c")
	box(1.655,.25,-2.321,3.766,.469,2.767,"ba6541")
	for s in [-1.,1.]:
		box(1.653+s*1.828,.969,-2.319,.142,1.862,2.78,DARK)
		box(1.651,1.48,-2.321+s*1.371,3.786,.753,.111,OAK)
		for i in 4:
			var x=.395+.863*i
			var z=-2.322+s*1.368
			box(x,.979,z,.804,1.228,.196,DARK)
			_light(x,1.009,z+s*.081,.868,1.421,.162)
			for j in [-1,1]:
				box(x+.119*j,1.011,z+s*.196,.049,1.143,.047,DARK)
				box(x,.945+j*.201,z+s*.198,.733,.048,.045,DARK)
	# Rooftop railing with terracotta end caps.
	box(1.651,1.861,-2.321,4.071,.207,3.183,DARK)
	for j in 8:box(-.093+j*.498,2.006,-2.321,.477,.093,3.121,CLAY if j%3 else PINE)
	for s in [-1,1]:
		box(1.662,2.143,-2.32+s*1.537,4.127,.156,.097,RED)
		for j in 6:box(-.335+j*.806,2.223,-2.32+s*1.541,.101,.389,.117,SAND)
		box(1.655+s*1.988,2.149,-2.325,.108,.118,3.117,RED)
	for j in 13:
		var x=-.216+j*.322
		box(x,1.777,-.693,.331,.074,.709,COPPER if j%2==0 else CREAM,-.274)
		ball(x,1.644,-.357,.345,.309,.113,RED if j%2==0 else LINEN)
	for i in 7:tub(0,.047,-.73+.911*i,1.121,.054,1.184,"ebc779")
	_group(-4.437,0,-2.18,0,1.12)
	_pine()
	_group(4.311,0,-2.275,0,1.05)
	_pine()
	_group()
	_pot(-2.962,-.156)
	_glow(1.544,1.081,-.132,3.792)
	_glow(-.12,1.727,2.844,5.39)
	_table(-1.49,2.925)
	# The potter keeps the bowls in pairs, one for a guest and one for a neighbour.
	for s in [-1,1]:box(2.775+s*1.289,.481,.773,.145,.848,1.786,OAK)
	for j in 5:box(2.775,.926,.108+j*.367,2.944,.158,.345,PINE if j==0 else SAND)
	for i in 4:box(2.781,.677,.044+.382*i,2.76,.184,.365,OAK)
	for j in 6:box(3.996,.337,2.154+j*.224,.838,.119,.211,CLAY)
	for k in 3:
		tub(1.548+k*.619,.194,2.519,.585,.275,.586,OAK)
		tub(1.548+k*.619,.49,2.519,.366,.535,.366,DARK)
		tub(1.548+k*.619,.723,2.519,.573,.172,.573,PINE)
		tub(1.548+k*.619,.872,2.519,.542,.082,.542,LINEN)
		ball(1.548+k*.619,.984,2.519,.322,.315,.331,SEA)
		tub(1.549+k*.619,1.106,2.519,.21,.074,.209,TEA)
		tub(1.549+k*.619,1.157,2.519,.243,.058,.245,LINEN)
		tub(1.55+k*.619,.452,3.188,.469,.122,.456,PINE)
		tub(1.55+k*.619,.262,3.188,.221,.396,.218,OAK)
		tub(1.55+k*.619,.081,3.188,.388,.063,.374,DARK)
	_group(4.055,.433,2.588,0,1.04)
	_bush(.928)
	_group()
	for s in [-1,1]:
		_lantern(4.497*s,.06,1.717)
		_fence(s*4.843,-1.28,2.411,PI*.5)
	# A string of lanterns, tied to the eaves.
	for i in 9:
		var t=i/8.
		var a=Vector3(-3.78+t*3.55,2.02-.397*sin(PI*t),-.974+.246*t)
		if i<8:
			var u=(i+1)/8.
			rod(a,Vector3(-3.78+u*3.55,2.02-.397*sin(PI*u),-.974+.246*u),.024,DARK)
		if i%2==0:
			ball(a.x,a.y-.143,a.z,.275,.333,.275,RED)
			_light(a.x,a.y-.148,a.z,.284,.224,.282)
	_part=0
	for i in 20:
		_count=i+1
		var x=-3.346+(i%5)*.702+(.689 if i%5>=3 else 0.)
		_group(x,.882,[2.245,3.592,2.693,3.147][int(i/5)],.0,.763)
		_soup()
	_part=1
	for i in 20:
		_count=i+1
		_group(1.703+(i%5)*.544,1.003,.058+int(i/5)*.395,-.132,.92)
		_pottery()
	_part=2
	for i in 20:
		_count=i+1
		_group(.106+(i%5)*.778,2.061,-3.324+int(i/5)*.685,.022*sin(i),.846)
		_box_fruit(0.,0.,0.,true)
		tub(0,.648,0,.059,.365,.069,OAK)
		ball(0,.887,0,.441,.414,.414,MOSS)
		ball(.141,.936,0,.339,.316,.345,LEAF)
		ball(-.066,.83,.161,.156,.173,.162,GOLD)

