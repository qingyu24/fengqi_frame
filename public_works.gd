extends RefCounted
# The stalls sit behind the last walkable paving stone. All interaction
# points stay on the same shore as their district.
const R=preload("res://council_rules.gd")
const OAK="!8b4b2a"
const BRASS="#f8b44b"
const RIM="!583827"
const GREEN="!266857"
const CREAM="fff0c7"
const CLAY="#c44931"
const LEAF="^609e3f"
var shells=[]
var lamp
var banners
var station
var booth
var token=[]
var previous=-1
var built=-1
var glow
var stamps=[]
var pulley
var last_week=-1
func make(t):
	if t.zone=="D":_table(t)
	if t.zone=="E":_rope(t)
	if t.zone=="I":_night(t)
	sync(t)
func _feet(t,a,x,z):
	for side in [-1,1]:
		for dir in [-1,1]:
			t.box(a,x*side,.372,z*dir,.128,.725,.125,OAK)
			t.box(a,x*side,.14,z*dir,.169,.221,.17,GREEN)
	t.box(a,0,.737,0,x*2+.32,.178,z*2+.35,RIM)
func _table(t):
	var a=t.group(t.fixed,Vector3(-3.361,.043,4.99))
	_feet(t,a,.925,.404)
	t.box(a,0,.863,0,2.19,.085,1.205,GREEN)
	for z in [-.59,.59]:
		t.box(a,0,.86,z,2.195,.132,.045,BRASS)
		for j in 8:t.box(a,.212*j-.75,.764,z,.151,.188,.032,CREAM if j%2 else GREEN)
	t.ball(a,.018,.939,0,1.94,.188,.989,"^9aca63")
	for j in 3:
		var x=-.706+j*.68
		t.box(a,x,1.097,0,.382,.352,.41,CREAM)
		for s in [-1,1]:
			t.box(a,x+s*.122,1.33,0,.326,.088,.547,[GREEN,CLAY,BRASS][j]).rotation.z=-s*.577
		t.box(a,x,1.047,-.21,.125,.255,.02,GREEN)
	for x in [-.938,.384]:
		t.rod(a,Vector3(x,.911,.158),Vector3(x,1.437,.158),.06,OAK)
		t.ball(a,x,1.507,.158,.339,.47,.284,LEAF)
		for j in 3:t.ball(a,x-.105+j*.112,1.493+(j%2)*.067,.023,.102,.102,.102,"ff8b1b")
	t._spot("旧园沙盘","council",-3.36,3.76,2.)
func _rope(t):
	var a=t.group(t.fixed,Vector3(2.532,.074,-3.336))
	t.box(a,.42,1.361,0,.187,2.788,.187,RIM)
	t.box(a,.006,2.666,0,1.259,.174,.197,OAK)
	t.rod(a,Vector3(.43,2.08,0),Vector3(.026,2.617,0),.102,BRASS)
	t.rod(a,Vector3(-.359,2.679,0),Vector3(-.359,.729,0),.068,CREAM)
	for j in 10:t.ball(a,-.359,.768+j*.054,.004,.093,.097,.112,CLAY if j%2 else CREAM)
	for i in 5:
		var x=.148*i-.249
		t.rod(a,Vector3(x,2.637,0),Vector3(x,2.28,0),.019,CREAM)
		t.rod(a,Vector3(x,2.318,0),Vector3(x,1.656+i*.093,0),.098,BRASS)
		t.ball(a,x,1.61+i*.093,0,.081,.118,.081,CLAY)
	t._spot("钟亭长绳","chime",2.546,-2.064,2.72)
func _night(t):
	var a=t.group(t.fixed,Vector3(.304,.046,5.318))
	for i in 8:
		t.box(a,0,0,i*.252-.718,1.78,.129,.238,OAK if i%2 else "!a7643e")
	glow=t.group(t,a.position)
	for j in 3:
		var x=(j-1)*.734
		var z=.006+(j%2)*.984
		t.box(a,x,.346,z,.147,.842,.147,RIM)
		t.box(a,x,.661,z,.23,.087,.23,BRASS)
		t.ball(a,x,.941,z,.369,.503,.369,"34435b")
		t.ball(glow,x,.941,z,.393,.529,.393,"*ffbb3c")
		t.box(a,x,1.2,z,.404,.099,.404,GREEN)
		t.ball(a,x,1.296,z,.125,.144,.125,BRASS)
	t.batch(glow)
	t._spot("夜班栈桥","watch",.319,3.922,2.)
