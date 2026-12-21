extends Node3D

# Separate routes keep the birds on real perches: garden edging, fence
# caps, gate lanterns and finally the ridge tiles at dusk. No physics bodies.
const ROUTES=[
	[Vector3(2.01,.146,-.55),Vector3(3.55,.26,1.98),Vector3(1.86,.89,5.71),Vector3(5.74,.89,1.35),Vector3(3.55,.26,-.54),Vector3(5.72,1.86,-.107)],
	[Vector3(-3.55,.26,1.98),Vector3(-2.86,.89,5.71),Vector3(-6.22,.89,.87),Vector3(-2.32,.146,-.55),Vector3(-3.55,.26,4.56),Vector3(-5.77,1.86,-.107)],
	[Vector3(-.5,.89,5.71),Vector3(3.04,.89,5.71),Vector3(.88,.147,4.55),Vector3(-1.68,.89,5.71),Vector3(-2.256,.147,4.55),Vector3(5.74,.89,3.71)]
]
const ROOST=[Vector3(-4.,4.105,-2.341),Vector3(-4.,4.105,-3.287),Vector3(-4.,4.105,-4.101)]
# Spring white-eyes, summer barn swallows, autumn robins and winter tits.
# Back, flight feathers, primary markings, breast, throat, cap, cheek.
const PALETTES=[
	["82ab35","52743b","b7d23f","fff6d1","ffd43e","92b432","c2cf52"],
	["27678b","153d59","6fb2be","fff4cc","f66732","13374e","dc562e"],
	["b7753d","73442e","f0bd78","ffebbf","ed6331","895638","e88339"],
	["a8c2d0","3c5364","edf3eb","eee8d7","f4e9d9","d6e0e6","fac1a0"]
]
const RIG=preload("res://rig_mesh.gd")
const EYE="281d19"
const BEAK="ff9a25"
var number=0
var season=0
var rig:Skeleton3D
var perch=0
var roosting=false
var flying=false
var startled=false
var time=0.
var rest=0.
var heading=0.
var elapsed=0.
var duration=1.
var turn=1.
var p0=Vector3.ZERO
var p1=Vector3.ZERO
var p2=Vector3.ZERO
var p3=Vector3.ZERO
var breast:int
var neck:int
var tail:int
var ankles=[]
var eyes=[]
var wings=[]
var primaries=[]
var _clock=0.
var _shade
var _sleep=0.
var _wet=false

func create(i,quarter,day,compact):
	number=i
	season=quarter
	_wet=day%5==4
	_shade=PALETTES[season]
	rig=Skeleton3D.new()
	add_child(rig)
	rig.name="GardenBird"
	_build(compact)
	time=day*.573+i*3.34
	rest=7.65+fmod(day*.85+i*7.62,15.03)
	perch=0 if not _wet else (2+i)%6
	position=ROUTES[i][perch]
	heading=[-.751,.844,.447][i]
	rotation.y=heading
	scale*=1.13-.075*i
	_pose(0.,0.,0.,0.,.0)

