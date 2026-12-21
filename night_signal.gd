extends RefCounted
# A reconstruction of the night, never a signal sent into the present.
const BUTTON=Rect2(884,680,316,70)
const BACK=Rect2(1000,34,221,70)
const DARK=Color("102633")
const AMBER=Color("ffd180")
const PAPER=Color("fff2ce")
var face=-1
var open=false
var found=false
var selected=-1
var sky=GradientTexture2D.new()
func _init():
	var g=Gradient.new()
	g.colors=PackedColorArray([Color("102038"),Color("386484"),Color("edac84"),Color("426784"),Color("102438")])
	g.offsets=PackedFloat32Array([0.,.34,.48,.481,1.])
	sky.gradient=g
	sky.width=4
	sky.height=512
	sky.fill_to=Vector2.DOWN

func pick(i):
	selected=i
	if i==2:found=true

func touch(p):
	if BACK.has_point(p):open=false
	elif Rect2(40,166,1200,426).has_point(p):pick(int((p.x-40)/400))

func box(c,x,y,w,h,color=DARK):
	c.draw_rect(Rect2(x,y,w,h),color)

func lamp(c,x,y,lit):
	box(c,x-5,y,10,95)
	box(c,x-18,y-23,36,46)
	box(c,x-23,y-28,46,6)
	box(c,x-12,y-17,24,34,AMBER if lit else Color("415467"))
	if lit:
		for i in 7:c.draw_circle(Vector2(x,y),20+i*9,Color("ffbb4614"))
		box(c,x-6,y-11,12,22,PAPER)
	else:c.draw_rect(Rect2(x-18,y-23,36,46),PAPER,false,2.)
	
func paint(v):
	var c=v.hud
	var t=v.clock
	c.draw_texture_rect(sky,Rect2(0,0,1280,800),false)
	for i in 89:
		c.draw_circle(Vector2(i*187%1280,17+i*73%223),.8+i%3*.36,Color(PAPER,.65+.32*sin(i+t)))
	c.draw_circle(Vector2(744,191),39,PAPER)
	for i in 3:
		var pts=PackedVector2Array()
		for x in range(0,1297,16):
			pts.append(Vector2(x,261+i*31+28*sin(x*.013+i)+19*cos(x*.029-i)+9*sin(x*.17)))
		pts.append_array(PackedVector2Array([Vector2(1296,386),Vector2(0,386)]))
		c.draw_colored_polygon(pts,[Color("806985"),Color("405371"),Color("203950")][i])
	for i in 143:
		var x=posmod(i*313,1280)
		var y=392+i*97%230
		box(c,x+6*sin(t+i),y,13+i%48,2,Color("a6ece647"))
	for side in [0,1]:
		var k=side*928
		box(c,k,373,352,22)
		for j in 8:
			box(c,k+21+42*j,384,8,28+j%3*5)
		for j in 4:
			var x=24+j*83+k
			var y=312+int(20*sin(j*6.93+side))
			box(c,x-30,y,64,378-y)
			c.draw_colored_polygon(PackedVector2Array([Vector2(x-44,y+3),Vector2(x,y-34),Vector2(x+48,y+3)]),DARK)
			box(c,x-18,y+10,11,16,Color("ffa664") if j%2==0 else Color("364457"))
		lamp(c,258+side*740,279,side==0)
	var bx=635+39*sin(t*.53)
	var by=431+4*sin(t*2)
	c.draw_colored_polygon(PackedVector2Array([Vector2(bx-139,by-35),Vector2(bx+132,by-35),Vector2(bx+96,by),Vector2(bx-98,by)]),DARK)
	box(c,bx-123,by-29,245,6,Color("58bcec"))
	box(c,bx-80,by-78,124,45)
	box(c,bx-93,by-85,149,9)
	lamp(c,bx+73,by-129,true)
	for i in 16:
		for j in 2:
			box(c,(258 if j==0 else bx+73)+15*sin(i+t*2)-12,(414 if j==0 else by+3)+i*6,8+i%6*6,3,Color(AMBER,.7-i*.04))
	v._text("钟亭    /    十二年前的夜里",237,68,28,PAPER)
	v._plate(BACK,DARK,PAPER)
	v._text("回到钟下",1110,69,23)
	for i in 3:
		var x=240+i*400
		v._plate(Rect2(x-134,510,268,68),AMBER if selected==i else DARK,AMBER if selected==i else PAPER)
		v._text(["上游栈桥","蓝漆船","下湾码头"][i] if v.mobile else ["A    上游栈桥","S    蓝漆船","D    下湾码头"][i],x,544,24,DARK if selected==i else PAPER)
	v._plate(Rect2(45,609,1190,156),DARK,AMBER)
	var clue="两岸点齐人，就在栈桥头亮灯。"
	if face in [0,1,2]:clue=["水已经漫过第三道红线。父亲一直盯着栈桥头。","看蓝漆船。父亲上岸后，船还在随潮水漂。","赵伯划下第二笔时，父亲正等两岸回灯。"][face]
	var reply="找一找，哪一处还没回灯？"
	if selected>=0:
		clue=["上游的灯挂在栈桥尽头，倒影一直在原处。","那点亮光顺水走，是船头的灯。","下湾的屋里还有灯火，码头的信号灯却暗着。"][selected]
		reply=["这一岸已经点齐人了。再看另一边。","父亲说，再亮的船灯也不能替岸上的人报平安。","他不能替没回话的人报平安。那根绳子，他攥到了天亮。"][selected]
	v._text("陆笙    /    "+clue,640,658,24,PAPER)
	v._text(reply,640,719,26,v.MINT)
