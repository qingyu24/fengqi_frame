extends Control

const STUB=preload("res://boat_stub_art.gd")
const FONT=preload("res://NotoFarm.ttf")
const INK=Color("123835")
const CREAM=Color("fff3d9")
const GLOW=Color("ffe499")
const MINT=Color("8de5c8")
const GOLD=Color("ffbd5e")
const TAG=Color("d3572a")
const COIR=Color("eabd79")
const NAVY=Color("212f32")
const RED=Color("ad3f26")
const PALE=Color("fdf2c4")
var mend
var ticket
var _ink
var _cache={}

func _ready():
	size=Vector2(1280,800)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	if mend.first:
		ticket=Control.new()
		ticket.mouse_filter=Control.MOUSE_FILTER_IGNORE
		ticket.size=Vector2(1000,400)
		ticket.pivot_offset=ticket.size*.5
		ticket.hide()
		add_child(ticket)
		_ink=STUB.new()
		ticket.draw.connect(_ink.paint_face.bind(ticket,true))

func _draw():
	_strands()
	_edges()
	_holes()
	_hud()

func _strands():
	# Draw the mesh in batches. Wave displacement travels through shared nodes.
	var m=mend
	var lows=PackedVector2Array()
	var rope=PackedVector2Array()
	var light=PackedVector2Array()
	var shine=PackedVector2Array()
	for e in m.fibers:
		var a=m.positions[e.x]
		var b=m.positions[e.y]
		var mid=a.lerp(b,.5)+Vector2(.58*sin(e.x),1.5+sin(.8*e.y))
		for p in [a,mid,mid,b]:
			lows.append(p+Vector2(-6,13))
			rope.append(p)
			light.append(p+Vector2(.52,-1.17))
		shine.append(a.lerp(mid,.17)+Vector2(.52,-1.17))
		shine.append(a.lerp(mid,.57)+Vector2(.52,-1.17))
	draw_multiline(lows,Color("05293047"),6.,true)
	draw_multiline(rope,Color("593927"),6.5,true)
	draw_multiline(rope,Color("bc8850"),4.8,true)
	draw_multiline(light,Color("edc47e"),2.6,true)
	draw_multiline(shine,Color("ffedb4"),1.8,true)
	for i in m.moves:
		var p=m.positions[i]
		draw_circle(p+Vector2(-.6,1.),6.,Color("5f3920"),true,-1.,true)
		draw_circle(p,5.,Color("e0a85c"),true,-1.,true)
		draw_line(p+Vector2(-2,2),p+Vector2(3,-3),Color("ffe2a0"),2.,true)
	for e in m.placed:
		var a=m.positions[e.x]
		var b=m.positions[e.y]
		draw_line(a+Vector2(-5,11),b+Vector2(-5,11),Color("0727335a"),7.,true)
		draw_line(a,b,Color("693528"),9.,true)
		draw_line(a,b,Color("ef6027"),6.8,true)
		draw_line(a+Vector2(.5,-2),b+Vector2(.5,-2),GLOW,2.,true)
		for i in 3:
			var p=a.lerp(b,.28+i*.19)
			draw_line(p+Vector2(-3,0),p+Vector2(3,0),Color("ffc268"),2.,true)
	for k in 2:
		if k<m.ordinal or (k==m.ordinal and m.phase in ["switch","drop","done"]):
			for i in m.anchors[k]:
				var p=m.positions[i]
				draw_circle(p,8.,Color("8b3523"),true,-1.,true)
				draw_circle(p,6.,Color("fb6a32"),true,-1.,true)
				draw_line(p+Vector2(-4,-2),p+Vector2(4,0),GLOW,3.,true)

