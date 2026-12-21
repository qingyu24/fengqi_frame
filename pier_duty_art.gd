extends "res://signal_lamps_art.gd"
# Reuse the flag keeper's vector brushes and palette. The planks, distant
# buildings and cliffs are painted once; the living sea is a separate layer.
const WEAR=preload("res://wardrobe_parts.gd")
const WOOD=Color("763f3d")
const VIOLET=Color("302a45")
const RIM=Color("ffab6a")
const LIME=Color("acf99f")
const SALT=Color("8fe0df")
const GUIDE=Color("0d2230f2")
const PINK=Color("ff775b")
const SKY=Color("6cceec")
const DEEP=Color("1c1834")
const Y=503.
const JY=464.
const MOON=808.
var _ripples=[]
var _flecks=[]

func _grain(x,y,w,col):
	oval(x,y,w,1.08,col)
	oval(x+w+7.,y+rng.randf_range(-1.,1.),4.,.83,col)
func _sky():
	wash(0,0,1280,190,["091937","111933","161339"][weather],"54528c")
	wash(0,190,1280,91,"54528c",["f39c86","a593ab","fe926c"][weather])
	for j in 212:
		var x=rng.randf_range(1,1279)
		var y=rng.randf_range(0,189)
		var r=rng.randf_range(.3,1.65)
		dot(x,y,r,"ffe7bd98")
		if j%21==0:
			glow(x,y,27,27,"fdb37959")
			plus(x,y,3.6,"fff4d1")
	for j in 34:
		var x=rng.randf_range(-100,1300)
		var y=rng.randf_range(120,251)
		if absf(x-MOON)<190.:continue
		oval(x,y,rng.randf_range(64,228),rng.randf_range(1.5,7.),"e7bcb01c")
	for i in 3:
		var a=rng.randf_range(852,1210)
		var b=rng.randf_range(82,210)
		line(a,b,a+168,b-67,"f1e4d021",.86)
		line(a,b,a+42,b-16.75,"ffdeb954",1.)
		for j in 5:dot(a+j*2.2,b-.89*j,1.74-j*.24,"ffe7cd96")
	glow(MOON,146,267,234,"f2c2896f")
	glow(MOON,146,128,128,"ffd59777")
	dot(MOON,146,57.,"ffd992")
	dot(MOON,144,54.4,"fff1cb")
	for e in 8:
		var a=TAU*e/8.
		dot(MOON+37.*cos(a),143+37.*sin(a),rng.randf_range(3,10),"f4d69840")
	for j in 14:
		var x=MOON+74.+sin(j*1.67)*43.
		oval(x,165.+j*1.87,69.+j*3,1.5,"fff6d535")
		oval(MOON-71.+cos(j*1.21)*52.,136.+j*1.2,47.,1.3,"ead6e123")
	for j in 3:
		var pts=PackedVector2Array([Vector2(-4,289)])
		for i in 130:
			var x=i*10.
			var y=157.+j*31.+27.*sin(x*.013+j*.93)+10.*sin(x*.046-j*.29)
			var mask=1.-smoothstep(0.,314.,absf(x-MOON))
			y+=mask*102.+rng.randf_range(-7.,7.)
			pts.append(Vector2(x,minf(282.,y)))
		pts.append(Vector2(1290,289))
		c.draw_colored_polygon(pts,Color(["605383","41476e","33345c"][j]))
	for i in 120:
		var x=rng.randf_range(-32.,1319.)
		if absf(x-MOON)<217.:continue
		_pine(x,250.+15.*sin(x*.026),rng.randf_range(.34,.81),"232945")
	# Long stone arches carry the path between the bakery and the lighthouse.
	for i in 5:
		var x=296.+i*80.
		var y=264.-sin(i*.77)*26.
		for j in 3:arc(x,y+22,45-j*4.,PI,TAU,["4a3b52","3c3446","73505a"][j],4.8)
		rect(x+34,y+9,13,37,"342d48")
	for i in 29:
		var x=254.+i*14.5
		var y=235.-sin(i*PI/28.)*27.
		rect(x,y,15,15,"463955")
		rect(x,y,15,3,"ac665b")
		rect(x,y-12,3,12,"463448")
		line(x,y-10,x+15,y-10,"673646",1.8)
		if i%4==0:
			dot(x,y-13,3.3,"fcb453")
			glow(x,y-12,19,22,"ffaa438a")
	for side in [-1,1]:
		for j in range(10,-1,-1):
			var x=640+side*(632-j*43.)
			if side>0 and j>6:continue
			var y=262.+rng.randf_range(-7.,11.)
			_cottage(x,y,rng.randf_range(.57,1.21),j)
		for j in 23:
			var x=640.+side*(632.-j*(16. if side<0 else 12.))
			_bush(x,278.+rng.randf_range(-4.,9.),rng.randf_range(8.,24.),"25334a")
	at(545.,64.,0.,.77)
	_lighthouse()
	at()
	poly([980,180,1295,115,1295,233,980,183],"fff5a618")
	glow(976,178,61,39,"ffca619a")

