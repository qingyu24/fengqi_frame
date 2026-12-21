extends Node3D
## Marsh family. The skeleton is anchored at the sand or water line.
## One skin for feet, bill and plumage, one translucent contact patch.
const TAILOR=preload("res://rig_mesh.gd")
const CREAM="fff5ce"
const GOLD="ffcd3e"
const HONEY="ffae17"
const ORANGE="ff7820"
const SIENNA="a14c26"
const BROWN="69321f"
const INK="2b1722"
const SKY="a0e5ff"
const WHITE="fffff8"
const TEAL="117576"
var rig:Skeleton3D
var _kind:int
var _mum:bool
var _breast:int
var _head:int
var _lower:int
var _tuft:int
var _rump:int
var _feet=[]
var _shanks=[]
var _bank=0.
var _eyes=[]
var _wings=[]
var _clock=0.
var _stride=0.
var _walk=0.
var _float=0.
var _call=0.
var _last=INF
var _wash:ShaderMaterial
static var _caustics:Shader
var _throat:Vector3

func build(kind:int,lite:bool):
	if rig:return
	_kind=clampi(kind,0,2)
	_mum=_kind==2
	_clock=1.793*_kind
	rig=Skeleton3D.new()
	rig.name="Down"
	add_child(rig)
	var g=TAILOR.new(rig,lite)
	_breast=g.joint("Breast",-1,Vector3(0,.401 if _mum else .281,0))
	_body(g)
	_face(g)
	_paddles(g)
	var skin=g.finish()
	skin.name=["Apricot","Pecan","Chestnut"][_kind]
	var cloth=skin.mesh.surface_get_material(0)
	if RenderingServer.get_current_rendering_method()=="gl_compatibility":
		cloth.albedo_color=Color("d9ccdf")
	else:
		cloth.rim_enabled=true
		cloth.rim=.215
		cloth.rim_tint=.81
	skin.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	skin.custom_aabb=AABB(Vector3(-1.2,-.37,-1.),Vector3(2.4,1.88,2.))
	_patch()
	pose(0.,0.,0.,false,0.)
	_last=INF

# A soft vaned feather, anchored at the base.
func _plume(g,a,b,w,d,c):
	var v=b-a
	g.turn(a,[[0.,0.],[.17,.45],[.45,.5],[.81,.3],[1.,0.]],c,Vector3(w,v.length(),d),Basis(Quaternion(Vector3.UP,v.normalized())).get_euler(),9)

func _body(g):
	var ochre=[GOLD,"e99732","a34d26"][_kind]
	var wing=[HONEY,"a2511e","80422c"][_kind]
	var belly=[CREAM,"ffe799","ffe1a4"][_kind]
	var f=1.48 if _mum else 1.
	g.oval(0,0,-.039*f,.475*f,.412*f,.626*f,ochre,0,.184,0,19)
	g.oval(0,-.038*f,.078*f,.432*f,.353*f,.434*f,belly,0,-.05,0,16)
	if _mum:
		g.oval(0,.126,.198,.457,.537,.441,"c16a34",0,.276,0,16)
		g.oval(0,.139,.275,.413,.484,.312,"ffedc4",0,.207,0,16)
		g.oval(0,.076,.233,.489,.088,.443,"fffad6",0,.081,0,16)
	# Softer edges where the breast meets the neck.
	for j in range(-2,3):
		var x=.052*j
		var y=.062 if _mum else .087
		var z=.238 if _mum else .227
		var bottom=.029 if _mum else .059
		_plume(g,Vector3(x,y,z-.038)*f,Vector3(x*1.18,-bottom+.016*abs(j),z+.073-.013*abs(j))*f,.094*f,.069*f,"fff2c8" if j%2 else belly)
	if _kind>0:
		for j in range(-2,3):
			var x=.052*j
			var h=.199-.006*j*j
			var depth=.265-.014*j*j
			g.oval(x*f,h*f,-depth*.601*f,.059*f,.048*f,.199*f,wing if j%2==0 else SIENNA,-.117*j,-.013,-.086*j,9)
	_rump=g.joint("Tail",_breast,Vector3(0,.038,-.201)*f)
	for j in range(-2,3):
		var l=1.-.174*abs(j)
		_plume(g,Vector3(.034*j,0,0)*f,Vector3(.067*j,.171*l,-.241*l)*f,.132*f,.11*f,wing if j%2 else ochre)
	for i in 2:
		var s=i*2.-1.
		var span=.363*f
		_wings.append(g.joint("Shoulder"+str(i),_breast,Vector3(s*.204,.034,.101)*f))
		g.oval(.127*s*f,0,0,.321*f,.142*f,.221*f,wing,0,0,0,13)
		# Primaries fold to form a striped fan along each flank.
		for j in 4:
			var dz=(j-1.5)*.052*f
			var x=(span-.006*f*j*j)*s
			g.oval(x*.634,0,dz,abs(x)*.842,.081*f,.083*f,BROWN if _mum else ochre,0,0,s*.039*j,10)
			if _mum:
				g.oval(x*.613,.028*f,dz,abs(x)*.398,.061*f,.085*f,CREAM)
				g.oval(x*.602,.044*f,dz,abs(x)*.306,.044*f,.081*f,TEAL if j%2==0 else "17536d")
			g.oval(x*.382,.064*f,dz,abs(x)*.487,.052*f,.07*f,wing if j%2 else ochre,0,0,s*.072,10)
		g.oval(.076*s*f,.024*f,0,.211*f,.127*f,.213*f,ochre,0,0,0,11)

