extends Node3D
# Everything below the casement is hung from one brass hook. Only the textile,
# the bread and the wicker move. Their materials share a single vertex palette.
const L=preload("res://bread_line.gd")
const Shape=preload("res://hearth_prop.gd")
const O=Vector3.ZERO
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const BASE=Vector3(-2.99,.01,-2.716)
var mat=StandardMaterial3D.new()
var swing:Node3D
var loaf:Node3D
var pennants=[]
var tags=[]
var cache={}
var last=""
var lite=false
var age=0.
var impact=0.

func build(t):
	lite=t.compact or t.game.light_mode
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=.77
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	position=BASE
	var f=Shape.new(lite)
	# Brass elbows, short cantilever and the fixed clothes line above the door.
	for i in [-1,1]:
		var a=Vector3(.357*i,1.34,-.42)
		f.block(a,Vector3(.114,.28,.094),"5f3828")
		f.tube(a,a+Z*.453,.038,"b06a27")
		f.tube(a-Y*.11,a+Z*.242,.019,"915630")
		f.pod(a+Z*.47,Vector3.ONE*.054,"ffc657")
	for j in 12:
		f.tube(_hook(j/12.),_hook((j+1)/12.),.013,"cb9a51",1.,5)
	for j in L.KEEP:
		var p=_hook((j+.5)/6.)
		f.block(p+Vector3(0,.014,.022),Vector3(.053,.09,.042),"f1b652",Basis(Z,.17))
		f.pod(p+Z*.043,Vector3.ONE*.015,"74402a",O,6)
	f.bake(self,mat)
	swing=Node3D.new()
	add_child(swing)
	swing.position.y=1.34
	f=Shape.new(lite)
	for s in [-1,1]:
		for side in [-1,1]:
			f.tube(X*.357*s,Vector3(.38*s,-.648,.146*side),.014,"f2c487",1.,5)
		f.pod(Vector3(.381*s,-.653,0),Vector3(.062,.051,.078),"e39d42",O,7)
	var bottom=-.916
	f.slab(Vector3(0,bottom,0),.705,.405,.056,.119,"88512a")
	var count=14 if lite else 20
	for j in count:
		var a=TAU*j/count
		var strand=Vector3(.398*cos(a),0,.242*sin(a))
		f.tube(Y*bottom+strand*.81,Y*(-.634)+strand,.022,"b75f26",1.,5)
	for row in 6:
		var prev=O
		var y=bottom+.039+.048*row
		var edge=.86+.03*row
		for j in range(count+1):
			var a=TAU*j/count
			var radius=edge+.029*(1 if (row+j)%2==0 else -1)
			var p=Vector3(.4*cos(a)*radius,y,.245*sin(a)*radius)
			if j:f.tube(prev,p,.031 if row==5 else .026,["b16b32","edab5a","ffda8a","db8e48","ffce71","9b4923"][row],1.,6)
			prev=p
	f.slab(Vector3(0,-.756,0),.74,.45,.058,.083,"784221")
	# A folded cream napkin on the rim, with two woven red stripes.
	f.block(Vector3(-.086,-.74,.259),Vector3(.385,.222,.032),"fff2c4",Basis(Z,.065))
	for j in [0,1]:
		f.block(Vector3(-.083,-.808+.029*j,.28),Vector3(.384,.015,.013),"b84c2f",Basis(Z,.065))
	_symbol(f,Vector3(-.076,-.718,.282),0,.64,"9c522b")
	f.bake(swing,mat)
	loaf=Node3D.new()
	swing.add_child(loaf)
	f=Shape.new(lite)
	f.pod(Vector3(0,-.604,.007),Vector3(.327,.177,.185),"d26c25",Vector3(.0,-.05,.16),16)
	f.pod(Vector3(.025,-.565,.009),Vector3(.316,.154,.178),"f5a335",Vector3(.0,-.05,.16),16)
	for j in [-1,0,1]:
		var v=Vector3(j*.121,-.425+.025*j-.013*abs(j),.058)
		f.pod(v,Vector3(.033,.022,.105),"ffeca5",Vector3(.352,-.56,.22),9)
		f.pod(v-X*.022-Y*.007,Vector3(.017,.021,.096),"d36e28",Vector3(.352,-.56,.22),8)
	f.bake(loaf,mat)
	for j in 3:
		var tag=_pennant(j)
		tag.position=Vector3(.226,-.677,.235)
		tag.scale=Vector3.ONE*.71
		tag.rotation.z=.16
		swing.add_child(tag)
		tags.append(tag)
		tag.hide()
	for j in L.KEEP:
		var flag=_pennant(0)
		flag.position=_hook((j+.5)/6.)
		add_child(flag)
		flag.hide()
		pennants.append(flag)
	refresh(t.game)

