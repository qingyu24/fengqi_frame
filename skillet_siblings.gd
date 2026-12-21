extends Node3D

# Keep the village rigs independent of the actors in the street. All points
# exchanged with the frying pan are in this node's local (table) coordinates.
const Resident=preload("res://residents_actor.gd")
const Shape=preload("res://hearth_prop.gd")
const TABLE=.77
const FORWARD=Vector3.BACK
const UP=Vector3.UP

class Diner:
	var actor:Resident
	var plate=Vector3.ZERO
	var look=Vector2.ZERO
	var gaze=Vector2.ZERO
	var delight=.15
	var talk=0.
	var ready=0.
	var stir=1.
	var crumb:MeshInstance3D

var diners:Array[Diner]=[]
var age=0.
var speaking=-1
var voice_time=0.
var stools:MeshInstance3D

func build(lite:bool):
	for d in diners:d.actor.free()
	diners.clear()
	if is_instance_valid(stools):stools.free()
	age=0.
	speaking=-1
	voice_time=0.
	var wood=Shape.new(lite)
	var finish=StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo=true
	finish.vertex_color_is_srgb=true
	finish.roughness=.86
	finish.metallic_specular=.14
	for j in 2:
		var d=Diner.new()
		var a=Resident.new()
		d.actor=a
		diners.append(d)
		a.name="Heman" if j==0 else "Maiya"
		add_child(a)
		a.build(3 if j==0 else 9,lite,true)
		var seat=Vector3(-.75 if j==0 else .75,.405 if j==0 else .524,-1.08)
		a.position=seat-UP*(.51-.12)*a.scale.x
		a.rotation.y=.092 if j==0 else -.092
		a.rig.set_bone_pose_position(a.hips,UP*.51)
		a._rotate(a.hips,0.)
		_stool(wood,seat,j,lite)
		# One toasted fleck stays by the corner of the mouth until the
		# second bite. Its movement is relative to the cheek, not the seat.
		var speck=Shape.new(lite)
		speck.pod(Vector3.ZERO,Vector3(.017,.012,.009),"c47125",Vector3(0,0,.42),7)
		speck.pod(Vector3(.006,.003,.003),Vector3(.011,.009,.007),"ffe1a1",Vector3.ZERO,6)
		speck.pod(Vector3(-.021,.006,-.002),Vector3.ONE*.006,"ffbd5a",Vector3.ZERO,6)
		d.crumb=speck.bake(a,finish,false)
	stools=wood.bake(self,finish)
	stools.name="KitchenStools"
	play(0.,"idle",-1,Vector3(0,.9,0),0.)

func _stool(g,p:Vector3,j:int,lite:bool):
	var honey="d6843a"
	var oak="954423"
	var glaze="26746c" if j==0 else "bd4935"
	var w=.39 if j==0 else .338
	var r=w-.112
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			var foot=p+Vector3(x*r,-p.y,z*.236)
			var top=p+Vector3(x*(r-.03),-.089,z*.179)
			g.tube(foot,top,.041,oak,1.34)
			g.tube(foot,foot.lerp(top,.18),.046,honey,1.02)
		var end=p+Vector3(x*(r-.016),-.195,0)
		g.tube(end-FORWARD*.206,end+FORWARD*.206,.024,honey)
	g.tube(p+Vector3(-r,.149-p.y,.209),p+Vector3(r,.149-p.y,.209),.026,oak)
	g.slab(p-UP*.134,2.*w,.61,.092,.09,honey)
	g.slab(p-UP*.047,2.*w-.04,.566,.051,.09,glaze)
	if lite:return
	for x in [-1.,1.]:
		for i in 6:
			g.block(p+Vector3(x*(w-.02),-.019,.032*i-.08),Vector3(.006,.007,.018),"ffdc8e")
		for z in [-1.,1.]:
			g.pod(p+Vector3(x*(r-.03),-.085,.303*z),Vector3(.017,.017,.007),oak)

# Centre of a level, 0.145-radius cake after play(), including the bite arc.
func palm(i:int)->Vector3:
	if diners.is_empty():return Vector3.ZERO
	return diners[1 if i==9 or i==1 else 0].plate

func play(dt:float,mode:String,speaker:int,target:Vector3,t:float)->void:
	if diners.is_empty():return
	if speaking!=speaker:
		speaking=speaker
		voice_time=0.
	age+=dt
	voice_time+=dt
	for j in 2:_act(j,dt,mode,target,t)

func _pulse(u:float,a:float,b:float,c:float,d:float)->float:
	return smoothstep(a,b,u)*(1.-smoothstep(c,d,u))

