extends "res://studio.gd"

var rotor:Node3D
var sparks=[]
var lights=[]
var puffs=[]
var fixed
var tree_centres=[]

# A tiny eight-sided stone or tack is a fraction of a pixel on phones.
func village_dot(p,x,y,z,w,h,d,col):
	if not compact:return ball(p,x,y,z,w,h,d,col)
	var a=village_part(p,"dot",Vector3(x,y,z),col)
	a.scale=Vector3(w,h,d)
	return a

func garden(x,z,c,size=1.):
	var a=group(fixed,Vector3(x,0,z))
	a.scale*=size
	if compact:
		village_dot(a,0,.201,0,.031,.521,.031,"619036")
	else:
		shape(a,Vector3(0,.2,0),Vector3(.026,.44,.026),"619036",6)
	for s in [-1,1]:
		if compact:
			village_dot(a,s*.067,.12,0,.131,.31,.089,"%79ac37").rotation.z=-s*.68
		else:
			shape(a,Vector3(s*.067,.12,0),Vector3(.105,.26,.08),"%79ac37",-3).rotation.z=-s*.68
	var head=group(a,Vector3(0,.43,0))
	head.rotation.x=randf_range(-.8,.16)
	head.rotation.y=randf_range(-.5,.5)
	if compact:
		village_part(head,"daisy",Vector3.ZERO,c)
		village_dot(head,0,.057,0,.139,.09,.139,"ffb624")
		return
	for i in 6:
		var t=i*PI/3
		shape(head,Vector3(.087*cos(t),.016,.087*sin(t)),Vector3(.154,.075,.098),c,-3).rotation.y=-t
	shape(head,Vector3(0,.06,0),Vector3(.121,.094,.121),"ffb624",-3)

# Curved high points and open troughs are shared by both roof pitches.
# Mesh coordinates are authored in local metres. Right-hand and left-hand
# slopes reuse the very same mesh with the ridge axis reversed.
var village_meshes={}

func village_part(p,key,pos,col):
	var a=MeshInstance3D.new()
	a.mesh=village_meshes[key]
	a.material_override=material(col)
	p.add_child(a)
	a.position=pos
	return a

func village_surface(key,rows):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rows.size()-1:
		var row=rows[j]
		var next=rows[j+1]
		for i in row.size()-1:
			for p in [row[i],next[i],row[i+1],row[i+1],next[i],next[i+1]]:
				st.add_vertex(p)
	st.generate_normals()
	st.index()
	village_meshes[key]=st.commit()

func lathe(key,profile,sides):
	var rows=[]
	for ring in profile:
		var row=[]
		for s in sides+1:
			var angle=s*TAU/sides
			row.append(Vector3(sin(angle)*ring.x,ring.y,cos(angle)*ring.x))
		rows.append(row)
	village_surface(key,rows)

func build_village_meshes():
	if compact:
		lathe("dot",[Vector2(.001,-.5),Vector2(.5,0),Vector2(.001,.5)],5)
		var petals=SurfaceTool.new()
		petals.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 6:
			var axis=Vector3(cos(i*PI/3),0,sin(i*PI/3))
			var side=axis.cross(Vector3.UP)*.051
			var root=axis*.009
			var left=axis*.119-side+Vector3.UP*.026
			var right=axis*.119+side+Vector3.UP*.026
			var tip=axis*.163+Vector3.UP*.047
			for v in [root,left,tip,root,tip,right]:
				petals.set_normal(Vector3.UP)
				petals.add_vertex(v)
		petals.index()
		village_meshes["daisy"]=petals.commit()
	# The narrow waist, thick rolled rim and recessed cavity distinguish a
	# hand thrown vessel from a scaled cylinder.
	lathe("jar",[Vector2(.142,.003),Vector2(.167,.052),Vector2(.177,.104),Vector2(.253,.19),Vector2(.26,.291),Vector2(.244,.348),Vector2(.178,.413),Vector2(.155,.443),Vector2(.17,.461),Vector2(.174,.49),Vector2(.152,.51),Vector2(.138,.50),Vector2(.128,.436)],12 if compact else 18)
	lathe("bowl",[Vector2(.153,.008),Vector2(.193,.066),Vector2(.223,.254),Vector2(.26,.275),Vector2(.262,.319),Vector2(.225,.321),Vector2(.211,.282)],10 if compact else 16)
	# Fold each leaf gently about the central vein and taper both ends.
	var leaf_rows=[]
	for j in 5:
		var u=j/4.
		var w=sin(u*PI)*.23+.001
		var h=sin(u*PI)*.134+.1*u
		leaf_rows.append([Vector3(u,h,-w),Vector3(u,h-.084*sin(u*PI),0),Vector3(u,h,w)])
	village_surface("petal",leaf_rows)
	var tile_rows=[]
	var steps=8 if compact else 14
	for row in [Vector2(.0,.0),Vector2(.36,.044),Vector2(.44,.066),Vector2(.448,.033),Vector2(.437,.002)]:
		var arc=[]
		for j in steps+1:
			var phase=TAU*j/steps
			var h=.064*cos(phase)
			var edge=sin(phase*.5)*row.x*.065
			arc.append(Vector3(row.x+edge,h+row.y,.31*(float(j)/steps-.5)))
		tile_rows.append(arc)
	village_surface("pantile",tile_rows)
	# Curved awning made from a bent canvas surface with a hanging scallop.
	var cover=[]
	for p in [Vector2(-1,2.65),Vector2(-.83,2.52),Vector2(-.31,2.36),Vector2(.5,2.27),Vector2(1.,2.08),Vector2(1.02,1.992),Vector2(1.013,1.88)]:
		var row=[]
		for j in 9:
			row.append(Vector3(.32*(.5-j/8.),p.y-.118*sin(j*PI/8.)*(1. if p.y<1.9 else .24),p.x))
		cover.append(row)
	village_surface("canvas",cover)

