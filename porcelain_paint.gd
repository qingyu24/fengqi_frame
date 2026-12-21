extends Node2D
## Painted once into a small viewport. Four fragments sample this same fired
## surface, right down to the missing half of a brush stroke at each break.
const DEEP=Color("123d77")
const BLUE=Color("285999")
const MIST=Color("a6d1d6")
const PALE=Color("fff9e2")
const GILT=Color("eaa756")
const SKY=Color("9ccad4")
const R=220.
var motif=0
var rng=RandomNumberGenerator.new()

func circle(p,r,c):
	draw_circle(p,r,c,true,-1,true)

func spot(p,w,h,angle,c):
	draw_set_transform(p,angle,Vector2(w,h)/16.)
	circle(Vector2.ZERO,16.,c)
	draw_set_transform(Vector2.ZERO)

func band(r,width,c):
	draw_arc(Vector2.ZERO,r,0,TAU,194,c,width,true)

func brush(path,c,thick=4.):
	draw_polyline(PackedVector2Array(path),c,thick,true)

func petal(at,a,w,h,c):
	var q=Vector2.from_angle(a)
	var p=q.orthogonal()
	draw_colored_polygon(PackedVector2Array([at,at+q*h*.21+p*w*.81,at+q*h*.52+p*w,at+q*h*.85+p*w*.61,at+q*h,at+q*h*.8-p*w*.6,at+q*h*.63-p*w,at+q*h*.27-p*w*.49]),c)

func bloom(p,r,c):
	for k in 5:
		var n=Vector2.from_angle(k*TAU/5.+p.x*.24)
		circle(p+n*r*.52,r*.53,c)
		brush([p+n*.11*r,p+n*r*.53],Color("ffd093"),r*.13)
	circle(p,r*.23,Color("bd5e35"))

func landscape():
	var reverse=1 if motif%2==0 else -1
	var sun=Vector2((61+sin(motif*1.3)*30)*reverse,-85)
	circle(sun,36.,Color("fff4d8"))
	circle(sun,31.,[Color("e88641"),Color("fff2b5"),GILT,Color("ffb254"),Color("ddece1")][motif])
	if motif==1:
		for i in 33:
			var p=Vector2(rng.randf_range(-149.,149.),rng.randf_range(-148.,-14.))
			if p.length()<150.:circle(p,rng.randf_range(.77,1.79),PALE)
	for i in 9:
		spot(sun+Vector2(-25.+i*4.,i*3.),22.-i,1,sin(i*.4)*.06,Color("fff5d789"))
	for layer in 3:
		var path=PackedVector2Array()
		var ink=[Color("75b2c2"),Color("3e89ac"),Color("20578d")][layer]
		for i in 135:
			var x=-166.+i*2.48
			var f=x*.039+motif*.57+layer*1.9
			var y=-62.+layer*22.+sin(f)*18.+cos(f*2.+4.)*6.+sin(f*5.)*2.4+rng.randf_range(-1.,1.)+40.*exp(-pow(x/59.,2))
			path.append(Vector2(x,y))
			if i>0 and i%2==0:
				brush([Vector2(x,y),Vector2(x-14.,y+31.)],Color(ink,.25),2.)
		path.append(Vector2(167.,10.))
		path.append(Vector2(-166.,10.))
		# Clip mountain strata with concentric rim bands later on.
		for i in 135:path[i].y=minf(path[i].y,5.)
		draw_colored_polygon(path,ink)
		for i in 69:
			var j=rng.randi_range(1,130)
			var pos=path[j]
			brush([pos,pos+Vector2(-5.,6.+6.*rng.randf())],Color(PALE,.22),rng.randf_range(1.,2.4))
			if absf(pos.x)>57.:
				var h=rng.randf_range(5.,17.)
				for b in 3:
					petal(pos-Vector2.UP*h*(.12-b*.23),-PI/2,h*.19,h*.62,ink)
		for i in 14:
			var center=Vector2(rng.randf_range(-117.,117.),-30.+16.*layer+rng.randf_range(-8.,7.))
			spot(center,rng.randf_range(12.,54.),rng.randf_range(.6,2.3),0.,Color(PALE,.39))
	for i in 141:
		var x=rng.randf_range(-157.,157.)
		var y=rng.randf_range(13.,168.)
		var z=Vector2(x,y)
		if z.length()>153.:continue
		spot(z,rng.randf_range(3.,34.),rng.randf_range(.55,1.74),.01,Color([MIST,PALE,BLUE,DEEP][i%4],rng.randf_range(.35,.84)))
	for i in 24:
		spot(Vector2(sun.x+rng.randf_range(-18.,18.),11.+i*3.),rng.randf_range(4.,17.),1.25,0.,Color("ffc872c2"))

