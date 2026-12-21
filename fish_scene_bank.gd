extends RefCounted
# Orthographic shore. Positions on the water are specified in preview pixels.
# The same low-poly builder used by the mine packs each bank into two meshes.
const Geo=preload("res://cave_shapes.gd")
const W=1132.
const H=384.
const SCALE=85.
const SLOPE=.365
const HEIGHT=79.136
const X=Vector3.RIGHT
const Z=Vector3.BACK
const Y=Vector3.UP
const SLATE="53666a"
const BARK="78402b"
const ROPE="f7deaa"
const BEAM="aa582a"
const TRIM="fac068"
const RED="be4234"
const LIGHT="fff0af"
const DARK="26565c"
var ink
var lamps
var r=RandomNumberGenerator.new()
var compact=false
var water
var night=false
var spot=0
var bulbs=[]
var root
var matte
var glow
var sail
var small_boat
var phase=0
var site_name=""
var season=0
var wheel
var fallen=false

static func p(x,y,h=0.):
	return Vector3((x-W*.5)/SCALE,h,(y-H*.5)/(SCALE*SLOPE))

static func screen(v):
	return Vector2(W*.5+SCALE*v.x,H*.5+SCALE*SLOPE*v.z-HEIGHT*v.y)

func rnd(a,b):return r.randf_range(a,b)

func _init(parent,site,time_mode,lite,base,shine,location,day):
	root=parent
	compact=lite
	phase=time_mode
	spot=site
	night=phase==2
	matte=base
	glow=shine
	site_name=location.get("name","")
	season=int((day-1)/14)%4
	var at=location.get("origin",Vector2.ZERO)
	r.seed=73411+spot*81+roundi(at.x*.42)*31+roundi(at.y*.39)*17
	fallen=site_name in ["白鹭西潭","旧园南岸","萤草河滩"]
	ink=Geo.new(compact)
	lamps=Geo.new(compact)
	_water()
	_slope()
	_pier()
	match spot:
		0:_creek()
		1:_harbor()
		2:_offshore()
	_near()
	_local()
	ink.bake(root,matte)
	lamps.bake(root,glow,false)
	ink=null
	lamps=null

func _water():
	var geo=PlaneMesh.new()
	geo.size=Vector2(15.,10.)
	var shader=Shader.new()
	shader.code=WAVE
	var mat=ShaderMaterial.new()
	mat.shader=shader
	var tones=[
		["86d5b5","43a9a2","238894","ffefb1"],
		["86d3d5","42aabe","247faa","ffe5a2"],
		["78c9df","3faac7","2476a5","fff0b4"]][spot]
	if phase==1:tones=["efa975","cc878a","627899","ffdc85"]
	elif night:tones=[["295c78","1c5665","114660","80f0cc"],["364c75","234761","113962","ffc66d"],["325e87","26507b","133758","9becff"]][spot]
	for i in 4:mat.set_shader_parameter(["far_col","mid_col","near_col","gleam"][i],Color(tones[i]))
	mat.set_shader_parameter("dusk",night or phase==1)
	mat.set_shader_parameter("river",spot==0)
	mat.set_shader_parameter("harbour",spot==1)
	# The translucent skin covers a deeper, opaque bed. The fish between
	# the two are real meshes, visible through the sun and ripple reflections.
	var bed=MeshInstance3D.new()
	bed.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bed.mesh=geo
	var under=ShaderMaterial.new()
	under.shader=Shader.new()
	under.shader.code=BED
	for i in 3:under.set_shader_parameter(["far_col","mid_col","near_col"][i],Color(tones[i]))
	bed.material_override=under
	bed.position=p(W*.5,288-HEIGHT*.81,-.81)
	root.add_child(bed)
	water=MeshInstance3D.new()
	water.mesh=geo
	water.material_override=mat
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.position=p(W*.5,288)
	root.add_child(water)

func _slope():
	# The far islands sit behind the horizon.
	for i in 8:
		var cx=-56+i*185
		var y=114+rnd(-6,9)
		var c=("466e8b" if night else ("bd9186" if phase==1 else ("81b591" if spot==0 else "8dc3cd")))
		var h=rnd(.46,.98) if spot==0 else rnd(.225,.623)
		ink.pod(p(cx,y,-.03),Vector3(1.82,h,.652),c,Vector3.ZERO,13)
		for j in 4:
			var a=p(cx+j*29-73,y+13,.1)
			ink.pod(a,Vector3(.583,h*.53,.611),Color(c).darkened(.125),Vector3.ZERO,9)
	for i in 27:
		var a=p(-28+i*46,121,-.133)
		var col="89bb72" if spot==0 else ("b8915d" if spot==1 else "79afc6")
		ink.crag(a,.623,.27,.561,col,.63*i,7)
	if spot!=2:
		for j in 12:
			var a=p(20+j*100,124,.06)
			_tree(a,rnd(.297,.505),j%3)

