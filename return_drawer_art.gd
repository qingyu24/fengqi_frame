extends "res://boat_stub_art.gd"
## Hand-made inlays, folded delivery returns and a light table. Bake the
## cabinet joinery, metal fittings and wood grain once for the whole visit.
const DEEP=Color("123a35")
const MILK=Color("ffedca")
const SUN=Color("ffcc77")
const PINE=Color("236354")
const PALE=Color("b6e0c2")
const BRICK=Color("ac3e29")
const TRACKS=["石阶","水尺","芦荡","灯亭","木桥"]
const TILTS=[.075,.045,.108,-.106,-.122]
const TINT=["226153","326879","726633","785077","95482b"]
const DUST="""
void fragment(){
	vec2 p=UV*vec2(1280.,800.);
	float grain=dots(floor(p));
	float x=p.x+.56*p.y;
	float cloud=.58+.42*sin(.003*x);
	float area=(1.-smoothstep(546.,626.,p.y))*smoothstep(85.,120.,p.y);
	float shade=.047+.053*grain+.12*smoothstep(.61,1.15,length((p-vec2(494.,322.))/vec2(805.,414.)));
	float warm=clamp(cloud*.85-(p.y-240.)/960.,.0,1.);
	float glow=1.-smoothstep(.34,.98,abs((x-448.)/241.));
	float band=.056*glow+warm*.016;
	vec3 color=mix(vec3(.14,.044,.035),vec3(1.,.79,.34),warm);
	COLOR=vec4(color,(shade+band)*area);
}
"""
const BRASS=["603519","9e5826","cc8d44","f7cc73"]
var _amend=false
var _halo
var _soft
var _radio
var _board

func setup(owner,amend):
	_amend=amend
	_halo=_radial(.08)
	_soft=_radial(.92)
	_radio=_radial(.58)
	_board=SubViewport.new()
	_board.size=Vector2i(1280,800)
	_board.disable_3d=true
	_board.render_target_update_mode=SubViewport.UPDATE_ONCE
	_board.handle_input_locally=false
	owner.add_child(_board)
	var texture=ColorRect.new()
	texture.size=owner.size
	texture.material=mat(TABLE)
	texture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_board.add_child(texture)
	var bg=Control.new()
	bg.size=owner.size
	bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	bg.draw.connect(_backdrop.bind(bg))
	_board.add_child(bg)
	var surface=TextureRect.new()
	surface.size=owner.size
	surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
	surface.texture=_board.get_texture()
	owner.add_child(surface)

func light(owner):
	var sun=ColorRect.new()
	sun.size=owner.size
	sun.material=mat(DUST)
	sun.mouse_filter=Control.MOUSE_FILTER_IGNORE
	owner.add_child(sun)
	
func _radial(f):
	var t=GradientTexture2D.new()
	t.gradient=Gradient.new()
	t.gradient.offsets=PackedFloat32Array([f,1.])
	t.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	t.fill=GradientTexture2D.FILL_RADIAL
	t.fill_from=Vector2(.5,.5)
	t.fill_to=Vector2(1.,.5)
	return t

func begin(n):c=n
func end():c=null
func oval(x,y,w,h,col,softness=1):
	c.draw_texture_rect([_halo,_soft,_radio][softness],Rect2(x-w,y-h,2.*w,2.*h),false,Color(col))
func _pose(p=Vector2.ZERO,a=0.,f=1.):c.draw_set_transform(p,a,Vector2.ONE*f)
func _screw(x,y,a=.36):
	oval(x,y+2,7.6,8,"4f2e1a")
	oval(x,y,6.5,6.4,"e8a452")
	oval(x-1,y-2,4,3,"f6d488")
	line(x-cos(a)*4.,y-sin(a)*4.,x+cos(a)*4.,y+sin(a)*4.,"784223",2.5)
func _dash(x,y,w,col,length=6.,stride=14.,thickness=1.5):
	for i in int(w/stride):
		box(x+stride*i,y,length,thickness,col)
func _shadow(x,y,w,h,r=4.,k=1.):
	for j in [16.,10.,6.,3.]:box(x-j*.35+3.,y-j*.37+j*.52+3.,w+j,h+j,Color(.12,.05,.02,.154*k),r+j*.33)