func _water():
	wash(0,273,1280,101,"686391","296082")
	wash(0,374,1280,153,"296082","08506a")
	wash(0,527,1280,278,"15324c","071e31")
	for i in 533:
		var x=rng.randf_range(0.,1280.)
		var y=rng.randf_range(274.,451.)
		var col=["a5cfde34","111c3645","2e3a6e73","b4f4eb3a"][i%4]
		_grain(x,y,rng.randf_range(2.,25.),col)
	for i in 187:
		var y=rng.randf_range(275,408)
		var w=(y-262.)*.71+10.
		var x=MOON+rng.randf_range(-w,w)
		_grain(x,y,rng.randf_range(2.,31.),"ffdb8c77")
	glow(MOON,294,102,149,"ffc27652")
	for i in 34:
		var x=i*43.+rng.randf_range(-13,13)
		if absf(x-MOON)<135.:continue
		for j in 10:_grain(x+rng.randf_range(-11,10),280.+j*3.,rng.randf_range(1.,12.),"f6b57255")
	for i in 77:
		var y=rng.randf_range(280,443)
		_ripples.append(Vector3(rng.randf_range(4.,1275.),y,rng.randf_range(1.,21.)))
	for i in 51:
		_flecks.append(Vector3(rng.randf_range(0.,1281.),rng.randf_range(90.,544.),rng.randf_range(1.,2.)))

func _woodgrain(x,y,len1):
	oval(x,y,len1,1.6,"ffdf8e27")
	oval(x,y+2.,len1*.9,.84,"3d163860")
func _post(x,y,k):
	at(x,y,0.,k)
	rect(-15,0,30,53,"3b2735")
	rect(-10,0,13,48,"78463d")
	rect(-7,6,4,42,"9e5a43")
	oval(0,1,15,6,"f3ab6e")
	oval(1,1,12,4.1,"a96854")
	oval(1,1,8,2,"704241")
	for j in 3:
		line(-17,16+j*4.,16,18+j*4.,"503043",6)
		line(-17,14+j*4.,16,16+j*4.,"d18b56",3)
	at()
func _planks():
	for j in 9:
		var x=j*164.+7.
		line(x,441.,x+72.,383.,"422840",15)
		line(x,443.,x+73.,385.,"93605a",5)
		_post(x,390.,.91)
		for i in 14:
			var y=401.+sin(i*PI/14.)*13.
			var yy=401.+sin((i+1)*PI/14.)*13.
			line(x+i*11.7,y,x+(i+1)*11.7,yy,"442838",6.)
			line(x+i*11.7,y-1,x+(i+1)*11.7,yy-1,"ce8b58",2.4)
	for i in 7:
		var x=i*228.-31.
		line(x,566,x+111,641,"091d33",17.)
		line(x,566,x-115,641,"091d33",17.)
		rect(x-15,548,29,141,"0c1c32")
		rect(x-8,548,6,141,"4a384c")
	for i in 6:
		var y=426.+i*19.6
		var xx=-rng.randf_range(0.,148.)
		while xx<1280:
			var w=rng.randf_range(134.,249.)
			var base=Color(["82504c","7a4846","86504a","643b46","754743"][rng.randi_range(0,4)])
			rect(xx,y,w+1.,19.6,base)
			rect(xx+2.,y+1,w-2.,2.,"ba6d4f")
			rect(xx,y+16,w,4.,"37253b")
			rect(xx,y,3.,18.,"492941")
			for a in 6:_woodgrain(xx+rng.randf_range(16,w-16),y+rng.randf_range(4.,14.),rng.randf_range(6.,39.))
			for s in [9.,w-10.]:
				dot(xx+s,y+9,2.3,"342439")
				dot(xx+s,y+8,1.5,"bd9d7a")
			xx+=w
	rect(0,541,1280,25,"2f2232")
	rect(0,541,1280,4,"af5e49")
	for i in 127:
		_woodgrain(i*10.,rng.randf_range(547,564),rng.randf_range(4.,18.))
	for i in 8:
		var x=i*196.-65.
		_post(x,525,1.21)
	for i in 76:
		var x=rng.randf_range(-8.,1286.)
		var y=rng.randf_range(426.,538.)
		oval(x,y,rng.randf_range(14.,39.),rng.randf_range(1.,2.1),"9184a250")
	for x in [37.,1180.]:
		var y=441
		for j in 2:
			var xx=x+j*33.
			rect(xx,y-35,31,36,"623239")
			rect(xx+2,y-32,26,29,"b56b46")
			line(xx+3,y-30,xx+26,y-6,"673f35",6.)
			line(xx+3,y-29,xx+26,y-5,"e79357",3.)
			line(xx+3,y-6,xx+26,y-29,"7a453b",3.)
		for j in 6:oval(x+15,y-36-j*4,21.,4.,["f5b266","d9854f"][j%2])
		oval(x+15,y-55,12,3,"673d41")
func _iron(x,i):
	oval(x,448,34.,9.,"281d3299")
	rect(x-12,275,24,173,"34263d",5)
	rect(x-7,277,12,165,"835044",3)
	rect(x-6,279,4,161,"b96c47",2)
	for yy in [398.,429.]:
		rect(x-13,yy,26,13,"3d3546",2)
		rect(x-14,yy,28,3,"d19158",2)
		dot(x,yy+7,2,"b9784c")
	rect(x-18,437,36,10,"624047",2)
	for side in [-1,1]:
		var xx=x+side*16.
		line(xx,352.,xx+14.*side,329.,"473442",7)
		line(xx,351.,xx+14.*side,328.,"ae6756",3.)
		dot(xx+side*14.,329.,5.,"eba965")
	poly([x-36,269,x+36,269,x+26,345,x-26,345],"192138")
	poly([x-30,274,x+30,274,x+21,339,x-21,339],"516782")
	poly([x-30,274,x,274,x,339,x-21,339],"404d6a")
	# Flared ceramic hoods break up the silhouette.
	poly([x-45,267,x-15,244,x-6,231,x+6,231,x+15,244,x+45,267],"2f263e")
	poly([x-39,264,x-12,245,x,231,x,264],"464769")
	for k in [-1,1]:line(x,237,x+k*28,267,"774451",3.)
	rect(x-45,264,90,7,"e48950",3)
	rect(x-32,342,64,8,"df874b",3)
	rect(x-18,350,36,5,"7e5840",2)
	dot(x,235,7,"fcbe66")
	dot(x-1,232,3,"fff2b3")
	oval(x,307,13,15,"232a47")
	for j in i+1:
		dot(x-6*i+j*12,373,3.4,"f5bb7a")
