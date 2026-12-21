extends Node3D

# Two places share the same breadboard. Positive Z faces the viewer.
const MeshKit=preload("res://hearth_prop.gd")
const SURFACE=preload("res://lunch_table.gdshader")
const SHADOW=preload("res://hearth_prop_shade.gdshader")
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const O=Vector3.ZERO
const MILK="f3e3c2"
const FROST="fff3d4"
const TRIM="e8a044"
const COLORS=[
	["ce4735","207b7b","184e57","ffba39","ff7141"],
	["4788b0","335584","213e67","ffbd4a","f48732"],
	["78a45b","bd5434","89381f","ffc54b","ff9851"]]
const DISH_X=1.67
const DISH_Z=.20
const DISH_BASE=.045
const BOARD_Y=.052
var palette
var lite=false
var paint
var occlusion
var flavour="plain"
var steam:MeshInstance3D
static var vapour:Shader
const AROMA="""
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float age=-1.;
void vertex(){
	float k=COLOR.r;
	float phase=(age<0.?TIME:age)*1.86+COLOR.g*10.;
	VERTEX.x+=k*(.071*sin(phase+6.*k)+.061);
	VERTEX.z-=k*(.081+.029*sin(phase+5.*k));
	VERTEX.y+=k*.042*sin(phase+2.4*k);
}
void fragment(){
	float haze=sin(COLOR.b*3.14159);
	float phase=(age<0.?TIME:age)*1.86+COLOR.g*10.;
	ALBEDO=vec3(1.,.96,.793);
	ALPHA=.25*haze*haze*(1.-COLOR.r)*smoothstep(.01,.18,COLOR.r)*(.72+.28*sin(phase-7.*COLOR.r));
}
"""

func build(small:bool,filling:String,style:int):
	for node in get_children():
		if node.has_meta("LunchTablePart"):node.free()
	steam=null
	lite=small
	flavour=filling
	palette=COLORS[posmod(style,3)]
	paint=MeshKit.new(lite)
	occlusion=MeshKit.new(lite)
	var wood=MeshKit.new(lite)
	_carpentry(wood)
	_board(wood)
	var grain=ShaderMaterial.new()
	grain.shader=SURFACE
	wood.bake(self,grain).set_meta("LunchTablePart",true)
	var cloth=MeshKit.new(lite)
	_runner(cloth)
	var linen=ShaderMaterial.new()
	linen.shader=SURFACE
	linen.set_shader_parameter("surface",1)
	linen.set_shader_parameter("stripe",Color(palette[0]))
	linen.set_shader_parameter("selvage",Color(palette[2]))
	cloth.bake(self,linen).set_meta("LunchTablePart",true)
	for s in [-1.,1.]:
		_plate(Vector3(DISH_X*s,0.,DISH_Z),s)
		_cup(Vector3(1.398*s,0.,-.784),s)
		_napkin(Vector3(1.81*s,.004,1.013),s)
	_vase(Vector3(-1.958,0.,-.894))
	_teapot(Vector3(1.953,0.,-.931))
	_snack(Vector3(-1.168,.003,.931))
	_sprig(Vector3(1.069,.009,1.077))
	var glaze=StandardMaterial3D.new()
	glaze.vertex_color_use_as_albedo=true
	glaze.vertex_color_is_srgb=true
	glaze.roughness=.58
	glaze.metallic_specular=.235
	paint.bake(self,glaze).set_meta("LunchTablePart",true)
	var shade=ShaderMaterial.new()
	shade.shader=SHADOW
	occlusion.bake(self,shade,false).set_meta("LunchTablePart",true)
	_aroma()
	occlusion=null
	paint=null

func step(t):
	if is_instance_valid(steam):steam.material_override.set_shader_parameter("age",float(t))

func _aroma():
	var puff=MeshKit.new()
	for j in 2:
		var centre=Vector3((1 if j else -1)*1.398,.227,-.784)
		var levels=7 if lite else 10
		for strand in (1 if lite else 2):
			var start=puff.points.size()
			for k in levels+1:
				var a=k/float(levels)
				var h=a*(.369 if strand==0 else .27)
				for m in 3:
					var u=centre+Vector3((m-1)*(.039+.043*a)+(strand-.5)*.082,h,-.052-a*.105)
					puff._point(u,Z,Color(a,.31*j+.504*strand,m*.5))
					if k and m:
						var idx=start+3*k+m
						puff._tri(idx-4,idx-1,idx)
						puff._tri(idx,idx-3,idx-4)
	var wisps=ShaderMaterial.new()
	if vapour==null:
		vapour=Shader.new()
		vapour.code=AROMA
	wisps.shader=vapour
	steam=puff.bake(self,wisps,false)
	steam.material_override=wisps
	steam.set_meta("LunchTablePart",true)

