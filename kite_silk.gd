extends "res://kite_cove.gd"
# Local X/Y profile, curved along two spars. Ribbons follow the previous
# positions of the moving tips, so turns propagate down their length.
const BLUE=Color("163455")
const INK=Color("152645")
const JADE=Color("228589")
const RED=Color("c63329")
const VERMILION=Color("ff6031")
const CREAM=Color("fff9db")
const GOLD=Color("ffc75d")
var body
var wings=[]
var fabric=ImmediateMesh.new()
var ribbon=[]
var form=0
func ribbon_start(id):
	return Vector3(id*.46,-.811,0) if form==0 else Vector3(id*.46,-.91,0)
func rod(a,b,w,c):
	var d=b-a
	var t=Vector3(-d.y,d.x,0.).normalized()*w
	quad(a-t,b-t,b+t,a+t,c)
func dot(o,r,c):
	for j in 18:
		var a=Vector3(cos(j*TAU/18),sin(j*TAU/18),0)
		var b=Vector3(cos((j+1)*TAU/18),sin((j+1)*TAU/18),0)
		tri(o,o+a*r,o+b*r,c)
func wing(i):
	var d=float(i)
	var root=Vector3(.11*d,.41,.1)
	var bow=Vector3(.63*d,.55,.19)
	var tip=Vector3(1.21*d,.44,-.11)
	var hip=Vector3(.32*d,-.21,.086)
	var pocket=Vector3(.63*d,.038,.167)
	var inner=Vector3(.054*d,-.3,.083)
	var tail=Vector3(.446*d,-.881,-.04)
	tri(root,bow,pocket,JADE)
	tri(bow,tip,pocket,BLUE)
	tri(pocket,hip,root,Color("2f9ea2"))
	tri(inner,root,hip,JADE)
	tri(inner,tail,hip,BLUE)
	tri(bow+Vector3.BACK*.012,tip+Vector3.BACK*.012,Vector3(.77*d,.293,.144),VERMILION)
	tri(root+Vector3.BACK*.027,Vector3(.564*d,.49,.204),Vector3(.589*d,.35,.216),CREAM)
	for j in 4:
		var q=Vector3(d*(.66+j*.103),.086+j*.083,.198-j*.055)
		if j==3:q.z=.036
		tri(q,q+Vector3(.157*d,.008,-.09),q+Vector3(.056*d,.086,-.024),CREAM if j%2 else GOLD)
	for a in [[root,bow],[bow,tip],[tip,pocket],[pocket,hip],[hip,tail],[tail,inner]]:
		rod(a[0],a[1],.024,INK)
		rod(a[0]+Vector3.BACK*.009,a[1]+Vector3.BACK*.009,.008,GOLD)
	tri(Vector3(.175*d,-.21,.17),Vector3(.413*d,-.721,.046),Vector3(.288*d,-.22,.176),VERMILION)
	var o=Vector3(.393*d,.117,.203)
	dot(o,.142,GOLD)
	dot(o+Vector3.BACK*.009,.105,RED)
	for j in 6:
		var a=j*PI/3.
		dot(o+Vector3(cos(a)*.066,sin(a)*.066,.017),.027,CREAM)
	dot(o+Vector3.BACK*.026,.035,GOLD)
func bird():
	for j in [-1,1]:
		begin()
		wing(j)
		wings.append(attach(body))
	begin()
	sphere(Vector3(0,.08,.117),Vector3(.278,.541,.197),BLUE,24,12)
	sphere(Vector3(0,-.036,.19),Vector3(.218,.39,.131),CREAM,20,10)
	tri(Vector3.ZERO,Vector3(-.161,.217,.339),Vector3(.16,.217,.34),GOLD)
	sphere(Vector3(0,.48,.211),Vector3(.284,.231,.155),INK,22,12)
	tri(Vector3(-.093,.667,.209),Vector3(.093,.667,.209),Vector3(0,.836,.206),GOLD)
	sphere(Vector3(0,.317,.311),Vector3(.219,.116,.061),RED,20,8)
	for i in [-1,1]:
		var pos=Vector3(i*.134,.514,.355)
		dot(pos,.079,CREAM)
		dot(pos+Vector3(i*.013,.01,.008),.045,INK)
		dot(pos+Vector3(i*.022,.032,.017),.016,CREAM)
	attach(body)
