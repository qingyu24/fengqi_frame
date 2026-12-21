extends Node3D
## One skinned egret. The shore is a fixed anchor; a short promenade and
## flight live on the rig so the caller can always move the anchor.
const TAILOR=preload("res://rig_mesh.gd")
const PLUME="fff8e9"
const SNOW="fffefa"
const SKY="dbeafb"
const EDGE="b1cedf"
const INK="253448"
const EYE="142339"
const HONEY="ffba31"
const DAWN="ff781f"
const RINGS=11
const AIR_TIME=3.18
const MEAL_TIME=2.86
var rig:Skeleton3D
var flying=false
var in_water=true
var _root:int
var _chest:int
var _skull:int
var _beak:int
var _fish:int
var _fan:int
var _crest:int
var _eyes=[]
var _arms=[]
var _tips=[]
var _shins=[]
var _thighs=[]
var _feet=[]
var _spine=[]
var _mirror:MeshInstance3D
var _waves:MeshInstance3D
var _ripples:ShaderMaterial
var _clock=0.
var _walk_cycle=0.
var _flight=0.
var _wingbeat=0.
var _circle=1.
var _course=0.
var _look=0.
var _heading=0.
var _has_target=false
var _meal=MEAL_TIME
var _called=false
var _afraid=false
var _watch_height=0.
var _head_local=Vector3(0,1.284,.364)
var _last_step=0
var _drop=2.
var _drop_point=Vector2.ZERO

func setup(game):
	if rig:return
	rig=Skeleton3D.new()
	add_child(rig)
	rig.name="Egret"
	var tailor=TAILOR.new(rig,game.compact)
	_root=tailor.joint("Center",-1,Vector3.ZERO)
	_legs(tailor)
	_plumage(tailor)
	_neck(tailor)
	_face(tailor)
	var skin=tailor.finish()
	skin.name="SummerWhite"
	skin.custom_aabb=AABB(Vector3(-1.75,-.25,-1.5),Vector3(3.5,2.2,3.1))
	skin.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	_water(skin)
	_pose(0.,0.,0.,0.)

func head_pos()->Vector3:
	if not rig:return global_position+Vector3.UP*1.3
	return rig.global_transform*_head_local

func catch_fish():
	if _meal>=MEAL_TIME:_called=true

func _quill(g,a,b,width,thick,tone,n=8):
	# A rounded calamus, broad vane and pointed tip.
	var v=b-a
	var rot=Basis(Quaternion(Vector3.UP,v.normalized())).get_euler()
	g.turn(a,[[0.,0.],[.14,.37],[.48,.5],[.85,.32],[1.,0.]],tone,
		Vector3(width,v.length(),thick),rot,n)

func _legs(g):
	for i in 2:
		var sign=i*2.-1.
		var hip=Vector3(sign*.095,.604,-.035)
		_thighs.append(g.joint("Thigh"+str(i),_root,hip))
		g.turn(Vector3.ZERO,[[0.,.021],[.76,.026],[1.,.042]],INK,Vector3(1.,.322,1.),Vector3.ZERO,8)
		g.oval(0,.291,0,.12,.157,.141,SKY)
		_shins.append(g.joint("Shin"+str(i),_root,Vector3(hip.x,.037,.026)))
		g.turn(Vector3.ZERO,[[0.,.019],[.72,.021],[1.,.023]],"2d4452",Vector3(1.,.312,1.),Vector3.ZERO,8)
		g.oval(0,.306,0,.055,.078,.057,INK)
		g.oval(0,.023,0,.039,.052,.039,HONEY)
		_feet.append(g.joint("Foot"+str(i),_root,Vector3(hip.x,.027,.026)))
		g.oval(0,.006,0,.052,.038,.081,DAWN)
		for j in [-1.,0.,1.]:
			var d=.165-absf(j)*.043
			_quill(g,Vector3(0,.018,.006),Vector3(.086*j,-.008,d),.032,.025,HONEY,6)
		_quill(g,Vector3.ZERO,Vector3(0,-.009,-.066),.022,.025,HONEY,6)

