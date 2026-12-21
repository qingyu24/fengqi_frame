extends Node3D

# The animal uses one skinned surface. Its home is a second, interchangeable
# surface shared with the loose shells. +Z is the lip of the shell.
const RIG=preload("res://rig_mesh.gd")
const CORAL="ed5b36"
const RED="bd3729"
const PEACH="ff9560"
const TIP="fff3c7"
const BASE=Vector3(0,.221,.135)
static var _houses={}
var _shell:MeshInstance3D
var _lite=false
var _kind=-1
var _rig:Skeleton3D
var _body:int
var _eyes=[]
var _feelers=[]
var _claws=[]
var _legs=[]
var _stride=0.
var _time=0.

func build(lite:bool,kind:int):
	if _rig:
		wear(kind)
		return
	_lite=lite
	_shell=MeshInstance3D.new()
	_shell.name="BorrowedShell"
	add_child(_shell)
	wear(kind)
	_rig=Skeleton3D.new()
	_rig.name="HermitRig"
	add_child(_rig)
	var g=RIG.new(_rig,lite)
	_body=g.joint("Carapace",-1,BASE)
	g.oval(0,.011,.044,.439,.281,.401,CORAL,0.,0.,0.,16)
	g.oval(0,-.031,.077,.392,.218,.363,"ffb36a",0.,0.,0.,14)
	g.oval(0,.043,.095,.43,.199,.314,"ff7442",0.,0.,0.,16)
	g.oval(0,.029,.258,.051,.03,.02,"682e28",.03)
	for k in 2:
		var side=2*k-1
		g.idx=_body
		g.oval(.105*side,.045,.227,.068,.04,.033,"fa6c56",0.,0.,.47*side)
		g.oval(.117*side,.053,.221,.013,.013,.015,TIP)
		g.oval(.095*side,.051,.241,.013,.013,.015,TIP)
		g.oval(.046*side,-.032,.232,.052,.056,.07,"ffd48a")
		_eye(g,side,k)
		_feeler(g,side,k)
		_claw(g,side,k)
		_leg(g,side,2*k,false)
		_leg(g,side,2*k+1,true)
	var body=g.finish()
	body.name="StrawberryHermit"
	body.custom_aabb=AABB(Vector3(-.68,-.09,-.54),Vector3(1.36,.99,1.28))
	pose(0.,0.,0.,0.)

func wear(kind:int):
	kind=clampi(kind,0,3)
	if _kind==kind or not _shell:return
	_kind=kind
	_shell.mesh=_mesh(kind,_lite)

static func shell(kind:int,lite:bool)->Node3D:
	var empty=MeshInstance3D.new()
	empty.name="EmptyShell"
	empty.mesh=_mesh(clampi(kind,0,3),lite)
	return empty

static func _mesh(kind:int,lite:bool):
	var key=kind+4*int(lite)
	if not _houses.has(key):_houses[key]=Whorl.new().make(kind,lite)
	return _houses[key]

func _eye(g,s,k):
	var stalk=g.joint("EyeStalk"+str(k),_body,Vector3(.097*s,.085,.161))
	g.oval(.009*s,.075,.015,.072,.192,.081,PEACH,-.12*s,.18)
	g.oval(.017*s,.131,.024,.088,.056,.099,TIP)
	var ball=g.joint("Eye"+str(k),stalk,Vector3(.018*s,.171,.036))
	g.oval(0,0,0,.122,.144,.124,"301b27",0.,0.,0.,12)
	g.oval(-.006*s,.013,.028,.11,.118,.092,"211a28",0.,-.25,0.,12)
	g.oval(-.016,.042,.064,.036,.042,.028,"fffcec")
	g.oval(.014,-.005,.072,.014,.014,.011,"b7e6fc")
	_eyes.append([stalk,ball])

func _feeler(g,s,k):
	var a=g.joint("Antenna"+str(k),_body,Vector3(.124*s,.051,.181))
	_link(g,Vector3.ZERO,Vector3(.092*s,.142,.092),.018,"b64023")
	var b=g.joint("Whisker"+str(k),a,Vector3(.092*s,.142,.092))
	_link(g,Vector3.ZERO,Vector3(.146*s,.109,.124),.014,"e6682a")
	g.oval(.146*s,.109,.124,.037,.043,.037,"ffcd68",0,0,0,7)
	_feelers.append([a,b])

