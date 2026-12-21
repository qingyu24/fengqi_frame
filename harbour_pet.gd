extends "res://conversation_page.gd"
const SEA=Color("126458")
const HONEY=Color("ffcf76")
var dog
var port
var walk
var touches=0
var t=0.
var failure=false
var tilt=0.
var drag_start=Vector2.ZERO
var distance=0.

func start(book):
	g=book.game
	b=book
	walk=g.bay.pup
	size=Vector2(1280,800)
	zones.close=Rect2(989,128,144,66)
	zones.pet=Rect2(166,182,454,445)
	port=SubViewport.new()
	port.size=Vector2i(480,480)
	port.own_world_3d=true
	port.transparent_bg=true
	port.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	port.msaa_3d=Viewport.MSAA_DISABLED if g.compact else Viewport.MSAA_2X
	add_child(port)
	var cam=Camera3D.new()
	port.add_child(cam)
	cam.fov=27.
	cam.position=Vector3(.91,1.22,2.99)
	cam.look_at(Vector3(0,.59,.05))
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ffefda")
	env.ambient_light_energy=.91
	cam.environment=env
	var sun=DirectionalLight3D.new()
	port.add_child(sun)
	sun.rotation_degrees=Vector3(-43,-26,0)
	sun.light_energy=1.09
	dog=walk.Pup.new()
	port.add_child(dog)
	dog.build(g.compact)
	dog.rotation.y=-.13
	refresh()

func refresh():
	if walk.bond(g)==3:
		zones.travel=Rect2(691,554,398,74)
		if walk.follows(g) and not walk.collected(g):
			zones.seek=Rect2(691,453,398,78)
			zones.travel=Rect2(691,548,398,74)
		else:zones.erase("seek")
	queue_redraw()

func _process(dt):
	t+=dt
	tilt=move_toward(tilt,0.,dt*.9)
	dog.pose(dt,0.,.25+tilt)
	queue_redraw()

func act(key):
	if not live or not zones.has(key):return
	if key=="close":back();return
	failure=false
	if key=="seek":
		if walk.scent(g.bay):
			failure=not walk.dig(g.bay)
			if not failure:
				dog.cheer=1.5
				g.sounds.play("ding",-14.,1.17)
			refresh()
		else:
			back()
			walk.search(g.bay)
		return
	if key=="travel":
		failure=not walk.change(g.bay,true)
		if not failure:back()
		return
	dog.cheer=1.
	g.sounds.play("plucked",-17.,1.12+.13*touches)
	if not walk.greeted(g):
		touches+=1
		if touches>=3:
			failure=not walk.change(g.bay)
			if failure:touches=2
			else:g.sounds.play("ding",-15.,1.21)
	refresh()

func _input(e):
	if not live:return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_SPACE,KEY_ENTER]:
		get_viewport().set_input_as_handled()
		act("pet")
		return
	if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed and finger==-2:
		drag_start=get_global_transform_with_canvas().affine_inverse()*e.position
		distance=0.
	if pressed=="pet" and ((e is InputEventScreenDrag and finger==e.index) or (e is InputEventMouseMotion and finger==-1)):
		get_viewport().set_input_as_handled()
		var p=get_global_transform_with_canvas().affine_inverse()*e.position
		if zones.pet.has_point(p):
			distance+=minf(100.,p.distance_to(drag_start))
			tilt=clampf((p.x-390.)*.002,-.32,.32)
			dog.cheer=.72
		drag_start=p
		return
	var extra=pressed=="pet" and (e is InputEventScreenTouch or e is InputEventMouseButton) and not e.pressed and not e.canceled and zones.pet.has_point(get_global_transform_with_canvas().affine_inverse()*e.position)
	super._input(e)
	if extra and finger==-2:
		for j in mini(2,int(distance/125.)):
			if not failure and not walk.greeted(g):act("pet")

