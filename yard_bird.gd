extends Node3D
## All of the plumage, even the eyelids and webbed toes, is a single skinned
## surface. Local +Z is forward. The owner moves the bird in the world.
const Loom=preload("res://rig_mesh.gd")
const COAT=["fff3cb","f9af52","ffdf59","faf3d6"]
const WING=["db9c5d","d06b33","e3a132","70998a"]
const FAN=["f4cf8d","a54328","ffbe38","22555a"]
const FLUFF=["fffbed","ffd283","fff48c","c0d6bd"]
const CROWN=["fff6dd","ffbd60","ffe567","287c73"]
const COMB="cb4e2b"
const ORANGE="f08c27"
const DARK="392327"
const PEARL="fffcef"

var _rig:Skeleton3D
var _pin:int
var wearing=false
var _kind:int
var _duck:bool
var _body:int
var _tail:int
var _neck:int
var _head:int
var _jaw:int
var _eyes:int
var _lids:int
var _wings:Array[int]=[]
var _tips:Array[int]=[]
var _legs:Array[int]=[]
var _feet:Array[int]=[]

func build(_g,index:int,lite:bool):
	if is_instance_valid(_rig):_rig.free()
	_kind=clampi(index,0,3)
	_duck=_kind>=2
	_rig=Skeleton3D.new()
	_rig.name="YardRig"
	add_child(_rig)
	_wings.clear()
	_tips.clear()
	_legs.clear()
	_feet.clear()
	var r=Loom.new(_rig,lite)
	_body=r.joint("Breast",-1,Vector3(0,.452 if _duck else .481,-.061))
	_breast(r)
	_tail=r.joint("Train",_body,Vector3(0,.046,-.321))
	_train(r)
	for s in [-1,1]:_wing(r,s)
	_neck=r.joint("Neck",-1,Vector3(0,.661,.175))
	_throat(r)
	_head=r.joint("Crown",-1,Vector3(0,.813,.245))
	_face(r)
	_bill(r)
	_expression(r)
	for s in [-1,1]:_leg(r,s)
	_pin=r.joint("Keepsake",_head,Vector3(-.18,.178,.124))
	preload("res://yard_keepsake.gd").model(r,_kind)
	_rig.set_bone_pose_rotation(_pin,Quaternion.from_euler(Vector3(-.39,-.69,.22)))
	wear(false)
	var skin=r.finish()
	skin.name="Feathers"
	skin.custom_aabb=AABB(Vector3(-1.16,-.07,-.85),Vector3(2.32,1.74,2.))
	pose(0.,0.,0.,0.,0.)

func wear(on):
	wearing=on
	_rig.set_bone_pose_scale(_pin,Vector3.ONE if on else Vector3.ONE*.001)
	_rig.set_bone_pose_position(_pin,_rig.get_bone_rest(_pin).origin if on else Vector3.ZERO)

func _breast(r):
	var coat=COAT[_kind]
	# Broader haunches at the back, a full chest in front.
	r.turn(Vector3.ZERO,[[-.49,0],[-.46,.136],[-.387,.249],[-.28,.324],[-.135,.358],[.02,.37],[.16,.353],[.28,.309],[.362,.25],[.42,.176],[.461,.083],[.47,0]],coat,Vector3(1.,1.,.733 if _duck else .88),Vector3(PI*.5,0,0),26)
	var shade=Color(WING[_kind])
	for v in r.vertex.size():
		var p=r.vertex[v]-r.rest[_body]
		var belly=1.-smoothstep(-.34,-.05,p.y)
		var seat=smoothstep(.24,.41,absf(p.x))*(1.-smoothstep(.17,.35,p.z))
		r.pigment[v]=r.pigment[v].lerp(shade,.34*belly+.44*seat)
		if _kind==3:
			var bib=smoothstep(.243,.367,p.z+.22*p.y)
			r.pigment[v]=r.pigment[v].lerp(Color("af5732"),bib*.93)
	for s in [-1,1]:
		r.oval(.133*s,-.174,-.027,.247,.214,.269,coat,0.,-.17,0.,12)
		for k in 2:
			var point=Vector3(.064+.066*k,-.062+.033*k,.446-.023*k)
			if _duck:point.y+=.016
			r.oval(s*point.x,point.y,point.z,.05,.08,.032,FLUFF[_kind] if _kind!=3 else "e59556",-s*.56,.25,s*(.38+.18*k),10)

