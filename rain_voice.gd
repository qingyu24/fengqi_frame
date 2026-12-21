extends Node3D
# Portable street instrument. Local +Z is the open side of its little stand.
const Kit=preload("res://hearth_prop.gd")
const Glaze=preload("res://rain_voice.gdshader")
const Shade=preload("res://hearth_prop_shade.gdshader")
const O=Vector3.ZERO
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const VERMILION="bc4126"
const CREAM="fff1c9"
const FIR="276750"
const WOOD="8c4c2b"
const LIGHT="dc9e5e"
const GOLD="ffb642"
const DEEP="1a4786"
const TINT=["ffe6ad","ecffbc","f7fbff"]
const WATER=["28abbc","2d9581","2f9fe2"]
var bowl=Vector3(0.,.675,.18)
var source=Vector3(0.,1.472,.18)
var raining=true:
	set(value):
		raining=value
		if _paint:_paint.set_shader_parameter("raining",value)
# Share the six immutable geometry variants between the street and the band.
# Clocks and strike envelopes live on each instance's own material.
static var _geometry={}
var _paint:ShaderMaterial
var _time=0.
var _small=false
var _kind=0
var _m
var _n=36
var _span=.51

func build(kind:int,lite:bool):
	for child in get_children():
		if child.has_meta("rain_model"):child.free()
	_kind=clampi(kind,0,2)
	_small=lite
	_n=29 if lite else 42
	_time=[.11,.718,.921][_kind]
	_span=[.524,.499,.509][_kind]
	_paint=ShaderMaterial.new()
	_paint.shader=Glaze
	_paint.set_shader_parameter("raining",raining)
	_paint.set_shader_parameter("bowl",bowl)
	_paint.set_shader_parameter("radius",_span)
	_paint.set_shader_parameter("period",[1.71,2.09,1.413][_kind])
	_paint.set_shader_parameter("water",Color(WATER[_kind]))
	_paint.set_shader_parameter("light_tint",Color(TINT[_kind]))
	var key=_kind+(3 if lite else 0)
	if _geometry.has(key):
		var cached=_geometry[key]
		source=cached[2]
		_install(cached[0],cached[1])
		return
	_m=Kit.new(_small)
	_pad()
	match _kind:
		0:_copper()
		1:_grove()
		2:_pier()
	_drops()
	_sparks()
	var obj=_m.bake(self,null)
	_m=null
	var ao=Kit.new(lite)
	ao.penumbra(Vector3(0,.006,.025),.905,.864,.59)
	ao.penumbra(Vector3(0,.008,.137),.713,.659,.57)
	ao.penumbra(Vector3(.0,.123,.112),.75,.567,.65)
	for sign_x in [-1,1]:
		ao.penumbra(Vector3(sign_x*.572,.122,-.39),.198,.221,.571)
	var mat=ShaderMaterial.new()
	mat.shader=Shade
	var shadow=ao.bake(self,mat,false)
	_geometry[key]=[obj.mesh,shadow.mesh,source]
	_setup(obj,shadow)

func _install(main_mesh,ao_mesh):
	var obj=MeshInstance3D.new()
	obj.mesh=main_mesh
	add_child(obj)
	var shadow=MeshInstance3D.new()
	shadow.mesh=ao_mesh
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	_setup(obj,shadow)

func _setup(obj,shadow):
	_paint.set_shader_parameter("source",source)
	obj.material_override=_paint
	obj.extra_cull_margin=.12
	obj.set_meta("rain_model",true)
	shadow.set_meta("rain_model",true)
	step(0.)

func step(dt:float):
	if _paint==null:return
	_time+=maxf(0.,dt)
	_paint.set_shader_parameter("elapsed",_time)

func ping(strength:float=1.):
	if _paint:
		_paint.set_shader_parameter("hit",Vector2(_time,clampf(strength,.0,1.45)))

func _mark(start,code):
	for i in range(start,_m.colors.size()):
		var c=_m.colors[i]
		c.a=1.-float(code)/12.
		_m.colors[i]=c

