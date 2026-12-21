extends RefCounted

const Food=preload("res://stoop_food.gd")
const INDIGO="203d65"
const BLUE="336d98"
const CYAN="95dcd5"
const SEAL="e5482c"

static func build(h,item:String)->void:
	# The crate and the woodpile leave less space on the right of the door.
	var width=1.92
	if h.room_id=="store":width=1.54
	elif h.room_id=="grove":width=1.73
	var x=1.215+width*.5
	# Keep the aisle closer to the existing counters than to this desk.
	# The bakery tea table projects farther into the aisle.
	var z=3.14 if h.room_id=="oven" else 2.96
	var rect=Rect2(1.215,z-.44,width,.88)
	h.blockers.append(rect.grow(.29))
	h.points.append({"kind":"print_desk","pos":rect.get_center(),"action":"imprint","title":"拓印台",
		"rect":rect,"bounds":AABB(Vector3(rect.position.x,0,rect.position.y),Vector3(width,1.43,.88)),
		"head":Vector3(x,1.55,z)})
	var base=h.group(h.fixed,Vector3(x,.012,z))
	var ratio=width/1.92
	base.scale.x=ratio
	_cabinet(h,base)
	var top=h.group(base,Vector3(0,.828,0))
	_block(h,top)
	_tools(h,top)
	# Keep the dish circular even in the narrow rooms.
	var dish=h.group(top,Vector3(-.566,.018,-.02))
	dish.scale.x=1./ratio
	dish.scale*=minf(1.,ratio*1.1)
	h.tube(dish,0,.025,0,.54,.05,h.TEA,1.18)
	h.tube(dish,0,.055,0,.65,.024,h.GOLD)
	h.tube(dish,0,.068,0,.614,.014,h.WHITE)
	h.tube(dish,0,.077,0,.545,.008,CYAN)
	h.tube(dish,0,.082,0,.503,.006,h.VANILLA)
	# The product has its own vertex-colour material. Keep it outside fixed.
	if not item.is_empty():
		var food=Food.new()
		food.name="PrintSample"
		h.add_child(food)
		food.transform=h.fixed.transform*base.transform*top.transform*dish.transform
		food.translate_object_local(Vector3.UP*.085)
		food.rotation.y=-.17
		food.build(item,h.compact)

static func _cabinet(h,p)->void:
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			h.box(p,s*.799,.305,t*.31,.14,.61,.14,h.WALNUT)
			h.box(p,s*.799,.099,t*.31,.15,.055,.15,h.HONEY)
		h.box(p,.799*s,.22,0,.131,.123,.724,h.TIMBER)
	h.box(p,0,.22,0,1.65,.108,.138,h.TIMBER)
	h.box(p,0,.555,0,1.78,.244,.746,h.WALNUT)
	for side in [-1.,1.]:
		h.box(p,side*.463,.55,.38,.791,.17,.048,h.TIMBER)
		h.box(p,side*.463,.55,.403,.721,.116,.026,h.HONEY)
		if side>0.:h.ball(p,side*.463,.55,.432,.108,.092,.085,h.GOLD)
	h.box(p,0,.698,0,1.867,.091,.838,h.TIMBER)
	h.box(p,0,.763,0,1.92,.108,.88,h.HONEY)
	h.box(p,0,.811,0,1.892,.034,.859,h.TOAST)
	# Woven apron. The sun and chevrons repeat the registration mark.
	h.box(p,-.555,.843,0,.709,.03,.885,INDIGO)
	h.box(p,-.555,.612,.445,.709,.485,.035,INDIGO)
	for s in [-1.,1.]:
		h.box(p,-.555+s*.29,.617,.465,.027,.469,.01,BLUE)
		h.box(p,-.555+s*.072,.623,.466,.166,.028,.012,CYAN).rotation.z=-s*.48
		h.box(p,-.555+s*.063,.554,.466,.144,.025,.012,h.VANILLA).rotation.z=-s*.48
	h.tube(p,-.555,.721,.469,.099,.016,h.GOLD).rotation.x=PI*.5
	h.box(p,-.555,.423,.466,.708,.027,.013,CYAN)

static func _block(h,p)->void:
	var slab=h.group(p,Vector3(.128,0,0))
	slab.rotation.y=-.052
	for i in 3:
		h.box(slab,0,.014+i*.024,0,.651,.026,.751,h.WHITE if i%2==0 else h.VANILLA).rotation.y=[.033,-.063,.0][i]
	h.box(slab,0,.121,0,.58,.094,.649,h.TIMBER)
	h.box(slab,0,.175,0,.58,.036,.649,INDIGO)
	for s in [-1.,1.]:
		h.box(slab,s*.248,.196,0,.013,.009,.577,BLUE)
		h.box(slab,0,.196,s*.281,.499,.009,.016,BLUE)
	# Carved ear of grain and sunrise, in two inks.
	h.tube(slab,.124,.201,-.158,.123,.015,h.GOLD)
	h.box(slab,-.042,.203,.028,.024,.015,.413,CYAN).rotation.y=.33
	for j in 3:
		for s in [-1.,1.]:
			h.ball(slab,-.077+.031*j+s*.062,.207,-.087+.089*j-s*.022,.073,.025,.146,h.VANILLA).rotation.y=-s*.96+.33
	h.ball(slab,-.12,.206,-.184,.074,.026,.13,h.VANILLA).rotation.y=.33
	h.box(slab,.159,.205,.19,.09,.018,.089,SEAL)
	h.box(slab,.159,.216,.19,.038,.009,.037,h.VANILLA).rotation.y=.785

static func _tools(h,p)->void:
	# Porcelain ink pad with a pear-shaped seal on its rest.
	var pad=h.group(p,Vector3(.719,0,-.232))
	h.tube(pad,0,.048,0,.309,.094,INDIGO,1.18)
	h.tube(pad,0,.093,0,.386,.035,h.WHITE)
	h.tube(pad,0,.112,0,.326,.025,h.RED)
	h.ball(pad,0,.127,0,.297,.037,.297,SEAL)
	var stamp=h.group(p,Vector3(.772,0,.13))
	stamp.rotation.y=-.21
	h.box(stamp,0,.017,0,.197,.033,.201,h.RED)
	h.box(stamp,0,.062,0,.192,.067,.194,h.WALNUT)
	h.tube(stamp,0,.107,0,.158,.037,h.GOLD)
	h.ball(stamp,0,.198,0,.146,.218,.152,h.TIMBER)
	h.ball(stamp,0,.284,0,.183,.122,.184,h.RED)
	h.tube(stamp,0,.345,0,.08,.016,h.GOLD)
	var gouge=h.group(p,Vector3(.555,.043,.16))
	gouge.rotation.y=-.14
	h.rod(gouge,Vector3(0,0,.22),Vector3(0,0,-.02),.091,h.WALNUT,.81)
	h.ball(gouge,0,0,.2,.091,.09,.1,h.WALNUT)
	h.rod(gouge,Vector3(0,0,.023),Vector3(0,0,-.03),.091,h.GOLD)
	h.box(gouge,0,0,-.111,.049,.027,.166,h.IRON)
	h.box(gouge,0,.003,-.208,.067,.022,.066,"c7e4de").rotation.y=.16
	h.box(gouge,0,.015,-.11,.017,.005,.142,CYAN)
