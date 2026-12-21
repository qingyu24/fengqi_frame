extends RefCounted
# A pin suggests the next stretch of walkable ground. It never writes
# movement or fires an interaction, even when a neighbour walks up to us.
const CLOSE=Rect2(827,25,63,66)
const USE=Rect2(479,25,348,66)
const INK=Color("133e39f6")
const PARCHMENT=Color("fff2ca")
const HONEY=Color("ffcf72")
const SAGE=Color("a5ebcb")
var focus={}
var arrived=false
var node=Vector2.ZERO
var length=0.
var _path=PackedVector2Array()
var _last=Vector2.INF
var _wait=0.

func clear():
	focus={}
	arrived=false
	_path.clear()
	_last=Vector2.INF
	_wait=0.

func pin(b,p):
	if p.is_empty():return false
	b.clear()
	var g=b.game
	g.task=null
	g.cancel_tour()
	g.selected=null
	g.mouse_farming=false
	g.stick.reset()
	g.dst=g.hero.position
	clear()
	focus=p
	update(b,0.)
	if not arrived and not focus.is_empty():
		if g.uses_stick() and p.get("room","")=="oven" and g.story.m==2 and landmark(b)!="":
			g.say("朝摇杆边的金色箭头推   ·   对准后变绿")
		else:g.say("已标记"+p.title+"    ·    沿路走，随时可以绕道")
	return arrived or not focus.is_empty()

func update(b,dt):
	if focus.is_empty():return
	if focus.has("resident") and b.residents.housed==focus.resident:
		b.mark_tea()
		return
	var here=b.xz(b.game.hero.position)
	var dest=b.world_point(focus)
	var was=arrived
	arrived=b.at_point(focus)
	if arrived:
		_last=Vector2.INF
		node=dest
		if not was:
			if focus.has("resident"):b.residents.all[focus.resident].still=5.
			if focus.target=="region":
				b.game.say("到了  ·  "+focus.title)
				clear()
			else:b.game.msg_time=0.
		return
	_wait-=dt
	# A moving person and a shortcut across the meadow can both change
	# the best turn. Keep this independent of the render frame rate.
	if not was and _wait>0. and here.distance_to(node)>.38:return
	if not was and _last==here and not _path.is_empty() and _path[-1].distance_to(dest)<.32:return
	_wait=.24
	_last=here
	_path=b.grid.get_point_path(b.nearest_cell(here),b.nearest_cell(dest))
	if _path.is_empty():
		clear()
		b.game.say("这里看不清路，回到小径再标一次")
		return
	length=here.distance_to(_path[0])
	for i in range(1,_path.size()):length+=_path[i].distance_to(_path[i-1])
	# Aim beyond the next few cells, but never point across a cliff or pond.
	node=dest if _path.size()<2 else _path[1]
	for i in range(mini(22,_path.size()-1),1,-1):
		if b.straight(here,_path[i]):
			node=_path[i]
			break

func caption():
	return focus.title.get_slice(" · ",0) if focus.target=="fish" else focus.title.left(7)

func action(g=null):
	if focus.target.begins_with("sample:"):return "取水"
	if focus.has("resident"):return preload("res://shared_notes.gd").verb(g,focus.resident) if g else "交谈"
	if focus.target.begins_with("get:"):return "采集"
	match focus.target:
		"south_print":return "印画"
		"scent":return "闻一闻"
		"puppy":return "摸摸头"
		"drawer","board","bowls","graft":return "查看"
		"council":return "试摆"
		"watch":return "守夜"
		"chime":return "敲钟"
		"commons":return "轮值"
		"outing":return "歇脚"
		"lamps":return "试灯"
		"model":return "试水"
		"photo":return "查看"
		"pool":return "看潮池"
		"stoop":return "小摊"
		"rain":return "编曲" if focus.stop==3 else "听雨"
		"lunch":return "坐下"
		"boots":return "看看"
		"shells":return "看潮"
		"drip":return "调水"
		"bird_walk":return "看看"
		"bloom":return "采集"
		"loaves":return "看看"
		"door":return "进屋"
		"fish","bank":return "抛竿"
		"cave":return "进洞"
		"river_letter","porch_mail":return "拆信"
		"raft":return "看菜箱"
		"wild","story":return "读信"
		"shop":return "买卖"
		"tea":return "迎客"
		"nightboat":return "登船"
		"site":
			if focus.get("zone")=="B" and g:
				if g.story.get("workshop",{}).has("batch") and not g.story.sites.has("B"):return "看凳板"
				return "看炉"
			if focus.get("zone")=="C":
				return "看记录" if g and int(g.story.sites.get("C",0))>=g.day else "观鸟"
			return "查看"
	return "互动"

