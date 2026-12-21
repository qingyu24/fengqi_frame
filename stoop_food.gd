extends Node3D

# Each product, including leaves, labels and trims, uses one opaque draw.
# The same mesh can sit on a tray or in a customer's hands.
const Shape=preload("res://hearth_prop.gd")
const O=Vector3.ZERO
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const IVORY="fff4cc"
const LIME="8ecd3f"
const MINT="419842"
const HONEY="ffc340"
const GOLD="dc8320"
const ROPE="f2c968"

static var _stock={}
static var _clay:StandardMaterial3D
var _model:MeshInstance3D
var g

func build(id:String,lite:bool):
	var key=id+("-low" if lite else "-high")
	if not _stock.has(key):
		g=Shape.new(lite)
		match id:
			"carrot":_carrots()
			"tomato":_tomato()
			"berry":_berry()
			"pumpkin":_pumpkin()
			"orange":_orange()
			"bread":_bread()
			"herb":_herb()
			"fish":_fish()
			"jam":_jam()
			"soup":_soup()
			"purse":_purse()
			_:
				if is_instance_valid(_model):_model.hide()
				g=null
				return
		_fit()
		if not _clay:
			_clay=StandardMaterial3D.new()
			_clay.vertex_color_use_as_albedo=true
			_clay.vertex_color_is_srgb=true
			_clay.roughness=.71
			_clay.metallic_specular=.17
		var pack=g.bake(self,_clay)
		_stock[key]=pack.mesh
		if not is_instance_valid(_model):_model=pack
		else:pack.free()
		g=null
	if not is_instance_valid(_model):
		_model=MeshInstance3D.new()
		add_child(_model)
	_model.mesh=_stock[key]
	_model.show()

func _fit():
	var bounds=AABB(g.points[0],O)
	for v in g.points:bounds=bounds.expand(v)
	var center=bounds.get_center()
	center.y=bounds.position.y
	var ratio=minf(.515/maxf(bounds.size.x,bounds.size.z),.479/bounds.size.y)
	for j in g.points.size():g.points[j]=(g.points[j]-center)*ratio

func _warp(start:int,basis:Basis,origin:Vector3):
	var inv=basis.inverse().transposed()
	for i in range(start,g.points.size()):
		g.points[i]=origin+basis*g.points[i]
		g.normals[i]=(inv*g.normals[i]).normalized()

func _dir(a:float)->Vector3:
	return X*sin(a)+Z*cos(a)

# Revolved skin with optional longitudinal grooves and creases.
# The profile follows the outside from bottom to top, then the inside.
func _skin(rows:Array,count=0,amount=0.,resolution=22):
	var steps=resolution if not g.lite else maxi(8,int(.67*resolution))
	if count:steps=count*(4 if g.lite else 6)
	var base=g.points.size()
	for j in rows.size():
		var low=rows[maxi(j-1,0)]
		var hi=rows[mini(j+1,rows.size()-1)]
		var c=Color(rows[j][2])
		var r=rows[j][0]
		var h=rows[j][1]
		for i in steps:
			var angle=i*TAU/steps
			var v=_dir(angle)
			var wave=cos(count*angle)
			var amp=amount*(rows[j][3] if rows[j].size()>3 else 1.)
			var radius=1.+amp*wave
			var n=v+_dir(angle+PI*.5)*(amp*count*sin(count*angle)/radius)
			var normal=n*(hi[1]-low[1])-Y*((hi[0]-low[0])*radius)
			g._point(v*r*radius+Y*h,normal.normalized(),c.darkened((1.-wave)*amp*.86))
			if j:
				var a=base+(j-1)*steps+i
				var b=base+(j-1)*steps+(i+1)%steps
				if low[0]>0.:g._tri(a,a+steps,b)
				if r>0.:g._tri(b,a+steps,b+steps)

func _thread(path:Array,r,c,n=5):
	for j in path.size()-1:g.tube(path[j],path[j+1],r,c,1.,n)

func _shine(at:Vector3,rad:float,basis:Basis):
	# Reflect the warm sky in two small glints.
	var start=g.points.size()
	g.pod(O,Vector3(.106,.169,.024)*rad,"fff4bc",Vector3(0,0,-.51),9)
	g.pod(Vector3(.188,.05,-.02)*rad,Vector3(.057,.058,.017)*rad,"fffada",O,7)
	_warp(start,basis,at)