func _turn(rows):
	_m.wheel(Z*bowl.z,rows,_n)

func _pipe(a,b,r,c,n=8):
	_m.tube(a,b,r,c,1.,maxi(5,n-2) if _small else n)

func _bud(at,size,col,angles,n):
	if not _small or n>7:
		_m.pod(at,size,col,angles,n)
		return
	# Tiny flower petals, pebbles and studs need only one hexagonal ring.
	var c=Color(col)
	var spin=Basis.from_euler(angles)
	var base=_m.points.size()
	_m._point(at-spin.y*size.y,-spin.y,c.darkened(.12))
	_m._point(at+spin.y*size.y,spin.y,c.lightened(.06))
	for i in 6:
		var t=i*PI/3.
		var d=Vector3(sin(t),.0,cos(t))
		_m._point(at+spin*(d*size),spin*d,c)
		var p=base+2+i
		var q=base+2+(i+1)%6
		_m._tri(base+1,q,p)
		_m._tri(base,p,q)

func _pad():
	var colors=[["75371c","a55324","bc6a2d"],["635a34","948849","ae9850"],["336878","6297a1","88a8ab"]][_kind]
	for j in 5:
		var len_z=[1.02,1.37,1.442,1.37,1.13][j]
		_m.slab(Vector3((j-2)*.305,.0,.0),.301,len_z,.119,.041,colors[j%3],2)
		if not _small:
			for s in [-1,1]:
				var pin=Vector3(.305*(j-2),.118,s*(len_z*.5-.054))
				_pipe(pin,pin+Y*.009,.018,"59392c",7)
	_m.wheel(Z*bowl.z,[[.392,.118,"3a231d"],[.421,.135,WOOD],[.414,.181,LIGHT],[.328,.197,"7b4334"]],_n)
	for side in [-1,1]:
		var anchor=Vector3(side*.631,.126,.335)
		for i in (6 if _small else 9):
			var t=i*2.4
			var delta=Vector3(cos(t)*.165,.18+.145*sin(i*1.78),sin(t)*.196)
			if delta.x*side<0.:delta.x*=.49
			_m.leaf(anchor,anchor+delta,.078,[FIR,"a3c43f","609f43"][i%3])
		_flower(anchor+Y*.189+Z*.127,.139,[CREAM,"ffc544","f17837"][_kind])
		_m.crag(anchor-X*.042*side+Z*.16-Y*.037,.144,.108,.1,"6e838a",.37,5)
		if not _small:
			_flower(anchor+Y*.108+Z*.191-X*.094*side,.072,["ffb321","fff4cc","ffe5d4"][_kind])
		for i in 3:
			var p=anchor+Vector3(side*(.021+.054*i),.012,.043-.16*i)
			_bud(p,Vector3(.073,.057,.066),["80b248","bfca53","478d41"][i],O,6)
		for i in 2:
			var off=side*(.153+i*.076)
			var p=Vector3(off,.128,.606+sin(i)*.026)
			_bud(p,Vector3(.07,.037,.05),["9f9b79","b1bbac"][i],O,6)

func _flower(at,r,c):
	for j in 5:
		var ang=TAU*j/5
		var v=Vector3(sin(ang),cos(ang)*.58,cos(ang)*.814)
		_bud(at+v*r*.53,Vector3(.372,.269,.569)*r,c,Vector3(-.61,ang,0.),6)
	_bud(at+Y*.023+Z*.018,Vector3(.316,.285,.324)*r,"ef792c",O,6)

