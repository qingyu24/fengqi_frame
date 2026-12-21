extends Node3D
# One skinned surface per neighbour. Shoes, the two sleeves, eyes and
# handheld props move independently, including on the compatibility renderer.
const RIG=preload("res://resident_features.gd")
const GOLD="ffba3c"
const CREAM="fff1d0"
const DARK="4e2c24"
const SHOE="803d24"
const RED="dc492a"
const TEAL="24776e"
const LOOKS=[
	["22695e","ffb333","472a1b"],["354663","bd7336","bab0a0"],
	["85335b","f4a53b","beb19d"],["ae4934","ffefc4","512d21"],
	["e95227","214765","3a2218"],["f4d39a","629483","41241f"],
	["577538","f3b347","612817"],["8dbed7","294667","30231f"],
	["9e3b32","ffdb96","443336"],["54924a","fcb32d","44221b"],
	["244a6b","f6ca78","352116"],["fcb727","724931","2e201b"]]
const PierBread=preload("res://pier_bread.gd")
var sample_loaf=-1
var tray=-1
var rolls=-1

func set_tray(count):
	if tray<0 or rolls==count:return
	rolls=count
	rig.set_bone_pose_scale(sample_loaf,Vector3.ONE*(.001 if count==0 else 1.))
	rig.set_bone_pose_scale(tray,Vector3.ONE*(.001 if count<0 else 1.))
	for j in 3:
		var bone=tray+1+j
		rig.set_bone_pose_scale(bone,Vector3.ONE*(1. if j<count else .001))
		rig.set_bone_pose_position(bone,rig.get_bone_rest(bone).origin if j<count else Vector3.ZERO)

var rig:Skeleton3D
var hips:int
var chest:int
var head:int
var hand:int
var legs=[]
var arms=[]
var eyes=[]
var lids=[]
var pupils=[]
var brows=[]
var jaw:int
var corners:int
var index=0
var broad=false
var coat
var trim
var hair
var skin
var stride=0.
var gait=0.
var hello=0.
var task=0.
var idle=0.
var wave_time=2.
var waved=false
var chatting=false
var talking_for=0.
var utterance=0.
var emphasis=0.
var joy=0.
var pondering=0.
var accepting=0.
var gaze_yaw=0.
var gaze_pitch=0.


func build(i,lite,at_table=false,outdoors=false):
	index=i
	broad=i in [1,3]
	coat=LOOKS[i][0]
	trim=LOOKS[i][1]
	hair=LOOKS[i][2]
	skin="dc945e" if i in [1,4,10] else ("f7b285" if i in [2,6,8] else "ffbe8d")
	scale=Vector3.ONE*(.791 if i==9 else 1.045 if broad else .919 if i==2 else .97)
	rig=Skeleton3D.new()
	rig.name="TownRig"
	add_child(rig)
	var g=RIG.new(rig,lite)
	hips=g.joint("Hips",-1,Vector3(0,.51,0))
	g.oval(0,.012,-.01,.49,.237,.365,"454b50")
	for k in 2:_leg(g,k)
	chest=g.joint("Spine",hips,Vector3(0,.06,0))
	_suit(g)
	for k in 2:_arm(g,k)
	head=g.joint("Head",chest,Vector3(0,.855,0))
	_face(g)
	g.idx=head
	_hat(g)
	if not at_table:
		g.idx=hand
		if i==3 and outdoors:sample_loaf=g.joint("BakerSample",hand,Vector3.ZERO)
		_gear(g)
	if i==3 and outdoors and not at_table:
		tray=PierBread.fit(g,chest)
		rolls=0
		set_tray(-1)
	var model=g.finish()
	model.name="Neighbour"
	if lite:model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pose(.016,0.,0.,Vector3(0,0,4),false)

