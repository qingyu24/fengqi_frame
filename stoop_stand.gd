extends Node3D
# The street stand and its close-up share one immutable mesh per detail level.
# Only the three groceries change geometry when the owner restocks the shelves.
const Kit=preload("res://hearth_prop.gd")
const Cloth=preload("res://stoop_stand.gdshader")
const Shadow=preload("res://hearth_prop_shade.gdshader")
const Food=preload("res://stoop_food.gd")
const SLOT_X=.661
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const CREAM="ffedc4"
const FIR="27795d"
const GOLD="ffbc44"
const BRASS="bb6619"
const WOOD="95502b"
const HONEY="da8e4e"
const LIGHT="f0ba73"
const BARK="66311d"
const STYLES=["d9553a","337da7","87a835"]
const SHADE=["a53929","245676","3f762d"]
static var _cache={}
var _lite=false
var _paint:ShaderMaterial
var _m
var _ids=["","",""]
var _food=[null,null,null]
var _style=-1
var _open=false
var _cash=false
var _time=.0
var _age=9.

func crate(i:int)->Vector3:
	return Vector3(SLOT_X*(i-1),1.012,.214)

func build(lite:bool):
	_lite=lite
	for child in get_children():
		if child.has_meta("grocer"):child.free()
	_food=[null,null,null]
	_paint=ShaderMaterial.new()
	_paint.shader=Cloth
	if not _cache.has(lite):
		_m=Kit.new(lite)
		_frame()
		_roof()
		_garland()
		_bell()
		_badge()
		_till()
		for i in 3:_basket(i)
		_sparks()
		var obj=_m.bake(self,null)
		_m=null
		var ao=Kit.new(lite)
		ao.penumbra(Vector3(0,.008,.005),1.364,.721,.61)
		for s in [-1,1]:
			for t in [-1,1]:
				ao.penumbra(Vector3(s*.923,.011,t*.362),.202,.181,.68)
		for i in 3:
			var base=crate(i)-Y*.29
			ao.penumbra(base,.347,.327,.54)
			ao.penumbra(base+Y*.067,.28,.26,.71)
		var soft=ShaderMaterial.new()
		soft.shader=Shadow
		var shade=ao.bake(self,soft,false)
		_cache[lite]=[obj.mesh,shade.mesh]
	else:
		for mesh in _cache[lite]:
			var obj=MeshInstance3D.new()
			obj.mesh=mesh
			add_child(obj)
	for j in 2:
		var obj=get_child(get_child_count()-2+j)
		obj.set_meta("grocer",true)
		if j==0:
			obj.material_override=_paint
			obj.extra_cull_margin=.14
		else:obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var prev=_ids.duplicate()
	_ids=["","",""]
	var style=maxi(_style,0)
	_style=-1
	_age=9.
	show_stock(prev,style,_open,_cash)
	step(0.)

func show_stock(ids:Array,style:int,open:bool,cash:bool):
	if not _paint:return
	style=clampi(style,0,2)
	var initial=_style<0
	if style!=_style:
		_style=style
		_paint.set_shader_parameter("cloth",Color(STYLES[style]))
		_paint.set_shader_parameter("thread",Color(SHADE[style]))
	if initial or _open!=open or _cash!=cash:
		_open=open
		_cash=cash
		_paint.set_shader_parameter("trading",_open)
		_paint.set_shader_parameter("cash",_cash)
	for i in 3:
		var key=str(ids[i]) if i<ids.size() else ""
		if key==_ids[i]:continue
		if is_instance_valid(_food[i]):
			_food[i].free()
			_food[i]=null
		_ids[i]=key
		if key.is_empty():continue
		var item=Food.new()
		add_child(item)
		item.position=crate(i)-Y*.225
		item.set_meta("grocer",true)
		item.build(key,_lite)
		_food[i]=item

func step(dt:float):
	if not _paint:return
	_time+=maxf(.0,dt)
	_age=minf(9.,_age+maxf(.0,dt))
	_paint.set_shader_parameter("clock",Vector2(_time,_age))

func sell(slot:int):
	if slot<0 or slot>2 or not _paint:return
	_age=.0
	_paint.set_shader_parameter("sold_at",crate(slot).x)
	step(.0)

# Alpha carries an integer part label through the single opaque draw call.
func _tag(first,kind):
	for i in range(first,_m.colors.size()):
		var c=_m.colors[i]
		c.a=1.-kind/16.
		_m.colors[i]=c

func _stick(a,b,r,c,n=8):
	_m.tube(a,b,r,c,1.,maxi(5,n-2) if _lite else n)