# The wrists move independently. Paired, curved fingers make an open gap
# between the tips even when viewed from the high walking camera.
func _claw(g,s,k):
	var r=1.11 if s>0 else .78
	var arm=g.joint("Chela"+str(k),_body,Vector3(s*.126,-.054,.09))
	var elbow=Vector3(s*.134,-.049,.035)
	var wrist=Vector3(s*.163,.004,.163)
	_link(g,Vector3.ZERO,elbow,.087,RED)
	g.oval(elbow.x,elbow.y,elbow.z,.093,.082,.088,PEACH)
	_link(g,elbow,wrist,.084,CORAL)
	var hand=g.joint("Pincer"+str(k),arm,wrist)
	g.oval(0,.03*r,0,.211*r,.208*r,.172*r,CORAL,0.,.18,0.,13)
	g.oval(.023*s*r,.041*r,.019*r,.174*r,.174*r,.154*r,"f35130",0.,0.,0.,11)
	g.oval(.067*s*r,.113*r,.017*r,.102*r,.175*r,.126*r,CORAL,-.08*s,.22,0.,11)
	g.oval(.052*s*r,.176*r,.04*r,.078*r,.123*r,.095*r,PEACH,.34*s,.37)
	g.oval(.034*s*r,.215*r,.055*r,.057*r,.066*r,.068*r,TIP,.6*s,.43)
	g.oval(.023*s*r,.097*r,.081*r,.033*r,.033*r,.032*r,TIP)
	g.oval(.059*s*r,.061*r,.087*r,.022*r,.021*r,.027*r,"ffd788")
	var thumb=g.joint("Dactyl"+str(k),hand,Vector3(-.061*s*r,.076*r,0.))
	g.oval(-.013*s*r,.045*r,.009*r,.084*r,.141*r,.105*r,"ff753e",.16*s,.18)
	g.oval(-.016*s*r,.098*r,.026*r,.054*r,.063*r,.066*r,TIP,-.42*s,.49)
	_claws.append([arm,hand,thumb])

# Two pairs of walking legs. The shorter posterior pairs stay inside the
# aperture, holding on. Solve the visible knees to plant the toes in stance.
func _leg(g,s,k,back):
	var hip=Vector3(s*.119,-.047,-.085 if back else .023)
	var thigh=g.joint("Leg"+str(k),_body,hip)
	var upper=.237 if back else .222
	var lower=.321 if back else .311
	var foot=Vector3(s*(.467 if back else .511),.008,-.178 if back else .147)
	_link(g,Vector3.ZERO,Vector3(0,upper,0),.084,RED)
	g.oval(0,upper*.82,0,.09,.107,.097,CORAL)
	var knee=g.joint("Knee"+str(k),thigh,Vector3(0,upper,0))
	g.oval(0,0,0,.091,.077,.087,PEACH)
	_link(g,Vector3.ZERO,Vector3(0,lower*.55,0),.077,CORAL)
	g.oval(0,.157,0,.063,.044,.059,"ffbe76")
	_link(g,Vector3(0,lower*.49,0),Vector3(0,lower*.92,0),.053,"f8703c")
	_link(g,Vector3(0,lower*.83,0),Vector3(0,lower,0),.031,TIP)
	_legs.append([thigh,knee,hip,foot,upper,lower])

func _link(g,a,b,d,c):
	var len=a.distance_to(b)
	var mid=(a+b)*.5
	var rot=Basis(Quaternion(Vector3.UP,(b-a).normalized())).get_euler()
	g.oval(mid.x,mid.y,mid.z,d,len+d*.45,d,c,rot.z,rot.x,rot.y,8)

func _rotate(idx,x,y,z):
	_rig.set_bone_pose_rotation(idx,Quaternion.from_euler(Vector3(x,y,z)))