func _act(j:int,dt:float,mode:String,target:Vector3,t:float):
	var d=diners[j]
	var a=d.actor
	var other=diners[1-j].actor
	var inward=1.-j*2.
	var n=age*(1. if j==0 else 1.063)+j*1.31
	var breath=sin(n*2.09)+.18*sin(n*4.18-.5)
	var beat=sin(n*4.32)
	var ease=1.-exp(-dt*9.)
	var serving=mode=="share"
	var eating=mode=="eat"
	var finished=mode=="done"
	var toss=mode=="flip"
	var listener=float(speaking==other.index)
	# Maiya goes first. Two different arcs leave time for chewing and
	# a small exchanged glance while their hands are back over the table.
	var u=t-(.3 if j==0 else 0.) if eating else -1.
	var first=_pulse(u,.13,.97,1.07,1.72)
	var second=_pulse(u,2.32,2.92,3.02,3.62)
	var lift=first+second
	var close=_pulse(u,.92,1.04,1.34,1.64)+_pulse(u,2.88,3.03,3.54,3.82)
	var bite=_pulse(u,.65,.93,1.,1.14)+_pulse(u,2.61,2.88,2.95,3.09)
	var chew=_pulse(u,1.08,1.24,1.96,2.22)+_pulse(u,3.,3.15,3.8,4.11)
	var jaw=.5-.5*cos(u*16.3+.6*j)
	var ease_down=smoothstep(3.29,3.92,u)
	var catch=smoothstep(.03+.09*j,.52+.09*j,t) if serving else 0.
	var hold=catch if serving else (1.-ease_down if eating else 0.)
	d.ready=hold if serving or eating else lerpf(d.ready,0.,ease)
	d.stir=lerpf(d.stir,float(mode=="idle"),ease)
	var speaking_now=float(speaking==a.index)*(1.-smoothstep(2.1,2.77,voice_time))
	d.talk=lerpf(d.talk,speaking_now*(1.-maxf(chew,lift)),1.-exp(-dt*17.))
	var reaction=_pulse(t,.02,.24,.37,.74) if toss else 0.
	var laugh=_pulse(fposmod(t,4.62),.31+j*.31,.57+j*.31,.76+j*.31,1.25+j*.31) if finished else 0.
	var pleasure=1. if finished else (.3+.65*smoothstep(1.,1.54,u) if eating else .23+.45*reaction+.25*hold)
	d.delight=lerpf(d.delight,pleasure,ease)
	var glance=.48*listener+.22*d.talk
	if serving:glance=0.
	elif eating:glance=.41*_pulse(u,1.61,1.93,2.16,2.51)+smoothstep(3.53,4.2,u)
	elif finished:glance=1.
	elif toss:glance*=.1
	elif mode=="idle":glance+=.42*_pulse(fposmod(n,5.8),1.8,2.22,2.89,3.52)
	var eye=a.position+UP*(1.425*a.scale.x)
	var aim=target-eye
	var pan=Vector2(clampf(atan2(aim.x,maxf(.2,aim.z))*.61,-.59,.59),
		clampf(-atan2(aim.y,Vector2(aim.x,aim.z).length())*.64,-.28,.35))
	if serving or eating:pan=Vector2(inward*.096,.24)
	elif toss:pan.y-=reaction*(.27 if j==1 else .17)
	var partner=Vector2(inward*.73,(a.scale.x-other.scale.x)*.54)
	var desire=pan.lerp(partner,glance).lerp(Vector2(inward*.05,.196),lift)
	d.gaze=d.gaze.lerp(desire,1.-exp(-dt*20.))
	d.look=d.look.lerp(desire,1.-exp(-dt*(7.7+1.2*j)))
	var tip=.053+.013*breath+.056*lift+.031*hold-.046*reaction-.02*laugh
	var nod=.017*beat+.074*listener*_pulse(voice_time,.22,.42,.49,.75)
	nod+=.026*chew*(2.*jaw-1.)+.035*beat*d.talk+.044*laugh*sin(13.*n)
	var yaw=d.look.x-a.rotation.y
	var tilt=inward*(.022+.057*d.delight+.03*breath)*(1.-lift)
	a._rotate(a.chest,tip,.235*yaw,.013*breath-inward*.023*reaction)
	a._rotate(a.head,d.look.y-tip+nod,.765*yaw+.018*sin(1.5*n),tilt)
	for k in 2:
		var side=2.*k-1.
		var kick=sin(n*4.68+k*PI)*(.132+.147*reaction-.073*hold) if j else .015*breath
		a._rotate(a.legs[k][0],-1.32,.119*side)
		a._rotate(a.legs[k][1],1.31+kick)
		a._rotate(a.legs[k][2],.069-.65*kick,.068*side)
	var blink=clampf(absf(fposmod(n,3.73)-.61)*12.5,.045,1.)
	var opening=blink*(1.-.946*close)*(1.-.93*laugh)
	var syllable=.51+.29*sin(19.21*n)+.18*sin(30.43*n+.2)
	var lips=.038+.175*d.delight+.74*d.talk*syllable+.81*bite+.3*reaction+.26*laugh
	lips=lerpf(lips,.024+.204*jaw,chew)
	a.joy=d.delight
	a.emphasis=.45+.5*maxf(reaction,d.talk)
	a.accepting=hold
	a.pondering=d.stir*.36
	var eyes_x=.025*d.gaze.x+.023*(d.gaze.x-d.look.x)
	var eyes_y=-.038*d.gaze.y-.029*(d.gaze.y-d.look.y)-.007*hold
	a._expression(opening,eyes_x,eyes_y,lips)
	var chest=a.rig.get_bone_global_pose(a.chest)
	var head=chest*a.rig.get_bone_pose(a.head)
	var crumb_time=_pulse(u,1.09,1.21,2.88,3.04)
	d.crumb.visible=crumb_time>.012
	if d.crumb.visible:
		var at=Vector3(inward*.125,-.205-.006*jaw,.452)
		d.crumb.transform=head*Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*crumb_time),at)
	_hands(d,chest,head,inward,lift,second,n,breath,reaction)