func _copper():
	for s in [-1,1]:
		var foot=Vector3(s*.58,.082,-.386)
		_m.block(foot+Y*.728,Vector3(.147,1.456,.156),WOOD)
		_m.block(foot+Y*.126,Vector3(.189,.252,.207),"56302b")
		_m.block(foot+Y*.261,Vector3(.194,.048,.214),LIGHT)
		_m.beam(foot+Y*.972,foot-X*s*.37+Y*1.38,.085,.108,LIGHT)
	_m.block(Vector3(0,1.435,-.38),Vector3(1.502,.15,.2),WOOD)
	_m.block(Vector3(0,1.48,-.233),Vector3(1.537,.07,.149),"f3b447")
	for row in 3:
		for j in 9:
			var p=Vector3(.178*(j-4),1.521+.118*row,-.068-.192*row)
			var tone=["bd341f","d54723","a52019","c93519","d34b18"][(row+j*2+posmod(row*row,5))%5]
			if not _small:_m.beam(p,p+Vector3(0,.135,-.218),.179,.083,tone)
			_pipe(p,p+Vector3(0,.135,-.218),.086,tone,7)
			if row==0:
				_pipe(p,p-Y*.018+Z*.028,.07,"76211e",8)
				_pipe(p+Z*.022-Y*.012,p-Y*.018+Z*.031,.035,"e9712c",7)
	if _small:
		_m.block(Vector3(0,1.65,-.395),Vector3(1.601,.096,.785),"ad3524",Basis(X,.553))
	_m.block(Vector3(0,1.808,-.671),Vector3(1.655,.115,.134),VERMILION)
	# Bind the bakery sign to the lintel with tabs and a rope.
	for side in [-1,1]:
		_m.block(Vector3(side*.41,1.359,-.216),Vector3(.352,.182,.079),"9e4521")
		_m.block(Vector3(side*.414,1.338,-.156),Vector3(.288,.065,.054),"d89654")
		for j in 2:
			var point=Vector3(side*(.282+.262*j),1.384,-.178)
			_pipe(point,point+Z*.033,.024,"ffc141",7)
		var tip=Vector3(side*.607,1.18,-.215)
		_pipe(tip,tip+Y*.232,.011,"612723",5)
		_bud(tip,Vector3(.065,.044,.065),GOLD,O,6)
		_pipe(tip-Y*.14,tip-Y*.018,.055,VERMILION,6)
		_pipe(tip-Y*.106,tip-Y*.072,.058,"ffa52f",6)
		var strap=Vector3(side*.596,.787,-.402)
		_m.block(strap,Vector3(.173,.073,.181),"e09e4e")
		_m.block(strap-Y*.056,Vector3(.166,.043,.178),"723322")
		_pipe(strap,strap+Z*.097,.024,"563224",6)
	_bread_sign()
	source=Vector3(0,1.413,.182)
	_pipe(Vector3(0,1.524,-.21),source+Y*.073,.087,"9d4d2c")
	_pipe(source+Y*.046,source+Y*.117,.096,GOLD,12)
	_pipe(source,source+Y*.07,.063,"914527")
	var first=_m.points.size()
	_turn([[.18,.185,"752619"],[.346,.2,"9c2f18"],[.46,.25,"c34224"],
		[.526,.344,"f07731"],[.553,.442,"da4a1a"],[.55,.535,"d64c17"],[.52,.647,"f79b2c"],
		[.581,.683,"ffb54c"],[.61,.713,"c04716"],[.615,.742,"ee7925"],[.594,.769,"ffe591"],
		[.549,.767,"ffba45"],[.524,.746,"9f3219"],[.52,.659,"8b2715"]])
	_turn([[.543,.464,"8a2e19"],[.563,.47,"bc5626"],[.564,.509,"e78628"],[.543,.518,"fff397"]])
	for s in [-1,1]:
		var root=Vector3(s*.51,.43,bowl.z)
		_bud(root,Vector3(.118,.124,.13),"824123",O,8)
		var prev=root+Y*.06-Z*.133
		for j in 1+6:
			var a=j*PI/6.
			var pt=root+Vector3(s*(.055+.175*sin(a)),.065+.044*sin(a),-.166*cos(a))
			_pipe(prev,pt,.034,"ffc740",6)
			prev=pt
	for j in (14 if _small else 22):
		var a=j*TAU/(14. if _small else 22.)
		_bud(bowl+Vector3(.555*sin(a),-.185,.555*cos(a)),Vector3(.025,.029,.025),"ffdc73",O,6)
	_mark(first,1)
	# Stamped copper crests around the belly of the pot.
	for j in [-1,0,1]:
		var angle=.615*j
		var v=Vector3(sin(angle),0,cos(angle))
		var ctr=bowl+v*.541-Y*.302
		var side=Y.cross(v)
		for k in [-1,1]:
			_bud(ctr+side*k*.043,Vector3(.031,.053,.021),"ffcd61",Vector3(0,angle,-.68*k),6)
		_bud(ctr+Y*.026,Vector3(.023,.056,.016),"ffe59a",Vector3(0,angle,0),6)