func _wood(x,y,w,h,base,seed_value):
	box(x,y,w,h,base,9)
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_value
	for j in 142:
		var a=rng.randf_range(x+4,x+w*.88)
		var b=rng.randf_range(a+12,x+w-4)
		var depth=rng.randf_range(y+9,y+h-10)
		var line_points=PackedVector2Array()
		for i in 13:
			var u=lerpf(a,b,float(i)/12.)
			var fold=exp(-pow((u-x-w*.17)/62.,2.))
			var wave=sin(u*.015+depth*.03)*2.65+sin(u*.026+depth*.01)*.8
			line_points.append(Vector2(u,depth+wave+fold*5.*cos(depth*.08)))
		c.draw_polyline(line_points,Color("ffbb5217" if j%3 else "4f1f152b"),rng.randf_range(.65,3.2),true)

func _twig(x,y,size_,a):
	_pose(Vector2(x,y),a,size_)
	for j in 4:
		var stem=Vector2(22*j-32.,-75.-24.*sin(j*1.4))
		line(0,0,stem.x,stem.y,"d8a656",2.)
		line(stem.x,stem.y,stem.x*1.162,stem.y-12,"e6bd70",6.)
	for j in [-1,1]:
		poly([0,0,j*56,-63,j*22,-23],"bb7931")
		poly([0,0,j*28,-68,j*8,-26],"efc568")
	_pose()
func _bracket(x,y,s,d):
	for n in [0,1]:
		var w=7 if n==0 else 2
		var col="dea950" if n==0 else "fff09b"
		line(x,y,x+s*38,y,col,w)
		line(x,y,x,y+d*34,col,w)
	poly([x,y,x+s*32,y,x,y+d*29],"c08438")
	_screw(x+s*10,y+d*9)
func _book():
	_shadow(762,99,451,485,18.)
	box(762,107,451,483,"092d28",17)
	box(762,100,451,482,"27574a",16)
	for j in [0,1,2,3,4,5]:
		box(780+j*1.55,110+j*1.3,409,464,"bc894d" if j%2 else "f0ce8e",6)
	box(795,109,398,458,"f6e4b9",6)
	box(799,109,18,458,"e6c999",2)
	box(819,109,4,458,"e3cc9e")
	box(824,109,3,458,"ffefc9")
	for i in 9:
		var y=140+48*i
		oval(807,y,8.,7.,"9e7245")
		oval(807,y,6.,6.,"3d3524")
		box(773,y-4,37,9,"c38335",4)
		box(771,y-6,38,5,"f3bf6e",2)
		box(772,y-6,32,1,"ffec9b",1)
		oval(779,y-2,4,4,"efd077")
	label(841,146,"下湾船户簿",27,DEEP,false,true)
	box(840,173,333,2,"856543")
	box(840,178,333,1,"bc8953")
	for i in 5:
		var y=216+74*i
		box(838,y-28,338,58,"eed5a6" if i%2==0 else "f2ddb0",8)
		_pose(Vector2(870,y),0.)
		seal(i,.357,true,Color(TINT[i]))
		arc(0,0,28,0,PI,TINT[i],1.5)
		label(0,10,str(i+1),15,TINT[i])
		_pose()
		label(907,y,NAMES[i],24,TINT[i],false,true)
		if i<4:_dash(846,y+36,328,"c09663")
	var rng=RandomNumberGenerator.new()
	rng.seed=8129
	for j in 900:
		oval(rng.randf_range(827,1184),rng.randf_range(116,563),rng.randf_range(.31,1.8),rng.randf_range(.25,1.15),"8f452517")
	poly([1157,566,1193,530,1193,567],"b78547")
	poly([1156,566,1156,530,1193,530],"ead3a8")
	line(1156,566,1193,530,"fff5d1",2)

func _backdrop(n):
	begin(n)
	oval(78,18,826,807,"ffa64546",0)
	oval(1190,782,720,753,"0b312944",0)
	if _amend:_light_table()
	else:
		_shadow(59,100,676,490,17)
		box(58,108,677,486,"3f2518",15)
		_wood(59,99,675,485,"884421",267)
		_wood(68,108,656,467,"bd7439",735)
		box(79,117,632,455,"512915",8)
		box(90,123,612,445,"351d15",7)
		_wood(103,139,586,418,"78401e",451)
		for i in 6:box(104,146+i*59,585,3,"4a261777")
		for x in [120,674]:
			box(x,153,7,367,"3c2418")
			box(x+1,154,3,364,"dba64b")
		for i in 2:
			line(93,138+i*4,699,138+i*4,"472515",3.)
		for i in 2:
			var xx=74+645*i
			_bracket(xx,111,1-i*2,1)
			_bracket(xx,574,1-i*2,-1)
		_underneath()
		_book()
		_twigs()
	_twine()
	end()

