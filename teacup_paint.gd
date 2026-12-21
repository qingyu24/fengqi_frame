extends RefCounted
# Horizontal position is the wrapped angle; vertical position is height
# measured from the lip. A point uses 16 bits of angle and 8 bits of height.
const GLAZES=["ffeac7","92d9c1","8dc4e7","ec9c97","345984","d59d5a"]
const TRIM=["20676b","28665d","27436e","923c44","efb95a","663a40"]
const INKS=["214268","267b62","b43243","f58c29","fdf2d8","703855"]
const SIZES=[.009,.018,.033]
const PERSONAL=["飞信","年轮","蜜橘","麦穗","白帆","雏鸡","白鹭","青瓷","印章","纸鸢","晨钟","潮珠"]
const LABELS=["","狸猫","小兔","锦鲤","雏菊","青枝","草莓","星光"]
const MAX_MARKS=42
const MAX_POINTS=852
const DARK="402941"
const MILK="fff6d9"
const GOLD="ffbb37"
const RED="d94a46"
const LEAF="247d63"
const NAVY="183c5c"
const PINK="f69388"
var data={}
var image:Image
var texture:ImageTexture
var unit=1.
var width=1
var height=1
var origin=Vector2.ZERO
var scale=1.
var dirty=false

static func _number(v,limit):
	return clampi(int(v),0,limit) if typeof(v) in [TYPE_INT,TYPE_FLOAT] else 0

static func recipe(guest):
	var i=clampi(int(guest),0,11)
	return {"v":1,"guest":i,"glaze":[0,5,1,0,2,3,1,4,0,2,4,1][i],"band":i%3,"marks":[[0,32768,117]]}

static func clean(pattern:Dictionary):
	var d=recipe(_number(pattern.get("guest",0),11))
	d.glaze=_number(pattern.get("glaze",d.glaze),5)
	d.band=_number(pattern.get("band",d.band),3)
	if not pattern.get("marks") is Array:return d
	d.marks=[]
	var left=MAX_POINTS
	for m in pattern.marks:
		if d.marks.size()>=MAX_MARKS:break
		if not m is Array or m.size()!=3:continue
		if m[2] is String:
			if m[2].length()>left*4 or m[2].length()<4 or m[2].length()%4!=0:continue
			var bytes=Marshalls.base64_to_raw(m[2])
			if bytes.size()*4!=m[2].length()*3:continue
			left-=bytes.size()/3
			d.marks.append([_number(m[0],5),_number(m[1],2),m[2]])
		else:d.marks.append([_number(m[0],19),_number(m[1],65535),_number(m[2],255)])
	return d

static func pack(points):
	var buf=PackedByteArray()
	buf.resize(points.size()*3)
	for i in points.size():
		buf.encode_u16(i*3,clampi(roundi(points[i].x*65535.),0,65535))
		buf[i*3+2]=clampi(roundi(points[i].y*255.),0,255)
	return Marshalls.raw_to_base64(buf)

static func unpack(encoded):
	var bytes=Marshalls.base64_to_raw(encoded)
	var points=PackedVector2Array()
	for i in bytes.size()/3:points.append(Vector2(bytes.decode_u16(i*3)/65535.,bytes[i*3+2]/255.))
	return points

func remaining():
	var left=MAX_POINTS
	for m in data.marks:
		if m[2] is String:left-=m[2].length()/4
	return left

func setup(pattern,h,mips=false):
	data=pattern
	height=h
	width=h*3
	unit=float(h)
	image=Image.create(width,height,false,Image.FORMAT_RGBA8)
	repaint()
	if mips:image.generate_mipmaps()
	texture=ImageTexture.create_from_image(image)
	dirty=false

func flush():
	if dirty:
		texture.update(image)
		dirty=false

func _box(x,y,w,h,col):
	var top=maxi(0,y)
	var len=min(height,y+h)-top
	if len<=0 or w<=0:return
	if w>=width:
		image.fill_rect(Rect2i(0,top,width,len),col)
		return
	var left=posmod(x,width)
	var end=left+w
	image.fill_rect(Rect2i(left,top,mini(w,width-left),len),col)
	if end>width:image.fill_rect(Rect2i(0,top,end-width,len),col)