func _edges():
	var m=mend
	for idx in 4:
		var nums=[[0,2,4,6,8,10,12,14],[90,92,94,96,98,100,102,104],[0,30,60,90],[14,44,74,104]][idx]
		var line=PackedVector2Array()
		for i in nums:line.append(m.positions[i])
		_mainrope(line,1. if idx<2 else .78)
	for row in 2:
		for j in [1,3,5,7,9,11,13]:
			var a=m.positions[j-1+row*90]
			var b=m.positions[j+1+row*90]
			var bob=a.lerp(b,.5)
			_float(bob,a.direction_to(b).angle()+.06*sin(m.time*1.6+j),((j+row*2)%4)==1,row==0)
	for idx in 4:
		var off=m.PIER.PILES[idx]
		var toward=m.positions[[0,14,90,104][idx]]
		var dx=signf(off.x-640.)
		var rope=PackedVector2Array()
		for k in 19:rope.append(off+Vector2(40.*dx*cos(PI*.13+k*TAU/18.),27.*sin(PI*.13+k*TAU/18.)))
		rope.append(toward)
		_mainrope(rope,.86)
		var p=off-Vector2(dx*39,0)
		for i in range(-1,2):
			draw_line(p+Vector2(11,-14)+Vector2(0,i*7),p+Vector2(-10,-10)+Vector2(0,i*7),Color("713d24"),10.,true)
			draw_line(p+Vector2(11,-14)+Vector2(0,i*7),p+Vector2(-10,-10)+Vector2(0,i*7),COIR,7.,true)
			draw_line(p+Vector2(11,-16)+Vector2(0,i*7),p+Vector2(-10,-12)+Vector2(0,i*7),PALE,2.,true)

func _mainrope(rope,factor):
	var offset=PackedVector2Array()
	var sheen=PackedVector2Array()
	var twists=PackedVector2Array()
	var last=Vector2.ZERO
	for point in rope:
		offset.append(point+Vector2(-3,6))
		sheen.append(point+Vector2(1.3,-3.1)*factor)
		if last!=Vector2.ZERO:
			var tangent=last.direction_to(point)
			var across=tangent.orthogonal()
			var count=roundi(last.distance_to(point)/(10.*factor))
			for i in count:
				var p=last.lerp(point,(i+.44)/count)
				var q=(across*6.-tangent*3.5)*factor
				twists.append(p-q)
				twists.append(p+q)
		last=point
	draw_polyline(offset,Color("3c1b1561"),18.*factor,true)
	draw_polyline(rope,Color("663920"),15.*factor,true)
	draw_polyline(rope,Color("bd6a2e"),12.*factor,true)
	draw_polyline(sheen,Color("f6ba5d"),6.*factor,true)
	if twists.size():draw_multiline(twists,Color("ffe296a0"),3.2*factor,true)

func _float(p,angle,warm,top):
	var factor=.84 if top else 1.
	draw_set_transform(p,angle,Vector2.ONE*factor)
	_box(Rect2(-25,-10,50,37),Color("0e241e6b"),16)
	_box(Rect2(-26,-18,52,36),Color("632d22"),16)
	_box(Rect2(-25,-17,50,33),Color("b13621") if warm else Color("1b6d70"),16)
	_box(Rect2(-23,-16,46,26),Color("ed6231") if warm else Color("26928d"),13)
	_box(Rect2(-20,-14,40,14),Color("ff8e43") if warm else Color("57cab1"),7)
	draw_rect(Rect2(-7,-17,14,33),Color("d59456"))
	draw_rect(Rect2(-7,-17,14,26),Color("ffe8ae"))
	draw_line(Vector2(-11,-9),Vector2(12,-9),Color("fff1ba"),3.,true)
	draw_circle(Vector2(15,-9),1.8,CREAM)
	draw_set_transform(Vector2.ZERO)