func _plumage(g):
	_chest=g.joint("Chest",_root,Vector3(0,.736,0))
	g.oval(0,0,-.056,.522,.488,.888,SKY,0,-.099,0,20)
	g.oval(0,.029,-.016,.527,.464,.813,SNOW,0,-.104,0,20)
	g.oval(0,-.03,.109,.451,.427,.554,PLUME,0,-.229,0,16)
	for i in range(-3,4):
		var x=i*.046
		_quill(g,Vector3(.62*x,.042,.277),Vector3(1.21*x,-.238+.021*abs(i),.254-.017*abs(i)),.103,.069,PLUME if i%2==0 else SKY)
	_fan=g.joint("Fan",_chest,Vector3(0,.047,-.278))
	for i in range(-3,4):
		var x=.053*i
		_quill(g,Vector3(x*.31,0.,0.),Vector3(x,.03-.014*abs(i),-.386+.011*abs(i)),.05,.125,SKY if i%2 else EDGE)
	for i in 2:
		var s=i*2.-1.
		_arms.append(g.joint("Shoulder"+str(i),_chest,Vector3(s*.213,.161,.151)))
		g.oval(.214*s,.005,-.106,.591,.138,.47,SNOW,0,.016,.15*s,15)
		for j in 7:
			var a=.028+.056*j
			var length=.524+.071*sin(PI*j/7.)
			_quill(g,Vector3(s*a,-.031,-.048),Vector3(s*(a+.06),-.037,-length),.049,.163,SKY if j%2 else "c4d9e8")
			_quill(g,Vector3(s*a,.025,-.04),Vector3(s*(a+.069),.017,-length*.77),.055,.145,PLUME if j%2 else "e8f0f8")
		_tips.append(g.joint("Wrist"+str(i),_arms[i],Vector3(s*.381,0,-.034)))
		g.oval(.176*s,-.003,-.085,.439,.113,.394,SNOW,0,0,.21*s,12)
		for j in 8:
			var a=j/7.
			var u=.19+.73*a
			var start=Vector3(.036+.149*a,-.017,-.103+.132*a)
			var end=Vector3(.13+.651*sin(u*1.27),-.054+.093*a,-.629*cos(u*1.38))
			start.x*=s
			end.x*=s
			_wing_feather(g,start,end,.162-.027*a,"c0d8e8" if j%2 else SKY)
			_wing_feather(g,start+Vector3.UP*.029,start.lerp(end,.69)+Vector3.UP*.032,.139,SNOW if j%2 else "eaf4fc")
	# Three finely tapered breeding plumes spill from the saddle.
	g.idx=_chest
	for j in range(-2,3):
		var x=j*.052
		var length=.77-.047*abs(j)
		_quill(g,Vector3(.44*x,.244,-.033),Vector3(1.29*x,.221,-length*.61),.029,.077,SNOW)
		_quill(g,Vector3(1.04*x,.235,-length*.46),Vector3(.83*x,.047,-length),.022,.049,SNOW if j%2 else PLUME)

func _wing_feather(g,a,b,width,col):
	var d=b-a
	var along=d.normalized()
	var across=along.cross(Vector3.UP).normalized()
	var face=across.cross(along)
	g.turn(a,[[0.,0.],[.32,.5],[.75,.44],[.94,.24],[1.,0.]],col,Vector3(width,d.length(),.057),Basis(across,along,face).get_euler(),7)

func _neck(g):
	# Each ring follows the tangent to the live S-curve. Skin the whole tube
	# in one surface so an extended neck has no gaps or ball joints.
	var n=9 if g.lite else 13
	var offset=g.vertex.size()
	for i in RINGS:
		var u=i/float(RINGS-1)
		var j=g.joint("Neck"+str(i),_root,Vector3(0,.786+u*.5,.209+u*.159))
		_spine.append(j)
		var r=.085+.056*(1.-smoothstep(0.,.51,u))+.022*smoothstep(.7,.98,u)
		for k in n:
			var a=k*TAU/n
			var v=Vector3(sin(a),0.,cos(a))
			g.vertex.append(g.rest[j]+v*r)
			g.normal.append(v)
			g.pigment.append(Color(SKY).lerp(Color(PLUME),.5+.5*cos(a)))
			g.joints.append_array(PackedInt32Array([j,0,0,0]))
			g.influence.append_array(PackedFloat32Array([1.,0.,0.,0.]))
			if i>0:
				var l=offset+(i-1)*n+k
				var m=offset+(i-1)*n+(k+1)%n
				g.indices.append_array(PackedInt32Array([l,l+n,m,m,l+n,m+n]))

