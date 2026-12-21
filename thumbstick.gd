extends RefCounted
# Distances in the shared 1280 x 800 canvas. Only the owning finger can steer.
const CENTER=Vector2(144,592)
const TRAVEL=63.
const DEAD=10.
const FREE=-2
const MOUSE=-1
var edge=Vector2.ZERO
var center=CENTER
var floating=false
var home=CENTER
var owner=FREE
var axis=Vector2.ZERO
var offset=Vector2.ZERO

func reset():
	if floating and owner!=FREE:center=home
	owner=FREE
	axis=Vector2.ZERO
	offset=Vector2.ZERO

func _steer(at):
	offset=(at-center).limit_length(TRAVEL)
	var amount=clampf((offset.length()-DEAD)/(TRAVEL-DEAD),0.,1.)
	axis=offset.normalized()*amount

func consume(event):
	var press=event is InputEventScreenTouch
	var drag=event is InputEventScreenDrag
	var index=MOUSE
	if press or drag:
		index=event.index
	elif event is InputEventMouse and event.device!=InputEvent.DEVICE_ID_EMULATION:
		press=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT
		drag=event is InputEventMouseMotion
		if not press and not drag:return false
	else:return false
	if press and event.pressed and not event.canceled:
		if owner!=FREE:return floating and Rect2(10,503,275,199).has_point(event.position+edge)
		if floating:
			# Keep the quick actions above and below the pad available.
			if not Rect2(10,503,275,199).has_point(event.position+edge) and event.position.distance_to(center)>94:return false
			home=center
			center=event.position
		elif event.position.distance_to(center)>104:return false
		owner=index
	elif owner!=index:return false
	if press and (not event.pressed or event.canceled):
		reset()
	elif drag and index==MOUSE and not event.button_mask&MOUSE_BUTTON_MASK_LEFT:
		reset()
	else:_steer(event.position)
	return true

func paint(canvas):
	var held=owner!=FREE
	var cream=Color("fff5d6")
	var mint=Color("9bf2cc")
	var ink=Color("174f45")
	var head=center+offset
	canvas.draw_circle(center+Vector2(0,4),96,Color("102d293c"),true,-1,true)
	canvas.draw_circle(center,95,Color("10362fcc" if held else "10362f82"),true,-1,true)
	canvas.draw_arc(center,94,0,TAU,72,Color(cream,.94 if held else .66),3,true)
	canvas.draw_arc(center,61,0,TAU,52,Color(mint,.26),2,true)
	for i in 4:
		var d=Vector2.UP.rotated(i*PI*.5)
		var rim=center+d*80
		var tangent=d.orthogonal()*10
		var lit=axis.dot(d)>.24
		canvas.draw_polyline(PackedVector2Array([rim-d*7+tangent,rim,rim-d*7-tangent]),mint if lit else Color(cream,.78),5,true)
	if not axis.is_zero_approx():
		var angle=axis.angle()
		canvas.draw_arc(center,94,angle-.55,angle+.55,18,mint,6,true)
		canvas.draw_line(center,head,Color(mint,.21),17,true)
	canvas.draw_circle(head+Vector2(0,4),36,Color("0b2b285f"),true,-1,true)
	canvas.draw_circle(head,35,Color("f6dc99" if held else "fff2cfeb"),true,-1,true)
	canvas.draw_circle(head,30,Color("227964" if held else "306957"),true,-1,true)
	# Sprout emblem.
	canvas.draw_line(head+Vector2(-2,13),head+Vector2(2,-1),cream,3,true)
	for sign_x in [-1.,1.]:
		var root=head+Vector2(0,3 if sign_x<0 else -2)
		var leaf=PackedVector2Array()
		for i in 18:
			var a=i*TAU/18.
			leaf.append(root+Vector2(sign_x*(9+10*cos(a)),-6-6*cos(a)+6.6*sin(a)))
		canvas.draw_colored_polygon(leaf,cream if sign_x>0 else mint)