# Painted marks are thin discs without closed bottoms.
func _stroke(p,dx,dz,theta,c):
	var idx=paint.points.size()
	var u=Vector3(cos(theta),0.,sin(theta))*dx
	var v=Vector3(-sin(theta),0.,cos(theta))*dz
	paint._point(p,Y,Color(c))
	var n=5 if lite else 8
	for i in n:
		var t=TAU*i/n
		paint._point(p+u*cos(t)+v*sin(t),Y,Color(c))
		paint._tri(idx,idx+i+1,idx+(i+1)%n+1)

func _sprig(p):
	var stem=p+Vector3(.284,.012,-.244)
	paint.tube(p-X*.063,stem,.008,"649037",.37,5)
	for j in 5:
		var a=p.lerp(stem,j*.166)
		paint.leaf(a,a+Vector3(.108,.026,.027) if j%2 else a+Vector3(-.019,.053,-.111),.036,"567e38" if j%2 else "80a843")
	_blossom(stem,.113,palette[3])
	_blossom(p+Vector3(.079,.022,.055),.084,FROST)
	for j in 7:
		var q=p+Vector3(.31+.055*sin(j*4.52),-.007,.071+.104*sin(j*2.151))
		paint.shard(q,.008+j*.0008,.012,"a26433",Vector2.ZERO,4)

func _blossom(p,r,c):
	var petals=5 if lite else 7
	for i in petals:
		var k=TAU*i/petals
		var u=Vector3(cos(k),.0,sin(k))
		var v=Vector3(-u.z,0,u.x)
		var a=paint.points.size()
		if lite:
			var tone=Color(c)
			paint._point(p+u*.092*r,Y,tone.darkened(.165))
			paint._point(p+u*.628*r-v*.353*r+Y*.124*r,(Y-v*.5).normalized(),tone)
			paint._point(p+u*.943*r-v*.165*r+Y*.24*r,Y,tone)
			paint._point(p+u*.943*r+v*.165*r+Y*.24*r,Y,tone)
			paint._point(p+u*.628*r+v*.353*r+Y*.124*r,(Y+v*.5).normalized(),tone)
			for j in 3:
				paint._tri(a,a+j+1,a+j+2)
				paint._tri(a,a+j+2,a+j+1)
			continue
		var ring=[p-u*.12*r,p+u*.25*r-v*.17*r,p+u*.61*r-v*.27*r,p+u*.915*r-v*.198*r+Y*.096*r,p+u*r+Y*.149*r,p+u*.915*r+v*.198*r+Y*.096*r,p+u*.61*r+v*.27*r,p+u*.25*r+v*.17*r]
		paint._point(p+u*r*.6+Y*r*.211,Y,Color(c))
		for j in 8:
			paint._point(ring[j]+Y*r*.096,(Y+u*.12+v*(1 if j>4 else -1)*.62).normalized(),Color(c).darkened(.23 if j==0 else .043))
			paint._tri(a,a+1+j,a+1+(j+1)%8)
			paint._tri(a,a+1+(j+1)%8,a+1+j)
	paint.pod(p+Y*.35*r,Vector3(.342,.255,.342)*r,"f18b14",O,8)
	if not lite:paint.pod(p+Y*.481*r,Vector3(.253,.183,.253)*r,"ffcf4e",O,7)

func _carpentry(m):
	for s in [-1,1]:
		for w in [-1,1]:
			m.beam(Vector3(1.969*s,-.129,w*1.136),Vector3(2.023*s,-1.111,w*1.16),.203,.203,"935025")
			m.block(Vector3(2.021*s,-1.068,w*1.158),Vector3(.22,.104,.221),"754022")
		m.block(Vector3(1.959*s,-.256,0),Vector3(.162,.211,2.176),"8b4c2b")
		m.block(Vector3(0,-.256,1.126*s),Vector3(3.889,.226,.141),"a4612d")
	for j in 7:
		var z=2.72*((j+.5)/7.-.5)
		m.slab(Vector3(0,-.154,z),4.6,2.72/7.-.012,.154,.034,["b37646","c98147","b5784a","cd8a4f"][j%4],2 if lite else 3)
		for s in [-1,1]:
			_stroke(Vector3(2.128*s,.001,z),.021,.021,.0,"794322")
	m.block(Vector3(0,-.027,0),Vector3(4.53,.041,2.66),"73411e")