func _nail(p,r=.017):
	_stick(p,p+Z*.009,r,BRASS,8)

func _frame():
	for s in [-1,1]:
		for t in [-1,1]:
			var p=Vector3(s*.923,0,t*.362)
			_m.block(p+Y*.321,Vector3(.135,.642,.132),WOOD)
			_m.slab(p,.173,.16,.092,.02,BARK,1)
			_m.block(p+Y*.104,Vector3(.146,.024,.144),HONEY)
		var pole=Vector3(s*.962,0,-.334)
		_m.slab(pole+Y*.712,.105,.113,1.245,.024,"a8592f",1)
		_m.block(pole+Y*1.855,Vector3(.132,.134,.124),BARK)
		_m.block(pole+Y*1.813,Vector3(.139,.031,.138),GOLD)
		_m.beam(pole+Y*1.561,pole+Vector3(0,.0,.576)+Y*1.846,.066,.066,WOOD)
		_m.beam(pole+Y*1.531,pole-X*s*.347+Y*1.893,.058,.058,HONEY)
		for j in 2:
			var z=pole+Y*(.933+.047*j)
			_stick(z,z+Y*.037,.085,LIGHT,10)
		_m.beam(Vector3(.971*s,.19,-.369),Vector3(.971*s,.57,.361),.061,.061,HONEY)
		_m.beam(Vector3(.954*s,.57,-.369),Vector3(.954*s,.19,.361),.061,.061,WOOD)
	_m.block(Vector3(0,.54,0),Vector3(1.887,.183,.781),BARK)
	for j in 3:
		_m.block(Vector3(0,.231+j*.142,.36),Vector3(1.858,.135,.127),["aa632f","b96738","a95730"][j])
		_m.block(Vector3(0,.231+j*.142,-.36),Vector3(1.858,.135,.124),WOOD)
	for j in 2:
		_m.block(Vector3(0,.201+j*.129,0),Vector3(1.95,.10,.689),WOOD)
	for s in [-1,1]:
		_m.block(Vector3(s*.859,.377,.443),Vector3(.078,.428,.059),BARK)
		for j in 2:_nail(Vector3(s*.859,.231+j*.286,.477))
	_m.slab(Vector3(0,.596,0),2.081,.873,.075,.055,BARK,2)
	_m.slab(Vector3(0,.625,.033),2.157,1.029,.049,.059,HONEY,2)
	_m.slab(Vector3(0,.667,.033),2.176,1.047,.051,.066,"e99d5e",2)
	_m.slab(Vector3(0,.718,.044),2.089,.92,.005,.047,"b56b3a",2)
	for s in [-1,1]:
		_stick(Vector3(s*1.017,1.863,-.456),Vector3(s*1.017,1.863,.323),.041,BARK)
	_m.block(Vector3(0,1.831,-.334),Vector3(2.108,.079,.069),WOOD)
	# Small pennants on a sagging cord under the eave.
	for j in 7:
		var x=.224*(j-3)
		var center=Vector3(x,1.554+.255*x*x,-.312)
		var slope=Vector3(.112,x*.056,0.)
		_stick(center-slope,center+slope,.009,"84512d",6)
		var a=center-slope*.745
		var b=center+slope*.745
		var tip=center+Vector3(.015,-.183,.037)
		var col=Color([GOLD,CREAM,"cf6546",FIR][j%4])
		var first=_m.points.size()
		_m._point(a,Z,col.darkened(.16))
		_m._point(b,Z,col.darkened(.16))
		_m._point(tip,Z,col)
		_m._tri(first,first+1,first+2)
		_m._tri(first,first+2,first+1)
		_tag(first,8)

func _roof_pt(x,t):
	var spin=lerpf(-.12,1.23,t)
	return Vector3(x,1.756+.356*cos(spin)+x*x*.039,-.495+.857*t)