func leaf_spray(p,where,reach,col,count=5):
	var a=group(p,where)
	var turn=randf()*TAU
	for i in count:
		var leaf=village_part(a,"petal",Vector3.ZERO,col if i%3 else "^93bb42")
		leaf.scale=Vector3.ONE*reach*randf_range(.67,1.13)
		leaf.rotation=Vector3(randf_range(-.42,.15),turn+i*2.4,randf_range(-.42,.64))

func flower_pot(parent,x,y,z,scale_factor,ceramic,bloom):
	var pot=group(parent,Vector3(x,y,z))
	pot.scale*=scale_factor
	var h=.46 if ceramic else .283
	village_part(pot,"jar" if ceramic else "bowl",Vector3.ZERO,"#f3ead5" if ceramic else "#bc5434")
	if ceramic:
		for yy in [.171,.316,.469]:
			var wide=.517 if yy>.25 else .477
			tube(pot,0,yy,0,.349 if yy>.4 else wide,.025,"34618b")
		for i in 8:
			var t=i*PI/4
			shape(pot,Vector3(sin(t)*.251,.25,cos(t)*.251),Vector3(.079,.115,.078),"34618b",-3)
	tube(pot,0,h,0,.26 if ceramic else .42,.038,"593524")
	leaf_spray(pot,Vector3.UP*h,.414,"^4c9635",6 if compact else 10)
	for i in (3 if compact else 5):
		var tip=Vector3(sin(i*2.4)*.174,h+randf_range(.138,.338),cos(i*2.4)*.174)
		rod(pot,Vector3.UP*h,tip,.013,"447333")
		var flower=group(pot,tip)
		flower.rotation.x=-.4-i*.191
		for j in 5:
			var t=j*TAU/5
			shape(flower,Vector3(.057*sin(t),.015,.057*cos(t)),Vector3(.078,.044,.106),bloom,-3).rotation.y=t
		shape(flower,Vector3.UP*.049,Vector3(.062,.053,.062),"ffcb43",-3)

func tree(x,z,k=1.,fruit=false):
	tree_centres.append(Vector3(x,z,k))
	var a=group(fixed,Vector3(x,-.03,z))
	a.scale*=k
	var bend=Vector3(randf_range(-.18,.19),1.03,.05)
	rod(a,Vector3.UP*.029,bend,.636,"!704329",.7)
	rod(a,bend,Vector3(.14,2.83,-.09),.47,"!754123",.42)
	var c=["^307957","^739c39","^468537","^216c4a"].pick_random()
	if fruit:c="^306e30"
	for i in 5:
		var u=Vector3(sin(i*1.257),0,cos(i*1.257))
		rod(a,Vector3(0,.58,0),u*.61,.35,"!804327",.41)
		var center=u*.88+Vector3.UP*randf_range(2.03,2.56)
		var joint=Vector3.UP*1.42+u*.659
		rod(a,bend,joint,.287,"!79442c",.78)
		rod(a,joint,center,.222,"!79442c",.58)
		shape(a,center,Vector3(1.686,1.643,1.69),c,-3)
		if fruit:
			for j in 3:
				var dir=u.rotated(Vector3.UP,[-.663,.04,.701][j])
				var end=center+dir*.861+Vector3.UP*[-.285,.085,-.196][j]
				var size=[.296,.392,.31][j]
				var b=group(a,end)
				ball(b,0,0,0,size,.928*size,size,"#ff9615" if j%2 else "#ff7a13")
				rod(b,Vector3.UP*.44*size,Vector3(.04,.76*size,.04),.033,"76451f")
				leaf_spray(b,Vector3(.022,.55*size,0),.209,"^56932f",2)
			for j in (9 if compact else 16):
				var yy=-.77+1.65*j/(9 if compact else 16)
				var phi=j*2.4
				var axis=Vector3(sin(phi)*sqrt(1.-yy*yy),yy,cos(phi)*sqrt(1.-yy*yy))
				var tip=center+axis*.797
				leaf_spray(a,tip,.432,"^6ca536" if j%2==0 else "^427e34",4 if compact else 7)
		else:
			for j in (4 if compact else 7):
				var t=j*2.4
				shape(a,center+Vector3(.686*cos(t),.313*sin(t*2.3),.68*sin(t)),Vector3(.582,.507,.656),c,-3)
	ball(a,0,2.985,0,2.293,1.868,2.31,c)
	for i in (10 if compact else 19):
		var t=i*2.4
		var crown=Vector3(.956*cos(t),3.23+.347*sin(t*3.2),.961*sin(t))
		shape(a,crown,Vector3(.721,.562,.681),c,-3)
		if fruit:
			leaf_spray(a,crown+Vector3.UP*.221,.568,"^639a32",4 if compact else 8)
			if i%3==1:
				var fruit_pos=crown+Vector3(cos(t)*.348,.058,sin(t)*.348)
				shape(a,fruit_pos,Vector3(.284,.279,.284),"#ff8b16",-1)
				leaf_spray(a,fruit_pos+.139*Vector3.UP,.162,"^6ca536",2)

