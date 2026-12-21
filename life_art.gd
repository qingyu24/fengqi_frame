extends RefCounted
const PAPER = Color("fff4d9")
const PALE = Color("fffaec")
const HAZE = Color("f1e1bf")
const RULE = Color("dbc39a")
const BAY = Color("124c45")
const TEAL = Color("176c5f")
const INK = Color("293c34")
const MUTE = Color("79634c")
const COIN = Color("ffd66d")
const RED = Color("aa4627")

static func icon(p,id,x,y,scale_factor=1.0):
	p.draw_set_transform(Vector2(x,y),0,Vector2.ONE*scale_factor)
	var pine=Color("34834d")
	var lime=Color("84af43")
	var bark=Color("824426")
	var umber=Color("aa5d2a")
	var orange=Color("ed7226")
	var amber=Color("f8b637")
	var azure=Color("4ab8bd")
	var navy=Color("2b5974")
	var frost=Color("aeebdf")
	var metal=Color("678088")
	var tin=Color("b6c7c5")
	p._card(-23,20,46,7,Color("59371725"),4)
	match id:
		"seed":
			p._card(-21,-25,42,51,Color("c18949"),5)
			p._card(-18,-23,36,46,Color("f0cc89"),3)
			p._card(-18,-16,36,31,Color("fff5db"),2)
			p._card(-21,-27,42,7,TEAL,3)
			p._card(-19,19,38,4,TEAL,2)
			p._leaf(0,1,-2.55,15,pine)
			p._leaf(0,0,-.78,15,lime)
			p._stroke(0,0,0,8,3,pine)
			p._stroke(-9,10,8,10,5,umber)
		"carrot":
			p._leaf(7,-5,-1.57,24,pine)
			p._leaf(8,-4,-.86,29,lime)
			p._leaf(9,-5,-.24,23,pine)
			p._shape([-8,-12,15,4,-17,25,-22,24],Color("bf491b"))
			p._dot(3,-3,14,orange)
			p._shape([-10,-10,13,6,-19,24,-22,22],orange)
			p._stroke(-17,17,-3,-8,7,Color("ff9f31"))
			for i in 3:p._stroke(-9-4*i,-4+8*i,-4-4*i,-1+8*i,2.6,Color("ffdf83"))
		"bread":
			p._card(-28,-13,56,35,umber,16)
			p._card(-28,-20,56,35,Color("e68a31"),16)
			p._card(-24,-19,48,25,Color("f9b748"),13)
			for i in 3:p._stroke(-13+i*12,-15,-8+i*12,-6,5,Color("ffeaa6"))
			p._dot(17,4,2,umber)
			p._dot(12,8,1.5,umber)
		"fiber":
			for i in 4:
				var sx=i*10-14
				p._stroke(sx,-16+abs(sx)*.55,sx*.37,23,4,lime)
				p._stroke(sx-3,-24+abs(sx)*.5,sx,-15+abs(sx)*.55,6,umber)
			p._leaf(0,18,-.63,33,pine)
			p._leaf(-1,17,-2.35,34,lime)
			p._card(-12,8,24,8,amber,3)
			p._dot(-3,12,4,orange)
		"stone","iron","copper":
			var base={"stone":Color("829190"),"iron":Color("485d72"),"copper":Color("c35d34")}[id]
			p._shape([-27,-1,-15,-19,5,-23,24,-7,28,15,11,25,-18,21],base.darkened(.32))
			p._shape([-27,-1,-15,-19,5,-23,24,-7,1,2],base.lightened(.34))
			p._shape([-27,-1,1,2,11,25,-18,21],base)
			p._shape([-11,7,0,-8,18,-12,24,9,4,21],base.lightened(.15))
			p._shape([-11,7,0,-8,18,-12,5,5],base.lightened(.54))
			if id!="stone":p._spark(-8,-11)
		"crystal":
			p._shape([-23,-8,-13,-17,4,17,-7,25],navy)
			p._shape([8,24,21,-15,28,-8,24,13],azure)
			p._shape([-11,16,-8,-18,8,-30,19,-15,11,18,1,26],navy)
			p._shape([-11,16,-8,-18,8,-30,4,-10,1,26],frost)
			p._shape([8,-30,19,-15,4,-10],Color("ebfcff"))
			p._shape([4,-10,19,-15,1,26],Color("5cd4e9"))
			p._spark(5,-13)
		"lamp":
			p._card(-11,4,22,21,metal,5)
			p._card(-20,17,40,9,navy,4)
			p._card(-16,-14,32,26,navy,4)
			p._card(-12,-10,24,19,COIN,3)
			p._card(-8,-7,16,13,PALE,3)
			p._shape([-24,-11,0,-27,24,-11],TEAL)
			p._dot(0,-25,5,amber)
			p._stroke(-22,-11,22,-11,5,navy)
			p._spark(23,2)
		"bench":
			for n in [-1,1]:
				p._card(16*n-6,-5,12,29,metal,4)
				p._card(16*n-6,6,12,6,navy,1)
			p._card(-29,-12,58,19,metal,5)
			p._card(-29,-15,58,12,tin,4)
			p._stroke(-24,-12,10,-12,3,PALE)
		"wood":
			for i in 3:
				var x1=-17+i*17
				p._card(x1-8,-21,18,43,bark,6)
				p._stroke(x1-4,-14,x1-4,17,3,umber)
				p._dot(x1,-17,9,umber)
				p._dot(x1,-18,7,Color("ffcd76"))
				p._dot(x1,-18,3,umber)
			p._stroke(-26,4,26,4,4,COIN)
			p._stroke(-26,10,26,10,4,COIN)
		"herb":
			for i in 3:
				var t=-2.15+i*.57
				p._leaf(-3,19,t,44,[TEAL,pine,lime][i])
			p._stroke(-3,6,-7,22,3,pine)
			p._dot(10,10,7,Color("efa6af"))
			p._dot(9,9,4,PALE)
		"clay":
			for i in 3:
				var a=(i%2)*7-19
				p._card(a,6-i*13,34,18,Color("ab6240"),5)
				p._card(a,5-i*13,34,10,Color("de9061"),4)
				p._stroke(a+5,8-i*13,a+16,8-i*13,2,Color("ffbc8a"))
		"orange","tomato","pumpkin":
			var skin=Color("d44126") if id=="tomato" else Color("ec8024")
			p._dot(0,4,21,skin.darkened(.22))
			if id=="pumpkin":
				p._card(-27,-14,54,37,orange,18)
				p._card(-16,-17,32,42,Color("cd6223"),15)
				p._card(-13,-17,26,41,amber,14)
			else:
				p._dot(-2,1,20,skin)
				p._dot(-7,-5,12,skin.lightened(.15))
			p._stroke(-3,-13,0,-22,6,pine)
			p._leaf(-3,-16,-.43,23,lime)
			if id=="tomato":p._leaf(-3,-16,-2.88,17,pine)
			p._stroke(-17,-4,-13,-9,3,COIN if id!="tomato" else Color("ffb994"))
		"berry":
			p._dot(-8,-5,15,RED)
			p._dot(8,-5,15,RED)
			p._shape([-22,1,22,1,5,23,-5,23],RED)
			p._dot(0,17,9,RED)
			p._dot(0,0,20,Color("e44956"))
			for i in 3:p._leaf(0,-13,-2.8+1.29*i,21,pine if i%2==0 else lime)
			for i in 6:p._dot(-13+(i%3)*10+int(i/3)*5,-3+int(i/3)*11,2,COIN)
		"shell":
			for i in 7:
				var t=-2.26+i*.23
				p._stroke(0,15,31*cos(t),15+31*sin(t),14,[Color("d67768"),Color("f8a38a")][i%2])
			p._card(-14,13,28,9,Color("ffd8a9"),5)
			p._spark(10,-12)
		"egg":
			p._card(-17,-24,34,46,Color("ce8651"),17)
			p._dot(0,6,19,Color("deb281"))
			p._card(-16,-24,32,45,Color("ffdc98"),17)
			p._dot(-2,6,17,Color("ffdc98"))
			p._dot(-7,-10,6,PALE)
			p._dot(-11,-2,3,PALE)
		"jam":
			p._card(-20,-19,40,43,umber,8)
			p._card(-18,-16,36,36,orange,6)
			p._card(-21,-24,42,10,TEAL,4)
			p._card(-18,-8,36,20,PALE,5)
			p._dot(0,3,7,orange)
			p._leaf(0,-1,-.44,11,pine)
			p._stroke(-14,-15,-13,-12,3,PALE)
		"soup":
			p._card(-26,-6,52,28,navy,13)
			p._card(-29,-8,58,14,azure,7)
			p._card(-26,-6,52,9,amber,6)
			p._stroke(-9,22,9,22,5,navy)
			p._leaf(-9,1,-.35,19,pine)
			for k in 3:p._stroke(-12+k*12,-13,-9+k*12,-23,4,tin)
		"vase":
			p._dot(0,4,20,navy)
			p._dot(-2,1,18,azure)
			p._card(-9,-21,18,16,azure,4)
			p._stroke(-10,-22,10,-22,5,navy)
			p._stroke(-12,22,12,22,5,navy)
			for i in 5:p._dot(-14+i*7,1+(i%2)*3,3,PALE)
			p._spark(-9,-9)
		"rod":
			p._stroke(-22,21,9,-24,5,umber)
			p._stroke(-22,20,-14,9,8,navy)
			p._dot(-6,14,7,TEAL)
			p._dot(-6,14,3,COIN)
			p._stroke(11,-22,21,8,2,metal)
			p._card(16,6,10,18,PALE,5,navy)
			p._dot(21,11,6,RED)
		"fish":
			fish(p,x,y,0,scale_factor)
	p.draw_set_transform(Vector2.ZERO)

