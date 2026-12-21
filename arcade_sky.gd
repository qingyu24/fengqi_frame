extends Control
func _ready():
	show_behind_parent=true
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(1280,800)
func disc(x,y,r,c):
	draw_circle(Vector2(x,y),r,Color(c),true,-1.,true)
func polygon(a,c):
	draw_colored_polygon(PackedVector2Array(a),Color(c))
func _draw():
	for i in 90:
		draw_rect(Rect2(0,i*8,1280,8),Color("5abac4").lerp(Color("ffefb6"),float(i)/72.))
	disc(968,118,109,"fffbcb33")
	disc(968,118,81,"fffbcb55")
	disc(968,118,63,"fffbd3")
	for p in [Vector2(28,192),Vector2(195,142),Vector2(400,220),Vector2(870,200),Vector2(1170,164),Vector2(1300,202)]:
		for k in 6:
			disc(p.x-110+k*36,p.y-9*sin(k*1.31),36+18*sin(k*.68),"fffbdf")
		draw_line(p+Vector2(-124,41),p+Vector2(89,41),Color("fffbdf"),13)
	for i in 7:
		disc(i*240,692-110*sin(i*1.5),277,"79b9a1")
	for i in 13:
		disc(i*137-120,663+61*sin(i),180,"449679")
	draw_rect(Rect2(0,573,1280,230),Color("2d928a"))
	for i in 120:
		var a=Vector2((i*73)%1280,585+(i*89)%218)
		draw_line(a,a+Vector2(10+i%40,0),Color("fff5c455"),3)
	for side in [-1,1]:
		var point=Vector2(640+side*700,-8)
		for i in 12:
			var dest=Vector2(640+side*(650-i*47),-28+125*sin((i+1)*.26))
			draw_line(point,dest,Color("785137"),3,true)
			var u=point.lerp(dest,.5)
			polygon([point.lerp(dest,.1),point.lerp(dest,.9),u+Vector2(-6,42)],["e36649","fff0c2","ffb64d","2a9883"][i%4])
			disc(point.x,point.y,7,"ffffca")
			point=dest
		for j in 11:
			var x=640+side*(655-j*20)
			var y=672+sin(j*21.)*44+j*8
			disc(x,y+32,62,"15554c")
			disc(x,y+41,56,"287457")
			disc(x,y,5,"ffd88e")
			disc(x+15,y+22,8,"ffeecc")
			disc(x+15,y+22,4,"ffb541")