func _build(compact):
	var g=RIG.new(rig,compact)
	var base=g.joint("Claws",-1,Vector3.ZERO)
	for i in 2:
		var s=i*2-1
		ankles.append(g.joint("Foot"+str(i),base,Vector3(.056*s,.119,.012)))
		g.oval(0,-.059,-.002,.019,.121,.019,"c26c2d",0,-.191,0,6)
		for k in [-1,1]:
			g.oval(.014*k,-.108,.031,.018,.018,.092,"dc862f",0,0,k*.369,6)
		g.oval(0,-.105,-.023,.017,.021,.048,"ce7525",0,0,0,6)
	breast=g.joint("Breast",base,Vector3(0,.228,0))
	var plump=1.12 if season==3 else .95 if season==1 else 1.
	g.oval(0,.016,-.024,.334*plump,.324*plump,.473,_shade[0],0,-.196,0,18)
	g.oval(0,-.024,.038,.316*plump,.287*plump,.409,_shade[3],0,-.21,0,14)
	g.oval(0,.018,.15,.287*plump,.232,.236,_shade[4],0,-.144,0,13)
	if season==0:
		for k in [-1,1]:g.oval(.046*k,-.034,.228,.056,.082,.034,"ffb818",k*.73,0,0,7)
	elif season==1:
		g.oval(0,-.002,.206,.295,.062,.11,_shade[1],0,0,0,10)
	elif season==2:
		g.oval(0,-.033,.174,.258,.217,.184,_shade[4],0,0,0,12)
	neck=g.joint("Head",breast,Vector3(0,.162,.116))
	g.oval(0,.005,0,.339,.322,.327,_shade[5],0,0,0,20)
	g.oval(0,-.047,.06,.314,.228,.243,_shade[6] if season!=3 else _shade[3],0,-.171,0,13)
	if season!=1:
		for side in [-1,1]:
			g.oval(.022*side,.143,-.052,.03,.057,.131,_shade[5],0,.542,side*.317,8)
	else:
		g.oval(0,.024,.143,.197,.081,.088,"d8552c",0,0,0,10)
	# Real tapered beak and lower mandible, cheeks and tiny catchlights.
	g.turn(Vector3(0,-.026,.188),[[-.051,0],[-.051,.05],[.071,0]],BEAK,Vector3(1.,1.,.728),Vector3(1.58,0,0),9)
	g.oval(0,-.052,.186,.072,.039,.102,"d87322",0,.069,0,8)
	for i in 2:
		g.idx=neck
		var s=i*2-1
		if season==2:g.oval(.111*s,.045,.108,.136,.036,.065,_shade[2],-.211*s,0,.754*s,9)
		g.oval(.122*s,-.056,.086,.067,.052,.078,"fd9a53" if season!=3 else _shade[6],0,0,s*.741,8)
		eyes.append(g.joint("Eye"+str(i),neck,Vector3(.116*s,.003,.124)))
		if season==0:g.oval(0,0,0,.091,.089,.033,"fffad8",0,0,s*.804,10)
		g.oval(.006*s,0,.004,.058,.066,.034,EYE,0,0,s*.727,15)
		g.oval(.014*s,.014,.019,.019,.02,.016,"ffffff",0,0,0,7)
	tail=g.joint("Fan",breast,Vector3(0,.051,-.196))
	for j in range(-2,3):
		var len=.175 if season!=3 else .286
		if season==1:len=.115+.107*abs(j)
		g.oval(.029*j,.014,-len*.417,.081,.034,len,_shade[1] if j%2==0 else _shade[0],0,.121,.115*-j,8)
		if season in [0,3] and abs(j)==2:g.oval(.039*j,.037,-len*.771,.069,.029,.069,_shade[2],0,.119,-j*.115,7)
	for i in 2:
		var s=i*2-1
		wings.append(g.joint("Wing"+str(i),breast,Vector3(.128*s,.061,.024)))
		g.oval(.086*s,-.011,-.042,.266,.111,.216,_shade[0],0,0,s*.216,12)
		for j in 3:
			g.oval((.064+j*.049)*s,.003,-.082,.079,.067,.204+j*.025,_shade[1],0,.215,s*(-.05+j*.042),9)
		primaries.append(g.joint("Wrist"+str(i),wings[i],Vector3(.178*s,0,-.028)))
		for j in 4:
			var w=.286-.02*j
			g.oval(.091*s,-.015*j,-.019-j*.053,w,.049,.103,_shade[1] if j%2 else _shade[0],-.042*s,0,(.112+j*.159)*s,9)
			if j%2==0:g.oval(.024*s,.021-j*.014,-.021-.047*j,.079,.049,.066,_shade[2],0,0,.384*s,7)
	var model=g.finish()
	model.name="Feathers"
	model.custom_aabb=AABB(Vector3(-.77,-.25,-.77),Vector3(1.54,1.33,1.54))
	model.gi_mode=GeometryInstance3D.GI_MODE_DISABLED

func _turn(bone,x,y=0.,z=0.):
	rig.set_bone_pose_rotation(bone,Quaternion.from_euler(Vector3(x,y,z)))