func landscape(canvas):
	c=canvas
	rng.seed=1583+weather*2303
	_ripples.clear()
	_flecks.clear()
	_sky()
	_water()
	_planks()
	for j in 3:_iron([243.,640.,1037.][j],j)
	c=null
func _surface(v,t):
	# Short glints near the horizon, longer breaking crests in front.
	for i in _ripples.size():
		var p=_ripples[i]
		var a=t*(1.4+.09*(i%6))+i*1.971
		var x=p.x+19.*sin(a)
		var y=p.y+1.9*cos(a*1.76)
		var f=absf(sin(.91*a))
		if absf(x-v.post(0).x)<34. or absf(x-v.post(1).x)<34. or absf(x-v.post(2).x)<34.:continue
		if y>387:continue
		oval(x,y,p.z*f,.93+f*.61,"ffdc96b0" if absf(x-MOON)<90. else "a9dee665")
	for i in 3:
		var xx=[398.,872.,80.][i]+28.*sin(t*.27+i)
		var yy=311.+i*23.
		if i==1:
			var dock=smoothstep(0.,2.3,v.salute)
			xx+=72.*dock
			yy+=34.*dock
		_tender(xx,yy,t+i)
		if i==1 and v.salute>0.:
			for j in 3:
				var h=v.salute-.16-.47*j
				if h<0.:continue
				var flare=clampf(1.-h/.36,0.,1.)
				var xo=xx-20.+j*13.
				var yo=yy-56.+2.*sin(t*1.91+1.91)
				var col=Color(1.,.82,.37,.90*flare+.10)
				glow(xo,yo,39.,39.,col)
				plus(xo,yo,4.+flare*11.,LIGHT)
				oval(xo,yy+10.,4.+flare*8.,1.7,BRASS)
	for j in 4:
		var a=t*(.85+.29*j)+j*6.
		var vs=PackedVector2Array()
		var y=566.+j*31.
		for i in 57:
			var xx=i*23.
			var yy=y+7.*sin(a+i*.56)+sin(a*2.2-i*.31)*5.+sin(a*1.34+i*.22)*6.
			vs.append(Vector2(xx,yy))
		c.draw_polyline(vs,Color("81cbd59e"),2.3,true)
		vs.append(Vector2(1290,805))
		vs.append(Vector2(0,805))
		c.draw_colored_polygon(vs,Color(["174259ba","11374ca5","0a32468f","052333ca"][j]))
	for i in 30:
		var a=t+i*8.06
		var x=i*44.+sin(a*.6)*29.
		var y=570.+(i%7)*4.+sin(a*1.47)*8.
		oval(x,y,21+19*sin(a),2,"82cbdc43")
	for j in _flecks.size():
		var p=_flecks[j]
		var a=t*1.57+j*.73
		var u=p.z*(.8+.6*cos(a))
		var x=p.x+18.*sin(a*.78)
		var y=p.y+14.*cos(a*.77)
		glow(x,y,u*5.,u*5.,"fcde8a61")
		dot(x,y,u*.89,"ffdf98")
func _lit(x,j,u,a):
	if u<=0.:return
	var volume=u*(1.+.037*sin(a*6.+j))
	var ember=Color(1.,.61,.19,.65*volume)
	glow(x,310,176.*volume,174.*volume,ember)
	glow(x,442,161.*u,72.*u,Color(1.,.68,.31,.33*volume))
	glow(x,311,79.*volume,89.*volume,"ff9627bc")
	poly([x-30,274,x+30,274,x+21,339,x-21,339],Color(1.,.71,.34,u))
	oval(x,315.,14.*volume,17.*volume,"fff492")
	oval(x+3.*sin(11*a+j),308,8.*volume,13.*volume,"fffce1")
	line(x,274,x,341,"8a4b3490",3.)
	line(x-30,280,x+30,280,"d4512c99",4.)
	for s in [-1,1]:line(x-20*s,325,x+20*s,282,"a4572d99",2.)
	for i in 3:
		var beta=a*2.07+i*5.+j
		oval(x+sin(beta)*12,465.+i*28.,(78.-9*i)*u,3.25,"ffba5e42")


func _arm(a,b,width,col):
	line(a.x,a.y,b.x,b.y,col,width)
	dot(a.x,a.y,width*.5,col)
	dot(b.x,b.y,width*.5,col)

func _handbell(x,y,a):
	var p=Vector2(x,y)
	var dir=Vector2.from_angle(a)
	var edge=dir.orthogonal()
	var tip=p+dir*28.
	line(x,y,tip.x,tip.y,"633142",6)
	var q=p+dir*17.
	dot(q.x,q.y,9.1,"ffdb78")
	var points=PackedVector2Array([q+edge*9.,tip+edge*15.,tip-edge*15.,q-edge*9.])
	c.draw_colored_polygon(points,Color("ed8c3a"))
	var a1=tip+edge*15.
	var a2=tip-edge*15.
	line(a1.x,a1.y,a2.x,a2.y,"ffd675",5)
	var b=tip+dir*4.
	dot(b.x,b.y,5,"f9af46")
	glow(q.x,q.y,40,38,"ffb63574")
	dot(q.x,q.y,4,"fff9bb")