static func fish(p,x,y,idx,s=1.,lit=true,direction=1.):
	p.draw_set_transform(Vector2(x,y),0,Vector2(s*direction,s))
	var a=Color(["36949f","d4774c","c78320","419794","568db5","924e7a","387fa9","ab6398","3e6592"][idx]) if lit else Color("97baba")
	var b=a.darkened(.23)
	var c=a.lightened(.57)
	var fin=COIN if lit else c
	# Give each school a distinct silhouette, even before the player meets it.
	if idx==5:
		p._stroke(-4,2,-22,1,3,b)
		p._stroke(-22,1,-34,-10,2,b)
		p._shape([-18,0,-8,-10,-11,-23,16,-12,24,-2,16,9,-10,22,-6,9],b)
		p._shape([-15,0,-6,-8,-10,-21,14,-10,23,-1,15,8,-8,19,-3,8],a)
		p._shape([-10,2,17,5,-6,16,-2,7],c)
		for j in 3:p._dot(j*5-3,-10+j*2,1.6,fin)
		p._dot(15,-3,4,PALE)
		p._dot(16,-3,2.4,INK)
		p._spark(-22,-17)
		p.draw_set_transform(Vector2.ZERO)
		return
	var h=[9,14,16,11,17,14,12,17,11][idx]
	var tip=9 if idx in [0,3] else 15
	var tail=fin if idx==1 else b
	p._shape([-12,-1,-33,-tip,-26,0,-33,tip],tail)
	p._shape([-9,0,-32,-tip+1,-24,-1],a)
	if idx in [4,6,7]:
		for j in 4:p._shape([-16+j*6,-5,-14+j*6,-19,2+j*6,-7],b)
	elif idx==2:p._shape([-12,-8,-21,-23,6,-16,17,-7],fin)
	else:p._shape([-11,-6,-9,-h-6,5,-h-2,12,-5],b)
	p._shape([-11,7,-8,h+4,6,9],b)
	p._card(-19,-h,47,h*2,b,h)
	p._card(-19,-h+3,46,h*2-3,c,h-2)
	p._card(-19,-h,46,h+6,a,9)
	if idx==3:
		p._stroke(-14,1,9,1,2,c)
	elif idx==6:
		p._stroke(-10,-1,9,-3,3,b)
		p._stroke(-7,4,9,2,2,b)
	elif idx==7:
		for i in 6:p._dot((i%3)*7-9,int(i/3)*7-8,2.3,fin)
	elif idx%3==1:
		for i in 3:p._stroke(-11+i*7,-h+3,-8+i*7,-3,3,b)
	elif idx%3==2:
		for i in 4:p._dot(-12+i*6,-h+7+(i%2)*4,1.8,fin)
		p._spark(-19,-18)
	p._shape([-3,0,8,3,-7,10],fin)
	p._dot(17,-2,5,PALE)
	p._dot(18,-2,3,INK)
	p._dot(19,-3,1,PALE)
	p.draw_set_transform(Vector2.ZERO)