func _face(g):
	_throat=Vector3(0,.393,.247) if _mum else Vector3(0,.242,.137)
	_head=g.joint("Head",_breast,_throat)
	var n=g.vertex.size()
	var size=Vector3(1.11,1.056,1.09) if _mum else Vector3.ONE
	var color=[GOLD,"ffbd42","984620"][_kind]
	g.turn(Vector3.ZERO,[[-.226,0.],[-.221,.078],[-.192,.158],[-.151,.211],[-.102,.253],[-.055,.271],[.0,.274],[.042,.267],[.084,.254],[.136,.225],[.183,.181],[.224,.117],[.246,.057],[.25,0.]],color,size*Vector3(1.,1.,.945),Vector3.ZERO,32)
	# The pale cheeks, blush, dark cap and eye line follow the head volume.
	for j in range(n,g.vertex.size()):
		var p=(g.vertex[j]-g.rest[_head])/size
		var pigment=g.pigment[j]
		var white=1.-smoothstep(-.091,.019,p.y+.109-.128*p.z-absf(p.x)*.113)
		if _kind>0:
			var line=.009+.107*(.19-p.z)
			white=1.-smoothstep(.076,.133,p.y-.13*p.z-.079*absf(p.x))
			pigment=pigment.lerp(Color(BROWN if _mum else SIENNA),smoothstep(.08,.155,p.y))
			pigment=pigment.lerp(Color("fff4cf" if _mum else "ffe277"),white)
			var stripe=1.-smoothstep(.022,.062,absf(p.y-line))
			pigment=pigment.lerp(Color("643120" if _mum else "88421c"),stripe*smoothstep(.098,.172,absf(p.x))*(1.-smoothstep(.128,.241,-p.z)))
		else:
			pigment=pigment.lerp(Color("fff59d"),white)
		var cheeks=Vector3((absf(p.x)-.204)/.062,(p.y+.064)/.035,(p.z-.16)/.091)
		g.pigment[j]=pigment.lerp(Color("ff8254"),.96*exp(-.45*cheeks.length_squared()))
	_tuft=g.joint("Tuft",_head,Vector3(0,.195,-.018))
	for j in range(-1,2):
		var sprig=.161-.042*abs(j)+.018*j
		var h=sprig*[1.,.832,.566][_kind]
		var tip=Vector3(.117*j-.045,h,-.144+.05*j)
		var c=["ffbc20","ae4d1d","763621"][_kind]
		_plume(g,Vector3(.027*j,0,.067),tip,.087,.106,c if j!=0 else ["ffdf41","cd651d","8a3e21"][_kind])
	g.idx=_head
	for s in [-1.,1.]:
		var c=["ffe05a","ffc151","fff3c6"][_kind]
		for j in 2:
			var ear=Vector3(.233*s,-.047-j*.047,.032)
			var tip=Vector3((.306-j*.016)*s,-.016-j*.056,-.081)
			_plume(g,ear*size,tip*size,.078,.082,c)
	for i in 2:
		var s=i*2.-1.
		g.idx=_head
		var at=Vector3(.149*s,.007,.2075)*size
		var yaw=.584*s
		_eyes.append(g.joint("Eye"+str(i),_head,at))
		var f=1. if _mum else 1.046
		var front=Vector3(sin(yaw),0,cos(yaw))
		var side=Vector3(cos(yaw),0,-sin(yaw))
		for layer in [[-.007,.0,.128,.142,.043,"ffdb75"],[.002,.006,.119,.133,.042,INK],[.006,-.003,.099,.111,.042,"a04b16"],[.013,.009,.091,.099,.04,"231927"]]:
			var pos=front*layer[0]
			g.oval(pos.x,layer[1],pos.z,layer[2]*f,layer[3]*f,layer[4],layer[5],0,0,yaw,16)
		var sparkle=front*.029-side*.016
		g.oval(sparkle.x,.026,sparkle.z,.036,.036,.016,WHITE,0,0,yaw,10)
		sparkle=front*.026+side*.019
		g.oval(sparkle.x,-.013,sparkle.z,.014,.015,.009,SKY,0,0,yaw,8)
	g.idx=_head
	var z=.194*size.z
	var bill=Vector3(1.08,1.46,.468) if _mum else Vector3(1.,1.04,.476)
	var top=g.vertex.size()
	g.turn(Vector3(0,-.044,z),[[0.,.066],[.047,.095],[.079,.087],[.101,.091],[.124,.096],[.149,.084],[.167,.053],[.173,0.]],ORANGE,bill,Vector3(PI*.5+.047,0,0),15)
	for j in range(top,g.vertex.size()):
		var p=g.vertex[j]-g.rest[_head]
		var u=(p.z-z)/(.173*bill.y)
		g.vertex[j].y+=.019*pow(absf(p.x)*10.,2.)-.013*sin(PI*u)
		g.pigment[j]=g.pigment[j].lerp(Color("ffb127"),smoothstep(-.044,-.002,p.y))
	for s in [-1.,1.]:g.oval(s*.035,-.014,z+bill.y*.074,.016,.011,.025,"a8451b",0,.13,-s*.123,8)
	_lower=g.joint("Bill",_head,Vector3(0,-.091,z))
	g.oval(0,.014,.049*bill.y,.114,.067,.123*bill.y,"89311c",0,.05,0,11)
	var bottom=g.vertex.size()
	g.oval(0,-.003,.092*bill.y,.171,.044,.163*bill.y,"f65e11",0,.025,0,15)
	g.oval(0,.014,.099*bill.y,.174,.026,.153*bill.y,"772326",0,.014,0,15)
	for j in range(bottom,g.vertex.size()):
		var p=g.vertex[j]-g.rest[_lower]
		g.vertex[j].y+=.019*pow(absf(p.x)*10.,2.)-.008*sin(PI*p.z/(.173*bill.y))
	g.oval(0,.02,.11*bill.y,.099,.022,.095*bill.y,"ff8578",0,.03,0,10)

