extends Control
const TYPE=preload("res://NotoFarm.ttf")
const NAVY=Color("122e39ee")
const DEEP=Color("103039")
const SHELL=Color("fff0c9")
const GOLD=Color("ffce73")
const ORANGE=Color("c34427")
const MINT=Color("85edcc")
const SHADE=Color("1323414c")
var v
var styles={}
func panel(rect,c,r=19):
	var k=Vector2i(c.to_rgba32(),r)
	if not styles.has(k):
		var mat=StyleBoxFlat.new()
		mat.bg_color=c
		mat.set_corner_radius_all(r)
		styles[k]=mat
	draw_style_box(styles[k],rect)
func text(x,y,width,txt,sz,col=SHELL,center=true):
	var pt=Vector2(x,y+(TYPE.get_ascent(sz)-TYPE.get_descent(sz))*.5)
	draw_string(TYPE,pt,txt,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,width,sz,col)
func oval(p,r,c):
	draw_circle(p,r,c,true,-1.,true)
func ring(p,r,w,c):
	draw_arc(p,r,0,TAU,48,c,w,true)
func petal(p,r,c,phase=0.,spikes=4):
	if r<.75:return
	var a=PackedVector2Array()
	for j in spikes*2:
		var t=PI*j/spikes+phase
		a.append(p+Vector2(cos(t),sin(t))*r*(1. if j%2==0 else .43))
	draw_colored_polygon(a,c)
func marker(p):
	var t=v.clock
	var tone=[Color("e44026"),Color("0c846d"),Color("e7881e")][v.passed]
	var d=v.flip
	var chosen=v.aim=="flag"
	var r=38.+3.*sin(t*3.12)
	oval(p,r+5.,SHADE)
	ring(p,r+6.,3.,GOLD if chosen else SHELL)
	for i in 2:
		var a=t*1.67+PI*i
		petal(p+Vector2(cos(a),sin(a))*(r+6.),7.,SHELL,t)
	oval(p,30.,SHELL)
	oval(p,27.,tone)
	for j in range(13):
		var a=p+Vector2((j*6.+21.)*d,sin(t*4.6-.48*j)*j*.51)
		var b=p+Vector2((j*6.+27.)*d,sin(t*4.6-.48*(j+1))*(j+1)*.51)
		var h=Vector2(0,10.-j*.27)
		draw_colored_polygon(PackedVector2Array([a-h,b-h,b+h,a+h]),tone if j%5!=2 else SHELL)
	text(p.x-22,p.y,44,str(v.passed+1),31,Color.WHITE)
func bloom(p,index):
	var t=v.clock
	oval(p,34.,SHADE)
	ring(p,33.,2.,SHELL)
	if v.aim==str(index):ring(p,39.+4.*sin(t*3.5),3.,GOLD)
	for i in 5:
		var a=i*TAU/5.+t
		var d=Vector2(cos(a),sin(a))
		oval(p+d*14.,10.,SHELL)
		oval(p+d*14.,8.,GOLD)
	oval(p,10.,ORANGE)
	oval(p,6.,SHELL)
func winds():
	var e=v.eddy()
	var p=v.draft()
	var t=v.clock
	for i in 4:
		var x=i*1.67+3.*t
		var a=PackedVector2Array()
		for j in 21:
			var f=.047*j
			a.append(e+Vector2(cos(x+f*1.91),sin(x+f*1.91))*(13.+36.*f)*Vector2(1.34,.9))
		draw_polyline(a,Color("62234283"),5.,true)
		draw_polyline(a,Color("ff9962dd"),2.,true)
		petal(a[-1],6.,GOLD,x)
	for i in 3:
		var r=wrapf(t*.67+i*.3333,0.,1.)
		var b=p+Vector2(0.,(r-.5)*-169.)
		var c=sin(r*PI)
		var a=[b+Vector2(-22.,15.),b,b+Vector2(22.,15.)]
		draw_polyline(PackedVector2Array(a),Color(DEEP,.34*c),9.,true)
		draw_polyline(PackedVector2Array(a),Color(MINT,c),5.,true)
	for i in 16:
		var at=Vector2(wrapf(i*239+t*75*v.wind,-35.,1330.),125.+fmod(i*185.,404.)+14.*sin(t*2+i))
		draw_line(at,at+Vector2(23.+9.*sin(t+i),4.*cos(i+t)),Color(1.,.98,.8,.61),1.7,true)