func _draw():
	if not live:return
	var n=walk.bond(g)
	var met=walk.greeted(g)
	_card(112,102,1056,603,Color("613725"),41)
	_card(112,91,1056,600,Color("fff1d5"),41,HONEY,4)
	_card(139,119,503,541,Color("bde1d6"),32)
	_dot(252,231,65,Color("ffedaf"))
	for j in 4:
		var x=179+j*122
		_card(x,355+17*sin(t*.9+j),79,9,Color("e5f7e8"),5)
	_card(139,486,503,174,Color("efbd73"),32)
	for j in 4:_stroke(157,503+j*42,621,503+j*42,3,Color("c88952"))
	_card(234,536,309,61,Color("84564263"),30)
	draw_texture_rect(port.get_texture(),Rect2(149,139,480,480),false)
	if dog.cheer>.1:
		for j in 3:
			var x=244+j*149
			var y=180+23*sin(t*4+j)
			_dot(x-7,y,10,Color("e25b44"))
			_dot(x+7,y,10,Color("e25b44"))
			_shape([x-16,y+4,x+16,y+4,x,y+22],Color("e25b44"))
	_text(176,629,425,"摸摸头    ·    滑动或轻点",22,INK,true,true)
	_card(989,128,144,66,Color("e9d6ac"),27)
	_text(989,161,144,"回去  ×",22,INK,true,true)
	_text(687,160,280,"散步日记   /   第 %d 天"%g.day if n==3 else "晨班船   /   "+walk.NAMES[walk.stop(g)],22,SEA,false,true)
	_text(686,245,449,["船尾的小狗","还记得我吗？","一路闻着面包香","小麦"][n],39,INK,false,true)
	var lines=[
		["它鼻尖还沾着面包屑。","你伸出手，它歪了歪头。"],
		["它把下巴搁在你手里。","下回去烤炉街，留意面包房门口。"],
		["它在路口停下，朝农场看了两次。","明天，去农舍前看看吧。"],
		["你喊了声「小麦」，它跑了过来。","以后出门，它也能跟你一起走。"]][n]
	if not met and n==1:lines=["面包还没出炉，它已经等在这里了。","听到你的脚步，它竖起耳朵。"]
	if not met and n==2:lines=["小狗沿着你的脚印找到了这里。","叫它小麦怎么样？"]
	if n==3 and not met:lines=["门一响，小麦就醒了。","它在等你一起出门。"]
	var row=walk.find_of(g)
	if n==3 and walk.collected(g):lines=[row[4],row[5]]
	elif zones.has("seek") and walk.scent(g.bay):lines=["小麦停下来，低头嗅了嗅。","爪子底下好像藏着什么。"]
	elif n==3 and not walk.follows(g):lines=["小麦在门前打了个哈欠。","今天要一起出门吗？"]
	for j in 2:_text(688,322+j*44,441,lines[j],23,INK)
	if n==3:
		if zones.has("seek"):
			_card(691,453,398,78,SEA,30)
			_text(691,492,398,"看看爪子下面" if walk.scent(g.bay) else "去"+row[0]+"寻宝",25,PALE,true,true)
		elif walk.collected(g):_text(688,481,433,"今天找到   ·   "+row[3]+" ×1",25,SEA,false,true)
		else:_text(688,481,433,"今天的气味来自"+row[0],23,SEA)
		_card(691,zones.travel.position.y,398,74,HONEY,28)
		_text(691,zones.travel.get_center().y,398,"让小麦回农舍" if walk.follows(g) else "带小麦散步",25,INK,true,true)
	else:
		for j in 3:_card(690+j*134,433,118,14,HONEY if j<(3 if met else touches) else Color("d9d5ba"),7)
		_text(688,485,433,"今天已经摸过头了   ·   相识 %d / 3 天"%n if met else "摸摸头    %d / 3"%touches,22,SEA,false,true)
		_text(686,581,450,"明天见" if met else "轻点三次，或来回摸一摸。",23,SEA)
	if failure:_text(675,655,467,"保存失败，再试一次。",19,Color("ab472d"))

func back():
	dispose()
	b.close()
