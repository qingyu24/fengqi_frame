extends "res://boat_stub_art.gd"
# A hand-printed photograph, the ink on its reverse, and the land registry
# sheet all share the same pinholes. Design coordinates are 960 × 508.
const PINS=[Vector2(78,203),Vector2(882,203)]
const KNOTS=[Vector2(174,225),Vector2(327,246),Vector2(480,253),Vector2(633,246),Vector2(786,225)]
const ROOFS=["417e74","456886","a45336","4c625c","aa512d"]
const WEAR="""
void fragment(){
	vec2 p=UV*vec2(960.,508.);
	float speck=dots(floor(p));
	float dye=dust(.039*p);
	float stripe=dust(p*vec2(.027,.73));
	float edge=min(min(p.x,p.y),min(960.-p.x,508.-p.y));
	float fade=exp(-edge*.08)*.52+.17*smoothstep(.75,.99,dye);
	COLOR.rgb=mix(COLOR.rgb,vec3(.85,.58,.32),fade);
	COLOR.rgb+=(speck-.5)*.119+(stripe-.5)*.049+(dye-.5)*.06;
	COLOR.a*=smoothstep(0.,1.7,edge+2.2*(dye-.5));
}
"""
var rng=RandomNumberGenerator.new()

func paint(canvas,id):
	c=canvas
	rng.seed=1746
	box(0,0,960,508,"f6e7c4" if id==0 else "f5dfb8")
	match id:
		0:_harvest()
		1:_verso()
		2:_chart()
	c.draw_set_transform(Vector2.ZERO)
	# Fingernail scratches, emulsion flecks and a folded corner.
	for i in 720:
		var x=rng.randf_range(5,951)
		var y=rng.randf_range(5,502)
		line(x,y,x+rng.randf_range(.2,5),y-.6,"ffeed366" if i%5 else "7f401532",rng.randf_range(.5,2.3))
	for i in 23:
		var x=rng.randf_range(10,938)
		var y=rng.randf_range(10,380)
		line(x,y,x+1,y+rng.randf_range(8,100),"fff2ca33",1)
	poly([904,508,960,446,960,508],"6b392c79")
	poly([908,504,958,449,950,495],"fff2d5")
	for x in [23,937]:
		dot(x,19,5,"ffefc8")
		dot(x,18,4,"79513a")
	c=null