func _underneath():
	_pose(Vector2(397,277),-.039)
	_shadow(-232,-107,465,218,3.)
	box(-232,-108,465,218,"f4d6a2",1)
	for side in [-1,1]:
		for j in 15:oval(side*233,j*14-95,4,4,"713e22")
	c.draw_rect(Rect2(-219,-97,438,195),Color("be743b"),false,1.8)
	box(-213,-91,424,29,"9f4931")
	label(0,-77,"旧 年    /    汛 后 补 件",19,"ffe7b5")
	label(-106,-30,"镇公所收讫",22,DEEP)
	label(106,-30,"最后补报",22,DEEP)
	line(0,-54,0,83,"d4aa73",1.5)
	label(-106,30,"9 日",44,BRICK,true,true)
	label(106,30,"12 日",44,DEEP,true,true)
	_dash(-178,76,367,"d69c64",7.,14.)
	_pose()
func _twigs():
	for k in range(3):
		_pose(Vector2(15+k*16,592),-.07*k)
		line(0,0,-26,-256+22*k,"d2a044",2.7)
		poly([0,0,-58,-160,-19,-101],"456b4b")
		poly([0,0,48,-123,12,-90],"668751")
		poly([0,0,-27,-215,-4,-163],"7d954f")
		line(-23,-223+22*k,-27,-271+22*k,"d2a26b",11.)
		_pose()
func _twine():
	for i in range(7):
		arc(1322,330,62+i*8.7,1.62,4.8,"864726",8.)
		arc(1322,328,62+i*8.7,1.62,4.8,"d49c51",5.)
		arc(1322,327,62+i*8.7,1.62,4.8,"e5b865",1.7)
	if not _amend:
		# The loose end is tucked below the register.
		for i in [0,2]:
			arc(1285,497,67,2.44,4.53,"8c4f23" if i==0 else "efb66d",5.-i)
func _light_table():
	_shadow(55,96,1157,491,18.)
	box(55,104,1157,490,"4a2816",20)
	_wood(56,97,1155,484,"a8602e",1211)
	_wood(68,109,1132,461,"c17d46",1533)
	box(88,126,1088,429,"492918",21)
	box(95,132,1073,415,"17443d",17)
	c.draw_rect(Rect2(109,147,1045,382),Color("dfb66c"),false,2.3)
	for s in [-1,1]:
		var x=634+s*557
		_bracket(x,118,-s,1)
		_bracket(x,563,-s,-1)
		_screw(x,329)
	_wood(989,136,170,406,"844a2a",147)
	oval(1077,283,64,89,"281810a2",0)
	oval(1077,314,72,46,"5d331e")
	oval(1077,311,68,44,"d3934b")
	oval(1077,309,62,37,"452d1f")
	oval(1077,308,59,34,"9c3326")
	oval(1081,309,50,28,"c34c38")
	for i in 3:
		oval(1069+14*i,314-11*i,39,12,"87332030")
	box(998,368,150,38,"552c1b",4)
	label(1073,387,"镇公所用印",19,SUN)
	for i in range(21):
		line(999+i*7,435,999+i*7,447 if i%5==0 else 442,"d99145",1.7)

func _thumb(x,y,f,col):
	_pose(Vector2(x,y),-.34,f)
	var ink=Color(col)
	for j in 7:
		var radius=2+j*2.23
		arc(0,-4,radius,-.51*PI-.42*PI+j*.005,PI*.07,ink,1.36)
		arc(0,6,radius,.04*PI,.92*PI,ink,1.45)
		line(-radius,-3,-radius,5,ink,1.52)
		if j!=4:line(radius,-3,radius,6,ink,1.48)
	_pose()

func _fold(x,y,col):
	poly([x,y,x-18,y,x,y-18],"bd8351")
	poly([x,y-18,x-18,y-18,x-18,y],col)