func _train(r):
	for k in range(-2,3):
		var side=abs(k)
		var color=FAN[_kind] if side!=1 else WING[_kind]
		if _duck:
			r.oval(.061*k,.046,-.106,.136,.338-.033*side,.128,color,-.14*k,-1.13+.11*side,-.11*k,12)
		else:
			var crest=.04 if _kind==1 else 0.
			r.oval(.065*k,.131-.032*side+crest,-.119,.165,.42-.033*side,.156,color,-.22*k,-.69-.19*side,-.085*k,13)
			r.oval(.06*k,.101-.036*side,-.079,.136,.313-.034*side,.128,COAT[_kind],-.22*k,-.536-.17*side,0.,10)
	if _kind==3:
		r.oval(0,.148,-.202,.084,.186,.051,"1d4850",0.,.28,0.,10)
		r.oval(0,.215,-.161,.073,.127,.055,"246265",0.,1.26,0.,9)

func _wing(r,s:int):
	var suffix="_L" if s>0 else "_R"
	var shoulder=r.joint("Wing"+suffix,_body,Vector3(.302*s,.054,.147))
	_wings.append(shoulder)
	var shade=WING[_kind]
	r.oval(.025*s,-.057,-.129,.195,.334,.478,shade,0.,-.13,.04*s,17)
	# Separate scalloped coverts and long primaries with a folding wrist.
	for k in 4:
		var feather=FLUFF[_kind] if k==0 else COAT[_kind]
		if _kind==3:feather="a9c7ad" if k<2 else "9cbd9e"
		r.oval(.079*s,.043-.061*k,-.139+.019*k,.116,.117,.33-.023*k,feather,0.,-.24+.11*k,.042*s,11)
	r.oval(.066*s,-.028,-.022,.129,.215,.218,FLUFF[_kind],0.,.09,0.,12)
	var el=r.joint("Wrist"+suffix,shoulder,Vector3(0,-.023,-.211))
	_tips.append(el)
	r.oval(.018*s,-.046,-.052,.146,.272,.341,shade,0.,-.18,0.,12)
	for k in 4:
		var tint=FAN[_kind] if k%2==0 else shade
		var length=.346-.019*k
		r.oval(.042*s,.054-.061*k,-.122+.025*k,.126,.117,length,tint,0.,.11-.191*k,0.,11)
		r.oval(.057*s,.063-.062*k,-.085+.02*k,.094,.097,length*.79,shade if k%2==0 else COAT[_kind],0.,.11-.191*k,0.,9)
	if _kind==3:
		r.oval(.091*s,-.03,-.094,.049,.069,.213,"277398",0.,-.26,0.,9)
		r.oval(.092*s,-.072,-.081,.035,.03,.201,PEARL,0.,-.26,0.,8)

func _throat(r):
	r.turn(Vector3.ZERO,[[-.281,0],[-.23,.158],[-.14,.219],[-.041,.21],[.064,.188],[.158,.161],[.205,0]],COAT[_kind],Vector3(1.,1.,1.08),Vector3.ZERO,19)
	if _kind==3:
		r.turn(Vector3.ZERO,[[-.048,.197],[-.027,.216],[.004,.212],[.038,.205],[.046,.189]],PEARL,Vector3(1.,1.,1.08),Vector3.ZERO,18)
	if _kind==1:
		for i in range(-2,3):
			r.oval(.074*i,-.105+.019*abs(i),.211-.017*i*i,.089,.15,.055,"ffd880",-.176*i,.11,.32*i,9)

func _face(r):
	var color=CROWN[_kind]
	var start=r.vertex.size()
	r.turn(Vector3.ZERO,[[-.265,0],[-.251,.107],[-.211,.185],[-.141,.259],[-.071,.286],[.004,.291],[.088,.278],[.163,.24],[.22,.175],[.252,.104],[.267,.056],[.272,0]],color,Vector3(1.044 if _duck else 1.,1.,.961),Vector3.ZERO,30)
	# Paint a soft cheek directly into the head; no floating decal underneath.
	for v in range(start,r.vertex.size()):
		var p=r.vertex[v]-r.rest[_head]
		if p.z<.05:continue
		var q=Vector2((absf(p.x)-.197)/.061,(p.y+.081)/.038)
		var blush=Color("9bdabb" if _kind==3 else "ff896c")
		r.pigment[v]=r.pigment[v].lerp(blush,.9*exp(-.5*q.length_squared()))
	for s in [-1,1]:
		if _kind==3:
			r.oval(.168*s,.106,.199,.093,.024,.023,"7bceb0",-.23*s,0.,.68*s,8)
		else:
			r.oval(.198*s,-.082,.205 if _duck else .197,.084,.044,.017,"ffac7e",0.,.23,.716*s,10)
		if _kind==1:
			r.oval(.179*s,-.074,.216,.016,.016,.011,"b3542c",0.,0.,.715*s,7)
			r.oval(.202*s,-.084,.199,.012,.012,.009,"b3542c",0.,0.,.715*s,7)
			r.oval(.195*s,-.058,.213,.013,.013,.009,"b3542c",0.,0.,.715*s,7)
	if not _duck:
		for i in 3:
			var h=[.112,.16,.122][i]+(.042 if _kind==1 else 0.)
			r.oval((.037 if _kind==1 else .011)*(i-1),.257-.012*abs(i-1),.102*(i-1),.105,h+.067,.146,COMB if i==0 else "e54a25",-.38 if _kind==1 else .1,-.25 if _kind==1 else .02,0.,14)
		for s in [-1,1]:
			r.oval(.038*s,-.162,.231,.082,.142 if _kind==1 else .118,.082,COMB,-s*.21,.32,0.,12)
	else:
		for k in 3:
			r.oval((k-1)*.045,.248+.017*(1-k),-.051-.028*k,.075,.158-.017*k,.074,"fff08a" if _kind==2 else "389383",-.41*(k-1),-.6-.237*k,0.,11)