func _tree(a,s,kind):
	var c=[["438754","669c43","34826a"],["377747","719335","276b57"],["cd582c","d2892c","ba583c"],["548177","518a7e","456c69"]][season][kind]
	ink.tube(a,a+Y*.886*s,.101*s,BARK,.61,7)
	for side in [-1,1]:
		ink.tube(a+Y*.406*s,a+Vector3(.303*side,.906,0)*s,.067*s,BARK,.53,6)
	for j in 5:
		var q=a+Vector3(sin(j*2.41)*.324,.912+.13*(j%3),cos(j*2.41)*.217)*s
		ink.pod(q,Vector3(.458,.487,.437)*s,Color(c).lightened(.045*j),Vector3.ZERO,11)
	ink.pod(a+Y*1.402*s,Vector3(.524,.431,.487)*s,(Color("eef8fc") if season==3 else Color(c).lightened(.176)),Vector3.ZERO,13)

func _pier():
	# The front edge still shows the exposed joists underneath the decking.
	var base=p(134,353,.287)
	for j in [-1,1]:
		ink.block(base+Z*.866*j-Y*.164,Vector3(4.67,.167,.142),BARK)
	for i in 12:
		var a=base+X*(i-6)*.389
		var plank=Color(["bf783a","c57b44","dd914a","da8b47"][i%4])
		ink.block(a,Vector3(.373,.109,2.54+rnd(-.06,.12)),plank,Basis(Y,.008*sin(i)))
		for side in [-1,1]:
			ink.tube(a+Z*.965*side+Y*.054,a+Z*.965*side+Y*.066,.022,SLATE,1.,6)
		for n in 3:
			var b=a+X*rnd(-.134,.154)+Z*rnd(-.703,.736)+Y*.056
			ink.block(b,Vector3(.008,.005,rnd(.17,.58)),BARK)
	for point in [Vector2(54,317),Vector2(299,315),Vector2(57,391),Vector2(301,389)]:
		var a=p(point.x,point.y)
		ink.tube(a-Y*.252,a+Y*.712,.104,BARK,.97,9)
		ink.tube(a+Y*.696,a+Y*.73,.109,"dea258",.98,10)
		for j in 3:ink.tube(a+Y*(.515+.044*j),a+Y*(.55+.044*j),.115,ROPE,1.,10)
		ink.tube(a+Y*.731,a+Y*.738,.064,BEAM,.86,8)
	var crate=base+Vector3(-.94,.069,-.398)
	ink.block(crate+Y*.244,Vector3(.637,.477,.554),BARK)
	for j in 4:ink.block(crate+Vector3(-.245+j*.161,.237,.285),Vector3(.149,.432,.031),BEAM)
	for side in [-1,1]:
		ink.block(crate+Vector3(0,.25+side*.196,.291),Vector3(.68,.074,.043),"eba052")
		ink.block(crate+Vector3(.289*side,.25,.317),Vector3(.048,.416,.055),"384954")
	var tub=base+Vector3(-.39,.057,.154)
	ink.tube(tub,tub+Y*.41,.184,"2b7978",1.24,14)
	ink.tube(tub+Y*.39,tub+Y*.431,.238,"97c0a5",.98,14)
	ink.tube(tub+Y*.421,tub+Y*.433,.195,"20495d",1.,12)
	for side in [-1,1]:
		ink.tube(tub+Vector3(side*.226,.326,0),tub+Vector3(side*.155,.544,0),.016,ROPE)
	ink.tube(tub+Vector3(-.166,.544,0),tub+Vector3(.166,.544,0),.025,BARK)
	_lamp(crate+Vector3(.078,.677,-.031),.726)
	for j in 4:
		var a=p(300+j*11,333+j*14,.011)
		ink.pod(a,Vector3(.469,.012,.261),"26736e" if not night else "1b4660")