func _leg(g,k):
	var side=k*2-1
	var x=side*(.144 if broad else .132)
	var denim="3a4b67" if index in [0,1,4,6,10] else "684134" if index in [2,3,9] else "495247"
	var thigh=g.joint("Thigh"+str(k),hips,Vector3(x,0,0))
	g.oval(0,-.105,0,.251,.36,.284,denim,0,0,0,10,.25)
	var knee=g.joint("Knee"+str(k),thigh,Vector3(0,-.2,.015))
	g.turn(Vector3.ZERO,[[-.173,0],[-.149,.085],[-.051,.114],[.015,.112],[.08,0]],denim,Vector3.ONE,Vector3.ZERO,10,.4)
	g.turn(Vector3.ZERO,[[-.207,0],[-.185,.103],[-.092,.121],[-.084,.112],[-.079,0]],SHOE,Vector3.ONE,Vector3.ZERO,10)
	g.turn(Vector3.ZERO,[[-.121,.119],[-.116,.126],[-.086,.124],[-.081,.12]],"db9140",Vector3.ONE,Vector3.ZERO,10)
	var foot=g.joint("Boot"+str(k),knee,Vector3(0,-.203,-.013))
	g.turn(Vector3(0,0,.049),[[-.104,0],[-.104,.117],[-.068,.12],[-.055,0]],DARK,Vector3(1,1,1.56),Vector3.ZERO,12)
	g.oval(0,-.014,.062,.245,.161,.377,SHOE,0,.146,0,12)
	g.oval(0,.015,.111,.194,.071,.166,"aa592e")
	legs.append([thigh,knee,foot])

func _suit(g):
	var w=1.16 if broad else 1.
	var sizes=Vector3(w,1.,.859)
	g.turn(Vector3.ZERO,[[-.142,0],[-.133,.32],[-.105,.334],[.016,.326],[.168,.28],[.319,.296],[.38,.252],[.435,.15],[.442,0]],coat,sizes,Vector3.ZERO,17,.1)
	g.turn(Vector3.ZERO,[[-.101,.335],[-.07,.336],[-.064,.326]],trim,sizes,Vector3.ZERO,17)
	g.oval(0,.446,0,.227,.211,.251,skin)
	g.oval(0,.415,0,.514,.119,.438,trim,0,0,0,15)
	if index in [1,3,5,7,9]:
		g.apron(w,trim,coat)
	else:
		var satchel=index in [0,4,6,11]
		for j in 3:
			if j==1 and satchel:continue
			g.oval(0,.009+j*.126,.283-j*.014,.066,.063,.033,GOLD)
		if satchel:g.satchel()
		if index in [2,8,10]:
			for side in [-1,1]:g.oval(.135*side,.332,.183,.157,.217,.077,trim,-side*.467,.21)
			g.oval(0,.315,.248,.109,.128,.068,RED)

func _arm(g,k):
	var side=k*2-1
	var arm=g.joint("Shoulder"+str(k),chest,Vector3(side*(.322 if broad else .281),.328,0))
	g.oval(0,-.081,0,.236,.356,.243,coat,0,0,0,10,.16)
	var elbow=g.joint("Elbow"+str(k),arm,Vector3(0,-.206,0))
	g.oval(0,-.045,0,.181,.278,.182,coat,0,0,0,10,.23)
	g.turn(Vector3.ZERO,[[-.146,0],[-.127,.094],[-.072,.099],[-.062,.087]],trim,Vector3.ONE,Vector3.ZERO,10)
	var wrist=g.joint("Wrist"+str(k),elbow,Vector3(0,-.188,0))
	g.oval(0,-.006,.024,.171,.222,.194,skin,0,0,0,10)
	g.oval(-side*.066,.042,.084,.091,.112,.081,skin)
	if k==1:hand=wrist
	arms.append([arm,elbow,wrist])

func _face(g):
	var i=index
	var parts=g.face(head,i,skin,hair)
	eyes=parts[0]
	pupils=parts[1]
	brows=parts[2]
	jaw=parts[3]
	corners=parts[4]
	lids=parts[5]
	g.style(i,hair,trim)
	if i in [2,7,11]:preload("res://wardrobe_parts.gd").glasses(g,1 if i==2 else (3 if i==11 else 2))