func ticket(i,p,ang,f,lifted=false):
	_pose(p,ang,f)
	_shadow(-90,-55,181,111,3.,1.27 if lifted else .91)
	box(-91,-56,182,112,"f7e2b0",4)
	box(-87,-52,173,4,TINT[i])
	box(-87,47,173,2,TINT[i])
	for j in 7:
		oval(-90,-40+13*j,3.,3.,"965932")
	label(-74,-19,"退  件",21,TINT[i],false,true)
	_dash(-77,1,151,"9f7045")
	label(-74,23,TRACKS[i],19,UMBER,false)
	_pose(p+Vector2(52,-16).rotated(ang)*f,ang,f)
	seal(i,.306,true,Color(TINT[i]))
	arc(0,0,24,0,PI,TINT[i],1.7)
	label(0,9,"退",14,TINT[i])
	_pose(p,ang,f)
	for j in 3:line(9+j*9,16,13+j*9,36,"b59061",1.)
	if i==2:
		poly([-23,35,-1,12,-14,31],"889553")
		poly([-23,35,-25,16,-21,29],"586d38")
	elif i==4:
		oval(-19,33,2.8,2.8,"8c563a")
		oval(-10,31,2.2,2.2,"8c563a")
	elif i==1:
		for j in 5:
			box(-22,16+j*5,13 if j%2 else 8,1.65,"8c563a")

	_fold(91,56,"ffe9be")
	_pose()
	var center=p+Vector2(57,26).rotated(ang)*f
	if i==0:_thumb(center.x-6*f,center.y+3*f,f*.53,"c747284d")
	_thumb(center.x,center.y,f*.64,"aa4228b8")

func _handle(t,y):
	oval(400,y+10,156,67,"441a0cd7",0)
	box(334,y-55,132,44,"562b19",5)
	box(335,y-58,130,44,"cc8c44",5)
	box(344,y-53,112,32,"ffdf9c",2)
	label(400,y-38,"旧 年 退 件",18,"6a381c")
	for x in [-1,1]:
		oval(400+x*99,y,27,27,"492719")
		oval(400+x*99,y-2,25,25,"b57136")
		oval(400+x*99-2,y-4,19,19,"e2ab53")
		oval(400+x*99-1,y-3,12,12,"703815")
		_screw(400+x*99-1,y-5)
		for i in 4:
			line(400+x*99,y+i*1.2,400+x*76,y+26+i*2,BRASS[i],12.-i*2.)
	for i in 4:
		box(316,y+21+i*1.15,168,24.-4*i,BRASS[i],9.)
	line(330,y+26,469,y+26,"ffe795",3.)
	for side in [-1,1]:
		_screw(400+side*280,y)
		if t.phase=="closed":
			for i in 2:
				var a=side*183+400
				var b=y-28+22*i+6.*sin(t._t*4.)
				line(a-15,b,a,b+15,"ffe592",4.)
				line(a,b+15,a+15,b,"ffe592",4.)

func _front_wood(t,y):
	_shadow(88,y,616,151,10.)
	box(86,y,620,149,"68361d",10)
	box(89,y,614,142,"bd6730",10)
	box(92,y+4,608,131,"d18c4b",8)
	box(96,y+8,600,123,"a5592b",7)
	line(91,y+3,701,y+3,"f7bc66",3)
	for i in 13:
		var x=117.+14.*sin(i*8.)
		var u=y+15.+8.2*i
		line(x,u,684.,u+sin(i*20.)*5,"edb86a22" if i%3 else "7b3c1c2c",1.5)
	_handle(t,y+76.)

