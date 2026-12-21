extends Node3D

# A separate pair of rigs keeps street paths, the conversation camera and
# the villagers' working poses untouched while the table scene is open.
const Resident=preload("res://residents_actor.gd")
const Shape=preload("res://hearth_prop.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const NAPKIN="fff8df"
const FOOD={"berry":"d43945","tomato":"cf3f26","herb":"599638","orange":"f48122","plain":"cb7727"}
const PERIOD=7.10

var actors=[]
var seats=[]
var slices=[]
var linen=[]
var crumbs=[]
var materials
var small=false
var age=0.
var phase=0.
var previous=""
var bitten=false
var turn=[0.,0.]
var speaker_since=0.
var talking=-1
var smile=[0.,0.]
var voice=[0.,0.]

static func _surface():
	var m=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.roughness=.88
	m.metallic_specular=.15
	return m

# Patch the existing waist pocket with a curved panel and raised piping.
# The attachment lives on the spine, so it still follows the street rig
# on a working day. Calling again for the same patch allocates no meshes.
static func attach_pocket(actor,patch:int):
	if not is_instance_valid(actor) or actor.index!=3 or not actor.rig:return null
	var sleeve=actor.rig.get_node_or_null("LunchPocket")
	if sleeve:
		if sleeve.get_meta("patch")==patch:return sleeve
		if is_instance_valid(sleeve.get_parent()):sleeve.get_parent().remove_child(sleeve)
		sleeve.queue_free()
	if patch<0:return null
	sleeve=BoneAttachment3D.new()
	sleeve.name="LunchPocket"
	sleeve.set_meta("patch",patch)
	actor.rig.add_child(sleeve)
	sleeve.bone_idx=actor.chest
	var g=Shape.new(true)
	var blue=patch==1
	var thread="d9f6f2" if blue else "ffe39d"
	var cloth="276f99" if blue else "a65624"
	var rows=[[-.061,.095,.329],[-.037,.141,.335],[.049,.151,.330],[.092,.151,.318],[.171,.151,.283],[.188,.153,.282],[.199,.153,.281]]
	for j in rows.size()-1:
		var a=rows[j]
		var b=rows[j+1]
		var c=Color(cloth if j<4 else thread if j==4 else "255977" if blue else "8b461c")
		for k in 10:
			var u=k*.2-1.
			g.plane(_panel(a,u),_panel(b,u),_panel(b,u+.2),_panel(a,u+.2),c)
	for n in 2:
		var sign_x=2*n-1
		for j in 6:
			var y=-.024+j*.032
			g.tube(_stitch(y,sign_x),_stitch(y+.015,sign_x),.004,thread,1.,5)
	if blue:
		for j in 6:
			var a=TAU*j/6.
			g.pod(Vector3(.037*sin(a),.105+.037*cos(a),.319-.016*cos(a)),Vector3(.019,.031,.01),"faf5d2",Vector3(-.394,.0,-a),7)
		g.pod(Vector3(0,.105,.334),Vector3(.028,.028,.014),"ffbf22",Vector3.ZERO,7)
		for j in [-1.,1.]:
			g.pod(Vector3(.098*j,.089,.314),Vector3(.014,.012,.008),thread,Vector3.ZERO,6)
	else:
		for j in [-1.,1.]:
			g.block(Vector3(.043*j,.137,.310),Vector3(.099,.012,.009),thread,Basis(X,-.39)*Basis(Z,j*.47))
		g.pod(Vector3(0,.109,.326),Vector3(.027,.028,.012),"d64b2c",Vector3.ZERO,8)
		g.block(Vector3(.027,.227,.271),Vector3(.158,.11,.029),"d99440",Basis(Z,.168))
		g.block(Vector3(.018,.27,.274),Vector3(.171,.027,.033),"ffdd89",Basis(Z,.168))
	g.bake(sleeve,_surface(),false)
	return sleeve

static func _stitch(y,s):
	var z=.335-.069*maxf(0.,y)-.223*maxf(0.,y-.049)-.151*maxf(0.,y-.092)
	return Vector3(.131*s,y,z-.017)

static func _panel(row,u):
	return Vector3(u*row[1],row[0],row[2]-.026*u*u)

func setup(a:int,b:int,lite:bool,flavour:String,patch:int):
	if not actors.is_empty():
		for n in actors+seats:n.free()
		for part in [actors,seats,slices,linen,crumbs]:part.clear()
		turn=[0.,0.]
		smile=[0.,0.]
		voice=[0.,0.]
		previous=""
		talking=-1
		speaker_since=0.
		age=0.
	small=lite
	materials=_surface()
	for n in 2:
		var i=a if n==0 else b
		var person=Resident.new()
		add_child(person)
		person.build(i,lite,true)
		actors.append(person)
		var size_k=1.40*person.scale.x
		person.scale=Vector3.ONE*size_k
		var seat_height=-.119 if i!=9 else -.077
		person.position=Vector3(1.06*(2*n-1),seat_height-.51*size_k,-1.366-.349*size_k)
		seats.append(_chair(person.position.x,seat_height-size_k*.139,person.position.z,n))
		if i==3:attach_pocket(person,patch)
		slices.append([_piece(person,flavour,false),_piece(person,flavour,true)])
		linen.append(_towel(person,n))
		crumbs.append(_crumbs(person,n))
	step(.0,-1,"wait")

func _chair(x:float,y:float,z:float,n):
	var g=Shape.new(small)
	var at=Vector3(x,y,z)
	var frame="a34d28"
	var honey="d98639"
	var color="3b8775" if n==0 else "b85137"
	for sx in [-1,1]:
		for sz in [-1,1]:
			var foot=Vector3(x+sx*.50,-1.12,z+sz*.37)
			var top=at+Vector3(sx*.425,-.08,sz*.321)
			g.tube(foot,top,.063,frame,1.33)
			g.tube(foot,foot.lerp(top,.145),.068,honey)
		var p=at+Vector3(sx*.441,-.13,-.36)
		g.tube(p,p+Vector3(0,.924,-.125),.055,frame)
		g.pod(p+Vector3(0,.927,-.125),Vector3.ONE*.085,honey)
	g.slab(at-Y*.163,1.11,.873,.108,.133,honey)
	g.slab(at-Y*.056,1.08,.845,.055,.124,color)
	for j in 2:
		var p=at+Y*(.444+j*.197)-Z*(.442+j*.026)
		g.block(p,Vector3(.882,.136,.081),color if not j else honey,Basis(X,-.138))
	g.tube(Vector3(x-.42,y-.317,z+.356),Vector3(x+.42,y-.317,z+.356),.04,honey)
	return g.bake(self,materials)

func _piece(person,flavour,taken):
	var g=Shape.new(small)
	var tint=FOOD.get(flavour,"da7a1d")
	var filling=Color(tint).darkened(.26).to_html(false)
	# Toasted crust and a softer central layer, with a notch left behind.
	var cuts=12 if small else 18
	for j in cuts:
		var a=j/float(cuts)
		var b=(j+1)/float(cuts)
		var lo=_slice(a,taken)
		var hi=_slice(b,taken)
		var band=[[-.083,"c16720"],[-.059,"f6cf82"],[-.021,filling],[.014,tint],[.052,"f4c576"],[.08,"bf651d"]]
		for k in band.size()-1:
			var first=band[k][0]
			var last=band[k+1][0]
			var bottom=Vector3(lo.x,-.076,first)
			var top=Vector3(lo.x,lo.y,first)
			var edge=Vector3(hi.x,hi.y,first)
			var end=Vector3(hi.x,-.076,first)
			var d=Z*(last-first)
			g.plane(top,edge,edge+d,top+d,Color(band[k][1]))
			g.plane(bottom,bottom+d,end+d,end,Color("b76426"))
			if j==0:g.plane(bottom,top,top+d,bottom+d,Color(band[k][1]))
			if j==cuts-1:g.plane(end,end+d,edge+d,edge,Color(band[k][1]))
			if not k:g.plane(bottom,end,edge,top,Color("edba68"))
			if k==band.size()-2:
				var crust="db8233" if j%5 else "d77a2d"
				var y=Y*.022
				g.plane(bottom+d,top+d,edge+d,end+d,Color(crust))
				g.plane(bottom+d+Z*.001,bottom+d+Z*.001+y,end+d+Z*.001+y,end+d+Z*.001,Color("a95420"))
				g.plane(top+d+Z*.002,edge+d+Z*.002,edge+d+Z*.002-Y*.016,top+d+Z*.002-Y*.016,Color("ffd673"))
	for j in 3:
		var u=(j+1)*.25
		var p=_slice(u,taken)
		var at=Vector3(p.x,p.y,.004)
		if not taken or j!=1:
			g.pod(at,Vector3(.034,.023,.04),tint,Vector3.ZERO,8)
		var pos=Vector3(p.x*.93,-.015,.083)
		g.pod(pos,Vector3(.029,.008,.005),"a85820",Vector3(.0,.0,.752),8)
		g.pod(pos+Y*.007,Vector3(.031,.009,.0055),"ffe29d",Vector3(.0,.0,.723),8)
	if not small:
		for j in 24:
			var key=fposmod(j*.61803+.18,1.)
			var p=_slice(key,taken)
			var y=lerpf(-.046,p.y-.025,fposmod(j*.7645+.14,.96))
			var at=Vector3(p.x,y,.082)
			g.pod(at,Vector3(.004,.0026,.002),"ffba54" if j%3 else "a64f1f",Vector3(.0,.0,-.45),5)
	return g.bake(person,materials)

func _slice(u,taken):
	var x=(u-.5)*.32
	var dip=.066*sqrt(maxf(0.,1.-pow(x/.075,2.))) if taken else .0
	return Vector2(x,.047+.064*sin(PI*u)-dip)

func _towel(person,n):
	var g=Shape.new(small)
	g.slab(Vector3(0,-.022,0),.209,.162,.044,.036,NAPKIN)
	g.block(Vector3(.068,.001,.0),Vector3(.013,.048,.153),"75cebe" if not n else "e68e6c")
	return g.bake(person,materials,false)

func _crumbs(person,n):
	# A speck on the lower cheek disappears on the napkin's first pass.
	var g=Shape.new(true)
	var s=1.-n*2.
	g.pod(Vector3.ZERO,Vector3(.018,.013,.012),"b46828",Vector3(.0,.0,s*.57),7)
	g.pod(Vector3(.002*s,.003,.006),Vector3(.015,.011,.01),"ffda77",Vector3(.0,.0,s*.57),7)
	g.pod(Vector3(.022*s,.012,.004),Vector3(.008,.008,.008),"ffeab0",Vector3.ZERO,6)
	return g.bake(person,materials,false)

func step(dt:float,speaker:int,mood:String):
	if actors.is_empty():return
	if mood!=previous:
		phase=.0
		if mood=="wait":bitten=false
		if mood=="eat":bitten=true
		previous=mood
	if talking!=speaker:
		talking=speaker
		speaker_since=0.
	speaker_since+=dt
	phase+=dt
	age+=dt
	for j in 2:_perform(j,dt,speaker,mood)

func _pulse(t:float,start:float,up:float,down:float,end:float):
	return smoothstep(start,up,t)*(1.-smoothstep(down,end,t))

func _perform(j:int,dt:float,speaker:int,mood:String):
	var a=actors[j]
	var inward=1.-2.*j
	var n=age+j*1.73+a.index*.13
	var breathe=sin(n*2.3)
	var near=phase-.88*j
	var cycle=fposmod(near,PERIOD) if near>0. else near
	var eating=mood=="eat"
	var reach=_pulse(cycle,.25,1.06,1.23,1.97) if eating else .0
	var chew=_pulse(cycle,1.20,1.43,2.57,2.89) if eating else .0
	var wipe=_pulse(cycle,2.86,3.31,3.83,4.43) if eating else .0
	var laugh=sin(n*5.)
	var taste=_pulse(cycle,.0,.25,.37,.81) if eating else .0
	var talk=float(speaker==j)
	var listen=float(speaker==1-j)
	var warm=1. if mood=="joy" else (.75 if eating and near>1.15 else .15)
	var blend=1.-exp(-dt*7.4)
	turn[j]=lerpf(turn[j],(.92*listen+.56*talk) if not eating else _pulse(cycle,4.35,5.01,6.1,6.98),blend)
	smile[j]=lerpf(smile[j],warm,blend)
	voice[j]=lerpf(voice[j],talk*(1.-maxf(reach,chew))*(1.-smoothstep(2.93,3.42,speaker_since)),blend)
	var look=turn[j]
	if mood=="wait":look+=.46*_pulse(fposmod(n,6.5),.86,1.41,2.48,3.1)
	if mood=="joy":look+=.85*_pulse(fposmod(phase,5.2),.42,.94,2.15,2.84)
	var happy=smile[j]
	a.rotation.y=inward*(.083+.229*look)
	a.rig.set_bone_pose_position(a.hips,Vector3(0,.51,0))
	a._rotate(a.hips,0.)
	var tilt=.046+.072*reach+.032*wipe+.018*breathe+.038*taste
	var nod=sin(n*4.31)*(.018+.027*voice[j])-.02*happy
	var to_partner=(a.scale.x-actors[1-j].scale.x)*.395-.038
	nod+=.087*listen*_pulse(speaker_since,.24,.48,.5,.81)
	nod+=.031*chew*sin(17.41*n-.65)+.089*taste
	a._rotate(a.chest,tilt,.02*inward*look,.016*breathe)
	a._rotate(a.head,.012+.081*reach+nod+to_partner*look+.063*float(mood=="wait"),.263*inward*look+.032*sin(1.4*n),inward*(.024+.045*happy+.03*breathe))
	for k in 2:
		var s=k*2.-1.
		a._rotate(a.legs[k][0],-1.223,.134*s)
		var kick=.095*sin(3.7*n+k*PI) if a.index==9 else .021*breathe
		a._rotate(a.legs[k][1],1.19+kick)
		a._rotate(a.legs[k][2],.096-.5*kick,.051*s)
	var blink=clampf(absf(fposmod(n,3.6)-.22)*13.,.038,1.)
	var shut=_pulse(cycle,1.05,1.21,1.62,1.96) if eating else .0
	var closing=.82*happy*smoothstep(.46,.83,laugh) if mood=="joy" else .0
	var syllable=.51+.32*sin(n*18.)+.16*sin(n*31.)
	var bite=_pulse(cycle,.68,1.04,1.115,1.29) if eating else .0
	var mouth=.054+.71*voice[j]*syllable+.23*happy+.20*closing+.78*bite+chew*(.193*sin(17.41*n)-.129)
	a.joy=happy
	a.accepting=taste
	a.emphasis=.5+.47*voice[j]
	var glance=.026*inward*look-.019*inward*taste
	a._expression(blink*(1.-.915*shut)*(1.-closing),glance,-.005-.017*reach-.015*taste,mouth)
	var head=a.rig.get_bone_pose(a.head)
	var lip=head*Vector3(0.,-.201,.483)
	var chest=a.rig.get_bone_global_pose(a.chest)
	var speck=crumbs[j]
	speck.visible=eating and cycle>1.167 and cycle<3.39
	if speck.visible:
		speck.transform=chest*head*Transform3D(Basis.IDENTITY,Vector3(inward*.108,-.214,.446))
	for k in 2:
		var s=k*2.-1.
		var food=k==j
		var raised=reach if food else wipe
		var rest_height=(.006-a.position.y)/a.scale.x+.119
		var rest_z=.347+(.025*taste if food else 0.)
		if food and bitten:
			rest_height+=.023*(smoothstep(.0,.25,near) if eating else 1.)
			if eating:rest_height+=.036*_pulse(cycle,.1,.52,2.4,2.89)
		var origin=Vector3(s*(.333 if a.broad else .302),0.,rest_z)
		# Lock the low palm to tabletop height through each lean and nod.
		origin.y=(rest_height-(chest*origin).y)/chest.basis.y.y
		var target=lip+Vector3(s*.175,-.177,.008)
		var wave=.045*voice[j]*(1.+sin(n*6.4)) if not food else .0
		origin.y+=wave
		if not food:
			target=lip+Vector3(s*(.153+.051*sin(15.*cycle)),-.132,-.018)
		var wrist=_ik(a,k,origin.lerp(target,raised))
		if food:
			var node=slices[j]
			var crumb=cycle>1.167 or near>=PERIOD or not eating
			var show=bitten and not (eating and near<.0)
			node[0].visible=show and not crumb
			node[1].visible=show and crumb
			if show:
				var held=node[1] if crumb else node[0]
				var size_k=maxf(.001,smoothstep(-.01,.31,near) if eating else 1.)
				var offset=Vector3(-s*.151,.103,.046)
				var at_lip=lip+head.basis*Vector3(.039*s,-.095,.073)
				var relaxed=Basis.from_euler(Vector3(.026,-s*.171,s*(.165+.053*breathe)))
				var tilted=head.basis*Basis.from_euler(Vector3(.068,-s*.035,.076*s))
				held.position=chest*((wrist+offset).lerp(at_lip,pow(raised,3.)))
				held.basis=(chest.basis*relaxed.slerp(tilted,raised)).scaled(Vector3.ONE*size_k)
		else:
			var cloth=linen[j]
			cloth.visible=wipe>.035
			if cloth.visible:
				var pass_x=s*(.071+.044*sin(cycle*15.))
				var at_lip=lip+head.basis*Vector3(pass_x,-.041,.002)
				cloth.position=chest*((wrist+Vector3(-s*.093,.078,.08)).lerp(at_lip,wipe*wipe))
				cloth.rotation=Vector3(1.51,.0,-s*.23)
				cloth.scale=Vector3.ONE*maxf(.01,smoothstep(.03,.4,wipe))

# The arm is solved in chest space. The elbow bends under the wrist and
# out from the tunic, following the two lengths baked into the skin.
func _ik(a,k:int,target:Vector3):
	var chain=a.arms[k]
	var base=a.rig.get_bone_rest(chain[0]).origin
	var delta=target-base
	var d=clampf(delta.length(),.093,.3938)
	var normal=delta.normalized()
	var pole=Vector3((k*2.-1.)*.483,-1.,-.27)
	var offset=(pole-normal*pole.dot(normal)).normalized()
	var length0=.206
	var length1=.188
	var along=(length0*length0-length1*length1+d*d)/(2.*d)
	var p=base+normal*along+offset*sqrt(maxf(0.,length0*length0-along*along))
	var wrist=base+normal*d
	var upper=Quaternion(Vector3.DOWN,(p-base).normalized())
	var lower=Quaternion(Vector3.DOWN,(wrist-p).normalized())
	a.rig.set_bone_pose_rotation(chain[0],upper)
	a.rig.set_bone_pose_rotation(chain[1],upper.inverse()*lower)
	a.rig.set_bone_pose_rotation(chain[2],lower.inverse())
	return wrist
