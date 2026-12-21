extends RefCounted
## Ornaments are assembled from the same local primitives as the cottage.
var r
var weave
var beacon
var fireflies=[]
const WOOD="83462d"
const OAK="bc723d"
const HONEY="df9955"
const MILK="ffeacd"
const BRASS="f5ab45"
const MINT="56c3b3"
const NAVY="235073"
const RED="bd473a"
const LIT="*ffe39a"
const GLOW="*7aeaf8"
func _init(room):
	r=room

func cabinet(a):
	for side in [-1,1]:
		for d in [-1,1]:r.box(a,side*.539,.119,d*.264,.135,.238,.129,WOOD)
	r.box(a,0,.428,0,1.339,.538,.69,WOOD)
	r.box(a,0,.745,0,1.423,.139,.764,HONEY)
	r.box(a,0,.207,0,1.405,.086,.708,OAK)
	for s in [-1,1]:
		r.box(a,s*.322,.466,.339,.61,.406,.07,HONEY)
		for j in 8:r.box(a,s*.322+(j-3.5)*.067,.463,.383,.036,.324,.025,OAK).rotation.z=.081
		r.ball(a,s*.184,.527,.387,.112,.103,.046,BRASS)
	for i in 3:
		r.box(a,-.278,.861+i*.098,0,.547,.098,.405,[RED,NAVY,MINT][i]).rotation.y=(i-1)*.119
		r.box(a,-.278,.86+i*.098,.033,.494,.049,.395,MILK)
	r.tube(a,.296,.94,0,.294,.25,NAVY,1.14)
	r.tube(a,.296,1.062,0,.356,.041,MILK)
	r.tube(a,.296,1.078,0,.299,.023,WOOD)
	for j in 7:
		var d=j*TAU/7.
		var leaf=r.ball(a,.296+.129*cos(d),1.166,.129*sin(d),.117,.281,.127,[MINT,"479f83"][j%2])
		leaf.rotation=Vector3(sin(d)*.88,0,-cos(d)*.88)

func _star(parent,x,y,z,size,color):
	var a=r.group(parent,Vector3(x,y,z))
	for j in 5:
		var v=Vector3(sin(j*TAU/5.),cos(j*TAU/5.),0)
		r.rod(a,v*size*.22,v*size,size*.65,color,.06)
	r.ball(a,0,0,0,size*1.03,size*1.03,size*.53,color)

func display(root,which):
	beacon=null
	fireflies.clear()
	for a in root.get_children():a.free()
	var stand=r.group(root)
	for j in 3:
		var a=j*TAU/3.
		r.rod(stand,Vector3(.257*sin(a),0,.257*cos(a)),Vector3(.17*sin(a),.566,.17*cos(a)),.078,WOOD,1.3)
	r.tube(stand,0,.206,0,.443,.062,OAK)
	r.tube(stand,0,.536,0,.674,.094,HONEY)
	r.tube(stand,0,.598,0,.72,.041,BRASS)
	r.tube(stand,0,.621,0,.679,.034,NAVY)
	match which:
		0:
			r._plant(stand,0,.647,0,.89)
		1:
			r.tube(stand,0,.906,0,.471,.521,MILK,.76)
			r.tube(stand,0,1.171,0,.544,.061,RED)
			r.tube(stand,0,1.316,0,.539,.282,RED,.04)
			r.box(stand,0,.759,.224,.129,.238,.067,NAVY)
			for i in 4:
				var d=i*PI*.5+.67
				var vane=r.group(stand,Vector3(0,1.121,.297))
				vane.rotation.z=d
				r.box(vane,0,.163,0,.032,.318,.038,WOOD)
				r.box(vane,.047,.223,.014,.112,.192,.041,MILK)
				r.box(vane,.047,.293,.032,.106,.043,.014,MINT)
			r.ball(stand,0,1.121,.315,.117,.117,.097,BRASS)
		2:
			# A brass ship on two luminous waves, with silk sails and a guiding star.
			for i in 5:
				r.ball(stand,(i-2)*.119,.693,.102*sin(i*2.),.198,.153,.271,GLOW if i%2 else NAVY)
			r.box(stand,0,.785,0,.562,.121,.296,WOOD)
			r.box(stand,0,.864,0,.662,.068,.339,BRASS)
			r.rod(stand,Vector3(-.041,.84,0),Vector3(-.041,1.568,0),.039,OAK)
			for s in [-1,1]:
				var h=.45 if s==1 else .36
				for i in 10:
					var width=(.321 if s==1 else .222)*(1.-i*.092)
					r._brick(stand,-.041+s*(width*.5+.021),.933+i*h/10.,.053*sin(i*.33),width,h*.101,.082,"*f6932d" if s==1 else "*47bcb3")
			for j in 3:r.ball(stand,(j-1)*.134,.785,.157,.05,.05,.028,LIT)
			_star(stand,-.04,1.552,.029,.163,LIT)
		3:
			r.tube(stand,0,.699,0,.584,.112,NAVY)
			for i in 7:
				var theta=i*TAU/7.
				var v=Vector3(.218*sin(theta),0,.218*cos(theta))
				r.rod(stand,v*.49+Vector3.UP*.728,v*1.264+Vector3.UP*1.032,.088,"ed7c6d",.54)
				r.ball(stand,v.x*1.264,1.045,v.z*1.264,.061,.083,.064,MILK)
			r.ball(stand,0,1.149,0,.391,.391,.391,GLOW)
			r.ball(stand,-.066,1.192,.153,.105,.112,.091,MILK)
	r.batch(stand)
	if which>=2:
		var light=OmniLight3D.new()
		root.add_child(light)
		light.position=Vector3(0,1.328,.316)
		light.light_color=Color("ffb243" if which==2 else "74edff")
		light.omni_range=2.832
		light.light_energy=.88
		light.omni_attenuation=1.36
		beacon=light
		if which==2:
			for j in 5:
				var dot=r.ball(root,0,1.25,0,.04,.04,.04,LIT)
				dot.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				fireflies.append(dot)

