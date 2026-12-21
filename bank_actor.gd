extends Node3D
# Uses the player's real navigation root and skinned outfit. Only the transient
# rod, bobber, line and landed fish belong to this node.
const Props=preload("res://bank_poles.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
var float_pos=Vector3.ZERO
var prize_pos=Vector3.ZERO
var rod_tip=Vector3.ZERO
var splash=0.
var splash_pos=Vector3.ZERO
var g
var rig
var snapshot=[]
var starting_body=Transform3D.IDENTITY
var tools=[]
var pole=Node3D.new()
var shaft
var coil
var buoy
var line
var fish
var flex
var scales
var gear=-1
var species=-1
var was="idle"
var heading=0.
var cast_from=Vector3.ZERO
var last_hook=Vector3.ZERO
var landing=Vector3.ZERO
var turn_to=0.
var drop_from=Vector3.ZERO
var recovery=0.
var reel_angle=0.
var pull=0.
var grip=0.
var spring=0.
var fading=0.
var tilt=.534
var sidearm=0.
var releasing=false
var active=false
var lite=false

func setup(panel):
	g=panel.game
	rig=g.pilot
	starting_body=g.body.transform
	heading=g.body.rotation.y
	lite=g.compact
	tools=[g.hoe.visible,g.can.visible]
	g.hoe.visible=false
	g.can.visible=false
	for i in rig.get_bone_count():
		snapshot.append([rig.get_bone_pose_position(i),rig.get_bone_pose_rotation(i),rig.get_bone_pose_scale(i)])
	add_child(pole)
	flex=Props.mat(Props.BEND)
	scales=Props.mat(Props.SWIM)
	var m=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.roughness=.48
	coil=Props.crank(pole,m,lite)
	coil.position=Vector3(.175,-.067,.074)
	buoy=Props.buoy(self,lite)
	line=Props.ribbon(self)
	line.custom_aabb=AABB(g.hero.global_position-Vector3.ONE*12.,Vector3.ONE*24.)
	_gear(panel)
	last_hook=g.hero.global_position+g.body.basis.z*2.7
	last_hook.y=-.28
	cast_from=last_hook
	float_pos=last_hook
	prize_pos=last_hook
	active=true

func restore():
	if not active:return
	active=false
	visible=false
	if not is_instance_valid(g) or not is_instance_valid(rig) or g.pilot!=rig:return
	g.body.transform=starting_body
	g.hoe.visible=tools[0]
	g.can.visible=tools[1]
	for i in mini(snapshot.size(),rig.get_bone_count()):
		rig.set_bone_pose_position(i,snapshot[i][0])
		rig.set_bone_pose_rotation(i,snapshot[i][1])
		rig.set_bone_pose_scale(i,snapshot[i][2])
	snapshot.clear()

func _exit_tree():
	restore()

func _gear(panel):
	var level=2 if panel._borrow() else panel.life.rod
	if level==gear:return
	gear=level
	if shaft:shaft.free()
	shaft=Props.stick(pole,gear,flex,lite)

func _fish(id):
	if species==id:return
	species=id
	if fish:fish.free()
	fish=Props.fish(self,id,scales,lite)
	fish.extra_cull_margin=.24

# Solve each wrist from the real rest lengths. The elbow follows a plane
# tilted slightly outward and down so the hands can stay on the moving reel.
func _arm(index,hand_target,pose):
	pose_hand(g,rig,index,hand_target,pose)

static func pose_hand(g,rig,index,hand_target,pose):
	var joints=g.arms[index]
	var side=2.*index-1.
	var shoulder=rig.get_bone_rest(joints[0]).origin
	var upper=rig.get_bone_rest(joints[1]).origin.length()
	var lower=rig.get_bone_rest(joints[2]).origin.length()
	var arm=hand_target-shoulder
	var reach=clampf(arm.length(),.12,lower+upper-.001)
	var axis=arm.normalized()
	var pole_hint=Vector3(.67*side,-1.,-.12)
	var elbow_axis=(pole_hint-axis*axis.dot(pole_hint)).normalized()
	var a=(upper*upper-lower*lower+reach*reach)/(2.*reach)
	var elbow=axis*a+elbow_axis*sqrt(maxf(0.,upper*upper-a*a))
	var upper_q=Quaternion(Vector3.DOWN,elbow.normalized())
	var lower_q=Quaternion(Vector3.DOWN,(axis*reach-elbow).normalized())
	rig.set_bone_pose_rotation(joints[0],upper_q)
	rig.set_bone_pose_rotation(joints[1],upper_q.inverse()*lower_q)
	rig.set_bone_pose_rotation(joints[2],lower_q.inverse()*Quaternion.from_euler(pose))

func _track(panel,dt,at):
	var phase=panel.phase
	var s=panel.sport
	var pos=g.hero.global_position
	var forward=at-pos
	var towards=heading
	if absf(forward.x)+absf(forward.z)>.07:towards=atan2(forward.x,forward.z)
	if phase=="landed":
		var face=g.cam.global_position-pos
		turn_to=atan2(face.x,face.z)
		if was!="landed":
			landing=at
			splash_pos=at
			_fish(panel.last_species)
		towards=lerp_angle(heading,turn_to,smoothstep(.19,.57,3.05-panel.trophy))
	elif phase=="idle" and was=="landed" and panel.trophy>0.:
		drop_from=prize_pos
		releasing=panel.life.release
		splash_pos=landing
	elif phase=="wait" and was!="wait":
		cast_from=float_pos
	elif phase=="idle" and was in ["wait","bite","fight"]:
		cast_from=float_pos
		recovery=.334
	if phase=="idle" and panel.trophy>0.:
		towards=lerp_angle(towards,turn_to,smoothstep(.63,1.33,panel.trophy))
	if dt>0.:
		heading=lerp_angle(heading,towards,1.-exp(-dt*(13. if phase=="landed" else 9.)))
	elif phase=="idle" and panel.trophy==0.:heading=towards
	g.body.rotation.y=heading
	if phase=="fight" or phase=="bite" or phase=="wait":last_hook=at
	var strain=(s.stress*.74+.22+(.165 if s.rush else 0.)) if phase=="fight" else (.31 if phase=="bite" else 0.)
	pull=lerpf(pull,strain,1.-exp(-dt*11.))
	grip=lerpf(grip,1. if phase=="fight" and s.reeling else 0.,1.-exp(-dt*18.))
	reel_angle+=dt*(grip*13.+(4. if s.rush else 0.))
	recovery=maxf(0.,recovery-dt)
	if phase!="idle":recovery=0.

func _animate(panel,dt):
	var t=panel.elapsed
	var s=panel.sport
	var phase=panel.phase
	var cast=s.bob if phase=="wait" else -1.
	var cast_back=smoothstep(0.,.184,cast)*(1.-smoothstep(.184,.372,cast))
	var pitch=smoothstep(.19,.38,cast)*(1.-smoothstep(.4,.694,cast))
	var tug=(.99 if phase=="bite" else .62 if phase=="fight" else 0.)
	var hook=sin(PI*clampf(s.bob/.285,0.,1.)) if phase=="fight" else 0.
	var landing_time=3.05-panel.trophy
	var caught=phase=="landed"
	var catch_lift=sin(PI*clampf(landing_time/.503,0.,1.)) if caught else 0.
	var cradle=smoothstep(.237,.519,landing_time) if caught else (smoothstep(1.09,1.41,panel.trophy) if phase=="idle" else 0.)
	var toss=sin(PI*clampf((1.41-panel.trophy)/.486,0.,1.)) if phase=="idle" and releasing else 0.
	var effort=sin(reel_angle)
	var breath=sin(t*2.71)
	var bend=-.21*cast_back+.24*pitch-.164*pull-.21*catch_lift+.041*grip*effort-.073*cradle+.169*toss
	var twist=.218*cast_back-.142*pitch-.091*pull+.029*effort*grip
	var crouch=.29*pitch+.413*pull+.12*cradle+.285*toss
	var yaw=.109*sin(.94*t)+.053*grip*effort
	rig.set_bone_pose_position(g.pelvis,Vector3(0,.512-.393*(1.-cos(crouch)),.002))
	g._pose(g.pelvis,0.)
	rig.set_bone_pose_position(g.chest,Vector3(0,.058+.005*breath,0))
	g._pose(g.chest,bend,twist,.016*breath-.06*grip)
	var look=-.179-.112*cast_back+.12*pitch+.077*tug-.272*cradle+.092*catch_lift
	g._pose(g.head,look-bend*.66,yaw-twist*.59,.023*breath-.083*cradle)
	var blink=clampf(absf(fmod(t+1.39,3.85)-.155)*11.,.05,1.)
	for eye in g.eyes:rig.set_bone_pose_scale(eye,Vector3(1.,blink,1.))
	for i in 2:
		var side=i*2-1.
		var leg=g.legs[i]
		g._pose(leg[0],-crouch,side*.123,side*.102)
		g._pose(leg[1],crouch*2.)
		g._pose(leg[2],-crouch,.045*side,-.102*side)
		if i<g.curls.size():g._pose(g.curls[i],-.279*pitch+.292*cast_back+.077*breath,0.,side*(.15+.06*grip))
	var chest=rig.global_transform*rig.get_bone_global_pose(g.chest)
	var r0=Vector3(-.112,.287+.02*breath+.094*hook+.079*cast_back-.057*pitch,.276-.032*pull)
	var fish_height=Props.HEIGHT[maxi(0,species)]*_size(panel)
	var seat=Vector3(.187,.327-.465*fish_height+.008*breath+.058*toss,.369)
	_arm(0,r0.lerp(Vector3(-seat.x,seat.y,seat.z),cradle),Vector3(-.45,.46,-.22))
	var attach=rig.global_transform*rig.get_bone_global_pose(g.arms[0][2])
	var contact=attach.origin+attach.basis*Vector3(.023,.003,.034)
	var idle=phase=="idle"
	# Keep the resting tip out from behind the hat and upper menu, with
	# some room to see where the line is about to go.
	var right=g.cam.global_basis.x
	var offset=clampf(angle_difference(heading,atan2(right.x,right.z)),-.26,.26) if idle else 0.
	sidearm=lerpf(sidearm,offset,1.-exp(-dt*11.))
	var rest=.14 if idle else 0.
	var target=.394+rest+.074*breath+.661*cast_back-.359*pitch-.102*tug+.396*pull+.578*hook+.67*catch_lift-.066*grip*effort
	tilt=lerpf(tilt,target,1.-exp(-dt*21.))
	var turn=heading+sidearm-.111-.605*cast_back+.073*pitch-.083*pull+.071*grip*effort
	pole.global_transform=Transform3D(Basis(Y,turn)*Basis(X,-tilt),contact)
	coil.rotation.x=reel_angle
	var knob=coil.to_global(Vector3(.072,-.054,0.))
	var left=chest.affine_inverse()*knob
	_arm(1,left.lerp(seat,cradle),Vector3(-.541,.066,.29))
	var bend_goal=.104+pull*.875+.319*hook+.237*pitch+.059*tug
	spring=lerpf(spring,bend_goal,1.-exp(-dt*15.))
	var sweep=clampf(spring,.087,1.4)
	flex.set_shader_parameter("sweep",sweep)
	var stow=smoothstep(.17,.405,landing_time) if caught else (smoothstep(.68,1.266,panel.trophy) if idle else 0.)
	pole.visible=stow<.997
	pole.scale=Vector3.ONE*maxf(.001,1.-stow)
	var radius=Props.LENGTH/sweep
	rod_tip=pole.to_global(Vector3(0,(cos(sweep)-1.)*radius,Props.BASE+sin(sweep)*radius))
	var grip1=rig.get_bone_global_pose(g.arms[0][2]).origin
	var grip2=rig.get_bone_global_pose(g.arms[1][2]).origin
	return rig.to_global((grip1+grip2)*.5)+g.body.global_basis*Vector3(0,.039+.766*fish_height,.028)

func _floater(panel,at,dt):
	var phase=panel.phase
	var s=panel.sport
	var t=panel.elapsed
	var cast=phase=="wait"
	var live=phase=="fight" or phase=="bite"
	var water=at+Y*(.05+.016*sin(t*4.)-.084*s.nibble)
	var hung=rod_tip-Y*(.78+.058*cos(t*2.))+g.body.basis.x*(.062*sin(t*2.3))
	if cast:
		var v=clampf((s.bob-.168)/.482,0.,1.)
		var wind=cast_from.lerp(hung,smoothstep(0.,.154,s.bob))
		float_pos=wind.lerp(water,v)
		if v>0.:float_pos.y+=.749*4.*v*(1.-v)
	elif live:
		float_pos=water-Y*(.134+.046*sin(16.*t)) if phase=="bite" else water+Y*(.024*cos(17.*t)-.043)
	elif phase=="landed":
		float_pos=prize_pos+Y*.235
	else:
		var a=recovery/.334
		float_pos=hung.lerp(cast_from,a)+Y*.668*sin(a*PI)
	buoy.visible=pole.visible and (not phase=="idle" or panel.trophy<.72)
	line.visible=buoy.visible
	if not buoy.visible:return
	buoy.global_position=float_pos
	buoy.rotation=Vector3(sin(4.*t)*.158+(s.stress*.37 if live else 0.),heading,.102*cos(6.*t)+.455*s.nibble)
	var sag=minf(.318,rod_tip.distance_to(float_pos)*.083)
	if live:sag*=1.-.886*s.stress
	var m=line.material_override
	m.set_shader_parameter("guide",rod_tip)
	m.set_shader_parameter("bob",buoy.to_global(Y*.312))
	m.set_shader_parameter("belly",Vector3(sin(t*2.)*.26,-1.,cos(t*1.36)*.177)*sag)

func _size(panel):
	return clampf(.763+.007*panel.caught_length,.81,1.17)

func _show_fish(panel,dt,cradle):
	splash=maxf(0.,splash-2.87*dt)
	if not fish:return
	var caught=panel.phase=="landed"
	var done=panel.phase=="idle" and panel.trophy>0.
	fish.visible=caught or done
	if not fish.visible:return
	var t=panel.elapsed
	var lift=clampf((3.05-panel.trophy)/.516,0.,1.) if caught else 1.
	var release=clampf((1.41-panel.trophy-.13)/.479,0.,1.) if done else 0.
	var scale=_size(panel)
	var facing=heading
	var spin=0.
	if caught:
		prize_pos=last_hook.lerp(cradle,lift)+Y*(.946*4.*lift*(1.-lift))
		spin=1.12*(1.-lift)
	elif releasing:
		prize_pos=drop_from.lerp(splash_pos-Y*.11,release)+Y*(.818*4.*release*(1.-release))
		spin=-.73*release
		facing=lerp_angle(turn_to,heading+PI*.5,release)
		scale*=1.-smoothstep(.842,1.,release)
		if release>=1. and fading<1.:splash=1.
	else:
		var basket=g.hero.global_position+g.body.global_basis*Vector3(-.239,.692,-.249)
		prize_pos=drop_from.lerp(basket,release)+Y*.278*sin(PI*release)
		scale*=1.-smoothstep(.056,.819,release)
	fading=release
	fish.visible=scale>.003
	if not fish.visible:return
	fish.global_position=prize_pos
	fish.basis=Basis(Y,facing+.086*sin(t*3.6))*Basis(Z,spin+.062+.043*cos(t*5.28))*Basis(X,-.236)
	fish.scale=Vector3.ONE*scale
	scales.set_shader_parameter("phase",t*(9.+(1.-lift+release)*7.))
	scales.set_shader_parameter("tail",.147+.129*release)
	scales.set_shader_parameter("wings",.091 if species==5 else 0.)

func pose(panel,dt,at:Vector3):
	if not active:return
	_gear(panel)
	_track(panel,dt,at)
	var hold=_animate(panel,dt)
	_show_fish(panel,dt,hold)
	_floater(panel,at,dt)
	was=panel.phase