func fence(x,z,n,turn=false):
	var a=group(fixed,Vector3(x,0,z))
	if turn:a.rotation.y=-PI/2
	for i in n+1:
		var post=group(a,Vector3(i*1.18,0,0))
		post.rotation.z=randf_range(-.068,.068)
		box(post,0,.4,0,.19,.9,.19,"!95502d")
		box(post,0,.86,0,.205,.06,.205,"!d9985b")
		for h in [.26,.62]:
			village_dot(post,0,h,.102,.05,.05,.03,"55362e")
	for i in n:
		for h in [.26,.62]:
			box(a,i*1.18+.59,h,-.072,1.23,.157,.102,"!be7c42").rotation.z=randf_range(-.047,.047)

func lamp(p,x,y,z):
	var a=group(p,Vector3(x,y,z))
	tube(a,0,.01,0,.205,.31,"*ffb446")
	tube(a,0,.22,0,.35,.161,"32423b",.28)
	tube(a,0,-.174,0,.265,.078,"3e3b33")
	for s in [-1,1]:box(a,.101*s,0,.035,.016,.33,.025,"573d2d")
	var li=OmniLight3D.new()
	add_child(li)
	li.position=a.global_position+Vector3(0,0,.17)
	li.light_color=Color("ffad4a")
	li.omni_range=3.6
	lights.append(li)