func _harvest():
	for j in 100:
		var tint=Color("77a59a").lerp(Color("ffcd74"),minf(1.,j*.015))
		box(21,21+2*j,918,2,tint)
	for i in range(11,0,-1):dot(693,111,53+i*3,"ffe99313")
	dot(693,111,51,"ffedb3")
	for p in [Vector2(125,97),Vector2(255,64),Vector2(642,129),Vector2(851,86)]:
		for i in 35:
			var x=p.x+rng.randf_range(-75,70)
			line(x,p.y-i*.6,x+35,p.y-i*.6,"fff3c565",rng.randf_range(.5,4.))
	poly([21,91,95,118,145,149,238,121,282,102,347,122,420,155,519,125,581,133,661,156,756,136,821,107,866,111,939,82,939,214,21,214],"b78057")
	poly([21,120,100,143,233,178,351,141,452,172,518,148,638,171,750,168,897,123,939,123,939,214,21,214],"698b73")
	for i in 120:
		var x=rng.randf_range(36,923)
		var y=189+sin(x/50.)*7+rng.randf_range(-10,10)
		dot(x,y,rng.randf_range(5,15),["497064","315952","d28a3a","7a8247"][i%4])
	box(21,197,918,258,"49857b")
	for j in 510:
		var x=rng.randf_range(23,912)
		var y=rng.randf_range(198,447)
		line(x,y,x+rng.randf_range(1,26),y,"ffdc82" if absf(x-685)<(y-180)*.39 else ("b0bb8e" if j%3==0 else "386862"),rng.randf_range(1,4))
	for p in [Vector2(507,77),Vector2(545,93),Vector2(651,62),Vector2(624,87)]:
		for s in [-1,1]:arc(p.x+7*s,p.y+9,11,3.85,5.59,"674735",2.5)
	for p in PINS:
		c.draw_set_transform(p)
		tower(p.x<480)
	for i in 5:
		c.draw_set_transform(KNOTS[i],0,Vector2(.94,.94))
		cabin(i)
	c.draw_set_transform(Vector2.ZERO)
	# Wind-tossed bunting at the edge of the wharf.
	for s in [-1,1]:
		c.draw_set_transform(Vector2(480,0),0,Vector2(s,1))
		for i in 13:
			var x=26+i*35
			var y=30+sin(x*.006)*45
			line(x,y,x+35,y+12*cos(x*.006),"433934",2.8)
			poly([x,y,x+27,y+8*cos(x*.006),x+8,y+30+i%3*4],["c05132","ecd185","32786e"][i%3])
	c.draw_set_transform(Vector2.ZERO)
	box(21,374,918,81,"6b4a34")
	for j in 17:line(22+j*54,375,22+j*54,452,"a27043",3.)
	# The baker and the two children lean together, shoulder to shoulder.
	c.draw_set_transform(Vector2(464,216),-.05,Vector2(1.03,1.03))
	_face(0)
	c.draw_set_transform(Vector2(282,274),-.19,Vector2(.88,.88))
	_face(1)
	c.draw_set_transform(Vector2(654,278),.16,Vector2(.88,.88))
	_face(2)
	for j in range(29):
		var x=47+j*31
		var y=444-76*pow(absf(x-480)/470.,3)+rng.randf_range(-12,22)
		c.draw_set_transform(Vector2(x,y),rng.randf_range(-.4,.4))
		for s in [-1,1]:
			poly([0,0,-7*s,-35,-34*s,-48,-23*s,-15],"4f6738" if s==1 else "35584b")
			line(0,0,-23*s,-35,"bac358",2)
		_squash(0,0,1. if j%3 else 1.5,j%3)
	for i in [0,1]:
		c.draw_set_transform(Vector2(132 if i==0 else 809,444),-.5 if i==0 else .5)
		for j in 7:
			var x=j*9
			var y=-85-j*9
			line(29,12,x,y,"c0873e",3)
			for n in 7:
				line(x,y+n*7,x+(1 if n%2 else -1)*9,y+n*7-18,"f6be52" if n%3 else "f8de85",6)
	c.draw_set_transform(Vector2.ZERO)
	box(0,0,21,508,"f7e8c6")
	box(939,0,21,508,"f7e8c6")
	box(0,455,960,53,"f7e8c6")
	label(478,480,"下 湾  ·  秋 收 留 影",24,"79503a",true,true)
	line(45,482,328,482,"a8875f",1.5)
	line(629,482,913,482,"a8875f",1.5)

func _squash(x,y,s,k):
	var base=["ca5325","c98221","913925"][k]
	for i in [-1,1,0]:
		var a=x+i*15*s
		dot(a,y,18*s,base)
		dot(a-1,y-5*s,15*s,["f78e30","ffc440","d4542a"][k])
		arc(a,y-6*s,12*s,3.6,4.7,"ffdf8eaa",2.8*s)
	line(x,y-16*s,x-4*s,y-28*s,"565625",6*s)