func _hat(g):
	var i=index
	if i in [0,3,4,5,6]:
		var shade={0:"286658",3:"fff2cf",4:"c73723",5:"e0542a",6:"c7883e"}[i]
		g.turn(Vector3(0,.392,-.071),[[-.053,0],[-.044,.558],[.028,.573],[.132,.529],[.218,.443],[.303,.244],[.33,0]],shade,Vector3.ONE,Vector3(-.099,0,.088),20)
		if i==3:
			for j in 7:g.oval(.303*sin(j*.898),.628,.278*cos(j*.898),.492,.45,.481,shade,0,0,0,11)
		elif i==6:
			g.oval(0,.389,.019,1.647,.1,1.628,"dea046",.081,-.08,0,22)
			g.turn(Vector3(0,.463,-.069),[[-.062,.581],[.053,.559],[.068,.542]],"43854a",Vector3.ONE,Vector3(-.099,0,.088),20)
			for k in 3:g.oval(.369+k*.08,.552+.042*k,.341-k*.071,.105,.203,.059,"86b143",-.71)
		elif i==0:
			g.oval(0,.355,.444,.921,.094,.523,"243d3b",.083,-.046,0,15)
			g.oval(.024,.507,.488,.161,.137,.05,"b0662f")
			g.oval(.024,.511,.502,.142,.12,.033,GOLD)
			for s in [-1,1]:g.oval(.024+s*.021,.515,.518,.047,.076,.019,CREAM,-s*.614,.0,.0,7)
		elif i==4:
			g.oval(0,.752,-.037,.227,.225,.226,shade)
			g.turn(Vector3(0,.392,-.071),[[-.064,.548],[-.057,.579],[.041,.582],[.057,.561]],"dd4628",Vector3.ONE,Vector3(-.099,0,.088),20)
			g.oval(.259,.428,.444,.145,.101,.051,CREAM,.087,.0,.473)
			g.oval(.274,.435,.469,.052,.048,.026,TEAL,.087,.0,.473,8)
		elif i==5:
			g.oval(0,.491,.494,.21,.066,.044,CREAM)
			g.oval(0,.491,.494,.066,.21,.044,CREAM)
	elif i in [2,8,9]:
		for j in 5:
			var t=j*TAU/5.
			g.oval(.384+.078*sin(t),.295+.079*cos(t),.337,.111,.122,.101,RED if i!=8 else CREAM)
		g.oval(.384,.295,.397,.112,.104,.066,GOLD)

# Each trade has its own silhouette, from a brass bell to a tide gauge.
func _gear(g):
	var i=index
	var o=Vector3(0,0,.11)
	if i in [0,5,8]:
		var tint=CREAM if i==0 else RED if i==5 else TEAL
		g.turn(o,[[-.006,0],[.009,.212],[.236,.212],[.242,0]],tint,Vector3(1.,1.,.215),Vector3.ZERO,8)
		if i==0:
			for s in [-1,1]:g.oval(.092*s,.166,.161,.214,.019,.024,"bd9261",s*.51)
			g.oval(0,.113,.169,.088,.096,.026,RED)
		if i==5:
			g.oval(0,.125,.161,.208,.059,.043,CREAM)
			g.oval(0,.125,.161,.059,.19,.043,CREAM)
		if i==8:
			g.oval(-.131,.114,.156,.024,.241,.036,GOLD)
			g.oval(.025,.169,.166,.148,.049,.023,CREAM)
	elif i==1:
		g.oval(0,.098,.104,.072,.626,.084,"b77735")
		g.turn(Vector3(0,.331,.104),[[-.182,0],[-.177,.103],[.177,.103],[.182,0]],"5c3931",Vector3.ONE,Vector3(0,0,PI*.5),10)
		for s in [-1,1]:g.oval(.139*s,.331,.104,.049,.209,.213,"cc863e")
	elif i==2:
		g.oval(0,.106,.117,.307,.289,.313,"fa7f11",0,0,0,12)
		g.oval(.046,.257,.128,.194,.081,.082,"628736",.51)
	elif i==3:
		g.oval(0,.167,.109,.253,.721,.219,"de8329",-.268,0,0,12)
		for k in 4:g.oval((k-1.5)*.032,.054+.099*k,.212,.168,.035,.019,"ffd685",.531)
	elif i==4:
		g.oval(0,-.058,.13,.108,.333,.099,"694531")
		g.oval(0,.014,.13,.358,.066,.341,DARK)
		g.oval(0,-.221,.13,.343,.062,.323,DARK)
		g.oval(0,-.099,.13,.293,.241,.274,"ffe46e")
		for s in [-1,1]:g.oval(.135*s,-.104,.131,.03,.236,.041,RED)
	elif i==6:
		for s in [-1,1]:
			g.turn(o+Vector3(s*.102,.083,0),[[-.18,0],[-.177,.083],[.114,.113],[.134,0]],"214743",Vector3.ONE,Vector3(PI*.5,0,0),11)
			g.oval(.102*s,.083,.249,.184,.177,.049,"78c8cd")
	elif i==7:
		g.turn(o,[[-.057,0],[-.047,.091],[.034,.15],[.176,.164],[.184,.144],[.067,.11],[.036,0]],"76c1bb")
		g.oval(0,.113,.25,.154,.044,.064,CREAM)
	elif i==9:
		g.oval(0,.103,.139,.061,.519,.062,"bc7039")
		g.oval(0,.378,.094,.473,.213,.195,RED)
		for s in [-1,1]:g.oval(.276,.382+.053*s,.083,.211,.089,.123,GOLD,.537*s)
		g.oval(-.103,.411,.189,.059,.057,.035,DARK)
	elif i==10:
		g.oval(0,.034,.12,.051,.247,.059,DARK)
		g.turn(o,[[-.244,0],[-.235,.157],[-.201,.167],[-.152,.112],[-.076,.107],[.005,0]],GOLD)
		g.oval(0,-.251,.107,.093,.092,.099,DARK)
	else:
		g.turn(o,[[-.449,0],[-.444,.054],[.633,.054],[.637,0]],CREAM,Vector3(1,1,.685),Vector3.ZERO,8)
		for j in 10:g.oval(0,-.399+.103*j,.149,.123 if j%2==0 else .063,.031,.032,RED if j%2==0 else TEAL,0,0,0,6)