func _face(g):
	_skull=g.joint("Crown",_root,_head_local)
	g.oval(0,0,-.012,.361,.346,.433,SNOW,0,.13,0,20)
	g.oval(0,-.049,.032,.338,.253,.34,PLUME,0,0,0,15)
	for i in 2:
		var s=i*2.-1.
		g.idx=_skull
		g.oval(.074*s,-.009,.139,.133,.099,.151,"e9b439",0,.11,s*.562,11)
		g.oval(.143*s,-.056,.08,.061,.046,.074,"fbab66",0,.14,s*.526,10)
		_eyes.append(g.joint("Eye"+str(i),_skull,Vector3(.133*s,.021,.112)))
		g.oval(0,0,0,.115,.116,.042,"944811",0,0,s*.881,13)
		g.oval(.003*s,.002,.004,.107,.111,.046,"ffdb5f",0,0,s*.881,14)
		g.oval(.01*s,.001,.011,.079,.096,.047,EYE,0,0,s*.881,15)
		g.oval(.022*s,.021,.029,.024,.025,.018,"ffffff",0,0,s*.881,9)
		g.oval(.038*s,-.015,.018,.012,.011,.007,"9cdcfc",0,0,s*.881,7)
	_crest=g.joint("Streamers",_skull,Vector3(0,.121,-.094))
	for i in [-1.,1.]:
		var end=Vector3(i*.071,.05+i*.026,-.211)
		_quill(g,Vector3(.016*i,0,0),end,.043,.051,SNOW)
		_quill(g,end*.63,Vector3(.087*i,-.013+i*.037,-.445-.044*i),.026,.024,PLUME)
	g.idx=_skull
	g.turn(Vector3(0,-.008,.153),[[0.,.058],[.053,.057],[.16,.032],[.343,.009],[.375,0.]],INK,Vector3(1.04,1.,.652),Vector3(PI*.5+.058,0,0),10)
	g.turn(Vector3(0,-.011,.149),[[.001,.061],[.041,.057],[.073,.046]],HONEY,Vector3(1.055,1.,.72),Vector3(PI*.5+.048,0,0),9)
	_beak=g.joint("Mandible",_skull,Vector3(0,-.041,.15))
	g.turn(Vector3.ZERO,[[0.,.052],[.127,.034],[.284,.011],[.34,0.]],"37475b",Vector3(1.,1.,.502),Vector3(PI*.5-.018,0,0),9)
	_fish=g.joint("SilverFry",_skull,Vector3(0,-.052,.392))
	g.oval(-.025,0,0,.283,.106,.081,"3998bc",0,0,0,12)
	g.oval(-.033,-.021,.004,.258,.071,.079,"fff3bd",0,0,0,10)
	for s in [-1.,1.]:
		g.oval(.119,.027*s,0,.115,.054,.021,"ff9737",s*.542,0,0,8)
		g.oval(-.108,.008,.034*s,.027,.027,.012,EYE)
	g.oval(-.022,.042,0,.11,.056,.018,HONEY,.11)

var eating:bool:
	get:return _called or _meal<MEAL_TIME