func house():
	var a=group(fixed,Vector3(-4,0,-4.07))
	box(a,0,1.08,0,4.38,2.26,3.21,"#ffe6ae")
	for i in 11:
		box(a,i*.39-1.95,.18,1.6,.37,randf_range(.29,.4),.22,"#9c8772")
	for i in 9:
		box(a,2.18,.18,i*.36-1.42,.24,.34,.34,"#90816c")
	for x in [-2.11,2.11,-.75,.75]:
		box(a,x,1.2,1.624,.136,2.1,.17,"!80462d")
	for j in 18:
		shape(a,Vector3(0,2.18+.086*j,0),Vector3(4.43-.24*j,.115,3.22),"!ce8548",0)
	for s in [-1,1]:
		var roof=group(a,Vector3(0,3.91,0))
		roof.rotation.z=-s*.616
		box(roof,s*1.51,-.15,0,3.16,.21,3.84,"!773725")
		for row in 9:
			for i in 13:
				var col=["#af3b22","#cf4925","#dc542b","#b4391d"].pick_random()
				var dist=row*.341
				var tile=village_part(roof,"pantile",Vector3(s*dist,.04+pow(dist/3.,3)*.172,i*.309-1.854),col)
				if s<0:tile.rotation.y=PI
				tile.rotation.z=s*(pow(dist/3.,2)*.14)
		box(roof,s*1.551,-.073,2.006,3.265,.197,.124,"!653721")
		box(roof,s*1.533,.005,2.064,3.298,.049,.096,"!e9a455")
		for j in 11:
			rod(roof,Vector3(s*2.78,.049,j*.364-1.825),Vector3(s*3.14,.107,j*.364-1.825),.103,"!733524")
		var win=group(a,Vector3(s*1.395,1.27,1.67))
		box(win,0,0,0,.975,1.12,.134,"!79452a")
		for j in [-1,1]:
			box(win,j*.569,0,0,.205,.99,.157,"#397974")
			for d in 4:box(win,j*.57,.25-d*.19,.084,.183,.041,.05,"#285a53")
			for k in [-1,1]:
				box(win,j*.197,k*.213,.081,.338,.368,.059,"*ffce73")
		box(win,0,-.63,.156,1.22,.275,.42,"!925134")
		for j in 8:
			leaf_spray(win,Vector3(j*.139-.495,-.502,.257),.193,"^427e34",4)
			var blossom=group(win,Vector3(j*.139-.495,randf_range(-.434,-.261),.34))
			blossom.rotation.x=-randf_range(.7,1.4)
			for n in 5:
				var u=TAU*n/5
				shape(blossom,Vector3(.048*sin(u),0,.048*cos(u)),Vector3(.076,.059,.103),["ed4a33","ffb234","fff7df"][j%3],-3).rotation.y=u
			shape(blossom,Vector3.UP*.044,Vector3(.055,.047,.055),"ffbf44",-3)
		box(win,0,.642,.072,1.477,.139,.37,"!643623")
		box(win,0,.728,.086,1.518,.043,.397,"!a56539")
		for x in [-.472,.472]:
			rod(win,Vector3(x,.369,-.037),Vector3(x,.616,.223),.085,"!80462d")
		lamp(a,s*.787,1.87,1.855)
	for j in 12:
		rod(a,Vector3(0,3.97,j*.348-2.11),Vector3(0,3.97,j*.348-1.75),.275,"#993620")
	for s in [-1,1]:
		box(a,2.181,1.26,s*.74,.127,1,.92,"!703c28")
		for k in [-1,1]:
			box(a,2.25,1.26,s*.74+k*.19,.064,.842,.31,"*ffce73")
	for j in 10:
		box(a,.94,2.69+.135*j,-.74,.58,.142,.53,"#9d4a34" if j%2 else "#b05738")
	box(a,.94,4.08,-.74,.735,.193,.714,"#653934")
	for i in 6:
		puffs.append(ball(self,-3.06,4.23,-4.81,.1,.1,.1,"efe9d1"))
	box(a,0,.826,1.662,1.39,1.54,.17,"!663d2a")
	ball(a,0,1.554,1.663,1.403,1.4,.21,"!663d2a")
	for i in 13:
		var t=i*PI/12.
		var brick=box(a,.717*cos(t),1.514+.717*sin(t),1.793,.18,.176,.154,["#c6a17e","#daba8c","#b68f69"][i%3])
		brick.rotation.z=t
	for s in [-1,1]:
		for j in 6:box(a,s*.704,j*.233+.22,1.767,.162,.22,.166,"#ba9269" if j%2 else "#d8b583")
	for j in range(-3,4):
		var h=1.48+sqrt(.59*.59-pow(j*.166,2))
		box(a,j*.167,h*.5,1.78,.167,h,.115,"#277668" if j%2 else "#2c8076")
	for j in 2:
		box(a,-.422,.544+j*.764,1.856,.241,.066,.05,"402e28")
	ball(a,.38,.944,1.928,.135,.135,.139,"ffb126")
	for z in [1.7,1.795]:
		ball(a,0,2.815,z,.85 if z==1.7 else .61,.85 if z==1.7 else .61,.15,"723521" if z==1.7 else "*ffd786")
	box(a,0,2.81,1.872,.065,.654,.047,"824327")
	box(a,0,2.81,1.872,.626,.065,.047,"824327")
	for s in [-1,1]:
		var brace=Vector3(1.806*s,2.216,1.691)
		rod(a,brace,Vector3(.981*s,2.687,1.691),.115,"!734124")
	for i in 13:
		var t=i*TAU/13
		ball(a,.211*cos(t),1.57+.211*sin(t),1.86,.143,.156,.119,"709638" if i%4 else "ec5d2b")
	for j in 2:
		for i in 4:
			box(a,(i-1.5)*(.48-j*.053),.067+j*.118,2.134-.225*j,.475-j*.053,.142,.432,"#bb9171" if i%2 else "#d2b897")
	for s in [-1,1]:
		flower_pot(a,s*1.127,0,2.161,.882,true,"fff7df" if s>0 else "f25843")
		flower_pot(a,s*1.638,0,2.119,.745,false,"ffac30")
		flower_pot(a,s*2.071,0,1.965,1.17,false,"e94734")
		for j in (4 if compact else 8):
			leaf_spray(a,Vector3(s*2.189,1.822-j*.153,1.818+.044*cos(j)),.297,"^416f2a",4)
	for x in [-.39,.393]:
		ball(a,x,2.237,1.831,.095,.095,.084,"f5bc62")
	box(a,0,2.282,1.809,1.099,.209,.094,"!6f402d")
	for i in 3:
		shape(a,Vector3((i-1)*.218,2.281,1.869),Vector3(.151,.109,.039),"f7c670",-3).rotation.z=.68