func _hat(who,model,t,motion):
	if who:
		# The ferryman's navy cap carries his brass anchor.
		oval(-2,-16,31,11,"253245")
		oval(1,-21,33,14,"21506a")
		oval(-1,-25,26,9,"39788c")
		rect(-25,-21,52,11,"202d46",3)
		rect(-25,-19,52,4,"f6ad55",3)
		oval(16,-11,22,4,"162738")
		dot(7,-21,7.7,"df8f4b")
		dot(7,-21,4.9,"2b495b")
		line(7,-24,7,-18,"ffd675",1.9)
		arc(7,-21.4,3.3,.12,PI-.12,"ffd675",1.5)
		return
	match model.hat:
		0,1:
			oval(2,-17,40,9,"b26935")
			oval(1,-19,42,8,"f5bb59")
			oval(-2,-24,28,17,"d48a38")
			oval(-4,-28,25,13,"f9c761")
			oval(-1,-35,18,6,"ffdc8c")
			for i in 9:line(-24+5*i,-28,-20+5*i,-34,"ba6f3694",1.5)
			rect(-28,-27,53,9,"963337" if model.hat==0 else "225b58",4)
			oval(10,-17,34,4,"ffda81")
			line(-23,-14,34,-14,"6a372b72",3.)
			if model.hat==0:
				for i in 5:
					var a=TAU*i/5.+t*.34
					dot(-19+5.*cos(a),-23+5.*sin(a),4,"fff9da")
				dot(-19,-23,4.3,"e97635")
		2:
			oval(-5,-20,31,15,"a03543")
			oval(-8,-24,25,13,"cf4552")
			oval(-11,-30,16,5,"e55d52")
			line(-10,-34,-8,-41,"622e44",5)
			oval(0,-37,9,3.4,"7ca254")
			for i in 5:dot(-20+i*8,-24+sin(2*i)*2.7,1.45,"ffc790")
		3:
			for i in 8:
				var x=i*7-25
				var y=-17+5.*cos(x*.13)
				oval(x,y,8,6,"317749")
				dot(x,y-3,5+motion*.5,["fdf5c8","f99175","e56e76"][i%3])
				dot(x,y-3,2,"ffb346")