func pose(dt:float,pace:float,hide:float,reach:float):
	if not _rig:return
	pace=clampf(pace,0.,1.)
	var h=smoothstep(0.,1.,hide)
	var active=1.-h
	pace*=active
	var wave=clampf(reach,0.,1.)*active
	_time+=dt
	_stride+=dt*pace*13.
	var rock=sin(_stride)*pace
	var t=_time
	var breath=sin(3.38*t)
	var bob=absf(rock)*.024+breath*.006
	var neck=BASE+Vector3(.012*rock,bob+.024*wave,.022*wave)
	# Pull the face back and let the larger claw cover the entrance.
	var anchor=neck.lerp(Vector3(-.006,.177,-.047),h)
	var shrink=1.-.57*h
	_rig.set_bone_pose_position(_body,anchor)
	_rig.set_bone_pose_scale(_body,Vector3.ONE*shrink)
	_shell.position=Vector3(.009*rock,active*(.037+bob),-.073)
	_shell.rotation=Vector3(-.024*wave+.01*breath*active,.027*rock,-.052*rock)
	for i in 2:
		var s=i*2-1
		var sway=sin(t*2.2+.23*i)
		_rotate(_eyes[i][0],.084*sway-.28*wave+h*.92,.078*sway,-s*.067+.067*rock)
		var blink=clampf((absf(fmod(t+.35,4.17)-1.29)-.013)*15.,.08,1.)
		_rig.set_bone_pose_scale(_eyes[i][1],Vector3(1.,blink,1.))
		_rotate(_feelers[i][0],.18*sin(5.2*t+i)-.25*wave,.18*sin(t*4.1+.62*i),s*(.19*sway-.33*h))
		_rotate(_feelers[i][1],.24*sin(5.2*t-.75+i),.09*breath,.14*sway)
		var up=wave*(1.+.116*sin(12.5*t+PI*i))
		var cover=smoothstep(.54,1.,h)
		var wrist=Vector3(s*.163,.004,.163)
		var plug=Vector3(-s*.009,-.041,.448*(.77 if _kind==0 else 1.))
		_rig.set_bone_pose_position(_claws[i][1],wrist.lerp(plug,cover))
		_rig.set_bone_pose_scale(_claws[i][1],Vector3.ONE*(1.+.42*cover))
		_rotate(_claws[i][0],-.96*up-.199*s*rock-.061*sway-.18*h,.12*s*up,-s*.03)
		_rotate(_claws[i][1],.17+.52*up+.062*breath,.014*s,-.183*s+.26*up*sin(t*11.))
		_rotate(_claws[i][2],.05,0.,s*(.21+.15*sway+.26*up*sin(15.*t)))
	for i in _legs.size():
		var f=_legs[i]
		var phase=_stride+PI*(int(i/2)+i%2)
		var offset=Vector3(0.,maxf(0.,sin(phase))*.097,.076*cos(phase))*pace
		var leg=(f[3]+offset-neck-f[2]).lerp(Vector3(.12*signf(f[3].x),-.146,.028),h)
		var u=leg.normalized()
		var up=(Vector3.UP-u*u.y).normalized()
		var d=leg.length()
		var a=clampf((f[4]*f[4]+d*d-f[5]*f[5])/(2.*f[4]*d),-.999,.999)
		var upper=u*a+up*sqrt(1.-a*a)
		var lower=(leg-upper*f[4]).normalized()
		var q=Quaternion(Vector3.UP,upper)
		_rig.set_bone_pose_rotation(f[0],q)
		_rig.set_bone_pose_rotation(f[1],q.inverse()*Quaternion(Vector3.UP,lower))

