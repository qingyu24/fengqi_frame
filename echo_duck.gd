extends RefCounted
# The two salt spirits are drawn by sound or fresh water. They are outside
# the combat target list, so neither the duck nor its visitors can be hit.
const Song=preload("res://echo_duck_song.gd")
const Models=preload("res://echo_duck_mesh.gd")
const JAR=Vector2(357,355)
const BANK=Vector2(676,514)
const STAND=JAR+Vector2(89,-9)
const START= [Vector2(-51,30),Vector2(42,35)]
const END= [Vector2(-52,14),Vector2(51,17)]
const BELL=Rect2(618,691,309,88)
const WATER=Rect2(943,691,309,88)
const PASS=Rect2(426,696,176,79)
const SKY=Color("77ecff")
const GOLD=Color("ffd78a")
const INK=Color("092a39ef")
const PAPER=Color("fff6da")
const PEACH=Color("ff966c")

var channel=-1
var parts=Models.new()
var phase="seek"
var age=0.
var choice=-1
var salt=[JAR+START[0],JAR+START[1]]
var quiet=true
var peal=0.
var call=0.
var chirp=0.
var cry_delay=.23
var left=0.
var failed=0
var declined=false

static func available(g):
	return int(g.story.get("m",0))>=9 and not g.story.mine.has("duck")

func setup(c):
	channel=int(c.game.story.get("porcelain",{}).get("channel",-1))
	parts.setup(c.world,self)
	c._info("罐上有两道青线。听，里面有叫声。" if channel in [0,1] else "有两声细细的叫声。留心哪儿先泛起水纹。",3.6)
	parts.tick(c,self,0.)

func near(c):
	return c._len(c.location-JAR)<127.

func at_bank(c):
	return c._len(c.location-BANK)<79.

func ready(c):
	return phase=="lead" and at_bank(c) and (choice==1 or _brought(c))

func _brought(c):
	for point in salt:
		if c._len(BANK-point)>155.:return false
	return true

func offer(c):
	return phase=="seek" and near(c) and not declined and c.aim.is_empty() and c.slide<=0. and not c.door_seek

func acting():
	return phase in ["lead","rush"]

func _settle(c):
	quiet=true
	for m in c.mobs:
		m.wait=maxf(1.43,m.wait)
		m.cast=0.
	c._clear_aim()
	c.attack=0.
	c.active=true
	c.message_time=0.

func take(c,n):
	if not offer(c):return
	_settle(c)
	choice=n
	age=0.
	phase="lead"
	peal=1.
	if choice==0:Song.sound(c,true,-14.,1.)
	else:c._sfx("water",-12.,.78)
	c._burst(c.location+Vector2(37,-48),GOLD if choice==0 else SKY,7)

func _back(c,txt):
	phase="seek"
	failed+=1
	age=0.
	choice=-1
	peal=0.
	declined=false
	c._info(txt,2.7)

func act(c):
	if not acting():return false
	if c.slide>0.:return true
	if phase=="lead":
		if not at_bank(c):
			c._info("走到发亮的圆台上。",1.1)
			return true
		if not ready(c):
			c._info("再等一小会儿。两团盐都得跟过来。",1.1)
			return true
		_settle(c)
		c._burst(BANK,GOLD if choice==0 else SKY)
		if choice==0:Song.sound(c,true,-11.,1.)
		else:c._sfx("water",-10.,.825)
		age=0.
		peal=1.
		phase="rush"
		left=(5.4 if choice==0 else 7.5)+minf(failed*1.25,4.)
		return true
	if not near(c):
		c._info("回到罐子旁，再伸手抱它。",.85)
		return true
	if not _brought(c):
		c._info("盐团还在路上，等它们走远一点。",.74)
		return true
	if not available(c.game):return true
	_settle(c)
	if not c._checkout({"stone":1,"copper":1},{"duck":{"choice":choice,"day":c.game.day}}):
		left=maxf(left,5.)
		c._info("没能写入存档。留在罐子旁，再试一次。",2.4)
		return true
	phase="safe"
	age=0.
	cry_delay=.36
	peal=1.
	c._sfx("coin",-15.,1.26)
	c._burst(JAR+Vector2(0,-70),GOLD,20)
	c.direction=(JAR-c.location).normalized()
	var tip="回洞口，拆开她的信。" if int(c.game.story.m)==9 else "小鸭想跟你回农场。"
	c._info("唐杏捡到石料和铜矿各一份。"+tip,6.)
	return true

func key(c,k):
	if offer(c) and k in [KEY_1,KEY_2,KEY_KP_1,KEY_KP_2]:
		take(c,0 if k in [KEY_1,KEY_KP_1] else 1)
		return true
	if k==KEY_ESCAPE and acting():
		_back(c,"先让盐团回去吧。靠近罐子还能再试。")
		return true
	return false