func _figure(v,ferry,px,py,yaw,gait,stride,jump):
	var t=v.elapsed
	var look=v.look
	var skin=Color("eaa271" if ferry else WEAR.COLOR.skin[look.skin])
	var hair=Color("352636" if ferry else WEAR.COLOR.hair[look.hair])
	var overall=Color("215263" if ferry else WEAR.COLOR.cloth[look.cloth])
	var coat=Color("cb583c" if ferry else WEAR.COLOR.top[look.top])
	var bag=Color("814033" if ferry else WEAR.COLOR.bag[look.bag])
	var eyes=Color("392637" if ferry else WEAR.COLOR.eyes[look.eyes])
	var blush=skin.lerp(Color("ee6657"),.6)
	var kick=sin(gait)*stride
	var bob=absf(cos(gait))*stride*4.1
	var breath=sin(t*3.+(1.67 if ferry else 0.))
	var off=0. if ferry else sin(v.suffer/.38*PI)*8.
	var draw_lamp=(v.choice==0 if ferry else v.choice==1)
	var ring=0.
	var reach=0.
	if draw_lamp and v.phase in ["wick","duel"]:reach=.5+.4*sin(t*7.) if ferry else v.charge
	if not draw_lamp:ring=(.5+.46*sin(t*5.) if ferry and v.phase=="wick" else v.bell if not ferry else 0.)
	if v.phase in ["flare","done"]:reach=1.
	oval(px+4.,py+2.,38.,7.5,"1c132e98")
	oval(px+9.,py+8.,23.,3.1,"ff914640")
	var scale=.94 if ferry else 1.07
	var fall=-.34*off/8.
	var roll=jump*.41+fall
	var shift=Vector2(px,py-45.*scale-jump*24.+off)
	c.draw_set_transform(shift,roll*yaw,Vector2(scale*yaw,scale))
	# Short strides with the weight kept on the planted heel.
	for s in [-1,1]:
		var hip=Vector2(7*s,18-bob)
		var foot=Vector2(8*s+kick*12*s,39.-maxf(0.,-cos(gait)*s)*stride*7.-jump*9.)
		var knee=hip.lerp(foot,.53)+Vector2(3.+jump*7.,0)
		_arm(hip,knee,13.,overall.darkened(.18))
		_arm(knee,foot,12.5,overall.darkened(.24))
		oval(foot.x+2.,foot.y,10,6.2,"442831")
		oval(foot.x+2.,foot.y-1.,9,4.7,"9e5139")
		rect(foot.x-6.,foot.y-8,13,6,"cc7843",1.9)
		oval(foot.x+3.,foot.y+4.,9,2.6,"362138")
	var lean=jump*.55+stride*.08+ring*.11
	var dy=-bob+1.24*breath
	var top=Vector2(0.,dy+2.)
	var hand=Vector2(22.-kick*8.,dy+8.)
	hand+=Vector2(8.*ring+3.*reach,-24.*ring-31.*reach)
	var elbow=top.lerp(hand,.61)+Vector2(2.,4.)
	_arm(top+Vector2(8,0),elbow,13.,coat.darkened(.12))
	_arm(elbow,hand,10.,skin)
	if not draw_lamp:_handbell(hand.x,hand.y,-.33-ring*.97)
	else:
		rect(hand.x-3,hand.y-12,8,16,"4b3043",3)
		rect(hand.x-2,hand.y-13,6,6,"ffd997",2)
		dot(hand.x+1,hand.y-13,4.7,"ffba46")
		glow(hand.x,hand.y-13,26,31,"ffbc5ccf")
	dot(hand.x,hand.y,6.4,skin)
	# Stitched pocket, straps and the same clothes as in the farm.
	oval(-2,dy+5,19.,22.,overall.darkened(.22))
	oval(-1,dy,18.,19.,coat)
	rect(-17,dy+5,34,18,overall,7)
	if not ferry:
		for s in [-1,1]:
			line(9.*s,dy-7,10.*s,dy+9,overall,5.)
			dot(10.*s,dy+8,2.5,"ffce75")
		rect(-3,dy+11,12,8,overall.lightened(.19),2)
		line(-1,dy+13,6,dy+13,"ffdfb485",1.)
		rect(-24,dy-2,15,21,bag.darkened(.36),5)
		rect(-26,dy-3,16,18,bag,4)
		rect(-25,dy+2,14,3,bag.lightened(.29))
		dot(-20.,dy+7.,1.7,"ffde6e")
	else:
		rect(-18,dy-4,36,23,coat,7)
		rect(1,dy-4,6,24,"f1a74b")
		for j in 3:dot(4,dy+j*6.+3.,1.8,"58353c")
		poly([-15,dy-11,5,dy+7,17,dy-10],"1d3744")
		rect(-17,dy-6,30,5,"ffe6aa",2)
	_guide_sleeve(coat,skin,dy,kick,off)
	var hx=4.*lean
	var hy=-23.+dy+off*.4
	var local=Vector2(hx,hy).rotated(roll)
	local.x*=yaw
	c.draw_set_transform(shift+local*scale,(roll-.05+sin(gait)*stride*.06)*yaw,Vector2(scale*yaw,scale))
	oval(-3,-1,28,28,hair.darkened(.23))
	if not ferry and look.body==0:
		for j in 5:
			var fx=-20.-j*1.6-j*stride*2.6+2.3*sin(t*3.7+j*.6)
			var fy=12.+j*5.8
			oval(fx,fy,8.-j*.54,9.-j*.47,hair)
			oval(fx-1,fy-2,4.5,2.6,hair.lightened(.12))
			if j==3:rect(fx-7,fy,14,4.6,"de593c",2.2)
	oval(2,1,25.8,23.8,skin.darkened(.12))
	oval(4,0,24.7,23.1,skin)
	oval(-20,6,6.7,7.4,skin)
	oval(-21,7,3.3,4.,blush)
	oval(-16,-7,9.,15.,hair)
	for j in 6:
		var xx=-19.+j*7.2
		var yy=-14.+2.7*sin(j*1.7)
		oval(xx,yy,10.-j*.4,7.+(j%2)*1.64,hair)
	for s in [-1,1]:
		var xx=7.5+s*10.2
		var blink=sin(t*3.1+(.71 if ferry else 0.))>.989
		oval(xx,-2,4.9,1.3,hair)
		if off>.11 or blink:
			arc(xx,6,3.6,PI+.25,TAU-.25,hair,1.7)
		else:
			oval(xx,5,3.35,5.8,"382633")
			oval(xx,7,2.79,2.69,eyes)
			dot(xx+1.,2.4,1.65,"fff5cc")
		oval(xx+s*3.,12.,4.9,2.37,blush)
		if not ferry and look.specs>0:
			var color=Color(WEAR.COLOR.specs[look.specs])
			arc(xx,5.,8.36,0.,TAU,color,2.15)
			line(5.,5.,9.,5.,color,2.1)
	if ferry:
		oval(6,13,8,2.5,hair)
		oval(11.,14.,6.,2.,hair)
		oval(8,20.,6.,3.,hair)
	else:arc(9.,12.,3.42,.12,PI-.12,"974132",1.67)
	_hat(ferry,look,t,stride)
	at()

func _guide_sleeve(coat,skin,dy,kick,off):
	var a=Vector2(-11,dy-3)
	var elbow=Vector2(-18+kick*6.,dy+9.)
	var hand=Vector2(-13.+kick*10.,dy+16.+off*.12)
	_arm(a,elbow,13.,coat.darkened(.1))
	_arm(elbow,hand,9.,skin)
	dot(hand.x,hand.y,5.8,skin)
	line(elbow.x-5,elbow.y-2,elbow.x+5,elbow.y+1,"fff0cd90",2.5)

func _manta(x,y,a,t,ready_to_ring,shy,mirror):
	var pulse=1.+sin(t*6.5)*.051
	glow(x,y,110.,83.,Color(.12,.035,.31,.57))
	if ready_to_ring:glow(x,y,124.,93.,"ffc85850")
	c.draw_set_transform(Vector2(x,y),a,Vector2(mirror*pulse,pulse)*shy)
	for j in 6:
		var hx=-14.-j*8.2
		var hy=-3.+sin(t*7.-j*.76)*(5.+j*2.)
		oval(hx,hy,16.-j*1.98,12.-j*1.55,"493579")
		oval(hx,hy-2.,13.-j*1.5,10.-j*1.5,"362963")
	for s in [-1,1]:
		var u=sin(t*6.+s*.37)*10.
		poly([-7,7,32*s,13.,59*s,22.+u,44*s,-8.+u,19*s,-22.],"3b2b6b")
		poly([23*s,-3,58*s,22.+u,37*s,10.+u],"8c6de9")
		arc(27*s,27.+u,13.5,PI+.55,PI+1.99,"bb99fb",2.4)
	oval(2.,0.,37.,30.,"181d3c")
	oval(1.,-4.,35.,27.,"4a357d")
	oval(7.,-8.,29.,22.,"262549")
	oval(6.,-21.,16.,5.,"66509c")
	for s in [-1,1]:
		var xx=9.+12.*s
		oval(xx,0.,6.8,10.,"0f1636")
		oval(xx,1.,4.8,7.9,LIGHT if ready_to_ring else "8ffaff")
		dot(xx+1.,-3.,2.3,"ffffff")
		dot(xx+6.*s,11.,2.8,"c985de")
		oval(xx,-11.,5.,1.4,"a889ea")
	arc(9.,10.,4.,PI+.2,TAU-.2,"8772bd",2.)
	at()
	if ready_to_ring:
		var r=54.+2.8*sin(t*11.)
		arc(x,y,r,-1.2,1.23,LIGHT,4.6)
		arc(x,y,r,PI-1.2,PI+1.22,LIGHT,4.6)
		plus(x,y-r,9.,LIGHT)