func _bread_sign():
	var base=Vector3(.0,1.709,-.135)
	_bud(base,Vector3(.386,.188,.136),"7c2d13",O,10)
	_bud(base+Z*.061,Vector3(.356,.163,.117),"f7c16b",O,11)
	_bud(base+Z*.078+Y*.007,Vector3(.345,.157,.117),"d5671c",O,11)
	for j in [-1,0,1]:
		var p=base+Z*(.188-.014*absf(j))+X*(j*.132)+Y*.057
		_bud(p,Vector3(.029,.097,.014),"ffe292",Vector3(-.211,.23*j,-.48),6)
	for side in [-1,1]:
		var origin=base+.39*X*side
		_m.leaf(origin,origin+X*side*.266+Y*.117,.078,"95be4a")
		_m.leaf(origin,origin+X*side*.239-Y*.023+Z*.11,.086,"4b8b36")
		_bud(origin,Vector3(.071,.082,.078),"ffc037",O,7)

func _stalk(start,end,r):
	_pipe(start,end,r,"6b9c3e",10)
	for j in 4:
		var p=start.lerp(end,.13+.244*j)
		var d=(end-start).normalized()*.017
		_pipe(p-d,p+d,r*1.103,"a9ba50",9)

func _grove():
	for side in [-1,1]:
		var p=Vector3(side*.556,.095,-.451)
		_stalk(p,p+Y*(1.685 if side==1 else 1.494),.096)
		_stalk(p+X*side*.137,p+Vector3(.132*side,1.06,-.18),.066)
		for j in 3:
			var q=p+Y*(1.19+j*.035)
			_pipe(q,q+Y*.038,.114,"f2cc80",9)
		for j in 8:
			var t=j*2.04+side
			var y=1.463+.133*sin(j*1.26)
			var v=p+Y*y
			var d=Vector3(cos(t)*.265,.102+.172*cos(3.8*j),sin(t)*.268)
			_m.leaf(v,v+d,.075+.023*sin(t),["8daf2a","87be43","438642"][j%3])
	_stalk(Vector3(-.765,1.326,-.364),Vector3(.751,1.326,-.364),.071)
	# A red dragonfly above the pale blossoms.
	var twig=Vector3(-.56,1.561,-.448)
	_pipe(twig,twig+Vector3(.286,.164,-.12),.019,"625521",6)
	for j in 7:
		var a=j*2.012
		var v=twig+Vector3(.173,.07,.0)
		var d=Vector3(.311*cos(a),.198*sin(a)+.093,sin(a)*.228)
		_m.leaf(v,v+d,.079,["88ac24","93c838","539f35","378a48"][j%4])
	_flower(twig+Vector3(.018,.026,.141),.132,"f8fbf5")
	var fly=Vector3(-.326,1.787,-.41)
	_pipe(fly-X*.03,fly+X*.233-Y*.02,.022,"e64c1d",6)
	_bud(fly,Vector3(.068,.046,.051),"cc3319",O,7)
	for side in [-1,1]:
		_bud(fly-X*.03+Y*.027+Z*side*.028,Vector3(.023,.023,.021),"532c17",O,6)
		for j in [-1,1]:
			var start=_m.points.size()
			var point=fly+Vector3(.062,.017,.0)
			var tip=point+Vector3(.135*j,.075+.027*j,.241*side)
			_m.leaf(point,tip,.067,CREAM)
			_bud(tip.lerp(point,.23),Vector3(.021,.012,.029),"ec6c22",O,6)
			_mark(start,9)
	for j in [0,1]:
		var point=Vector3(-.34+j*.137,1.305,-.379)
		_pipe(point-Y*.126,point,.009,"4e4a24",5)
		_pipe(point-Y*(.39-.08*j),point-Y*.104,.043,["d99642","a8be35"][j],8)
		_pipe(point-Y*(.337-.08*j),point-Y*(.310-.08*j),.05,"fdd665",8)
	var base=Vector3(.642,1.695,-.505)
	var end=Vector3(-.048,1.444,.195)
	var axis=(end-base).normalized()
	_pipe(base,end,.136,"839f2c",12)
	for i in [0.,.462,.886]:
		var p=base.lerp(end,i)
		_pipe(p-axis*.022,p+axis*.022,.151,"ccbf59",12)
	_pipe(end,end+axis*.018,.139,"ffde87",13)
	_pipe(end+axis*.018,end+axis*.021,.093,"4d4a1c",13)
	source=end+axis*.022-Y*.07
	var first=_m.points.size()
	_turn([[.417,.157,"3d5b30"],[.523,.196,"609325"],[.561,.289,"7ea33d"],[.573,.382,"8fc62f"],
		[.557,.485,"94c947"],[.578,.702,"569929"],[.573,.756,"a9d445"],[.557,.77,"fce99a"],
		[.507,.77,"ffdf79"],[.491,.75,"d7c35f"],[.491,.601,"7e8d2b"]])
	_turn([[.556,.30,"41641c"],[.599,.31,"556c21"],[.61,.34,"a5b537"],[.573,.356,"e3d366"]])
	for j in 2:_m.bead(Z*bowl.z,.573,.539+j*.049,.026,"ffd675",_n)
	_mark(first,2)
	var knot=bowl+Vector3(-.214,-.11,.533)
	for s in [-1,1]:
		_bud(knot+X*s*.081,Vector3(.091,.044,.048),GOLD,Vector3(0,-.43,s*.31),7)
		_pipe(knot,knot+Y*(-.08-.031*s)+X*s*.081+Z*.01,.022,"ea8727",6)
	_bud(knot+Z*.024,Vector3(.062,.069,.05),"de7624",O,7)