func market():
	var a=group(fixed,Vector3(2.83,0,-3.34))
	a.rotation.y=-.17
	box(a,0,.44,0,3.1,.88,1.14,"!834628")
	for j in 13:
		box(a,.234*j-1.404,.45,.592,.228,.859,.074,"!aa6330" if j%2==0 else "!bd733c")
	for s in [-1,1]:
		tube(a,s*1.389,1.021,-.17,.141,2.23,"!744427")
		box(a,0,.45+s*.347,.647,3.17,.122,.1,"!dd9750")
		lamp(a,s*1.37,1.64,.512)
	for i in 11:
		var c="#d95839" if i%2 else "#ffedbf"
		village_part(a,"canvas",Vector3((i-5)*.32,0,0),c)
		rod(a,Vector3((i-5)*.32,2.405,-1),Vector3((i-5)*.32,1.957,1.),.036,"!6d442e")
		village_dot(a,(i-5)*.32,1.849,1.037,.042,.04,.032,"e6a944")
	for s in [-1,1]:
		rod(a,Vector3(s*1.49,1.376,-.155),Vector3(s*1.49,2.012,1.014),.059,"!6d442e")
		flower_pot(a,1.84*s,0,.49,.944,false,"fff7df")
		tube(a,1.491*s,2.441,-.882,.119,.744,"!744427")
		ball(a,1.491*s,2.827,-.882,.18,.18,.18,"e4aa4c")
	for j in 3:
		var crate=group(a,Vector3((j-1)*.89,.948,.119))
		crate.rotation.x=.23
		box(crate,0,.002,0,.864,.184,.86,"!69341e")
		for z in [-.399,.399]:box(crate,0,.141,z,.86,.188,.055,"!eaab60")
		for i in 9:
			var x=(i%3-1)*.26
			var z=(i/3-1)*.246
			ball(crate,x,.227,z,.27,.27,.264,["ec442c","ffb51f","90bc31"][j])
			ball(crate,x+.04,.353,z,.127,.047,.075,"478738").rotation.z=.43
	for i in 11:
		box(a,(i-5)*.29,1.426,-.428,.263,.975,.055,"!a75e31")
	box(a,0,.471,.71,1.201,.448,.086,"31544a")
	for i in 3:
		ball(a,(i-1)*.257,.488,.782,.216,.113,.068,"ffcf56").rotation.z=.65
		ball(a,(i-1)*.257+.075,.551,.793,.07,.094,.056,"98be49")

func make_windmill():
	var mill=group(fixed,Vector3(3.77,1.06,-6.22))
	shape(mill,Vector3(0,1.65,0),Vector3(2.05,3.3,2.05),"f7e5b4",12,.65)
	shape(mill,Vector3(0,3.86,0),Vector3(2.18,1.38,2.18),"97432e",12,.04)
	for s in [-1,1]:
		var frame=group(mill,Vector3.ZERO)
		frame.rotation.y=s*.64
		box(frame,0,1.721,.832,.403,.742,.144,"!543322")
		box(frame,0,1.711,.918,.278,.582,.047,"*ffe29a")
		box(frame,0,1.712,.963,.311,.051,.043,"!673925")
	for i in 3:
		shape(mill,Vector3(0,.35+i*1.35,0),Vector3(2.06-i*.28,.16,2.06-i*.28),"84462f",12)
	rotor=group(self,Vector3(3.77,3.91,-5.11))
	for i in 4:
		var blade=group(rotor,Vector3.ZERO)
		blade.rotation.z=i*PI/2
		shape(blade,Vector3(0,1.08,0),Vector3(.086,2.16,.095),"673922")
		shape(blade,Vector3(.23,1.36,0),Vector3(.4,1.57,.062),"fff2ca")
		for j in 5:
			shape(blade,Vector3(.21,.57+j*.39,.036),Vector3(.46,.036,.025),"9e6036")
	shape(rotor,Vector3.ZERO,Vector3(.43,.43,.43),"b96336",-1)
	batch(rotor)