func _roof():
	var n=6 if _lite else 10
	for j in 11:
		var x=(j-5)*.211
		var lo=x-.1055
		var hi=x+.1055
		var shade="ffffff" if j%2==0 else CREAM
		var start=_m.points.size()
		for k in n:
			var a=float(k)/n
			var b=float(k+1)/n
			var c=Color(shade).darkened(.09*a)
			_m.plane(_roof_pt(lo,a),_roof_pt(hi,a),_roof_pt(hi,b),_roof_pt(lo,b),c)
			_m.plane(_roof_pt(lo,b),_roof_pt(hi,b),_roof_pt(hi,a),_roof_pt(lo,a),c.darkened(.38))
		_tag(start,1 if j%2==0 else 2)
		start=_m.points.size()
		var m=6 if _lite else 10
		for k in m:
			var u=float(k)/m
			var v=float(k+1)/m
			var p=_roof_pt(lerpf(lo,hi,u),1.)
			var q=_roof_pt(lerpf(lo,hi,v),1.)
			var a=p+Vector3(0,-.091-.089*sqrt(maxf(0.,1.-pow(2.*u-1.,2.))),.022*sin(u*PI))
			var b=q+Vector3(0,-.091-.089*sqrt(maxf(0.,1.-pow(2.*v-1.,2.))),.022*sin(v*PI))
			var c=Color(shade)
			_m.plane(a,p,q,b,c)
			_m.plane(a,b,q,p,c.darkened(.26))
			_m.plane(a-Y*.009,a,b,b-Y*.009,c.darkened(.23))
		_tag(start,3 if j%2==0 else 4)
	_stick(Vector3(-1.153,1.897,-.42),Vector3(1.153,1.897,-.42),.041,HONEY,9)
	for s in [-1,1]:
		for j in n:
			_stick(_roof_pt(s*1.155,float(j)/n),_roof_pt(s*1.155,float(j+1)/n),.016,LIGHT,6)
		_stick(Vector3(s*1.122,1.821,.291),Vector3(s*1.122,1.905,.291),.044,BRASS)

func _garland():
	var first=_m.points.size()
	var at=Vector3(-1.007,1.898,.345)
	for i in 9:
		var p=at-Y*.061*i+X*sin(i*2.2)*.054
		var a=(1 if i%2 else -1)*.13
		_m.leaf(p,p+Vector3(a,-.15,.074),.069,[FIR,"8dbd40","509953"][i%3])
		if i>0:_stick(p,at-Y*.061*(i-1)+X*sin((i-1)*2.2)*.054,.013,FIR,5)
	for j in 2:
		var u=at+Vector3(.041*j,-.214-j*.214,.11)
		for i in 6:
			var d=i*PI/3.
			var q=Vector3(sin(d),cos(d),.01)
			_m.pod(u+q*.078,Vector3(.041,.065,.029),CREAM,Z*(-d),6)
		_stick(u,u+Z*.048,.056,GOLD)
	_tag(first,7)

func _bell():
	var first=_m.points.size()
	var at=Vector3(.993,1.872,.396)
	_stick(at-Y*.312,at,.013,WOOD,6)
	_m.wheel(at,[[.113,-.352,BRASS],[.131,-.336,GOLD],[.132,-.322,LIGHT],[.091,-.274,GOLD],[.079,-.193,BRASS],[.059,-.159,GOLD],[.018,-.143,LIGHT]],16)
	_m.pod(at-Y*.369,Vector3(.041,.047,.041),BRASS,O,7)
	for s in [-1,1]:
		_m.pod(at+Vector3(s*.065,-.128,0),Vector3(.065,.03,.029),"c92e27",Z*.43*s,7)
	_m.pod(at+Vector3(0,-.13,.025),Vector3(.044,.032,.028),"ed5243",O,7)
	_tag(first,6)

func _badge():
	var p=Vector3(0.,1.897,.426)
	_stick(p,p+Z*.024,.215,BARK,22)
	_stick(p+Z*.024,p+Z*.047,.197,LIGHT,22)
	_stick(p+Z*.047,p+Z*.055,.173,FIR,22)
	for s in [-1,1]:
		_m.pod(p+Vector3(s*.067,.009,.06),Vector3(.043,.093,.024),"f7eeb5",Z*(-s*.73),9)
	_stick(p+Vector3(0,-.107,.071),p+Vector3(0,-.024,.071),.016,GOLD,7)
	_m.pod(p+Vector3(0,.101,.062),Vector3(.029,.029,.012),GOLD,O,7)
	for s in [-1,1]:
		for i in 3:
			var a=p+Vector3(s*(.269+.082*i),.007+.029*i,-.016)
			_m.pod(a,Vector3(.039,.07,.017),GOLD,Z*(-s*.43),6)

