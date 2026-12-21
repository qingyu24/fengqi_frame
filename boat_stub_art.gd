extends RefCounted

const FONT=preload("res://NotoFarm.ttf")
const IVORY=Color("ffefc9")
const INK=Color("1b433d")
const LIGHT=Color("f2c475")
const CLAY=Color("ac422d")
const JADE=Color("28635b")
const UMBER=Color("735139")
const NAMES=["青帆","银鱼","芦花","弦月","归雁"]

var c:CanvasItem

const GRAIN="""
shader_type canvas_item;
render_mode unshaded;
float dots(vec2 p){
	vec3 a=fract(p.xyx*vec3(.1031,.103,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float dust(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(dots(i),dots(i+vec2(1.,0.)),f.x),mix(dots(i+vec2(0.,1.)),dots(i+vec2(1.,1.)),f.x),f.y);
}
"""
const TABLE="""
void fragment(){
	vec2 p=UV*vec2(1280.,800.);
	float fleck=dots(floor(p));
	float wash=dust(p*.015);
	float y=p.y-.021*p.x;
	vec2 k=(p-vec2(1157.,258.))/vec2(93.,51.);
	y+=50.*k.y*exp(-dot(k,k));
	float seam=mod(y,136.);
	y+=5.*wash+2.*sin(.014*p.x);
	float band=dust(vec2(.009*p.x,.092*y));
	float thin=dust(vec2(.015*p.x,.63*y));
	vec3 grain=mix(vec3(.205,.118,.088),vec3(.644,.336,.173),.18*wash+.46*band+.36*thin);
	grain+=.054*(fleck-.5);
	grain*=.41+.59*smoothstep(.2,3.7,seam);
	grain+=.079*(1.-smoothstep(.2,2.4,abs(4.3-seam)));
	grain+=vec3(.52,.312,.097)*exp(-length((p-vec2(119.,188.))/vec2(270.,247.)));
	grain=mix(grain,vec3(.044,.177,.173),.46*smoothstep(.45,1.,length((p-vec2(622.,351.))/vec2(701.,457.))));
	COLOR=vec4(grain,1.);
}
"""
const LIGHTING="""
void fragment() {
	vec2 p=UV*vec2(1280.,800.);
	vec2 q=vec2(p.x*.071,p.y*.91);
	float grit=dots(floor(p));
	float m=dust(p*.018);
	float line=dust(q);
	float ripple=sin(.009*p.x+.015*p.y+m*.5);
	float shade=.04+.072*(grit-.5)+.046*line+.038*m+.033*ripple;
	shade+=.13*smoothstep(.66,1.,length((p-vec2(610.,297.))/vec2(563.,476.)));
	float sun=exp(-length((p-vec2(148.,112.))/vec2(308.,233.)));
	COLOR=vec4(mix(vec3(.288,.128,.03),vec3(1.,.82,.34),sun),COLOR.a*shade);
}
"""
const PAPER="""
void fragment(){
	vec2 p=UV*vec2(1000.,400.);
	float speck=dots(floor(p));
	float wet=dust(p*.015);
	float stain=dust(p*.047);
	float dry=dust(p*vec2(.038,.84));
	vec2 a=abs(p-vec2(500.,200.));
	float edge=min(500.-a.x,200.-a.y);
	float tear=length(vec2(500.-a.x,mod(p.y,20.)-10.))-4.;
	edge=min(edge,tear);
	float clip=min(length(p-vec2(743.,0.)),length(p-vec2(743.,400.)))-14.;
	edge=min(edge,clip);
	float fiber=(speck-.5)*.10+(dry-.5)*.065+(wet-.5)*.095;
	float bloom=smoothstep(.23,.9,wet)*smoothstep(.4,.96,stain);
	float crease=abs(p.x-504.+wet*3.-.025*p.y);
	float fold=abs(p.y-217.+stain);
	float worn=.16*exp(-max(edge,0.)*.064)+.094*bloom+.15*smoothstep(.958,1.,speck);
	worn+=.21*exp(-crease*.51)-.071*exp(-abs(crease-4.)*.6)+.17*exp(-fold*.73)-.087*exp(-abs(fold-2.)*.65);
	COLOR.rgb=COLOR.rgb*(1.-worn*vec3(.66,1.,1.48))+vec3(fiber);
	COLOR.rgb=mix(COLOR.rgb,vec3(.893,.744,.478),.49*smoothstep(.85,.97,stain*speck));
	COLOR.a*=smoothstep(0.,1.8,edge+2.1*(stain-.5));
}
"""
static func mat(fragment):
	var m=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code=GRAIN+fragment
	return m

