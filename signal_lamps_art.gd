extends RefCounted
# Large shapes and small tiled surfaces are drawn once to a backing texture.
# The coloured light, front of the shop, characters, and reflections are live.
const FONT=preload("res://NotoFarm.ttf")
const NIGHT=Color("192f46")
const DARK=Color("13283e")
const INK=Color("172e39")
const IVORY=Color("fff4d2")
const BRASS=Color("ffc56b")
const LIGHT=Color("fff7ae")
const AMBER=Color("e89347")
const WHITE=Color("fdf2dc")
const SEA=Color("56c6bd")
const CAST=Color("ffd076")
const TEAL=Color("21484d")
const COPPER=Color("945241")
const POSTS=[Vector2(194,219),Vector2(443,297),Vector2(681,329),Vector2(927,290)]
const NAMES=["山坡","浪口","空地","路障"]
const TINT=[Color("7ecda9"),Color("62c2db"),Color("ffb061"),Color("f37c60")]
const FILL=[Color("17675f"),Color("24537e"),Color("a04a29"),Color("a73334")]
var c:CanvasItem
var ball:GradientTexture2D
var soft:GradientTexture2D
var weather=0
var time=0.
var windows=[]
var rng=RandomNumberGenerator.new()

func _init():
	ball=_radial([.935,1.],[Color.WHITE,Color(1,1,1,0)])
	soft=_radial([0.,.17,.35,.6,1.],[Color.WHITE,Color(1,1,1,.86),Color(1,1,1,.48),Color(1,1,1,.18),Color(1,1,1,0)])
func _radial(offsets,colors):
	var tex=GradientTexture2D.new()
	tex.gradient=Gradient.new()
	tex.gradient.offsets=PackedFloat32Array(offsets)
	tex.gradient.colors=PackedColorArray(colors)
	tex.width=192
	tex.height=192
	tex.fill=GradientTexture2D.FILL_RADIAL
	tex.fill_from=Vector2(.5,.5)
	tex.fill_to=Vector2(1.,.5)
	return tex

func rect(x,y,w,h,col,r=0):
	if r==0:c.draw_rect(Rect2(x,y,w,h),Color(col))
	else:
		var sb=StyleBoxFlat.new()
		sb.bg_color=Color(col)
		sb.set_corner_radius_all(r)
		c.draw_style_box(sb,Rect2(x,y,w,h))
func wash(x,y,w,h,a,b,n=64):
	for j in n:rect(x,y+h*j/n,w,h/n+1.,Color(a).lerp(Color(b),float(j)/n))
func line(x,y,u,v,col,w=2.):
	c.draw_line(Vector2(x,y),Vector2(u,v),Color(col),w,true)
func dot(x,y,r,col):
	oval(x,y,r,r,col)
func oval(x,y,w,h,col):
	c.draw_texture_rect(ball,Rect2(x-w,y-h,w*2,h*2),false,Color(col))
func glow(x,y,w,h,col):
	c.draw_texture_rect(soft,Rect2(x-w,y-h,w*2,h*2),false,Color(col))
func arc(x,y,r,a,b,col,w=2.):
	c.draw_arc(Vector2(x,y),r,a,b,38,Color(col),w,true)
func poly(points,col):
	var verts=PackedVector2Array()
	for j in range(0,points.size(),2):verts.append(Vector2(points[j],points[j+1]))
	c.draw_colored_polygon(verts,Color(col))
func at(x=0.,y=0.,a=0.,s=1.):
	c.draw_set_transform(Vector2(x,y),a,Vector2(s,s))
func text(x,y,txt,px,col,centre=true,bold=false):
	var p=Vector2(x,y+px*.33)
	if centre:p.x-=FONT.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
	if bold:c.draw_string_outline(FONT,p,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px,1,Color(col))
	c.draw_string(FONT,p,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(col))
func plus(x,y,r,col):
	poly([x-r,y,x-r*.16,y-r*.16,x,y-r*1.4,x+r*.16,y-r*.16,x+r,y,x+r*.16,y+r*.16,x,y+r*1.4,x-r*.16,y+r*.16],col)

func glyph(i,k,tint):
	match i:
		0:
			var s=k
			poly([-29*s,16*s,-10*s,-20*s,0,-6*s,9*s,-15*s,30*s,16*s],tint)
			dot(6*s,-24*s,4.1*s,tint)
		1:
			for j in 3:
				var p=PackedVector2Array()
				for u in 27:
					p.append(Vector2((u-13)*2.,(j-1)*13.+sin(u*TAU/17.+.7)*4.)*k)
				c.draw_polyline(p,Color(tint),4.3*k,true)
		2:
			arc(0,0,20*k,0.,TAU,tint,5*k)
			dot(0,0,6*k,tint)
		3:
			for side in [-1,1]:
				line(-20*k,-18*k*side,20*k,-18*k*side,tint,5*k)
				line(-18*k*side,-20*k,-18*k*side,20*k,tint,5*k)
			line(-14*k,14*k,14*k,-14*k,tint,4.2*k)

func _mountains(level,start,wave,col):
	var verts=PackedVector2Array([Vector2(-1,337)])
	for j in 121:
		var x=-1.+j*10.8
		var y=start+wave*(sin(x*.018+level*3.)*.36+sin(x*.043-.94*level)*.17+sin(x*.009+level)*.54)
		y+=rng.randf_range(-4.,4.)
		verts.append(Vector2(x,y))
	verts.append(Vector2(1292,337))
	c.draw_colored_polygon(verts,Color(col))