func _gull(p):
	_bud(p,Vector3(.207,.129,.129),"fff9ea",O,10)
	for s in [-1,1]:
		var q=p-X*.051+Z*s*.093
		_bud(q,Vector3(.151,.082,.061),"91bed3",Vector3(0.,0.,-.195),9)
	_bud(p-X*.17+Y*.026,Vector3(.159,.052,.093),"486990",Vector3(0.,0.,-.307),7)
	var neck=_m.points.size()
	var head=p+Vector3(.152,.083,.009)
	_bud(head,Vector3(.111,.114,.113),"fff7e8",O,10)
	_bud(head+Vector3(.104,-.012,.043),Vector3(.089,.032,.049),"f99a1e",O,8)
	for s in [-1,1]:
		var eye=head+Vector3(.046,.024,.098*s)
		_bud(eye,Vector3.ONE*.022,"172233",O,6)
		_bud(eye+Vector3(.006,.008,s*.014),Vector3.ONE*.008,"ffffff",O,6)
	_mark(neck,10)
	for side in [-1,1]:
		_bud(p+X*.039+Z*.043*side-Y*.124,Vector3(.049,.041,.027),"f48d17",O,6)

func _life_buoy(p):
	var prev=p+Y*.151
	var n=16 if _small else 24
	for j in range(1,n+1):
		var a=TAU*j/n
		var v=p+Y*.151*cos(a)+X*.151*sin(a)
		_pipe(prev,v,.042,CREAM if (j-1)%(n/4)<n/8 else "ec4c22",6)
		prev=v