func drawer(t,v,kick,ink):
	for i in 5:
		var x=1050.
		var y=216.+74.*i
		var h=i in t.found
		if h and t._fly[i]>.62:
			box(x-69,y-28,195,53,"fdf0cb",6)
			if ink and t.choice==0:
				box(x-69,y-28,195,53,Color(.99,.54,.16,ink*.12),6)
			label(x-28,y,TRACKS[i],20,TINT[i])
			line(x+8,y-14,x+8,y+14,"dcb77d",1.6)
			label(x+45,y,"收讫",19,BRICK)
			_thumb(x+99,y,.98,BRICK)
		else:
			if t.pending>=0 and t._keys and t._cursor==i:
				box(x-69,y-28,195,53,"ffefbc",6)
				c.draw_rect(Rect2(x-69,y-28,195,53),Color("e89436"),false,3.)
			_dash(x-49,y+3,161,"a97f50",10.,18.)
	label(1118,146,"%d / 5"%t.found.size(),24,BRICK,false,true)
	if t.choice==0 and ink>0.:
		for i in 5:
			var pct=clampf(ink*5.-i,0.,1.)
			if pct>0.:arc(1149,216+74*i,27,-1.4,-1.4+TAU*pct,BRICK,2.6)
	elif t.choice==1 and ink>0.:
		for i in 2:
			var pct=clampf(ink*2.-i,0.,1.)
			if pct>0.:arc(291+212*i,312-8*i,52,-1.1,-1.1+TAU*pct,"b43521",3.7)
	if v>0.:
		for i in 5:
			if i in t.found or t._index==i:continue
			if (t.pending==i or t._hover=="slip"+str(i) or t.pending<0 and t._keys and t.POS[t._cursor]==i) and t.phase=="find":
				_pose(t.slip(i),TILTS[i])
				box(-97,-63,194,125,"ffe886",7)
				_pose()
			ticket(i,t.slip(i),TILTS[i],1.)
			if t._keys and t.pending<0:
				oval(t.slip(i).x-83,t.slip(i).y-53,16,16,DEEP)
				label(t.slip(i).x-83,t.slip(i).y-53,str(t.POS.find(i)+1),19,MILK)
	var y=138+v*285+sin(kick*27.)*kick*18.
	if y<417.:
		box(90,y+127,610,573.-y-127.,"6a351e",7.)
		for j in 2:
			var cover=y+150.+130.*j
			if cover>566:break
			var h=minf(124.,566.-cover)
			box(95,cover,603,h,"8b4725" if j==0 else "7a3e21",5.)
			line(100,cover+3,693,cover+3,"d8974a",3)
			if h>98.:
				for s in [-1,1]:
					_twig(411+s*200,cover+87,.61,1.04*s)
				box(326,cover+34,148,57,"592b19",7)
				box(331,cover+35,138,49,"c58e45",6)
				box(341,cover+42,118,35,"f5d89c",3)
				label(400,cover+60,"答 复 稿" if j else "来 函 副 本",20,UMBER)
				for x in [306,498]:_screw(x,cover+59)
	_front_wood(t,y)


func _village(i,x,y,lit):
	_pose(Vector2(x,y),0.,1.)
	var lake="257e78" if lit else "847455"
	var pale="c1dec0" if lit else "ceb485"
	var clay="ae4930" if lit else "977754"
	var ink="234644" if lit else "765840"
	var sun="ffca65" if lit else "dcb780"
	oval(0,4,66,63,"c2a277")
	oval(0,2,65,63,pale)
	oval(0,2,56,54,"f6db98" if lit else "e5ca95")
	oval(23,-18,17,17,sun)
	arc(0,2,62.5,-3.05,-.06,ink,1.9)
	match i:
		0:
			for s in [-1,1]:
				box(s*37-8,-29,16,48,ink)
				box(s*37-11,-35,22,11,clay,2)
				box(s*37-6,-17,5,28,pale)
			box(-48,-30,96,8,ink)
			box(-4,-50,8,32,ink)
			box(-17,-51,34,7,clay,2)
			box(-25,-17,50,22,clay,1.)
			for j in 5:box(-21+j*9,-17,2.5,22,"692f21")
			for j in 2:box(-26,-14+j*11,52,3,"e9ae60")
			poly([-51,13,-18,13,0,20,15,13,51,13,42,35,25,47,0,51,-31,42,-45,29],lake)
			for j in 5:
				arc(-40+20*j,12.,13.,.48,2.61,MILK,3.)
		1:
			box(-30,-12,61,35,ink)
			box(-27,-13,54,35,clay)
			poly([-47,-13,-31,-18,-18,-37,15,-37,28,-19,45,-13],ink)
			box(-8,-6,16,24,ink)
			for dx in [-17,17]:box(dx-5,-6,10,10,sun)
			poly([-54,11,52,11,45,31,25,46,6,52,-18,48,-39,35,-49,23],lake)
			for j in 5:
				arc(-40+j*20,7,12.,.47,2.6,MILK,3.)
				line(-23.+7.*j,23.+3.*j,-4.+9.*j,23.+3.*j,MILK,1.5)
		2:
			_pose(Vector2(x,y),-.18)
			box(-28,-34,59,79,ink,4)
			box(-26,-36,58,77,MILK,4)
			box(-20,-27,47,9,clay)
			for j in 5:box(-18,-11+j*8,36-j*2,2,ink)
			poly([8,20,19,-14,35,-32,45,-37,44,-11,37,3,18,21],lake)
			line(0,37,36,-24,ink,2.5)
			_pose(Vector2(x,y))
			box(-39,7,29,27,ink,4)
			box(-36,0,22,10,lake,2)
			box(-28,10,7,15,lake,3)
		3:
			_pose(Vector2(x,y),.129)
			box(-45,-23,88,60,ink,4)
			box(-43,-22,86,55,MILK,2)
			poly([-44,-21,44,-21,0,12],clay)
			poly([-44,-21,44,-21,0,8],"ecc081")
			line(-40,31,-10,6,"cc8652",1.7)
			line(41,31,11,6,"cc8652",1.7)
			oval(0,8,10,10,clay)
			_pose(Vector2(x,y))
			arc(-17,-13,26,-2.9,2.3,clay,2.3)
			for j in 3:line(3,-26+6*j,29,-26+6*j,clay,1.6)
	_pose()