func _pine(x,y,s,col):
	rect(x-2*s,y-43*s,4*s,46*s,col)
	for j in 4:
		var h=y-(82.-j*16.)*s
		var w=(12.+j*3.1)*s
		poly([x,h,x+w,h+32*s,x+3*s,h+29*s,x-w,h+32*s],col)
func _bush(x,y,s,col):
	for j in 18:
		var a=rng.randf_range(-PI,0.)
		var q=rng.randf_range(.4,1.)
		var u=x+s*cos(a)*q
		var v=y+s*sin(a)*q*.67
		dot(u,v,s*rng.randf_range(.14,.39),Color(col).lightened(rng.randf_range(.01,.065)))
		if j%3==0:dot(u,v,s*.068,"b1986d")
func _tiles(x,y,w,h,roof,d=1.):
	var top=Color(roof)
	poly([x-w,y,x-w*.37,y-h,x+w*.37,y-h,x+w,y],top.darkened(.27))
	for j in range(5,-1,-1):
		var k=j/6.
		var half=w*(1.-k*.64)
		var a=y-h*k
		var n=maxi(4,int(half*.23))
		for u in n:
			var xx=x+((u+.5)/n-.5)*2.*half
			var q=a-3.*d*pow(absf((xx-x)/half),3.)
			var col=top.lightened(rng.randf_range(.005,.079))
			rect(xx-half/n,q-h*.19,half*2/n+.7,h*.27,col,2)
			line(xx-half/n,q-h*.17,xx-half/n,q+1.,top.darkened(.16),1.8*d)
	line(x-w,y,x+w,y,DARK,7*d)
	line(x-w,y-2*d,x+w,y-2*d,top.lightened(.2),2.1*d)
	for side in [-1,1]:
		line(x+w*side,y-1,x+w*1.07*side,y-7*d,top.lightened(.28),3.7*d)
		dot(x+w*1.067*side,y-7*d,2.2*d,BRASS)
func _cottage(x,y,s,i,dim=false):
	var roof=["904844","454963","693f57","38606c"][i%4]
	var wall=["ad7461","a0635d","b48364","667086"][i%4]
	rect(x-34*s,y-52*s,68*s,55*s,wall)
	rect(x+15*s,y-78*s,9*s,37*s,DARK)
	poly([x-39*s,y-46*s,x,y-80*s,x+39*s,y-46*s],Color(wall).lightened(.06))
	poly([x-44*s,y-46*s,x-2*s,y-84*s,x+43*s,y-46*s,x+34*s,y-46*s,x-2*s,y-74*s,x-34*s,y-46*s],roof)
	rect(x-35*s,y-50*s,70*s,4*s,Color(roof).darkened(.35))
	rect(x-36*s,y-7*s,72*s,11*s,DARK)
	rect(x-5*s,y-29*s,10*s,27*s,DARK)
	dot(x,y-60*s,4.*s,"ffc870" if i%2 else NIGHT)
	for side in [-1,1]:
		var xx=x+side*19*s
		var yy=y-27*s
		rect(xx-8*s,yy-13*s,16*s,22*s,DARK)
		var lit=(i+side)%3==0
		if not dim and not lit:windows.append([Vector2(xx,yy-2*s),s])
		if lit:glow(xx,yy-2*s,27*s,28*s,"ff972d90")
		for h in [-1,1]:
			rect(xx+(h*3.8-3.)*s,yy-10*s,5.8*s,15*s,LIGHT if lit else "334c60",1)
func _bell_tower():
	rect(31,136,86,202,"8d5650")
	rect(31,166,47,184,"ae7663")
	for j in 5:
		rect(31,201+j*32,86,5,"734647")
	for x in [35,108]:
		rect(x,125,8,188,"633c3b")
		rect(x+1,130,2,165,"d48a51")
		for y in [161,237]:rect(x-4,y,15,10,"dda261")
	rect(48,114,51,68,DARK)
	oval(73,123,26,23,DARK)
	_tiles(74,117,65,46,"384a59")
	rect(68,52,12,23,"784d47")
	dot(74,51,8,BRASS)
	dot(74,45,3,LIGHT)
	_tiles(74,205,62,25,"445365")
	dot(74,243,26,COPPER)
	dot(74,243,22,"eca855")
	dot(74,243,19,"ffdea0")
	for j in 12:
		var u=j*TAU/12.
		line(74+15*cos(u),243+15*sin(u),74+17.5*cos(u),243+17.5*sin(u),NIGHT,2.2)
	line(74,243,67,249,NIGHT,3.5)
	line(74,243,79,230,NIGHT,2.5)
	dot(74,243,2.3,NIGHT)