func boat(at,s):
	draw_set_transform(at,0.,Vector2(s,s))
	var o=PackedVector2Array([Vector2(-58,-5),Vector2(-34,1),Vector2(32,1),Vector2(57,-4),Vector2(47,5),Vector2(27,11),Vector2(-22,11),Vector2(-46,7)])
	draw_colored_polygon(o,DEEP)
	brush([Vector2(-46,1),Vector2(-22,6),Vector2(38,4)],GILT,2.7)
	brush([Vector2(-5,3),Vector2(-5,-86)],DEEP,4.)
	brush([Vector2(-5,-68),Vector2(-43,-1)],BLUE,1.6)
	for i in 5:
		var b=i*13.-72.
		var w=13.+sin(i*.54)*25.+i*.71
		var left=-3.-i*1.75
		var corners=PackedVector2Array([Vector2(left,b),Vector2(w,b-3),Vector2(w+4,b+7),Vector2(left-1,b+11)])
		draw_colored_polygon(corners,BLUE.lightened(.057*i))
		brush([corners[0],corners[1]],DEEP,1.66)
	petal(Vector2(-6,-82),-2.94,4.,24.,Color("df8241"))
	brush([Vector2(-40,-2),Vector2(-37,-13),Vector2(-31,-18),Vector2(-22,-18),Vector2(-17,-3)],DEEP,4.)
	for i in 7:
		brush([Vector2(-30+i*5,15+i*4),Vector2(39-i*4,15+i*4)],Color(BLUE,.58-i*.06),2.)
	draw_set_transform(Vector2.ZERO)

func branches():
	var side=1 if motif%2==0 else -1
	var root=Vector2(-172*side,118.)
	var twig=PackedVector2Array([root,Vector2(-113*side,108.),Vector2(-94.*side,81.),Vector2(-61*side,78.),Vector2(-28*side,93.),Vector2(-8*side,89.)])
	for i in 5:
		brush([twig[i],twig[i+1]],DEEP,13.-2.2*i)
		circle(twig[i+1],6.-1.1*i,DEEP)
		for j in 5:
			var p=twig[i+1]
			var a=.32+i*.49+j*1.7
			petal(p,a,4.+rng.randf()*4.,12.+rng.randf()*23.,DEEP if j%2==0 else Color("367ab0"))
	for j in range(1,5):
		bloom(twig[j]+Vector2(5.,8.-j*4.),12.+j*1.4,[Color("fff0d8"),Color("ffa056"),MIST][motif%3])
	for i in 5:
		var at=Vector2((-93+i*29)*side,-106.-23.*sin(i+.32)+6*i)
		var scale_bird=1.-i*.094
		brush([at+Vector2(-13,-8)*scale_bird,at+Vector2(-4,-6)*scale_bird,at,at+Vector2(6,-7)*scale_bird,at+Vector2(13,-9)*scale_bird],DEEP,3.3*scale_bird)

func fish(center,angle,light,ink):
	# Brush dots form overlapping rows of scales along a curved spine.
	for side in [-1,1]:
		petal(center+Vector2(-7,0).rotated(angle),angle+PI+side*.92,7.6,42.,ink)
		petal(center+Vector2(-44,12).rotated(angle),angle+PI-.34+side*.45,10.,41.,ink)
	for i in range(-23,25):
		var u=i/24.
		var spine=Vector2(i*2,15.*u*u-3.)
		var radius=1.8+18.2*sqrt(maxf(0.,1.-u*u))*smoothstep(-1.3,-.35,u)
		circle(center+spine.rotated(angle),radius,light)
	for j in 5:
		for i in 6:
			var x=-23.+i*9.+(j%2)*4.5
			var y=-16.+j*6.+x*x*.007
			var q=center+Vector2(x,y).rotated(angle)
			draw_arc(q,4.,angle+1.47,angle+4.7,8,ink,1.41,true)
	var eye=center+Vector2(33.,-1.).rotated(angle)
	circle(eye,6.,PALE)
	circle(eye,3.6,DEEP)
	circle(eye-Vector2(1.,1.),1.15,PALE)
	for i in 2:
		var q=center+Vector2(61.+i*13.,16.-i*6.).rotated(angle)
		draw_arc(q,5.-2.*i,0,TAU,19,ink,1.76,true)

func pond():
	circle(Vector2.ZERO,165.,Color("b6e0df"))
	for j in 15:
		var at=Vector2.from_angle(j*.773)*128.
		for i in 3:
			draw_arc(at,23.+i*8.,0.,TAU,64,Color("f3fadfc5"),1.8,true)
	for t in [Vector2(79,-83),Vector2(-107,30),Vector2(39,109)]:
		var at=t
		for i in 17:
			var theta=.22+i*.338
			petal(at,theta,7.8,44.+2.*cos(theta*5.),Color("4b96a9"))
		bloom(at+Vector2(11,6),19.,PALE)
	fish(Vector2(-13.,-51.),-.18,BLUE,PALE)
	fish(Vector2(9.,49.),PI-.18,Color("ef9148"),PALE)
	for i in 9:
		draw_arc(Vector2.ZERO,12.+i*4.,i*.21,i*.21+1.27,21,Color("457fa0b0"),1.67,true)