func world():
	seed(810)
	build_village_meshes()
	fixed=group(self)
	shape(fixed,Vector3(-.75,-.297,.35),Vector3(15.7,.59,15.3),"@8bbc67",0)
	for i in 58:
		var z=randf_range(-7.08,7.95)
		if absf(z+1.25)>1.58:
			shape(fixed,Vector3(7.03+randf_range(-.13,.13),.024,z),Vector3(.47,randf_range(.23,.58),.68),["#848979","#b4af8e"].pick_random(),-3)
	for i in 25:
		var x=-8.22+i*.58
		var slab=shape(fixed,Vector3(x,-.012,-1.28-.101*sin(x*1.54)+randf_range(-.069,.069)),Vector3(randf_range(.63,.731),.084,randf_range(.561,.831)),["#b9a682","#d6b68f","#c4ab87"].pick_random(),7,.951)
		slab.rotation.y=randf_range(-.23,.23)
		for side in [-1,1]:
			var chip=shape(fixed,Vector3(x+randf_range(-.19,.147),-.007,slab.position.z+.428*side),Vector3(randf_range(.192,.37),.044,randf_range(.135,.241)),"#b9a682",7,.92)
			chip.rotation.y=randf_range(-.79,.79)
	for i in 120:
		var x=randf_range(-8,6.8)
		village_dot(fixed,x,.01,-1.22+randf_range(-.57,.57),randf_range(.044,.166),.036,.087,"#b08454" if i%3 else "#e4bc76")
	# Fieldstone retaining wall along the ridge, with a central stone stair.
	for side in [-1,1]:
		for i in (5 if side==1 else 7):
			for j in 3:
				var boulder=box(fixed,side*(1.86+i*1.19+j*.22),.163+j*.38,-5.43-j*.094,1.164,.373,1.37,["#917f68","#9f9579","#9a896f"][(i+j)%3])
				boulder.rotation.y=randf_range(-.081,.081)
			leaf_spray(fixed,Vector3(side*(2.33+i*1.179),1.161,-4.95),.423,"^63923d",6)
	for j in 5:
		var x=7.05+j*.25
		shape(fixed,Vector3(x,.526,-5.122),Vector3(.387,1.114,1.142),"~48a8b2",0)
		shape(fixed,Vector3(x,.525,-4.573),Vector3(.389,1.177,.411),"~48a8b2",8)
		for i in 3:
			shape(fixed,Vector3(x+.046*i,.061,-4.331+randf_range(-.061,.223)),Vector3(.357,.173,.314),"#b3f5e9",-3)
	for j in 7:
		box(fixed,-.06,.059+j*.149,-4.512-j*.284,2.35,.176,.315,"#c4ab87" if j%2 else "#b9a682")
	box(fixed,-.06,.576,-6.731,2.45,.91,1.368,"#b9a682")
	for s in [-1,1]:
		for j in (2 if s==1 else 3):
			tube(fixed,1.287*s,.55+j*.363,-4.517-j*.837,.122,.974,"!75432f")
		rod(fixed,Vector3(s*1.287,.927,-4.457),Vector3(s*1.287,1.676 if s<0 else 1.36,-6.26 if s<0 else -5.33),.091,"!98623d")
	house()
	make_windmill()
	box(fixed,2.998,.43,-6.382,3.96,1.245,1.81,"#ae986a")
	for i in 7:box(fixed,1.22+i*.29,1.043,-6.335,.281,.072,1.41,"#dbb777")
	for z in [-7.065,-5.608]:
		rod(fixed,Vector3(1.14,1.44,z),Vector3(2.88,1.44,z),.073,"!a26e41")
		for x in [1.14,2.86]:tube(fixed,x,1.31,z,.124,.62,"!73412a")
	box(fixed,2.773,1.76,-6.295,.12,1.39,.608,"!74412b")
	ball(fixed,2.692,1.79,-6.08,.09,.09,.09,"ffc75b")
	fence(-6.22,-.31,5,true)
	fence(-6.98,5.76,1)
	fence(-2.86,5.71,7)
	fence(5.74,.17,4,true)
	for side in [-1,1]:
		fence(1.54 if side>0 else -6.26,-5.0,4)
	for side in [-1,1]:
		for i in 3:
			if side<0 or i==2:tree(side*(2.7+2.02*i),-6.88,1.08 if i else .83)
	for pos in [[-7.54,-3.54,1.16],[5.58,-5.31,1.34],[6.72,5.71,1.13],[-6.99,3.86,1.08],[-6.65,7.13,.95],[6.52,-6.86,1.04]]:
		tree(pos[0],pos[1],pos[2],true)
		if pos[0]>4. and pos[1]>2.:
			var cover=group(self,Vector3(pos[0],0.,pos[1]))
			cover.add_to_group("shore_cover")
			var tree_model=fixed.get_child(-1)
			tree_model.reparent(cover,false)
			tree_model.position-=cover.position
			batch(cover)
	for i in 55:
		var x=randf_range(-8,7)
		var z=randf_range(-6.5,8.55)
		if absf(x)<1.5 or absf(x+4.32)<1.47 or z>7.7:continue
		if z< -4.9 or (z>6.75 and (x< -3 or x>4.9)) or (abs(x)>5.99 and z>0):
			for j in 6:
				shape(fixed,Vector3(x+randf_range(-.59,.59),.32,z+randf_range(-.6,.6)),Vector3(.855,randf_range(.73,1.19),.815),["^6fb739","^419242","^97b833"].pick_random(),-3)
	for i in 118:
		var x=randf_range(-8,6.97)
		var z=randf_range(-5.8,8.38)
		if (z< -2. and absf(x)<1.46) or z>7.8 or (z>4.8 and absf(x+4.32)<1.27):continue
		if (z< -2.0 and z> -4.7 and x>1.18 and x<4.782) or abs(z+1.2)<.91 or (x> -5.1 and x<3.89 and z<5.011 and z> -2.53) or (x> -6.1 and x< -1.69 and z< -2.):continue
		var c=["fff7d4","ffca31","f08675","fff6ed","feaf29","c29ae3"].pick_random()
		for j in (2 if compact else 4):
			garden(x+randf_range(-.4,.4),z+randf_range(-.4,.4),c,randf_range(.49,1.12))
	for x in [-3.72,3.7]:
		for j in 12:
			garden(x+randf_range(-.067,.067),-.294+j*.43,["fff0d9","ffb22a"].pick_random(),randf_range(.36,.66))
	for p in [Vector3(-5.52,0,1.35),Vector3(5.42,0,-2.59),Vector3(-6.65,0,2.2)]:
		tube(fixed,p.x,.449,p.z,.715,.89,"!a05c32")
		for i in 8:
			shape(fixed,p+Vector3(.255*sin(i*2.4),.897+.054*cos(i*1.4),.212*cos(i*2.4)),Vector3(.192,.188,.188),"#ff9615",-3)
		leaf_spray(fixed,p+Vector3.UP*.94,.244,"^427e34",6)
		for i in 14:
			ball(fixed,p.x+.342*cos(i*.449),.44,p.z+.342*sin(i*.449),.162,.998,.161,"!bd763e" if i%2 else "!a85b30")
		for h in [.18,.695,.91]:
			tube(fixed,p.x,h,p.z,.862 if h<.9 else .775,.072,"4a4438")
	# Log edging around the kitchen garden
	for j in 18:
		for z in [-.55,4.55]:
			rod(fixed,Vector3(j*.4-3.6,.075,z),Vector3(j*.4-3.2,.075,z),.135,"!90502c" if j%3 else "!a56a36")
	for x in [-3.55,3.55]:
		rod(fixed,Vector3(x,.067,-.55),Vector3(x,.067,4.55),.122,"!884829")
		for z in [-.54,1.98,4.56]:tube(fixed,x,.116,z,.175,.283,"!b57238")
	# A small planted border, mailbox and hand-lettered sign
	var post=group(fixed,Vector3(-1.46,0,-2.072))
	post.rotation.y=.216
	tube(post,0,.51,0,.181,1.011,"!935534")
	box(post,0,.895,0,.69,.104,.746,"!935534")
	box(post,0,1.142,0,.572,.371,.727,"#24746f")
	rod(post,Vector3(0,1.265,-.365),Vector3(0,1.265,.365),.575,"#24746f")
	for i in 12:
		var t=i*PI/12
		rod(post,Vector3(.285*cos(t),1.265+.285*sin(t),.365),Vector3(.285*cos(t+PI/12.),1.265+.285*sin(t+PI/12.),.365),.038,"e6ad57")
	box(post,0,1.299,.367,.384,.056,.042,"422920")
	box(post,0,1.309,.442,.286,.018,.198,"fff2bd").rotation.x=.278
	ball(post,0,1.306,.473,.059,.042,.046,"cd3926")
	box(post,0,1.15,.376,.26,.138,.017,"f5e5ba")
	for s in [-1,1]:
		rod(post,Vector3(0,1.137,.389),Vector3(.125*s,1.215,.389),.012,"d49641")
	box(post,.332,1.453,.121,.038,.535,.042,"dba451")
	for j in 3:
		ball(post,.412+j*.033,1.571+j*.063,.12,.25+j*.073,.093,.056,"e94123").rotation.z=.31
	ball(post,.326,1.278,.132,.089,.089,.102,"dda94f")
	rod(post,Vector3(0,.886,.31),Vector3(0,.682,.31),.028,"e6ad57")
	tube(post,0,.638,.31,.199,.178,"e3a03d",.52)
	ball(post,0,.551,.31,.07,.07,.07,"906436")
	flower_pot(fixed,-1.812,0,-2.013,.67,false,"f65744")
	for x in [-5.77,5.72]:
		tube(fixed,x,.9,-.27,.158,1.822,"!7e452c")
		box(fixed,x,1.79,-.107,.147,.14,.592,"!87482e")
		lamp(fixed,x,1.461,.07)
	batch(fixed)
	grass()
	for i in (19 if compact else 47):
		var a=shape(self,Vector3(randf_range(-8,8),randf_range(.36,3.8),randf_range(-6,6)),Vector3.ONE*randf_range(.012,.046),"*ffe9a3",-3)
		sparks.append(a)