func _lighthouse():
	var x=560
	for j in 6:
		var y=161+j*17
		var w=13+j*1.71
		poly([x-w,y,x+w,y,x+w+1.8,y+18,x-w-1.8,y+18],"f2c996" if j%2==0 else "bf5240")
	poly([x+5,161,x+13,161,x+24,264,x+9,264],"59244558")
	rect(555,200,7,12,DARK,3)
	rect(553,246,13,23,DARK,5)
	rect(541,133,38,34,"84443f")
	rect(544,135,31,23,"feca6c")
	poly([536,135,560,110,584,135],"94373b")
	for xx in [543,553,566,576]:rect(xx,132,3,27,DARK)
	for i in 9:rect(531+i*7,148,1.6,19,DARK)
	rect(529,164,61,7,DARK,3)
	rect(528,150,61,2,DARK)
	rect(559,102,2,15,BRASS)
	dot(560,101,3,BRASS)
	for j in 18:
		var xx=rng.randf_range(498,628)
		var yy=271-23.*(1.-absf(xx-560)/70.)
		oval(xx,yy,rng.randf_range(9,22),rng.randf_range(10,18),"39425a")
	oval(560,272,70,13,"353a55")
	for j in 11:rect(rng.randf_range(473,608),282+j*3,rng.randf_range(21,82),1.6,"8f9da3a4")
func _kitchen():
	rect(1046,208,215,208,"a55c46")
	wash(1052,225,199.,189.,"8f4744","db8d56")
	rect(1059,138,36,99,"73434b")
	for j in 5:rect(1062+(j%2)*9,151+12*j,17,9,"93504a")
	rect(1053,132,48,14,"d69d79",4)
	_tiles(1150,218,128,84,"a64d43")
	_tiles(1150,248,134,35,"4b4354")
	for x in [1052,1248]:rect(x,252,9,158,"693b37")
	rect(1040,389,222,24,"59373c")
	rect(1042,385,212,7,"b36541")
	rect(1072,258,153,115,"793e34",7)
	wash(1079,265,138.,104.,"da7042","ffd77f")
	for u in [1085,1205]:
		for y in [271,323]:rect(u,y,10,40,"ffdb98",2)
	for j in 4:
		var x=1080+j*34
		rect(x,263,34,28,"b1463a" if j%2==0 else "e8bc88")
		oval(x+17,291,17,10,"b1463a" if j%2==0 else "e8bc88")
	rect(1063,366,170,12,"653931",3)
	rect(1063,365,170,5,"f7b965",2)
	for j in 6:
		var xx=1081+j*28
		dot(xx,244,5.5,LIGHT)
		glow(xx,244,22,24,"ffad54aa")
	for j in range(0,18):
		var x=1046+j*11.6
		var y=rng.randf_range(369,389)
		dot(x,y,rng.randf_range(7,14),"465c4a")
		dot(x,y-4,3,"ffd478" if j%2 else "ff8573")
	rect(1038,388,227,13,"844834")
	line(1043,390,1260,390,"efab6d",2.)
	rect(1113,178,78,56,"553434",8)
	rect(1116,181,72,50,"96503b",6)
	text(1152,205,"灶间",22,IVORY,true,true)
func road(x):
	var heights=[354.,354.,432.,459.,420.,424.]
	var xs=[-20.,194.,443.,681.,927.,1300.]
	for i in 5:
		if x<=xs[i+1]:return lerpf(heights[i],heights[i+1],smoothstep(xs[i],xs[i+1],x))
	return 424.
func _pier():
	for x in range(-10,1300,61):
		var y=road(x)
		rect(x-6,y,13,105,NIGHT)
		rect(x-4,y,4,99,"61454a")
		rect(x-10,y+80,23,7,"25354e")
		line(x-7,y+42,x+50,road(x+58)+77,DARK,6.)
	for j in range(-1,65):
		var x=j*20
		var y=road(x)
		var z=road(x+21)
		poly([x,y+4,x+21,z+4,x+21,z+48,x,y+48],NIGHT)
		poly([x,y,x+21,z,x+21,z+31,x,y+31],["955e50","825651","92564a"][posmod(j,3)])
		poly([x+1,y+2,x+20,z+2,x+20,z+11,x+1,y+11],"bf805f")
		poly([x+1,y+29,x+20,z+29,x+20,z+37,x+1,y+37],"573e46")
		for m in 3:
			var dx=rng.randf_range(1.,7.)
			var dy=rng.randf_range(7.,27.)
			line(x+dx,y+dy,x+dx+11,y+dy+.5*(z-y),"d697603b",1.9)
		dot(x+10,y+27,1.6,"482932")
	for j in range(0,1280,83):
		var y=road(j)
		rect(j-6,y-46,10,51,"502d38")
		rect(j-6,y-47,12,5,"d18553")
		line(j,y-35,j+41,road(j+41)-23,"4d3738",3.)
		line(j+41,road(j+41)-23,j+83,road(j+83)-35,"4d3738",3.)
		if j%2:dot(j,y-48,4,"e69955")