func _motion(v,t):
	var fighting=v.phase=="duel" and v.respawn<=0.
	var aim=v.enemy()
	if fighting:
		var f=clampf(1.-v.danger/v.approach,0.,1.)
		var caution=Color("ff6249")
		oval(aim.x,507.,42.,9.,"2919326a")
		oval(v.line_x,Y,74.,23.,Color(.97,.19,.08,.28+.09*sin(f*27.)))
		for j in 8:
			var a=t*2.83+j*TAU/8.
			var q=Vector2(cos(a)*74.,sin(a)*21.)
			var r=Vector2(cos(a+.48)*74.,sin(a+.48)*21.)
			line(v.line_x+q.x,Y+q.y,v.line_x+r.x,Y+r.y,caution,3.)
		for j in 11:
			var p=aim.lerp(Vector2(v.line_x,Y),j/11.)
			dot(p.x,p.y,2.5,"ff9a5aab")
		if f<.6:plus(aim.x,aim.y-52.+sin(t*12.)*3.,8.,PINK)
	if v.phase=="walk":
		var p=v.post(v.lit)
		var a=6.*cos(t*4.)
		glow(p.x,p.y,77.+a,85.+a,"ffd86b72")
		arc(p.x,308.,61.+a*.51,-1.19,1.25,LIGHT,3.)
		arc(p.x,308.,61.+a*.51,PI-1.19,PI+1.25,LIGHT,3.)
		poly([p.x-14,p.y-113+a,p.x+14,p.y-113+a,p.x,p.y-95+a],LIGHT)
		var dx=p.x-56.-v.x
		for i in maxi(0,int(dx/58.)):
			var x=v.x+55.+i*56.+sin(t*4.)*4.
			line(x,489,x+12,495,LIGHT,4.)
			line(x+12,495,x,501,LIGHT,4.)
	var friend_k=.0
	if v.phase=="walk":
		friend_k=v.glide
	var active=v.phase in ["duel","wick","recover"] or (v.phase=="flare" and v.clock<.52)
	var peer=-1 if active and v.phase!="wick" else 1
	_figure(v,true,v.ferryman,JY,peer,v.feet+1.4,friend_k,0.)
	if v.phase=="wick":
		var p=v.post(v.lit)
		var yy=424.+sin(t*1.8)*13.
		var xx=p.x+155.+sin(t*3.)*39.
		_manta(xx,yy,.12*sin(t*5.),t,false,.75,-1.)
		for j in 2:
			var q=fposmod(.73*t+j*.5,1.)
			arc(p.x+56,JY-69,24.+80.*q,-1.,1.2,Color(1.,.79,.33,.63*(1.-q)),3.)
		if v.pressing():
			glow(p.x,305,83.,83.,Color(1.,.57,.12,v.charge*.76))
			oval(p.x,321.-v.charge*19.,v.charge*12.,v.charge*22.,"ffb346")
			oval(p.x,323.-v.charge*12.,v.charge*7.,v.charge*15.,"fffab4")
	var jump=sin(v.dodge*PI/.27)
	var px=v.x
	var py=Y
	_figure(v,false,px,py,v.face,v.feet,v.glide,jump)
	if v.armor>0.:
		glow(px,py-42.,87.,77.,"89f9f94c")
		arc(px,py-51.,61.,.24,TAU-.22,"a7f8ec95",2.1)
	if fighting:
		_manta(aim.x,aim.y,.13*sin(t*6.)-v.side*.23,t,v.vulnerable(),.73+.27*clampf(1.-v.danger/v.approach,0.,1.),-float(v.side))
		if not v.vulnerable() and v.danger>0.:
			var r=clampf(v.danger/v.approach,0.,1.)
			arc(aim.x,aim.y,49.+26.*r,-PI/2.,-PI/2.+TAU*r,"ff977bba",3.)
	if v.bell>0.:
		var beam=Color(1.,.9,.42,v.bell)
		for j in 2:
			var r=45.+(1.-v.bell)*(119.+j*40.)
			var side=0. if v.face==1 else PI
			arc(px,py-69.,r,side-.83,side+.83,beam,3.3)
	if v.burst>0.:
		var p=v.burst_pos
		glow(p.x,p.y,129.,122.,Color(1.,.72,.23,v.burst*.74))
		for i in 13:
			var q=t*.28+i*TAU/13.
			var pos=p+Vector2.from_angle(q)*(24.+(1.-v.burst)*119.)
			plus(pos.x,pos.y,8.*v.burst,LIGHT if i%2 else SKY)
	if v.phase=="recover":
		glow(px,py-51,104.,111.,"7cf1dc73")
		for i in 3:
			var q=fposmod(v.clock*.67+i*.33,1.)
			var mx=px+30.*sin(q*TAU+i*1.8)
			var my=py-112.-32.*q
			line(mx-5.,my,mx+5.,my,"aefbd7",3.)
			line(mx,my-5.,mx,my+5.,"aefbd7",3.)
	if v.wave>0.:
		for i in 18:
			var f=i/17.
			var q=(1.-v.wave)*114.
			oval(px+(f-.5)*q*1.75,Y-q*absf(sin(f*PI*5.7))*.67+q*q*.0054,2.25,4.65,"fff8dfcc")
	for j in v.lit:
		var s=v.shine[j]
		var x=v.post(j).x
		if s<1.:
			glow(x,308,167.,167.,Color(.98,.77,.34,1.-s))
			arc(x,308,38.+s*105.,0.,TAU,Color(1.,.88,.6,1.-s),3.)
		for i in 8:
			var a=t*1.74+i*4.48
			var u=fposmod(t*.53+i*.171,1.)
			plus(x+sin(a)*49.,328.-u*103.,3.42*sin(PI*u),LIGHT)