func _oval(p,rx,ry,c):
	var from=maxi(0,roundi(p.y-ry))
	var to=mini(height-1,roundi(p.y+ry))
	for y in range(from,to+1):
		var n=(y-p.y)/maxf(.5,ry)
		var w=sqrt(maxf(0.,1.-n*n))*rx
		var x=roundi(p.x-w)
		_box(x,y,1+roundi(p.x+w)-x,1,c)

func _line(a,b,r,c):
	# Capsule scanlines give round, contiguous brush strokes without a
	# full texture repaint or allocating a node for each dab.
	var d=b-a
	var l=d.length()
	if l<.5:
		_oval(a,r,r,c)
		return
	var n=d.orthogonal()*(r/l)
	var left=a+n
	var right=a-n
	if absf(d.y)<.42:
		_box(roundi(minf(a.x,b.x)),roundi(a.y-r),roundi(l)+1,roundi(2.*r)+1,c)
	else:
		for y in range(roundi(minf(a.y,b.y)-r),roundi(maxf(a.y,b.y)+r)+1):
			var u=(y-left.y)/d.y
			var v=(y-right.y)/d.y
			if (u<0. and v<0.) or (u>1. and v>1.):continue
			var x1=roundi(left.x+d.x*clampf(u,0.,1.))
			var x2=roundi(right.x+d.x*clampf(v,0.,1.))
			_box(mini(x1,x2),y,absi(x2-x1)+1,1,c)
	_oval(a,r,r,c)
	_oval(b,r,r,c)

func stroke(a,b,ink,size):
	var dim=Vector2(width,height)
	var p=a*dim
	var q=b*dim
	if abs(p.x-q.x)>width*.5:p.x+=width if p.x<q.x else -width
	_line(p,q,SIZES[size]*unit,Color(INKS[ink]))
	dirty=true

func _band(v,h,c):
	_box(0,roundi(v*unit),width,maxi(1,roundi(h*unit)),Color(c))

func repaint():
	dirty=true
	var body=Color(GLAZES[data.glaze])
	var c=Color(TRIM[data.glaze])
	image.fill(body)
	_band(.034,.024,c)
	_band(.077,.007,c)
	_band(.831,.011,c)
	_band(.882,.073,c)
	_band(.863,.011,"eca746")
	if data.band!=3:
		var k=24 if data.band==0 else 18
		for i in k:
			origin=Vector2(width*(i+.5)/k,height*.122)
			scale=.563*height/384.
			match data.band:
				0:
					_d(0,0,7,7,c)
					_l(-24,0,-13,-7,3,c)
					_l(24,0,13,-7,3,c)
				1:
					_l(-56,-8,-21,11,5,c)
					_l(-21,11,0,4,5,c)
					_l(0,4,21,-11,5,c)
					_l(21,-11,57,-8,5,c)
					_d(5,11,4,4,GOLD)
				2:
					_d(0,0,10,10,c)
					_d(0,0,5,5,body)
					_l(-44,0,-28,0,3,c)
					_l(28,0,44,0,3,c)
			origin.y=.794*height
			_d(0,0,5,4,c)
			_l(-29,0,-17,-7,3,c)
			_l(17,-7,29,0,3,c)
	for m in data.marks:
		if m[2] is String:
			var pts=unpack(m[2])
			for j in pts.size():stroke(pts[maxi(0,j-1)],pts[j],m[0],m[1])
		else:
			origin=Vector2(m[1]*width/65535.,m[2]*height/255.)
			scale=height*(.00311 if m[0]==0 or m[0]>=8 else .0021 if m[0] in [1,2,3] else .00143)
			_stamp(0,m[0]-8) if m[0]>=8 else _stamp(m[0],data.guest)

func icon(id,guest):
	image=Image.create(128,128,false,Image.FORMAT_RGBA8)
	width=128
	height=128
	image.fill(Color.TRANSPARENT)
	origin=Vector2(64,64)
	scale=.635
	_stamp(id,guest)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func _d(x,y,w,h,c):_oval(origin+Vector2(x,y)*scale,w*scale,h*scale,Color(c))
func _l(x,y,x2,y2,r,c):_line(origin+Vector2(x,y)*scale,origin+Vector2(x2,y2)*scale,r*scale,Color(c))
func _rect(x,y,w,h,c):_box(roundi(origin.x+x*scale),roundi(origin.y+y*scale),roundi(w*scale),roundi(h*scale),Color(c))
func _path(points,r,c):
	for j in range(2,points.size(),2):_l(points[j-2],points[j-1],points[j],points[j+1],r,c)