func _paddles(g):
	var f=1.34 if _mum else 1.
	for i in 2:
		var s=i*2.-1.
		_shanks.append(g.joint("Shank"+str(i),-1,Vector3(.101*s*f,.026,0)))
		g.oval(0,.095,0,.062*f,.207,.065*f,"e45514",0.,0.,0.,9)
		_feet.append(g.joint("Web"+str(i),-1,Vector3(.101*s*f,.026,0)))
		g.oval(0,0,.065*f,.122*f,.046,.157*f,"fb6c0c",0,0,0,10)
		for k in range(-1,2):
			g.oval(k*.047*f,0,.103*f,.058*f,.048,.143*f-abs(k)*.027,ORANGE,0,.018,k*.35,8)

func _tilt(id,x,y,z):
	rig.set_bone_pose_rotation(id,Quaternion.from_euler(Vector3(x,y,z)))

func pose(dt:float,speed:float,yaw:float,wet:bool,call:float):
	if not rig:return
	dt=clampf(dt,0.,.125)
	speed=clampf(speed,0.,7.)
	_clock+=dt
	var t=_clock
	var first=_last==INF
	var delta=0. if first else wrapf(yaw-_last,-PI,PI)
	_last=yaw
	rotation.y=yaw
	var target=smoothstep(.025,.63,speed)
	_walk=target if first else move_toward(_walk,target,dt*7.)
	_float=float(wet) if first else move_toward(_float,float(wet),dt*4.7)
	_call=clampf(call,0.,1.) if first else move_toward(_call,clampf(call,0.,1.),dt*12.)
	# Lock the stride to distance while walking, then to a slower
	# paddling rhythm as the shanks tuck underneath the swimming body.
	var foot_span=.283 if _mum else .198
	var travel=clampf(speed*PI/foot_span,0.,22.)
	_stride=fposmod(_stride+dt*lerpf(travel,3.13+6.*_walk,_float),TAU)
	var stride=sin(_stride)
	var walking=_walk*(1.-_float)
	var waddle=walking*cos(_stride)
	var breathe=sin(3.5*t)
	var call_cycle=t*(18.61 if _mum else 25.12)
	var peep=_call*(.78+.22*sin(call_cycle))
	var paddle=sin(t*3.79)*_float
	_bank=lerpf(_bank,clampf(delta/maxf(dt,.0001),-6.,6.)*.035,1.-exp(-dt*8.83))
	var sway=_bank
	var lift=.024*walking*absf(cos(_stride))+.006*breathe+.018*peep+.013*paddle
	var base_y=lerpf(.401,.121,_float) if _mum else lerpf(.281,.083,_float)
	var body_at=Vector3(-.023*waddle,base_y+lift,0)
	var attitude=Basis.from_euler(Vector3(.042*_walk-.041*peep,.101*stride*walking,.116*waddle+.038*paddle+.552*sway))
	rig.set_bone_pose_position(_breast,body_at)
	rig.set_bone_pose_rotation(_breast,attitude.get_rotation_quaternion())
	var idle=(1.-_walk)*(1.-_call)
	var look=.246*sin(t*1.73)*idle+.041*cos(t*3.2)+sway
	var tilt=.13*cos(t*2.1)*idle-.08*waddle
	var neck=.009*_walk*absf(stride)+.015*peep
	rig.set_bone_pose_position(_head,_throat+Vector3(0,neck,.009*sin(t*3.4)))
	_tilt(_head,-.204+.052*breathe-.171*peep-.061*_walk,look-.075*walking*stride,tilt)
	_tilt(_lower,.507*peep,0.,0.)
	_tilt(_tuft,.112*breathe+.173*walking*stride-.188*peep,0.,.074*cos(t*3.1))
	_tilt(_rump,.153*_walk+.121*sin(t*4.98),.135*sin(t*8.83),0.)
	var blink=clampf(14.1*absf(fposmod(t+.83,3.791)-.29),.046,1.)
	var flutter=_call*(.68+.32*cos(call_cycle*.88))
	var rush=smoothstep(1.7,3.7,speed)*walking
	var spread=clampf(flutter+.19*_walk+.035*breathe+rush*(.152+.129*stride),0.,1.)
	var reach=minf(.5*foot_span,speed*.071)
	for i in 2:
		var s=i*2.-1.
		rig.set_bone_pose_scale(_eyes[i],Vector3(1.,blink,1.))
		var swing=stride*s
		var up=maxf(0.,s*cos(_stride))
		var step=Vector3(s*(.134 if _mum else .101),.026+.075*up*walking,reach*swing*walking)
		var kicking=Vector3(step.x,-.106+.039*up,-.156+.128*swing)
		var ankle=step.lerp(kicking,_float)
		var hip=body_at+attitude*Vector3(step.x*.761,-.047,-.025)
		# Both feet have independent planted and swinging phases.
		var shin=hip-ankle
		rig.set_bone_pose_position(_shanks[i],ankle)
		rig.set_bone_pose_scale(_shanks[i],Vector3(1.,shin.length()/.19,1.))
		rig.set_bone_pose_rotation(_shanks[i],Quaternion(Vector3.UP,shin.normalized()))
		rig.set_bone_pose_position(_feet[i],ankle)
		_tilt(_feet[i],-.258*up*walking+(1.41+.58*swing)*_float,.205*s,0.)
		var wing=Basis(Vector3.UP,s*(1.387-spread*1.16))
		wing=wing*Basis(Vector3.BACK,s*(-.106+spread*.74-.042*waddle))
		wing=wing*Basis(Vector3.RIGHT,1.516-spread*1.456)
		rig.set_bone_pose_rotation(_wings[i],wing.get_rotation_quaternion())
	_wash.set_shader_parameter("motion",Vector3(t,_float,_walk))