func box(x,y,w,h,t,r=0):
	var rect=Rect2(x,y,w,h)
	if r<=0:c.draw_rect(rect,Color(t))
	else:
		var s=StyleBoxFlat.new()
		s.set_corner_radius_all(r)
		s.bg_color=Color(t)
		c.draw_style_box(s,rect)
func dot(x,y,r,t):
	c.draw_circle(Vector2(x,y),r,Color(t),true,-1.,true)
func arc(x,y,r,a,b,t,w=2.):
	c.draw_arc(Vector2(x,y),r,a,b,48,Color(t),w,true)
func line(x,y,u,v,t,w=2.):
	c.draw_line(Vector2(x,y),Vector2(u,v),Color(t),w,true)
func poly(points,t):
	var arr=PackedVector2Array()
	for i in range(0,points.size(),2):arr.append(Vector2(points[i],points[i+1]))
	c.draw_colored_polygon(arr,Color(t))
func label(x,y,s,px,t,center=true,bold=false):
	var p=Vector2(x,y+px*.346)
	if center:p.x-=FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
	if bold:c.draw_string_outline(FONT,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,1,Color(t))
	c.draw_string(FONT,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(t))

func paint_face(layer:CanvasItem,front:bool):
	c=layer
	box(0,0,1000,400,"fae7b9" if front else "f3dfb5")
	if front:_front()
	else:_back()
	var r=RandomNumberGenerator.new()
	r.seed=37459
	for i in 350:
		var x=r.randf_range(4,996)
		var y=r.randf_range(4,396)
		dot(x,y,r.randf_range(.45,2.5),"93552126")
	for k in [0,1,2]:
		arc(945+k,360,76.-k*2,-3.6,1.1,"a85c291c",3.)
		arc(238-k,28,39.+k,.1,4.5,"a85c2916")
	for i in 32:
		var x=r.randf_range(4,961)
		var y=r.randf_range(6,392)
		line(x,y,x+r.randf_range(3,28),y+1,"ffe5c43a",1.)
	c=null