func _heart(x,y,on):
	var col=Color("ff986a") if on else Color("415f71")
	dot(x-5.4,y-2.,7.2,col)
	dot(x+5.4,y-2.,7.2,col)
	poly([x-12,y+1,x+12,y+1,x,y+13],col)
	if on:oval(x-6.,y-5.,3.,2.,"ffe8cd")
func _stick(v):
	var p=v.STICK
	var can=v.phase in ["walk","duel"]
	dot(p.x,p.y,97.,"0c2736bc")
	arc(p.x,p.y,92.,0.,TAU,"85b8c477",3.)
	rect(p.x-81,p.y-33.,162.,66.,"0b2234",32)
	for side in [-1,1]:
		var x=p.x+side*72.
		line(x-side*11.,p.y-12.,x,p.y,SALT,4.3)
		line(x-side*11.,p.y+12.,x,p.y,SALT,4.3)
	var x=p.x+v.direction()*57.
	dot(x,p.y+3.,37.,"245b67")
	dot(x,p.y,34.,SALT if can else "456d78")
	dot(x,p.y,30.,"387c82" if can else "2b5161")
	if v.keyboard:text(x,p.y,"A D",18,LIGHT)
	else:oval(x-5,p.y-7,14.,8.,"c0f2e732")
	text(p.x,p.y+62.,"走动" if can else "站稳",19,IVORY if can else "89a6ad")
func _button(v):
	var p=v.ACTION
	var lighting=v.choice==1
	var ready_to_strike=v.can_ring()
	var bright=v.phase=="walk" or v.phase=="wick" or ready_to_strike
	var tint=BRASS if bright else Color("365c6b")
	var ink=DARK if bright else Color("d8e0e1")
	if ready_to_strike or v.in_band():
		tint=LIGHT
		glow(p.x,p.y,130.,117.,"ffca4865")
		arc(p.x,p.y,97.+2.2*sin(v.elapsed*12.),0.,TAU,LIGHT,3.)
	dot(p.x,p.y+7.,81.,"0c2232")
	dot(p.x,p.y,81.,tint.darkened(.37))
	dot(p.x,p.y-5.,79.,tint)
	arc(p.x,p.y-5.,73.,0.,TAU,Color(1.,1.,.9,.32),2.)
	var label="前往"
	if v.phase=="duel":label="挥铃" if not ready_to_strike else "迎击"
	if v.phase=="recover":label="歇息"
	if v.phase=="flare":label="亮了"
	if v.phase=="wick":label="松手" if v.in_band() else ("按住" if not v.pressing() else "继续")
	if v.phase=="duel" and v.cool>0.:
		arc(p.x,p.y-5.,73.,-PI/2.,-PI/2.+TAU*clampf(v.cool/.39,0.,1.),BRASS,4.4)
	if v.keyboard or v.phase=="wick":
		text(p.x,p.y-14.,label,29,ink,true,true)
		var act="风箱" if v.remaining()==1 else "挤水"
		text(p.x,p.y+18.,"空格" if v.keyboard else act,18,ink)
	else:text(p.x,p.y-6.,label,29,ink,true,true)
	if lighting:return
	var q=v.DODGE
	var can=v.step_cool<=0. and v.phase=="duel"
	dot(q.x,q.y+5.,62.,DARK)
	dot(q.x,q.y,61.,"448d8d" if can else "21404e")
	arc(q.x,q.y,55.,0.,TAU,SEA if can else "436471",3.)
	text(q.x,q.y-5. if v.keyboard else q.y,"闪避",24,IVORY if can else "7ba6a8",true,true)
	if v.keyboard:text(q.x,q.y+22.,"X",17,IVORY)
	if v.step_cool>0.:
		arc(q.x,q.y,56.,-PI/2.,-PI/2.+TAU*clampf(v.step_cool/.78,0.,1.),IVORY,4.)
