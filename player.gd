extends "res://scenery.gd"

# Humanoid axes are Y up, +Z forward. Bind pose dimensions in metres.
var hero=Node3D.new()
var body=Node3D.new()
var avatar_gender="女"
const Tailoring=preload("res://wardrobe_parts.gd")
var outfit={}
var _garments={}
var pilot=Skeleton3D.new()
var pelvis:int
var chest:int
var head:int
var eyes=[]
var arms=[]
var legs=[]
var curls=[]
var busy=0.
var stride=0.
var fx=[]
var hoe
var can
var tool=-1
var dst=Vector3.ZERO
var _gait=0.
var _brake=0.
var boot_contact=false
var _work_at=Vector3.ZERO
var _hit_pending=false
var _field_fx
var _tool_socket=BoneAttachment3D.new()
const SKIN="ffbd89"
const HAIR="61301e"
const DENIM="356581"
const BOOT="884122"
const IVORY="fff0cd"
const BRASS="ffbe4f"
const ACT_TIME=.63

func farmer():
	add_child(hero)
	hero.add_child(body)
	_create_farmer_skin()
	_work_tools()
	hero.position=Vector3(-.284,.019,-1.127)
	body.rotation.y=.37
	dst=hero.position
	motion(0.,0.,false)

func apply_outfit(config):
	outfit=Tailoring.normalize(config,avatar_gender)
	if not is_instance_valid(pilot) or pilot.get_parent()==null:return
	if _garments==outfit:return
	# Preserve the navigation node, its destination, tool attachment and
	# animation state when the number of hair bones changes.
	pilot.remove_child(_tool_socket)
	body.remove_child(pilot)
	pilot.queue_free()
	pilot=Skeleton3D.new()
	legs.clear()
	arms.clear()
	eyes.clear()
	curls.clear()
	_create_farmer_skin()
	pilot.add_child(_tool_socket)
	_tool_socket.bone_idx=arms[1][2]
	motion(0.,0.,false)

var walker_skin
var under_leaves
func trace_walker(needed):
	if not is_instance_valid(walker_skin):return
	if needed and not under_leaves:
		under_leaves=ShaderMaterial.new()
		under_leaves.shader=preload("res://below_leaves.gdshader")
	if (walker_skin.material_overlay!=null)!=needed:
		walker_skin.material_overlay=under_leaves if needed else null

func _create_farmer_skin():
	body.add_child(pilot)
	pilot.name="FarmerRig"
	_garments=Tailoring.normalize(outfit,avatar_gender)
	var tailor=preload("res://rig_mesh.gd").new(pilot,compact)
	tailor.paint=Tailoring.palette(_garments)
	tailor.rouge=Color(tailor.paint["ffbd89"]).lerp(Color("de4e39"),.67)
	var young_man=_garments.body==1
	pelvis=tailor.joint("Pelvis",-1,Vector3(0,.512,0))
	tailor.oval(0,.02,0,.48,.25,.364,DENIM,0,0,0,15)
	for i in 2:_farmer_leg(tailor,i,young_man)
	chest=tailor.joint("Spine",pelvis,Vector3(0,.058,0))
	_farmer_suit(tailor,young_man)
	for i in 2:_farmer_arm(tailor,i)
	head=tailor.joint("Head",chest,Vector3(0,.891,.016))
	_farmer_face(tailor,young_man)
	tailor.idx=head
	Tailoring.glasses(tailor,_garments.specs)
	match _garments.hat:
		0:_farmer_hat(tailor,false)
		1:_farmer_hat(tailor,true)
		2:Tailoring.beret(tailor)
		3:Tailoring.garland(tailor)
	walker_skin=tailor.finish()
	if get("story") is Dictionary:preload("res://ribbon_flower.gd").wear(self)

