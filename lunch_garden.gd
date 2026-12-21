extends Node3D

# A second perspective on Oven Street. All scenery is behind the bench.
# Warmer and more detailed at the edges, fading to the bay down the lane.
const Kit=preload("res://hearth_prop.gd")
const SHADE=preload("res://hearth_prop_shade.gdshader")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const FLOOR=-1.12
var sky
var yard
var glow
var contact
var small=false
var dusk=false
var inks
var rng=RandomNumberGenerator.new()

func build(lite:bool,style:int,night:bool):
	for ch in get_children():
		if ch.has_meta("OvenStreetPart"):ch.free()
	rng.seed=2416843
	small=lite
	dusk=night
	inks=[["d96746","e7a53c","449888"],["5184a4","eb9456","418b83"],["749343","de6945","ffc865"]][posmod(style,3)]
	sky=Kit.new(lite)
	yard=Kit.new(lite)
	glow=Kit.new(lite)
	contact=Kit.new(lite)
	_distance()
	_lane()
	_house(-1)
	_house(1)
	_bower()
	_lights()
	var day=StandardMaterial3D.new()
	day.vertex_color_use_as_albedo=true
	day.vertex_color_is_srgb=true
	day.roughness=.891
	day.metallic_specular=.068
	var far=day.duplicate()
	far.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var lamp=far.duplicate()
	lamp.emission_enabled=true
	lamp.emission=Color("eb8831")
	lamp.emission_energy_multiplier=.32 if dusk else .079
	var shade=ShaderMaterial.new()
	shade.shader=SHADE
	yard.bake(self,day).set_meta("OvenStreetPart",true)
	glow.bake(self,lamp,false).set_meta("OvenStreetPart",true)
	sky.bake(self,far,false).set_meta("OvenStreetPart",true)
	contact.bake(self,shade,false).set_meta("OvenStreetPart",true)
	sky=null
	yard=null
	contact=null
	glow=null

# Visible hemispheres for distant silhouettes, awning and the flower bank.
func _cap(m,p,sz,col,n=8):
	var c=Color(col)
	var idx=m.points.size()
	m._point(p+Z*sz.z,(Z+.18*Y).normalized(),c)
	for j in n:
		var a=TAU*j/n
		var dx=sin(a)
		var dy=cos(a)
		var normal=Vector3(.76*dx,.73*dy,.48).normalized()
		m._point(p+Vector3(sz.x*dx,sz.y*dy,0.),normal,c.darkened(.13*maxf(-dy,0.)))
		m._tri(idx,idx+1+j,idx+1+(j+1)%n)

func _stone(p,w,d,c):
	var idx=yard.points.size()
	yard._point(p,Y,Color(c))
	for j in 8:
		var a=TAU*(j+.5)/8.
		var v=Vector3(sin(a)*w,0.,cos(a)*d)*.514
		yard._point(p+v,Y,Color(c))
		yard._tri(idx,idx+1+(j+1)%8,idx+1+j)

