extends RefCounted

# Batches each moving piece into one draw. In local space +Z follows the rod,
# +X is the crank axle and +Y is the top of the blank.
const Geo=preload("res://cave_shapes.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const BASE=.25
const LENGTH=2.43
const HEIGHT=[.124,.203,.23,.157,.219,.17,.161,.237,.156]
const METAL="292d37"
const BEND="""
shader_type spatial;
render_mode specular_schlick_ggx;
uniform float sweep=0.12;
void vertex(){
	if(VERTEX.z>0.25){
		float arc=(VERTEX.z-0.25)/2.43*sweep;
		float sn=sin(arc);
		float cs=cos(arc);
		float radius=2.43/sweep;
		VERTEX.yz=vec2((cs-1.0)*radius+cs*VERTEX.y,0.25+sn*(radius+VERTEX.y));
		NORMAL.yz=mat2(vec2(cs,sn),vec2(-sn,cs))*NORMAL.yz;
	}
}
void fragment(){
	ALBEDO=OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	ROUGHNESS=.49;
	if(COLOR.g>.57){METALLIC=.21;EMISSION=COLOR.rgb*.11;}
}
"""
const LINE="""
shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
uniform vec3 guide;
uniform vec3 bob;
uniform vec3 belly;
vec3 thread(float t) {
	return mix(guide,bob,t)+belly*(4.*t*(1.-t));
}
void vertex(){
	vec4 a=PROJECTION_MATRIX*VIEW_MATRIX*vec4(thread(UV.x),1.);
	vec4 b=PROJECTION_MATRIX*VIEW_MATRIX*vec4(thread(UV.x+.01),1.);
	vec2 d=(a.xy/max(.00001,a.w)-b.xy/max(.00001,b.w))*VIEWPORT_SIZE;
	vec2 normal=vec2(-d.y,d.x)/max(.0001,length(d));
	a.xy+=normal*max(1.95,VIEWPORT_SIZE.y*.00305)*UV.y*a.w/VIEWPORT_SIZE;
	POSITION=a;
}
void fragment(){
	float q=abs(UV.y);
	vec3 col=mix(vec3(.98,.912,.708),vec3(.027,.074,.079),smoothstep(.21,.77,q));
	ALBEDO=col;
	ALPHA=1.-smoothstep(.62,1.,q);
}
"""
const SWIM="""
shader_type spatial;
uniform float phase=0.;
uniform float tail=0.;
uniform float wings=0.;
void vertex(){
	float x=smoothstep(.06,.55,-VERTEX.x);
	VERTEX.z+=x*tail*sin(phase+VERTEX.x*3.);
	VERTEX.z+=smoothstep(.12,.46,abs(VERTEX.y))*wings*cos(phase+VERTEX.x*2.);
}
void fragment(){
	ALBEDO=OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	float glint=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	EMISSION=COLOR.rgb*(.126+glint*.135);
	ROUGHNESS=.38;
}
"""

static func mat(code):
	var m=ShaderMaterial.new()
	var s=Shader.new()
	s.code=code
	m.shader=s
	return m

static func ribbon(parent):
	var m=ArrayMesh.new()
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	var points=PackedVector3Array()
	var uv=PackedVector2Array()
	var ids=PackedInt32Array()
	for j in 19:
		for side in [-1.,1.]:
			points.append(Vector3(float(j)/18.,side,0.))
			uv.append(Vector2(float(j)/18.,side))
		if j==18:break
		var n=j*2
		ids.append_array([n,n+1,n+2,n+2,n+1,n+3])
	a[Mesh.ARRAY_VERTEX]=points
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_INDEX]=ids
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var line=MeshInstance3D.new()
	line.mesh=m
	line.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.material_override=mat(LINE)
	parent.add_child(line)
	return line