func _bow(at:Vector3,s,c):
	var start=g.points.size()
	for side in [-1.,1.]:
		var p=Vector3(side*.17,.12,0)
		_thread([O,p,Vector3(.28*side,.11,0),Vector3(.32*side,.01,.04),Vector3(.22*side,-.06,.051),Z*.023],.029,c)
		g.beam(O,Vector3(.162*side,-.23,.054),.072,.03,c)
	g.pod(Z*.052,Vector3(.074,.064,.056),c,O,8)
	_warp(start,Basis(Z,-.13).scaled(Vector3.ONE*s),at)

func _leaf(p:Vector3,t:Vector3,w,c):
	var axis=t-p
	var v=axis.cross(Z if absf(axis.normalized().dot(Y))>.51 else Y).normalized()
	var up=v.cross(axis).normalized()
	var j=g.points.size()
	var shade=Color(c)
	for row in 5:
		var k=row*.25
		var wave=sin(k*PI)
		var mid=p+axis*k+up*(wave*.49*w)
		for side in [-1,0,1]:
			var normal=(up+v*side*.56+axis.normalized()*(k-.5)).normalized()
			var point=mid+(v*side-up*.40*absf(side))*w*wave
			var tint=shade.lightened(.22 if side==0 else 0.).darkened(.25*(1.-k))
			g._point(point,normal,tint)
			if not row or side==-1:continue
			var a=j+(row-1)*3+side
			if row>1:
				g._tri(a,a+3,a+1)
				g._tri(a+1,a+3,a)
			if row<4:
				g._tri(a+1,a+3,a+4)
				g._tri(a+4,a+3,a+1)
	if not g.lite:
		var m=p+axis*.5+up*w*.50
		g.tube(p,m,.013,"bedc59",.76,4)
		g.tube(m,t,.011,"d4e781",.035,4)

func _carrots():
	for j in 3:
		var start=g.points.size()
		var c=["fc8318","ec6413","ff8b11"][j]
		_skin([[0.,0.,GOLD],[.07,.025,"dd5115"],[.21,.49,c],[.31,1.15,c],[.289,1.35,c],[.177,1.428,"ffa934"],[0.,1.39,c]],0,0.,13)
		for k in 3:
			var y=.49+k*.242
			var pos=Vector3(.062*(1 if (k+j)%2 else -1),y,.199+k*.04)
			g.pod(pos,Vector3(.096,.023,.019),"cd5011",Vector3(-.13,-pos.x*4.,k*.18-.1),7)
		for k in [-1,0,1]:
			var p=Y*1.378
			var f=p+Vector3(k*.229,.66-.146*absi(k),-.06+.125*k)
			g.tube(p,f,.042,"5f9a17",.54,5)
			var m=p.lerp(f,.44)
			_leaf(m,f+Y*.055,.116,[LIME,"6abf30",MINT][k+1])
			for s in [-1.,1.]:
				g.leaf(m,m+Vector3(.205*s,.171,.069),.072,"74bc2e")
		_warp(start,Basis(Z,[.18,-.24,.032][j])*Basis(Y,[.21,-.25,-.11][j]),[Vector3(-.158,.01,-.21),Vector3(.104,0,-.24),Vector3(-.007,.113,.253)][j])
	_skin([[.355,.488,"b77639"],[.492,.788,"dfac6a"],[.501,.815,"ffdb89"],[.506,.849,IVORY],[.493,.864,"c99052"],[.467,.852,"a96f31"],[.372,.607,"b4702a"]],3,.092)
	g.bead(O,.465,.691,.052,"188b79",16)
	_bow(Vector3(0,.677,.507),.88,IVORY)

func _calyx(at,n,w):
	for j in n:
		var d=_dir(j*TAU/n+.3)
		g.leaf(at,at+d*w-Y*(.08+.037*sin(j)),w*.27,MINT if j%2 else "68b531")
	g.tube(at-Y*.066,at+Vector3(.062,.231,-.04),w*.143,"4a9128",.66,8)
	g.pod(at+Vector3(.062,.226,-.036),Vector3(.051,.032,.046),"89bd36",O,7)