func _lamp(a,s):
	var d=.154*s
	lamps.tube(a-Y*d,a+Y*d,.104*s,"ffdf76",1.,8)
	for side in [-1,1]:
		ink.tube(a+X*.102*s*side-Y*d,a+X*.102*s*side+Y*d,.016*s,BARK)
		ink.tube(a+Y*d*side,a+Y*(d+.042*s)*side,.14*s,DARK)
	ink.tube(a+Y*.19*s,a+Y*.279*s,.102*s,TRIM,.24)
	bulbs.append(screen(a))

func _rock(a,s):
	ink.crag(a-Y*.083,s*.55,.61*s,s*.466,["839485","927e6a","717e89"][spot],rnd(-.31,.76))
	ink.crag(a+Vector3(.37,-.03,.11)*s,s*.32,s*.353,s*.277,"a9a496",rnd(-.34,.78),6)

func _reed(a,s):
	for i in 6:
		var theta=i*TAU/6.
		var dir=Vector3(sin(theta),0,cos(theta))
		var end=a+(dir*.223+Y*rnd(.38,.613))*s
		ink.tube(a,end,.033*s,"5d912c" if i%2 else "88ad38",.041,5)
		if i%2:
			ink.pod(end+Y*.053*s,Vector3(.031,.081,.031)*s,"b3652d",Vector3(.08,0,.14),6)

func _lily(a,s,flower):
	ink.pod(a,Vector3(.278,.017,.232)*s,"6d9e44",Vector3.ZERO,9)
	ink.pod(a+Y*.013,Vector3(.229,.014,.183)*s,"9bbe46",Vector3.ZERO,9)
	if flower:
		for j in 6:
			var theta=TAU*j/6
			var n=Vector3(sin(theta),0,cos(theta))
			ink.pod(a+(Y*.081+n*.081)*s,Vector3(.055,.03,.144)*s,"ffb7bd" if j%2 else "fff3d8",Vector3(-.337,theta,0),7)
		ink.pod(a+Y*.136*s,Vector3.ONE*.061*s,"ffba44")

func _creek():
	# Wooden footbridge crossing a narrow bend in the stream.
	for j in 21:
		var a=p(33+13*j,160,-.113)
		var h=.221+.255*sin(PI*j/20)
		ink.block(a+Y*h,Vector3(.155,.092,.416),BEAM)
		if j%4==0:
			ink.tube(a,a+Y*(h+.311),.039,BARK,1.,6)
			ink.tube(a+Y*h+Z*.16,a+Y*(h+.306)+Z*.16,.033,BARK,1.,6)
		if j<20:
			var next=p(46+13*j,160,-.113)+Y*(.532+.255*sin(PI*(j+1)/20))
			ink.beam(a+Y*(h+.311)+Z*.152,next+Z*.152,.051,.061,RED)
	for j in 10:
		var a=p(18+55*j,146+rnd(-4,7),-.068)
		_rock(a,rnd(.255,.58))
		if j%2:_tree(a,rnd(.52,.823),j%3)
	for i in 11:
		var a=p(rnd(940,1175),rnd(129,147),-.049)
		_rock(a,rnd(.437,.93))
		if i%2:_tree(a,rnd(.643,1.112),i%3)
		else:_reed(a+Z*.324,.617)
	for i in 7:_lily(p(rnd(1068,1147),rnd(202,233),.013),rnd(.47,.808),i%2==0)
	var heron=p(871,166,.052)
	_egret(heron,.817)
	for j in 7:_lily(p(rnd(316,367),rnd(193,215),.01),rnd(.42,.697),j%4==0)

func _egret(a,s):
	for j in [-1,1]:ink.tube(a+X*.071*j*s,a+Vector3(.106*j,.335,0)*s,.013*s,"e89d3d",1.,5)
	var body=a+Y*.417*s
	ink.pod(body,Vector3(.241,.16,.139)*s,"fffdea",Vector3(.1,0,-.093),12)
	ink.pod(body+Vector3(.088,.01,.067)*s,Vector3(.22,.11,.079)*s,"dfede8",Vector3(.01,0,.07),10)
	var head=body+Vector3(-.181,.312,0)*s
	ink.tube(body-X*.144*s,head,.071*s,"fffbe5",.74,8)
	ink.pod(head,Vector3(.121,.097,.082)*s,"fffdea")
	ink.tube(head-X*.088*s,head+Vector3(-.338,-.062,0)*s,.044*s,"e58d28",.018,6)
	ink.pod(head+Vector3(-.052,.025,.071)*s,Vector3.ONE*.015*s,"252834",Vector3.ZERO,6)

