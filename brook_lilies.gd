extends Node3D
# Three clumps at the edge of the existing creek. Flowers only open on
# later visits, using the same visible water surface as the duck family.
var flowers=[]
var level=0
var age=0.
const ROWS=[Vector2(9.65,3.61),Vector2(7.45,4.72),Vector2(8.76,6.34)]
func setup(g):
	name="BrookLilies"
	var leaves=g.group(self)
	for j in 3:
		var p=ROWS[j]
		var origin=Vector3(p.x,-.257,p.y)
		if not g.bay.coast.wet(p):
			origin=origin.lerp(Vector3(8.37,-.257,4.93),.24)
		for i in 5:
			var a=j+i*2.4
			var stem=origin+Vector3(cos(a),0.,sin(a))*.174*sqrt(float(i))
			if not g.bay.coast.wet(g.bay.xz(stem)):continue
			var r=.29+.13*cos(float(i))
			var tint=["399b61","74bc45","539a55"][i%3]
			var pad=g.ball(leaves,stem.x,stem.y,stem.z,r,.031,r*.78,tint)
			pad.rotation.y=a
			g.ball(leaves,stem.x+.035,stem.y+.018,stem.z,.053,.015,.039,"c4edd7")
		var flower=g.group(self,origin)
		for k in 12:
			var a=TAU*k/6.+(0. if k<6 else .41)
			var petal=g.ball(flower,sin(a)*.073,.051 if k<6 else .089,cos(a)*.073,.103,.061,.242 if k<6 else .134,"ffacbd" if k<6 else "fff3dd")
			petal.rotation=Vector3(-.47 if k<6 else -.96,a,0)
		g.ball(flower,0,.128,0,.095,.067,.095,"ffba28")
		g.batch(flower)
		flower.hide()
		flowers.append(flower)
	g.batch(leaves)
func sway(dt,count):
	age+=dt
	level=clampi(count,0,3)
	for i in 3:
		var v=flowers[i]
		v.visible=i<level
		if not v.visible:continue
		v.position.y=-.25+sin(age*2.+i)*.009
		v.rotation.y=sin(age*.65+i)*.2
		v.rotation.z=sin(age*1.75+i)*.093