func _tomato():
	_skin([[0.,0.,"b42b16"],[.41,.019,"c72f14"],[.692,.18,"e23212"],[.876,.431,"ee3921"],[.974,.767,"fa3d1e"],[.929,1.078,"fd4724"],[.754,1.299,"ff5b28"],[.487,1.403,"ff622a"],[.302,1.366,"e43415"],[.162,1.314,"ae2d16"],[0.,1.29,"862710"]],6,.045)
	_calyx(Y*1.522,7,.683)
	g.pod(Y*1.413,Vector3(.2,.119,.2),"419826")
	_shine(Vector3(-.436,1.133,.738),.81,Basis(Y,-.54)*Basis(X,-.56))

func _berry():
	_skin([[0.,0.,"b12b20"],[.183,.024,"bf1d2c"],[.421,.238,"dd1733"],[.669,.645,"e91f31"],[.845,1.056,"ff3041"],[.899,1.379,"ff3446"],[.778,1.624,"f52f3a"],[.51,1.747,"fb4950"],[0.,1.677,"bd1a2c"]])
	for j in 6:
		var n=[6,8,10,12,11,8][j]
		for i in n:
			var a=TAU*(i+(0.5 if j%2 else 0.))/n
			var v=_dir(a)
			var y=.325+j*.298 if j<5 else 1.632
			var r=[.471,.647,.777,.866,.838,.708][j]
			var p=Y*y+v*r
			var basis=Basis(Y,a)*Basis(X,[.5,.48,.43,.17,-.48,-.98][j])
			g.pod(p+v*.03,Vector3(.048,.079,.034),"ffdd71",basis.get_euler(),6)
	_calyx(Y*1.89,6,.655)
	g.pod(Y*1.805,Vector3(.21,.103,.21),"58892b")

func _pumpkin():
	_skin([[0.,.081,"ad5917"],[.378,.007,"dc7020"],[.661,.036,"f87f18"],[.878,.221,"f59819"],[.96,.656,"ffac1b"],[.926,.99,"ffb71b"],[.75,1.242,"ffcb32"],[.547,1.332,"ffc836"],[.27,1.283,"d98b17"],[0.,1.13,"994414"]],9,.086)
	_skin([[.279,1.262,"306136"],[.178,1.387,"638339"],[.115,1.664,"8b972f"],[.107,1.704,"c9ac56"],[0.,1.705,"f7d683"]],5,.117)
	_leaf(Y*1.455,Vector3(-.74,1.22,.509),.236,MINT)
	_thread([Y*1.46,Vector3(.31,1.483,0),Vector3(.519,1.628,.14),Vector3(.71,1.516,.262),Vector3(.658,1.401,.322),Vector3(.49,1.463,.34)],.032,LIME)

func _orange():
	var start=g.points.size()
	_skin([[0.,0.,"d75607"],[.37,.05,"f47d08"],[.685,.244,"ff8e0a"],[.907,.593,"ff9912"],[.94,.91,"ffa60b"],[.865,1.262,"ffac13"],[.624,1.535,"ffb721"],[.31,1.683,"ffb828"],[0.,1.632,"ea9315"]])
	for j in 2:
		for i in 10:
			var a=i*TAU/10.+j*.25
			g.pod(_dir(a)*[.918,.803][j]+Y*[.659,.432][j],Vector3(.027,.026,.021),"f37c11" if i%2 else "ffcb44",O,6)
	_shine(Vector3(-.491,1.202,.725),.94,Basis(Y,-.59)*Basis(X,-.33))
	g.tube(Y*1.6,Vector3(.19,1.993,-.04),.071,"694620",.47,6)
	_leaf(Vector3(.129,1.851,0),Vector3(.94,1.445,.71),.257,"489832")
	_leaf(Vector3(.143,1.83,0),Vector3(-.5,1.916,-.222),.173,"91bf42")
	_warp(start,Basis.IDENTITY,Vector3(0,.041,0))

func _bread():
	g.pod(Y*.56,Vector3(1.05,.61,.77),"e98828",O,20)
	for i in [-1,0,1]:
		var p=Vector3(i*.468,1.141-absf(i)*.072,.027)
		g.pod(p,Vector3(.149,.104,.459),"f3b344",Vector3(.03,.28,-i*.26),11)
		g.pod(p+Y*.034,Vector3(.104,.091,.397),IVORY,Vector3(.01,.28,-i*.26),11)
	for j in 11:
		var x=(j-5)*.134
		var z=.44+.139*sin(j*2.)
		var y=.57+.61*sqrt(maxf(0.,1.-x*x-z*z/.59))
		g.pod(Vector3(x,y,z),Vector3(.027,.028,.055),IVORY,Vector3(.79,j*.32,0),6)