func _face(id):
	var hair=["4e352b","9e4925","402f2c"][id]
	var cloth=["316558","b04d2a","3b6775"][id]
	var skin=["e9a16a","ffba79","f2b17a"][id]
	if id==1:
		for s in [-1,1]:
			for j in 5:dot(s*(71+j*3),20+j*13,22-j*2,hair)
			dot(s*84,77,10,"ebe1ae")
	if id==2:dot(44,-76,28,hair)
	box(-111,63,222,188,cloth,80)
	box(-66,76,132,178,"ebce92" if id==0 else "335a5e",29)
	for s in [-1,1]:
		line(s*41,103,s*63,71,"f0d39d",22)
		dot(s*46,99,6,"916537")
		dot(s*45,97,2,"fadc8d")
		dot(s*80,21,18,skin)
		dot(s*80,21,10,"c87250")
	dot(0,-7,87,hair)
	dot(0,7,79,"ad643f")
	dot(0,14,77,skin)
	dot(-3,21,69,"ffe6aa38")
	for s in [-1,1]:
		dot(52*s,39,15,"e3684371")
		for k in 3:dot(s*(45+7*k),36+k%2*5,1.9,"b05832")
		if id==2:
			arc(33*s,28,11,3.27,6.18,hair,5)
		else:
			dot(33*s,21,7,hair)
			dot(33*s-2,18,2.8,"fff3d4")
		arc(33*s,12,17,4.1,5.37,hair,4.3)
		if id==0:
			arc(34*s,22,24,0,TAU,hair,3.3)
			line(54*s,13,75*s,8,hair,3.)
			arc(34*s,22,19,3.38,4.46,"fff7d1c7",3)
	if id==0:
		arc(0,29,12,3.5,5.93,hair,3)
		arc(0,35,23,.6,2.55,hair,4)
	else:
		dot(0,46,13,hair)
		box(-17,28,34,16,skin)
		arc(0,59,7,3.56,5.83,"f17c58",5)
	dot(-2,34,4,"d57a4c")
	for k in range(7):
		var x=(k-3)*20
		var y=-60+absf(x)*.6+sin(k*1.5)*8
		dot(x,y,26,hair)
		arc(x,y,18,1.8,2.7,"f09d563d",3.5)
	if id==0:
		var crown=PackedVector2Array()
		for i in 49:crown.append(Vector2(0,-61)+69.*Vector2.from_angle(PI+i*PI/48.))
		c.draw_colored_polygon(crown,Color("dda747"))
		for i in 6:arc(0,-60,40+i*5,3.15,6.27,"ba7639",2.)
		box(-76,-78,152,26,"a34829",9)
		box(-116,-60,232,25,"a9662b",13)
		box(-117,-64,234,21,"f1bd5c",12)
		for i in 24:line(-104+i*9,-60,-107+i*9,-49,"ca8436",2.)
		for i in 6:dot(66+12*cos(i*PI/3),-73+12*sin(i*PI/3),7,"fbda7b")
		dot(66,-73,8,hair)
	elif id==1:
		for s in [-1,1]:dot(56+s*14,-54,15,"fdca55")
		dot(56,-54,10,"b54a25")
	_squash(0,158 if id==0 else 131,2.1 if id==0 else 1.53,id)
	for s in [-1,1]:
		dot(s*(66 if id==0 else 48),158 if id==0 else 128,20,skin)
		for i in 3:line(s*(64 if id==0 else 48),(150 if id==0 else 120)+i*7,s*(79 if id==0 else 60),(148 if id==0 else 118)+i*7,"ca7140",2.2)

func tower(left):
	if left:
		poly([-18,0,-9,-77,10,-77,18,0],"f3dc9e")
		poly([-13,-48,13,-48,15,-28,-15,-28],"b8452a")
		box(-14,-94,28,20,INK)
		box(-9,-91,18,15,"ffd063")
		poly([-22,-93,0,-109,22,-93],"ae442e")
		line(-21,-74,21,-74,INK,5.)
		box(-5,-17,10,17,INK,5)
	else:
		poly([-19,0,-11,-55,11,-55,19,0],"c1854c")
		poly([-22,-53,0,-77,22,-53],"9b442d")
		for j in 4:
			var s=Vector2.from_angle(j*PI*.5+.39)
			c.draw_line(Vector2(0,-56),Vector2(0,-56)+48*s,INK,3.,true)
			c.draw_line(Vector2(0,-56)+16*s,Vector2(0,-56)+48*s,IVORY,8.,true)
		dot(0,-56,6,INK)
		box(-7,-21,14,21,INK,6)
	box(-32,-3,64,9,INK,4)

func cabin(i):
	var roof=ROOFS[i]
	var y=-62-6*(i%2)
	box(-36,y,72,-y-6,"582e20")
	box(-32,y+3,64,-y-14,"ca8653")
	for j in range(3):
		box(-27+j*20,y+8,14,19,"5c432d")
		box(-25+j*20,y+10,10,15,"ffdb79")
		line(-20+j*20,y+8,-20+j*20,y+26,UMBER,1.)
	box(18,y-19,10,19,"693e2d")
	poly([-46,y+4,-33,y-12,32,y-12,46,y+4],roof)
	line(-45,y+4,45,y+4,INK,3.6)
	for j in 8:line(-32+j*9,y-10,-38+j*11,y+2,"f1d39666",1.9)
	poly([-69,-22,-20,-15,67,-20,50,1,-49,1],INK)
	line(-64,-18,57,-16,"eab860",3.)
	line(-48,-14,-48,-75,INK,3.)
	poly([-48,-74,-69,-69,-48,-62],roof)
	line(-48,-61,-14,y-7,UMBER,1.5)
	if i==0:
		# The same gingham pocket is visible on the back in close-up.
		line(-60,-56,-31,-50,"553221",1.8)
		poly([-53,-54,-45,-53,-41,-33,-59,-33],"376684")
		box(-52,-42,6,7,"ed9072")
		box(-53,-56,3,6,"ffc25c")
	elif i==1:
		line(-46,-45,-25,-37,UMBER,2.)
		for j in 3:
			var x=-42+j*7
			line(x,-43+j*2,x-1,-34+j*2,IVORY,3.)
	elif i==2:
		for j in 4:
			line(43,-18,36+j*5,-34-j*3,"555326",1.8)
			dot(36+j*5,-34-j*3,3,"ffe8aa")
	elif i==3:
		line(32,-61,44,-61,INK,2.)
		line(43,-61,43,-47,INK,2.)
		dot(43,-41,9,"ac3a21")
		dot(43,-42,6,"ffc34e")
	elif i==4:
		for x in [-18,-4]:
			line(x,y-11,x,y-18,INK,2.5)
			poly([x-7,y-21,x,y-19,x+7,y-24,x,y-15],INK)
	for s in [-1,1]:
		dot(42*s,-14,8,"362f29")
		arc(42*s,-14,7,.2,5.83,"df6740",3)
	line(-35,5,28,5,"e5c485",2)