func _rotate(id,x,y=0.,z=0.):
	rig.set_bone_pose_rotation(id,Quaternion.from_euler(Vector3(x,y,z)))

func pose(dt,speed,heading,offset,writing):
	# Gait is driven by metres travelled. Supporting foot and lifting knee
	# are out of phase so turns and stops don't restart the same step.
	if chatting:end_talk()
	idle+=dt
	var t=idle+index*1.751
	var wave=sin(2.04*t)
	var beat=sin(3.61*t)
	gait=move_toward(gait,clampf(speed/1.43,0.,1.),dt*7.)
	stride+=speed*dt*6.9/(scale.x*maxf(.68,gait))
	# A nearly linear sweep keeps the weight-bearing boot from sliding.
	var step=asin(.973*sin(stride))*.748*gait
	var greet=(1.-smoothstep(1.4,2.9,offset.length()))*(1.-gait)
	hello=move_toward(hello,greet,dt*4.)
	wave_time+=dt
	if offset.length_squared()>12.96:waved=false
	if not waved and greet>.48:
		wave_time=0.
		waved=true
	var greeting=smoothstep(0.,.23,wave_time)*(1.-smoothstep(.79,1.25,wave_time))*hello
	var look=atan2(offset.x,offset.z)
	var face_angle=lerp_angle(heading,look,hello)
	rotation.y=lerp_angle(rotation.y,face_angle,1.-exp(-dt*6.9))
	var effort=(.5+.5*wave)*(1.-gait)*(1.-hello)
	task=lerpf(task,effort,1.-exp(-dt*5.))
	var lean=task*(.28 if index in [1,2,5,7,11] else .07)
	var bend=lean*1.26+.06*gait*(1.-absf(step))
	var blink=clampf(absf(fmod(t+.6,3.73)-.277)*13.,.055,1.)
	_expression(blink,0.,0.,.072+.058*greeting)
	var support=0.
	_rotate(hips,0.,.115*step)
	_rotate(chest,.116*gait+lean,-.054*step+.059*beat*task,.017*wave)
	_rotate(head,-.226+.013*gait+.073*hello+.044*beat-.121*lean+(.145*task if writing else 0.),.147*sin(t*1.43)-.125*step,.041*wave)
	for k in 2:
		var s=k*2-1
		var swing=step*s
		var lift=maxf(0.,-s*cos(stride))*gait
		var thigh=.545*swing-.562*lift-bend
		var shin=1.085*lift+2.*bend
		var shoe=-.064*lift
		_rotate(legs[k][0],thigh,.061*s)
		_rotate(legs[k][1],shin)
		_rotate(legs[k][2],-thigh-shin+shoe)
		# Project the knee, shin and lowest point of the oval sole onto Y.
		var ankle=.2*cos(thigh)+.015*sin(thigh)+.203*cos(thigh+shin)-.013*sin(thigh+shin)
		var heel=.104*cos(shoe)+.049*sin(shoe)+.18252*absf(sin(shoe))
		support=maxf(support,ankle+heel)
		if k==0:
			var bag=.33 if index in [0,4,6,11] else .0
			var side=lerpf(-.34-bag,-1.874-.131*sin(10.45*t),greeting)
			_rotate(arms[k][0],-.173-.492*swing-.202*task,-.102,side)
			_rotate(arms[k][1],-.196-.113*wave-.286*greeting-.21*bag,0.,greeting*(-.54-.362*sin(10.45*t-.6)))
			_rotate(arms[k][2],-.201*greeting,0.,greeting*(-.12+.27*cos(10.45*t)))
		else:
			var lift_arm=task*(1.39 if index==6 else .69 if index in [0,1,4,8,9] else .421)
			var shoulder=-.216-.238*swing-lift_arm
			var elbow=-.443-.155*task
			var side=.283+.056*wave
			if index==6:side-=task*.942
			if index==11:side=.463
			_rotate(arms[k][0],shoulder,0,side)
			_rotate(arms[k][1],elbow)
			var tilt=-.87*task if index==1 else .292*task if index in [0,8] else -.224*task if index in [7,11] else .14*beat
			_rotate(hand,-shoulder-elbow+tilt,0,-side)

	if rolls>=0:
		# Present the sample loaf, then wait. Leave the other hand free to wave.
		var lift=smoothstep(.05,.75,sin(t*1.49))*(1.-gait) if rolls>0 else 0.
		_rotate(arms[1][0],-.36-.66*lift,0,.48)
		_rotate(arms[1][1],-.51-.32*lift)
		_rotate(hand,.87+.98*lift,0,-.48)
		if greeting<.01:_rotate(arms[0][0],-.66,-.08,-.37)
	rig.set_bone_pose_position(hips,Vector3(.017*step,.003+support,0))