func _runner(m):
	var n=20 if lite else 36
	var prev=[]
	for j in 15:
		var edge=clampf(absf(j-7)-1.,0.,6.)/6.
		var row=[]
		for i in n+1:
			var x=(2.*i/n-1.)*1.262
			var y=.002-.45*pow(edge,1.48)+.027*sin(17.*x)*edge
			if edge==1.:y-=.02*cos(x*9.)
			var drape=1.354+.048*smoothstep(-.09,.33,edge)+(.043*sin(14.*x)+.017*sin(7.*x))*edge
			var z=signf(j-7)*drape if j!=7 else .0
			var p=Vector3(x,y,z)
			row.append(p)
			if j and i:m.plane(prev[i-1],prev[i],row[i],row[i-1],Color.WHITE)
			if edge==1. and i%2==0:
				paint.beam(p,p-Y*.061+Z*.008,.015,.015,MILK)
				paint.tube(p-Y*.053,p-Y*.132+Z*.011,.013,MILK,2.3,4 if lite else 6)
		prev=row

func _board(m):
	occlusion.penumbra(Vector3(.033,.004,.036),1.334,1.336,.75,48)
	if lite:
		m.wheel(O,[[0.,.003,"7e3c20"],[1.054,.003,"7e3c20"],[1.082,.019,"994e24"],[1.082,.034,"bd7534"],[1.067,.05,"f8bc70"],[1.031,.052,"e89a56"],[.976,.052,"e79b55"],[0.,.052,"edaa62"]],56)
	else:
		m.wheel(O,[[0.,.003,"7e3c20"],[1.054,.003,"7e3c20"],[1.082,.019,"994e24"],[1.082,.034,"bd7534"],[1.067,.05,"f8bc70"],[1.045,.052,"efa961"],[1.031,.052,"e89a56"],[1.018,.052,"f1ab60"],[.982,.052,"e9a257"],[.977,.052,"ad5d25"],[.973,.052,"f1b061"],[.02,.052,"e9a65c"],[0.,.052,"d78d3d"]],68)
	for j in 24:
		var a=TAU*j/24.
		var p=Vector3(cos(a)*1.026,.052,sin(a)*1.026)
		_stroke(p+Y*.0006,.012,.029,a-.79,"9a572d")
		_stroke(p+Y*.0006+Vector3(-sin(a)*.064,.0,cos(a)*.064),.007,.018,a+.82,"a65f2d")

func _plate(at,s):
	var a=palette[1]
	var b=palette[2]
	occlusion.penumbra(at+Vector3(.022,.006,.036),.697,.699,.72,28)
	if lite:
		paint.wheel(at,[[0.,.005,"ac7848"],[.274,.005,"c37c41"],[.537,.064,a],[.557,.099,TRIM],[.55,.109,MILK],[.537,.109,a],[.494,.104,a],[.485,.098,MILK],[.422,.067,MILK],[.41,.062,a],[.402,.058,MILK],[.312,.045,"e4d7bc"],[.0,.045,"eadbbb"]],38)
	else:
		paint.wheel(at,[[.0,.005,"ac7848"],[.268,.005,"c37c41"],[.279,.016,"f9d89e"],[.365,.02,"dadcc5"],[.52,.054,a],[.553,.086,b],[.557,.099,TRIM],[.55,.109,MILK],[.537,.109,a],[.494,.104,a],[.485,.098,MILK],[.441,.076,MILK],[.41,.062,a],[.402,.058,MILK],[.346,.045,"dbcfae"],[.312,.045,"e4d7bc"],[.0,.045,"eadbbb"]],44)
	for i in 20:
		var angle=TAU*i/20.+s*.2
		var pin=at+Vector3(sin(angle)*.515,.108,cos(angle)*.515)
		_stroke(pin+Y*.001,.013,.016,.0,MILK)
		_offset_leaf(pin,angle,i)
	# The maker's tiny blossom stays visible only until a slice is served.
	for i in 5:
		var angle=i*TAU/5.
		var v=Vector3(sin(angle),0.,cos(angle))
		_stroke(at+v*.053+Y*.046,.021,.044,-angle,a)
		_stroke(at+v*.119+Y*.046,.006,.017,-angle,palette[3])
	_stroke(at+Y*.047,.025,.025,.0,TRIM)