func _distance():
	# Two hills, a calm channel and a pair of sails beyond the houses.
	var low=Color("be926f" if dusk else "f9edd0")
	var high=Color("0d1348" if dusk else "309eda")
	var idx=sky.points.size()
	sky._point(Vector3(-22,-3,-35),Z,low)
	sky._point(Vector3(-22,5.74,-35),Z,high)
	sky._point(Vector3(22,5.74,-35),Z,high)
	sky._point(Vector3(22,-3,-35),Z,low)
	sky._tri(idx,idx+1,idx+2)
	sky._tri(idx+2,idx+3,idx)
	for j in 6:
		var p=Vector3((j-2.5)*5.,2.42+.195*sin(j*23.),-32.5)
		var c="696484" if dusk else "fff5d8"
		_cap(sky,p,Vector3(2.7,.184,.52),c,10)
		_cap(sky,p+Vector3(.326,.184,.024),Vector3(1.17,.31,.61),c,10)
	if dusk:
		_cap(glow,Vector3(.49,1.72,-29.),Vector3(.34,.34,.018),"ffdd9e",24)
		for j in 30:
			var p=Vector3(3.875*sin(1.629*j),1.68+.915*sin(5.882*j),-30.)
			_cap(glow,p,Vector3(.023,.044,.001),"ffdc85",4)
	for j in 7:
		var x=(j-3)*3.48
		var h=1.67+.36*sin(j*3.739)+absf(x)*.066
		_cap(sky,Vector3(x,-1.17,-25.69+rng.randf()),Vector3(4.2,h,2.),"334778" if dusk else "70a7b9",14)
	sky.block(Vector3(0.,-1.25,-23.19),Vector3(34.,.13,21.),"2d5269" if dusk else "499fab")
	for j in 34:
		var p=Vector3(rng.randf_range(-6.,6.),-1.171,rng.randf_range(-20.,-14.))
		var v=X*rng.randf_range(.084,.481)
		sky.plane(p-v,p+v,p+v+Z*.086,p-v+Z*.086,Color("af9871" if dusk else "e1ecd2"))
	for i in 2:
		var p=Vector3(-.084+i*3.1,-1.15,-18.-i*2.12)
		sky.plane(p-X*.563,p-X*.84+Y*.268,p+X*.851+Y*.268,p+X*.541,Color("6e655c"))
		sky.plane(p-X*.819+Y*.258,p-X*.836+Y*.308,p+X*.864+Y*.308,p+X*.848+Y*.258,Color("c18152"))
		sky.tube(p,p+Y*1.53,.035,"80766b",.83,5)
		var s=sky.points.size()
		for node in [p+X*.07+Y*.361,p+X*.07+Y*1.49,p+X*.81+Y*.362]:
			sky._point(node,Z,Color("b5a6a0" if dusk else "fff7d3"))
		sky._tri(s,s+1,s+2)
		for node in [p-X*.687+Y*.354,p-X*.08+Y*1.261,p-X*.08+Y*.354]:
			sky._point(node,Z,Color("c98367" if dusk else "e9b265"))
		sky._tri(s+3,s+4,s+5)
	for sign_x in [-1.,1.]:
		_tree(Vector3(sign_x*3.38,FLOOR,-13.8),1.065)

func _tree(p,size_k):
	yard.tube(p,p+Y*size_k*2.21,.159*size_k,"875132",.48,6)
	for j in 5:
		var u=j*2.4
		var q=p+Vector3(.723*sin(u),2.31+.391*sin(7.*u),.737*cos(u))*size_k
		if j==0:q=p+Y*2.933*size_k
		yard.pod(q,Vector3(1.205,.946,1.144)*size_k,["89ac59","638844","609766","6ca24e","8eb345"][j],O,8)
		if j in [1,2,3]:
			yard.pod(q+Z*.913*size_k,Vector3.ONE*.18*size_k,"f3a638",O,7)

func _lane():
	yard.block(Vector3(0.,FLOOR-.095,-4.),Vector3(20.,.185,19.31),"cd9e66")
	contact.penumbra(Vector3(.017,FLOOR+.004,.0),3.148,2.36,.384,32)
	for j in 8:
		var n=6
		for i in n:
			var x=(i-n*.5)*1.42+.73*(j%2)+rng.randf_range(-.28,.28)
			var z=-2.521-j*1.36+rng.randf_range(-.3,.3)
			_stone(Vector3(x,FLOOR+.003,z),rng.randf_range(.68,1.09),rng.randf_range(.42,.85),["e5bc85","d2a36e","dbaf79","dbb985"][(j*7+i)%4])
	# A path made of warm cobbles surrounds the table when seen from above.
	for s in [-1.,1.]:
		for j in 13:
			var p=Vector3(s*(1.62+rng.randf_range(.05,1.62)),FLOOR+.002,rng.randf_range(-1.985,2.062))
			_stone(p,.211+rng.randf()*.304,.136+rng.randf()*.2,"d9ad79" if j%2 else "b88f5e")
		for j in 5:
			yard.tube(Vector3((1.89+j)*s,FLOOR,-12.98),Vector3((1.89+j)*s,-.186,-12.98),.093,"875135",.85,7)
		for y in [-.428,-.834]:
			yard.block(Vector3(s*3.885,y,-12.949),Vector3(4.512,.14,.103),"ab7755")