# The feet stay under the hips. Body yaw is the caller's blocking, while
# the head and eyes share only the remaining angle to the other speaker.
func talk_pose(dt:float,yaw:float,look:Vector3,mood:String,speaking:float,gesture:float):
	if not rig:return
	var d=clampf(dt,0.,.13)
	if not chatting:
		chatting=true
		gait=0.
		hello=1.
		task=0.
		talking_for=0.
		waved=true
		wave_time=2.
	rotation.y=yaw
	idle+=d
	talking_for+=d
	var t=idle+index*1.752
	var breath=sin(t*(2.31+index*.012))
	var beat=sin(t*4.61)
	var ease=1.-exp(-d*9.5)
	utterance=lerpf(utterance,clampf(speaking,0.,1.),1.-exp(-d*21.))
	emphasis=lerpf(emphasis,clampf(gesture,0.,1.),ease)
	joy=lerpf(joy,float(mood=="happy"),ease)
	pondering=lerpf(pondering,float(mood=="think"),ease)
	accepting=lerpf(accepting,float(mood=="receive"),ease)
	# Keep the hand open through the descending half of the handover.
	var returning=clampf((emphasis-gesture)*13.,0.,1.)
	var give=accepting*smoothstep(.035,.883,emphasis+.63*returning)
	var mused=pondering*emphasis
	var glance=sin(t*2.27)*pondering
	var length_xz=Vector2(look.x,look.z).length()
	var turn=angle_difference(yaw,atan2(look.x,look.z)) if length_xz>.01 else 0.
	var aim=-atan2(look.y,maxf(.69,length_xz))
	gaze_yaw=lerp_angle(gaze_yaw,clampf(turn,-.52,.52),ease)
	gaze_pitch=lerpf(gaze_pitch,clampf(aim,-.271,.247),ease)
	var opening=sin(clampf(talking_for/.51,0.,1.)*PI)
	var dip=.057*opening+.032*beat*utterance+.131*give+.074*mused
	var lean=.072*give+.032*pondering+.014*breath-.018*joy
	var twist=sin(t*1.88)*.021+emphasis*.039
	var blink=clampf(absf(fmod(t+.6,3.73)-.277)*13.,.055,1.)
	var syllable=.53+.31*sin(22.2*idle)+.17*sin(31.8*idle+.4)
	var laugh=joy*emphasis*smoothstep(.49,.93,beat)
	var opening_lip=.014+.217*joy+.27*laugh+.067*opening+utterance*(.128+.91*syllable)
	var glance_x=gaze_yaw*.032+.002*sin(t*3.1)+.007*glance
	var glance_y=-.033*gaze_pitch-.015*give-.008*mused
	_expression(blink*(1.-.106*joy-.081*mused-.824*laugh),glance_x,glance_y,opening_lip)
	rig.set_bone_pose_position(hips,Vector3(0,.51,0))
	_rotate(hips,0.)
	_rotate(chest,lean,twist+.06*gaze_yaw,.019*breath)
	_rotate(head,gaze_pitch-lean+dip-.047+.022*breath,
		.08*gaze_yaw-twist+.033*glance+.029*sin(1.072*t),
		.034*breath-.086*mused+.043*joy)
	for k in 2:
		var s=k*2-1
		_rotate(legs[k][0],0.,.09*s)
		_rotate(legs[k][1],0.)
		_rotate(legs[k][2],0.)
	# Only the free hand reaches out. Lower the work prop with the other.
	# The fingertips brush the chin when pondering. For a handover, turn
	# the open palm toward the player and extend the elbow instead.
	var delight=joy*emphasis
	var reach=emphasis*.32*(1.-accepting)+.26*delight+.96*give
	var lift=-.37-.916*reach-.603*mused+(.318+1.91*(scale.x-.97))*give+.241*delight
	var wide=-.454+.263*reach+.144*mused-.835*delight-.071*give
	_rotate(arms[0][0],lift,.074-(.188 if broad else .349)*give+.112*mused,wide)
	_rotate(arms[0][1],-.391-.412*reach-.756*mused-.412*delight+.371*give+.051*breath,.19*emphasis*(1.-accepting)-.011*give)
	var wrist=arms[0][2]
	var rest_wrist=Quaternion.from_euler(Vector3(.076-.196*reach,0.,.317*reach+.47*mused))
	var forearm=rig.get_bone_pose_rotation(arms[0][0])*rig.get_bone_pose_rotation(arms[0][1])
	var palm_up=Quaternion.from_euler(Vector3(-1.49,-.57,.23))
	rig.set_bone_pose_rotation(wrist,rest_wrist.slerp(forearm.inverse()*palm_up,give))
	rig.set_bone_pose_scale(wrist,Vector3(1.,1.+.18*give,1.-.19*give))
	var up=emphasis*(.16+.31*joy)*(1.-accepting)
	var arm=-.292+.039*beat-up
	var elbow=-.503-.05*breath-.09*emphasis
	var side=.431+.042*breath+.181*give+.151*delight
	_rotate(arms[1][0],arm,.04,side)
	_rotate(arms[1][1],elbow)
	_rotate(hand,-arm-elbow+.02*beat,.0,-side)