func koi():
	for i in [-1,1]:
		begin()
		var a=Vector3(i*.275,.336,.028)
		var b=Vector3(i*.302,-.036,.145)
		var tip=Vector3(i*.84,-.185,.013)
		tri(a,b,tip,RED)
		tri(b,Vector3(i*.53,-.286,.172),tip,Color("f78032"))
		for j in 5:rod(a.lerp(b,j*.22),tip.lerp(Vector3(i*.53,-.25,.182),j*.214)+Vector3.BACK*.023,.014,GOLD)
		var r=Vector3(i*.16,-.42,.13)
		var s=Vector3(0,-.39,.119)
		var f=Vector3(i*.54,-.959,-.071)
		var k=Vector3(0,-.681,.041)
		tri(r,s,k,VERMILION)
		tri(k,f,r,RED)
		rod(r,f,.023,CREAM);rod(k,f,.025,GOLD)
		rod(k.lerp(r,.5),f+Vector3.BACK*.025,.012,VERMILION)
		wings.append(attach(body))
	begin()
	sphere(Vector3(0,.127,.038),Vector3(.411,.681,.301),VERMILION,24,16)
	sphere(Vector3(0,.502,.087),Vector3(.407,.399,.308),RED,22,12)
	for i in [-1,1]:
		var o=Vector3(i*.228,.52,.361)
		dot(o,.156,GOLD)
		dot(o+Vector3.BACK*.009,.128,CREAM)
		dot(o+Vector3(0,.007,.018),.081,BLUE)
		dot(o+Vector3(.014,.039,.024),.027,CREAM)
		rod(Vector3(i*.064,.841,.187),Vector3(i*.476,.901,.047),.019,GOLD)
		rod(Vector3(i*.476,.901,.047),Vector3(i*.521,.822,.032),.015,GOLD)
	for j in 4:
		var n=2+j/2
		for k in n:
			var x=.182*(k-.5*(n-1))
			var p=Vector3(x,-.295+.136*j,.304-.08*absf(x)+.025*j)
			dot(p,.119,RED)
			dot(p+Vector3(0,.023,.009),.104,CREAM if j%2 else GOLD)
			if j%2:dot(p+Vector3(0,.059,.017),.08,VERMILION)
	sphere(Vector3(0,.236,.333),Vector3(.32,.102,.057),CREAM,22,8)
	sphere(Vector3(0,.806,.22),Vector3(.19,.056,.102),GOLD,16,8)
	attach(body)
func init(c,variant):
	form=variant
	cam.free()
	cam=c
	ink.vertex_color_use_as_albedo=true
	ink.vertex_color_is_srgb=true
	ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.cull_mode=BaseMaterial3D.CULL_DISABLED
	body=Node3D.new();add_child(body)
	if form==0:bird()
	else:koi()
	var cloth=MeshInstance3D.new()
	cloth.mesh=fabric
	cloth.material_override=ink
	add_child(cloth)
	for i in 2:ribbon.append([])
func strip(a,b,c,d,col,other):
	fabric.surface_set_color(col)
	for x in [a,b,c]:fabric.surface_add_vertex(x)
	fabric.surface_set_color(other)
	for x in [a,c,d]:fabric.surface_add_vertex(x)
func drape(dt,clock,_origin,speed):
	fabric.clear_surfaces()
	fabric.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 2:
		var spool=ribbon[j]
		var d=j*2.-1.
		var start=body.transform*ribbon_start(d)
		if spool.is_empty():
			for k in 23:spool.append(start+Vector3(d*.014,-.079,.012)*k)
		spool[0]=start
		var w=Vector3.RIGHT*.044
		for k in range(1,23):
			var rest=Vector3(.44*sin(clock*4.25-k*.37+j*.62)+.2*d,-1.,.21*sin(k*.57+clock))
			var step=(spool[k]-spool[k-1]).normalized().lerp(rest.normalized(),1.-exp(-dt*8.1))
			spool[k]=spool[k-1]+step.normalized()*.092
			var a=spool[k-1]
			var b=spool[k]
			var col=GOLD if k%8 in [0,1] else (VERMILION if form==0 else RED)
			var spin=sin(k*.42-clock*5.4)*.89
			var e=Vector3(cos(spin),0,sin(spin))*(.051-.0011*k)
			strip(a-w,a+w,b+e,b-e,col,lit(col,.87))
			w=e
	var anchor=body.transform*Vector3(0,-.146,.433)
	var end=cam.project_position(Vector2(558.,865.),5.)
	var prev=anchor
	var width=Vector3(.008,0,0)
	for n in range(1,26):
		var t=float(n)/25.
		var q=anchor.lerp(end,t)
		q.y-=t*(1.-t)*clampf(1.8-speed*.006,.12,1.8)
		var e=(q-prev).cross(Vector3.BACK).normalized()*.007
		strip(prev-width,prev+width,q+e,q-e,CREAM,CREAM)
		width=e
		prev=q
	fabric.surface_end()
func pose(dt,t,p,velocity,wind):
	body.position=cam.project_position(p,8.27-.17*wind)
	body.rotation=Vector3(-.17+.091*sin(t*2.72),.18*sin(t*2.37)+velocity.x*.00129,-velocity.x*.0027+.117*sin(t*2.53))
	for j in 2:
		var d=2*j-1
		wings[j].rotation.y=d*(.117+.093*sin(t*5.73)+wind*.097)
		wings[j].rotation.z=d*.026*sin(t*4.37)
	drape(dt,t,p,velocity.length())