func _tri(a,b,c,col):
	for i in 31:
		var p=Vector2(a[0],a[1]).lerp(Vector2(b[0],b[1]),i/30.)
		var q=Vector2(a[0],a[1]).lerp(Vector2(c[0],c[1]),i/30.)
		_l(p.x,p.y,q.x,q.y,1.61,col)

func _leaf(x,y,s):
	_l(x,y,x+s*18,y-18,7,LEAF)
	_l(x+s*3,y-8,x+s*21,y-24,4,"579641")
	_l(x+s*4,y-5,x+s*14,y-12,1.8,"b9d76f")

func _gleam(x,y):
	_l(x,y-12,x,y+12,2.8,GOLD)
	_l(x-9,y,x+9,y,2.8,GOLD)
	_d(x,y,4,4,MILK)

func _eyes(y):
	for s in [-1,1]:
		_d(s*23,y,5,7,DARK)
		_d(s*23-1.4,y-2.8,1.8,1.8,MILK)
		_d(s*34,y+11,8,4,PINK)

func _stamp(id,guest):
	if id==0:
		_d(0,0,87,87,NAVY)
		_d(0,0,84,84,GOLD)
		_d(0,0,81,81,MILK)
		for j in 36:
			var a=TAU*j/36.
			_d(75*sin(a),75*cos(a),1.9,1.9,"b7833d")
		_special(guest)
	elif id in [1,2]:
		var c="f2a548" if id==1 else MILK
		for s in [-1,1]:
			if id==1:
				_tri([s*51,-59],[s*16,-29],[s*58,-6],DARK)
				_tri([s*49,-50],[s*25,-28],[s*51,-16],PINK)
			else:
				_d(s*29,-34,17,46,DARK)
				_d(s*29,-35,14,42,c)
				_d(s*29,-38,8,31,PINK)
		_d(0,9,64,52,DARK)
		_d(0,9,60,48,c)
		if id==1:
			for x in [-15,0,15]:_l(x,-38,x,-24,4,"bd552c")
			_d(0,29,36,26,MILK)
			for s in [-1,1]:
				_l(45*s,14,71*s,8,2.4,DARK)
				_l(44*s,22,72*s,26,2.4,DARK)
		_eyes(5)
		_d(0,16,6,4,DARK)
		_path([-12,25,-6,28,0,23,6,28,12,25],2.1,DARK)
	elif id==3:
		_tri([-26,0],[-74,-36],[-74,36],NAVY)
		_tri([-25,0],[-69,-28],[-69,28],GOLD)
		_d(5,0,62,39,NAVY)
		_d(5,0,57,35,MILK)
		_d(-7,-15,17,17,RED)
		_d(16,10,15,18,RED)
		_d(-29,11,9,15,"ea922a")
		_d(42,-6,6,6,NAVY)
		_d(43,-8,2,2,MILK)
		_d(63,-42,8,8,"53bdc4")
		_d(46,-59,4,4,"53bdc4")
	elif id==4:
		for j in 8:
			_d(41*sin(j*PI/4),41*cos(j*PI/4),25,25,LEAF)
		for j in 8:_d(41*sin(j*PI/4),41*cos(j*PI/4),21,21,MILK)
		_d(0,0,25,25,"d67925")
		_d(0,0,20,20,GOLD)
	elif id==5:
		_path([-48,57,-8,-4,5,-42,7,-58],5,LEAF)
		for i in 3:
			_leaf(-35+i*19,36-i*37,-1)
			_l(-25+i*18,29-i*31,14+i*17,13-i*31,12,LEAF)
		_d(30,42,10,11,RED)
	elif id==6:
		_d(0,-3,55,48,RED)
		_tri([0,72],[-51,15],[51,15],RED)
		for j in 12:
			_d((j%4-1.5)*16,12+(j/4)*17-26,3,5,MILK)
		for x in [-1,1]:_leaf(0,-38,x)
		_d(0,-39,10,19,LEAF)
	else:
		_gleam(-46,-28)
		_gleam(51,37)
		for j in 5:
			var a=TAU*j/5.
			_tri([sin(a)*65,-cos(a)*65],[sin(a+.75)*29,-cos(a+.75)*29],[sin(a-.75)*29,-cos(a-.75)*29],GOLD)
		_d(0,0,26,26,GOLD)
		_d(-8,-8,8,8,MILK)