func _hook(u):
	return Vector3(-.17+2.60*u,2.31-.084*sin(PI*u),-.062+.021*sin(PI*u))

func _pennant(index):
	if cache.has(index):
		var node=MeshInstance3D.new()
		node.mesh=cache[index]
		node.material_override=mat
		return node
	var f=Shape.new(lite)
	var c=Color(L.KNOTS[index])
	for j in 4:
		var p=Vector3(0,-j*.074,.005*j*j)
		var q=Vector3(0,-(j+1)*.074,.005*(j+1)*(j+1))
		var w=.153*minf(1.,(4-j)*.55)
		var v=.153*minf(1.,(3-j)*.55)
		f.plane(p-X*w,p+X*w,q+X*v,q-X*v,c.darkened(.027*j))
	f.block(Vector3(0,-.022,.009),Vector3(.313,.037,.021),L.KNOTS[index])
	for j in 6:f.block(Vector3((j-2.5)*.046,-.029,.022),Vector3(.026,.008,.008),"ffeac2")
	_symbol(f,Vector3(0,-.135,.047),index,1.,"fff6c5")
	var tmp=f.bake(self,mat)
	cache[index]=tmp.mesh
	remove_child(tmp)
	return tmp

func _symbol(f,p,id,k,col):
	if id==0:
		f.tube(p-Y*.081*k,p+Y*.07*k,.008*k,col,1.,6)
		for j in 3:
			for side in [-1,1]:
				var pt=p+Vector3(.032*side,-.04+.039*j,0)*k
				f.pod(pt,Vector3(.016,.034,.01)*k,col,Z*(-.94*side),7)
		f.pod(p+Y*.061*k,Vector3(.015,.024,.011)*k,col,O,7)
	elif id==1:
		for row in 2:
			for j in 8:
				var a=Vector3(-.096+j*.024,.023-row*.048+sin(j*1.57)*.016,0)
				var b=Vector3(-.096+(j+1)*.024,.023-row*.048+sin((j+1)*1.57)*.016,0)
				f.tube(p+a*k,p+b*k,.01*k,col,1.,6)
	else:
		f.pod(p,Vector3(.045,.045,.012)*k,col,O,11)
		for j in 8:
			var v=Vector3(cos(j*PI/4),sin(j*PI/4),0)
			f.tube(p+v*.058*k,p+v*.086*k,.009*k,col,1.,5)

func refresh(g,choice=-1):
	var p=L.pending(g)
	var value=choice if choice>=0 else (-1 if p.is_empty() else int(p.cloth))
	var flags=L.flags(g)
	var hashkey=str(value)
	for r in flags:hashkey+=str(r.cloth)
	if last==hashkey:return
	if last!="":impact=1.
	last=hashkey
	loaf.visible=value>=0
	for i in 3:tags[i].visible=i==value
	for j in pennants.size():
		pennants[j].visible=j<flags.size()
		if j<flags.size():pennants[j].mesh=cache[int(flags[j].cloth)]

func tick(dt,wind):
	age+=dt
	impact=maxf(0.,impact-dt*.77)
	swing.rotation.x=.035*sin(age*2.)+.24*sin(age*6.)*impact
	swing.rotation.z=.019*sin(age*2.46)+.19*sin(age*8.51)*impact
	loaf.position.y=.072*impact
	for j in pennants.size():
		if not pennants[j].visible:continue
		var a=age*3.38-.69*j
		pennants[j].rotation.x=-.15-wind*(.11+.146*sin(a)+.05*sin(a*1.81))
		pennants[j].rotation.z=-.084+.078*cos(a)