func bake(canvas):
	c=canvas
	windows.clear()
	rng.seed=371
	var top=["243357","162d42","202a51"][weather]
	var pink=["f98b73","9697b5","b3779c"][weather]
	wash(0.,0.,1280.,194.,top,pink)
	wash(0.,192.,1280.,136.,pink,"ffca7e")
	for j in 162:
		var x=rng.randf_range(0,1280)
		var y=rng.randf_range(0,143)
		dot(x,y,rng.randf_range(.4,1.7),Color(1.,.91,.76,rng.randf_range(.22,.71)))
	for j in 33:
		var x=rng.randf_range(0,1280)
		var y=rng.randf_range(93,213)
		var w=rng.randf_range(14.,177.)
		oval(x,y,w,rng.randf_range(1.,6.),"ffce9a33")
	for n in range(1,4):
		oval(771,158,62.+n*25.,64.+n*24.,"ffd49113")
	glow(771,158,185,178,"ffcb8155")
	dot(771,158,52,"fff4bc")
	oval(787,181,100,2,"ffd59e")
	oval(736,188,86,2,"fff1c6")
	_mountains(1,229.,59.,"ba787d")
	_mountains(2,248.,45.,"886484")
	_mountains(3,274.,49.,"4f5572")
	for j in range(50):
		var x=rng.randf_range(0,1280)
		var y=rng.randf_range(271,297)
		_pine(x,y,rng.randf_range(.41,1.36),"354664")
	for j in 25:
		_cottage(j*51+12,289+4*sin(j*1.7),rng.randf_range(.41,.65),j,true)
	wash(0.,282.,1280.,200.,"927285","2c556c")
	wash(0.,478.,1280.,346.,"2c556c","173347")
	for j in 513:
		var x=rng.randf_range(0.,1280.)
		var y=rng.randf_range(284.,607.)
		var l=rng.randf_range(3.,47.)
		rect(x,y,l,rng.randf_range(.4,2.8),"50477288" if j%2 else "fbddbc44")
		if absf(x-771.)<77.:rect(x,y,l*.6,1.8,"ffe692a4")
	_lighthouse()
	for j in 24:
		var x=j*17.
		var y=road(x)-7
		oval(x,y,26,rng.randf_range(25,46),"253e56")
		_pine(x,y-21,rng.randf_range(.38,1.21),"243955")
	for j in 9:_cottage(24+j*42,road(j*42+24)-15,rng.randf_range(.72,1.19),j)
	_bell_tower()
	for j in 11:_bush(4+j*37,road(j*37+4)-10,rng.randf_range(11.,37.),"24434a")
	for j in 6:_cottage(911+j*61,road(911+j*61)-23,1.22+sin(j)*.3,j)
	_kitchen()
	_pier()
	for i in 4:
		var p=POSTS[i]
		var x=p.x-64
		var y=road(x)
		rect(x-7,p.y-87,15,y-p.y+94,DARK,4)
		rect(x-4,p.y-88,5,y-p.y+94,"744443",2)
		for yy in [p.y-89,p.y-61,y-19]:
			rect(x-11,yy,23,8,BRASS,2)
			rect(x-11,yy+5,23,5,COPPER,2)
		line(x,p.y-28,x+47,p.y-72,DARK,10.)
		line(x,p.y-28,x+47,p.y-72,"ba7450",2.)
		rect(x-9,p.y-81,92,13,DARK,5)
		rect(x-8,p.y-78,87,4,"bc7751",2)
		rect(x+61,p.y-80,5,29,BRASS)
		dot(x+63,p.y-58,5,BRASS)
		# A few flowers on a stone planter.
		oval(x,y+3,24,7,"192934")
		rect(x-14,y-17,28,25,"8c5344",4)
		rect(x-17,y-20,34,7,"ed9961",2)
		for j in 17:
			var u=rng.randf_range(-13,13)
			var v=rng.randf_range(-3,13)
			dot(x+u,y-21-v,6,"315758" if j%2 else "427464")
			if j%4==0:dot(x+u,y-26-v,3.5,"ffb144" if j%3 else "f1755a")
	for s in range(0,2):
		var x=974+s*49
		rect(x-5,391,10,37,"4c3b44")
	rect(963,386,71,17,"e8c994",2)
	for j in 4:
		var x=964+17*j
		poly([x,387,x+8,387,x+15,402,x+7,402],"bf4943")
	for x in [10,1220]:
		for j in 5:_bush(x+14*j,553+9*cos(j),42.,"25444a")
	for j in 2100:
		var x=rng.randf_range(0.,1280.)
		var y=rng.randf_range(0.,590.)
		dot(x,y,rng.randf_range(.4,1.45),"f3d5af18" if j%3 else "19223814")
	c=null
func _lantern(i,x,y,a,k,on):
	var col=TINT[i]
	var rim=FILL[i]
	at(x,y,a,k)
	if on:glow(0,0,113,111,Color(1.,.68,.26,.65))
	else:oval(1,6,50,55,"0e1b2577")
	for j in range(-2,3):
		var endx=j*4.1
		line(0,37,endx,62-abs(j)*3,"853331",3.)
		line(-1,39,endx,61-abs(j)*3,"ed7754",1.8)
	arc(0,-48,10,PI,TAU,"ffda88",3.2)
	rect(-24,-49,48,19,DARK,6)
	rect(-20,-45,40,4,BRASS,2)
	rect(-22,35,44,13,DARK,4)
	rect(-19,40,38,4,BRASS,2)
	oval(0,0,48,42,rim)
	oval(0,-1,45,40,col)
	for z in [-1,1]:
		oval(z*19,0,24,38,rim)
		oval(z*18,-1,23,37,col)
		oval(z*38,0,3,16,Color(1.,.95,.77,.48))
	dot(0,0,35,rim)
	dot(0,0,32,"ffdb86" if on else IVORY)
	glyph(i,.87,rim)
	for z in [-1,1]:
		rect(-27,-37 if z<0 else 34,54,5,BRASS,2)
	dot(0,51,5,BRASS)
	at()