static func stick(parent,level,flex,lite):
	var pole=Geo.new(lite)
	var finish=["9b5322","25654e","2c547a"][level]
	var glint=["ffd271","eac592","82ffef"][level]
	pole.tube(-Z*.193,Z*.26,.052,"754026",.86,10)
	pole.tube(-Z*.21,-Z*.159,.055,METAL,1.,10)
	for t in [-.164,-.099,.091,.211,.253]:
		pole.tube(Z*t,Z*(t+.026),.056,glint,.99,9)
	var centre=Vector3(.067,-.067,.074)
	pole.tube(centre-X*.108,centre+X*.077,.086,METAL,1.,13)
	for side in [-1.,1.]:
		var d=centre+X*side*.084
		pole.tube(d-X*.015,d+X*.015,.1,glint,1.,13)
		pole.tube(d,d+X*side*.022,.075,"446363" if level==1 else "bc4e27",1.,13)
		pole.tube(d,d+X*side*.029,.036,glint,.92,10)
	for j in 22:
		var u=j/22.
		var a=BASE+LENGTH*u
		var z=BASE+LENGTH*(j+1)/22.
		var radius=.042-.025*u
		pole.tube(Z*a,Z*z,radius,finish,.978,8)
		if j in [0,1,6,11,16,19,21]:
			pole.tube(Z*a,Z*(a+.039),radius+.004,glint,1.,9)
			if j>1:
				var loop=Z*a-Y*(radius+.025)
				for part in 7:
					var x=part*TAU/7.
					var y=(part+1)*TAU/7.
					pole.tube(loop+(X*cos(x)+Y*sin(x))*.026,loop+(X*cos(y)+Y*sin(y))*.026,.009,METAL,1.,5)
		var thread_a=Z*a-Y*(radius+.026)
		var thread_b=Z*z-Y*(radius+.024)
		pole.tube(thread_a,thread_b,.006,"fff1b4",1.,4)
	pole.pod(Z*(BASE+LENGTH),Vector3(.033,.033,.042),glint)
	var mesh=pole.bake(parent,flex)
	mesh.extra_cull_margin=2.
	return mesh

static func crank(parent,material,lite):
	var handle=Geo.new(lite)
	handle.tube(Vector3.ZERO,-Y*.054,.016,"e9bd54")
	handle.tube(-Y*.054,X*.072-Y*.054,.027,"533b2b",1.17,8)
	handle.pod(X*.072-Y*.054,Vector3(.044,.033,.032),"f39537")
	return handle.bake(parent,material)

static func buoy(parent,lite):
	var g=Geo.new(lite)
	g.pod(Vector3.ZERO,Vector3(.127,.153,.127),"fff5bd",Vector3.ZERO,16)
	g.tube(Y*.017,Y*.098,.131,"f9371b",.833,14)
	g.pod(Y*.093,Vector3(.109,.088,.109),"ef4126",Vector3.ZERO,14)
	g.tube(-Y*.03,-Y*.009,.132,"293542",1.,14)
	g.tube(Y*.166,Y*.338,.022,"392727")
	g.pod(Y*.328,Vector3.ONE*.056,"ffbe21",Vector3.ZERO,12)
	g.pod(Vector3(-.018,.347,.029),Vector3.ONE*.023,"fff7ae")
	g.tube(-Y*.153,-Y*.236,.023,"853326")
	var m=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.emission_enabled=true
	m.emission=Color("413f2e")
	m.roughness=.54
	return g.bake(parent,m,false)