func _herb():
	_skin([[0.,0.,GOLD],[.195,.015,"b9722c"],[.397,.77,"df9445"],[.401,.863,IVORY],[.35,.88,"ba7a31"],[.03,.599,"794b21"]])
	g.bead(O,.339,.523,.049,"cc4921",16)
	_bow(Vector3(0,.536,.369),.804,ROPE)
	for i in 7:
		var v=_dir(i*TAU/7.)
		var tip=v*.554+Y*(1.55+.199*cos(i*1.96))
		g.tube(Y*.58,tip,.052,"58972b",.47,5)
		for k in 3:
			var m=Y*.58+(tip-Y*.58)*(.321+k*.247)
			_leaf(m,m+v*.446+Y*(.123+.111*k)+_dir(i*TAU/7.+1.57)*(.19 if k%2 else -.14),.161,[MINT,"83ba37","a5d947"][k])
		if i%2:
			for j in 4:g.pod(tip+Y*j*.098,Vector3(.123-j*.019,.105,.123-j*.019),"b28bd9" if j<2 else "dbb8f2",O,7)

func _fish():
	g.slab(O,2.27,1.33,.119,.24,"237c85",4)
	g.slab(Y*.119,2.24,1.299,.054,.21,"d0e9db",4)
	g.tube(Vector3(.58,.18,.36),Vector3(.58,.261,.36),.256,HONEY,1.,12)
	g.tube(Vector3(.58,.261,.36),Vector3(.58,.276,.36),.229,IVORY,1.,12)
	for j in 6:
		var angle=j*TAU/6.
		g.pod(Vector3(.58,.28,.36)+_dir(angle)*.113,Vector3(.044,.021,.084),"ffb424",Vector3(0,angle,0),6)
	for i in 4:
		g.leaf(Vector3(-.76+i*.45,.16,.46),Vector3(-.41+i*.46,.38,-.68),.361,MINT)
	var start=g.points.size()
	_skin([[0.,-.826,"7dc3c8"],[.101,-.65,"52a6b8"],[.37,-.22,"5299b5"],[.431,.32,"7bcbd8"],[.399,.63,"74bfc9"],[.303,.848,"6fb4bc"],[.083,1.017,"32798c"],[0.,1.028,"1f6b83"]])
	for j in range(start,g.points.size()):
		var p=g.points[j]
		if p.x<-.09:g.colors[j]=Color("ffefd4" if p.x<-.22 else "b5e4df")
		elif p.x>.18:g.colors[j]=Color("277890")
	_warp(start,Basis(Z,PI*.5).scaled(Vector3(1.,1.,.65)),Vector3(-.061,.636,0))
	for side in [-1,1]:
		g.pod(Vector3(.886,.643+side*.136,0),Vector3(.139,.356,.116),"307985",Vector3(0,0,-side*.65),9)
		g.pod(Vector3(-.76,.736,side*.203),Vector3(.116,.116,.054),IVORY,O,9)
		g.pod(Vector3(-.77,.742,side*.24),Vector3(.076,.077,.044),"17384c",O,9)
		g.pod(Vector3(-.805,.764,side*.28),Vector3(.025,.026,.013),"ffffff",O,6)
		g.pod(Vector3(.043,.562,side*.262),Vector3(.212,.089,.055),"eb9346",Vector3(0,0,-.39),9)
	g.pod(Vector3(-.076,1.031,0),Vector3(.244,.163,.087),"3c8fa9",Vector3(0,0,.33),9)
	for i in 5:g.pod(Vector3(-.419+.144*i,.822+.033*sin(i*2.),.233),Vector3(.035,.035,.031),IVORY,O,6)