func _pier():
	for s in [-1,1]:
		var p=Vector3(s*.567,.088,-.413)
		_pipe(p,p+Y*1.422,.087,"4889a3",10)
		for i in 3:_pipe(p+Y*(.26+i*.243),p+Y*(.385+i*.243),.089,"fff3cc",10)
		_pipe(p+Y*1.385,p+Y*1.487,.113,GOLD,10)
	_m.block(Vector3(0,1.443,-.412),Vector3(1.538,.168,.183),"255999")
	_m.block(Vector3(0,1.515,-.412),Vector3(1.597,.037,.208),"edf4f0")
	for s in [-1,1]:
		var end=Vector3(.568*s,1.401,-.299)
		var prev=end
		for j in range(1,9):
			var p=end-X*s*(j*.071)-Y*(.238*sin(j*.267))+Z*.081
			_pipe(prev,p,.014,"c6803c",6)
			if j in [1,3,5,7] and (s<0 or j>3):
				var shade=Color(["e0371e","ffbd28","3978a3","fff4db"][j/2])
				var q=prev
				var tip=(q+p)*.5-Y*.124+Z*.024
				var n=_m.points.size()
				for v in [q,p,tip]:_m._point(v,Z,shade)
				_m._tri(n,n+1,n+2)
				_m._tri(n,n+2,n+1)
			prev=p
	_gull(Vector3(-.413,1.687,-.429))
	_life_buoy(Vector3(.598,1.265,-.207))
	source=Vector3(0,1.339,.18)
	_pipe(Vector3(.0,1.49,-.486),source+Y*.093,.078,"3287a8")
	_pipe(source,source+Y*.145,.086,"2c6092")
	_pipe(source,source+Y*.035,.092,"f1b243",10)
	var first=_m.points.size()
	_turn([[.191,.188,DEEP],[.272,.195,"244f83"],[.281,.246,CREAM],[.274,.281,"eff8ef"],
		[.412,.322,"67c2cd"],[.493,.402,"2770b7"],[.542,.507,DEEP],[.561,.579,"2e74b5"],
		[.571,.631,"7ac9da"],[.596,.661,"e5f9f4"],[.609,.713,"fff5dd"],[.612,.75,"2563a2"],
		[.581,.763,"509cd8"],[.539,.747,"fffbe7"],[.472,.641,"a7deda"]])
	_mark(first,3)

func _drops():
	var start=_m.points.size()
	_turn([[_span,bowl.y,"ffffff"],[.0,bowl.y,"ffffff"]])
	_mark(start,4)
	start=_m.points.size()
	_m.wheel(source,[[.0,-.12,"b2edff"],[.049,-.097,"58ccff"],[.062,-.06,"239eda"],[.052,-.018,"3fbbf0"],[.016,.024,"e3fcff"],[.0,.05,"f6fffb"]],14)
	_mark(start,5)
	start=_m.points.size()
	_bud(source+Vector3(-.027,-.027,.044),Vector3(.017,.024,.013),"f4ffff",O,6)
	_mark(start,6)
	start=_m.points.size()
	for i in (6 if _small else 9):
		var t=i*2.63
		var r=.157+.083*sin(i*1.815)
		_bud(bowl+Vector3(sin(t)*r,cos(4.21*i)*.074,cos(t)*r),Vector3(.023,.035,.023),("7cccef" if i%2 else "d0ffff"),O,6)
	_mark(start,7)

func _sparks():
	var first=_m.points.size()
	for j in 4:
		var p=bowl+Vector3([-.28,.228,.395,-.33][j],[.177,.36,.142,.417][j],[-.01,.03,.032,-.082][j])
		var s=[.097,.078,.053,.037][j]
		for a in 8:
			var v=a*PI*.25
			var norm=(Y*.42+Z).normalized()
			var u=Y*.943-Z*.31
			var b=p+(X*sin(v)*.81+u*cos(v))*s*(.338 if a%2 else 1.)
			var c=p+(X*sin(v+PI*.25)*.81+u*cos(v+PI*.25))*s*(1. if a%2 else .338)
			var i=_m.points.size()
			for pt in [p,b,c]:_m._point(pt,norm,Color("fff39f"))
			_m._tri(i,i+1,i+2)
	_mark(first,8)