# A widening helical tube. Close the narrow end into a spire. At the other
# end, roll the lip inwards around a shaded, recessed entrance.
class Whorl:
	const LIP_HEIGHT=.224*1.07 # The rolled edge rests at y=0.
	var v=PackedVector3Array()
	var n=PackedVector3Array()
	var c=PackedColorArray()
	var ix=PackedInt32Array()
	var kind:int
	var light:bool
	var whorls:float
	var height:float
	var radius:float
	var size:float
	var body:Color
	var stripe:Color
	var fleck:Color
	var lip:Color

	func _point(p,normal,tint):
		v.append(p)
		n.append(normal.normalized())
		c.append(tint)

	func _zip(start,count):
		for j in count:
			var a=start+j
			var b=start+(j+1)%count
			ix.append_array(PackedInt32Array([a,a+count,b,b,a+count,b+count]))

	func _paint(t,b):
		var u=cos(b)
		var d=t*TAU
		var band=sin(b)
		var tint=body
		match kind:
			0:
				tint=body.lerp(stripe,.5+.44*sin(d*8.+band*2.))
				if u>.4 and absf(sin(6.*b))>.92:tint=fleck
			1:
				var o=pow(absf(cos(d*3.37+b*.75)),3.)*pow(absf(cos(3.52*b-.49*d)),2.)
				tint=body.lerp(stripe,smoothstep(.12,.38,o))
				if band<-.44:tint=tint.lerp(fleck,.41)
			2:
				var tooth=cos(d*7.+4.2*absf(band-.28))
				tint=body.lerp(stripe,smoothstep(.0,.73,tooth))
				if absf(band-.72)<.071:tint=fleck
			3:
				tint=body.lerp(stripe,.35+.32*cos(d*11.+band*2.))
				if band<-.2:tint=tint.lerp(fleck,.68)
		if u<.03:tint=tint.darkened(.28)
		if u>=.03 and absf(band-.935)<.044:tint=tint.darkened(.31)
		return tint.darkened(.25*pow(maxf(0.,-band),2.))

	func _turn(t:float,b:float):
		var a=t*TAU
		var q=exp(-(.46 if kind==2 else .75)*t)
		var tail=1.-smoothstep(whorls-.45,whorls,t)
		var radius_scale=q*tail
		var bulge=sin(PI*minf(1.,t/.96))
		var center=Vector3(.026+.067*(1.-q),LIP_HEIGHT+height*(1.-q),-.013-.14*(1.-q))
		var ramp=maxf(0.,1.-t/.48)
		center.z+=ramp*ramp*.262
		center.x+=maxf(0.,1.-t/.21)*.123
		var out=Vector3(-cos(a),0.,-sin(a))
		var fluting=1.+.027*cos(a*(8. if kind!=3 else 11.)+1.14*sin(b))
		var horizontal=cos(b)*radius*fluting*(1.+.21*bulge)
		if horizontal<0.:horizontal*=lerpf(1.,.72,smoothstep(.01,.24,t))
		var vertical=sin(b)*(.224+.071*bulge)
		var at=center+radius_scale*(out*(.149+horizontal)+Vector3.UP*vertical)
		return at*size

	func _shell():
		var count=16 if light else 24
		var rings=int(whorls*(23 if light else 36))
		for i in rings+1:
			var t=whorls*i/rings
			for j in count:
				var b=TAU*j/count
				var at=_turn(t,b)
				var a=t*TAU
				var normal=Vector3(-cos(a)*cos(b),sin(b),-sin(a)*cos(b))
				var tint=_paint(t,b)
				if i==0:tint=lip
				_point(at,normal,tint)
			if i>0:_zip((i-1)*count,count)

	func _mouth():
		# The opening shares the first row of vertices with the outer whorl.
		var count=16 if light else 24
		var center=Vector3(0.,LIP_HEIGHT,.249)*size
		var profile=[[1.,0.,lip],[1.07,.023,lip],[.995,.05,lip.lightened(.2)],[.866,.045,lip],[.8,.012,Color("995044")],[.67,-.035,Color("512334")],[.28,-.084,Color("361f2c")],[.0,-.087,Color("2a1420")]]
		for i in profile.size():
			var h=profile[i]
			for j in count:
				var b=-TAU*j/count
				var outer=_turn(0.,b)
				var p=center+(outer-center)*h[0]+Vector3.BACK*h[1]*size
				if kind==0 and i>0:
					var notch=maxf(0.,cos(b*5.15+.5))
					p.z-=size*.074*notch
					p.y-=size*.066*notch*maxf(0.,sin(b))
				var a=(outer-center).normalized()
				var normal=a if i<2 else (Vector3.BACK if i<4 else (Vector3.BACK-a*.63))
				_point(p,normal,h[2])
			if i>0:_zip(v.size()-2*count,count)

	func _crown():
		# Pink fluted growths like a murex shell. Each blade has a pale edge.
		var count=7 if light else 10
		for i in 9:
			var f=i/8.
			var a=.71+f*4.49
			var outward=Vector3(-cos(a),0.,-sin(a))
			var root=_turn(a/TAU,.53)
			var ray=(outward+Vector3.UP*1.26).normalized()
			var tangent=Vector3(sin(a),0.,-cos(a))
			var up=ray.cross(tangent)
			for j in 5:
				var t=j/4.
				var r=[.61,1.,.82,.36,0.][j]
				var base=root+ray*(t*(.217+.083*sin(PI*f))-.059)-up*t*t*.049
				for k in count:
					var u=k*TAU/count
					var p=base+r*(tangent*.112*cos(u)+up*.049*sin(u))
					var normal=tangent*cos(u)+up*1.34*sin(u)+ray*t
					_point(p,normal,[stripe,body,body,lip,Color("fff0be")][j])
				if j>0:_zip(v.size()-2*count,count)

	func make(index:int,lite:bool):
		kind=index
		light=lite
		whorls=[2.24,3.04,4.21,2.86][kind]
		height=[.409,.476,.78,.503][kind]
		radius=[.207,.244,.212,.237][kind]
		size=[.81,1.,.96,1.][kind]
		body=Color(["d9b48b","fff0ca","a6ecd4","ff8f9f"][kind])
		stripe=Color(["895341","e45418","147587","bd355d"][kind])
		fleck=Color(["fee1af","ec864a","ffe49a","ffdaaa"][kind])
		lip=Color(["e5c6a4","ffcc83","8ce5df","ffcab0"][kind])
		_shell()
		_mouth()
		if kind==3:_crown()
		var result=ArrayMesh.new()
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=v
		a[Mesh.ARRAY_NORMAL]=n
		a[Mesh.ARRAY_COLOR]=c
		a[Mesh.ARRAY_INDEX]=ix
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		var m=StandardMaterial3D.new()
		m.vertex_color_use_as_albedo=true
		m.vertex_color_is_srgb=true
		m.roughness=.54
		m.metallic_specular=.29
		result.surface_set_material(0,m)
		return result
