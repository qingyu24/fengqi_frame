extends Control
const Book=preload("res://print_book.gd")
const Ink=preload("res://print_ink.gdshader")
const Art=preload("res://print_landscape.gd")
const Seal=preload("res://print_seal.gd")
const PITCH=[-.20,-.10,0.,.10,.20]
var owner_id=-1
var mask:Image
var paper_tex:ImageTexture
var marks:PackedByteArray
var area=0
var plate
var art_view
var seal_layer
var imprint={}
var pen=Vector2.ZERO
var hovering=false
var complete=false
const SWATCH=[Color.BLACK,Color.RED,Color.GREEN,Color.BLUE]
func _init():
	size=Vector2(640,400)
	mouse_filter=MOUSE_FILTER_IGNORE
	art_view=SubViewport.new()
	art_view.size=Vector2i(640,400)
	art_view.disable_3d=true
	art_view.gui_disable_input=true
	art_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(art_view)
	plate=Control.new()
	plate.size=size
	art_view.add_child(plate)
	plate.draw.connect(_art)
	material=ShaderMaterial.new()
	material.shader=Ink
	mask=Image.create_empty(Book.W,Book.H,false,Image.FORMAT_RGB8)
	paper_tex=ImageTexture.create_from_image(mask)
	material.set_shader_parameter("tint_map",paper_tex)
	seal_layer=Control.new()
	seal_layer.size=size
	seal_layer.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(seal_layer)
	seal_layer.draw.connect(_stamp)
func reset(order):
	owner_id=int(order.who)
	plate.queue_redraw()
	art_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	imprint={"item":order.item,"who":owner_id,"day":int(order.day),"gold":int(order.gold),"stamp":0,"turn":2,"x":0,"y":0}
	marks.resize(Book.AREA)
	marks.fill(48)
	if order.has("map"):
		imprint=order.duplicate(true)
		marks=order.map.to_ascii_buffer()
	hovering=false
	import_marks(marks)
	queue_redraw()
func import_marks(seq):
	marks=seq.duplicate()
	area=0
	for j in Book.AREA:
		var v=marks[j]-48
		if v:area+=1
		mask.set_pixel(j%Book.W,j/Book.W,SWATCH[v])
	update_mask()
func dab(a,b,col):
	var length=a.distance_to(b)
	var n=maxi(1,ceili(length/18.))
	for i in n:
		var ctr=a.lerp(b,(i+1.)/n)/8.
		for y in range(maxi(0,int(ctr.y)-6),mini(Book.H,int(ctr.y)+7)):
			for x in range(maxi(0,int(ctr.x)-6),mini(Book.W,int(ctr.x)+7)):
				if Vector2(x+.5,y+.5).distance_squared_to(ctr)>36.:continue
				var p=Book.W*y+x
				if marks[p]==48:area+=1
				marks[p]=col+48
				mask.set_pixel(x,y,SWATCH[col])
	pen=b
	hovering=true
	update_mask()
func update_mask():
	paper_tex.update(mask)
	complete=area>=Book.AREA*.65
	seal_layer.queue_redraw()
func stamp_at(v):
	imprint.x=clampi(roundi(v.x),55,585)
	imprint.y=clampi(roundi(v.y),55,345)
	seal_layer.queue_redraw()
func export_page():
	var r=imprint.duplicate(true)
	r.map=marks.get_string_from_ascii()
	return r
func _draw():
	draw_texture(art_view.get_texture(),Vector2.ZERO)
func _art():
	if owner_id>=0:Art.paint(plate,owner_id,Book.PALETTE)
func _stamp():
	if imprint.get("x",0)>0:
		Seal.paint(seal_layer,imprint.item,Vector2(imprint.x,imprint.y),41.,PITCH[int(imprint.turn)],Book.STAMPS[int(imprint.stamp)],Book.PALETTE[0])
	if hovering:
		seal_layer.draw_circle(pen,47.,Color("fff5db42"),true,-1,true)
		seal_layer.draw_arc(pen,48.,0,TAU,44,Color("16384baa"),1.7,true)