func _farmer_leg(g,i,male):
	var side=i*2-1
	var suffix="_L" if i==1 else "_R"
	var thigh=g.joint("Thigh"+suffix,pelvis,Vector3(side*.129,0,0))
	var denim="416985" if male else DENIM
	g.turn(Vector3.ZERO,[[-.253,0],[-.236,.094],[-.179,.119],[-.075,.128],[.013,.116],[.044,0]],denim,Vector3(1,1,1.12),Vector3.ZERO,12,.37)
	var calf=g.joint("Shin"+suffix,thigh,Vector3(0,-.21,.013))
	g.turn(Vector3.ZERO,[[-.115,0],[-.098,.093],[-.047,.105],[0,.117],[.05,.119],[.087,.09],[.094,0]],"5587a1",Vector3.ONE,Vector3.ZERO,12,.52)
	g.turn(Vector3.ZERO,[[-.059,0],[-.052,.109],[-.038,.117],[.005,.119],[.012,.115],[.016,0]],"81b1bf",Vector3.ONE,Vector3.ZERO,12,.49)
	g.turn(Vector3.ZERO,[[-.193,0],[-.177,.096],[-.135,.109],[-.067,.105],[-.061,.106],[-.058,0]],BOOT,Vector3(1,1,1.06),Vector3.ZERO,12)
	g.turn(Vector3.ZERO,[[-.127,.103],[-.119,.112],[-.094,.113],[-.088,.101]],"b8662d",Vector3.ONE,Vector3.ZERO,12)
	g.oval(.104*side,-.107,-.005,.042,.045,.071,BRASS,0,0,0,7)
	var ankle=g.joint("Boot"+suffix,calf,Vector3(0,-.196,-.018))
	g.turn(Vector3(0,0,.053),[[-.104,0],[-.104,.106],[-.095,.121],[-.067,.123],[-.061,.104],[-.059,0]],"512b20",Vector3(1,1,1.53),Vector3.ZERO,14)
	g.turn(Vector3(0,0,.053),[[-.066,0],[-.068,.117],[-.055,.123],[-.042,.123],[-.039,.11],[-.038,0]],"df9e50",Vector3(1,1,1.51),Vector3.ZERO,14)
	g.turn(Vector3(0,0,.051),[[-.041,0],[-.052,.113],[-.016,.124],[.026,.117],[.059,.082],[.075,0]],"a3562a",Vector3(1,1,1.48),Vector3(.072,0,0),14)
	g.oval(0,.003,.157,.186,.078,.139,"ad5e2d",0,.212,0,9)
	legs.append([thigh,calf,ankle])

func _farmer_suit(g,male):
	var denim="31576c" if male else DENIM
	g.turn(Vector3.ZERO,[[.045,0],[.056,.221],[.178,.219],[.262,.259],[.329,.249],[.407,.173],[.453,.129],[.454,0]],IVORY,Vector3(1,1,.829),Vector3.ZERO,18,.04)
	g.turn(Vector3.ZERO,[[-.129,0],[-.118,.187],[-.093,.235],[-.04,.248],[.073,.243],[.131,.231],[.139,.217]],denim,Vector3(1,1,.844),Vector3.ZERO,18,.71)
	# Denim bib, pocket and brass rivets.
	g.turn(Vector3(0,0,.163),[[.031,0],[.089,.201],[.168,.189],[.285,.18],[.289,.175],[.289,0]],"3a7497",Vector3(1,1,.308),Vector3.ZERO,15)
	g.turn(Vector3(0,0,.213),[[.104,0],[.12,.057],[.146,.091],[.208,.099],[.213,.099],[.216,0]],"528bb0",Vector3(1,1,.19),Vector3.ZERO,12)
	g.oval(0,.206,.228,.185,.018,.01,"99c0ce",0,0,0,8)
	for s in [-1,1]:
		g.oval(s*.147,.327,.13,.078,.236,.08,"397090",-s*.226,-.59,0,13)
		g.oval(s*.14,.268,.203,.051,.052,.027,"6e422c")
		g.oval(s*.14,.272,.22,.043,.044,.021,BRASS)
		if not compact:
			for j in 4:g.oval(s*.08,.136+j*.017,.226,.006,.011,.006,"dfcb91",0,0,0,6)
		g.oval(s*.177,.288,-.141,.068,.32,.079,"693925",s*.153,.23,0,10)
	g.oval(0,.219,-.237,.437,.432,.23,"8a432c",0,0,0,14)
	g.oval(0,.283,-.278,.427,.254,.192,"b86630",0,0,0,14)
	g.oval(0,.217,-.372,.071,.09,.022,BRASS)
	g.oval(0,.461,.015,.247,.222,.243,SKIN,0,0,0,14)
	g.oval(0,.398,.009,.457,.148,.41,"fdf4de",0,0,0,16)
	if male:
		g.oval(0,.432,.016,.534,.143,.474,"c33822",0,0,0,18)
		g.oval(-.144,.36,.183,.21,.121,.137,"f05a28",.48)
		g.oval(-.241,.298,.136,.114,.227,.076,"d73d23",-.51)
	else:
		for s in [-1,1]:g.oval(.101*s,.38,.152,.205,.149,.105,"fff8dc",s*.53,0,0,11)