func _special(i):
	match i:
		0:
			_rect(-49,-24,98,63,LEAF)
			_rect(-45,-20,90,55,"ffcd81")
			_path([-44,-21,0,11,44,-21],4,LEAF)
			_d(0,11,12,12,RED)
			_d(-3,8,3,3,MILK)
			_gleam(23,-43)
		1:
			_d(0,0,51,51,"754335")
			for r in [46,32,18]:
				_d(0,0,r,r,"f5c47b")
				_d(0,0,r-5,r-6,"bd7137")
			_d(0,0,7,7,"67302c")
			_leaf(28,-24,1)
		2:
			_d(0,7,47,46,"e76320")
			_d(-2,4,43,40,"ff9721")
			_d(-16,-8,11,6,"ffd763")
			_leaf(-1,-33,1)
			_l(0,-33,-29,-51,8,LEAF)
			_gleam(48,-27)
		3:
			for s in [-1,1]:
				_l(0,47,s*21,-17,3,"a7602d")
				for j in 4:
					_l(s*(11+j*5),14-j*14,s*(26+j*5),10-j*14,6,"df9235")
					_l(s*(10+j*5),14-j*14,s*(5+j*5),1-j*14,6,GOLD)
			_l(0,-13,0,-48,7,GOLD)
			_d(0,21,11,9,RED)
		4:
			_l(0,-51,0,14,3,DARK)
			_tri([-5,-41],[-38,0],[-5,0],RED)
			_tri([6,-28],[40,0],[6,0],GOLD)
			_path([-48,12,49,12,32,27,-29,27,-48,12],5,NAVY)
			_l(-32,20,32,20,5,NAVY)
			_path([-37,42,-18,35,1,42,20,35,38,42],4,LEAF)
		5:
			_d(0,4,51,43,"ee9335")
			_d(0,2,47,40,GOLD)
			_d(0,-39,9,14,RED)
			_eyes(-5)
			_d(0,7,13,7,"dc5d2b")
			_d(0,24,21,11,MILK)
		6:
			_path([-37,-30,-13,-37,3,-24,-3,5,7,21],11,NAVY)
			_path([-37,-30,-13,-37,3,-24,-3,5,7,21],7,"c2e2e8")
			_tri([-62,-21],[-32,-36],[-30,-21],GOLD)
			_d(-22,-33,4,4,NAVY)
			_d(20,20,37,22,NAVY)
			_d(19,17,33,18,"aecbd4")
			_l(14,18,43,11,4,"63859b")
		7:
			_d(0,14,39,34,LEAF)
			_rect(-17,-36,34,41,LEAF)
			_rect(-25,-43,50,10,NAVY)
			_d(-21,12,5,14,"97dabc")
			_path([-35,19,-15,12,0,19,15,12,35,19],3,MILK)
			_gleam(40,-28)
		8:
			for j in 10:_d(37*sin(j*PI*.2),37*cos(j*PI*.2),16,16,RED)
			_d(0,0,38,38,GOLD)
			_d(0,0,34,34,RED)
			_path([-18,0,-4,16,22,-15],6,MILK)
		9:
			for s in [-1,1]:_tri([0,-56],[s*43,-17],[0,29],RED if s>0 else LEAF)
			_l(-41,-17,41,-17,3,GOLD)
			_path([0,28,11,42,26,39,31,48],3,NAVY)
			_gleam(-38,26)
		10:
			_d(0,-35,13,14,NAVY)
			_d(0,28,15,17,"bb5b29")
			_d(0,-7,34,32,GOLD)
			_rect(-34,-2,68,25,GOLD)
			_l(-41,22,41,22,6,"d88525")
			_l(-18,-10,-12,-21,5,MILK)
			_gleam(47,-22)
		_:
			_d(-4,-15,29,29,LEAF)
			_d(-4,-15,25,25,"8bdbe0")
			_d(-13,-24,9,9,MILK)
			for j in 2:_path([-46,15+j*17,-25,7+j*17,-3,15+j*17,20,6+j*17,43,14+j*17],5,NAVY)
			_gleam(38,-29)
