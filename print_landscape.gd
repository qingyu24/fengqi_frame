extends RefCounted

## Five separations, from bare paper to the dark key block.
## Paint into a clipped 640 × 400 canvas.
static func paint(c: Control, who: int, ink: Array) -> void:
	var plate := Plate.new()
	plate.c = c
	plate.ink = ink
	plate.landscape(who)
	c.draw_set_transform(Vector2.ZERO)


class Plate:
	const PAPER := 0
	const GOLD := 1
	const RED := 2
	const SEA := 3
	const KEY := 4

	var c: Control
	var ink: Array

	func pose(x := 0.0, y := 0.0, size := 1.0, angle := 0.0, flip := false) -> void:
		c.draw_set_transform(Vector2(x, y), angle, Vector2(-size if flip else size, size))

	func pts(a: Array) -> PackedVector2Array:
		var v := PackedVector2Array()
		for i in range(0, a.size(), 2):
			v.append(Vector2(a[i], a[i+1]))
		return v

	func cut(k: int, a: Array) -> void:
		c.draw_colored_polygon(pts(a), ink[k])

	func line(k: int, width: float, a: Array) -> void:
		c.draw_polyline(pts(a), ink[k], width)

	func box(k: int, x: float, y: float, w: float, h: float) -> void:
		c.draw_rect(Rect2(x,y,w,h), ink[k])

	func disk(k: int, x: float, y: float, r: float) -> void:
		c.draw_circle(Vector2(x,y), r, ink[k])

	func ring(k: int, x: float, y: float, r: float, w: float) -> void:
		c.draw_arc(Vector2(x,y),r,0,TAU,48,ink[k],w)

	# Broken, tapered strokes carved along a surface.
	func score(k: int, x: float, y: float, w: float, h := 2.0) -> void:
		cut(k,[x,y, x+w*.24,y-h, x+w,y-h*.28, x+w*.46,y+h*.56])

	func mist(x: float, y: float, s: float, k: int) -> void:
		pose(x,y,s)
		cut(k,[-25,0, 40,-6, 51,-14, 71,-16, 87,-29, 111,-31, 128,-24,
			141,-16, 158,-15, 175,-5, 264,0, 132,1, 93,6, 15,5, 74,1])
		score(k,148,10,73)
		score(k,5,-13,29)

	func sky(who: int) -> void:
		var sx: int = [461,446,215,461,173,483,263,380,479,176,163,475][who]
		var sy: int = [104,132,124,78,87,94,119,112,90,115,91,87][who]
		var dusk := who in [0,4,6,9,10]
		var ground := GOLD if dusk else PAPER
		var cloud := PAPER if dusk else GOLD
		box(ground,0,0,640,400)
		disk(PAPER if dusk else RED,sx,sy,76 if who in [1,6,10] else 53)
		mist(8,68,.85,cloud)
		mist(315,99,1.03,cloud)
		mist(510,42,.64,cloud)
		mist(127,127,.58,cloud)
		pose()
		for j in 5:
			score(cloud,26+j*92,148+j%3*5,53+j*12,1.3)
		cut(SEA,[0,146, 55,166, 88,159, 158,187, 214,153, 248,164, 329,125,
			362,136, 393,131, 433,162, 483,148, 500,149, 572,112, 598,125, 640,95, 640,271, 0,271])
		cut(ground,[237,173, 329,125, 360,136, 345,138, 325,134, 299,154, 312,138])
		cut(ground,[500,149, 572,112, 597,125, 573,120, 554,139, 560,124])
		for i in 9:
			var x := 606+i*5
			line(ground,1.6,[x,121+i%3*4, x+29,98+i%3*4])
		score(cloud,98,181,307,5)
		score(ground,382,169,166,3)
		cut(KEY,[0,176, 42,187, 125,209, 187,187, 236,184, 260,193, 296,190, 349,207,
			392,192, 418,192, 511,163, 569,174, 640,145, 640,252, 0,252])
		for i in 34:
			var x := i*20.0
			var y := 199+sin(i*1.8)*8
			var h := 22+sin(i*2.9)*17
			cut(KEY,[x-16,y+13,x,y-h,x+12,y+13])
		for i in 3:
			var x := (352 if sx<300 else 86)+i*40
			var y := 79-i*13+i%2*8
			pose(x,y,1-i*.14)
			cut(KEY,[-18,-9,-6,-7,0,-2,9,-8,19,-8,6,-4,0,3,-8,-4])
		pose()

	func fields(who: int) -> void:
		box(GOLD,0,215,640,185)
		if who in [3,8,0,10,2]:
			cut(SEA,[0,215,640,215,640,274,505,266,421,272,260,245,105,262,0,251])
			cut(RED,[0,237,167,250,277,237,349,240,454,253,622,229,640,236,640,277,484,272,195,256,0,306])
			cut(PAPER,[115,271,336,253,537,275,339,305,364,314,605,345,640,373,
				585,389,466,392,426,363,235,327,213,309,371,279,301,267])
			for i in 28:
				score(SEA if i%4==0 else PAPER,i*83%640,244+i*31%127,14+i*13%59,2)
			for i in 10:
				score(RED,i*47%240+185,278+i*13%46,15+i*15%35,2)
			return
		cut(SEA,[0,215, 370,215, 18,298, 0,304])
		cut(PAPER,[0,228, 380,214, 0,242])
		cut(SEA,[640,210, 406,215, 627,265, 640,265])
		cut(RED,[412,220, 640,257, 640,281])
		cut(PAPER,[366,219, 423,216, 652,322, 596,333, 462,262])
		for i in 10:
			var x := -100+i*59
			cut(KEY if i%3==0 else PAPER,[367+i*4,222,x+19,347,x,347])
		for i in 13:
			score(PAPER,i*53.0,231+i%3*18,43,2.5)

	func water() -> void:
		box(SEA,0,208,640,192)
		box(PAPER,0,208,640,3)
		for i in 57:
			var x := i*137%688-27
			var y := i*31%182+212
			score([PAPER,KEY,GOLD,KEY][i%4],x,y,13+i*13%80,1+(y-210)*.012)

	func fir(x: float, y: float, s: float, k := KEY) -> void:
		pose(x,y,s)
		cut(k,[-4,0,-3,-22,-34,-17,-19,-37,-29,-34,-13,-59,-22,-54,
			-8,-76,-14,-73,0,-111,16,-70,8,-76,23,-48,14,-52,32,-26,
			20,-32,36,-17,3,-23,5,0])
		for i in 5:
			var h := -78+i*12
			cut(GOLD if k==SEA else SEA,[-2,h, -9-i*4,h+14, -2,h+5])
		line(GOLD,1.8,[1,-38,1,-1])
		pose()

	func cottage(x: float,y: float,s: float, roof := RED) -> void:
		pose(x,y,s)
		box(KEY,-52,-44,98,44)
		cut(PAPER,[-52,0,-52,-42,-27,-70,-3,-42,-3,0])
		box(KEY,19,-78,10,28)
		box(PAPER,16,-80,15,5)
		cut(roof,[-28,-72,24,-72,57,-41,-2,-41])
		line(KEY,4,[-61,-38,-28,-73,26,-73,60,-38])
		line(GOLD,3,[-21,-67,26,-67])
		for i in 5:
			line(KEY,1.5,[-15+i*9,-63,3+i*9,-44])
		box(SEA,-36,-23,16,23)
		disk(KEY,-27,-43,7)
		box(GOLD,9,-31,12,15)
		box(GOLD,28,-31,12,15)
		pose()

	func reeds(x: float,y: float,s: float,flip := false) -> void:
		pose(x,y,s,0,flip)
		cut(KEY,[-21,2,-32,-45,-56,-82,-32,-64,-14,-31,-26,-92,-12,-66,
			-2,-19,7,-85,32,-117,19,-80,8,-32,32,-64,61,-72,30,-49,
			17,-19,47,-39,39,-21,26,5])
		line(SEA,2,[-32,-56,-18,-25,-12,-4])
		line(GOLD,1.7,[4,-24,13,-75,24,-100])
		line(SEA,2,[6,-8,25,-41,46,-60])
		pose()

	func bank(who: int) -> void:
		if who in [1,9,4,6,11]:
			cut(KEY,[0,321,77,339,132,338,215,374,285,359,376,388,527,390,594,380,640,362,640,400,0,400])
			reeds(636,392,.77,true)
			if who in [4,6,11]:
				for j in 4:
					pose(45+j*53,392,(.63 if who==4 else .85)-j*.1,-.21+j*.13)
					box(KEY,0,-146,5,143)
					box(KEY,-6,-192,17,65)
					box(RED,-4,-188,8,57)
				pose()
				reeds(35,395,1.45)
				reeds(124,400,.9,true)
			return
		if who in [2,8,10]:
			cut(KEY,[0,360,64,326,170,324,207,353,327,344,532,384,640,364,640,400,0,400])
			reeds(36,363,.81)
			reeds(327,396,.69,true)
			for i in 21:
				score(SEA,i*51%640,377+i*17%27,22+i%4*11,3)
			if who==2:
				for i in 6:
					fruit(74+i*37,330+i*29%35,.8)
			return
		cut(KEY,[0,296, 46,311, 106,303, 126,321, 192,327, 231,347, 322,343,
			381,366, 412,362, 507,379, 640,343, 640,400, 0,400])
		for i in 21:
			score(SEA,(i*97)%642,377+i*17%25,18+i%5*13,2.5)
		reeds(15,332,.53 if who==0 else 1.4)
		reeds(106,346,.77,true)
		reeds(222,372,.56)
		reeds(642,381,.84,true)
		for i in 9:
			var x := 27+i*24
			var y := 319+i*6.0+sin(i*1.8)*13
			disk(RED,x,y,5+i%6)
			disk(GOLD,x-2,y-2,2.5)
			line(GOLD,1.6,[x+4,y+5,x+10,y+26])
			cut(SEA,[x+8,y+22,x+22,y+5,x+20,y+15])


	func loaf(x: float, y: float, s: float, a := 0.0) -> void:
		pose(x,y,s,a)
		cut(RED,[-34,1,-28,-11,-14,-17,6,-19,22,-15,34,-6,37,4,32,11,
			17,14,-20,14,-32,10])
		cut(GOLD,[-34,1,-28,-11,-14,-17,6,-19,22,-15,34,-6,27,4,-14,9,-30,6])
		for j in 3:
			cut(PAPER,[-23+j*15,-12,-15+j*15,-15,-7+j*15,-1,-14+j*15,-4])
		pose()

	func shop(market: bool) -> void:
		fir(523,260,1.37)
		fir(572,252,.85,SEA)
		cottage(604,260,.67)
		# Gable, chimney and tiled slope.
		pose(286,39,.5)
		cut(GOLD,[-9,0,-25,-22,-20,-37,4,-54,55,-64,92,-61,136,-73,115,-52,
			58,-47,36,-39,63,-32,132,-28,35,-24,2,-16,6,0])
		pose()
		box(KEY,257,36,52,73)
		box(RED,257,36,33,69)
		box(KEY,249,31,68,11)
		box(GOLD,248,29,47,6)
		line(PAPER,2,[258,51,289,51,289,62,258,62])
		box(KEY,66,151,412,146)
		cut(PAPER,[76,286,76,147,166,64,252,142,252,286])
		box(GOLD,252,146,216,143)
		cut(KEY,[37,161,160,48,378,58,507,163,252,163,162,80,64,168])
		cut(SEA if market else RED,[164,54,375,62,494,151,262,151])
		cut(GOLD,[46,148,160,48,379,57,391,67,161,59,54,151])
		for i in 6:
			var y := 69+i*14
			line(KEY,2,[184+i*15,y,383+i*17,y+6-i])
			for j in 8:
				var x := 193+i*15+j*25
				line(GOLD,1.6,[x,y+4,x+8,y+11])
		for x in [75,239,463]:
			box(KEY,x,161,10,125)
		box(KEY,103,177,112,113)
		disk(KEY,159,176,56)
		disk(RED if !market else SEA,159,179,46)
		box(RED if !market else SEA,113,177,92,112)
		box(PAPER,121,181,76,69)
		box(SEA,125,185,68,59)
		line(PAPER,3,[159,184,159,245])
		line(PAPER,3,[123,212,195,212])
		disk(GOLD,186,264,5)
		ring(PAPER,158,162,10,2)
		line(GOLD,2,[158,149,158,175])
		line(GOLD,2,[145,162,171,162])
		for i in 6:
			var xx := 123+8*i
			line(PAPER,1.5,[xx,200,xx+9,189])
		for i in 4:
			box(KEY,122+i*13,256,9,19)
		box(GOLD,119,255,53,2)
		for i in 7:
			var x := 88+i*22
			line(GOLD,1.7,[x,140-abs(3-i)*4,x+12,127-abs(3-i)*3])
		for i in 4:
			box(RED,218,256+i*7,17-i*3,4)
		box(KEY,251,165,12,111)
		for i in 4:
			line(KEY,2,[471,163+i*10,458,176+i*10])
		for i in 6:
			box(SEA,273+30*i,185,26,75)
		box(KEY,268,221,185,5)
		box(KEY,258,257,202,9)
		for i in 9:
			var x := 254+i*24
			var k := PAPER if i%2==0 else (SEA if market else RED)
			cut(k,[x,157,x+24,157,x+37,193,x+11,193])
			disk(k,x+24,192,12.5)
		box(KEY,55,283,433,14)
		box(PAPER,89,288,135,6)
		box(GOLD,78,298,158,8)
		cut(KEY,[76,299,232,299,280,307,232,312,119,310])
		score(PAPER,91,301,146,3)
		for i in 6:
			score(SEA,251+i*17,291+i*4,52,2.5)
		# Stepping stones and a row of irregular paving cuts.
		for i in 6:
			var xx := 132+i*49
			var yy := 314+i*10+i%2*4
			cut(SEA,[xx,yy,xx+21,yy-4,xx+77,yy,xx+64,yy+8,xx+10,yy+7])
			score(PAPER,xx+9,yy+1,51,2.3)
		if market:
			for j in range(3):
				var x := 243+j*74
				for i in 11:
					disk(KEY,x+9+i*17%53,233+i%4*7,13)
					disk(GOLD if j==1 else RED,x+9+i*17%53,232+i%4*7,10)
					disk(PAPER,x+6+i*17%53,229+i%4*7,3)
				box(KEY,x-4,253,75,55)
				for i in 3:
					box(RED if j==1 else GOLD,x,257+i*15,66,11)
				line(KEY,4,[x,257,x+66,298])
			for i in 5:
				line(KEY,4,[48+i*37,159,48+i*37,209])
				disk(RED,48+i*37,206,14)
				box(GOLD,42+i*37,194,4,20)
		else:
			# A warm bread sign and the loaves in the shop window.
			line(KEY,6,[213,94,53,94,53,135])
			line(GOLD,3,[72,102,72,131])
			disk(KEY,66,149,45)
			ring(GOLD,66,149,39,3)
			loaf(66,150,.91,-.45)
			for i in 3:
				loaf(296+i*59,244,.81,-.07)
			for i in 3:
				loaf(419+i*21,245,1.23,-1.68+i*.21)
			cut(KEY,[387,256,489,256,475,314,399,314])
			for i in 5:
				line(GOLD,4,[393+i*2,263+i*11,482-i*2,263+i*11])
			for j in 4:
				line(RED,3,[403+j*22,262,414+j*17,309])
			for i in 3:
				grain(579+i*27,420,.7-i*.1,.04+i*.27,KEY)

	func grain(x: float, y: float, s: float, a: float, k: int) -> void:
		pose(x,y,s,a)
		line(k,4,[0,12,0,-190])
		cut(k,[0,-2,-15,-66,-48,-102,-16,-80,0,-46])
		cut(k,[0,-22,17,-78,49,-116,31,-79])
		for i in 6:
			for side in [-1,1]:
				var h := -98-i*15+int(side)*4
				cut(k,[0,h,side*13,h-9,side*18,h-27,side*5,h-18])
				line(k,1.5,[side*13,h-17,side*21,h-53])
		cut(k,[0,-175,-6,-201,0,-234,5,-199])
		pose()

	func windmill() -> void:
		cottage(433,235,.8)
		cottage(506,229,.58)
		fir(568,231,.89)
		cut(KEY,[89,278,146,104,245,104,300,278])
		cut(PAPER,[98,271,155,107,233,107,257,271])
		cut(SEA,[209,111,232,111,268,271,239,271])
		cut(KEY,[115,126,142,76,191,46,228,66,270,126])
		cut(RED,[125,118,149,79,190,53,211,74,229,118])
		line(GOLD,4,[130,113,225,113])
		for i in 6:
			line(KEY,4,[105+i*35,175,105+i*35,205])
		box(KEY,93,199,218,10)
		box(KEY,96,173,212,4)
		box(RED,161,233,43,40)
		disk(RED,182,233,21.5)
		for i in 4:
			pose(185,131,.92,i*PI*.5+.64)
			box(KEY,-6,-153,12,154)
			box(KEY,4,-153,32,116)
			box(PAPER,7,-148,24,107)
			for j in 8:
				box(SEA,6,-148+j*14,26,3)
			box(RED,-3,-149,4,121)
		pose()
		disk(KEY,185,131,17)
		disk(GOLD,185,131,9)

	func tower(clock_face: bool) -> void:
		var x := 402.0 if clock_face else 195.0
		pose(x,254,1.025 if clock_face else 1.0)
		box(KEY,-51,-147,102,150)
		box(PAPER,-47,-138,68,140)
		box(GOLD,21,-138,26,140)
		for i in 3:
			box(SEA,28,-132+i*45,10,33)
		cut(KEY,[-67,-136,-38,-158,-27,-188,-5,-210,6,-210,31,-184,40,-162,65,-136])
		cut(RED,[-58,-143,-32,-155,-21,-184,-1,-205,15,-162,26,-143])
		box(KEY,-4,-238,6,40)
		cut(RED,[0,-235,35,-228,50,-231,44,-213,28,-212,0,-220])
		for i in 3:
			box(KEY,-38+i*19,-59,13,51)
			disk(KEY,-31+i*19,-59,6.5)
		disk(KEY,-14,-101,31)
		disk(PAPER,-14,-101,26)
		if clock_face:
			for i in 12:
				var d := Vector2.from_angle(i*TAU/12)*21
				disk(KEY,d.x-14,d.y-101,2.4)
			line(RED,4,[-24,-111,-14,-101,1,-113])
		else:
			box(RED,-34,-114,40,27)
			line(PAPER,3,[-33,-112,-14,-98,5,-112])
		pose()
		for i in 5:
			cottage(x-190+90*i,278,1.2 if i%2==0 else .96,RED if i%2==0 else SEA)
		fir(x+144,288,1.77)
		if !clock_face:
			pose(-25,55)
			box(KEY,103,217,30,155)
			box(KEY,51,179,142,70)
			disk(KEY,87,182,36)
			disk(RED,89,183,30)
			box(RED,59,182,62,58)
			cut(RED,[89,153,147,153,180,178,117,178])
			box(KEY,69,182,40,7)
			box(PAPER,77,202,25,16)
			line(RED,2,[78,203,89,212,101,203])
			box(RED,153,134,6,82)
			box(RED,157,134,27,18)
			line(PAPER,2,[68,172,79,164,95,164])
			for i in 5:
				line(SEA,2,[132+i*10,229,136+i*10,192])
			pose()


	func fruit(x: float, y: float, s: float) -> void:
		pose(x,y,s)
		disk(KEY,0,3,29)
		disk(RED,0,1,25)
		cut(GOLD,[-22,2,-18,-13,-6,-20,7,-18,-8,-13,-17,-2])
		cut(KEY,[-3,-13,-1,-34,6,-47,11,-45,4,-31,3,-13])
		cut(SEA,[3,-25,14,-41,43,-42,36,-29,25,-22])
		line(GOLD,1.5,[5,-25,36,-38])
		pose()

	func orchard() -> void:
		cottage(328,214,.88)
		for i in 5:
			var x := 10+i*62
			var y := 267-i*10
			box(KEY,x-5,y-52,11,54)
			disk(KEY,x,y-61,43-i*3)
			disk(SEA,x-10,y-72,31-i*3)
			for j in 3:
				disk(RED,x-15+j*15,y-78+j*29%35,6)
		cut(KEY,[655,-25,627,428,423,424,484,358,529,275,513,155,461,106,
			342,73,224,81,200,73,315,49,123,22,98,-4])
		cut(SEA,[545,239,545,148,509,98,457,67,522,90,553,134,572,196,553,151])
		cut(GOLD,[487,95,406,69,297,55,401,58])
		line(SEA,7,[482,376,552,285,571,217])
		line(SEA,3,[528,359,568,292,603,157])
		for j in 21:
			var x := 67+j*131%542
			var y := j*39%88
			pose(x,y,1.3,sin(j*8.6))
			var k := KEY if j%3 else SEA
			cut(k,[-8,-22,8,-8,15,14,7,46,-11,17,-13,3])
			line(GOLD,1.9,[-6,-11,7,35])
		pose()
		fruit(452,133,1.73)
		fruit(365,85,1.1)
		fruit(162,69,1.14)
		fruit(67,42,.76)
		fruit(560,60,1.52)
		pose(312,342,1,.42)
		box(KEY,-32,-207,9,207)
		box(KEY,23,-207,9,207)
		for i in 8:
			box(KEY,-24,-190+i*25,49,7)
		box(PAPER,-30,-207,2,192)
		pose()

	func boat(x: float,y: float,s: float) -> void:
		pose(x,y,s)
		cut(KEY,[-131,-38,-72,-26,99,-28,145,-44,114,-4,80,5,-63,5,-104,-4])
		cut(RED,[-114,-28,-56,-21,78,-21,128,-32,100,-13,-89,-10])
		line(PAPER,3,[-117,-33,-51,-23,76,-23,125,-36])
		score(GOLD,-85,13,160,3)
		score(PAPER,4,22,92)
		line(KEY,8,[10,-32,-48,34])
		line(GOLD,3,[9,-34,-57,31])
		pose()

	func tackle() -> void:
		fir(596,220,1.51)
		fir(392,224,.93)
		for i in 6:
			box(KEY,279+i*53,212,12,66)
		box(KEY,250,220,351,13)
		box(GOLD,244,215,363,7)
		cottage(472,216,2.04,RED)
		# Fish windsock over the pier.
		box(KEY,315,45,7,174)
		line(KEY,2,[315,48,272,47,271,95,315,48])
		cut(KEY,[276,43,215,46,169,64,117,67,73,57,96,81,71,107,129,93,
			174,98,219,85,273,97])
		cut(RED,[267,49,205,56,162,71,120,72,86,64,101,81,83,100,
			136,85,175,92,212,78,266,91])
		cut(GOLD,[261,83,225,74,165,83,215,67,257,71])
		disk(PAPER,239,64,13)
		disk(KEY,242,63,8)
		for j in 5:
			var x := 138+j*16
			line(PAPER,2,[x+8,68,x,77,x+10,85])
		ring(PAPER,446,209,23,6)
		for j in 4:
			var d := Vector2.from_angle(j*PI*.5)*23
			disk(RED,446+d.x,209+d.y,5)
		boat(222,292,1.21)
		line(KEY,4,[82,267,110,147,130,111])
		line(PAPER,1.7,[130,111,152,249])
		disk(RED,152,243,5)

	func duck(x: float, y: float, s: float, flip: bool) -> void:
		pose(x,y,s,0,flip)
		score(KEY,-78,15,147,6)
		cut(PAPER,[-81,-35,-39,-23,-13,-31,28,-26,25,-47,50,-47,64,-23,60,-7,
			39,6,-25,5,-54,-4])
		cut(SEA,[-70,-28,-28,-19,22,-16,50,-8,33,0,-22,0,-49,-7])
		cut(KEY,[-64,-30,-28,-35,-1,-31,18,-16,-36,-15])
		line(GOLD,2.5,[-47,-29,-30,-23,-6,-21])
		disk(KEY,39,-48,23)
		disk(PAPER,46,-55,5)
		disk(KEY,47,-55,2.5)
		cut(GOLD,[54,-46,86,-39,80,-34,56,-34])
		score(PAPER,-113,7,95)
		score(GOLD,12,19,73,3)
		pose()

	func hen() -> void:
		pose(118,323,.84)
		for i in 2:
			line(GOLD,5,[-8+i*23,-42,-12+i*23,-1,6+i*23,-1])
		cut(KEY,[-24,-120,-64,-160,-104,-160,-121,-143,-84,-142,-48,-105,
			-88,-126,-105,-110,-75,-107,-37,-50,32,-47,53,-83,34,-121])
		disk(RED,0,-80,52)
		cut(PAPER,[17,-77,-5,-119,14,-157,42,-166,60,-140,52,-108,61,-96,39,-103,44,-85])
		disk(KEY,37,-141,5)
		for i in 3:
			disk(RED,13+i*15,-166,11+i%2*5)
		disk(RED,55,-122,10)
		cut(GOLD,[55,-146,76,-139,55,-134])
		cut(KEY,[-58,-87,-18,-108,12,-94,19,-73,-13,-60])
		for i in 3:
			line(SEA,3,[-38+i*11,-87,-21+i*11,-75])
		pose()

	func egret() -> void:
		# Swept primary feathers, trailing feet and folded neck.
		pose(273,201,1.02,-.07)
		line(KEY,4,[-42,14,-178,34,-199,42])
		line(KEY,3,[-56,9,-182,23,-202,26])
		cut(KEY,[-37,14,-5,-36,26,-82,97,-116,167,-126,119,-100,157,-102,
			99,-79,134,-78,71,-54,84,-49,20,-12,10,11])
		cut(PAPER,[-36,9,11,-50,43,-76,134,-113,88,-88,95,-85,51,-60,60,-56,13,-11])
		cut(PAPER,[-108,18,-52,-3,-5,-24,54,-14,79,-24,102,-60,128,-78,150,-74,
			169,-55,130,-51,102,-12,73,15,43,23,3,22,-28,15])
		cut(SEA,[-93,16,-39,5,4,6,58,14,87,1,60,22,30,24,-21,15])
		cut(PAPER,[-58,1,-134,-31,-205,-102,-249,-163,-201,-130,-214,-162,
			-178,-137,-185,-159,-113,-139,-52,-117,-4,-74,15,-25,-2,5])
		cut(KEY,[-64,-4,-139,-30,-207,-100,-225,-132,-127,-48,-194,-131,-130,-79,
			-151,-110,-90,-65,-22,-3])
		for i in 5:
			cut(SEA,[-23+i*6,-17,-135+i*22,-124,-99+i*19,-109])
		line(KEY,4,[87,-66,128,-77,150,-74,169,-55,130,-51,105,-21])
		line(SEA,2,[105,-52,81,-22,66,-16])
		disk(GOLD,142,-67,6)
		disk(KEY,144,-67,3)
		cut(KEY,[154,-64,240,-38,157,-53])
		cut(RED,[156,-62,221,-42,163,-53])
		pose()

	func pot(x: float, y: float, s: float, k: int, wide: bool) -> void:
		pose(x,y,s)
		cut(KEY,[-49,0,-85,-48,-95,-103,-84,-139,-45,-159,-31,-183,-40,-214,
			40,-214,31,-183,45,-159,84,-139,95,-103,85,-48,49,0])
		cut(k,[-44,-7,-79,-50,-89,-104,-78,-135,-39,-155,-23,-182,-32,-211,
			32,-211,23,-182,39,-155,64,-132,72,-101,65,-52,38,-7])
		box(KEY,-48,-218,96,15)
		box(PAPER,-45,-216,75,5)
		line(GOLD,4,[-33,-160,-5,-156,38,-160])
		line(GOLD,6,[-78,-60,-2,-54,73,-60])
		if wide:
			for i in 3:
				ring(PAPER,-58+i*49,-99,22,5)
				disk(KEY,-58+i*49,-99,9)
		else:
			line(GOLD,8,[-81,-123,-56,-82,-26,-124,5,-82,35,-124,62,-85,78,-119])
		line(PAPER,4,[-63,-139,-45,-147,-35,-149])
		pose()

	func kiln() -> void:
		for i in 2:
			var x := 440+i*70
			var h := 55+i*33
			cut(KEY,[x,h,x+28,h,x+47,204,x-15,206])
			cut(RED,[x+3,h,x+21,h,x+30,202,x-9,204])
			for j in 7:
				box(GOLD,x,h+6+j*15,22,2)
			box(KEY,x-5,h-5,40,10)
		disk(KEY,466,234,111)
		disk(RED,459,236,103)
		box(RED,358,227,202,63)
		disk(KEY,455,241,74)
		box(KEY,382,239,146,51)
		disk(GOLD,452,255,55)
		box(GOLD,397,254,110,37)
		cut(RED,[392,294,412,239,429,255,452,209,465,249,489,227,513,291])
		for i in 12:
			var d := Vector2.from_angle(i*PI/11)
			line(KEY,4,[466-d.x*78,234-d.y*78,466-d.x*106,234-d.y*106])
		box(KEY,0,290,640,110)
		pot(200,309,1.30,SEA,true)
		pot(331,348,.83,RED,false)
		pot(76,335,.63,RED,true)
		for i in 5:
			var y := 284+i*17
			cut(KEY,[391,y,522,y,495,y+31,414,y+31])
			cut(PAPER,[395,y,513,y,488,y+24,417,y+24])
			box(SEA,403,y+5,102,5)


	func sluice() -> void:
		fir(48,205,1.66)
		fir(551,205,1.28)
		cottage(255,167,1.28)
		cottage(82,171,.78)
		box(KEY,0,162,536,117)
		for i in 4:
			var x := i*135
			disk(SEA,x+65,226,51)
			box(SEA,x+14,225,102,60)
			c.draw_arc(Vector2(x+65,226),56,PI,TAU,32,ink[GOLD],6)
			box(GOLD,x+119,216,21,65)
			box(PAPER,x+111,216,36,7)
			box(KEY,x+67,179,41,49)
			box(RED,x+14,198,103,28)
			line(GOLD,3,[x+24,210,x+110,210])
			for j in 6:
				var xx := x+21+j*14
				cut(PAPER,[xx,226,xx+5,226,xx+22,279+j%3*8,xx-2,289,xx+5,260])
				disk(PAPER,xx+19,287+j%2*7,12+j%3*3)
			score(PAPER,x-8,305,114,3)
		for i in 20:
			box(KEY,i*28,140,5,26)
		box(RED,0,141,536,6)
		box(GOLD,0,161,541,6)
		ring(KEY,503,150,67,12)
		ring(RED,503,150,60,5)
		for i in 10:
			var d := Vector2.from_angle(i*TAU/10)*65
			line(KEY,6,[503,150,503+d.x,150+d.y])
		disk(GOLD,503,150,14)
		disk(KEY,503,150,8)

	func landscape(who: int) -> void:
		sky(who)
		if who in [4,5,6,11]:
			water()
		else:
			fields(who)
		match who:
			0: tower(false)
			1: windmill()
			2: orchard()
			3,8: shop(who==8)
			4: tackle()
			5:
				fir(209,221,1.77)
				fir(86,221,1.44)
				cottage(319,220,1.73)
				cottage(450,215,.82)
				score(GOLD,73,221,385,7)
				duck(280,283,.9,false)
				duck(431,312,.63,true)
			6:
				cottage(565,214,.77)
				fir(625,223,1.02)
				for i in 8:
					score(GOLD,262-(i*39)%77,220+i*11,42+i*9,3.2)
				egret()
			7: kiln()
			9:
				cottage(439,221,1.51)
				fir(549,222,1.32)
				cottage(586,223,.69)
				loaf(401,169,.73,-.38)
			10: tower(true)
			11: sluice()
		if who!=7:
			bank(who)
		# Fine cuts in the foreground block and the grain of the sky.
		var marks := PackedVector2Array()
		for i in 61:
			var x := float(i*193%642)
			var y := float(382+i*31%20)
			marks.append(Vector2(x,y))
			marks.append(Vector2(x+i%13+3,y-1))
		c.draw_multiline(marks,ink[SEA],1.2)
		marks.clear()
		for i in 19:
			var x := float(i*29%111+489)
			var y := float(193+i*31%12)
			marks.append(Vector2(x,y))
			marks.append(Vector2(x+i%11+4,y-3))
		if who in [0,2,9]:
			c.draw_multiline(marks,ink[SEA],1.4)
		if who==5:
			hen()
		if who in [1,9]:
			for i in range(5 if who==9 else 6):
				grain(41+i*48,398,1.13+i%3*.21 if who==9 else .49+i%3*.09,
					-.53+i*.21,KEY)
			for i in 4:
				grain(35+i*71,411,.65+i%3*.11 if who==9 else .36+i%2*.12,
					-.31+i*.21,GOLD)