func _offset_leaf(pin,angle,j):
	if lite and j%2==1:return
	var dir=Vector3(cos(angle),.011,-sin(angle))
	for k in [-1.,1.]:
		var p=pin+dir*k*.048+Y*.001
		_stroke(p,.019,.006,.41*k-angle,MILK)

func _cup(at,s):
	var a=palette[1]
	occlusion.penumbra(at+Vector3(.018,.005,.034),.337,.336,.73)
	if lite:
		paint.wheel(at,[[0.,.004,MILK],[.145,.004,MILK],[.249,.047,TRIM],[.24,.055,FROST],[.217,.047,a],[.209,.042,MILK],[0.,.023,"e6d2af"]],22)
	else:
		paint.wheel(at,[[0.,.004,MILK],[.145,.004,MILK],[.232,.022,MILK],[.249,.047,TRIM],[.24,.055,FROST],[.217,.047,a],[.209,.042,MILK],[.142,.025,FROST],[0.,.023,"e6d2af"]],28)
	paint.wheel(at,[[.009,.024,a],[.112,.024,palette[2]],[.131,.035,palette[2]],[.132,.071,a],[.168,.091,a],[.183,.154,a],[.177,.244,a],[.185,.269,TRIM],[.177,.283,FROST],[.16,.278,MILK],[.149,.24,MILK],[.14,.1,"c3a87e"],[0.,.085,"ba8a5b"]],22 if lite else 28)
	paint.wheel(at,[[.156,.225,"7c3215"],[.146,.223,"9c461d"],[.111,.223,"bf671e"],[0.,.223,"83381a"]],22 if lite else 26)
	if lite:paint.wheel(at,[[.18,.204,MILK],[.185,.21,MILK],[.18,.216,MILK]],22)
	else:paint.bead(at,.181,.21,.006,MILK,20)
	if not lite:paint.bead(at,.171,.115,.006,palette[2],22)
	for j in 5:
		var a0=j*PI/5.+.09
		var a1=(j+1)*PI/5.+.09
		var h1=Vector3((.152+.101*sin(a0))*s,.161+.078*cos(a0),.08+.055*sin(a0))
		var h2=Vector3((.152+.101*sin(a1))*s,.161+.078*cos(a1),.08+.055*sin(a1))
		paint.tube(at+h1,at+h2,.021,a,1.,5 if lite else 7)
	for j in 3:
		var u=.73+j*.21
		_stroke(at+Vector3(.127*cos(u),.225,.127*sin(u)),.012,.007,.0,"ffdfa4")

func _napkin(at,s):
	var a=palette[1]
	occlusion.penumbra(at+Y*.001,.405,.256,.47)
	var start=paint.points.size()
	paint.slab(at,.647,.384,.017,.022,a,3)
	paint.slab(at+Y*.017,.59,.352,.018,.019,MILK,3)
	for k in [-1.,1.]:
		paint.slab(at+Vector3(0,.036,.139*k),.579,.017,.002,.005,a,2)
		occlusion.penumbra(at+Vector3(0,.0355,.068*k),.298,.062,.48)
		var x=at+Z*(.068*k)
		paint.tube(x+Vector3(-.251*s,.064,0),x+Vector3(.044*s,.061,0),.032,palette[2],.83,7)
		_stroke(x+Vector3(-.216*s,.094,0),.011,.011,.0,TRIM)
		paint.tube(x+Vector3(.032*s,.058,0),x+Vector3(.149*s,.057,0),.017,"e4b454",.89,7)
		if k>0:paint.pod(x+Vector3(.188*s,.064,0),Vector3(.082,.013,.049),"fbcd64",O,10)
		else:
			paint.block(x+Vector3(s*.146,.059,0),Vector3(.049,.021,.082),"e5ae51")
			for f in 3:
				paint.tube(x+Vector3(.156*s,.058,.03*(f-1)),x+Vector3(.261*s,.068,.03*(f-1)),.011,"f8cd75",.46,6)

	var basis=Basis(Y,.105 if s<0. else -.12)
	for i in range(start,paint.points.size()):
		paint.points[i]=at+basis*(paint.points[i]-at)
		paint.normals[i]=basis*paint.normals[i]

