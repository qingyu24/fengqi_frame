extends Node3D
const Parts=preload("res://cave_shapes.gd")
const Cloth=preload("res://bread_line.gd")
const LACQUER={0:"125764",1:"a54529",2:"306449",5:"c85836",8:"304663",11:"225978"}
var theatre
var key
var paint
var trim

func surface(brass):
	var m=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.vertex_color_is_srgb=true
	m.roughness=.35 if brass else .68
	m.metallic=.32 if brass else .04
	return m

func build(item,small):
	paint=surface(false)
	trim=surface(true)
	var c=Cloth.KNOTS[int(item.cloth)]
	var base=Parts.new(small)
	var gold=Parts.new(small)
	var sides=32 if small else 72
	var up=Vector3.UP
	# Turned walnut, a band of enamel and a little brass beading.
	for layer in [[-.56,-.475,.925,"532939",1.1],[-.48,-.42,1.028,"9f5134",.98],[-.421,-.14,.979,LACQUER[item.who],1.],[-.143,-.077,1.047,"8a4027",1.025],[-.078,-.026,1.069,"cf743e",.978],[-.026,-.001,1.01,"f1be75",1.]]:
		base.tube(up*layer[0],up*layer[1],layer[2],layer[3],layer[4],sides)
	for h in [[-.492,.022,1.033],[-.429,.022,1.013],[-.393,.008,.982],[-.169,.009,.982],[-.111,.022,1.07],[-.034,.027,1.06]]:
		gold.tube(up*h[0],up*(h[0]+h[1]),h[2],"edac4d",1.,sides)
	for k in 4:
		var offset=Vector3(sin(k*PI*.5+PI*.25),0.,cos(k*PI*.5+PI*.25))*.727
		base.tube(offset-up*.638,offset-up*.538,.099,"7b3c26",1.25,14)
		gold.tube(offset-up*.636,offset-up*.608,.11,"e4a240",1.,14)
	for j in 24:
		var angle=TAU*j/24.
		var spin=Basis(up,angle)
		var n=spin.z
		if j not in [0,1,23,6]:
			gold.block(n*.979-up*.279,Vector3(.079,.079,.018),("ffc961" if j%2 else "ffe4ab"),spin*Basis(Vector3.BACK,PI*.25))
		if j not in [0,23,5,6]:
			gold.pod(Vector3(sin(angle+.13),-.283,cos(angle+.13))*.981,Vector3(.019,.019,.019),"ffce68",Vector3.ZERO,7)
	var ctr=Vector3(0.,-.28,.973)
	var z=Vector3.BACK
	gold.tube(ctr,ctr+z*.074,.163,"eeb152",.97,36)
	base.tube(ctr+z*.073,ctr+z*.081,.129,c,1.,32)
	var white="fff1bb"
	match int(item.cloth):
		0:
			gold.tube(ctr+Vector3(0,-.093,.09),ctr+Vector3(0,.081,.09),.009,white)
			for i in [-1,1]:
				for j in 3:gold.pod(ctr+Vector3(.032*i,-.052+j*.05,.087),Vector3(.017,.037,.008),white,Vector3(0,0,-i*.86),8)
		1:
			for k in [-1,0,1]:
				var v=ctr+Vector3(-.083,.049*k,.093)
				for j in 10:
					var w=ctr+Vector3(-.083+.0166*(j+1),.049*k+.019*sin((j+1)*PI*.3),.093)
					gold.beam(v,w,.014,.012,white)
					v=w
		2:
			gold.tube(ctr+z*.082,ctr+z*.093,.05,white,1.,18)
			for k in 8:
				var rad=Vector3(cos(PI*k/4.),sin(PI*k/4.),0)
				gold.beam(ctr+rad*.073+z*.09,ctr+rad*.104+z*.09,.014,.015,white)
	# Side key and winding stem rotate together, independently of the stage.
	key=Node3D.new()
	add_child(key)
	key.position=Vector3(.97,-.286,0.)
	var turn=Parts.new(small)
	turn.tube(Vector3.ZERO,Vector3(.253,0,0),.042,"edb054",1.,12)
	gold.tube(Vector3(.957,-.286,0.),Vector3(1.043,-.286,0.),.092,"c8873d",.78,18)
	for side in [1,-1]:
		var pivot=Vector3(.32,.11*side,0)
		for k in 16:
			var a=TAU*k/16.
			var b=TAU*(k+1)/16.
			turn.tube(pivot+Vector3(.112*cos(a),.094*sin(a),0),pivot+Vector3(.112*cos(b),.094*sin(b),0),.025,"ffb848",1.,8)
	base.bake(self,paint)
	gold.bake(self,trim)
	turn.bake(key,trim)
	theatre=load("res://clockwork_stage.gd" if item.who<3 else "res://clockwork_glade.gd").new()
	add_child(theatre)
	theatre.build(item.who,item.cloth,small)
	pose(0.,0.,0.)

func pose(t,power,turn):
	theatre.pose(t,power)
	theatre.rotation.y=.29*sin(t*.54)
	key.rotation.x=turn-.83*t