func animate(dt:float,watch:Vector3,scared:bool):
	if not rig:return
	dt=clampf(dt,0.,.125)
	_clock+=dt
	_drop+=dt
	if not (flying or eating):_walk_cycle=fposmod(_walk_cycle+dt,8.64)
	var startled=scared and not _afraid and not flying and not eating
	_afraid=scared
	if _called and not flying:
		_meal=0.
		_called=false
	if startled:
		flying=true
		_flight=0.
		_course=_heading
		_circle=1. if sin(_clock*.74)<0. else -1.
	_meal=minf(_meal+dt,MEAL_TIME)
	var drift=to_local(watch)-rig.position
	var target=atan2(drift.x,drift.z) if drift.length_squared()>.01 else _heading
	if not _has_target:
		_heading=target
		_has_target=true
	var flap=0.
	var lift=0.
	var bank=0.
	var yaw_delta=0.
	var lean=0.
	if flying:
		_flight=minf(AIR_TIME,_flight+dt)
		var t=_flight/AIR_TIME
		var u=smoothstep(.063,.932,t)
		var angle=TAU*u
		lift=pow(maxf(0.,sin(PI*smoothstep(.063,.953,t))),.787)
		var arc=Vector3((1.-cos(angle))*.862*_circle,0,sin(angle)*1.201)
		rig.position=arc.rotated(Vector3.UP,_course)+Vector3.UP*(lift*1.774)
		flap=smoothstep(0.,.104,t)*(1.-smoothstep(.939,1.,t))
		bank=-.426*_circle*smoothstep(.26,.74,lift)
		_heading=_course+atan2(sin(angle)*.862*_circle,cos(angle)*1.201)
		lean=.18*(-cos(PI*t))*flap
		_wingbeat+=dt*TAU*lerpf(3.73,2.35,lift)
		if _flight>=AIR_TIME:
			rig.position=Vector3.ZERO
			_walk_cycle=0.
			flying=false
			_drop=0.
			_drop_point=Vector2.ZERO
	else:
		var snap=smoothstep(.13,.51,_meal)*(1.-smoothstep(1.08,1.61,_meal))
		if drift.length_squared()>.04:
			var steer=wrapf(target-_heading,-PI,PI)
			# Small movements of the float are followed with the head only.
			var correction=signf(steer)*maxf(0.,absf(steer)-.215)
			_heading+=clampf(correction,-1.,1.)*(1.-exp(-dt*2.23))*(1.-snap)
		yaw_delta=clampf(wrapf(target-_heading,-PI,PI),-.824,.824)
		_watch_height=lerpf(_watch_height,clampf(atan2(1.25-drift.y,maxf(.48,Vector2(drift.x,drift.z).length()))*.48,-.23,.31),1.-exp(-dt*3.1))
	rig.rotation.y=_heading
	_look=lerpf(_look,yaw_delta,1.-exp(-dt*6.8))
	_pose(flap,lift,bank,lean)

func _turn(b,x,y=0.,z=0.):
	rig.set_bone_pose_rotation(b,Quaternion.from_euler(Vector3(x,y,z)))

func _segment(idx,base,tip,len):
	var segment=tip-base
	rig.set_bone_pose_position(idx,base)
	rig.set_bone_pose_rotation(idx,Quaternion(Vector3.UP,segment.normalized()))
	rig.set_bone_pose_scale(idx,Vector3(1.,segment.length()/len,1.))

