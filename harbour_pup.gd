extends Node3D

const Clay=preload("res://hearth_prop.gd")
const CREAM="fff0c9"
const GOLD="d78032"
const DARK="402331"
var head
var tail
var eyes=[]
var feet=[]
var ears=[]
var clock_time=0.
var stride=0.
var cheer=0.
var mat
var collar

func piece(parent,pos):
	var n=Node3D.new()
	parent.add_child(n)
	n.position=pos
	return n

func build(small):
	mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=.85
	var m=Clay.new(small)
	m.pod(Vector3(0,.32,-.04),Vector3(.237,.235,.411),GOLD)
	m.pod(Vector3(0,.301,.132),Vector3(.215,.222,.26),CREAM)
	m.pod(Vector3(0,.42,.216),Vector3(.244,.098,.224),"187b73")
	m.pod(Vector3(0,.356,.438),Vector3(.071,.074,.027),"f2ad32")
	m.pod(Vector3(0,.366,.46),Vector3(.035,.032,.013),"fff6bc")
	m.bake(self,mat)
	for j in 4:
		var limb=piece(self,Vector3(.142*(1 if j%2 else -1),.291,.184 if j<2 else -.26))
		m=Clay.new(true)
		m.pod(Vector3(0,-.095,0),Vector3(.081,.149,.085),GOLD)
		m.pod(Vector3(0,-.221,.024),Vector3(.086,.072,.108),CREAM)
		m.bake(limb,mat)
		feet.append(limb)
	tail=piece(self,Vector3(0,.35,-.36))
	m=Clay.new(small)
	m.pod(Vector3(0,.063,-.098),Vector3(.083,.086,.159),GOLD,Vector3(.55,0,0))
	m.pod(Vector3(0,.194,-.19),Vector3(.09,.154,.088),GOLD,Vector3(-.17,0,0))
	m.pod(Vector3(0,.306,-.119),Vector3(.093,.091,.144),CREAM,Vector3(-.3,0,0))
	m.bake(tail,mat)
	head=piece(self,Vector3(0,.69,.228))
	m=Clay.new(small)
	m.pod(Vector3.ZERO,Vector3(.38,.337,.332),"ed9c40",Vector3.ZERO,20)
	m.pod(Vector3(0,-.093,.175),Vector3(.322,.175,.171),CREAM,Vector3.ZERO,14)
	m.pod(Vector3(0,.032,.302),Vector3(.063,.174,.034),CREAM)
	m.pod(Vector3(0,-.099,.341),Vector3(.099,.074,.038),DARK)
	m.pod(Vector3(0,-.15,.377),Vector3(.054,.062,.016),"fa7979")
	for s in [-1,1]:
		m.pod(Vector3(.067*s,-.059,.328),Vector3(.122,.092,.068),"fff5d8")
		m.pod(Vector3(.246*s,-.061,.281),Vector3(.051,.026,.016),"f69567",Vector3(0,s*.48,0))
		m.pod(Vector3(.155*s,.158,.26),Vector3(.054,.03,.021),CREAM,Vector3(0,s*.33,-.19*s))
	m.pod(Vector3(0,.006,.397),Vector3(.08,.05,.046),DARK)
	m.pod(Vector3(-.023,.024,.438),Vector3(.021,.009,.006),"b78a79")
	m.bake(head,mat)
	for s in [-1,1]:
		var ear=piece(head,Vector3(.202*s,.203,-.028))
		m=Clay.new(small)
		m.pod(Vector3(.055*s,.104,0),Vector3(.129,.226,.096),"a45129",Vector3(0,0,-.33*s))
		m.pod(Vector3(.058*s,.139,.067),Vector3(.077,.136,.037),"f69776",Vector3(0,0,-.33*s))
		m.bake(ear,mat)
		ears.append(ear)
		var eye=piece(head,Vector3(.159*s,.045,.3))
		m=Clay.new(small)
		m.pod(Vector3.ZERO,Vector3(.061,.077,.039),DARK)
		m.pod(Vector3(-.017,.024,.036),Vector3.ONE*.017,"fffdfa")
		m.pod(Vector3(.013,-.037,.033),Vector3(.02,.012,.009),"c88443")
		m.bake(eye,mat)
		eyes.append(eye)

func pose(dt,speed,look=0.):
	clock_time+=dt
	cheer=maxf(0.,cheer-dt)
	var happy=smoothstep(0.,.45,cheer)
	stride+=minf(speed,4.)*dt*5.
	var run=smoothstep(.03,1.5,speed)
	for j in 4:
		feet[j].rotation.x=sin(stride)*run*.65*(1 if j in [0,3] else -1)
	var bounce=absf(sin(stride))*.052*run+happy*.029*absf(sin(clock_time*9.))
	head.position.y=.69+.009*sin(clock_time*3.1)+bounce
	head.rotation=Vector3(.062*sin(clock_time*2.7)-happy*.22,look,.13*sin(clock_time*1.61))
	tail.rotation.z=sin(clock_time*(9.+happy*3.))*(.61+happy*.51)
	for j in 2:
		ears[j].rotation.z=(1 if j==0 else -1)*(.06*sin(clock_time*4.+j)+happy*.73)
		eyes[j].scale.y=maxf(.09,1.-maxf(happy,smoothstep(.976,.999,sin(clock_time*2.22))))
