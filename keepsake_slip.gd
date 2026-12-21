extends Control

const F=preload("res://NotoFarm.ttf")
const GREEN=Color("22564b")
const OCHRE=Color("ab572e")
const NAVY=Color("245065")
const INK=Color("503c2b")
const PAPER=Color("fff2cb")
var rubbing=false
var passenger=""

func place(b,brass):
	rubbing=brass
	passenger=b.game.profile.name
	b.root.add_child(self)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(352,189)
	pivot_offset=size*.5
	position=Vector2(72,156)
	rotation=-.16
	modulate.a=0.
	var t=create_tween().set_parallel()
	t.tween_property(self,"position:y",118.,.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(self,"rotation",-.057,.4)
	t.tween_property(self,"modulate:a",1.,.27)

func word(x,y,text,sz,col):
	draw_string(F,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

func _draw():
	var ink=GREEN if rubbing else NAVY
	draw_rect(Rect2(2,7,354,190),Color("241d1655"))
	draw_rect(Rect2(0,0,352,189),PAPER)
	draw_rect(Rect2(7,7,338,175),ink,false,2.)
	draw_rect(Rect2(11,11,330,167),ink,false,1.)
	if rubbing:
		var c=Vector2(94,94)
		for r in [67,62,59]:draw_arc(c,r,0.,TAU,56,Color(INK,.82),2.,true)
		draw_circle(c+Vector2(0,-45),6,INK,false,3.,true)
		word(64,121,"七",62,INK)
		for j in 112:
			var pt=c+Vector2.from_angle(j*2.399)*sqrt(float(j)/112.)*66.
			draw_line(pt,pt+Vector2(3.+j%8,-1.5),Color(INK,.19),1.)
		word(183,55,"枝牌拓印",23,ink)
		draw_line(Vector2(181,69),Vector2(318,69),ink,1.)
		word(183,106,"背刻   下湾",23,OCHRE)
		word(183,146,"钉孔离底两寸",19,INK)
		return
	for j in 14:draw_line(Vector2(263,16+11*j),Vector2(263,21+11*j),ink,1.5)
	draw_rect(Rect2(12,12,249,43),ink)
	word(26,42,"风栖湾    /    渡船客票",21,PAPER)
	word(25,92,passenger.left(8),23,INK)
	word(25,128,"归期",18,ink)
	draw_line(Vector2(81,130),Vector2(237,130),OCHRE,1.5)
	for i in 3:
		var pts=PackedVector2Array()
		for j in 79:pts.append(Vector2(24+j*2.87,147+7*i+2*sin(j*.56)))
		draw_polyline(pts,Color(NAVY,.75),1.5,true)
	draw_circle(Vector2(304,63),27,OCHRE,false,2.,true)
	draw_colored_polygon(PackedVector2Array([Vector2(300,43),Vector2(300,66),Vector2(285,66)]),OCHRE)
	draw_colored_polygon(PackedVector2Array([Vector2(305,49),Vector2(305,66),Vector2(320,66)]),OCHRE)
	draw_line(Vector2(285,72),Vector2(322,72),OCHRE,4.)
	word(282,123,"单程",20,ink)
	word(282,153,"壹人",20,ink)