func _house(s):
	var bakery=s<0
	var awning="b85139" if bakery else "44887e"
	var trim="85462e" if bakery else "527570"
	var wall="efc994" if bakery else "efcc9b"
	var p=Vector3(4.823*s,FLOOR,-8.612 if bakery else -9.465)
	var width=4.94
	yard.block(p-Z*1.3+Y*1.312,Vector3(width,2.66,2.61),wall)
	yard.block(p+Y*.21,Vector3(width+.036,.41,.184),trim)
	for x in [-2.334,2.33]:
		yard.block(p+Y*1.28+X*x+Z*.066,Vector3(.17,2.778,.186),trim)
	for row in 5:
		var q=p+Vector3(0.,2.657+row*.225,.363-.395*row)
		yard.block(q,Vector3(width+.55,.188,.544),awning if row%2 else trim,Basis(X,.513))
		if not small:
			for j in 18:
				var corner=q+X*(j*.302-2.563)
				yard.tube(corner+Z*.195-Y*.002,corner-Z*.191+Y*.225,.076,awning,1.,6)
		elif row==0:
			for j in 18:
				yard.beam(q+X*(j*.302-2.563)+Z*.195,q+X*(j*.302-2.563)-Z*1.553+Y*.975,.098,.094,trim)
	yard.block(p+Vector3(.995*s,3.502,-1.04),Vector3(.56,1.35,.617),"b46140")
	yard.block(p+Vector3(.995*s,4.171,-1.04),Vector3(.673,.174,.716),"734236")
	for j in [-1,1]:
		var pane=p+Vector3(j*1.074,1.25,.142)
		yard.block(pane,Vector3(1.573,1.644,.172),trim)
		glow.block(pane+Z*.106,Vector3(1.384,1.434,.03),"ffcb6a" if dusk else "f5dda4")
		yard.block(pane+Z*.14,Vector3(.067,1.431,.076),trim)
		yard.block(pane+Z*.14,Vector3(1.416,.064,.075),trim)
		yard.block(pane+Z*.16-Y*.782,Vector3(1.769,.122,.36),trim)
	for j in 11:
		var x=(j-5.)*.433
		var shade=awning if j%2==0 else "ffe0ac"
		yard.block(p+Vector3(x,2.113,.654),Vector3(.435,.102,1.342),shade,Basis(X,.256))
		_cap(yard,p+Vector3(x,1.91,1.351),Vector3(.215,.165,.049),shade,10)
	if bakery:
		var oven=p+Vector3(.109,0.,1.091)
		yard.pod(oven+Y*.47,Vector3(1.247,1.114,.842),"c4734a",O,14)
		yard.pod(oven+Y*.573+Z*.553,Vector3(.702,.692,.361),"5a372c",O,12)
		for j in 9:
			var a=(j-4)*.356
			var off=Vector3(.79*sin(a),.564+.772*cos(a),.63)
			yard.block(oven+off,Vector3(.253,.201,.31),"d68a4d" if j%2 else "ac593e",Basis(Z,-a))
		for j in 5:
			var a=oven+Vector3(.172*(j-2),.446,.943)
			var h=.186+cos(j*2.81)*.121
			_cap(glow,a+Y*h*.62,Vector3(.134,h,.063),"e97513",7)
			_cap(glow,a+Y*h*.22+Z*.078,Vector3(.118,h*.79,.04),"ffdc61",7)
		yard.block(oven+Vector3(.0,.333,.9),Vector3(2.324,.176,.727),"7c483b")
	else:
		var q=p+Z*1.115
		yard.block(q+Y*.386,Vector3(4.111,.778,.934),"aa6032")
		yard.block(q+Y*.761,Vector3(4.275,.093,1.026),"d79447")
		for j in 7:
			yard.block(q+Vector3((j-3)*.571,.361,.485),Vector3(.552,.659,.062),"bd6839" if j%2 else "b86c3e")
		yard.block(q+Vector3(0.,.677,.52),Vector3(4.168,.087,.107),"8d4d28")
		for j in 4:
			var k=q+Vector3(j*.916-1.375,.843,0.)
			yard.block(k,Vector3(.858,.193,.813),"74432b")
			for l in 6:
				var f=k+Vector3((l%3-1)*.266,.147+.057*sin(l*5.),(l/3-.5)*.364)
				_cap(yard,f,Vector3(.163,.159,.167),["bd4a33","f69128","8ba637","cc5d37"][j],7)
	contact.penumbra(p+Y*.013+Z*.875,3.116,1.81,.52,26)