func _pose(flap,lift,bank,lean):
	var t=_clock
	var pace=_walk_cycle
	var walking=smoothstep(.14,.37,pace)*(1.-smoothstep(3.47,3.7,pace))
	var stride=clampf((pace-.25)/.826,0.,4.)
	var side=int(stride)
	var step=sin(fposmod(stride,1.)*PI)
	var go=clampf(stride*.5,0.,1.)
	var stop=clampf((stride-2.)*.5,0.,1.)
	var forward=.163*(smoothstep(0.,1.,go)-smoothstep(0.,1.,stop))
	var weight=smoothstep(.01,.47,_meal)*(1.-smoothstep(1.11,1.77,_meal))
	var strike=smoothstep(.404,.67,_meal)*(1.-smoothstep(.779,1.143,_meal))
	var show=smoothstep(.72,1.195,_meal)*(1.-smoothstep(1.923,2.546,_meal))
	var swallow=smoothstep(1.945,2.13,_meal)*(1.-smoothstep(2.315,2.58,_meal))
	var hold=smoothstep(.691,.81,_meal)*(1.-smoothstep(2.069,2.258,_meal))
	var grab=smoothstep(.338,.642,_meal)*(1.-smoothstep(.772,.851,_meal))
	var casting=smoothstep(0.,.31,_meal)*(1.-smoothstep(2.44,2.84,_meal))
	var stance=walking*(1.-flap)*(1.-casting)
	var fold=smoothstep(.006,.25,lift)
	var spread=flap+.154*strike
	var flap_angle=sin(_wingbeat)
	var lift_body=.011*sin(t*3.089)+.021*flap_angle*flap
	var x=.037*sin(stride*PI)*stance
	var y=.736+lift_body-.096*weight-.084*strike-.102*(flap-fold)*flap+.018*step*stance
	var z=forward*walking*(1.-flap)+.09*weight+.101*strike-.11*fold
	var at=Vector3(x,y,z)
	rig.set_bone_pose_position(_chest,at)
	var pitch=lean+.279*strike+.105*weight-.057*show-.018*cos(t*3.09)
	_turn(_chest,pitch,0.,bank)
	var chest_basis=Basis.from_euler(Vector3(pitch,0.,bank))
	_turn(_fan,.124+.041*sin(t*5.)-.35*strike+.151*fold,.035*cos(t*2.31))
	for i in 2:
		var s=2.*i-1.
		var upturn=.387+.893*flap_angle
		var opening=1.-spread
		var stroke=upturn*spread
		_turn(_arms[i],-1.509*opening-.093*spread,1.614*opening*s,s*stroke)
		rig.set_bone_pose_scale(_arms[i],Vector3(.784,1.,.562).lerp(Vector3.ONE,spread))
		_turn(_tips[i],-.075*opening+.039*spread,s*(.077-.014*opening),s*(.085*opening+.348*sin(_wingbeat-.96)*spread))
		rig.set_bone_pose_scale(_tips[i],Vector3(.791,.971,.889).lerp(Vector3.ONE,spread))
		var hip=at+chest_basis*Vector3(.094*s,-.13,-.035)
		var kicking=step*stance if side%2==i else 0.
		# Alternate planted feet. A planted toe remains fixed in the sand.
		var reach=.16*(smoothstep(i,i+1.,stride)-smoothstep(i+2.,i+3.,stride))
		var base=Vector3(.103*s,.025+.104*kicking,.033*s+reach*(1.-flap))
		var tuck=smoothstep(.04,.42,lift)
		var stretch=Vector3(.109*s,.515+.03*s*sin(t*5.5),-.775)
		base=base.lerp(stretch,tuck)
		var toward=hip-base
		var mid=(base+hip)*.5
		var bend=maxf(.009,.097-toward.length_squared()*.25)
		var knee=mid+Vector3.RIGHT.cross(toward).normalized()*-sqrt(bend)
		_segment(_thighs[i],knee,hip,.322)
		_segment(_shins[i],base,knee,.312)
		rig.set_bone_pose_position(_feet[i],base)
		_turn(_feet[i],kicking*.14+tuck*(PI-.142),.193*s*(1.-tuck))
		if side!=_last_step and side%2!=i and not flying and not eating:
			_drop=0.
			_drop_point=Vector2(base.x,base.z)
	_last_step=side
	var confidence=(1.-fold)*(1.-weight)
	var attentive=.119*(1.-cos(t*1.42))*confidence*.5
	var nod=sin(t*2.37)*.039+sin(t*5.811)*.013
	var target=at+Vector3(.046*_look,.556+.015*sin(t*2.13)-attentive,.398+attentive+.048*step*stance)
	target.y-=.153*weight
	target.z+=.128*weight
	target=target.lerp(Vector3(0,.372,1.039+forward*walking),strike)
	target+=Vector3(0,.088,-.045)*show+Vector3(0,.108,-.084)*swallow
	target=target.lerp(at+chest_basis*Vector3(0,.232,.514),fold)
	_head_local=target
	var p0=at+chest_basis*Vector3(0,.045,.193)
	var p1=at+chest_basis*Vector3(.038*_look,.163,.729)
	var p2=target+Vector3(0,-.195,-.512)
	p1=p1.lerp(p0+Vector3(0,-.091,.113),strike)
	p2=p2.lerp(target+Vector3(0,.197,-.136),strike)
	p2=p2.lerp(at+chest_basis*Vector3(0,.262,-.091),fold)
	for i in RINGS:
		var u=i/float(RINGS-1)
		var p=p0.bezier_interpolate(p1,p2,target,u)
		var tangent=p0.bezier_derivative(p1,p2,target,u).normalized()
		rig.set_bone_pose_position(_spine[i],p)
		rig.set_bone_pose_rotation(_spine[i],Quaternion(Vector3.UP,tangent))
	var head_pitch=(_watch_height+nod)*confidence+.292*weight-.237*show-.85*swallow
	head_pitch=lerpf(lerpf(head_pitch,.762,strike),lean*.5+.078,fold)
	var glance=(_look+.132*sin(t*1.29)+.055*cos(3.87*t))*confidence
	_turn(_skull,head_pitch,glance,.082*cos(t*1.71)*confidence+.45*bank)
	rig.set_bone_pose_position(_skull,target)
	_turn(_beak,.10*hold+.203*grab+.242*swallow)
	_turn(_crest,-.17*flap+.056*sin(t*5.3)+.189*strike,.079*sin(t*3.8))
	var blink=clampf(15.*absf(fposmod(t+1.014,3.474)-.201),.071,1.)
	for eye in _eyes:rig.set_bone_pose_scale(eye,Vector3(1.,blink,1.))
	var fish_scale=maxf(.0001,hold)
	rig.set_bone_pose_scale(_fish,Vector3.ONE*fish_scale)
	rig.set_bone_pose_position(_fish,Vector3(0,-.052,.392-.273*swallow))
	_turn(_fish,.168*sin(t*9.),.149*cos(t*12.041),.302*sin(t*17.))
	if _meal>=.635 and _meal<.815:
		_drop=_meal-.635
		_drop_point=Vector2(0.,1.346+forward*walking)
	_draw_water(lift,fold)