func _hands(d:Diner,chest:Transform3D,head:Transform3D,inward:float,lift:float,second:float,n:float,breath:float,reaction:float):
	var a=d.actor
	var size_k=a.scale.x
	var spine=a.transform*chest
	var undo=spine.affine_inverse()
	# The cake's near edge meets the lip. Both palms follow the same
	# arc, so neither is left behind when the head nods during a bite.
	var mouth=a.transform*(head*Vector3(0.,-.211,.479))
	var horizontal=a.basis*head.basis.z
	horizontal.y=0.
	horizontal=horizontal.normalized()
	var rest=Vector3(a.position.x+.056*inward,TABLE+.202+.025*d.ready+.006*breath,-1.08+.502*size_k)
	var lip=mouth+horizontal*(.126-.036*second)
	var arc=lift*(1.-lift)*4.
	d.plate=rest.lerp(lip,lift)+Vector3(-.021*inward,.016,.037)*arc
	var axis=FORWARD.rotated(UP,inward*.095).lerp(horizontal,lift).normalized()
	var along=UP.cross(axis)
	for k in 2:
		var side=2.*k-1.
		var active=float(side==inward)
		var sway=d.stir*active
		var beat=n*4.21
		var gesture=(d.talk*(1.-active)+reaction*active)*(.5+.5*sin(6.11*n))
		var palm_rest=Vector3(side*(.306+.027*float(a.broad))+.052*sway*sin(beat),0.,.361+.039*sway*cos(beat))
		var rest_world=spine*palm_rest
		rest_world.y=TABLE+.121*size_k+.003*breath+.08*gesture+.025*sway*(1.+sin(beat-.3))
		var grip=d.plate+along*side*(.123+.036*size_k)-UP*.101*size_k-axis*.094*size_k
		var wrist=undo*rest_world.lerp(grip,d.ready)
		_arm(a,k,wrist,d.ready,gesture)

# Solve in rib-cage space with the elbow pointing down and out. The
# shoulder rolls forward when reaching, without scaling either arm bone.
func _arm(a:Resident,k:int,wrist:Vector3,hold:float,gesture:float):
	var chain=a.arms[k]
	var root=a.rig.get_bone_rest(chain[0]).origin
	var reach=wrist-root
	var side=2.*k-1.
	var roll=smoothstep(.344,.576,reach.length())
	var base=root+Vector3(-.054*side,.017,.151)*roll
	a.rig.set_bone_pose_position(chain[0],base)
	var delta=wrist-base
	var length=clampf(delta.length(),.07,.3936)
	var direct=delta.normalized()
	var pole=Vector3(side*.68,-1.,-.31)
	var outward=(pole-direct*pole.dot(direct)).normalized()
	var along=(.206*.206-.188*.188+length*length)/(2.*length)
	var elbow=direct*along+outward*sqrt(maxf(.0,.206*.206-along*along))
	var upper=Quaternion(Vector3.DOWN,elbow.normalized())
	var lower=Quaternion(Vector3.DOWN,(direct*length-elbow).normalized())
	var palm_up=Quaternion.from_euler(Vector3(-.24-.11*hold,-side*(.14+.28*hold),side*(.12+.15*gesture)))
	a.rig.set_bone_pose_rotation(chain[0],upper)
	a.rig.set_bone_pose_rotation(chain[1],upper.inverse()*lower)
	a.rig.set_bone_pose_rotation(chain[2],lower.inverse()*palm_up)