func _tower(t,ring):
	var k=sin(t*9)*.27*ring
	at(74,126,k)
	line(0,-3,0,17,BRASS,6)
	dot(0,41,7,AMBER)
	oval(0,22,16,17,"dc873f")
	oval(-3,20,11,13,"ffcb69")
	poly([-15,17,15,17,20,36,-21,36],"e7a046")
	line(-9,15,-12,33,"ffdc80",5)
	rect(-24,34,48,7,BRASS,3)
	rect(-23,35,46,2,LIGHT,1)
	at()
	glow(74,155,72,76,Color(1.,.53,.19,.28+.61*ring))
	if ring>.06:
		for j in 2:
			var r=30+(1.-ring)*30+j*11
			for angle in [0.,PI]:arc(74,155,r,angle-.56,angle+.56,Color(1.,.87,.53,ring*.8),2.4)

func _steam(t):
	for j in 5:
		var u=fposmod(t*.277+j*.2,1.)
		oval(1072+u*56+sin(u*8)*8,128-119*u,12+23*u,7+11*u,Color(.85,.83,.81,.41*(1.-u)))

func _girl(t,sign_id,wave,warmth):
	# Yellow hairclips, open window, the little semaphore at the kitchen.
	glow(1143,329,154,120,Color(1.,.63,.22,.25+.37*warmth))
	var y=331.+sin(t*2.8)*1.65-4.*wave
	at(1142,y)
	for z in [-1,1]:
		dot(21*z,-12,11,"4d302d")
		dot(17*z,-15,5,"de5f37")
		dot(17*z,-15,2,"ffdb7d")
		oval(13*z,20,9,10,"a44132")
	rect(-14,11,28,22,"af4135",6)
	poly([-11,13,11,13,0,25],IVORY)
	dot(0,-2,22,"4d302d")
	oval(0,2,20,17,"ffbe80")
	for i in 5:dot(-15.+7.5*i,-11.-3.*cos(i-2),6.4,"4d302d")
	for z in [-1,1]:
		oval(14*z,8,3.6,2.5,"e9855c")
		if fposmod(t,3.56)>.15:oval(8*z,2,2.,3.8,"402f31")
		else:line(8*z-2.,2.,8*z+2.,2.,"402f31",1.8)
	arc(0,7,4.,.35,2.85,"8e4034",1.7)
	dot(19,22,7,"ffc689")
	at()
	var waving=sign_id>=0
	var q=.55+wave*.78 if waving else .13+sin(t*2.)*.13
	var hand=Vector2(1124.-19.*sin(q),y+17.-18.*sin(q))
	line(1128,y+21,hand.x,hand.y,"bb4934",12.)
	var a=-.29-.26*sin(t*8.) if waving else -.81+.072*sin(t*2.2)
	at(hand.x,hand.y,a)
	line(0,5,0,-61,"61312c",4)
	line(-1,4,-1,-60,"eda04c",2)
	dot(0,-61,4,BRASS)
	dot(0,0,7,"ffc689")
	var edge=-45.-6.*sin(t*4.7)
	poly([-2,-57,edge,-64,edge+3,-22,-2,-17],IVORY)
	if waving:
		rect(-40,-54,36,30,FILL[sign_id],3)
		c.draw_set_transform(hand+Vector2(-23,-39).rotated(a),a)
		glyph(sign_id,.53,IVORY)
	else:
		for j in 3:line(-8-j*13,-54,-8-j*13,-22,"ce4934",7.)
	at()
	if waving:
		for j in 6:
			var xx=1081+j*28
			dot(xx,244,5.1,LIGHT)
			glow(xx,244,20,23,"ffad54b1")
		for z in 3:plus(1083+z*19,263+sin(t*4+z)*12,3.+wave*4.,LIGHT)

func _walker(x,y,bob,coat,number):
	# Articulated walk. Each boot lifts during swing, then stays planted.
	var phase=bob*10
	oval(x,y+1.,23.,5.,"19243572")
	for side in [-1,1]:
		var hip=Vector2(x+side*4.,y-20.)
		var foot=Vector2(x+side*(4.+8.*sin(phase)),y-2.-maxf(0.,side*cos(phase))*7.)
		var knee=hip.lerp(foot,.49)+Vector2(4.,-.25)
		c.draw_line(hip,knee,NIGHT,7.2,true)
		c.draw_line(knee,foot,NIGHT,6.4,true)
		oval(foot.x+2.,foot.y,6.,3.,DARK)
	at(x,y-28.-absf(sin(phase))*1.8)
	rect(-15,-13,30,27,coat,9)
	rect(-18,-10,8,20,"bc7543",3)
	rect(-12,-11,8,23,"e39d4c",3)
	oval(2,-19,14,13,"f8b578")
	oval(-5,-22,9,12,"442a29")
	oval(10,-19,1.5,2.7,NIGHT)
	if number==0:
		poly([-19,-27,0,-38,19,-27],"d18a44")
		oval(0,-26,21,4,"ffd479")
		oval(0,-30,9,3,"f6ac51")
	else:
		oval(1,-31,16,7,"375271")
		oval(6,-27,17,3,NIGHT)
	rect(-13,-11,26,4,"ffe09a",2)
	var hand=Vector2(16+4.*cos(phase),2.+4.*sin(phase))
	c.draw_line(Vector2(-2,-6),hand,Color(coat).lightened(.12),8,true)
	c.draw_circle(hand,4.3,Color("ffce86"))
	if number==0:
		arc(hand.x,hand.y+8,6,PI,TAU,BRASS,2.)
		glow(hand.x,hand.y+12,35,35,"ffbc4acb")
		oval(hand.x,hand.y+12,7.,8.,LIGHT)
		rect(hand.x-6,hand.y+4,12,3,COPPER)
	at()