func use(b):
	if focus.is_empty() or not arrived or not b.at_point(focus):return false
	var p=focus
	clear()
	b.clear()
	# An explicit action at the destination ends the stick cooldown.
	b.passing=0.
	b.game.dst=b.game.hero.position
	if p.target=="bank":
		var here=b.xz(b.game.hero.position)
		var ctx=p.context
		var live=b.coast.context(here,ctx.landing)
		live.name=ctx.name
		live.spot=ctx.spot
		live.water=ctx.water
		return b.coast.cast(b,live)
	b.activate(p)
	return true

func hit(p):
	if CLOSE.has_point(p):return 35
	if USE.has_point(p):return 53 if p.x<706 else (34 if arrived else 36)
	return -1

func _chevron(u,center,dir,r,fill):
	var left=dir.orthogonal()
	var points=PackedVector2Array([center+dir*r,center+left*r*.88-dir*r*.67,center-dir*r*.23,center-left*r*.88-dir*r*.67])
	u.draw_colored_polygon(points,fill)
	points.append(points[0])
	u.draw_polyline(points,INK,1.8,true)

func bearing(b):
	var g=b.game
	var center=g.cam.label_at(g.hero.position)
	var dir=(g.cam.label_at(b.flat(node))-center).normalized()
	if dir.length_squared()<.5:dir=Vector2.UP
	return dir

func arrow_at(b,here,dir):
	var reach=lerpf(1.68,3.48,maxf(-dir.y,0.))
	return b.flat(here.move_toward(node,reach+.055*sin(b.game.t*3.)))+Vector3.UP*.09

# The ground arrow is camera-projected. The rim points along the actual
# input axis, so projection and slope cannot make a thumb miss a bend.
func thumb_direction(b):
	if arrived or focus.is_empty() or not b.route.is_empty():return Vector2.ZERO
	var g=b.game
	return (node-b.xz(g.hero.position)).normalized().rotated(g.move_angle())

func compass(b,u):
	var d=thumb_direction(b)
	if d.is_zero_approx():return
	var s=b.game.stick
	var c=s.center
	# Aim inward from the rim when the floating pad is near the screen edge.
	var radius=109.
	var tip=c+d*radius
	if not Rect2(19,19,1242,762).has_point(tip):
		radius=74.
		tip=c+d*radius
		if not Rect2(18,18,1244,764).has_point(tip):return
	var a=d.angle()
	var aligned=s.axis.length()>.18 and s.axis.normalized().dot(d)>.965
	var color=SAGE if aligned else HONEY
	u.draw_arc(c,radius-6.,a-.32,a+.32,16,INK,11.,true)
	u.draw_arc(c,radius-6.,a-.32,a+.32,16,color,5.,true)
	u.dot(tip.x,tip.y,18,INK)
	u.dot(tip.x,tip.y,15,color)
	_chevron(u,tip,d,10.,INK)