func _expression(blink,x,y,jaw_opening):
	for k in 2:
		var s=k*2-1
		var pos=rig.get_bone_rest(brows[k]).origin
		var degree=emphasis*(.014*joy+.019*pondering*(1. if k==1 else -.32))+.01*jaw_opening
		# The curved lash line takes over as the eye closes.
		var shut=1.-smoothstep(.154,.326,blink)
		var socket=rig.get_bone_rest(eyes[k]).origin
		rig.set_bone_pose_position(lids[k],socket+Vector3(.0,.004*joy,.097*shut-.072))
		rig.set_bone_pose_position(eyes[k],socket-Vector3.BACK*(.098*shut))
		rig.set_bone_pose_scale(eyes[k],Vector3(1,blink,1))
		rig.set_bone_pose_position(pupils[k],Vector3(x,y,.01-x*s*.41))
		rig.set_bone_pose_position(brows[k],pos+Vector3(0.,degree,-.24*degree))
		_rotate(brows[k],.0,.0,s*(.017-.177*pondering+.117*joy+.122*accepting))
	var lip=clampf(jaw_opening,0.,1.)
	var smile=.014*joy-.024*pondering-.005*accepting
	rig.set_bone_pose_position(corners,Vector3(.011*pondering,smile,.46*smile))
	rig.set_bone_pose_position(jaw,Vector3(0.,-.063*lip,-.036*lip))

func end_talk():
	if not chatting:return
	if tray>=0:rolls=-2 # Camera restores the prior skeleton. Reapply stock next frame.
	chatting=false
	utterance=0.
	emphasis=0.
	joy=0.
	pondering=0.
	accepting=0.
	gaze_yaw=0.
	gaze_pitch=0.
	_expression(1.,0.,0.,.072)
	_rotate(arms[0][2],0.)
	rig.set_bone_pose_scale(arms[0][2],Vector3.ONE)