func pads():
	var c=v.STICK
	oval(c,106.,NAVY)
	ring(c,88.,2.,Color("82b9a5"))
	for i in 4:
		var d=Vector2.RIGHT.rotated(i*PI*.5)
		var t=Vector2(-d.y,d.x)
		draw_polyline(PackedVector2Array([c+67.*d-12.*t,c+78.*d,c+67.*d+12.*t]),MINT,4.,true)
	oval(c+v.axis*62.,42.,Color("327878"))
	ring(c+v.axis*62.,42.,2.,MINT)
	text(c.x-40+v.axis.x*62.,c.y+v.axis.y*62.,80,"掌舵",21,SHELL)
	var p=v.OUT
	var act="out" in v.fingers.values() or v.manual.y<-.2
	oval(p,89.,NAVY)
	oval(p,80. if act else 75.,SHELL if act else GOLD)
	text(p.x-64,p.y+8,128,"放线",32,DEEP)
	draw_polyline(PackedVector2Array([p+Vector2(-13,-27),p+Vector2(0,-38),p+Vector2(13,-27)]),DEEP,4.,true)
	p=v.REEL
	act="reel" in v.fingers.values() or v.manual.y>.2
	oval(p,68.,NAVY)
	oval(p,60. if act else 56.,SHELL if act else Color("376769"))
	ring(p,57.,2.,MINT)
	text(p.x-54,p.y-6,108,"收线",26,DEEP if act else SHELL)
	draw_polyline(PackedVector2Array([p+Vector2(-12,20),p+Vector2(0,30),p+Vector2(12,20)]),DEEP if act else MINT,4.,true)
func _draw():
	var done=v.phase=="done"
	if not done:
		winds()
		if v.aim=="sky":ring(v.destination,16.,2.4,SHELL)
		for j in 2:
			if not v.buds[j]:bloom(v.flower(j),j)
		marker(v.flag_screen())
	for j in 2:
		if v.buds[j] and v._sail.ribbon[j].size()>12:
			var at=v._sky.cam.unproject_position(v._sail.ribbon[j][12])
			for i in 5:oval(at+Vector2.RIGHT.rotated(i*TAU/5.+v.clock)*7.,5.3,GOLD)
			oval(at,4.8,ORANGE)
	if v.joy>0:
		for j in 15:
			var d=Vector2.RIGHT.rotated(j*2.394)
			var pos=v.sparkle+d*(1.-v.joy)*(84+j*5)
			petal(pos,(4+j%5)*v.joy,Color(SHELL if j%2 else GOLD,v.joy),v.clock)
	panel(Rect2(32,23,557,66),NAVY)
	text(52,56,140,"远岸的风筝",24,SHELL)
	text(213,56,88,"彩带",22,MINT)
	for i in 3:
		var a=Vector2(316+i*36.,56.)
		oval(a,13.,GOLD if i<v.passed else Color("456676"))
		if i<v.passed:draw_polyline(PackedVector2Array([a+Vector2(-6,0),a+Vector2(-1,5),a+Vector2(6,-5)]),DEEP,2.7,true)
	text(427,56,136,"风花   %d / 2"%(v.score-1),22,GOLD)
	panel(Rect2(605,23,174,66),NAVY)
	text(606,56,172,"最高 %d 米"%roundi(v.peak) if done else "%.1f 米"%v.height(),23,SHELL)
	panel(v.EXIT,NAVY)
	text(1088,56,155,"放弃记录" if done else "先回去",22,SHELL)
	if not done:
		pads()
		panel(Rect2(297,630,531,116),NAVY,28)
		var h="点彩带借风飞过去，也能用摇杆。"
		var s="蓝箭头往上托，橙色旋风往下压。"
		if v.keyboard:
			h="方向键掌舵，空格放线，X 收线。"
			s="回车追彩带，1 和 2 追风花。"
		elif v._still>4.5 and v.score<3:
			h="顺路碰一朵风花，多得一颗星。"
		if v.duration>0:h=v.hint
		if v.spoke>0:s=v.speech
		text(309,663,508,h,24,SHELL)
		text(309,712,508,s,21,MINT)
	else:
		panel(Rect2(45,600,1191,163),NAVY,32)
		for i in 3:
			petal(Vector2(122+i*76,678),34.,GOLD if v.score>i else Color("486776"),-PI/2.,5)
		text(351,650,543,("纸燕" if v.variant==0 else "锦鲤")+"飞过了三支彩带。",30,GOLD,false)
		text(351,713,540,v.speech,21,SHELL,false)
		panel(v.NEXT,GOLD,24)
		text(927,699,301,"把风筝收好",27,DEEP)