const CONTACT="""
shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
uniform vec3 motion;
void fragment() {
	vec2 p=(UV-.5)*1.9;
	float t=motion.x;
	float wet=motion.y;
	float pace=motion.z;
	float d=length((p-vec2(.0,.041))*vec2(1.17,.84));
	float shade=(1.-smoothstep(.04,.362,d))*.29;
	float white=0.;
	if(wet>0.){
		vec2 wake=vec2(p.x,p.y-.057*pace)*vec2(1.14,.83);
		float r=length(wake);
		float phase=fract((r-.279)*2.67-t*(.38+.43*pace));
		float ring=1.-smoothstep(.008,.052,abs(phase-.5));
		white=.76*ring*smoothstep(.256,.357,r)*(1.-smoothstep(.37,.706,r));
		white+=.83*(1.-smoothstep(.007,.027,abs(d-.273-.015*cos(4.2*t))));
		white*=wet*(.72+.28*sin(23.*p.x+6.7*t));
	}
	ALBEDO=mix(vec3(.063,.032,.03),vec3(.79,.99,.94),smoothstep(.018,.167,white));
	ALPHA=max(shade,white);
}
"""

func _patch():
	var patch=MeshInstance3D.new()
	patch.name="PaddleWake"
	patch.mesh=PlaneMesh.new()
	patch.mesh.size=Vector2.ONE*(2.78 if _mum else 1.9)
	patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	patch.position.y=.016
	_wash=ShaderMaterial.new()
	if not _caustics:
		_caustics=Shader.new()
		_caustics.code=CONTACT
	_wash.shader=_caustics
	_wash.render_priority=1
	patch.material_override=_wash
	add_child(patch)