func _farmer_arm(g,i):
	var side=i*2-1
	var suffix="_L" if i==1 else "_R"
	var upper=g.joint("Shoulder"+suffix,chest,Vector3(.232*side,.316,0))
	g.turn(Vector3.ZERO,[[-.234,0],[-.218,.084],[-.164,.105],[-.106,.12],[-.037,.117],[.011,.102],[.044,.073],[.067,.042],[.074,0]],IVORY,Vector3(1,1,1.044),Vector3.ZERO,13,.32)
	g.turn(Vector3.ZERO,[[-.203,.087],[-.193,.105],[-.144,.117],[-.134,.11]],"efc687",Vector3.ONE,Vector3.ZERO,13)
	g.turn(Vector3.ZERO,[[-.199,.097],[-.19,.111],[-.171,.116],[-.16,.113]],"fff7dc",Vector3.ONE,Vector3.ZERO,13)
	var elbow=g.joint("Elbow"+suffix,upper,Vector3(0,-.212,0))
	g.oval(0,-.058,0,.154,.257,.165,SKIN,0,0,0,11,.48)
	var hand=g.joint("Hand"+suffix,elbow,Vector3(0,-.186,0))
	g.oval(0,-.008,.023,.161,.194,.172,SKIN,0,0,0,12)
	g.oval(-side*.046,.025,.091,.083,.097,.079,SKIN,0,0,0,9)
	arms.append([upper,elbow,hand])

func _farmer_face(g,male):
	# Lower jaw tapers to a soft chin. Hair contours and eyes sit proud
	# of the face so the profile and expression read at grazing angles.
	var face_start=g.vertex.size()
	g.turn(Vector3(0,0,.033),[[-.442,0],[-.422,.155],[-.367,.286],[-.287,.388],[-.188,.47],[-.14,.489],[-.076,.508],[.027,.512],[.153,.477],[.257,.409],[.349,.267],[.421,0]],SKIN,Vector3(1,1,.938),Vector3.ZERO,40)
	g.face_tint(face_start)
	var hair="49241a" if male else HAIR
	g.oval(0,.082,-.104,1.102,.969,1.018,hair,0,0,0,29)
	for i in 9:
		var angle=(i-4)*.248
		var arc=sin(angle)
		var sweep=.028*sin(i*4.61)
		g.oval(.465*arc,-.044+sweep,-.101-.446*cos(angle),.225,.393,.153,hair,-arc*.186,.158,-angle,13)
	for s in [-1,1]:
		g.oval(.485*s,-.066,.051,.176,.208,.136,SKIN,0,0,0,12)
		g.oval(.516*s,-.065,.11,.09,.12,.039,"ee8d62")
		g.oval(s*.461,.062,.207,.148,.36,.176,hair,-s*.173,0,0,12)
		for j in 3:
			g.oval(s*(.27+j*.031),-.124-.019*(j%2),.421-.025*j,.016,.016,.015,"ac5433",0,0,s*.566,6)
		g.oval(s*.185,.119,.466,.139,.035,.034,hair,-s*.133,0,s*.426,12)
		for j in 3:
			g.oval(s*(.202+j*.136),.257-j*.011,.46-.069*j-.039*j*j,.227,.222+j*.069,.152,hair,s*.48,0,s*.46,13)
		if male:
			for j in 3:
				g.oval(s*(.371+j*.063),-.134+.077*j,-.218+j*.062,.246,.271,.197,hair,-s*.38,0,0,11)
		else:
			g.oval(.473*s,-.157,.112,.051,.063,.048,"fff2ab")
	g.oval(.012,.277,.448,.32,.268,.194,hair,.68,0,0,14)
	for j in 3:
		var x=-.056+j*.041
		g.oval(x,.266+j*.013,.539+j*.004,.027,.07-.008*j,.012,"784129",-.55,-.03,-.17+.11*j,10)
	g.oval(0,-.093,.507,.078,.054,.052,"ed8c55",0,0,0,11)
	g.smile()
	for i in 2:
		var s=i*2-1
		var suffix="_L" if i==1 else "_R"
		var eye=g.joint("Blink"+suffix,head,Vector3(.194*s,-.016,.475))
		var yaw=s*.406
		g.oval(0,.005,.002,.167,.198,.046,"492419",s*.106,0,yaw,19)
		g.oval(.004*s,-.006,.011,.157,.183,.047,"fff5d6",0,0,yaw,20)
		g.oval(.007*s,.003,.026,.132,.167,.043,"502416",0,0,yaw,20)
		g.oval(.014*s,-.031,.042,.101,.09,.027,"b15a29",0,0,yaw,15)
		g.oval(.018*s,.006,.051,.087,.119,.026,"281714",0,0,yaw,16)
		g.oval(.018*s-.018,.038,.062+.008*s,.044,.047,.019,"fffef4",0,0,yaw,13)
		g.oval(.019*s+.013,-.026,.064,.019,.024,.012,"ffe2b2",0,0,yaw,9)
		eyes.append(eye)
		if not male:
			var braid=g.joint("Braid"+suffix,head,Vector3(.416*s,-.144,-.209))
			for j in 4:
				g.oval((.037*j+.024*(j%2))*s,-j*.081,0,.265-.03*j,.218,.25-.024*j,hair,(.37 if j%2 else -.41)*s,0,0,11)
			g.oval(.124*s,-.332,0,.193,.071,.201,"d93523",.22*s)
			g.oval(.15*s,-.409,0,.132,.177,.143,hair,s*.386)
			curls.append(braid)