func swallows():
	for j in 3:
		var q=Vector2(-49.+j*58.,-63.+j*34.)
		var t=1.13-j*.23
		var a=-.67+.34*j
		for side in [-1.,1.]:
			var path=PackedVector2Array()
			for pt in [Vector2(-7,0),Vector2(-8,11),Vector2(-32,43),Vector2(4,17),Vector2(8,5)]:
				path.append(q+Vector2(pt.x,pt.y*side).rotated(a)*t)
			draw_colored_polygon(path,DEEP)
			petal(q,PI+a+side*.18,3.2*t,38.*t,DEEP)
			petal(q+Vector2(8,0).rotated(a)*t,a,3.*t,15.*t,Color("e88b33"))
		spot(q,14.*t,6.*t,a,DEEP)
		circle(q+Vector2(9.,-2.).rotated(a)*t,1.4*t,PALE)

func rain():
	for i in 56:
		var p=Vector2(rng.randf_range(-132.,132.),rng.randf_range(-115.,97.))
		if p.length()>129.:continue
		var amt=12.+rng.randf()*15.
		brush([p,p+Vector2(-amt*.41,amt)],Color("f3f8edbb"),1.6)
	for i in 11:
		var p=Vector2(rng.randf_range(-89.,96.),rng.randf_range(32.,111.))
		for j in 2:
			spot(p,14.-j*3.,4.-j,0.,Color("fcf8e4ce"))
			spot(p,12.-j*3.,3.-j,0.,Color("5c96b7c7"))

func _draw():
	rng.seed=527+motif*97
	circle(Vector2.ZERO,R+1,PALE)
	for i in range(19,-1,-1):circle(Vector2.ZERO,168.+i*1.39,PALE.lerp(MIST,i*.033))
	circle(Vector2.ZERO,160.,[Color("eaf3df"),Color("1a4571"),Color("eaefd7"),Color("bfdce1"),Color("91bacd")][motif])
	for i in 39:
		var y=17.+i*3.74
		var w=sqrt(162.*162.-y*y)
		spot(Vector2(0,y),w,2.45,0.,Color("85bdcc").lightened((41.-i)*.011))
	if motif==2:pond()
	else:
		landscape()
		boat(Vector2((-13.+sin(motif*1.22)*32.),40.),1.19 if motif!=3 else .69)
		if motif%2:boat(Vector2(-92.,22.),.375)
		if motif==3:swallows()
		if motif==4:rain()
		branches()
	# Fine cobalt outer scallops, separated by a gilded lotus brocade.
	band(191.,63.,Color("edf1de"))
	band(163.,2.9,DEEP)
	band(169.,2.4,BLUE)
	band(175.,3.2,Color("dea768"))
	band(193.,31.,DEEP)
	band(194.,22.,BLUE)
	band(207.,3.,Color("fff0ce"))
	band(213.,2.6,DEEP)
	band(217.,5.,GILT)
	var repeats=[24,20,28,22,26][motif]
	for i in repeats:
		var angle=TAU*i/repeats
		var n=Vector2.from_angle(angle)
		var t=n.orthogonal()
		for side in [1,-1]:
			var root=n*193.
			petal(root,angle+side*1.18,4.7,20.,PALE)
			petal(root,angle+side*1.95,3.1,14.,Color("91ccdb"))
			circle(root+side*t*11.-n*9.,1.8,GILT)
		circle(n*193.,5.2,DEEP)
		circle(n*193.,3.45,GILT)
		circle(n*172.,1.25,DEEP)
	for i in 76:
		var a=i*TAU/76.
		draw_arc(Vector2.ZERO,216.6,a,a+.053,9,Color("ffdeb0"),1.5,true)
	# Porcelain body, concavity and pooled highlights.
	for i in 18:
		var a=.76+.04*i
		draw_arc(Vector2.ZERO,164.-i*.96,2.7+a*.22,4.55+a*.5,99,Color("043868",.014*(18-i)),1.2,true)
	for i in 6:
		draw_arc(Vector2.ZERO,159.-i,0.72+i*.055,1.97-i*.045,73,Color(PALE,.18),1.7,true)
	for a in [-2.16,-1.83,-1.78,.16,2.8]:
		draw_arc(Vector2.ZERO,210.,a,a+.157,21,Color("fffde8dc"),4.5,true)
		draw_arc(Vector2.ZERO,204.,a,a+.243,21,Color("f7ffffaa"),2.6,true)