func _front():
	box(20,19,704,362,JADE)
	box(26,25,692,350,"fbeabf")
	c.draw_rect(Rect2(31,30,682,340),INK,false,1.5)
	# A small two-colour woodcut of the boat as it left the lower bay.
	box(42,41,660,208,"eab46d")
	for i in 36:
		var col=Color("e89153").lerp(Color("ffdf8b"),float(i)/36.)
		box(42,41+i*4,660,4,col)
	dot(535,115,54,"ffedb1")
	poly([42,124,98,117,151,140,195,125,230,118,299,146,362,130,421,144,479,146,544,142,682,109,702,119,702,182,42,182],"bd7050")
	poly([42,108,85,124,139,150,212,153,247,161,321,169,425,162,479,166,518,157,610,139,685,106,702,98,702,181,42,181],"5e8070")
	poly([42,125,97,138,155,160,294,178,326,181,42,181],"2d5a53")
	poly([702,126,628,136,558,165,461,177,702,181],"2d5a53")
	box(42,180,660,69,"3c8277")
	var rng=RandomNumberGenerator.new()
	rng.seed=743
	for i in 135:
		var x=rng.randf_range(48,668)
		var y=rng.randf_range(181,247)
		line(x,y,x+rng.randf_range(2,29),y,"f7c76c" if absf(x-519)<50 else ("75a38a" if i%2 else "2f605a"),rng.randf_range(.8,3.7))
	for k in 9:
		var y=178+k*7
		line(483+k*4,y,552-k*2,y,"ffe696",2)
	for xy in [Vector2(370,88),Vector2(421,67),Vector2(450,96),Vector2(576,84)]:
		arc(xy.x-7,xy.y+7,10,3.8,5.6,INK,2.4)
		arc(xy.x+8,xy.y+7,10,3.8,5.6,INK,2.4)
	poly([178,179,345,189,487,179,469,201,212,201],INK)
	line(200,186,434,192,"d68b43",3.5)
	box(234,135,167,53,INK)
	box(242,140,150,37,"e29342")
	for i in 6:
		box(244+i*25,141,19,26,"ffd66a")
		line(264+i*25,139,264+i*25,185,INK,3.)
	poly([207,139,242,121,399,121,423,137],INK)
	line(359,76,359,127,INK,5.)
	line(414,114,437,181,INK,4.)
	line(359,79,465,183,INK,1.4)
	poly([359,76,307,80,321,88,302,95,359,92],"ac3823")
	for x in [228,398,427]:
		line(x,135,x,150,INK,2.)
		dot(x,157,9.5,"ad3421")
		dot(x-1,156,6.8,"fcb34b")
		line(x,166,x,173,CLAY,1.9)
	label(67,78,"浮 灯 渡 船",36,INK,false,true)
	label(64,305,"下 湾",42,INK,false,true)
	line(205,307,305,307,INK,3.)
	line(279,292,305,307,INK,3.)
	label(342,304,"浮 灯",39,INK,false,true)
	line(466,266,466,350,JADE,2.)
	label(570,303,"末 班",37,CLAY,true,true)
	for i in 18:box(741,19+i*20,3,11,"83481e93")
	box(763,25,213,350,"255d54")
	box(770,32,199,336,"fce7b8")
	box(778,42,183,57,JADE)
	label(869,70,"渡  船  票  根",23,IVORY,true,true)
	label(869,148,"18:12",63,INK,true,true)
	line(790,192,950,192,JADE)
	label(869,221,"F   0 6 3 7",25,INK)
	c.draw_set_transform(Vector2(816,300),-.22)
	arc(0,0,65,0,TAU,"b43624d0",4.)
	arc(0,0,56,0,TAU,"ab2827a9",2.)
	line(-42,-20,42,-20,CLAY,3.)
	line(-42,20,42,20,CLAY,3.)
	label(0,0,"已 检",29,"b93e28",true,true)
	label(0,-35,"汛 夜",17,CLAY)
	label(0,36,"下 湾",16,CLAY)
	c.draw_set_transform(Vector2.ZERO)
	# Lifted dog-ear in the thumb corner.
	poly([891,382,972,299,1000,302,1000,400,919,400],"b08448")
	poly([886,375,960,300,1000,301,910,399],"6638166b")
	poly([900,391,962,289,998,304],"f9df9c")
	line(901,390,962,289,"ffefbc",4.)

func seal(id:int,s:float,upper:bool,ink:Color):
	var a=PI if upper else 0.
	arc(0,0,79*s,a,a+PI,ink,4.*s)
	arc(0,0,71*s,a,a+PI,ink,1.9*s)
	var dy=(-32 if upper else 32)*s
	var p=Vector2(0,dy)
	for x in [-53,53]:c.draw_circle(Vector2(x*s,dy*.62),3*s,ink)
	match id:
		0:
			poly([-27*s,12*s+dy,27*s,12*s+dy,18*s,20*s+dy,-20*s,20*s+dy],ink)
			poly([-21*s,7*s+dy,2*s,-23*s+dy,2*s,7*s+dy],ink)
			poly([8*s,-14*s+dy,8*s,7*s+dy,22*s,7*s+dy],ink)
		1:
			poly([-30*s,-16*s+dy,-30*s,16*s+dy,-10*s,dy],ink)
			var shape=PackedVector2Array()
			for n in 24:
				shape.append(p+s*Vector2(5.+23.*cos(n*TAU/24.),14.*sin(n*TAU/24.)))
			c.draw_colored_polygon(shape,ink)
			dot(15*s,dy-3*s,3.1*s,IVORY)
		2:
			for i in [-1,0,1]:
				var end=p+Vector2(i*16,-13+abs(i)*7)*s
				c.draw_line(p+Vector2(0,23*s),end,ink,3.6*s,true)
				c.draw_line(end,end+Vector2(i*7,-9)*s,ink,9.4*s,true)
		3:
			var shape=PackedVector2Array()
			var angle=acos(8./22.)
			for j in 33:
				shape.append(p+Vector2.from_angle(lerpf(angle,TAU-angle,j/32.)-.62)*22*s)
			for j in range(1,32):
				shape.append(p+Vector2.from_angle(-.62)*16*s+Vector2.from_angle(lerpf(PI+angle,PI-angle,j/32.)-.62)*22*s)
			c.draw_colored_polygon(shape,ink)
			dot(13*s,dy-11*s,5*s,ink)
		4:
			poly([-32*s,-10*s+dy,-17*s,-11*s+dy,0,dy,20*s,-16*s+dy,33*s,-13*s+dy,17*s,-7*s+dy,0,17*s+dy,-19*s,-4*s+dy],ink)

