extends RefCounted
const Clay=preload("res://hearth_prop.gd")
const Meal=preload("res://skillet_rules.gd")
var mesh
var item=""
var bob=0.
var tilt=0.
var velocity=0.
var shown=false
func make(g,id,parent=null):
	if is_instance_valid(mesh):mesh.queue_free()
	var m=Clay.new(g.compact or g.light_mode)
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.metallic_specular=.15
	mat.roughness=.86
	item=id
	var swatch=["d25329","d34140","c54a2d","ec8225","df7824","b45a30","22889a","54843c","f08e2f","398785"][Meal.Goods.IDS.find(id)]
	m.slab(Vector3(0,-.265,0),.344,.25,.272,.022,"f3b759")
	m.slab(Vector3(0,-.395,0),.352,.258,.035,.024,"b05e36")
	m.slab(Vector3(0,-.157,0),.358,.264,.073,.024,"ffe2a3")
	m.slab(Vector3(0,-.109,0),.299,.199,.056,.022,"da8138")
	m.block(Vector3(0,-.25,.0),Vector3(.059,.32,.275),"297469")
	for sign_x in [-1,1]:
		m.block(Vector3(.174*sign_x,-.276,.0),Vector3(.012,.225,.042),"e67d34")
		var end=Vector3(.119*sign_x,-.133,-.075)
		for j in 10:
			var t=(j+1.)/10.
			var p=Vector3(sign_x*(.119-.113*sin(t*PI)),-.133+.163*sin(t*PI),-.075+.168*t)
			m.tube(end,p,.015,"785031",1.,7)
			end=p
		m.pod(Vector3(0,-.258,.145*sign_x),Vector3(.093,.093,.02),"fff0b4")
		m.pod(Vector3(0,-.258,.162*sign_x),Vector3(.080,.080,.018),swatch)
		for k in 3:
			m.pod(Vector3(0,-.288+k*.028,.182*sign_x),Vector3(.041,.009,.007),"ffedaa",Vector3(0,0,.34))
	mesh=m.bake(parent if parent else g.body,mat)
	mesh.name="PackedFlatbread"
func hide():
	if is_instance_valid(mesh):mesh.hide()
	shown=false
func follow(g,dt,t,walk,handing=false,showing=false):
	var parcel=Meal.parcel(g)
	if parcel.is_empty() or handing or g.busy>0. or g.hoe.visible or g.can.visible:
		hide()
		return
	if not is_instance_valid(mesh) or item!=parcel.item:make(g,parcel.item)
	mesh.show()
	shown=true
	var arm=g.arms[1]
	var wave=sin(g.stride)*walk
	g._pose(arm[0],-.33-wave*.19,-.12,.62+.033*sin(t*2.))
	g._pose(arm[1],-.38+.054*wave)
	if showing:
		g._pose(arm[0],-1.14,-.03,.33)
		g._pose(arm[1],-1.09+.024*sin(t*2.7))
	g._pose(arm[2],.11)
	var hand=g.pilot.transform*g.pilot.get_bone_global_pose(arm[2])
	mesh.position=hand*Vector3(0,-.024,.031)
	var dt_safe=minf(dt,.058)
	velocity+=(-tilt*47.-velocity*5.5+wave*25.)*dt_safe
	tilt=clampf(tilt+velocity*dt_safe,-.31,.31)
	bob=lerpf(bob,walk,dt_safe*6.)
	mesh.rotation=Vector3(tilt,.30+.113*wave,.054*sin(2.1*t)+bob*.045)

func offer(g,a,t,free_hands):
	var saved=Meal.wrapped(g,a.index)
	if saved.is_empty() or free_hands:
		hide()
		return
	if not is_instance_valid(mesh):make(g,saved.item,a)
	mesh.show()
	var joints=a.arms[0]
	a._rotate(joints[0],-1.18,.08,-.39)
	a._rotate(joints[1],-1.02+.047*cos(t*2.7))
	a._rotate(joints[2],.09)
	mesh.position=a.rig.transform*a.rig.get_bone_global_pose(joints[2])*Vector3(0,-.016,.042)
	mesh.rotation=Vector3(.04*sin(t*4.),-.37,-.05)
func clear():
	if is_instance_valid(mesh):
		mesh.hide()
		mesh.queue_free()
	mesh=null