func _farmer_hat(g,male):
	g.idx=head
	var p=Vector3(.022,.354,-.032)
	var a=Vector3(-.092,.014,-.035 if male else .048)
	if male:
		g.turn(p,[[-.056,0],[-.05,.506],[-.032,.574],[0,.587],[.083,.563],[.166,.513],[.234,.432],[.305,.297],[.336,.184],[.361,0]],"236558",Vector3(1,1,1.042),a,26)
		g.turn(p,[[-.046,.533],[-.038,.583],[.003,.594],[.016,.58]],"154b44",Vector3(1,1,1.042),a,26)
		g.oval(.022,.417,.523,.951,.099,.592,"18463e",-.035,-.136,0,24)
		g.oval(.023,.442,.523,.939,.072,.602,"2f7964",-.035,-.136,0,24)
		g.oval(.007,.563,.499,.237,.18,.061,"eeb763",-.035,-.077,0,13)
		g.oval(.007,.56,.513,.204,.145,.058,"ffedc0",-.035,-.077,0,13)
		g.oval(-.007,.553,.543,.078,.107,.03,"ed7630",-.43,0,0,11)
		g.oval(.032,.598,.528,.058,.031,.03,"497434",.39)
		g.oval(.014,.711,-.071,.106,.071,.11,"bf6f2a")
		for side in [-1,1]:
			for j in 3:
				g.oval(.561*side,.37,.194-.118*j,.057,.042,.046,BRASS,0,0,0,7)
	else:
		g.turn(p,[[-.089,0],[-.06,.517],[-.017,.69],[.009,.801],[.033,.821],[.05,.809],[.05,.768],[.027,.698],[.023,.592],[.078,.582],[.147,.574],[.244,.527],[.318,.455],[.357,.338],[.367,0]],"e7a647",Vector3.ONE,a,34)
		g.turn(p,[[.006,.79],[.01,.816],[.027,.828],[.05,.818],[.058,.791]],"ffcd69",Vector3.ONE,a,33)
		for i in 4:
			var y=.245+.025*i
			var r=.528-.024*i
			g.turn(p,[[y-.011,r-.025],[y,r+.009],[y+.013,r]],"f9bd55",Vector3.ONE,a,28)
		g.turn(p,[[.025,.583],[.034,.61],[.047,.61],[.169,.579],[.186,.56]],"c43e1d",Vector3.ONE,a,36)
		g.turn(p,[[.141,.577],[.148,.591],[.159,.586],[.162,.573]],"f46d27",Vector3.ONE,a,34)
		for j in 2:
			var u=.58+j*2.
			g.oval(.379+.146*cos(u),.497+.116*sin(u),.455-.106*cos(u),.139,.275,.09,"557825",u-PI*.5,.032,.695,10)
		for i in 10:
			var u=i*TAU/10
			g.oval(.386+.079*cos(u),.543+.085*sin(u),.477-.066*cos(u),.131,.081,.067,"fff8d9",u,0,.714,10)
		g.oval(.41,.544,.514,.099,.096,.099,"f8a927",0,0,0,12)
		g.oval(-.557,.479,.23,.248,.179,.139,"cf3d17",.37,0,-.63,11)
		g.oval(-.603,.41,.146,.148,.196,.118,"ea531d",.67,0,-.41,10)
		g.oval(-.682,.307,.061,.125,.338,.044,"d34520",-.498,0,-.356,10)
		g.oval(-.599,.412,.234,.133,.136,.111,"ff8532")

