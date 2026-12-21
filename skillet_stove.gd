extends Node3D
## Copper charcoal braziers and enamel tile counter. All dimensions in metres.
const Clay=preload("res://hearth_prop.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const GOLD="efac58"
const HONEY="ffda85"
const COPPER="b95f32"
const PATINA="653225"
const JADE="2b756b"
const IRON="2a2730"
const FIRE="""
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 state;
varying vec3 ember;
void vertex(){
	// R is the heat within a coal, G identifies the moving tips.
	float t=state.z;
	float pulse=sin(t*8.0+VERTEX.x*29.0+VERTEX.z*11.0);
	float f=COLOR.g;
	VERTEX.y=mix(VERTEX.y,0.843+(VERTEX.y-0.843)*sqrt(state.x)*(0.94+pulse*0.13),f);
	VERTEX.x+=f*0.011*pulse;
	float facet=0.84-0.36*NORMAL.y+0.145*NORMAL.x;
	float warmth=clamp(mix(facet,1.08,f)*state.x*(1.03+0.066*pulse+0.045*sin(t*13.3-VERTEX.x*22.0))*(0.48+COLOR.r),0.0,1.65);
	vec3 coals=mix(vec3(0.184,0.146,0.168)*facet,vec3(0.95,0.165,0.047),smoothstep(0.0,0.53,warmth));
	coals=mix(coals,vec3(1.6,0.67,0.076),smoothstep(0.38,1.13,warmth));
	ember=mix(coals,vec3(1.8,1.29,0.61),smoothstep(1.04,1.59,warmth));
}
void fragment(){ALBEDO=ember;}
"""
const HAZE="""
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec3 state;
varying vec4 vapor;
void vertex(){
	// Steam ribbons move on the cooking clock, so pausing freezes the plume.
	float t=state.z;
	if(COLOR.b>0.5){
		float u=COLOR.r;
		float j=COLOR.g*6.28;
		float wave=sin(8.4*u-t*3.3+j);
		VERTEX.x+=wave*(0.012+0.018*u)+0.041*u*u;
		VERTEX.y+=0.03*u*sin(4.3*t+j);
		VERTEX.z+=0.014*cos(5.3*u-t*2.1+j);
		float eddy=0.68+0.32*cos(7.0*u-t*3.6+j);
		vapor=vec4(1.0,0.945,0.83,COLOR.a*state.y*eddy*0.44);
	}else{
		float flicker=0.92+0.08*sin(t*11.0+VERTEX.x*24.0);
		vapor=vec4(1.0,0.32+0.16*state.x,0.065,COLOR.a*state.x*flicker);
	}
}
void fragment(){ALBEDO=vapor.rgb; ALPHA=vapor.a;}
"""
var _embers:Array[ShaderMaterial]=[]
var _haze:Array[ShaderMaterial]=[]

func heat(k:int,power:float,sizzle:float,clock:float)->void:
	var state=Vector3(clampf(power,0.,1.),clampf(sizzle,0.,1.),clock+2.37*k)
	_embers[k].set_shader_parameter("state",state)
	_haze[k].set_shader_parameter("state",state)

func _finish(alpha=false)->StandardMaterial3D:
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=.68
	mat.metallic_specular=.28
	if alpha:
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat

func build(_h,lite:bool)->void:
	var clay=Clay.new(lite)
	var shade=Clay.new(lite)
	_counter(clay,shade)
	var flames=Shader.new()
	flames.code=FIRE
	var wisps=Shader.new()
	wisps.code=HAZE
	for k in 3:
		var at=Vector3((k-1)*.8,0.,.16)
		_brazier(clay,shade,at,k)
		_effect(at,lite,flames,wisps)
		heat(k,0.,0.,0.)
	clay.bake(self,_finish())
	shade.bake(self,_finish(true),false)

func _counter(m,shade):
	# Turned legs with tapered feet, rails, and a shaped apron.
	for sx in [-1,1]:
		for sz in [-1,1]:
			var p=Vector3(1.317*sx,0.,.602*sz)
			m.wheel(p,[[.07,.004,"4c291f"],[.079,.028,PATINA],[.08,.06,COPPER],[.067,.082,"773926"],[.076,.106,GOLD],[.067,.12,"985031"],[.084,.35,"a7552e"],[.097,.383,"75382b"],[.106,.413,"ad6032"],[.084,.45,"80412a"]],14)
			m.block(p+Y*.527,Vector3(.189,.242,.184),"83412b")
			m.block(p+Y*.484,Vector3(.198,.036,.195),COPPER)
			m.block(p+Y*.497,Vector3(.199,.009,.198),GOLD)
			shade.penumbra(p+Y*.003,.19,.146,.49)
		m.block(Vector3(1.316*sx,.552,0),Vector3(.11,.19,1.22),"723729")
		var front=Z*.627*sx
		m.block(front+Y*.543,Vector3(2.56,.193,.103),PATINA)
		m.block(front+Y*.544+Z*.05*sx,Vector3(2.43,.161,.031),"95512e")
		m.slab(front+Y*.45,2.52,.155,.025,.04,"c67d3b")
		for i in [-1,0,1]:
			var p=front+Y*.553+Z*.07*sx+X*.787*i
			m.block(p,Vector3(.742,.116,.018),"612e23")
			m.block(p+Z*.01*sx,Vector3(.718,.097,.017),"b36836")
			m.block(p+Z*.019*sx,Vector3(.654,.062,.009),"96502b")
			for side in [-1,1]:
				m.pod(p+X*.315*side+Z*.024*sx,Vector3(.012,.012,.009),GOLD,O,7)
			m.tube(p,p+Z*.042*sx,.043,PATINA,1.,12)
			m.tube(p+Z*.041*sx,p+Z*.055*sx,.032,GOLD,.91,12)
			m.pod(p+Z*.055*sx,Vector3(.028,.026,.021),HONEY,O,8)
	m.slab(Y*.612,2.911,1.437,.057,.09,"6e3629")
	m.slab(Y*.658,2.972,1.478,.032,.094,"e59847")
	m.slab(Y*.68,3.,1.52,.066,.091,"a6542a")
	for j in 5:
		var at=Vector3(0,.746,-.6+j*.30)
		m.slab(at,2.988,.296,.024,.042,["b16b39","c58044","b9753b","c37e44","bd773a"][j])
		# Short alternating streaks and knots, confined to each board.
		for k in (7 if m.lite else 13):
			var a=float(k*13+j*29)
			var q=at+Vector3(1.193*sin(a*2.12),.0242,.119*cos(a*.58))
			var w=.049+.16*absf(cos(a*1.8))
			var d=.0014+.0012*absf(sin(a*2.7))
			m.plane(q-X*w,q-Z*d,q+X*w,q+Z*d,Color("d69653" if k%2 else "a85f35"))
		for s in [-1,1]:
			var p=at+Y*.0243+X*1.41*s
			m.tube(p,p+Y*.0007,.017,"96502b",1.,10)
			m.tube(p+Y*.0007,p+Y*.0013,.012,"f4b965",1.,8)
	# Glazed jade trivet. Brass piping follows its rounded corners.
	var mid=Z*.16
	m.slab(mid+Y*.77,2.548,.864,.012,.112,"633423")
	m.slab(mid+Y*.782,2.533,.852,.007,.108,GOLD)
	m.slab(mid+Y*.789,2.51,.831,.009,.099,"163f40")
	for i in [-1,0,1]:
		var tile=mid+X*.817*i
		m.slab(tile+Y*.798,.811,.806,.008,.085,JADE)
		for s in [-1,1]:
			for t in [-1,1]:
				var q=tile+Vector3(s*.32,.807,t*.32)
				m.block(q,Vector3(.041,.003,.041),GOLD,Basis(Y,PI*.25))
				for a in [X*s,Z*t]:
					m.leaf(q-a*.044,q-a*.149,.013,"92c89d")
					m.leaf(q+a*.035,q+a*.069,.007,HONEY)
				m.pod(q+Y*.002,Vector3(.013,.006,.013),HONEY,O,6)

func _brazier(m,shade,p:Vector3,k:int):
	shade.penumbra(p+Y*.8068,.403,.397,.76,34)
	m.wheel(p,[[.295,.806,"372423"],[.327,.813,PATINA],[.352,.826,COPPER],[.359,.837,"f38d43"],[.359,.849,"ffd18a"],[.35,.854,"b25627"],[.33,.852,"512926"],[.328,.846,IRON],[.001,.846,IRON]],44)
	m.bead(p,.35,.826,.005,"894023",44)
	# Square iron pan supports and small retaining pins on the copper skirt.
	for i in 8:
		var a=(i+.5)*TAU/8.
		var v=Vector3(sin(a),0,cos(a))
		var b=Basis(Y,a)
		m.block(p+v*.298+Y*.906,Vector3(.034,.125,.058),IRON,b)
		m.block(p+v*.312+Y*.858,Vector3(.051,.045,.057),PATINA,b)
		m.block(p+v*.312+Y*.871,Vector3(.044,.01,.061),GOLD,b)
		m.pod(p+v*.357+Y*.838,Vector3(.011,.009,.009),HONEY,O,7)
	# Flat griddle ends exactly at y=1. The raised rim begins beyond the cake.
	m.wheel(p,[[.001,.95,"271d23"],[.286,.95,"2d2023"],[.313,.955,"713428"],[.33,.968,COPPER],[.339,.979,"e69251"],[.342,.989,"572d29"],[.346,1.009,"332933"],[.348,1.018,"736369"],[.345,1.026,"b2a097"],[.337,1.026,"61535a"],[.326,1.017,"2c252b"],[.317,1.004,"1d1d24"],[.304,1.,"302f38"],[.28,1.,"3c3840"],[.001,1.,"3e3940"]],56)
	m.bead(p,.341,.989,.005,"ffbc64",48)
	for j in 14:
		var u=j*2.4+k
		var c=Vector3(sin(u),0,cos(u))
		m.pod(p+Y*1.0003+c*(.29+.009*sin(3.55*j)),Vector3(.003+.01*absf(sin(j)),.0008,.002),"6f5e53" if j%3 else "a78962",Y*u,6)
	# Slightly converge the handles to clear the baskets behind the pans.
	var a=(k-1)*.695
	var d=Vector3(-sin(a),0,-cos(a))
	var tip=p+d*.429+Y*1.044
	var shaft=d+Y*.19
	m.tube(p+d*.315+Y*.983,tip,.04,IRON,.74,12)
	m.tube(tip-shaft*.036,tip+shaft*.011,.046,GOLD,.94,14)
	m.tube(tip,tip+shaft*.214,.039,"813823",1.28,14)
	m.tube(tip+shaft*.017,tip+shaft*.196,.041,"ad5428",1.22,14)
	m.tube(tip+shaft*.196,tip+shaft*.211,.053,"e99544",1.,14)
	m.pod(tip+shaft*.216,Vector3(.05,.049,.047),"773b27",O,10)
	for i in 2:
		var off=tip+shaft*(.055+.096*i)+Y*(.041+i*.004)
		m.pod(off,Vector3(.012,.005,.012),HONEY,O,8)
	shade.penumbra(p+d*.50+Y*.772,.093,.211,.27)

func _effect(p:Vector3,lite:bool,fire:Shader,haze:Shader):
	var glow=Clay.new(lite)
	var fog=Clay.new(lite)
	var coal=ShaderMaterial.new()
	coal.shader=fire
	_embers.append(coal)
	var air=ShaderMaterial.new()
	air.shader=haze
	_haze.append(air)
	# Embers are separate from the black iron supports and stay visible cold.
	glow.tube(Y*.847,Y*.949,.249,"640000",1.,24)
	for i in 24:
		var a=i*TAU/24.
		var v=Vector3(sin(a),0,cos(a))
		var q=v*(.295+.009*sin(i*8.2))
		var height=.048+.019*cos(4.3*i)
		glow.pod(q+Y*.86,Vector3(.048,height,.04),Color(.52+.39*sin(i*3.62),0.,0.),Vector3(0.,a,.33*sin(i)),7)
		var base=q+v*.039+Y*.848
		var tangent=Vector3(v.z,0.,-v.x)
		var peak=base+tangent*.009+Y*(.111+.022*sin(a*7.))
		var j=glow.points.size()
		for s in [-1,1]:
			glow._point(base+tangent*.033*s,v,Color(.84,1.,0.))
			glow._point(base+tangent*.021*s+Y*.042,v,Color(1.,1.,0.))
		glow._point(peak,v,Color(.32,1.,0.))
		glow._tri(j,j+1,j+2)
		glow._tri(j+2,j+1,j+3)
		glow._tri(j+1,j+4,j+3)
	# Additive spill around the lower rim and a pair of tapered wisps.
	for j in 11:
		var a=(j-5)*.252
		fog.penumbra(Vector3(.345*sin(a),.858,.345*cos(a)),.119,.127,.37,12)
	for j in 2:
		var root=Vector3(-.112+.238*j,1.077,-.134+.072*j)
		for i in 19:
			var f=i/18.
			var h=root+Y*f*(.299+.064*j)
			var w=.009+.021*f
			var opacity=sin(f*PI)
			var first=fog.points.size()
			for side in [-1,0,1]:
				fog._point(h+X*w*side,Z,Color(f,.44*j,1.,opacity if side==0 else 0.))
			if i:
				for s in 2:
					var idx=first+s
					fog._tri(idx-3,idx,idx+1)
					fog._tri(idx-3,idx+1,idx-2)
	glow.bake(self,coal,false).position=p
	fog.bake(self,air,false).position=p