func _back():
	box(14,0,972,399,"faebc4")
	box(29,0,942,211,"f0d29b")
	for i in 5:
		c.draw_set_transform(Vector2(132+i*184,0))
		seal(i,1.,false,CLAY)
		# Rounded triangle of rice; a small slip of seaweed crosses its base.
		poly([-43,164,-16,115,-7,107,8,106,18,114,44,161,44,171,37,179,-34,179,-43,172],"ab472f")
		poly([-37,165,-12,118,-5,113,7,112,14,118,38,164,38,169,32,173,-32,173,-37,170],"fae9bf")
		box(-14,152,28,26,CLAY,2)
		for x in [-17,-3,16]:
			line(x,140+sin(x)*4,x+3,135+sin(x)*4,CLAY,3.)
		if i<4:line(92,80,92,187,"ba78425a",2.)
	c.draw_set_transform(Vector2.ZERO)
	line(38,205,963,205,CLAY,2.)
	line(38,215,963,215,"b38b5a",1.6)
	for i in 5:
		label(132+i*184,264,NAMES[i]+"号",36,INK,true,true)
		if i<4:line(224+i*184,244,224+i*184,280,"88683977",2.)
	line(49,309,951,309,INK,2.)
	label(61,344,"下湾果工　　船上住户　　每户饭团一只",29,INK,false)
	label(838,343,"何 满",31,CLAY,true,true)
	c.draw_rect(Rect2(769,315,137,58),CLAY,false,3.)