func _bower():
	for s in [-1.,1.]:
		_tree(Vector3(6.078*s,FLOOR,-4.587),1.046+.051*s)
		for j in 3:
			var x=(2.644+j*.887)*s
			var p=Vector3(x,-.771,-3.067)
			yard.block(p,Vector3(.127,.756,.134),"905338")
			yard.pod(p+Y*.378,Vector3(.135,.087,.13),"d38c52",O,6)
		for level in [-.522,-.803]:yard.block(Vector3(s*3.54,level,-3.071),Vector3(2.128,.126,.136),"c37c46")
		for j in 7:
			var q=Vector3((2.594+j*.256)*s,FLOOR,-2.561+.245*sin(j*8.))
			var v=q+Y*(.776+.238*cos(3.31*j+s*.77)+s*.069)
			yard.pod(q+Y*.256,Vector3(.377,.415,.361),"659242" if j%2 else "4e8648",O,8)
			yard.tube(q,v,.023,"479236",.76,5)
			yard.leaf(v-Y*.213,v+X*.194+Y*.094,.126,"8db73f")
			yard.leaf(v-Y*.23,v-X*.302+Y*.026,.098,"528735")
			for k in 6:
				var u=k*TAU/6.
				_cap(yard,v+Vector3(.096*sin(u),.092*cos(u),.014),Vector3(.072,.081,.056),["f3b534","fff1c4","da693f"][posmod(j+int(s),3)],7)
			_cap(yard,v+Z*.073,Vector3(.077,.079,.046),"b56b22",8)
		for j in 5:
			var p=Vector3((2.558+.31*j)*s,-1.022,-.288+sin(j*4.22)*1.65)
			yard.pod(p,Vector3(.502,.233,.459),"798e37" if j%2 else "89ae4c",O,6)
			for k in 4:yard.leaf(p,p+Vector3(.255*sin(k*1.918),.502+.174*sin(j*1.97+k),.268*cos(k*2.41)),.14,"649543")

func _lights():
	for s in [-1.,1.]:
		var start=Vector3(.264*s,3.32,-8.994)
		for j in 13:
			var a=j/12.
			var end=Vector3((.264+6.38*a)*s,3.32-1.31*a-.78*sin(a*PI),-8.994+5.917*a)
			if j:yard.beam(start,end,.028,.032,"794c31")
			if j%4==3:
				yard.tube(end,end-Y*.242,.02,"6d5839",1.,5)
				glow.pod(end-Y*.397,Vector3(.167,.209,.167),"ffad3a" if dusk else "ffc269",O,9)
				yard.tube(end-Y*.639,end-Y*.566,.069,"623f34",1.,7)
				yard.tube(end-Y*.227,end-Y*.164,.073,"664530",1.,7)
			elif j:
				var idx=yard.points.size()
				var d=(end-start)*.365
				var ink=Color(inks[j%3])
				for p in [end-d,end+d,end-Y*.386+X*.087]:yard._point(p,Z,ink)
				yard._tri(idx,idx+1,idx+2)
				yard._tri(idx+2,idx+1,idx)
			start=end