func _tender(x,y,t):
	at(x,y+2.2*sin(t*1.91),.047*sin(t*2.17))
	oval(2,4,31,3.3,"3f4365")
	poly([-28,-9,28,-9,22,-1,-18,-1],"272e3b")
	rect(-14,-18,25,11,"894f43",2)
	rect(-10,-15,6,6,LIGHT)
	rect(-2,-15,5,6,"ffad55")
	rect(-17,-20,31,4,"393348",1)
	rect(8,-42,2,32,DARK)
	poly([10,-39,25,-12,10,-12],"ffe5ac")
	poly([7,-41,-9,-36,7,-33],"bc5a3f")
	line(-28,-8,29,-8,"f6ad67",1.8)
	glow(-5,-12,26,19,"ffbb57a1")
	for j in 3:
		line(-14-4*j,j*4+6,11-j*2,j*4+6,"ffc57377",1.6)
	at()

func _dusk(energy,t):
	# Four stops bring the sun down. The lamps and the kitchen stay warm.
	rect(0,0,1280.,800.,Color(.04,.087,.23,.47*energy))
	glow(771,158,211.,127.,Color(.99,.74,.48,.22*energy))
	dot(771,158,51.,Color(.99,.85,.73,.8*energy))
	for j in 31:
		var x=fposmod(575+j*223,1260)
		var y=13+posmod(j*31,137)
		var k=energy*(.7+.27*cos(j+t*1.7))
		dot(x,y,1.6,Color(1.,.91,.67,k))
	for j in 16:
		var x=70+71*j+27.*sin(t*.64+j*.75)
		var y=road(x)+sin(t*1.1+j*.87)*42+50.
		var k=.71+.25*cos(t*2.32+.51*j)
		glow(x,y,9.,9.,Color(1.,.68,.19,energy*k*.76))
		dot(x,y,1.7,Color(1.,.88,.42,energy*k))
	_tender(534+13.*cos(t*.34),326,t)
	_tender(790+20.*sin(t*.41),370.,t-.8)


func _atmosphere(t,energy):
	_dusk(energy,t)
	for j in 11:
		var x=40.+j*113
		var y=47.+46*sin(j*4.5)
		var k=sin(t*1.74+j*3.3)
		if k>.03:plus(x,y+k*3.,3.*k,WHITE)
	for j in 4:
		var x=1194-fposmod(t*21.+88.*j,1034.)
		var y=133.+24.*sin(j*4.3)+8.*cos(t*1.4+j)
		for side in [-1,1]:line(x,y,x+8*side,y-3.+sin(9*t-.34*j)*4.,"573f59",1.8)
	var beam=-.19+.09*sin(t*.84)
	at(560,145,beam)
	poly([0,-1,484,-42,484,26,0,1],"fff4ad1b")
	poly([0,-1,456,-31,456,-12,0,1],"fff4ad11")
	at()
	glow(560,144,91,84,"ffcc4fa2")
	dot(560,144,7.4,LIGHT)
	for j in 34:
		var x=26+fposmod(157*j+t*(8+cos(j)*4),1210.)
		var y=513+sin(j*1.23)*44+sin(t*3+j)*4.
		line(x,y,x+15+6.*cos(t+j),y,"86c9cb70",1.8)
	for j in 12:
		var x=699+sin(j*21.+t*.42)*82.
		var y=292.+j*6.+1.6*cos(t*2+j)
		line(x,y,x+33+sin(j)*12,y,"ffdf8daa",2)
	if weather==1:
		for j in 49:
			var x=1300.-fposmod(57*j+77*t,1310.)
			var y=fposmod(19.*j+240*t,575.)
			line(x,y,x-4.,y+12.,"d1ddea7d",1.4)
	elif weather==2:
		for j in 38:
			var x=fposmod(t*32.+101*j,1321.)-20.
			var y=308.+132.*sin(j*4.3)+20.*sin(t*1.14+j)
			oval(x,y,4.,1.9+.6*sin(t+j),"ffa4588d")
	for row in windows:
		var q=row[0]
		var k=row[1]
		if energy<.01:break
		for u in [-1,1]:rect(q.x+(u*3.8-3.)*k,q.y-8*k,5.8*k,15*k,Color(1.,.84,.41,energy))
		glow(q.x,q.y,22*k,24*k,Color(1.,.68,.32,energy*.6))

func _lamp_light(i,p,light,flare,angle,t):
	var x=p.x
	var y=p.y
	var floor_y=road(x)
	poly([x-18,y+11,x+18,y+11,x+69,floor_y+16,x-69,floor_y+16],Color(1.,.62,.14,.24*light))
	glow(x,y+41,119.,127.,Color(1.,.48,.13,.73*light))
	glow(x,floor_y+21,128,31,Color(1.,.74,.28,.83*light))
	oval(x,floor_y+16,63.,14.,Color(1.,.83,.41,.44*light))
	c.draw_set_transform(Vector2(x,floor_y+13),0.,Vector2(.83,.41))
	glyph(i,1.,Color(1.,.97,.64,.96*light))
	at()
	for j in 7:
		var x0=x+sin(t*1.62+3.7*j)*13
		var y0=floor_y+68.+j*8.+sin(t*2.4+j)*3.
		var w=4.+(8.+2.*sin(j+t))*(6-j)
		if y0<590:oval(x0,y0,w,1.8,Color(1.,.76,.36,light*.68))
	if flare>.02:
		glow(x,y,147.,142.,Color(1.,.89,.51,flare*.51))
		for n in 11:
			var h=TAU*n/11.+.23
			var r=41.+(1.-flare)*(48.+12.*sin(n*4.91))
			plus(x+cos(h)*r,y+sin(h)*r-10.*(1.-flare),5.*flare,IVORY)
	_lantern(i,x,y,angle,1.,true)
	if flare>.02:arc(x,y,52.+(1.-flare)*24.,0.,TAU,Color(1.,.84,.45,flare),3.)