func _booth(t,j):
	var address=[3.243,-3.894,3.647][j]
	station=t._spot(["公地果棚","公地潮池","公地长桌"][j],"commons",address,3.84,2.63)
	station.zone=t.zone
	booth=t.group(t,Vector3(address,.044,5.194))
	var a=booth
	_feet(t,a,1.093,.46)
	var col=[CLAY,GREEN,"#4261a7"][j]
	for s in [-1,1]:
		t.box(a,s*1.055,1.157,.336,.145,2.294,.145,OAK)
		t.box(a,s*1.055,2.235,0,.133,.142,1.691,RIM)
	for i in 11:
		var x=(i-5)*.251
		t.box(a,x,2.412,0,.266,.11,1.985,col if i%2==0 else CREAM).rotation.x=-.19
		t.box(a,x,2.125,-.947,.257,.27,.088,col if i%2==0 else CREAM)
		t.ball(a,x,1.997,-.941,.255,.172,.102,col if i%2==0 else CREAM)
	var data=R.this_week(t.game)
	var n=R.output(data)
	var keep=R.units(data)[2]
	t.box(a,0,.856,0,2.426,.072,1.194,col)
	for i in 5:
		var x=-.85+i*.43
		if j==0:
			t.box(a,x,1.009,0,.394,.267,.693,"!d69555")
			t.box(a,x,1.067,-.363,.373,.076,.03,CREAM)
		elif j==1:
			t.box(a,x,.989,0,.411,.17,.78,"#3c99aa")
			t.ball(a,x,1.076,.114,.39,.077,.354,"^729449")
		else:
			t.ball(a,x,1.003,0,.378,.238,.395,CREAM)
			t.ball(a,x,1.097,0,.296,.053,.311,"9e633a")
	for i in mini(n,15):
		t.ball(a,-.85+i%5*.43,1.16+.055*(i/5),.19-(i/5)*.2,.209,.212 if j!=2 else .095,.199,["ff8c22","f5d4cf","ffbe57"][j])
	for i in mini(keep,10):
		t.ball(a,-.981+i*.203,.753,-.634,.148,.152,.085,BRASS)
	if R.pledge(t.game)==1:
		for i in 2:t.ball(a,-.761+1.52*i,1.791,-.502,.349,.435,.349,"*ffbd54")
	else:
		for i in 5:t.box(a,(i-2)*.215,1.763,.33,.174,.382,.041,CREAM)
	t.batch(a)
var tray
var meal=-1
func _meal(t):
	var j=preload("res://night_basket.gd").dish(t.game)
	if meal==j:return
	meal=j
	if is_instance_valid(tray):
		tray.hide()
		tray.queue_free()
	if j<0:return
	tray=t.group(t,Vector3(.304,.146,5.402))
	for x in [-.35,.35]:t.box(tray,x,.23,0,.12,.49,.55,OAK)
	t.box(tray,0,.5,0,1.06,.108,.71,RIM)
	t.box(tray,0,.564,0,1.03,.041,.69,CLAY)
	for z in [-.27,.27]:t.box(tray,0,.591,z,1.04,.023,.04,CREAM)
	if j==1:
		t.tube(tray,0,.622,0,.6,.07,CREAM)
		for x in [-.137,.137]:
			t.ball(tray,x,.731,0,.274,.223,.432,"#ef9029")
			for k in 3:t.ball(tray,x,.833,(k-1)*.102,.167,.029,.043,CREAM)
	else:
		for x in ([-.226,.226] if j==0 else [0.]):
			var w=.273 if j==0 else .54
			t.tube(tray,x,.721,0,w,.266,"#43948a",.64)
			t.tube(tray,x,.865,0,w+.052,.053,CREAM)
			t.tube(tray,x,.896,0,w,.017,"#a44613" if j==0 else "#ffc031")
			if j==2:
				for k in 3:t.ball(tray,.112*(k-1),.91,.093*sin(k*4.),.117,.047,.094,LEAF if k==1 else CREAM)
	t.batch(tray)

var last_stamp=-1
func sync(t):
	if t.zone=="I":_meal(t)
	var g=t.game
	var m=int(g.story.m)
	var j=int(g.story.choices[22]) if m==24 and g.story.choices.size()==24 else -1
	var stamp=int(g.story.get("public_week",-1)) if j>=0 and int(g.story.get("public_week",-1))==int((g.day-1)/7) else -1
	if previous==m and built==j and stamp==last_stamp:return
	last_stamp=stamp
	previous=m
	built=j
	if glow:glow.visible=m>=21
	if station:
		t.points.erase(station)
		station=null
		booth.hide()
		booth.queue_free()
	if j>=0 and t.zone==["D","I","B"][j]:_booth(t,j)