# A lit tapered body with separate dorsal, pelvic, pectoral and tail fins.
# Both flanks have eyes and markings so that the model can turn in flight.
static func fish(parent,id,material,lite):
	var g=Geo.new(lite)
	var back=Color(["36949f","db7148","efa428","419794","568db5","94568a","3d91bf","de5581","4058a2"][id])
	var belly=back.lightened(.72).lerp(Color("fff4ce"),.44)
	var dark=back.darkened(.34)
	var fin=Color(["73c9cb","ff9746","ec7634","3e8f89","6cb5cc","f8a642","93d5dc","ff9952","e9ac49"][id])
	var h=HEIGHT[id]
	var depth=.112+h*.203
	if id==5:
		g.pod(Vector3.ZERO,Vector3(.38,.195,.12),back,Vector3.ZERO,16)
		g.pod(Vector3(.022,-.054,0),Vector3(.348,.156,.126),belly,Vector3.ZERO,16)
		for side in [-1.,1.]:
			g.pod(Vector3(-.072,.171*side,0),Vector3(.301,.128,.074),back,Vector3(0,0,-side*.65),14)
			g.tube(Vector3(-.156,.246*side,0),Vector3(-.347,.489*side,0),.112,back,.032,13)
			g.tube(Vector3(-.198,.326*side,.012),Vector3(-.349,.495*side,0),.055,fin,.035,10)
		g.tube(-X*.301,Vector3(-.721,-.044,0),.034,dark,.52,8)
		g.tube(Vector3(-.708,-.044,0),Vector3(-.862,.077,0),.018,dark,.01,7)
		g.tube(Vector3(-.286,0,0),Vector3(-.41,.05,0),.05,fin,.03,7)
	else:
		g.pod(Vector3.ZERO,Vector3(.418,h,depth),back,Vector3.ZERO,20)
		g.pod(Vector3(.039,-h*.405,0),Vector3(.362,h*.655,depth*.955),belly,Vector3.ZERO,18)
		g.tube(-X*.274,-X*.436,h*.522,dark,.395,10)
		for sign_y in [-1.,1.]:
			var spin=-.568*sign_y
			g.pod(Vector3(-.473,.077*sign_y,0),Vector3(.137,.061,.034),fin,Vector3(0,0,spin),11)
			g.tube(Vector3(-.425,.078*sign_y,0),Vector3(-.624,.204*sign_y,.007),.059,fin,.022,8)
			g.tube(Vector3(-.481,.135*sign_y,.001),Vector3(-.627,.209*sign_y,.003),.021,belly,.024,7)
		g.pod(Vector3(-.112,h*.881,0),Vector3(.175,.078,.036),fin,Vector3(0,0,-.291),11)
		for j in 4:
			var p=X*(.007-.064*j)+Y*(h*.889)
			g.tube(p,p-X*.082+Y*(.075+.016*(3-j)),.027,dark,.02,6)
		g.pod(Vector3(-.111,-h*.949,0),Vector3(.114,.049,.024),fin,Vector3(0,0,.433))
	for side in [-1.,1.]:
		var flank=Vector3(0,0,side*depth)
		if id!=5:
			g.pod(Vector3(.028,-.062,.001)+flank*.966,Vector3(.127,.056,.031),fin,Vector3(0,0,.355))
			g.pod(Vector3(.097,-.051,0)+flank*1.108,Vector3(.024,.031,.014),fin.lightened(.32))
			if id in [0,3,6]:
				for j in (1 if id==0 else 2):
					g.pod(Vector3(-.044,.023+j*.045,0)+flank*(1.-j*.08),Vector3(.255,.011,.017),belly)
			elif id in [1,4,7]:
				for j in 4:
					g.pod(Vector3(-.209+.103*j,h*.435,0)+flank*(.846-.126*absf(j-2.)*.51),Vector3(.026,h*.496,.027),dark,Vector3(0,0,-.277),9)
		if id in [2,5,7,8]:
			for j in 8:
				var x=-.212+.076*(j%4)
				var y=h*(.608-.306*(j/4))
				var z=depth*sqrt(maxf(.05,1.-pow(x/.418,2)-pow(y/h,2)))
				if id==5:z=.113
				g.pod(Vector3(x,y,z*side),Vector3.ONE*.018,"ffe495",Vector3.ZERO,7)
		var eye=Vector3(.241,h*.214,side*(.088 if id==5 else depth*.784))
		g.pod(eye,Vector3(.067,.069,.03),"fff8d9",Vector3.ZERO,14)
		g.pod(eye+Z*side*.022,Vector3(.048,.053,.022),"24323c",Vector3.ZERO,13)
		g.pod(eye+Vector3(.013,.019,.039*side),Vector3.ONE*.016,"fffbec")
		g.pod(Vector3(.245,-.045,.109*side),Vector3(.034,.017,.012),"ff9970")
	g.pod(Vector3(.372,-.031,0),Vector3(.052,.021,.069),"f29167")
	return g.bake(parent,material)