func _work_tools():
	pilot.add_child(_tool_socket)
	_tool_socket.bone_idx=arms[1][2]
	hoe=group(_tool_socket,Vector3(0,-.01,.026))
	rod(hoe,Vector3(0,0,-.184),Vector3(0,0,.564),.053,"aa582e")
	rod(hoe,Vector3(0,0,-.188),Vector3(0,0,-.087),.059,"61371d")
	rod(hoe,Vector3(0,0,.423),Vector3(0,0,.534),.071,"e9984a")
	box(hoe,0,-.103,.507,.235,.211,.064,"435159")
	box(hoe,0,-.199,.502,.246,.043,.061,"a9c7cb")
	can=group(_tool_socket,Vector3(0,0,.036))
	tube(can,0,-.194,0,.314,.243,"277f79",.901)
	tube(can,0,-.071,0,.314,.028,"6bc0aa")
	tube(can,0,-.303,0,.327,.026,"6bc0aa")
	tube(can,0,-.158,0,.321,.019,"e8b355")
	for s in [-1,1]:
		rod(can,Vector3(0,-.086,.126*s),Vector3(0,.013,.085*s),.032,"427369")
	rod(can,Vector3(0,.013,-.091),Vector3(0,.013,.091),.039,"aa6028")
	rod(can,Vector3(0,-.238,.076),Vector3(0,-.058,.401),.095,"348c86",.56)
	rod(can,Vector3(0,-.096,.354),Vector3(0,-.045,.431),.059,"d69a42",2.21)
	hoe.visible=false
	can.visible=false

func work_fx(where,state,item=""):
	busy=ACT_TIME
	tool=state
	_work_at=where
	_hit_pending=state==2 and item.is_empty()
	hoe.visible=false
	can.visible=false
	if not _hit_pending:
		if _field_fx==null:_field_fx=preload("res://harvest_catch.gd").new()
		_field_fx.start(self,where,item)
	elif _field_fx!=null:
		_field_fx.stop()

func _impact():
	# Loose collectibles in the village use their own pickup, without a crop.
	for i in (6 if compact else 11):
		var start=_work_at+Vector3(0,.175,0)
		var velocity=Vector3(randf_range(-1.,1.),randf_range(1.14,2.87),randf_range(-1.,1.))
		var b=shape(self,start,Vector3.ONE*randf_range(.035,.081),"ffb82b",-3)
		fx.append([b,velocity])

func _pose(bone:int,x:float,y:float=0.,z:float=0.):
	pilot.set_bone_pose_rotation(bone,Quaternion.from_euler(Vector3(x,y,z)))