func animate(seconds):
	if not is_instance_valid(beacon):return
	beacon.light_energy=.98+.17*sin(seconds*2.14)
	for i in fireflies.size():
		var phase=seconds*.74+i*2.39
		var y=1.311+.326*sin(phase*1.53+i*.31)
		fireflies[i].position=Vector3(.424*sin(phase),y,.325*cos(phase))
		fireflies[i].scale=Vector3.ONE*(.026+.015*sin(phase*4.23))

func lamps(root,which):
	for x in [-2.09,2.09]:
		var a=r.group(root,Vector3(x,2.58,-3.1))
		r.tube(a,0,.307,0,.031,.668,WOOD)
		r.rod(a,Vector3(0,.51,-.56),Vector3(0,.51,0),.071,WOOD)
		match which:
			0:
				r.tube(a,0,0,0,.464,.244,BRASS,.36)
				r.tube(a,0,-.126,0,.477,.047,HONEY)
			1:
				r.tube(a,0,.114,0,.196,.139,BRASS,.62)
				for i in 8:
					var d=i*PI*.25
					r.ball(a,.146*sin(d),-.042,.146*cos(d),.146,.319,.154,MILK).rotation=Vector3(-cos(d)*.61,0,sin(d)*.61)
			2:
				r.ball(a,0,0,0,.468,.46,.468,RED)
				for y in [-.187,-.103,0,.103,.187]:
					r.tube(a,0,y,0,.477-absf(y)*.74,.026,BRASS)
				r.tube(a,0,-.287,0,.075,.225,RED,1.7)
			3:
				r.ball(a,0,0,0,.526,.391,.526,"409598")
				r.tube(a,0,-.071,0,.546,.039,GLOW)
				for j in 5:
					var d=j*TAU/5.
					r.tube(a,.191*cos(d),-.217,.191*sin(d),.033,.293+(j%2)*.115,MINT)
					r.ball(a,.191*cos(d),-.359-(j%2)*.057,.191*sin(d),.068,.079,.068,GLOW)
		r.ball(a,0,-.157,0,.241,.197,.241,HONEY)
		r.gleams.append(r.ball(r,x,2.402,-3.1,.288,.234,.288,GLOW if which==3 else LIT))

func carpet(which):
	if is_instance_valid(weave):weave.free()
	weave=r.group(r,Vector3(.41,0,.59))
	if which==4:return
	var a=weave
	var c=["ca5638","227d83","aa415f","2e4775"][which]
	var trim=["ffac70","a4dfcd","ffc8b8","f7c867"][which]
	r._brick(a,0,.008,0,3.75,.015,2.83,c)
	for s in [-1,1]:
		for inset in [.084,.151]:
			r._brick(a,0,.019,s*(1.414-inset),3.74-2*inset,.006,.037,trim)
			r._brick(a,s*(1.875-inset),.019,0,.033,.006,2.83-2*inset,trim)
		for j in 17:r._brick(a,s*1.916,.013,-1.324+j*.165,.105,.018,.049,MILK)
		for j in 9:r._brick(a,(j-4)*.358,.021,s*.979,.083,.008,.083,trim).rotation.y=.785
	match which:
		0:
			for j in 5:
				for i in 3:r._brick(a,(j-2)*.606,.021+i*.004,0,.404-.135*i,.004,.404-.135*i,[trim,c,trim][i]).rotation.y=.785
		1:
			for j in 3:
				for n in 12:
					var x=(n-5.5)*.255
					var off=(-1 if n%2 else 1)
					r._brick(a,x,.021,(j-1)*.421,.325,.006,.087,trim).rotation.y=.644*off
		2:
			for j in 5:
				var x=(j-2)*.591
				var z=.229*(1 if j%2 else -1)
				for i in 6:
					var t=TAU*i/6.
					r.ball(a,x+sin(t)*.196,.019,z+cos(t)*.196,.164,.012,.278,trim).rotation.y=t
				r.tube(a,x,.026,z,.141,.008,BRASS)
		3:
			for i in 7:
				var x=(i-3)*.462
				var z=sin(1.164*i+.12)*.388
				var radius=.121 if i%2 else .198
				r._brick(a,x,.021,z,radius,.007,radius,trim).rotation.y=.785
				if i<6:r.rod(a,Vector3(x,.018,z),Vector3(x+.462,.018,sin(1.164*(i+1)+.12)*.388),.019,MILK)
	r.batch(a)

