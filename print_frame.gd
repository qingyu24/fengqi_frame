extends RefCounted
const Paper=preload("res://print_paper.gd")
var viewport
var picture
var mesh
func mount(h,page):
	var a=h.group(h,Vector3(3.61,2.23,-3.52))
	h.box(a,0,0,0,2.43,1.58,.14,h.WALNUT)
	h.box(a,0,0,.078,2.31,1.47,.04,h.HONEY)
	h.box(a,0,0,.105,2.25,1.42,.04,"fff0d1")
	h.box(a,0,0,.126,2.09,1.31,.015,h.WALNUT)
	for j in [-1,1]:
		h.ball(a,j*1.156,0,.108,.061,.061,.047,"f4bc5a")
	h.batch(a)
	viewport=SubViewport.new()
	viewport.size=Vector2i(640,400)
	viewport.disable_3d=true
	viewport.gui_disable_input=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	h.add_child(viewport)
	picture=Paper.new()
	viewport.add_child(picture)
	picture.reset(page)
	var surface=QuadMesh.new()
	surface.size=Vector2(2.062,1.289)
	mesh=MeshInstance3D.new()
	mesh.mesh=surface
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture=viewport.get_texture()
	mesh.material_override=mat
	h.add_child(mesh)
	mesh.position=Vector3(3.61,2.23,-3.376)
func change(page):
	picture.reset(page)
	viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