func _imprint(x,y,k):
	_pose(Vector2(x,y),-.118,k)
	var red="ae3924"
	c.draw_rect(Rect2(-49,-49,98,98),Color(red),false,4.)
	c.draw_rect(Rect2(-43,-43,86,86),Color(red),false,1.6)
	for i in 4:label(-20+40*(i%2),-21+42*int(i/2),["风","栖","公","所"][i],31,red,true,true)
	for j in range(9):
		line(33.*sin(j*1.744),-46+11*j,31.*sin(j*1.744)+3.,-47+11*j,"ffe7b089",1.3)
	_pose()

func _seal(x,y,s,down):
	_pose(Vector2(x,y),-.027,s)
	oval(4,21,82,86,"4d2e1c97",0)
	_shadow(-49,-39,102,107,4.)
	box(-50,-41,103,106,"702c18",9)
	box(-54,-48,108,108,"ab3d23",9)
	box(-54,-53,108,108,"e48d46",8)
	box(-49,-48,98,99,"9e3821",6)
	box(-44,-44,88,89,"c6532a",5)
	for dx in [-37,37]:
		for dy in [-37,37]:
			oval(dx,dy,4.4,4.4,"efb856")
	oval(1,1,38,39,"773219")
	oval(1,-6,36,38,"a84d1a")
	oval(1,-10,36,37,"efa23c")
	oval(0,-13,29,33,"a84121")
	oval(0,-21,32,33,"cb5028")
	oval(0,-32,29,26,"e97336")
	oval(-11,-37,11,11,"ffbb55",2)
	oval(0,-68,17,12,"ae4018")
	oval(-1,-71,14,13,"ef9a3d")
	oval(-4,-76,8,4,"ffd977")
	_pose()
	if down:
		oval(x,y+4.,75,75,"ffb9512b",0)