func press(c,p):
	if offer(c):
		if BELL.has_point(p):
			take(c,0)
			return true
		if WATER.has_point(p):
			take(c,1)
			return true
		if PASS.has_point(p):
			declined=true
			c._info("点陶罐可以再试。",1.5)
			return true
		if p.x>=410 and p.y>676:return true
	if acting() and c.EAT_RECT.has_point(p):
		_back(c,"先让盐团回去吧。靠近罐子还能再试。")
		return true
	return false

func tap(c,p):
	if phase=="safe":return false
	if p.distance_to(JAR)<72. or p.distance_to(JAR-Vector2(0,61))<55.:
		declined=false
		_settle(c)
		c.destination=STAND
		return true
	if acting():
		c._clear_aim()
		c.destination=BANK if p.distance_to(BANK)<69. else c._walkable(p)
		return true
	return false

func _salt_step(c,dt):
	for i in 2:
		var pos=JAR+START[i]
		var speed=202.
		if phase in ["rush","safe"]:
			pos=BANK+END[i]
			speed=314.
		elif phase=="lead" and choice==0:
			pos=c.location+END[i]
			speed=255.
		pos+=Vector2(9.*cos(age*2.65+i),6.*sin(age*3.51+i))
		salt[i]=c._move_toward(salt[i],pos,speed*dt)

func step(c,d):
	age+=d
	peal=maxf(0.,peal-d*.93)
	call=maxf(0.,call-4.2*d)
	if phase!="safe" and c.aim.is_empty() and not c.door_seek:
		# Keep the jar out of the farmer's silhouette when using the stick.
		var gap=(c.location-JAR)/c.STEP
		if gap.length()<77.:
			var away=gap.normalized() if gap.length()>.001 else Vector2.RIGHT
			c.location=c._walkable(JAR+away*c.STEP*77.)
			if c._len(c.destination-JAR)<77.:c.destination=c.location
	if not near(c):declined=false
	elif c.stride==0. and (offer(c) or phase=="rush"):
		c.direction=(JAR-c.location).normalized()
	if not c.aim.is_empty() and c.aim.type=="enemy":
		quiet=false
	elif offer(c) and not quiet:
		_settle(c)
	# First a soft, nasal double call. Rings follow the exact same clock so
	# the direction and the count survive muted audio.
	if phase!="safe" or age<2.:
		cry_delay-=d
		if cry_delay<=0.:
			cry_delay=2.84 if chirp else .31
			call=1.
			Song.sound(c,false,-16. if near(c) else -20.,1.02 if chirp else .906)
			chirp=1.-chirp
	_salt_step(c,d)
	if phase=="lead" and choice==1 and c.slide>0.:
		c._burst(c.location,SKY,14)
		_back(c,"碟子里的水洒了。回罐子旁再盛一碟吧。")
	elif phase=="rush":
		left-=d
		if left<=0.:
			_back(c,"盐团回来了。到陶罐旁再试，这次它们会停久些。")
	elif phase=="safe":
		# Two strokes and a more distant reply along the old spillway.
		for j in 3:
			var gap=[.895,1.337,2.223][j]
			if age>=gap and age-d<gap:
				if choice==0:Song.sound(c,true,-20.-j*2.,.985-.137*j)
				else:c._sfx("water",-18.-j*2.,.966-.11*j)
				c._burst((JAR+BANK)*.5+Vector2(112*j,-4*j),SKY,6)
		if age>6. and quiet:
			quiet=false
			if not c.peaceful and not c.mobs.is_empty():
				c._info("小鸭跟上来了。小心前面的潮影。",2.)

func _ripples(c,p,t,col):
	for j in 2:
		var r=t-j*.24
		if r>0. and r<1.:
			c._ring(p,28+r*83,Color(col,(1.-r)*.85),2.73)
			var f=p+Vector2(0.,-42.-33.*r)
			c._light_at(f,56.,col,.22*(1.-r))

func _spot(c,p,color):
	c._light_at(p,98.,color,.24+.09*cos(age*5.))
	c._ring(p,56+sin(age*6.)*4,color,3.)
	for i in 7:
		var u=TAU*i/7.+age*.85
		c._star(p+Vector2(cos(u)*59.,sin(u)*38.),3.7,color)

func _crumbs(c,to,color):
	var n=int(c.location.distance_to(to)/44.)
	if n<2:return
	for i in range(1,n):
		var part=(float(i)+fmod(age*1.56,1.))/n
		if part>.89:break
		var p=c.location.lerp(to,part)
		c._star(p,5.,Color(color,sin(PI*part)*.84))