func _wick_hud(v):
	var dry=v.remaining()==2
	var note="先挤去棉芯里的水" if dry else "压风箱，吹亮灯芯"
	if v.hint_clock>0. and not v.pressing():note=v.tip
	text(293,620,note,28,IVORY,false,true)
	var x=295.
	var y=685.
	var w=652.
	rect(x-14,y-29,w+28.,58.,"091e2b",22)
	rect(x,y-13,w,26.,"365969",12)
	for j in 21:rect(x+j*w/20.,y-8,2.,15.,"649399")
	rect(x+w*v.low,y-19,w*(v.high-v.low),38.,LIGHT if v.in_band() else BRASS,9)
	for side in [v.low,v.high]:
		var xx=x+w*side
		line(xx,y-23,xx,y+23,IVORY,3.)
	text(x+w*(v.low+v.high)*.5,y,"松手",19,INK,true,true)
	var m=x+clampf(v.charge,0.,1.)*w
	oval(m,y,9.,22.,"0a203277")
	line(m,y-22,m,y+22,"ffffff",5.)
	poly([m-11,y-32,m+11,y-32,m,y-18],IVORY)
	poly([m-11,y+32,m+11,y+32,m,y+18],IVORY)
	var info="按住右侧按钮，指针进入亮格时松手。"
	if v.keyboard:info="按住空格，指针进入亮格时松开。"
	if v.pressing():info="现在松手！" if v.in_band() else ("火太急了，再试一次。" if v.charge>v.high else "稳住，等指针进入亮格。")
	text(293,746,info,22,LIGHT if v.in_band() else SALT,false)
func _deck_hud(v):
	var done=v.phase=="done"
	rect(36,23,548,69,GUIDE,22)
	rect(51,42,5,32,BRASS,2)
	text(71,57,"晚班   /   "+("护送江渡" if v.choice==0 else "和江渡修灯") if not v.practice else "巡栈   /   "+["晴潮","雾潮","暖潮"][weather],25,IVORY,false,true)
	text(311,57,str(v.lit)+" / 3",23,BRASS,false,true)
	for i in 3:
		var x=414.+i*62.
		var on=i<v.lit
		if on:glow(x,57,34,32,"ffb83286")
		var col=BRASS if on else Color("628790")
		rect(x-12,43,24,29,col,9)
		rect(x-9,40,18,5,col,2)
		rect(x-9,70,18,4,col,2)
		if on:oval(x,58,6,10,LIGHT)
		else:line(x,49,x,64,"253f50",3)
	rect(v.EXIT.position.x,v.EXIT.position.y,v.EXIT.size.x,v.EXIT.size.y,GUIDE,19)
	text(v.EXIT.get_center().x,v.EXIT.get_center().y,"先离开",23,IVORY)
	if done:
		rect(43,585,1194,179,GUIDE,28)
		text(83,627,"江渡   /   双潮闸",21,BRASS,false,true)
		var msg="看见了？最后那条船，打了三下灯。"
		if v.choice==1:msg="手上全是煤灰。来，拿我的手巾擦一擦。"
		if v.practice:msg="灯都稳了。明晚见，我先去送这一船人。"
		text(83,682,msg,29,IVORY,false,true)
		text(83,728,("击退 %d 只潮影     躲过 %d 次扑击"%[v.cleared,v.evaded] if v.choice==0 else "点亮 3 盏渔灯     火候正好 %d 次"%v.tight),20,SALT,false)
		rect(v.NEXT.position.x,v.NEXT.position.y,v.NEXT.size.x,v.NEXT.size.y,BRASS,23)
		text(v.NEXT.get_center().x,v.NEXT.get_center().y,"记下这一班" if v.practice else "交还铜铃" if v.choice==0 else "收好修灯钳",25,DARK,true,true)
		return
	rect(27,580,1226,193,GUIDE,43)
	_stick(v)
	_button(v)
	if v.phase=="wick":
		_wick_hud(v)
		return
	var x=291
	var msg="跟着江渡上栈桥。"
	var hint="点有光圈的灯，或用左侧摇杆走过去。"
	var tag="江渡   /   双潮闸"
	if v.phase=="walk":
		tag="前往第 %d 盏灯"%(v.lit+1)
		if v.lit==1:msg="当心脚下，板子上有青苔。"
		if v.lit==2:msg="再往前一盏，船就能靠岸。"
		if v.keyboard:hint="按 A、D 移动，或按空格走到灯下。"
	if v.phase=="duel":
		tag="灯下的潮影    "+str(v.remaining())+" 只"
		for i in 3:_heart(640+i*39,626,i<v.health)
		if v.respawn>0:
			msg="浪下面有动静。"
			hint="等潮影身边露出金弧，再挥铃。"
		elif v.can_ring():
			msg="迎上去，挥铃！"
			hint="按空格迎击。" if v.keyboard else "点「迎击」，或直接点潮影。"
		elif v.vulnerable() and not v.close_enough():
			msg="再靠近一点。"
			hint="往潮影那边走两步，再挥铃。"
		else:
			msg="金弧亮起时挥铃。"
			hint="空格挥铃，按 X 闪避。" if v.keyboard else "也可以按闪避，或走出脚下红圈。"
	if v.phase=="flare":
		tag="第 %d 盏灯    /    亮了"%v.lit
		msg=["船头已经调过来了。","看，岸上有人在招手。","末班船进港了。"][v.lit-1]
		hint=""
	if v.phase=="recover":
		tag="江渡   /   我先替你挡着"
		msg="歇一下，等这道浪过去。"
		hint="已经亮起的灯还在。"
	if v.hint_clock>0. and not v.can_ring():msg=v.tip
	text(x,622,tag,21,BRASS,false)
	text(x,675,msg,27,IVORY,false,true)
	text(x,727,hint,21,SALT,false)

func scene(canvas,v):
	c=canvas
	var t=v.elapsed
	_surface(v,t)
	for i in 3:_lit(v.post(i).x,i,v.shine[i],t)
	_motion(v,t)
	_deck_hud(v)
	c=null
func plus(x,y,r,col):
	if r>1.2:super.plus(x,y,r,col)
	elif r>.46:dot(x,y,r,col)