func _holes():
	var m=mend
	for k in 2:
		if k<m.ordinal or (k==m.ordinal and m.phase not in ["weave","knot"]):continue
		var live=k==m.ordinal
		for e in m.holes[k]:
			if e in m.placed:continue
			_tassel(m.positions[e.x],m.positions[e.y],live)
			_tassel(m.positions[e.y],m.positions[e.x],live)
		for i in m.anchors[k]:
			var p=m.positions[i]
			if live:
				var accessible=false
				for e in m.holes[k]:
					if not e in m.placed and (e.x==i or e.y==i):accessible=true
				if not accessible:
					draw_circle(p,9.,RED,true,-1.,true)
					draw_circle(p,6.,Color("ff8240"),true,-1.,true)
					continue
				if i==m.thread.back():continue
				var selected=m.keyboard and p==m.next_point()
				draw_circle(p,19.,Color("194946bb"),true,-1.,true)
				draw_circle(p,13.,Color("8e4a29"),true,-1.,true)
				draw_arc(p,13.,0.,TAU,32,PALE,5.5,true)
				draw_circle(p,9.,Color("17413e"),true,-1.,true)
				draw_arc(p,11.,3.32,5.47,16,COIR,2.,true)
				if selected:
					draw_arc(p,25.,0.,TAU,40,CREAM,3.,true)
					draw_circle(p,4.,GOLD,true,-1.,true)
			else:
				draw_circle(p,10.,Color("76412a"),true,-1.,true)
				draw_arc(p,8.,0.,TAU,22,COIR,4.,true)
	if m.phase in ["weave","knot"]:
		var tip:Vector2=m.positions[m.thread.back()]
		if m.thread.size()>1 and m.instant<.16:
			var from=m.positions[m.thread[-2]]
			var t=smoothstep(0.,.16,m.instant)
			tip=from.lerp(tip,t)-Vector2(0,19)*sin(PI*t)
		var ready=m.phase=="knot" and m.instant>.12
		var dragging=m.phase=="weave" and m.touching=="thread" and tip.distance_to(m.tip)>28.
		if dragging:
			var d=(m.tip-tip).limit_length(148.)
			_skein(tip,tip+d)
		elif m.phase=="weave" and (m.keyboard or m.idle>2.1 or m.warning>0.):
			var dst=m.next_point()
			var glow=.5+.5*sin(m.time*4.)
			draw_arc(dst,24.+glow*5.,0.,TAU,48,Color(GLOW,.44+.41*glow),2.,true)
			for j in 4:
				var f=fposmod(.82*m.time+j*.217,1.)
				draw_circle(tip.lerp(dst,f),2.+2.*sin(PI*f),Color(PALE,.78),true,-1.,true)
		for radius in [33.,42.,51.]:
			draw_circle(tip,radius+3.*sin(m.time*4.2),Color("ffce5a1e"),true,-1.,true)
		draw_circle(tip,26.,Color("873c21"),true,-1.,true)
		draw_circle(tip,23.,GOLD,true,-1.,true)
		draw_circle(tip,15.,Color("af4627"),true,-1.,true)
		draw_arc(tip,21.,3.9,6.,16,PALE,3.,true)
		if ready:
			draw_circle(tip,39.,Color("163938df"),true,-1.,true)
			draw_arc(tip,38.,0.,TAU,48,GLOW,3.,true)
			if m.hold>0.:draw_arc(tip,38.,-PI*.5,-PI*.5+TAU*(m.hold/m.GRIP),54,MINT,9.,true)
			_txt("按住",tip.x,tip.y,21,PALE,true)
		elif not dragging:
			_shuttle(tip+Vector2(0,-1.5+sin(m.time*3.)*3.),-.79+.075*sin(m.time*2.))
	for f in m.flashes:
		var t=float(f[1])
		if t>.48:continue
		for i in 8:
			var delta=Vector2.from_angle(TAU*i/8.+t*.4)
			draw_line(f[0]+delta*(19.+t*100.),f[0]+delta*(32.+t*74.),Color(GLOW,.88*(1.-t/.48)),3.,true)

func _tassel(a,b,live):
	var dir=a.direction_to(b)
	var across=dir.orthogonal()
	var start=a+dir*6
	var end=a+dir*(24.+4.*sin(a.x*.09))+across*1.8
	draw_line(start,end,Color("bd703c"),6.,true)
	draw_line(start,end,COIR,3.,true)
	for i in [-1,0,1]:
		var offset=across*5.8*i+dir*(9.+i)
		draw_line(end,end+offset,CREAM if live else COIR,2.4,true)

