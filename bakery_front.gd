extends RefCounted
## A working hatch sits beside the recessed front door. The baking hall
## behind it keeps the street oven and flue outside the roofline.
const Clay=preload("res://hearth_prop.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const WALL="ffe6b5"
const BEAM="713720"
const CUT="b26130"
const SHADE="472326"
const RED="b83924"
const PINE="1d6052"
const GOLD="efa93f"
const LEMON="ffdc7d"
const MINT="69b899"
const CREAM="fff5da"
const TILE=["ce4824","dc5a29","c44323","e26730","cb4720","ee7530"]
const ENTRY=Vector3(-1.82,.06,-3.36)
var _door
var _hatch
var _board
var _loaf
var _pan
var _cake
var _steam
var _light
var _time=0.
var _lit=0.
var _opening=0.
var _shade=0.
var _first=true

func build(t):
	var paint=StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo=true
	paint.vertex_color_is_srgb=true
	paint.roughness=.8
	paint.metallic_specular=.24
	_light=paint.duplicate()
	_light.emission_enabled=true
	_light.emission=Color("ffb457")
	_light.emission_energy_multiplier=.36
	var house=Clay.new(t.compact)
	var roof=Clay.new(t.compact)
	var warm=Clay.new(t.compact)
	_hall(house,warm)
	_porch(house,warm)
	house.bake(t,paint)
	warm.bake(t,_light,false)
	# Roof supports are separated for the camera's foreground cutaway.
	_tiles(roof,Vector3(-.43,4.24,-6.664),1.703,1.198,5.648,-Z,X,7,16)
	_tiles(roof,Vector3(-1.84,4.051,-4.656),1.39,1.349,3.08,X,Z,6,10)
	var cover=t.group(t,Vector3(-1.6,0,-4.1))
	cover.add_to_group("shore_cover")
	roof.bake(cover,paint).position=-cover.position
	_door_and_hatch(t,paint)
	_sign(t,paint)
	_vapor(t)
	pose(t,.0,"quiet",.0,false)
	_first=true

func _hall(m,glow):
	var origin=Vector3(-.43,0,-6.719)
	m.block(origin+Y*1.476,Vector3(5.113,2.952,3.009),WALL)
	m.block(origin+Y*.257,Vector3(5.196,.514,3.094),"bc6338")
	m.block(origin+Y*.524,Vector3(5.27,.123,3.16),BEAM)
	m.block(origin+Y*2.85,Vector3(5.24,.208,3.162),BEAM)
	for side in [-1,1]:
		var face=origin+X*2.55*side
		for i in range(-1,2):
			m.block(face+Y*1.525+Z*i*1.48,Vector3(.203,2.98,.18),BEAM)
		for j in [-1,1]:
			var p=face+Y*1.638+Z*.718*j
			m.block(p,Vector3(.213,1.254,.842),BEAM)
			glow.block(p+X*side*.099,Vector3(.04,1.07,.68),"ffb45d")
			m.block(p+X*side*.124,Vector3(.06,1.155,.06),CUT)
			m.block(p+X*side*.124,Vector3(.06,.06,.733),CUT)
		# Timber-framed gables on the two ends.
		var a=face+Y*2.87+X*.018*side
		var b=a+Y*1.321
		m.plane(a+Z*1.49*side,b+Z*.09*side,b-Z*.09*side,a-Z*1.49*side,Color(WALL))
		m.beam(a,b,.163,.133,CUT)
	for j in [-1,1]:
		var p=Vector3(.015,1.672,-6.719)+Z*1.523*j
		if j==1:p.x=1.358
		var width=1.18 if j==1 else 2.22
		m.block(p,Vector3(width+.164,1.338,.117),BEAM)
		glow.block(p+Z*.061*j,Vector3(width,1.145,.046),"ffc670")
		for u in [-1,1]:
			m.block(p+Z*.091*j+X*width*.166*u,Vector3(.059,1.19,.05),CUT)
		m.block(p+Y*.104+Z*.091*j,Vector3(width,.065,.05),CUT)
		m.block(p-Y*.662+Z*.082*j,Vector3(width+.294,.094,.274),CUT)
		for u in [-1,1]:
			m.beam(p+Y*.656+X*(width*.5)*u,p+Y*1.165+X*(width*.5+.246)*u,.096,.137,BEAM)

# The tiles are laid along the two curved roof pitches. Each course overlaps
# the previous one and casts a little scalloped edge over its neighbours.
func _tiles(m,peak,span,fall,depth,radial,along,rows,n):
	for side in [-1,1]:
		var v=radial*side
		var u=along*side
		var edge=peak+v*span-Y*fall
		var rise=(peak-edge).normalized()
		m.block((peak+edge)*.5-Y*.124,Vector3(edge.distance_to(peak)+.07,.188,depth),BEAM,Basis(-rise,u.cross(-rise),u))
		m.beam(edge-u*depth*.5-Y*.13,edge+u*depth*.5-Y*.13,.132,.169,CUT)
		for end in [-1,1]:
			var p=peak+u*(depth*.5+.012)*end
			var q=edge+u*(depth*.5+.012)*end
			m.beam(p-Y*.155,q-Y*.155,.195,.183,BEAM)
			m.tube(p-Y*.113,q-Y*.113,.053,"ee9f50",1.,7)
			m.pod(q-Y*.133,Vector3(.107,.117,.106),GOLD,O,8)
		var w=depth/n
		var r=(peak.distance_to(edge)+.026)/rows
		var norm=u.cross(-rise).normalized()
		for row in rows:
			var at=peak.lerp(edge,row/float(rows))-rise*.002
			for i in n:
				var p=at+u*((i+.5)*w-depth*.5)
				var k=(i*7+row*11+int(i*.5)+int(row*.333))%TILE.size()
				var c=Color(TILE[k])
				var count=4 if m.lite else 6
				for j in count+1:
					var f=(2.*j/count)-1.
					var arc=1.-f*f
					var q=p+u*w*.503*f
					var end=q-rise*(r+.038*arc)+norm*(.068+.037*arc)
					var base=m.points.size()
					var dir=(norm+u*f*.39).normalized()
					m._point(q+norm*(.017+.026*arc),dir,c.darkened(.288))
					m._point(end,dir,c)
					m._point(end-norm*.071,-rise,c.darkened(.296))
					if j>0:
						m._tri(base-3,base-2,base)
						m._tri(base,base-2,base+1)
						m._tri(base-2,base-1,base+1)
						m._tri(base+1,base-1,base+2)
		for i in n:
			var p=edge+u*((i+.5)*w-depth*.5)-Y*.034
			m.tube(p-v*.031,p+v*.031,w*.278,TILE[(i+2)%TILE.size()],1.,7)
			m.tube(p+v*.032,p+v*.056,w*.127,"e79742",1.,7)
	var start=peak-along*depth*.5+Y*.032
	m.tube(start,start+along*depth,.142,RED,1.,12)
	for i in range(0,n+1,2):
		var p=start+along*depth*float(i)/n
		m.tube(p-along*.033,p+along*.033,.154,"d96732",1.,12)


func _porch(m,glow):
	var p=ENTRY
	# Two side walls, a warm vestibule, and enough depth for a real door swing.
	m.block(p+Vector3(0,1.21,-1.58),Vector3(2.538,2.42,1.045),BEAM)
	m.block(p+Vector3(0,1.085,-1.011),Vector3(1.289,2.14,.158),CUT)
	glow.block(p+Vector3(-.04,1.169,-.924),Vector3(.881,1.31,.045),"d86825")
	# The inside wall follows the brick curve behind the right-hand jamb.
	var d=[Vector3(.566,.979,.02),Vector3(.415,.979,-.195),Vector3(.313,.979,-.406),Vector3(.233,.979,-.613),Vector3(.201,.979,-.82),Vector3(.188,.979,-1.06)]
	for j in 5:
		var dir=d[j+1]-d[j]
		m.block(p+d[j]+dir*.5,Vector3(.066,1.898,dir.length()+.015),["a35a35","b1633a"][j%2],Basis(Y,atan2(dir.x,dir.z)))
	for i in 2:
		m.block(p+Vector3(-.136,.566+i*.078,-.828),Vector3(.726,.066,.258),CUT if i else BEAM)
	for k in range(-1,2):
		_bun(m,p+Vector3(-.133+.189*k,.748,-.807),.178)
	for j in range(-2,3):
		m.block(p+Vector3(.22*j,.038,-.363),Vector3(.213,.07,1.278),"b76530" if j%2 else "a55728")
	for side in [-1,1]:
		var foot=p+X*side*.966
		m.block(foot-X*.019+Y*1.168-Z*1.009,Vector3(.708,2.338,2.046),WALL)
		m.block(foot-X*.019+Y*.27-Z*1.018,Vector3(.724,.606,2.081),"bf6030")
		m.block(p+X*side*.599+Y*.931-Z*.064,Vector3(.106,1.9,.266),SHADE)
		m.block(p+X*side*.633+Y*.816+Z*.038,Vector3(.136,1.616,.112),CUT)
		for i in 4:
			m.block(p+X*side*.631+Y*(.168+i*.367)+Z*.067,Vector3(.131,.354,.156),"c4612a" if i%2 else "e79042")
		m.block(p+X*side*1.295+Y*1.137,Vector3(.143,2.319,.164),BEAM)
		m.block(p+X*side*1.295+Y*.269,Vector3(.194,.532,.223),CUT)
	m.block(p+Y*2.021-Z*.493,Vector3(1.219,.475,.937),WALL)
	m.block(p+Y*1.821-Z*.003,Vector3(1.206,.113,.15),BEAM)
	for j in 12:
		var o=p+Y*1.799+Z*.077
		var a=Vector3(.511*cos(PI*j/12.),.297*sin(PI*j/12.),0)
		var b=Vector3(.511*cos(PI*(j+1)/12.),.297*sin(PI*(j+1)/12.),0)
		glow.plane(o+a,o+a*.05,o+b*.05,o+b,Color("ffca67"))
	for k in 11:
		var u=PI*(k+.5)/11.
		var v=p+Vector3(cos(u)*.637,1.481+sin(u)*.637,.09)
		m.block(v,Vector3(.175,.174,.179),"c55f2b" if k%2 else "e4863f",Basis(Z,u))
		if k%2==1:m.beam(p+Y*1.773+Z*.1,v,.034,.055,CUT)
	m.block(p+Y*1.79+Z*.091,Vector3(1.124,.067,.073),BEAM)
	m.slab(p-Y*.017+Z*.234,1.488,.662,.076,.093,"c88653",3)
	m.slab(p+Y*.059+Z*.194,1.351,.413,.029,.059,"dfae71",3)
	for i in range(-3,4):
		m.block(p+Vector3(.183*i,.089,.342),Vector3(.112,.01,.05),RED if i%2 else CREAM)
	# Pass-through window and a slatted blind above the neighbourhood basket.
	var w=p-X*1.008+Y*1.355
	m.block(w+Z*.071,Vector3(.625,1.185,.171),BEAM)
	glow.block(w+Z*.162,Vector3(.503,1.021,.029),"ffb740")
	for i in 2:
		var centre=w+Y*(i*.401-.31)+Z*.26
		m.slab(centre-Y*.09,.635,.338,.053,.048,CUT,3)
		for j in [-1,1]:
			_bun(m,centre+X*.134*j,.22)
	m.block(w+Z*.214+Y*.41,Vector3(.674,.161,.221),CUT)
	# Facade boards and small lantern.
	var lantern=p+X*.918+Y*1.49
	m.beam(lantern+Y*.36,lantern+Y*.36+Z*.34,.053,.065,BEAM)
	m.tube(lantern+Y*.36+Z*.306,lantern+Y*.127+Z*.306,.021,BEAM)
	m.tube(lantern+Y*.139+Z*.306,lantern+Y*.272+Z*.306,.198,PINE,.296,10)
	m.tube(lantern-Y*.135+Z*.306,lantern-Y*.171+Z*.306,.15,BEAM,.86,10)
	glow.pod(lantern+Z*.306,Vector3(.14,.18,.14),"ffc85e",O,10)
	m.block(p+Y*2.289-Z*.911,Vector3(2.65,.207,2.117),BEAM)
	var up=p+Y*2.323-Z*.032
	for side in [-1,1]:
		var near=up+X*side*1.322
		var top=up+Y*1.501
		if side<0:m.plane(near,near+Y*.218,top+X*.026*side,top,Color(WALL))
		else:m.plane(near,top,top+X*.026*side,near+Y*.218,Color(WALL))
		m.beam(near+Y*.204,top,.145,.176,BEAM)
	m.plane(up-X*1.315,up-X*.061+Y*1.522,up+X*.061+Y*1.522,up+X*1.315,Color(WALL))
	m.beam(up,up+Y*1.569,.126,.15,BEAM)
	# Twin stripes cut into a rounded valance.
	for j in range(-5,6):
		var a=p+X*(j*.229)+Y*2.443+Z*.015
		var end=a+Z*.503-Y*.166
		var color=CREAM if j%2 else "318678"
		m.block((a+end)*.5,Vector3(.234,.051,.564),color,Basis(X,.329))
		m.block(end-Y*.037,Vector3(.23,.103,.062),color)
		m.pod(end-Y*.094,Vector3(.116,.066,.036),color,O,8)

func _bun(m,at,w):
	m.pod(at,Vector3(.524,.395,.414)*w,"e67a2b",O,8)
	for k in [-1,1]:
		m.pod(at+Vector3(.164*k,.256,.178)*w,Vector3(.059,.082,.188)*w,"ffebb4",Vector3(.65,-.45,0),7)

func _door_and_hatch(t,paint):
	var m=Clay.new(t.compact)
	var p=X*.55+Y*.945
	m.block(p,Vector3(1.096,1.674,.102),BEAM)
	for i in range(-2,3):
		m.block(p+X*i*.198+Z*.057,Vector3(.19,1.552,.041),PINE if i%2 else "2b7967")
	for k in [-1,1]:
		m.block(p+Y*.759*k+Z*.077,Vector3(1.114,.121,.082),CUT)
		m.block(p+X*.496*k+Z*.081,Vector3(.092,1.479,.058),"854026")
		m.block(p+Y*.571*k+Z*.102-X*.397,Vector3(.292,.077,.045),SHADE)
		m.pod(p+Y*.571*k+Z*.121-X*.282,Vector3(.031,.035,.023),GOLD,O,7)
	m.tube(p+Y*.275+Z*.069,p+Y*.275+Z*.114,.331,BEAM,1.,20)
	m.tube(p+Y*.275+Z*.109,p+Y*.275+Z*.14,.283,GOLD,1.,20)
	m.tube(p+Y*.275+Z*.135,p+Y*.275+Z*.153,.251,"ffe396",1.,20)
	m.block(p+Y*.275+Z*.169,Vector3(.044,.51,.033),CUT)
	m.block(p+Y*.275+Z*.169,Vector3(.51,.044,.033),CUT)
	m.block(p+Vector3(.365,-.137,.082),Vector3(.109,.251,.053),BEAM)
	m.pod(p+Vector3(.365,-.087,.166),Vector3(.079,.078,.074),GOLD,O,9)
	m.block(p+Vector3(0,-.377,.085),Vector3(.815,.224,.035),"12463e")
	for j in [-1,1]:
		m.block(p+Vector3(0,-.377+.112*j,.105),Vector3(.859,.027,.038),"4c9077")
	_door=m.bake(t,paint)
	_door.position=ENTRY-X*.55
	m=Clay.new(t.compact)
	for k in range(-2,3):
		m.block(Vector3(.131*k,-.454,0),Vector3(.131,.913,.029),CREAM if k%2 else PINE)
		m.pod(Vector3(.131*k,-.913,0),Vector3(.0655,.062,.021),CREAM if k%2 else PINE,O,7)
	m.block(Vector3(0,-.873,.016),Vector3(.688,.043,.045),GOLD)
	m.block(Vector3(0,-.21,.016),Vector3(.688,.037,.045),GOLD)
	_hatch=m.bake(t,paint)
	_hatch.position=ENTRY+Vector3(-1.008,1.756,.416)

func _sign(t,paint):
	var m=Clay.new(t.compact)
	var mid=-Y*.32
	for j in 3:
		var col=[BEAM,GOLD,PINE][j]
		var p=mid+Z*.038*j
		m.pod(p,Vector3(.941-j*.046,.441-j*.036,.066),col,O,19)
	for side in [-1,1]:
		var a=Vector3(side*.585,.11,-.267)
		m.tube(a,a+Z*.295,.038,BEAM,1.,8)
		m.tube(a+Z*.278,a+Z*.278-Y*.261,.023,GOLD,1.,7)
		var start=mid+Vector3(.46*side,-.171,.156)
		var end=start+Vector3(.187*side,.31,-.03)
		m.tube(start,end,.014,GOLD,1.,6)
		for k in range(1,4):
			var point=start.lerp(end,k*.274)
			m.pod(point+X*.037*side,Vector3(.076,.035,.023),LEMON,Vector3(0,0,.523*side),7)
			m.pod(point-X*.036*side+Y*.029,Vector3(.032,.064,.027),GOLD,Vector3(0,0,.194*side),7)
	_board=m.bake(t,paint)
	_board.position=ENTRY+Y*3.249+Z*.45
	m=Clay.new(t.compact)
	m.pod(O,Vector3(.496,.217,.176),"b8541b",O,16)
	m.pod(Y*.054,Vector3(.49,.204,.184),"ffa337",O,18)
	for j in range(-1,2):
		m.pod(Vector3(.217*j,.13,.12),Vector3(.061,.126,.052),"ffe598",Vector3(.44,0,-.482),9)
	_loaf=m.bake(_board,paint)
	_loaf.position=mid+Z*.181
	_loaf.rotation.z=.144
	m=Clay.new(t.compact)
	m.wheel(O,[[0.,-.112,"743e2d"],[.254,-.112,"9a5333"],[.318,-.082,"ffbd62"],[.366,.022,"ee8641"],[.339,.034,"ffd989"],[.289,-.034,"52312c"],[.004,-.04,"472c28"]],20)
	m.tube(X*.261,X*.566+Y*.057,.043,CUT,1.54,8)
	_pan=m.bake(_board,paint)
	_pan.position=mid+Vector3(-.055,-.169,.237)
	m=Clay.new(t.compact)
	m.wheel(O,[[.0,-.05,"e49233"],[.251,-.05,"f2a739"],[.266,.0,"ffcc67"],[.252,.061,LEMON],[0.,.073,"ffcb53"]],17)
	for i in 6:
		var p=Vector3(.181*cos(i*2.39),.07,.167*sin(i*2.39))
		m.pod(p,Vector3(.035,.008,.018),"ab5524",Y*i*.96,7)
	_cake=m.bake(_pan,paint)

func _vapor(t):
	# The vapor is a single small mesh. Its time comes from gameplay.
	var m=Clay.new(t.compact)
	for k in 3:
		for j in 15:
			var u=j/14.
			for side in [0,1]:
				var p=Vector3((k-1)*.18+(.104+.086*u)*(side-.5),.789*u,0.)
				var i=m.points.size()
				m._point(p,Z,Color(u,k*.5,side,1.))
				if j and side:
					m._tri(i-3,i-1,i-2)
					m._tri(i-2,i-1,i)
	var shader=Shader.new()
	shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform float clock;
varying vec3 lane;
void vertex(){
	lane=COLOR.rgb;
	float u=lane.r;
	float phase=clock*3.12-lane.g*5.6;
	VERTEX.x+=0.06*sin(u*7.3-phase)+u*(u-.67)*.42;
	VERTEX.y+=.092*sin(phase+u*3.41);
	VERTEX.z+=.02*sin(phase+u*2.64);
}
void fragment(){
	float t=lane.r;
	float mist=sin(3.14159*t)*sin(3.14159*lane.b);
	float ripple=.56+.44*cos(clock*3.12-lane.g*5.6-t*8.5);
	ALBEDO=vec3(1.,.941,.762);
	ALPHA=mist*(.189+.349*ripple);
}"""
	var mat=ShaderMaterial.new()
	mat.shader=shader
	_steam=m.bake(t,mat,false)
	_steam.extra_cull_margin=.32
	_steam.position=ENTRY+Vector3(-1.012,1.378,.508)

func pose(_town,dt,mode,near,night):
	var hot=mode=="ready" or mode=="skillet"
	var turn=1. if _first else 1.-exp(-7.1*dt)
	_time+=dt
	_opening=lerpf(_opening,smoothstep(.06,.94,float(near)),turn)
	_lit=lerpf(_lit,1. if hot else 0.,turn)
	_shade=lerpf(_shade,1. if hot else (.0 if mode=="sold" or night else .379),turn)
	_first=false
	_door.rotation.y=_opening*1.28
	_hatch.scale.y=1.-.89*_shade
	_board.rotation.x=-.129+.039*sin(_time*2.17)+_lit*.053*sin(4.15*_time)
	_board.rotation.z=.028*sin(_time*1.77)
	_light.emission_energy_multiplier=.291+.974*_lit+float(night)*.38+.158*_opening
	_loaf.visible=mode!="skillet"
	_pan.visible=not _loaf.visible
	_loaf.scale=Vector3.ONE*(.834+_lit*(.194+.046*cos(_time*4.21)))
	if _pan.visible:
		var phase=fposmod(_time*.583,1.)
		var beat=clampf((phase-.182)/.616,0.,1.)
		_pan.rotation.z=.284-.239*sin(phase*TAU)
		_pan.rotation.x=.374
		_cake.rotation.x=beat*TAU
		_cake.position=Y*(.065+1.36*beat*(1.-beat))
	_steam.visible=hot
	if hot:_steam.mesh.surface_get_material(0).set_shader_parameter("clock",_time)