func _house(a,s,i):
	var w=1.191*s
	var h=.775*s
	var col=["fff0c2","e7c79d","dca576"][i%3]
	var tiles=["d25338","33806e","ad503c"][i%3]
	ink.block(a+Y*(h*.5),Vector3(w,h,.736*s),col)
	for side in [-1,1]:
		ink.block(a+Vector3(.353*side,.368,.382)*s,Vector3(.217,.244,.041)*s,DARK)
		lamps.block(a+Vector3(.353*side,.371,.415)*s,Vector3(.171,.193,.024)*s,LIGHT if night else "91c7c1")
		ink.block(a+Vector3(.353*side,.371,.429)*s,Vector3(.019,.203,.012)*s,BARK)
		ink.block(a+Vector3(.343*side,.927,.018)*s,Vector3(.823,.092,.963)*s,tiles,Basis(Z,side*-.537))
		ink.block(a+Vector3(.309*side,.895,0)*s,Vector3(.621,.089,.746)*s,col,Basis(Z,side*-.537))
	ink.block(a+Vector3(0,.27,.392)*s,Vector3(.258,.54,.057)*s,BARK)
	ink.block(a+Vector3(.304,1.081,-.097)*s,Vector3(.143,.406,.146)*s,SLATE)
	ink.block(a+Vector3(.304,1.267,-.097)*s,Vector3(.184,.061,.191)*s,TRIM)
	var glass=a+Vector3(0,.816,.383)*s
	ink.tube(glass,glass+Z*.053*s,.102*s,DARK,1.,10)
	lamps.tube(glass+Z*.055*s,glass+Z*.061*s,.071*s,LIGHT if night else "8ed0d6",1.,10)
	if i%2:
		for j in range(-3,4):
			ink.block(a+Vector3(j*.1,.567,.487)*s,Vector3(.099,.046,.277)*s,RED if j%2 else "f9d697",Basis(X,.371))
			ink.pod(a+Vector3(j*.1,.499,.614)*s,Vector3(.05,.044,.034)*s,"cf4826" if j%2 else "ffe9ab",Vector3.ZERO,7)
	else:
		for j in [-1,1]:
			ink.block(a+Vector3(.357*j,.212,.43)*s,Vector3(.287,.054,.14)*s,BARK)
			for k in range(-1,2):
				ink.pod(a+Vector3((.357*j+.087*k),.258,.433)*s,Vector3(.061,.056,.061)*s,"739d39",Vector3.ZERO,7)
				ink.pod(a+Vector3((.357*j+.079*k),.304,.469)*s,Vector3.ONE*.032*s,"ff7845",Vector3.ZERO,6)
	var c=a+Z*.359*s
	ink.plane(c-X*.609*s+Y*h,c+Y*1.12*s,c+X*.609*s+Y*h,c+Y*.732*s,col)

func _harbor():
	for i in 7:
		var a=p(58+i*139,139)
		if i==4:
			_tree(a,.876,1)
			_rock(a+X*.33,rnd(.54,.924))
		else:_house(a,rnd(.764,1.086),i)
		_tree(a+X*.688,.64,i%3)
	for j in 8:
		var a=p(42+j*123,161)
		ink.tube(a-Y*.116,a+Y*.774,.056,BARK,1.,8)
		ink.tube(a-Y*.216+Z*.248,a+Y*.27+Z*.248,.082,BARK,1.,8)
		ink.tube(a+Y*.23+Z*.248,a+Y*.278+Z*.248,.089,TRIM,1.,8)
		ink.block(a+Y*.161+Z*.227,Vector3(1.467,.039,.056),TRIM)
		ink.block(a+Y*.135,Vector3(1.469,.107,.441),BEAM)
		if j==7:break
		var prev=a+Y*.739
		for k in range(1,7):
			var next=a+X*k*123./510.+Y*(.739-.132*sin(PI*k/6.))
			ink.tube(prev,next,.008,BARK,1.,4)
			if k%2:
				lamps.pod(next-Y*.069,Vector3(.045,.067,.045),"ffcc6c" if k%3 else "ffa34b",Vector3.ZERO,6)
				bulbs.append(screen(next-Y*.069))
			prev=next
	for j in 5:_rock(p(946+j*53,150),rnd(.42,.97))
	_boat(p(995,158),.573,false)