func _bill(r):
	# Broad spoon bill on ducks, a short tapered beak on hens.
	var axis=Vector3(PI*.5,0,0)
	if _duck:
		r.turn(Vector3(0,-.054,0),[[.201,0],[.252,.112],[.30,.125],[.35,.147],[.388,.14],[.426,.107],[.45,.049],[.454,0]],ORANGE,Vector3(1.,1.,.324),axis,20)
		r.oval(0,-.095,.345,.252,.017,.201,"ad431f",0.,.009,0.,14)
	else:
		r.turn(Vector3(0,-.049,0),[[.199,0],[.234,.072],[.275,.092],[.31,.084],[.361,.053],[.402,.027],[.415,0]],"ffb332",Vector3(1.,1.,.619),axis,18)
		r.oval(0,-.082,.319,.155,.011,.121,"bd5126",0.,-.083,0.,13)
	for s in [-1,1]:
		r.oval(s*(.06 if _duck else .044),-.013 if _duck else -.006,.336 if _duck else .30,.021,.009,.033,"c66025",-.13*s,.09,-s*.23,8)
	_jaw=r.joint("Mandible",_head,Vector3(0,-.092,.226))
	if _duck:
		r.oval(0,-.02,.116,.24,.062,.19,"e67622",0.,-.028,0.,16)
	else:
		r.oval(0,.002,.084,.137,.058,.133,ORANGE,0.,-.16,0.,14)

func _expression(r):
	_eyes=r.joint("Gaze",_head,Vector3(0,.017,0))
	for s in [-1,1]:
		var x=.153 if _duck else .147
		var h=.12 if _kind==2 else .107
		var z=.24
		r.oval(x*s,0,z,.088,h,.053,DARK,0.,0.,.52*s,16)
		r.oval((x+.005)*s,-.027,z+.014,.062,.044,.022,"7a4030",0.,0.,.54*s,10)
		r.oval(x*s-.007,.02,z+.027+.005*s,.029,.029,.012,PEARL,0.,0.,.52*s,10)
		r.oval(x*s+.02,-.016,z+.016-.006*s,.013,.013,.009,"ffe9b2",0.,0.,.52*s,7)
	_lids=r.joint("Smile",_head,Vector3(0,.017,0))
	for s in [-1,1]:
		for i in range(-1,2):
			r.oval((.151+.027*i)*s,.004-.008*i*i,.248-.017*i,.046,.018,.016,DARK,-.45*i*s,0.,.53*s,8)

func _leg(r,s:int):
	var suffix="_L" if s>0 else "_R"
	var ankle=Vector3(.12*s,.0507 if _duck else .045,.012)
	_legs.append(r.joint("Shank"+suffix,-1,ankle))
	r.turn(Vector3.ZERO,[[-.02,0],[0,.038],[.049,.032],[.117,.035],[.20,.052],[.247,.047],[.257,0]],"e57822",Vector3.ONE,Vector3.ZERO,10)
	for k in 2:r.oval(0,.037+.028*k,0,.073,.022,.074,"f69936",0.,0.,0.,8)
	_feet.append(r.joint("Toes"+suffix,-1,ankle))
	if _duck:
		r.turn(Vector3(0,-.025,0),[[-.052,0],[-.027,.041],[.05,.063],[.121,.102],[.155,.104],[.183,.072],[.194,0]],ORANGE,Vector3(1.,1.,.247),Vector3(PI*.5,0,0),14)
	for i in range(-1,2):
		var w=.036 if _duck else .046
		r.oval(i*.041,-.023,.082,w,.044,.211 if i==0 else .178,"ffad41",0.,.059,i*.463,10)
	r.oval(0,-.018,-.018,.066,.051,.135,ORANGE,0.,-.088,0.,9)