func tablescape(layer):
	c=layer
	# A loop of laid hemp rope beside the ship's log.
	var path=PackedVector2Array()
	for i in 66:
		var t=float(i)/65.
		var q=Vector2(-68+230*sin(4.3*t),109+574*t)
		path.append(q)
	for w in [32.,27.,22.,15.,9.]:
		var tint="21171485" if w==32. else ("79502e" if w>23. else ("d59452" if w>18. else "efb969"))
		c.draw_polyline(path,tint,w,true)
	for i in range(1,65):
		var p=path[i]
		var d=(p-path[i-1]).normalized()
		var n=d.orthogonal()*11.+d*6.
		c.draw_line(p-n,p+n,"81502e",3.7,true)
		c.draw_line(p-n+d*3.,p+n+d*3.,"f1ca8d",2.,true)
	# Hand-painted compass, laid to one side of the ticket.
	c.draw_set_transform(Vector2(1203,350),.35)
	for part in [[134,"29191278"],[126,"5b3724"],[120,"f7cf85"],[117,"a76d36"],[101,"70412d"],[97,"f3d897"],[94,"1a4541"]]:
		dot(0,0,part[0],part[1])
	arc(0,0,112,-3.,-.63,"ffe59a",6.)
	arc(0,0,71,0.,TAU,"d5b87d82",1.7)
	for i in 48:
		var angle=i*TAU/48.
		var t=Vector2.from_angle(angle)
		c.draw_line(t*82.,t*(70 if i%4==0 else 77),LIGHT,1.8)
		if i%12==0:
			var p=t*58
			label(p.x,p.y,["东","南","西","北"][int(i/12)],18,IVORY)
	poly([-10,9,15,-61,8,-2,-9,66],"f7e2a5")
	poly([-10,9,15,-61,8,-2],"dc633e")
	dot(0,0,11,"734a2d")
	dot(-1,-2,8,"fcce7e")
	# Brass lamp at the near end of the bench.
	c.draw_set_transform(Vector2(39,155),-.21)
	for halo in range(18,0,-1):dot(0,0,110+halo*12,"ffbd4407")
	for part in [[123,"2c181386"],[119,"58341e"],[114,"c67b34"],[103,"7b4721"],[95,"f9c567"],[91,"523321"],[79,"ba6a22"],[70,"f99d26"],[56,"ffcf56"],[36,"fff1a1"]]:
		dot(0,0,part[0],part[1])
	arc(0,0,105,2.,6.1,"ffda80",6.)
	for j in 8:
		var t=Vector2.from_angle(TAU*j/8)
		c.draw_line(t*44.,t*95.,"934d1d",7.)
		c.draw_circle(t*104.,5,"643216")
		c.draw_circle(t*104.-Vector2.ONE,4,LIGHT)
	c.draw_set_transform(Vector2(1210,595),-.87)
	for i in 2:
		box(-36,-88+i*54,68,52,"35221866",12)
		box(-40,-94+i*54,69,51,"6d412b",11)
		box(-39,-96+i*54,67,47,"f0d598",11)
		line(-31,-72+i*54,17,-72+i*54,JADE,3.)
		dot(-7,-71+i*54,7,CLAY)
	c.draw_set_transform(Vector2(200,626),-.09)
	box(-44,-6,497,22,"3519057c",8)
	box(-46,-12,494,20,"b85428",8)
	box(360,-12,56,20,LIGHT)
	box(-46,-12,437,5,"f0ad4b")
	poly([442,-12,493,-1,442,8],"ffe3a9")
	poly([475,-5,494,-1,475,2],INK)
	c.draw_set_transform(Vector2.ZERO)
	c=null

func ledger(layer:CanvasItem,opacity:float):
	c=layer
	# The cut edge and a second, earlier sheet of the book.
	for i in [5,4,3,2,1]:
		box(155+5*i,101+6*i,966,518,Color("20150f",opacity*.096),18)
	box(148,106,984,535,Color("233a32",opacity),15)
	box(153,111,973,515,Color("35695a",opacity),13)
	box(163,112,961,516,Color("9d653c",opacity),9)
	box(164,111,959,512,Color("d9b27b",opacity),9)
	box(165,108,958,510,Color("f9e7b8",opacity),9)
	box(197,112,916,500,Color("ffedc6",opacity),5)
	for x in [210,217,1066,1074]:
		line(x,117,x,600,Color("a44d2e",opacity*.52),1.6)
	for i in 8:
		var y=147+63*i
		dot(178,y,9,Color("83552f",opacity))
		line(139,y+1,178,y+1,Color("361d12",opacity),9.)
		line(139,y-2,178,y-2,Color("d5af70",opacity),6.)
		dot(176,y-1,4,Color("f4db91",opacity))
	# The old ledger has thumb smudges, a stain left by a wet cup and pale folds.
	for i in 8:
		arc(938+i*.3,549,59+i*.42,-1.57,2.4,Color("a47632",opacity*.043),1.9)
		arc(935+i*.6,553,59+i*.6,2.4,3.9,Color("a47632",opacity*.018),1.9)
	for j in 4:
		line(589+j*2.,115,593+j*3.,595,Color("a26c44",opacity*.029),1.6)
		line(600+j*2.,115,609+j*2.,595,Color("fffbea",opacity*.136),1.6)
	for k in range(69):
		var y=120+7*k
		if k%2==0:line(1102,y,1112,y,Color("6e361e",opacity*.2),1.)
	label(233,151,"何满的送餐簿",30,Color(INK,opacity),false,true)
	label(959,150,"下湾　/　汛夜",22,Color(UMBER,opacity),true)
	for x in [443,832]:
		line(x,151,x+32,151,Color("ac724c",opacity*.7),1.5)
		dot(x+37,151,3,Color("8b4a2a",opacity*.5))
	for y in [181,185]:line(221,y,1063,y,Color("8f4a2c",opacity*.56),2.)
	c=null