func _pose(air,pitch,bank,hop,peck):
	var breath=sin(time*3.84)
	var flap=sin(_clock*TAU*6.15)
	var upright=1.-air
	rig.set_bone_pose_position(breast,Vector3(0,.228+.009*breath-.049*peck+.018*flap*air-.021*_sleep,0))
	_turn(breast,pitch+.648*peck-.041*breath-.116*hop,0,bank)
	_turn(neck,-.126+peck*.643+.035*breath+.43*_sleep-.53*pitch,upright*(.424*sin(1.52*time)+.143*sin(5.98*time)),.075*cos(2.26*time)*upright)
	_turn(tail,.171-.082*breath-.227*air-.269*peck,.066*sin(6.01*time),0)
	var blink=clampf(absf(fmod(time,3.101)-.121)*12.,.059,1.)
	for i in 2:
		var s=i*2-1
		rig.set_bone_pose_scale(eyes[i],Vector3(1,lerpf(blink,.048,_sleep),1))
		_turn(ankles[i],(air+hop*.32)*1.22)
		var stroke=(.158+1.021*flap)*air
		var fold=1.-air
		_turn(wings[i],-.18*air,1.21*s*fold,s*(stroke-.476*fold))
		_turn(primaries[i],.182*air,.387*s,s*(.379*air*sin(_clock*TAU*6.15-.91)+.184*fold))

func _launch(destination,alarm):
	flying=true
	startled=alarm
	elapsed=0.
	_clock=0.
	p0=position
	p3=destination
	var d=p3-p0
	turn=1. if number%2==0 else -1.
	var lateral=Vector3(-d.z,0,d.x).normalized()*turn
	var arc=clampf(d.length()*.288,.715,2.3)+(.419 if alarm else 0.)
	var peak=maxf(p3.y,p0.y)+arc
	p1=p0+d*.137+lateral*.32
	p1.y=peak+.244
	p2=p3-d*.234+lateral*.785
	p2.y=peak-.074
	duration=clampf(.667+d.length()*(.121 if alarm else .157),.92,2.65)
	rest=10.8+fmod(time*2.19+number*7.9,13.7)

func _choose(hero):
	var options=ROUTES[number]
	var pick=(perch+1+int(fmod(time*.32,2.)))%options.size()
	for j in options.size():
		var v=(pick+j)%options.size()
		if v!=perch and options[v].distance_squared_to(hero)>4.1:
			perch=v
			return options[v]
	perch=pick
	return options[perch]

func advance(dt,hero,hour):
	time+=dt
	var dusk=hour>=(18.15+.17*number-(.633 if _wet else 0.))
	_sleep=move_toward(_sleep,1. if roosting and not flying else 0.,dt*1.94)
	if flying:
		elapsed+=dt
		var f=minf(elapsed/duration,1.)
		var t=f*(1.16-.16*f)
		var last=position
		position=p0.bezier_interpolate(p1,p2,p3,t)
		var d=position-last
		if absf(d.x)+absf(d.z)>.00001:heading=atan2(d.x,d.z)
		rotation.y=lerp_angle(rotation.y,heading,1.-exp(-dt*16.))
		var air=smoothstep(0.,.096,f)*(1.-smoothstep(.864,1.,f))
		var pitch=-.382*cos(PI*t)*air
		_clock+=dt*(1.17 if startled else 1.)*(1.-.359*sin(t*PI))
		_pose(air,pitch,turn*.269*sin(PI*t),0.,0.)
		if f>=1.:
			flying=false
			heading=(.553 if number==1 else -.568)+sin(time)*.388
		return false
	if roosting!=dusk:
		roosting=dusk
		_launch(ROOST[number] if dusk else _choose(hero),false)
		return false
	var hop=0.
	var peck=0.
	if not roosting:
		rest-=dt
		var danger=position.distance_squared_to(hero)<(1.412 if number==0 else 1.974)
		if danger or rest<=0.:
			_launch(_choose(hero),danger)
			return danger
		var t=1.-absf(fmod(time+number*.72,4.73)-.15)/.15
		hop=maxf(0.,t*(2.-t))
		position=ROUTES[number][perch]+Vector3.UP*.129*hop
		peck=pow(maxf(0.,sin(time*4.31)),6.)*smoothstep(.41,1.,sin(time*1.86))*(1.-hop)
	rotation.y=lerp_angle(rotation.y,heading+.132*sin(time*.953),1.-exp(-dt*5.6))
	_pose(0.,0.,0.,hop,peck)
	return false