func _offshore():
	for j in 16:
		var a=p(800+25*j,rnd(139,164),-.068)
		_rock(a,rnd(.495,1.095))
		if j%3==1:_tree(a,.662,2)
	var a=p(817,173,.464)
	ink.tube(a,a+Y*.984,.235,"fff3df",.776,14)
	ink.tube(a+Y*.341,a+Y*.621,.219,RED,.931,14)
	ink.tube(a+Y*.946,a+Y*1.032,.288,DARK,1.,14)
	lamps.tube(a+Y*1.028,a+Y*1.247,.169,"ffdf81",1.,12)
	ink.tube(a+Y*1.239,a+Y*1.464,.286,RED,.012,12)
	for s in [-1,1]:ink.block(a+Vector3(.155*s,1.116,.073),Vector3(.035,.229,.041),DARK)
	bulbs.append(screen(a+Y*1.123))
	_boat(p(550,158),.659,true)
	for i in 5:_rock(p(29+39*i,161),.62)

func _boat(a,s,canvas):
	sail=Node3D.new()
	root.add_child(sail)
	small_boat=a
	var b=Geo.new(compact)
	b.tube(Vector3.ZERO,Y*1.309,.023,BARK,.7)
	b.pod(Y*.028,Vector3(.816,.164,.253),"843f27",Vector3.ZERO,15)
	b.pod(Y*.134,Vector3(.789,.085,.234),TRIM)
	b.pod(Y*.147,Vector3(.693,.079,.207),DARK)
	for side in [-1,1]:
		var v=Y*.291+X*.047*side
		var a1=v+Y*(.828 if side==-1 else .66)
		var a2=v+X*.542*side
		b.plane(v,a1,a2,a2-Y*.003,"ffedca" if side==-1 else (RED if canvas else "e48542"))
		b.plane(a2,a1,v,a2-Y*.003,"ffedc8")
	b.block(Y*1.178+X*.133,Vector3(.279,.097,.03),RED)
	b.bake(sail,matte)
	sail.scale=Vector3.ONE*s
	sail.position=a

func _near():
	for i in 8:
		var a=p(rnd(-31,92),rnd(212,303),-.03)
		_rock(a,rnd(.597,1.024))
		_reed(a+X*.349+Z*.131,rnd(.63,1.083))
	_tree(p(3,277),1.401,1)
	_tree(p(80,263),.977,2)
	for i in 12:
		var a=p(rnd(1090,1173),rnd(372,408))
		_rock(a,rnd(.563,1.123))
		_reed(a+Z*.317,rnd(.93,1.56))
	for j in 4:_reed(p(973+24*j,401+4*j),.757)
	if spot==0:
		for j in 6:_lily(p(rnd(831,957),rnd(359,382),.012),rnd(.463,.996),j%3==2)
	else:
		for j in 2:
			var a=p(1086+j*42,337-j*27)
			ink.tube(a,a+Y*.937,.067,BARK,1.)
			_lamp(a+Y*1.078,.73)

func _local():
	# Local landmarks stay on the far bank. Keep the entire casting plane clear.
	if site_name in ["农场东桥","磨坊溪潭"]:
		var mill=p(567,153,.03)
		_house(mill,.984,0)
		wheel=Node3D.new()
		root.add_child(wheel)
		var wheel_axis=mill+Vector3(.642,.416,.497)
		wheel.position=wheel_axis
		ink.block(mill-Y*.047,Vector3(1.551,.128,.93),SLATE)
		ink.block(wheel_axis-Z*.255-Y*.211,Vector3(.139,.531,.18),BARK)
		var b=Geo.new(compact)
		b.tube(-Z*.43,Z*.166,.078,BARK,1.,12)
		b.tube(Z*.161,Z*.19,.049,TRIM)
		for i in 14:
			var v=X.rotated(Z,i*TAU/14.)
			var w=X.rotated(Z,(i+1)*TAU/14.)
			if i%2==0:b.tube(Vector3.ZERO,v*.422,.019,BARK,1.,5)
			b.beam(v*.39+Z*.093,w*.39+Z*.093,.043,.07,BEAM)
			b.block(v*.409,Vector3(.052,.117,.22),"b9632d" if i%2==0 else BARK,Basis(Z,i*TAU/14.))
		b.bake(wheel,matte)
	elif site_name in ["钟岬北岸","双潮闸","钟岬静湖"]:
		for side in [-1.,1.]:
			var a=p(478+side*56.,146,.046)
			ink.block(a+Y*.38,Vector3(.292,.856,.441),SLATE)
			ink.block(a+Y*.81,Vector3(.373,.093,.52),ROPE)
			_lamp(a+Y*1.05,.909)
		var rail=p(478,146,.756)
		ink.block(rail,Vector3(1.61,.197,.243),BEAM)
		for j in 10:ink.block(rail+Vector3(-.53+.119*j,-.308,.012),Vector3(.103,.45,.067),DARK)
	elif site_name=="青瓷外湾":
		for j in 4:
			var peak=p(260+j*75,142)
			ink.crag(peak,.46,.237,.43,"647487")
			ink.tube(peak,peak+Y*(.72+.14*j),.127,"397a88",.66,7)
			ink.tube(peak+Y*(.72+.14*j),peak+Y*(.82+.14*j),.113,ROPE,.93,7)
	elif fallen:
		for j in 3:
			var a=p(473+71*j,142,.019)
			_tree(a,.746+j*.11,j)
			for k in 6:ink.pod(a+Vector3(.261*cos(k*1.9),.949+.12*sin(k),.223),Vector3.ONE*.061,"ff8d25",Vector3.ZERO,7)
	elif site_name in ["西风崖","白鹭东潭","浮灯内湖"]:
		for j in 3:_egret(p(274+41*j,158+4*(j%2),.073),.439+j*.061)