func _vase(at):
	var a=palette[1]
	occlusion.penumbra(at+Vector3(.027,.003,.046),.253,.247,.66)
	paint.wheel(at,[[0.,.001,a],[.139,.001,a],[.167,.031,a],[.177,.146,a],[.155,.208,a],[.081,.27,FROST],[.078,.363,MILK],[.092,.376,TRIM],[.085,.402,FROST],[.069,.401,a],[.069,.298,palette[2]]],23)
	if not lite:paint.bead(at,.173,.151,.011,MILK,24)
	for j in 7:
		var dir=Vector3(sin(j*2.4),0.,cos(j*2.4))
		var tip=at+Y*(.53+.056*(j%3))+dir*(.052+.12*(1.-j%2))
		paint.tube(at+Y*.217,tip,.009,"6a9144",.64,5)
		paint.leaf(tip-Y*.12,tip+dir*.17+Y*.036,.064,"43873b")
		_blossom(tip,.097 if j%2 else .126,[MILK,palette[3],palette[4]][j%3])

func _teapot(at):
	var a=palette[1]
	occlusion.penumbra(at+Vector3(.024,.003,.037),.352,.351,.59)
	paint.wheel(at,[[0.,.006,a],[.148,.006,palette[2]],[.233,.09,a],[.262,.175,a],[.246,.278,MILK],[.2,.356,FROST],[.146,.363,MILK],[.143,.376,a],[.166,.392,TRIM],[.139,.434,MILK],[.067,.457,MILK],[.0,.457,FROST]],27)
	if lite:paint.wheel(at,[[.249,.247,TRIM],[.26,.257,TRIM],[.247,.27,TRIM]],23)
	else:paint.bead(at,.248,.257,.012,TRIM,22)
	for i in range(3 if lite else 0,11 if lite else 14):
		var v=Vector3(sin(i*.32-2.),0.,cos(i*.32-2.))
		var p=at+v*.242+Y*.126
		if lite:
			var idx=paint.points.size()
			for off in [-X*.014,Y*.022,X*.014,-Y*.022]:paint._point(p+off+v*.004,v,Color(FROST))
			paint._tri(idx,idx+1,idx+2)
			paint._tri(idx+2,idx+3,idx)
		else:paint.pod(p,Vector3(.014,.022,.014),FROST,O,7)
	paint.pod(at+Y*.478,Vector3(.063,.046,.063),a,O,11)
	var d=Vector3(-.282,0.,.959)
	var p=at+d*.172+Y*.141
	var q=at+d*.312+Y*.248
	var end=at+d*.38+Y*.323
	paint.tube(p,q,.084,MILK,.49,11)
	paint.tube(q,end,.042,FROST,1.19,11)
	paint.tube(end,end+Y*.016,.05,TRIM,.89,11)
	paint.tube(end+Y*.016,end+Y*.017,.034,"5c3320",1.,11)
	for j in 7:
		var aa=.09+PI*j/7.
		var bb=.09+PI*(j+1)/7.
		var h=at+Vector3(.18,.195,0)
		paint.tube(h+Vector3(sin(aa)*.18,cos(aa)*.138,0),h+Vector3(sin(bb)*.18,cos(bb)*.138,0),.029,a,1.,5 if lite else 8)

func _snack(at):
	var a=palette[1]
	occlusion.penumbra(at+Y*.002+Z*.017,.26,.256,.59)
	paint.wheel(at,[[.0,.002,a],[.111,.001,palette[2]],[.169,.031,a],[.205,.131,FROST],[.191,.141,MILK],[.165,.089,MILK],[.044,.058,a],[0.,.058,a]],22)
	for j in 5:
		var u=j*2.4
		var c={"berry":"e43a36","tomato":"f0542b","orange":"ff8a22","plain":"e3b363","herb":"89a73e"}.get(flavour,"f19f38")
		var p=at+Y*(.125 if j<3 else .185)+Vector3(sin(u),0.,cos(u))*(.088 if j<3 else .064)
		if flavour=="herb":
			for leaf in 3:
				var dir=Vector3(cos(u+leaf),0.,sin(u+leaf))
				paint.leaf(p-Y*.048,p+dir*.095+Y*(.042+.033*leaf),.051,"50973f" if leaf else "819f36")
		elif flavour=="plain":
			paint.pod(p,Vector3(.075,.051,.064),c,Vector3(j*.19,u,.16),8)
			_stroke(p+Y*.048,.009,.042,u,"b87743")
		else:
			paint.pod(p,Vector3(.076,.067,.076),c,O,9)
			paint.leaf(p+Y*.062,p+Vector3(.072*cos(u),.092,.073*sin(u)),.027,"499536")
			if flavour=="berry":
				for k in 4:
					var angle=u+k*1.59
					var pt=p+Vector3(sin(angle)*.052,.043,cos(angle)*.052)
					_stroke(pt,.006,.009,angle,"ffd97a")