func letter(t,k,pos,ink,kick,hold):
	var lit=k>=.86 or ink>0.
	var glow=t.LAMP.lerp(t.MARK,k)
	_shadow(135,138,839,414,8.)
	box(131,143,841,412,"e4be7e",7)
	box(128,140,843,414,"f8e5bb" if lit else "ead0a1",6)
	box(130,145,840,38,"f3d197",4)
	oval(952,220,244,206,"8756203d",0)
	for i in 41:oval(141+i*20,139,4.8,5.2,"67431d")
	for x in [151,948]:
		line(x,158,x,535,"ca9652",1.7)
		line(x+4,158,x+4,535,"ddb26b",1.)
	_dash(159,207,786,"b68047",7.,11.)
	_dash(159,423,786,"b68047",7.,11.)
	label(172,175,"补报更正稿",29,DEEP,false,true)
	label(695,175,"下湾旧园    /    底联",20,UMBER,false)
	for y in [191.,516.]:
		for j in 4:
			var x=176.+7.*j
			line(x,y-4,x+2,y+5,"b4884e",1.35)
	box(510,210,7,204,"c2a66e2b")
	box(517,210,3,204,"fef3cd6b")
	if k>0. and not lit:
		box(glow.x,211,951-glow.x if glow.x<950 else 0,210,"fff3c781")
		oval(glow.x,318,98,260,"fff092b4",0)
	var yshift=sin(kick*28.)*kick*12.
	for i in 4:
		var x=258.+191.*i
		var reveal=lit or glow.x<=x+18.
		if i:line(x-96,225,x-96,406,"bb9155",1.3)
		_village(i,x,313.+yshift,reveal)
		label(x,394,["开内闸","窑墙进水","登记报表","退件送到"][i],23,DEEP if reveal else UMBER,true,reveal)
		if reveal:
			var text=["18:16","18:21","当晚稍后","次日九号"][i]
			box(x-73,216,147,36,BRICK if i==1 else DEEP,8)
			label(x,234,text,23,MILK,true,true)
		else:
			for j in 6:
				box(x-56,222+j*4,99+16*sin(i*4.+j*2.33),4,"b59765" if j%2 else "caaf7b",1.)
	if lit:
		label(271,459,"补录下湾住家船五户",26,DEEP,false,true)
		label(272,505,"内闸开启后五分钟，海水漫上窑墙。",20,UMBER,false)
		if ink==0.:
			var s=1.95*sin(t._t*4.)
			c.draw_rect(Rect2(763.-s,436.-s,112.+2*s,112.+2*s),Color("ac3e29"),false,2.5)
			label(819,492,"用印",23,BRICK,true)
		else:_imprint(819,489.+yshift,1.)
	else:
		label(547,486,"旧报表上，开闸与进水写在同一格。",22,UMBER,true)
		if k<.033:
			arc(183,473,38,0,TAU,DEEP,2.3)
			line(158,473,210,473,DEEP,2.4)
			line(183,449,183,497,DEEP,2.4)
	# The brass slider casts warm light through the carbon sheet.
	if not lit:
		var h=smoothstep(.028,.14,k)
		if h>.01:
			box(glow.x-12,449-241*h,26,241*h,"583721",7)
			box(glow.x-9,448-239*h,18,239*h,"f7b748",5)
			box(glow.x-5,447-234*h,10,234*h,"fffbd4",4)
		for i in [0,1,2]:
			var x=glow.x-73-i*19-5.*cos(t._t*4)
			if x>180. and k<.13:
				line(x+7,460,x-5,473,DEEP,4.)
				line(x-5,473,x+7,486,DEEP,4.)
	oval(glow.x,glow.y,91,88,"ffca5d73",0)
	oval(glow.x,glow.y+8,52,51,"532918")
	oval(glow.x,glow.y,51,50,"d89e47")
	oval(glow.x,glow.y-2,46,46,"815833")
	oval(glow.x,glow.y-3,40,40,"21544c")
	oval(glow.x,glow.y-4,34,34,"e7983c")
	oval(glow.x,glow.y-5,29,29,"ffef99")
	oval(glow.x,glow.y-5,23,23,"fffbd4",2)
	oval(glow.x-8,glow.y-13,10,9,"ffffff",0)
	_seal(pos.x,pos.y,1.+(.062 if hold else 0.)-kick,hold)

func _button(r,s,hot=false,important=true,px=23):
	box(r.position.x,r.position.y+5,r.size.x,r.size.y,"0f29259a",21)
	var bg=("ffe4a3" if hot else SUN) if important else ("3b7863" if hot else "26584f")
	box(r.position.x,r.position.y,r.size.x,r.size.y,bg,21)
	label(r.get_center().x,r.get_center().y,s,px,DEEP if important else MILK,true,important)
func header(t):
	box(54,20,980,66,"123a35f6",23)
	_button(t.EXIT,"收起" if t.review else "先离开",t._hover=="exit",false)
	label(90,52,"镇公所",28,MILK,false,true)
	line(209,35,209,67,"a2ba91",1.4)
	label(239,52,"档案室   /   底联" if t.amend else "档案室   /   旧退件",24,SUN,false)
	var left="原件未改动" if t.review else ("更正稿" if t.amend else "下湾旧园")
	label(717,52,left,21,PALE,false)
	if t.review:label(881,52,"第 %d 日"%t.day,20,MILK,false)
	elif t.amend:label(879,52,"已用印" if t.phase=="done" else ("待用印" if t.phase in ["seal","pressing"] else "待查"),21,MILK,false)
	else:
		for i in 5:
			oval(867+29*i,52,9.3,9.3,SUN if i in t.found else "a4b99a")
			if i in t.found:
				line(863+29*i,52,867+29*i,55,DEEP,1.9)
				line(867+29*i,55,872+29*i,48,DEEP,1.9)
