extends Control
var b
var g
var zones={}
var pressed=""
var finger=-2
var live=true
func _card(x,y,w,h,fill,rounding=16,outline=Color.TRANSPARENT,edge=1):
	var s=StyleBoxFlat.new()
	s.bg_color=fill
	s.set_corner_radius_all(rounding)
	if outline.a>0:
		s.set_border_width_all(edge)
		s.border_color=outline
	draw_style_box(s,Rect2(x,y,w,h))

func _text(x,y,w,string,px,col=INK,center=false,heavy=false):
	var fs=int(px)
	var s=str(string)
	while fs>13 and FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>w:fs-=1
	var anchor=Vector2(x,y+fs*.353)
	var align=HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	if heavy:draw_string_outline(FONT,anchor,s,align,w,fs,1,col)
	draw_string(FONT,anchor,s,align,w,fs,col)

func _dot(x,y,r,col):
	draw_circle(Vector2(x,y),r,col,true,-1,true)

func _stroke(x,y,z,w,thick,col):
	draw_line(Vector2(x,y),Vector2(z,w),col,thick,true)
	_dot(x,y,thick*.5,col)
	_dot(z,w,thick*.5,col)

func _shape(points,col):
	var pts=PackedVector2Array()
	for i in range(0,points.size(),2):pts.append(Vector2(points[i],points[i+1]))
	draw_colored_polygon(pts,col)

func _coin(x,y,r):
	_dot(x,y+1.5,r,Color("af5f27"))
	_dot(x,y,r,Color("ed9e26"))
	_dot(x,y,r*.78,COIN)
	_card(x-r*.27,y-r*.27,r*.54,r*.54,Color("c67a26"),2)
	_dot(x-r*.45,y-r*.48,r*.16,PALE)

func _leaf(x,y,angle,sz,col):
	var a=Vector2(x,y)
	var d=Vector2(cos(angle),sin(angle))*sz
	var h=d.orthogonal()*.32
	var pts=PackedVector2Array()
	for i in 13:
		var t=i/12.
		pts.append(a+d*t+h*sin(PI*t))
	for j in range(11,0,-1):
		var t=j/12.
		pts.append(a+d*t-h*sin(PI*t))
	draw_colored_polygon(pts,col)
	draw_line(a,a+d*.65,Color("336a39"),1.5,true)

func _spark(x,y):
	_shape([x,y-6,x+1.55,y-1.45,x+6,y,x+1.55,y+1.45,x,y+6,x-1.55,y+1.45,x-6,y,x-1.55,y-1.45],Color.WHITE)


func dispose():
	live=false
	set_process_input(false)
	set_process(false)
	hide()

func hit(at):
	for key in zones:
		if zones[key].has_point(at):return key
	return ""

func act(_key):
	pass

func back():
	b.close()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		finger=-2
		pressed=""
		queue_redraw()

func _input(e):
	if not live or not is_visible_in_tree():return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if e.pressed and not e.echo and e.keycode==KEY_ESCAPE:back()
		return
	if not (e is InputEventMouseButton or e is InputEventScreenTouch):return
	get_viewport().set_input_as_handled()
	if e.device==InputEvent.DEVICE_ID_EMULATION:return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
	var id=-1 if e is InputEventMouseButton else e.index
	var key=hit(get_global_transform_with_canvas().affine_inverse()*e.position)
	if e.pressed:
		if finger!=-2:return
		finger=id
		pressed=key
	elif id==finger:
		var click=not e.canceled and key!="" and pressed==key
		finger=-2
		pressed=""
		if click:
			g.sounds.play("plucked",-25.,1.04)
			act(key)
	queue_redraw()
const FONT=preload("res://NotoFarm.ttf")
const INK=Color("293c34")
const PALE=Color("fffcef")
const COIN=Color("ffd66d")