func _verso():
	# Someone put the laundry line in ink so they could find it again.
	for i in range(2):
		arc(854,406,85+i*4,2.7,6.51,"9e562e23",3)
	for i in 35:line(87+i*24,54,96+i*24,54,"8e4c293b")
	for p in PINS:
		c.draw_set_transform(p)
		tower(p.x<480)
	c.draw_set_transform(Vector2.ZERO)
	arc(58,44,35,.6,5.45,"8f4c2a4e",1.7)
	label(482,99,"“ 拍 照 前，怕 弄 脏 了 白 衬 衫。 ”",25,CLAY,true,true)
	label(482,150,"“ 围 裙 晾 在 青 帆 号。灯 亮 的 时 候，替 我 收 一 收。 ”",23,INK)
	rope()
	for i in 5:
		c.draw_set_transform(KNOTS[i])
		bight(false)
	c.draw_set_transform(Vector2(171,239),.135)
	# Indigo apron with a gingham patch and linen running stitch.
	arc(0,32,25,PI,TAU,INK,7)
	poly([-32,27,32,27,39,81,62,141,-62,141,-37,82],"396578")
	poly([3,27,32,27,39,81,62,141,20,141],"305667")
	for s in [-1,1]:
		line(s*35,75,s*66,70,"2f5369",8)
		line(s*66,70,s*78,84,"2f5369",8)
		line(s*23,36,s*28,83,"669994",2)
		dot(s*22,37,4,"efc273")
	for j in 13:line(-49+8*j,134,-46+8*j,134,"eac787",2.)
	box(1,87,32,35,"f4ccb1")
	for j in 4:
		box(2+8*j,87,5,35,"b03c28ad")
		box(1,89+j*8,32,4,"b03c28ad")
	line(-7,-20,-4,19,"8c552f",11)
	line(-9,-19,-7,20,"edb955",5)
	c.draw_set_transform(Vector2.ZERO)
	for j in 15:line(208+j*6,358,211+j*6,358,"9b532e")
	label(316,349,"麦芽拿指尖比了比那块格子布。",24,INK,false,true)
	label(316,397,"“ 我那条格子裙改短了，妈拿裙边给哥缝了个兜。 ”",22,"805534",false)
	line(315,436,871,436,"96503561",1.5)
	label(150,438,"青 帆 号",22,JADE,true,true)