func grass():
	var g=MultiMeshInstance3D.new()
	add_child(g)
	g.multimesh=MultiMesh.new()
	g.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	g.multimesh.use_colors=true
	var mesh=CylinderMesh.new()
	mesh.radial_segments=4
	mesh.top_radius=0
	mesh.bottom_radius=.5
	mesh.height=1
	g.multimesh.mesh=mesh
	var material=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.roughness=1.0
	material.metallic_specular=0.
	g.material_override=material
	g.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.multimesh.instance_count=9050 if compact else 27500
	var n=0
	for i in (1810 if compact else 5500):
		var x=randf_range(-12,12)
		var z=randf_range(-10,10)
		if x< -8.31 or x>6.97 or z< -7.18 or z>7.93 or (z>5.1 and absf(x+4.32)<1.05):continue
		if abs(z+1.25)<.84 or (x>6.95 and x<10.22) or (x> -4.98 and x<3.57 and z<4.66):continue
		for j in 5:
			var h=randf_range(.09,.33)
			var tr=Transform3D(Basis(Vector3.UP,randf()*TAU)*Basis(Vector3.FORWARD,randf_range(-.63,.63))*Basis.from_scale(Vector3(.053,h,.055)),Vector3(x+randf_range(-.13,.13),h*.44,z+randf_range(-.14,.14)))
			g.multimesh.set_instance_transform(n,tr)
			g.multimesh.set_instance_color(n,Color(["65a939","9abd43","498538","549334"].pick_random()))
			n+=1
	g.multimesh.visible_instance_count=n