func _jam():
	_skin([[0.,0.,"712325"],[.626,0.,"912032"],[.702,.099,"ae2441"],[.719,.172,"f78080"],[.72,.259,"a31a3c"],[.72,1.073,"c2183d"],[.697,1.213,"e83253"],[.541,1.356,"932041"],[.514,1.57,"961737"]])
	g.bead(O,.683,.119,.036,"ffe1af",21)
	_skin([[.81,1.23,"d23331"],[.796,1.292,IVORY],[.719,1.36,"f47755"],[.601,1.465,"da351f",.22],[.629,1.56,"ff774b",.17],[.588,1.633,"ff8c64",.12],[0.,1.638,"ff5d43"]],10,.077)
	# Woven lines on the cloth cap also survive a steep camera angle.
	for axis in [0.,PI*.5]:
		var basis=Basis(Y,axis)
		for i in [-1,1]:
			var y=1.639+(.005 if axis>0 else 0.)
			g.block(basis*Vector3(i*.177,y,0),Vector3(.065,.01,1.043),"ffd09a",basis)
			g.block(basis*Vector3(i*.382,y,0),Vector3(.027,.01,.808),"ffd09a",basis)
	g.bead(O,.621,1.493,.051,ROPE,20)
	_bow(Vector3(0,1.483,.677),.87,IVORY)
	g.pod(Vector3(0,.705,.647),Vector3(.532,.428,.111),"e99e33",O,16)
	g.pod(Vector3(0,.706,.669),Vector3(.497,.394,.105),IVORY,O,16)
	for x in [-1.,1.]:
		g.pod(Vector3(.081*x,.666,.764),Vector3(.128,.166,.048),"d22241",Vector3(0,0,-x*.38),10)
		g.pod(Vector3(.11*x,.839,.773),Vector3(.129,.061,.028),MINT,Vector3(0,0,x*.33),9)
	for x in [-1.,1.]:
		g.pod(Vector3(.508*x,.705,.51),Vector3(.042,.331,.024),"ffc6a0",Vector3(0,x*.764,0),8)

func _soup():
	_skin([[0.,0.,"366b6c"],[.4,0.,"275668"],[.451,.122,"2a8c92"],[.673,.247,"479ba0"],[.827,.512,"27919c"],[.897,.786,"27919c"],[.919,.946,"fcedc1"],[.883,1.014,IVORY],[.827,.992,IVORY],[.811,.826,"f4d99d"]])
	g.bead(O,.91,.822,.031,IVORY,24)
	g.bead(O,.42,.095,.038,IVORY,14)
	g.tube(Y*.799,Y*.919,.821,"f48c22",1.,24)
	for s in [-1,1]:
		g.pod(Vector3(s*.903,.724,0),Vector3(.222,.104,.258),"328086",Vector3(0,0,.46*s),10)
	for i in 15:
		var v=_dir(i*2.4)*sqrt((i+1.)/15.)*.655+Y*.947
		if i%3==0:g.block(v,Vector3(.146,.139,.126),IVORY,Basis(Y,i*.33))
		elif i%3==1:g.pod(v,Vector3(.097,.085,.092),"6ebd31",O,7)
		else:g.pod(v,Vector3(.139,.069,.125),"f35718",O,8)
	for i in 3:g.leaf(Y*1.016,Y*1.143+_dir(i*2.1)*.386,.13,MINT)

func _purse():
	_skin([[0.,0.,"81472b"],[.554,.013,"9b4b2d"],[.792,.165,"b9542a"],[.911,.538,"cd5c2a"],[.849,.932,"dd6430"],[.588,1.286,"dc5326"],[.345,1.519,"913f1e"],[.464,1.753,"df703e"],[.644,1.917,"ffa964"],[.523,1.963,"ffd498"],[.31,1.758,"832e21"],[0.,1.654,"69210c"]],8,.091)
	for j in 3:
		var pos=Y*(1.868+j*.042)+_dir(j*2.1)*.125
		var axis=(Y*.76+_dir(j*2.1)*.44).normalized()
		g.tube(pos-axis*.042,pos,.263,GOLD,1.,12)
		g.tube(pos,pos+axis*.014,.234,HONEY,1.,12)
		g.tube(pos+axis*.014,pos+axis*.021,.135,"ffdc5c",1.,6)
	g.bead(O,.436,1.534,.086,ROPE,18)
	_bow(Vector3(0,1.54,.564),1.48,ROPE)
	g.tube(Vector3(0,.692,.833),Vector3(0,.692,.993),.391,"a25212",1.,18)
	g.tube(Vector3(0,.692,.992),Vector3(0,.692,1.023),.347,"ffce50",1.,18)
	for side in [-1,1]:g.pod(Vector3(.115*side,.757,1.031),Vector3(.072,.159,.035),"cd7120",Vector3(0,0,-side*.749),8)
	g.tube(Vector3(0,.725,1.021),Vector3(0,.504,1.029),.033,"d37c28",1.,6)