func _socket(i,p,lit,wrong):
	var col=LIGHT if lit else IVORY
	var wiggle=sin(wrong*31.)*6.*wrong
	at(p.x+wiggle,p.y)
	if lit:glow(0,0,90.,90.,"ffc058ce")
	dot(0,3,51,DARK)
	dot(0,0,48,BRASS if lit else "9ca9a5")
	dot(0,0,44,TEAL if lit else "20364d")
	for j in 16:
		var h=j*TAU/16.
		arc(0,0,39,h,h+.18,Color("ffc472") if lit else "90acbb",2.1)
	glyph(i,1.,col)
	if wrong>.02:arc(0,0,51,0,TAU,Color(1.,.49,.27,wrong),4.)
	rect(-45,57,90,36,"172e39ef",13)
	text(0,74,NAMES[i],20,col)
	at()
func _chain(v,t):
	for j in 31:
		var x=108.+j*35.
		var light=v.heat[clampi(int((x-70)/253),0,3)]
		if light<=0:continue
		var y=road(x)+39.
		var k=clampf(light*1.6-.52*(1.+sin(j*.71+1.1*t)),0,1.)
		glow(x,y,18.,13.,Color(1.,.72,.24,k*.73))
		dot(x,y,3.2,Color(1.,.95,.59,k))
func paint(canvas,v):
	c=canvas
	var t=v.time
	var energy=v.heat[0]+v.heat[1]+v.heat[2]+v.heat[3]
	energy*=.25
	_atmosphere(t,energy)
	_steam(t)
	_tower(t,v.ring)
	_chain(v,t)
	for i in 4:
		if v.fixed[i]:
			var angle=sin(t*2.28+1.7*i)*.048+v.flash[i]*sin(v.flash[i]*14.)*.091
			_lamp_light(i,POSTS[i],v.heat[i],v.flash[i],angle,t)
		else:_socket(i,POSTS[i],v.select==i and v.assist() or v.over==i,v.reject[i])
	var flag=v.flag
	if v.phase=="done" and flag<0:flag=3
	_girl(t,flag,v.ring,energy)
	if v.phase!="hang":
		for j in 2:
			var f=clampf((v.walk-.68*j)/5.91,0.,1.)
			var x=lerpf(14.,1148.-j*57.,smoothstep(0.,1.,f))
			_walker(x,road(x)+24.,v.walk if f<1. else 0.,"26676b" if j else "ae4c32",j)
		if v.walk>6.6:
			for n in 4:plus(1058+37*n,365.+7.*sin(n+t*4.),5,LIGHT)
	_hud(v)
	c=null