func _skein(p,q):
	var pts=PackedVector2Array()
	for i in 12:
		var a=i/11.
		pts.append(p.lerp(q,a)+Vector2(.5,1.)*sin(a*PI)*11.)
	draw_polyline(pts,Color("96351b"),9.,true)
	draw_polyline(pts,GOLD,5.,true)
	_shuttle(q,q.direction_to(p).angle()+PI)
	
func _shuttle(p,angle):
	draw_set_transform(p,angle)
	var hull=PackedVector2Array([Vector2(-46,-13),Vector2(24,-13),Vector2(52,0),Vector2(24,13),Vector2(-46,13),Vector2(-38,0),Vector2(-46,-13)])
	draw_polyline(hull,Color("53261c"),5.,true)
	draw_colored_polygon(hull,Color("dc813d"))
	draw_line(Vector2(-43,-11),Vector2(23,-11),GLOW,3.,true)
	draw_line(Vector2(23,-11),Vector2(47,0),GLOW,2.6,true)
	draw_line(Vector2(-35,0),Vector2(26,0),Color("763920"),12.,true)
	draw_line(Vector2(-29,0),Vector2(20,0),Color("ffda85"),5.,true)
	for x in range(-15,15,5):
		draw_line(Vector2(x,-14),Vector2(x-5,14),RED,7.,true)
		draw_line(Vector2(x,-14),Vector2(x-5,11),Color("ff632e"),4.,true)
		draw_line(Vector2(x,-12),Vector2(x-1,-4),Color("ffbd70"),2.,true)
	draw_set_transform(Vector2.ZERO)

func _box(r,c,bend=14.,line=Color.TRANSPARENT):
	var key=[c,bend,line]
	if not _cache.has(key):
		var style=StyleBoxFlat.new()
		style.bg_color=c
		style.set_corner_radius_all(int(bend))
		if line.a>.001:
			style.set_border_width_all(2)
			style.border_color=line
		_cache[key]=style
	draw_style_box(_cache[key],r)

func _txt(text,x,y,px,tint,center=false):
	if center:x-=FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
	draw_string(FONT,Vector2(roundf(x),roundf(y+px*.347)),text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)

func _ticket():
	var m=mend
	var t=minf(m.since,1.45) if m.phase=="drop" else 1.45
	if t<.15:return
	var f=clampf((t-.15)/1.1,0.,1.)
	var drift=smoothstep(.0,1.,f)
	var pos=Vector2(906,158).lerp(Vector2(640,354),drift)
	pos+=Vector2(-32.*sin(f*TAU),-39.*sin(f*PI)+14.*sin(f*TAU*2.))
	var k=.053+.523*smoothstep(0.,.86,f)
	var rot=-.05+.44*(1.-f)*sin(8.1*f+.84)
	draw_rect(Rect2(0,0,1280,800),Color(Color("103530"),.38*drift))
	draw_set_transform(pos,rot,Vector2.ONE*k)
	_box(Rect2(-511,-176,1006,396),Color("18191872"),15)
	draw_set_transform(Vector2.ZERO)
	ticket.position=pos-ticket.pivot_offset
	ticket.rotation=rot
	ticket.scale=Vector2.ONE*k
	ticket.show()