func tick(t):
	if wheel:wheel.rotation.z=-t*.52
	if sail:
		sail.position=small_boat+Vector3(sin(t*.183)*.774,.039*cos(t*2.),.048*sin(t*.63))
		sail.rotation.z=.046*sin(t*1.846)

const BED="""
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 far_col : source_color;
uniform vec3 mid_col : source_color;
uniform vec3 near_col : source_color;
void fragment() {
	float h=smoothstep(0.,1.,UV.y);
	ALBEDO=mix(mix(far_col,mid_col,smoothstep(0.,.47,h)),near_col,smoothstep(.39,.99,h));
}
"""

const WAVE="""
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 far_col : source_color;
uniform vec3 mid_col : source_color;
uniform vec3 near_col : source_color;
uniform vec3 gleam : source_color;
uniform bool dusk;
uniform bool river;
uniform bool harbour;
varying vec2 xy;
void vertex() {
	xy=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
float random_key(vec2 uv) {
	vec3 p=fract(uv.xyx*vec3(.1031,.1082,.1436));
	p+=dot(p,p.yzx+22.24);
	return fract((p.x+p.y)*p.z);
}
void fragment() {
	vec2 p=xy;
	float t=TIME;
	float depth=smoothstep(-1.78,5.97,p.y);
	float ripple=sin(4.5*p.y+sin(2.3*p.x+t*.72)*.71-t*1.739);
	float wash=sin(8.8*p.y+1.12*sin(p.x*1.4-t*.834)-t*1.352);
	vec2 cell=vec2(p.x*2.2+.16*wash+t*(river?.39:.109),p.y*5.+.37*ripple);
	float a=random_key(floor(cell));
	vec2 uv=fract(cell)-.5;
	float shine=1.-smoothstep(.006,.032,uv.y*uv.y+uv.x*uv.x*.21);
	float sun_x=harbour?3.58:2.15;
	float reflection=1.-smoothstep(.19,1.82,abs(p.x-sun_x+.352*wash+.27*ripple));
	float scatter=random_key(floor(vec2(p.x*3.+ripple,p.y*7.+.32*t)));
	reflection*=.26+scatter*.75;
	float lantern=harbour?pow(max(0.,sin(p.x*4.341+.203*wash+.127*ripple)),4.)*(1.-depth)*(.64+.34*scatter):.0;
	vec3 color=mix(far_col,mid_col,smoothstep(0.,.58,depth));
	color=mix(color,near_col,smoothstep(.46,1.,depth));
	color*=1.+.053*ripple+.035*wash;
	color=mix(color,gleam,clamp((reflection*(.36+.34*wash)+.96*lantern)*(dusk?.83:.39),0.,.86));
	color=mix(color,gleam,shine*smoothstep(.761,.91,a)*(.524+.368*sin(t*2.145+35.*a)));
	// Shallows ripple in the lee of rocks. The opposite bank breaks up
	// in vertical fragments, leaving clear darker water over the fish.
	float edge=1.-smoothstep(-1.79,-.26,p.y+.11*wash-.21*ripple+.16*sin(5.*p.x));
	color=mix(color,near_col*.68,.69*edge);
	float crest=smoothstep(.97,1.,wash*.62+ripple*.38)*smoothstep(.02,.74,a);
	color=mix(color,gleam,crest*.51);
	ALBEDO=color;
	ALPHA=clamp(.36+.21*edge+.51*shine*a+.38*reflection+.28*lantern+crest*.29,.32,.95);
}
"""