func door(a,back):
	# Painted panel door, complete with brass latch and a tiny glazed transom.
	var frame=r.group(a,Vector3(0. if back else -.118,0.,.045 if back else -.304))
	var tint="bb5631" if back else "22756f"
	var panel="db7d49" if back else "3e9690"
	r._brick(frame,0,1.22,-.068,1.625,2.49,.154,"633927")
	for side in [-1,1]:
		r.box(frame,side*.746,1.249,.044,.137,2.5,.145,WOOD)
		r.box(frame,side*.676,1.228,.068,.042,2.43,.064,HONEY)
		r.box(frame,side*.744,.151,.016,.211,.292,.269,OAK)
	r.box(frame,0,2.489,.007,1.744,.177,.284,OAK)
	r.box(frame,0,2.586,.014,1.824,.076,.301,HONEY)
	r._brick(frame,0,1.195,.02,1.29,2.357,.116,tint)
	for sign in [-1,1]:
		r.box(frame,.299*sign,.62,.087,.509,.914,.062,panel)
		r.box(frame,.299*sign,.62,.117,.417,.817,.034,tint)
	r.box(frame,0,1.833,.104,.975,.819,.067,HONEY)
	r.box(frame,0,1.833,.152,.882,.717,.025,"*f6cd86" if back else "*a9ded5")
	for j in [-1,0,1]:r.box(frame,j*.223,1.833,.176,.038,.731,.052,WOOD)
	r.box(frame,0,1.843,.176,.925,.045,.052,WOOD)
	r.box(frame,0,1.36,.142,1.051,.125,.126,OAK)
	r.ball(frame,.452,1.066,.161,.158,.234,.057,WOOD)
	r.ball(frame,.452,1.074,.221,.126,.126,.127,BRASS)
	r.box(frame,0,.042,.18,1.632,.087,.434,HONEY)
	for j in 3:r.box(frame,-.624,.321+j*.726,.13,.063,.156,.043,BRASS)

func tea_table(a):
	for x in [-.817,.817]:
		for z in [-.341,.341]:
			r.box(a,x,.392,z,.147,.719,.135,WOOD)
			r.box(a,x,.108,z,.173,.087,.161,HONEY)
	r.box(a,0,.288,0,1.821,.087,.813,OAK)
	r.box(a,0,.701,0,1.933,.157,.925,WOOD)
	r.box(a,0,.782,0,2.01,.102,.974,HONEY)
	r._brick(a,-.319,.841,.014,.763,.015,.958,"26695f")
	for j in [-1,1]:r._brick(a,-.319+j*.286,.852,.014,.026,.009,.952,"ffce78")
	r.tube(a,-.348,.863,0,.586,.032,WOOD)
	r.ball(a,-.348,1.028,0,.431,.331,.421,"f7e2bc")
	r.tube(a,-.348,1.188,0,.279,.067,"55a597",.84)
	r.ball(a,-.348,1.241,0,.087,.063,.081,BRASS)
	r.rod(a,Vector3(-.209,.996,.035),Vector3(.025,1.12,.05),.09,"f7e2bc")
	for j in 8:
		var t=j*PI/8.
		r.rod(a,Vector3(-.348+.221*cos(t),1.031+.348*sin(t),-.03),Vector3(-.348+.221*cos(t+PI/8.),1.031+.348*sin(t+PI/8.),-.03),.036,WOOD)
	for j in 3:
		r.box(a,.458,.387+.101*j,.08,.53,.087,.38,["538f91","9c4428","e6c788"][j]).rotation.y=.113*j
	r._plant(a,.631,.841,-.24,.529)