func _hud():
	var m=mend
	var live=m.phase in ["weave","knot","switch"]
	_box(Rect2(31,23,317,66),Color("123835ed"),29)
	for j in 2:
		var center=Vector2(67,49+j*15)
		var line=PackedVector2Array()
		for v in [Vector2(0,-8),Vector2(11,0),Vector2(0,8),Vector2(-11,0),Vector2(0,-8)]:line.append(center+v)
		draw_polyline(line,GOLD,2.,true)
	_txt("浮灯渡口",98,56,26,CREAM)
	draw_line(Vector2(223,43),Vector2(223,69),Color("cab785"),2.,true)
	_txt("补渔网",248,56,22,GLOW)
	if live:
		_box(Rect2(437,24,406,65),Color("103733e8"),30)
		for k in 2:
			var x=475+178*k
			var color=MINT if k<m.ordinal or (k==m.ordinal and m.phase=="switch") else GOLD if k==m.ordinal else Color("92ada3")
			_txt("第一处" if not k else "第二处",x,56,21,color)
			for i in m.holes[k].size():
				var p=Vector2(x+82+i*11.,56.)
				var filled=i<m.seam.size() if k==m.ordinal else k<m.ordinal
				draw_circle(p,4.4,color if filled else Color("5a7973"),true,-1.,true)
		_box(m.EXIT,Color("143532ee") if m.touching!="back" else INK,31)
		draw_line(Vector2(1118,48),Vector2(1134,64),CREAM,2.8,true)
		draw_line(Vector2(1134,48),Vector2(1118,64),CREAM,2.8,true)
		_txt("离开",1154,55,24,CREAM)
	if not live:
		if m.first:_ticket()
		if m.phase=="done":
			_box(Rect2(1030,24,218,66),Color("103733ee"),29)
			_txt("针脚",1054,56,22,CREAM)
			for j in 3:
				var p=Vector2(1136+j*35,56)
				var pts=PackedVector2Array([p+Vector2(0,-13),p+Vector2(12,0),p+Vector2(0,13),p+Vector2(-12,0),p+Vector2(0,-13)])
				if j<m.quality():
					draw_colored_polygon(pts,GOLD)
					draw_line(p+Vector2(-8,0),p+Vector2(0,-9),PALE,2.5,true)
				else:draw_polyline(pts,Color("83aea1"),2.,true)
	_box(Rect2(45,662,1190,106),Color("14251e5e"),39)
	_box(Rect2(45,656,1190,106),Color("113835f5"),39,Color("c8dfba64"))
	if live:
		var line="沿斜边穿线，补出一个菱形。" if m.ordinal==0 else "两个网眼共用一条边，每条边只穿一次。"
		var tip="点相邻的白圈，或从网梭拖过去。" if not m.keyboard else "方向键选绳头，空格穿线。退格可以拆下一针。"
		if m.phase=="knot":
			line="按住绳结或右边的按钮。"
			_box(m.TIE,Color("276755"),30,GOLD)
			if m.hold>.035:_box(Rect2(680,672,277*minf(1.,m.hold/m.GRIP),78),Color("368b70"),24)
			_txt("按住收紧",818,710,25,PALE,true)
			tip="等绿色围成一圈再松开。" if not m.keyboard else "按住空格，围成一圈再松开。"
		elif m.phase=="switch":
			line="这一处补牢了。"
			tip="再看看另一边。"
		if m.warning>0.:tip=m.note
		_txt(line,104,690,28,CREAM)
		_txt(tip,105,728,21,MINT if not m.warning>0. else GOLD)
		var undo=m.seam.size() and m.phase!="switch"
		_box(Rect2(992,675,215,69),Color("497265") if m.touching=="undo" else Color("274b46"),26,Color("6b9886") if undo else Color.TRANSPARENT)
		_txt("退一针",1099,709,24,CREAM if undo else Color("89a39a"),true)
	else:
		_txt("网一收紧，浮子下掉出一张旧票。" if m.first else "结收好了，明早还能赶一网。",100,691,28,CREAM)
		_txt("江渡　等等……船印还在，翻过来看看。" if m.first else "江渡　天亮以前，潮水会把鱼送回来。",101,728,21,GLOW)
		if m.phase=="done":
			_box(Rect2(923,673,281,72),GOLD if m.touching!="ticket" else COIR,31)
			_txt("拾起船票" if m.first else "收好渔网",1064,709,26,INK,true)