func landmark(b):
	if focus.get("room","")!="oven":return ""
	var p=b.xz(b.game.hero.position)
	# Keep the hints local to the western approach. A detour via other
	# districts should never tell a player to turn back to the farm.
	if p.y< -5.5 or p.y>4.8 or p.x< -5.5 or p.x>23.:return ""
	if p.x<6.:
		if node.x>p.x and node.x<=11.4:return "往东上木桥"
	elif p.x<11.32:
		if absf(p.y+1.25)<1.53:return "过桥找邮筒"
	elif p.x<17.6:
		if node.x>p.x:return "经过红邮筒"
	elif length>3.1:return "找面包招牌"
	return ""

func draw(b,u):
	var g=b.game
	var here=b.xz(g.hero.position)
	var feel=b.world_point(focus)
	var dir=bearing(b)
	var wave=sin(g.t*3.)
	if not arrived and here.distance_to(feel)>1.75:
		var tip=arrow_at(b,here,dir)
		var pin=g.cam.label_at(tip)
		# Follow the same clear segment as the arrow, even after a detour.
		var origin=b.xz(tip)
		var ahead=origin.distance_to(node)
		for i in range(1,5):
			var gap=i*.76
			if gap>ahead:break
			var next=g.cam.label_at(b.flat(origin.move_toward(node,gap))+Vector3.UP*.09)
			if not Rect2(130,183,980,433).has_point(next) or b.clear_sight.has_point(next):break
			u.dot(next.x,next.y,6.-i*.55,INK)
			u.dot(next.x,next.y,4.5-i*.55,HONEY if i==1+int(g.t*3.)%4 else PARCHMENT)
		if Rect2(130,183,980,433).has_point(pin) and not b.clear_sight.has_point(pin):
			_chevron(u,pin,dir,13.,HONEY)
			_chevron(u,pin+dir*18.,dir,11.,PARCHMENT)
	if here.distance_to(feel)<6.2:
		var pin=g.cam.label_at(b.flat(feel)+Vector3.UP*.08)
		if Rect2(53,151,1174,502).has_point(pin):
			u.draw_set_transform(pin,0.,Vector2(1.,.58))
			u.draw_arc(Vector2.ZERO,29.+wave*2.,0.,TAU,32,INK,7.,true)
			u.draw_arc(Vector2.ZERO,29.+wave*2.,0.,TAU,32,SAGE if arrived else HONEY,4.,true)
			u.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
	u.pill(477,25,413,66,INK,23,SAGE if arrived else HONEY)
	u.dot(514,58,23,SAGE if arrived else PARCHMENT)
	if arrived:
		u.stroke(504,58,511,65,4,INK)
		u.stroke(511,65,524,50,4,INK)
	else:_chevron(u,Vector2(514,58),dir,16.,Color("c26537"))
	var detail=""
	if focus.has("resident"):detail=preload("res://duty_board.gd").place(b,focus.resident)
	elif focus.target=="door":detail=preload("res://duty_board.gd").status(b,focus.room)
	if detail!="" and caption().length()<=6:
		u.text(549,53,caption(),20,PARCHMENT,false,0)
		u.text(549,78,detail.left(8),16,SAGE,false,0)
	else:u.text(549,66,caption(),21,PARCHMENT,false,0)
	u.stroke(694,55,699,60,2.,HONEY)
	u.stroke(699,60,704,55,2.,HONEY)
	if arrived:
		u.pill(714,33,111,50,SAGE,17)
		u.text(769,65,action(g),21,INK)
	elif focus.target=="door" or focus.has("resident") or (focus.target=="site" and focus.get("zone") in ["B","C"]):
		u.text(767,54,str(ceili(length))+" 米",20,HONEY)
		var clue=landmark(b)
		u.text(767,77,clue if clue!="" else "到达后"+action(g),17 if clue!="" else 16,PARCHMENT)
	else:u.text(765,66,str(ceili(length))+" 米",21,HONEY)
	u.stroke(849,49,866,66,3,PARCHMENT)
	u.stroke(849,66,866,49,3,PARCHMENT)