func panel(t):
	box(52,619,1177,150,"271e13a3",29)
	box(52,611,1177,150,DEEP,29)
	var text=""
	var tip=""
	var button=""
	match t.phase:
		"closed","opening":
			text="钥匙转得动。抽屉像是被纸卡住了。"
			tip="按空格或向下键拉开抽屉。" if t._keys else "握住铜把手往下拉，也能轻点打开。"
			button="拉开抽屉" if t.phase=="closed" else ""
		"find","filing":
			text="底下压着退单，先把它们抽出来。"
			if t._last>=0:text=t.TEXT[t._last]
			tip="按 1 到 5 选单，再按右页行号。" if t._keys else "先点退单，再点右页对应的船记。也能直接拖过去。"
			if t.pending>=0:
				text=t.REG.memory(t.game,t.pending)
				tip=t.map_name+"   /   "+TRACKS[t.pending]+"边的住户，船记是哪一个？"
				if t.REG.seen(t.game,t.pending) or t._warn_time>0.:tip+="    你认得这枚印，是"+NAMES[t.pending]+"号。"
		"compare":
			text="五家人都按过手印。"
			tip="按 1 对手印，按 2 圈日期。" if t._keys else "划过五枚手印，或圈一圈日期。"
			_button(Rect2(700,651,237,85),"核对手印",t._hover=="print",false)
			_button(Rect2(959,651,237,85),"圈出日期",t._hover=="date")
		"lamp","lighting":
			text="同一格里，底下好像还压着一行字。"
			tip="按空格或向左键，把灯拉到左端。" if t._keys else "把右下的铜灯拉到左边十字，透过底联看钟点。"
			button="透光核对" if t.phase=="lamp" else ""
		"seal","pressing":
			text="内闸先开。隔了五分钟，窑墙才进水。"
			tip="按空格，把朱印盖进红框。" if t._keys else "将右边的朱印拖到红框里。"
			button="盖印" if t.phase=="seal" else ""
		"study","done":
			if t.amend:
				text="更正稿盖好章了。"
				tip="报表原件还在。照底联改正的这张，附在前面。"
			else:
				text="九日收讫，十二日截止。点右页任一行看档案。"
				tip="五个手印都在。那三天，我没把抽屉打开。" if t.choice==0 else "还剩三天。我一直跟自己说，明天再报也来得及。"
			if t.phase=="done":button="合上手账" if t.review else ("拿起更正稿" if t.amend else "收好退单")
	if t._warn_time>0.:text=t._warning
	if t.detail>=0:
		text=t.TEXT[t.detail]
		tip="点另一行换户，再点同一行收回。"
	var px=27
	while px>17 and FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>800:px-=1
	label(94,666,text,px,MILK,false,true)
	label(94,718,tip,22,PALE,false)
	if button:_button(t.NEXT,button,t._hover=="next")

func archive(t,i):
	var tint=Color(TINT[i])
	_pose()
	_shadow(87,118,616,452,17.)
	box(87,115,616,454,"f6dfad",17)
	box(99,127,592,430,"fff2cd",10)
	box(112,140,566,78,tint,9)
	label(138,178,NAMES[i]+"号    /    "+TRACKS[i],29,MILK,false,true)
	label(603,178,"归档  %02d"%[t.found.find(i)+1],20,MILK,true)
	_pose(Vector2(210,313))
	for top in [true,false]:seal(i,.84,top,tint)
	_pose()
	label(315,266,t.map_name+"    ·    旧泊位",22,DEEP,false,true)
	label(315,309,"九日收讫    /    十二日截止",22,UMBER,false)
	var ferry=t.game.story.get("ferry",{})
	var r=ferry.get("replies",{}).get(NAMES[i],{})
	var note="尚未拜访" if not t.REG.seen(t.game,i) else "曾靠船拜访"
	if r:note="第 %d 天收到谢笺"%int(r.day)
	label(315,351,note,21,BRICK,false)
	_dash(131,397,524,UMBER)
	var line=t.REG.memory(t.game,i)
	var px=22
	while px>15 and FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>525:px-=1
	label(132,442,line,px,DEEP,false)
	var old=t.game.story.get("register",{}).get("bowls",{})
	var caption="展架留名要另问本人。"
	if old:
		var title=t.REG.NAMES[i] if t.REG.labels(old)&(1<<i) else "只留船纹"
		caption="窑边铭牌   /   "+title
	label(132,506,caption,22,tint,false,true)
	c.draw_rect(Rect2(834,slot_y(i),346,64),tint,false,3.)

func slot_y(i):return 184+74*i