func motion(dt,t,running,travel_m=-1.):
	for i in range(fx.size()-1,-1,-1):
		var f=fx[i]
		f[1].y-=dt*9.4
		f[0].position+=f[1]*dt
		if f[0].position.y<.069:
			f[0].queue_free()
			fx.remove_at(i)
	busy=maxf(0.,busy-dt)
	var phase=1.-busy/ACT_TIME
	if phase>=.47 and _hit_pending:
		_hit_pending=false
		_impact()
	if busy<=0.:
		hoe.visible=false
		can.visible=false
	var effort=sin(phase*PI)
	var dip=effort*effort
	var working=_field_fx!=null and _field_fx.active
	if working:
		_field_fx.face(self,phase,running)
		if _field_fx.moving:
			effort=0.
			dip=0.
		elif tool==2:
			# Squat first, then straighten up as the fruit comes down.
			dip=sin(PI*minf(1.,phase/.73))
			dip*=dip
	# Shorter steps at low stick pressure. Only advance on actual ground travel.
	# Preview rigs and the dungeon can still run in place.
	var walking=running and (busy<=.018 or working)
	var measured=travel_m>=0.
	var speed=clampf(travel_m/maxf(dt,.00001)/4.65,0.,1.) if measured else 1.
	var length_factor=lerpf(.38,1.,sqrt(speed)) if walking else 0.
	var prior=_gait
	_gait=move_toward(_gait,length_factor,dt*(8.2 if walking else 6.8))
	_brake=move_toward(_brake,0.,dt*4.6)
	if not walking and prior>0.:_brake=minf(1.,_brake+prior-_gait)
	var old_phase=stride
	if not measured:stride+=dt*15.*_gait
	elif walking:stride+=travel_m*(15./4.65)/length_factor
	# At each extremum the swinging boot straightens, taking the weight.
	boot_contact=walking and measured and floori(stride/PI+.5)>floori(old_phase/PI+.5)
	var wave=sin(stride)*_gait
	var breath=sin(t*3.15)
	var blink=clampf(abs(fmod(t+1.11,3.764)-.155)*12.,.049,1.)
	for eye in eyes:pilot.set_bone_pose_scale(eye,Vector3(1.,blink,1.))
	# Translate the root to keep the supporting sole on the ground;
	# motion in XZ remains authoritative on the navigation parent.
	var crouch=.072*dip
	pilot.set_bone_pose_position(pelvis,Vector3(.022*wave,.512+(.026-.088*pow(sin(stride),2))*_gait-crouch,.002))
	_pose(pelvis,0.,-.114*wave,.033*wave)
	pilot.set_bone_pose_position(chest,Vector3(0,.058+.006*breath,0))
	var lean=.142*_gait+.386*dip+.089*_brake*(1.-effort)
	_pose(chest,lean,.226*wave,.022*sin(t*1.713)-.058*wave)
	_pose(head,-.291-.046*_brake-.061*_gait+.367*dip,.066*cos(t*1.46)-.068*wave,.031*sin(t*1.83)+.046*wave)
	for i in 2:
		var side=i*2-1
		var swing=wave*side
		var lift=maxf(0.,-side*cos(stride))*_gait
		# A forward swing bends the knee late and the ankle compensates.
		var thigh=.632*swing-.332*lift-.593*dip
		var shin=.845*lift+dip*1.168
		_pose(legs[i][0],thigh,.095*side,.018*side)
		_pose(legs[i][1],shin)
		_pose(legs[i][2],-thigh-shin+.372*lift,.036*side)
		var work=effort*((1.018 if can.visible or hoe.visible else .448) if i==1 else .51)
		_pose(arms[i][0],-.548*swing-.09-.034*breath-work,-side*.075,side*(.18+.03*breath+.077*absf(wave)))
		_pose(arms[i][1],-.155-.113*_gait-.056*breath-.184*effort)
		_pose(arms[i][2],.068+.11*work)
		if i<curls.size():_pose(curls[i],.15*wave-.14*effort+.05*cos(3.*t),0.,side*(.173+.108*absf(wave)))
	if _field_fx!=null and not _field_fx.drops.is_empty():_field_fx.tick(dt)
	if working:_field_fx.animate(self,phase,effort,dip)

# Lower the pelvis with the cosine of the knee bend. Keep each boot level
# and let both hands hang out over the knees when listening to a bird.
func listen_by_brook(amount):
	var a=.98*smoothstep(0.,1.,amount)
	var drop=.407*(1.-cos(a))
	pilot.set_bone_pose_position(pelvis,Vector3(0.,.512-drop,-.046*a))
	_pose(chest,.368*a,0.,.024*sin(stride))
	_pose(head,-.291+.339*a,.033*sin(stride),.093*a)
	for i in 2:
		var side=2*i-1
		_pose(legs[i][0],-a,.096*side,.125*a*side)
		_pose(legs[i][1],2.*a)
		_pose(legs[i][2],-a,.096*side)
		_pose(arms[i][0],-.115-.31*a,.068*side,.232*side)
		_pose(arms[i][1],-.16-.55*a)
		_pose(arms[i][2],.23*a)