# Reusing the same skeleton and mesh costs one transparent pass, no second
# skeleton, reflection probe, auxiliary camera or per-frame texture.
const MIRROR="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
varying float fade;
void vertex(){
	vec3 eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
	float h=max(VERTEX.y,0.);
	VERTEX.xz-=eye.xz/max(abs(eye.y),.6)*h*.53;
	VERTEX.xz+=vec2(sin(TIME*3.1+h*13.),cos(TIME*3.1+h*19.))*.032*h;
	fade=mix(.33,.096,smoothstep(.01,1.45,h));
	VERTEX.y=.009;
}
void fragment(){
	ALBEDO=mix(vec3(.015,.163,.186),COLOR.rgb,.51);
	ALPHA=fade;
}
"""
const SHADOW="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec2 splash;
uniform float age;
uniform float altitude;
uniform bool wet;
void fragment(){
	vec2 p=(UV-.5)*4.4;
	float shade=1.-smoothstep(.05,.54,length((p-vec2(0.,.029))*vec2(1.1,.76)));
	float d=length(p-splash);
	float rad=mix(.029,.569,smoothstep(0.,1.16,age));
	float ring=1.-smoothstep(.006,.021,abs(d-rad));
	ring+=.51*(1.-smoothstep(.0,.018,abs(d-rad*.689)));
	ring*=1.-smoothstep(.07,1.09,age);
	float still=(1.-smoothstep(.002,.014,abs(length(p)-.224-.016*sin(TIME*2.))))*.23;
	float water=wet ? clamp(ring+still,0.,1.) : 0.;
	ALBEDO=mix(vec3(.008,.076,.112),vec3(.72,1.,.97),smoothstep(.02,.3,water));
	ALPHA=max(shade*.33,water*.77)*(1.-altitude*.81);
}
"""

func _effect(code):
	var program=Shader.new()
	program.code=code
	var mat=ShaderMaterial.new()
	mat.shader=program
	return mat

func _water(source):
	_mirror=MeshInstance3D.new()
	rig.add_child(_mirror)
	_mirror.name="Reflection"
	_mirror.mesh=source.mesh
	_mirror.skin=source.skin
	_mirror.skeleton=NodePath("..")
	_mirror.material_override=_effect(MIRROR)
	_mirror.custom_aabb=source.custom_aabb
	_waves=MeshInstance3D.new()
	add_child(_waves)
	_waves.name="Footsteps"
	_waves.mesh=PlaneMesh.new()
	_waves.mesh.size=Vector2(4.4,4.4)
	_ripples=_effect(SHADOW)
	_ripples.render_priority=1
	_waves.material_override=_ripples
	for node in [_waves,_mirror]:
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED

func _draw_water(height,fold):
	_mirror.visible=in_water and height<.041 and fold<.1
	_waves.position=Vector3(rig.position.x,.014,rig.position.z)
	_waves.rotation.y=_heading
	_ripples.set_shader_parameter("altitude",height)
	_ripples.set_shader_parameter("wet",in_water)
	_ripples.set_shader_parameter("splash",_drop_point)
	_ripples.set_shader_parameter("age",_drop)