func paint(c):
	if phase=="safe":
		for j in 3:
			var t=age-[.895,1.337,2.223][j]
			_ripples(c,(JAR+BANK)*.5+Vector2(112*j,-4*j),t,SKY)
		if age<4.8 and age>2.4:
			c._pill(Rect2(429,113,422,46),INK,22)
			c._label(640,143,"两声"+("铃响" if choice==0 else "水响")+"。石头底下又多了一声。",20,PAPER)
		return
	if phase=="seek":
		if channel in [0,1]:
			for k in 2:
				var p=JAR+Vector2(0,14.+k*7.)
				c.draw_arc(p,39.,.36,PI-.36,24,SKY,3.,true)
			if not near(c) and not declined:_crumbs(c,JAR,SKY)
		_ripples(c,JAR,fmod(age+.01,3.15)-.23,GOLD)
		_ripples(c,JAR,fmod(age+.01,3.15)-.54,GOLD)
	if phase=="lead":
		var col=GOLD if choice==0 else SKY
		_spot(c,BANK,col)
		if not at_bank(c):_crumbs(c,BANK,col)
		if choice==0:_ripples(c,c.location,fmod(age,1.45),GOLD)
	if phase=="rush":
		_spot(c,JAR,GOLD)
		_ripples(c,BANK,fmod(age,1.387),SKY if choice else GOLD)
		if not near(c):_crumbs(c,JAR,GOLD)
		var col=PEACH if left<2. else GOLD
		c._pill(Rect2(469,114,342,58),INK,18,Color(col,.86))
		c._label(640,143,"盐团回头前    %.1f 秒"%maxf(0.,left),21,col,true)
		c._pill(Rect2(490,152,300,6),Color("324c58"),3)
		var duration=(5.4 if choice==0 else 7.5)+minf(failed*1.25,4.)
		c._pill(Rect2(490,152,maxf(6.,300*left/duration),6),col,3)
	if call>.0:
		var r=1.-call
		for side in [-1.,1.]:
			for i in 2:
				var angle=.0 if side==1 else PI
				c.draw_arc(JAR+Vector2(side*23,-82),15.+i*9.+r*8.,angle-.65,angle+.49,12,Color(GOLD,call),3.,true)
	if phase=="seek" and offer(c):
		c._pill(Rect2(225,165,264,42),INK,21,Color(GOLD,.62))
		c._label(357,192,"盐团一直守着这只罐子",18,GOLD)
	elif declined:
		c._light_at(JAR-Vector2(0,75),55.,GOLD,.21)

func hint(c):
	if offer(c):return "引开盐团，腾出手来抱它。选一样带去圆台。"
	if phase=="seek" and channel in [0,1] and not declined:return "顺着蓝光找两道青线。小鸭就在那只罐里。"
	if phase=="seek":return "点陶罐可以继续救小鸭。" if declined else "有只小鸭卡在陶罐里。顺着叫声和水纹找一找。"
	if phase=="lead":
		if ready(c):return "两团盐都跟来了。再摇一声，把它们留在这里。" if choice==0 else "在圆台上放稳水碟。它们闻见水汽就会过来。"
		if at_bank(c):return "等两团盐都跟上来，再摇第二声。"
		return "顺着亮点把盐团引到圆台，别急着回头。" if choice==0 else "端稳水碟，走到发亮的圆台。翻滚会洒。"
	if phase=="rush":
		if not near(c):return "趁盐团没回头，快跑回陶罐旁！"
		return "就在这儿，轻轻把小鸭抱出来。" if _brought(c) else "等等，盐团还没走远……"
	return ""

func actions(c):
	if offer(c):
		c._button(PASS,"等一等","继续走动",Color("295060"))
		c._button(BELL,"摇铜铃" if c.touch else "1    摇铜铃","带着盐团走",c.AMBER)
		c._button(WATER,"摆淡水" if c.touch else "2    摆淡水","走慢些，能多留一会儿",c.TEAL)
		return true
	if not acting():return false
	var rush=phase=="rush"
	var enabled=near(c) and _brought(c) if rush else ready(c)
	var title="抱出小鸭" if rush else ("再摇一次" if choice==0 else "放下水碟")
	var note="靠近陶罐" if rush else "走到圆台"
	if not rush and at_bank(c) and not ready(c):note="等盐团跟上"
	if enabled:note="现在" if c.touch else "空格   /   E"
	c._button(c.EAT_RECT,"先放下","稍后再试",Color("295060"))
	c._button(c.SKIP_RECT,"闪避" if c.slide_wait<=0. else "%.1f 秒"%c.slide_wait,"会洒" if choice==1 and not rush else "快速翻滚",Color("285a70"))
	c._button(c.NEXT_RECT,"前往下层","出口已开" if c._open() else "封印中",c.TEAL if c._open() else Color("283e54"))
	c._button(c.ACT_RECT,title,note,c.AMBER if enabled else Color("366978"))
	return true