func breathe(t,dt,night):
	rotor.rotation.z-=dt*.38
	for li in lights:
		li.visible=not compact or night>.17
		li.light_energy=.15+night*2.44
	for a in sparks:
		a.position.y+=dt*.145
		a.position.x+=dt*(.074+.1*sin(t+a.position.z))
		if a.position.y>4:
			a.position.y=.18
			a.position.x=randf_range(-8,8)
	for i in puffs.size():
		var f=fmod(t*.229+i*.16667,1.)
		puffs[i].position=Vector3(-3.06+f*f*2.,4.28+f*2.33,-4.81)
		puffs[i].scale=Vector3.ONE*(.035+.451*sin(PI*f))

var lane_colors={}
func lane_batch(root):
	if root!=fixed and root!=rotor and not root.is_in_group("shore_cover"):return
	for part in root.get_children():
		if not part is MultiMeshInstance3D:continue
		var old=part.material_override
		if not old is StandardMaterial3D or old.albedo_texture:continue
		if not lane_colors.has(old):
			var mat=ShaderMaterial.new()
			mat.shader=preload("res://lane_paint.gdshader")
			mat.set_shader_parameter("paint",old.albedo_color)
			if old.emission_enabled:mat.set_shader_parameter("glow",old.emission_energy_multiplier)
			mat.set_shader_parameter("palette",old.vertex_color_use_as_albedo)
			lane_colors[old]=mat
		part.material_override=lane_colors[old]

func batch(root):
	if compact and (root==fixed or root==rotor or root.is_in_group("shore_cover")):
		batch_tinted(root)
		return
	super.batch(root)
	lane_batch(root)

# Share mobile tint batches across the farm and the outlying districts.
var palette:StandardMaterial3D
func batch_tinted(root):
	if palette==null:
		palette=StandardMaterial3D.new()
		palette.vertex_color_use_as_albedo=true
		palette.vertex_color_is_srgb=true
		palette.roughness=.86
		palette.metallic_specular=.22
	var parts={}
	collect(root,Transform3D.IDENTITY,parts)
	for child in root.get_children():child.free()
	var queues={}
	for k in parts:
		var paint=k[1]
		var col=Color.WHITE
		if paint is StandardMaterial3D and not paint.emission_enabled and not paint.albedo_texture and not paint.vertex_color_use_as_albedo:
			col=paint.albedo_color
			paint=palette
		var key=[k[0],paint]
		if not queues.has(key):queues[key]=[]
		for xf in parts[k]:queues[key].append([xf,col])
	for key in queues:
		var a=MultiMeshInstance3D.new()
		var mesh=MultiMesh.new()
		mesh.mesh=key[0]
		mesh.transform_format=MultiMesh.TRANSFORM_3D
		mesh.use_colors=key[1]==palette
		mesh.instance_count=queues[key].size()
		for i in queues[key].size():
			mesh.set_instance_transform(i,queues[key][i][0])
			if mesh.use_colors:mesh.set_instance_color(i,queues[key][i][1])
		a.material_override=key[1]
		a.multimesh=mesh
		if mesh.mesh==village_meshes["dot"] or mesh.mesh==village_meshes["petal"] or mesh.mesh==village_meshes["daisy"]:
			a.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(a)
	lane_batch(root)