func _till():
	var p=Vector3(.064,.389,.455)
	_m.block(p,Vector3(.561,.336,.2),BARK)
	_m.block(p+Z*.061,Vector3(.538,.304,.121),"286d63")
	for s in [-1,1]:
		_m.block(p+Vector3(.224*s,0.,.114),Vector3(.04,.312,.037),GOLD)
		for t in [-1,1]:_nail(p+Vector3(.224*s,.116*t,.133),.012)
	_m.block(p+Vector3(0.,.094,.123),Vector3(.343,.047,.018),BRASS)
	_m.block(p+Vector3(0.,.094,.137),Vector3(.31,.027,.009),"47241b")
	_stick(p-Y*.043+Z*.129,p-Y*.043+Z*.143,.073,BRASS,12)
	_stick(p-Y*.043+Z*.143,p-Y*.043+Z*.153,.056,GOLD,12)
	_m.block(p-Y*.043+Z*.158,Vector3(.038,.038,.009),BARK,Basis(Z,.785))
	# A flip sign stays readable when the sound is off.
	var sign=Vector3(-.571,.395,.445)
	_m.block(sign,Vector3(.409,.292,.055),LIGHT,Basis(Z,-.085))
	var first=_m.points.size()
	_m.block(sign+Z*.029,Vector3(.37,.254,.011),FIR,Basis(Z,-.085))
	_stick(sign+Z*.037,sign+Z*.049,.064,GOLD,12)
	for i in 8:
		var a=i*PI*.25
		_m.block(sign+Vector3(sin(a)*.097,cos(a)*.097,.043),Vector3(.019,.035,.011),CREAM,Basis(Z,-a))
	_tag(first,9)
	first=_m.points.size()
	_m.block(sign+Z*.029,Vector3(.37,.254,.011),"354579",Basis(Z,-.085))
	# A cut crescent, with no dark occluding disk to cast a second shadow.
	var moon=sign+Z*.041
	var rot=Basis(Z,.581)
	for j in 12:
		var a=lerpf(1.03,TAU-1.03,j/12.)
		var b=lerpf(1.03,TAU-1.03,(j+1)/12.)
		var inner_a=lerpf(1.69,TAU-1.69,j/12.)
		var inner_b=lerpf(1.69,TAU-1.69,(j+1)/12.)
		var u=moon+rot*Vector3(cos(a),sin(a),0)*.094
		var v=moon+rot*Vector3(cos(b),sin(b),0)*.094
		var q=moon+rot*Vector3(.058+cos(inner_a)*.081,sin(inner_a)*.081,0)
		var r=moon+rot*Vector3(.058+cos(inner_b)*.081,sin(inner_b)*.081,0)
		_m.plane(q,r,v,u,Color(CREAM))
	_m.block(moon+Vector3(.086,.023,0),Vector3(.04,.04,.008),GOLD,Basis(Z,.785))
	_tag(first,10)
	first=_m.points.size()
	for j in 3:
		var a=Vector3(.518+j*.088,.303+j*.044,.461+j*.016)
		_stick(a,a+Z*.025,.099,BRASS,15)
		_stick(a+Z*.025,a+Z*.036,.083,GOLD,15)
		_m.block(a+Z*.042,Vector3(.065,.065,.009),"fff49c",Basis(Z,.785))
	_tag(first,11)

func _basket(i):
	var p=crate(i)-Y*.29
	var first=_m.points.size()
	_m.wheel(p,[[.233,.0,WOOD],[.262,.017,HONEY],[.291,.078,LIGHT],[.296,.087,WOOD],[.312,.097,HONEY],[.314,.118,LIGHT],[.302,.13,LIGHT],[.286,.118,HONEY],[.262,.065,WOOD],[0.,.065,HONEY]],23)
	for j in (8 if _lite else 12):
		var a=TAU*j/(8 if _lite else 12)
		var d=Vector3(sin(a),0,cos(a))
		_m.block(p+d*.281+Y*.052,Vector3(.022,.075,.014),LIGHT,Basis(Y,a)*Basis(X,.433))
	_tag(first,5)

func _sparks():
	var first=_m.points.size()
	for j in 5:
		var p=Vector3([-.277,.15,.278,-.067,.004][j],[1.135,1.28,1.143,1.357,1.016][j],.36)
		for i in 8:
			var a=i*PI*.25
			var v=p+Vector3(.84*sin(a),cos(a),0)*(.079 if i%2==0 else .028)
			var u=p+Vector3(.84*sin(a+PI*.25),cos(a+PI*.25),0)*(.079 if i%2==1 else .028)
			var base=_m.points.size()
			for pt in [p,v,u]:_m._point(pt,Z,Color("ffec88"))
			_m._tri(base,base+1,base+2)
	_tag(first,12)
	first=_m.points.size()
	_stick(O,Z*.023,.102,BRASS,16)
	_stick(Z*.023,Z*.037,.082,GOLD,16)
	_m.block(Z*.038,Vector3(.061,.061,.009),"fff59e",Basis(Z,.785))
	_tag(first,13)