func _hud(v):
	var busy=v.phase=="hang"
	rect(124,22,547,62,"102334d9",23)
	rect(138,38,4,30,BRASS,2)
	if v.guide_boat:text(157,51,["晚霞","阵雨","落叶"][weather]+"  /  接船",25,IVORY,false,true)
	elif v.practice:text(157,51,["余晖班","阵雨班","落叶班"][weather]+"  /  巡灯",25,IVORY,false,true)
	else:text(157,51,"看得见的钟声",26,IVORY,false,true)
	for i in 4:
		var x=393+i*72
		var lit=v.fixed[i]
		dot(x,53,21.,TINT[i] if lit else "456373")
		at(x,53)
		glyph(i,.53,LIGHT if v.flag==i else (DARK if lit else IVORY))
		at()
		if v.flag==i:arc(x,53,25,0,TAU,LIGHT,2.)
	rect(v.EXIT.position.x,v.EXIT.position.y,v.EXIT.size.x,v.EXIT.size.y,"183740ee",21)
	text(v.EXIT.get_center().x,v.EXIT.get_center().y-1.,"离开",23,IVORY)
	if busy:
		rect(31,584,1218,191,"0e2332de",30)
		rect(30,576,1220,191,"173942",30)
		rect(43,587,737,169,"102b35",23)
		for j in 4:
			var i=v.order[j]
			var p=v.grip(i)
			var key=v.key and v.focus==j
			if key or i==v.select or i==v.hover:
				rect(p.x-79.,594.,158.,155.,TEAL,24)
				if key:rect(p.x-27.,592.,54.,4.,BRASS,2)
			oval(p.x,p.y+46,61.,9.,"0b2029")
			if v.fixed[i]:
				dot(p.x,p.y,29.,TEAL)
				line(p.x-13,p.y,p.x-5,p.y+9,SEA,4.)
				line(p.x-5,p.y+9,p.x+16,p.y-12,SEA,4.)
			elif not v.drag or v.select!=i:
				var floaty=sin(v.time*2.5+j)*2.
				_lantern(i,p.x,p.y+floaty,-.023*sin(v.time*2+j),1.14 if v.select==i else 1.04,false)
			if v.key:
				dot(p.x-62.,p.y-47.,15.,TEAL)
				text(p.x-62.,p.y-47.,str(j+1),18,IVORY)
		text(815,617,"麦芽   /   厨房的窗口" if not v.practice else "麦芽   /   巡灯簿",21,BRASS,false)
		var msg="把灯拖到同样形状的灯架上。"
		var hint="也可以先点灯，再点灯架。"
		if v.key:
			msg="按 1 到 4 选灯，再选灯架。"
			hint="左右移动，按空格挂灯。"
		if v.select>=0:
			msg="这盏灯该挂在哪里？"
			if not v.key:hint="认准灯面镂空的形状。"
		elif v.done_count>0:
			msg=["","一盏了。我在厨房能看见。","再亮两盏，他们就能回家了。","还剩一盏。"][v.done_count]
		if v.help_time>0:msg=v.tip
		elif v.idle>6. and not v.key:hint="不确定时，拿住灯等一会儿。"
		text(815,669,msg,25,IVORY,false,true)
		text(815,718,hint,21,"c6e4d4",false)
		if v.key and v.select>=0:
			for n in 4:
				if v.fixed[n]:continue
				var hint_at=POSTS[n]
				dot(hint_at.x+44,hint_at.y-37.,15.,TEAL)
				text(hint_at.x+44,hint_at.y-37.,str(n+1),18,IVORY)
			var atp=POSTS[v.focus]
			arc(atp.x,atp.y,58.,0.,TAU,LIGHT,4.)
			dot(atp.x+44,atp.y-37.,15.,LIGHT)
			text(atp.x+44,atp.y-37.,str(v.focus+1),18,INK)
		if v.drag:
			var p=v.tip_pos
			glow(p.x,p.y,99.,105.,"ffb751ba")
			_lantern(v.select,p.x,p.y,-.071+sin(v.time*9)*.091,1.25,false)
	else:
		rect(47,589,1186,171,"152f3af2",27)
		text(82,631,"麦芽   /   厨房的窗口",21,BRASS,false)
		if v.phase in ["watch","echo","land"]:_relay_hud(v)
		elif v.phase=="reply":
			text(82,685,"看我的旗。你们到哪儿了？",29,IVORY,false,true)
			text(82,727,"每个路口都有人应一声。",20,"b6dbcc",false)
			for i in 4:
				var p=Vector2(767.+121*i,657.)
				dot(p.x,p.y,34.,TINT[i] if i<=v.flag else "315061")
				at(p.x,p.y)
				glyph(i,.77,DARK if i<=v.flag else "b3c5bc")
				at()
				text(p.x,p.y+55,NAMES[i],20,IVORY)
		else:
			text(82,684,"最后一班也靠岸了。我去给他们盛汤。" if v.guide_boat else "哥，饭再热一遍吧。下夜班的船工回来了。",25,IVORY,false,true)
			text(82,726,"再点一盏灯，看麦芽挥旗回应。" if not v.key else "按 1 到 4 可以再听一次回应。",20,"b6dbcc",false)
			rect(v.NEXT.position.x,v.NEXT.position.y,v.NEXT.size.x,v.NEXT.size.y,BRASS,24)
			text(v.NEXT.get_center().x,v.NEXT.get_center().y,"收好灯罩图" if not v.practice else "记下这一班",26,DARK,true,true)


func _relay_hud(v):
	var answering=v.phase=="echo"
	var help=v.light_hint()
	for i in 4:
		var p=POSTS[i]
		if v.reject[i]>0.:arc(p.x,p.y,68.,0,TAU,"f99875",4.)
		elif help and i==v.tune[v.beat]:arc(p.x,p.y,70.+3.*sin(v.time*5.),0,TAU,LIGHT,5.)
		elif answering and v.key and v.focus==i:arc(p.x,p.y,66.,0,TAU,SEA,4.)
		if v.key and answering:
			dot(p.x+52,p.y-55,17.,LIGHT)
			text(p.x+52,p.y-55,str(i+1),19,INK)
	var msg="看这边，记住灯亮的顺序。"
	var hint="轮到你了，就照着点亮栈桥上的灯。"
	if v.phase=="land":
		msg="再走几步就到家了。"
		hint="船工们已经看见厨房的窗户。"
	elif answering:
		msg="轮到你了。按顺序点灯。"
		if help:msg="下一盏是「"+NAMES[v.tune[v.beat]]+"」。"
		hint="按 1 到 4 点灯，按 R 再看。" if v.key else "忘了就再看一遍，前面点亮的都算。"
		rect(v.NEXT.position.x,v.NEXT.position.y,v.NEXT.size.x,v.NEXT.size.y,BRASS,24)
		text(v.NEXT.get_center().x,v.NEXT.get_center().y,"再看一遍",26,DARK,true,true)
	text(82,683,msg,26,IVORY,false,true)
	text(82,724,hint,20,"b6dbcc",false)
	for j in v.tune.size():
		var i=v.tune[j]
		var x=516.+j*74.
		var show=j<v.beat or (v.phase=="watch" and j<v.played) or (help and j==v.beat)
		dot(x,679,30.,TINT[i] if show else "315061")
		if show:
			at(x,679)
			glyph(i,.72,DARK)
			at()
		else:text(x,679,str(j+1),22,IVORY)
		if answering and j==v.beat:arc(x,679,34.,0.,TAU,LIGHT,3.)
		if j<v.beat:line(x-11,722,x+11,722,SEA,4.)