func _rotate(bone:int,x:float,y:float=0.,z:float=0.):
	_rig.set_bone_pose_rotation(bone,Quaternion.from_euler(Vector3(x,y,z)))

func pose(t:float,walk:float,peck:float,cuddle:float,flap:float):
	if not is_instance_valid(_rig):return
	# Pelvis and head are solved independently. The throat bridges the two
	# and the feet keep their contact with the ground as the body pitches.
	var phase=t*(12.8 if _duck else 13.8)+_kind*1.56
	var idle=t*(2.92+_kind*.16)+_kind*1.79
	var step=sin(phase)
	var lift=sin(t*19.3+_kind*.5)
	var gait=walk*(1.-peck)
	var rest=1.-peck
	var sway=(.048 if _duck else .023)*step*gait
	var rise=.012*sin(idle)+.041*absf(step)*gait+.032*flap*(lift+.85)
	var body=_rig.get_bone_rest(_body).origin
	body+=Vector3(sway,rise*rest-.045*cuddle-.071*peck,.085*peck)
	_rig.set_bone_pose_position(_body,body)
	_rotate(_body,.385*peck+.06*cuddle+gait*.06,0.,-sway*1.47)
	_rotate(_tail,-.105*sin(idle)-.19*flap,.214*sin(idle*2.)*(.43+cuddle)+.18*step*gait)
	var blink=1.-smoothstep(.025,.109,absf(fposmod(t+_kind*.87+.59,3.77)-1.885))
	var close=maxf(blink,smoothstep(.19,.77,cuddle))
	var tilt=sin(idle*.51)
	var curious=(.141 if _kind==2 else .062)*sin(idle*.66)
	var crown=Vector3(sway*1.14+.084*cuddle,.795 if _duck else .833,.247)
	crown+=Vector3(0,rise*.82-.109*cuddle,.024*cos(phase*2.)*gait+.043*cuddle)
	crown=crown.lerp(Vector3(0,.465 if _duck else .429,.555),peck)
	_rig.set_bone_pose_position(_head,crown)
	_rotate(_head,1.335*peck+rest*(.045*sin(idle)-.218*cuddle-.09*flap+.10*gait),rest*(.159*tilt-.19*cuddle),rest*(curious-.328*cuddle-.049*step*gait))
	var from=body+Vector3(0,.052,.152)
	var reach=crown-from
	_rig.set_bone_pose_position(_neck,from.lerp(crown,.52))
	_rig.set_bone_pose_scale(_neck,Vector3(1.,reach.length()/.34,1.))
	_rig.set_bone_pose_rotation(_neck,Quaternion(Vector3.UP,reach.normalized()))
	var snap=sin(peck*PI)*.18
	_rotate(_jaw,snap+flap*(.19+lift*.055)+cuddle*(.06+.043*sin(idle*3.)))
	_rig.set_bone_pose_scale(_eyes,Vector3(1.,maxf(.05,1.-close),1.))
	_rig.set_bone_pose_position(_eyes,Vector3(0,.017,-.095*smoothstep(.67,.91,close)))
	_rig.set_bone_pose_position(_lids,Vector3(0,.017,-.066*(1.-smoothstep(.52,.75,close))))
	for i in 2:
		var s=i*2.-1.
		var f=gait*maxf(0.,s*cos(phase))
		var ankle=_rig.get_bone_rest(_feet[i]).origin+Vector3(.013*s*f,.092*f,s*step*.129*gait)
		var shin=body+Vector3(.128*s,-.174,-.035)-ankle
		_rig.set_bone_pose_position(_feet[i],ankle)
		_rotate(_feet[i],f*(-.083+.206*s*step),s*.093)
		_rig.set_bone_pose_position(_legs[i],ankle)
		_rig.set_bone_pose_rotation(_legs[i],Quaternion(Vector3.UP,shin.normalized()))
		_rig.set_bone_pose_scale(_legs[i],Vector3(1.,maxf(.41,shin.length()/.23),1.))
		var spread=flap*(1.20+.086*lift)+.092*cuddle+.041*gait
		var roll=flap*(.24+.695*lift)+.083*cuddle
		var base=Basis(Vector3.BACK,s*roll)*Basis(Vector3.UP,-s*spread)
		var push=.024*sin(idle)+.107*s*gait*step
		_rig.set_bone_pose_rotation(_wings[i],(base*Basis(Vector3.RIGHT,push)).get_rotation_quaternion())
		_rotate(_tips[i],.051*sin(idle)+flap*(.12-.214*cos(t*19.3+_kind*.5)),-s*flap*.28)