func _chart():
	box(19,19,922,470,"c39056")
	box(22,22,916,464,"f3daac")
	box(29,29,902,450,"ffedc8")
	for i in 27:line(42+34*i,31,42+34*i,477,"9e632929",1)
	for i in 13:line(30,46+34*i,929,46+34*i,"9e632929",1)
	# Surveyor's plan. The closed lane narrows to a slipway in the reeds.
	poly([30,188,103,177,224,197,327,210,485,220,627,215,802,189,929,171,929,466,460,466,385,383,271,336,120,304,30,258],"88ada096")
	for j in 270:
		var x=rng.randf_range(44,905)
		var y=rng.randf_range(208,461)
		if y>254+clampf(x*.42,0,244) or y<239-absf(x-480)*.09:continue
		line(x,y,x+15,y,"f7e5bbbd" if j%2 else "498a7e6b",1.6)
	for j in range(5):
		var x=134+j*148
		var y=149+j%2*15
		for k in 3:
			box(x+k*33,y,28,21,"ae7b46a8")
			box(x+k*33+2,y+2,24,17,"eed4a9")
			line(x+k*33,y+12,x+k*33+28,y+12,"ae7b468b",1.4)
			dot(x+k*33+31,y+10,4,"6a83498b")
	for j in range(5):
		var points=PackedVector2Array()
		for k in range(90):
			var x=42+k*7
			points.append(Vector2(x,minf(462,312+j*25+x*.28+sin(x*.02)*7+j*2)))
		c.draw_polyline(points,Color("b174364f"),1.2,true)
	for w in [46,42,33]:
		var path=PackedVector2Array()
		for i in 61:path.append(_curve(i/60.))
		c.draw_polyline(path,Color("ad7250" if w==46 else ("eed3a5" if w==42 else "fce6bc")),w,true)
	for j in 35:
		c.draw_line(_curve(j/35.),_curve((j+.48)/35.),Color("9b6745"),1.8,true)
	for p in PINS:
		c.draw_set_transform(p)
		tower(p.x<480)
		target(false)
	c.draw_set_transform(Vector2.ZERO)
	label(480,83,"下 湾 地 契 图",30,INK,true,true)
	line(339,111,621,111,"ab7c52")
	label(480,333,"废   路",27,CLAY,true,true)
	for i in 2:line(402,334+i*4,427,334+i*4,CLAY,1.4)
	for i in 2:line(530,334+i*4,555,334+i*4,CLAY,1.4)
	c.draw_set_transform(Vector2(857,423),-.2)
	arc(0,0,46,0,TAU,"aa4b34b8",4)
	arc(0,0,39,0,TAU,"aa4b34a8",1.5)
	label(0,-14,"地籍",22,"aa4b34",true,true)
	label(0,14,"存根",22,"aa4b34",true,true)
	c.draw_set_transform(Vector2.ZERO)
	label(75,432,"沿岸丈量    ·    不编门牌",22,"79543d",false,true)
	for j in 4:box(75+j*42,455,42,4,UMBER if j%2 else "ca9659")

func _curve(t):
	return Vector2(78+t*804,203.+200.*t*(1.-t))

func rope():
	var path=PackedVector2Array()
	for i in 91:path.append(_curve(i/90.))
	c.draw_polyline(path,Color("63321b"),10.,true)
	c.draw_polyline(path,Color("e1a247"),5.6,true)
	for i in 90:
		var p=path[i]
		line(p.x-2,p.y-3,p.x+1,p.y+3,"89441f",2.1)

func target(tracing):
	arc(0,0,30,0,TAU,"aa4328" if tracing else INK,3.)
	for i in 4:
		var t=Vector2.from_angle(i*PI*.5)
		c.draw_line(t*24,t*37,Color("aa4328") if tracing else INK,3.,true)
	dot(0,0,6,IVORY)
	dot(0,0,3,CLAY if tracing else INK)

func bight(tied):
	for j in [0,1]:
		var x=-9+j*18
		for part in [[10.,"582e19"],[6.,"db7d31"],[2.,"ffcd76"]]:
			arc(x,-4,11.,0,TAU,part[1],part[0])
	line(-6,-9,-6,13,"673315",6.)
	line(6,-9,6,13,"673315",6.)
	line(0,-11,0,14,"ffcc74" if not tied else "bd5431",9.)
	line(-2,-10,-2,10,"fff5aa",2.2)

func insignia(id):
	# Lower half of the ferry ticket's seal, inked onto a round porcelain tag.
	dot(0,31,35,"6332167d")
	dot(0,29,34,"efe5ba")
	arc(0,29,32,0,TAU,CLAY,3.)
	arc(0,29,27,0,TAU,CLAY,1.)
	match id:
		0:
			poly([-20,39,20,39,14,46,-13,46],INK)
			poly([-17,35,1,10,1,35],INK)
			poly([5,16,5,35,18,35],INK)
		1:
			poly([-20,19,-20,38,-9,28],INK)
			var points=PackedVector2Array()
			for n in 24:points.append(Vector2(4+16*cos(n*TAU/24.),29+10*sin(n*TAU/24.)))
			c.draw_colored_polygon(points,INK)
			dot(12,27,2,IVORY)
		2:
			for i in [-1,0,1]:
				line(0,46,13*i,21+4*absi(i),INK,3.)
				line(13*i,21+4*absi(i),17*i,13+4*absi(i),INK,6.)
		3:
			dot(-1,30,17,INK)
			dot(6,24,16,"efe5ba")
			dot(10,21,3,INK)
		4:
			poly([-23,21,-12,20,0,29,13,17,23,18,12,23,0,41,-14,26],INK)
