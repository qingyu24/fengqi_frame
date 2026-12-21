extends Control
const T=preload("res://tide_exchange.gd")
const F=preload("res://NotoFarm.ttf")
const INK=Color("123e40f5")
const SAND=Color("fff6d9")
const SUN=Color("ffcf71")
const SKY=Color("9eefd5")
const EXIT=Rect2(1090,29,155,67)
const YES=Rect2(863,666,295,84)
const RESET=Rect2(36,697,155,68)
const UNDO=Rect2(1081,697,163,68)
var g
var shore
var m=T.new()
var street=false
var t=0.
var swapping=-1.
var shy=-1
var saved=false
var note=""
var note_time=0.
var finger_id=-1
var pressed=""
var aimed=Vector2.INF
var path=[]
var last=Vector2.INF
var muted_actors=[]
var origin
var dest
var lamp
var was_blur=0.
var ended=false
var ping=-1.
var pulse=0.
var wave
var last_tint=0

func start(game,is_street):
	g=game
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(1280,800)
	street=is_street
	shore=g.bay.shells
	g.bank_out.clear()
	if not street:
		m.setup(g)
		shore.arrange(g,m)
		wave=preload("res://shore_sound.gd").new()
		add_child(wave)
		wave.start(g.sounds)
	var weather=g.get_node_or_null("GardenWeather")
	if weather and weather.visible:
		muted_actors.append(weather)
		weather.hide()
	for node in [g.hero]+g.bay.residents.all.map(func(n):return n.actor):
		if is_instance_valid(node) and node.visible and (node==g.hero or street):
			node.hide()
			muted_actors.append(node)
	origin=g.cam.transform
	was_blur=g.attributes.dof_blur_amount
	g.attributes.dof_blur_amount=.0
	var pitch=.336 if street else .854
	var target=T.BOOTS+Vector3(.07,.353,.239) if street else T.ISLET+Vector3(0.,.0,.025)
	var offset=Vector3(-.23 if street else 0.,sin(pitch),cos(pitch))*(3.83 if street else 10.08)
	dest=Transform3D(Basis.looking_at(-offset.normalized()),target+offset)
	lamp=OmniLight3D.new()
	g.add_child(lamp)
	lamp.position=target+Vector3(-.8,2. if street else 3.6,1.)
	lamp.light_color=Color("ffe1a4" if street else "c3f4ff")
	lamp.omni_range=4.4 if street else 7.4
	lamp.light_energy=(.65 if street else .44)+smoothstep(15.,20.,g.clock)*3.
	g.sounds.play("plucked",-15.,1.5 if street else 1.)
	queue_redraw()

func leave(take=false):
	if ended:return
	if take and not T.adopt(g):
		hint("没能存好。它还在炉边，稍后再试。")
		return
	ended=true
	set_process_input(false)
	set_process(false)
	for n in muted_actors:
		if is_instance_valid(n):n.show()
	if wave:wave.finish()
	lamp.queue_free()
	g.cam.transform=origin
	g.attributes.dof_blur_amount=was_blur
	g.book.active=null
	g.book.close()
	if not street:
		shore.seen=""
	shore.step(g.bay,.001,g.bay.xz(g.hero.position))
	if take:shore.pin(g.bay)
	elif not street and m.stage<3:g.say("换好的壳都留着。背包里可以再指路。")

func hint(msg,secs=3.):
	note=msg
	note_time=secs

func project(p:Vector2,height=.0):
	return g.cam.label_at(T.ISLET+Vector3(p.x,.02+height,p.y))

func ground(p):
	var v=Plane(Vector3.UP,T.HEIGHT).intersects_ray(g.cam.ray_start(p),g.cam.ray_direction(p))
	if v==null:return Vector2.INF
	return Vector2(v.x-T.ISLET.x,v.z-T.ISLET.z)

func goal_pos():
	return T.HOMES[m.layout][m.stage]

func target(p):
	var best=76.
	var out=ground(p)
	for j in 3:
		var c=T.HOMES[m.layout][j]
		var delta=project(c,.256*T.BODY[j]).distance_to(p)
		if delta<best:
			best=delta
			out=c
	return out

func zone(p):
	if EXIT.has_point(p):return "exit"
	if t<.43:return ""
	if street:return "take" if YES.has_point(p) else ""
	if m.stage==3:return "exit" if YES.has_point(p) else ""
	if m.moving or swapping>=0.:return ""
	if RESET.has_point(p):return "reset"
	if UNDO.has_point(p) and last.is_finite():return "undo"
	if Rect2(0,98,1280,578).has_point(p):return "sand"
	return ""

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:cancel()

func cancel():
	finger_id=-1
	pressed=""
	aimed=Vector2.INF
	path.clear()

func aim(p):
	aimed=target(p)
	path=m.preview(aimed)

func _input(e):
	if ended or not g:return
	if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		leave()
		return
	if e.device==InputEvent.DEVICE_ID_EMULATION:return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
	if not (e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventMouseMotion or e is InputEventScreenDrag):return
	var finger=e.index if e is InputEventScreenTouch or e is InputEventScreenDrag else -2
	var p=e.position
	get_viewport().set_input_as_handled()
	if e is InputEventScreenDrag or e is InputEventMouseMotion:
		if finger==finger_id and pressed=="sand":aim(p)
	elif e.pressed:
		if finger_id!=-1:return
		finger_id=finger
		pressed=zone(p)
		if pressed=="sand":aim(p)
	elif finger_id==finger:
		var use=pressed if not e.canceled and pressed==zone(p) else ""
		cancel()
		match use:
			"exit":leave()
			"take":leave(true)
			"reset","undo":
				m.at=last if use=="undo" else (m.INIT if m.stage==0 else T.shell_place(m.layout,m.stage-1))
				last=Vector2.INF
				m.tint=last_tint if use=="undo" else int(T.data(g).get("glass",0))
				m.hit=-1
				shore.place(m,1.,0.,0.)
				hint("换好的壳还在。再试一次。",1.6)
			"sand":
				if m.launch(target(p)):
					last=m.at
					last_tint=m.tint
					note_time=0.
					shy=-1
					g.sounds.play("water",-16.,1.34)
				else:hint("手指从空壳滑到想去的地方，松开试试。")

func _process(dt):
	if ended or not g:return
	t+=dt
	note_time-=dt
	if note_time<.86:shy=-1
	if t<1.:
		g.cam.transform=origin.interpolate_with(dest,smoothstep(0.,.425,t))
	else:g.cam.transform=dest
	if street:shore.peek(dt,g.t+t)
	else:
		if m.moving:
			var bounced=m.bounce
			var old_tint=m.tint
			m.step(dt)
			if old_tint!=m.tint:g.sounds.play("glass_sea" if m.tint==1 else "glass_sun",-10.,1.2)
			if not bounced and m.bounce:g.sounds.play("plucked",-17.,.814)
			shore.place(m,1.,.053*sin(m.time*3.3),sin(m.time*22.)*.18)
			if not m.moving:
				if m.hit==m.stage:
					swapping=0.
					saved=false
				elif m.hit>=0:
					shy=m.hit
					hint("它已经搬好了，换一条路吧。" if m.hit<m.stage else "壳太大了。先把它送给挥钳子的那只。",2.)
				else:
					hint("礁石会弹开螺壳，试着借一下力。" if m.bounce else "空壳在这儿停住了。接着推就好。",2.4)
		if swapping>=0.:_transfer(dt)
		if ping>=0.:
			ping+=dt
			if ping>pulse:
				g.sounds.play("plucked",-13.,[1.,1.26,1.498,2.][roundi(pulse/.194)])
				pulse+=.194
				if pulse>.75:ping=-1.
		var retreat=Vector2(shy,smoothstep(.86,1.46,note_time)*(1.-smoothstep(1.8,2.,note_time))) if shy>=0 else Vector2(-1,0.)
		shore.idle(dt,t,m,swapping,retreat,saved and swapping>=0.)

	queue_redraw()

func _transfer(dt):
	swapping+=dt
	if not saved:
		var k=smoothstep(.025,.396,swapping)
		shore.place(m,1.-.93*k,.08*sin(k*PI),-.32)
		shore.shell.position=shore.shell.position.lerp(shore.on_bank[m.stage].position+Vector3.UP*.38,k)
		if swapping>=.4:
			if not m.exchange(g):
				swapping=-1.
				shore.arrange(g,m)
				hint("没能保存，原来的壳都在。请再试一次。")
				return
			saved=true
			last=Vector2.INF
			shore.arrange(g,m)
			g.sounds.play("plucked",-11.,[1.,1.26,1.498][m.stage-1])
			if m.stage==3:
				ping=0.
				g.bay.shells.seen=""
	if saved:
		var k=smoothstep(.405,.87,swapping)
		shore.place(m,k,.24*sin(k*PI),sin(k*PI)*.69)
		shore.shell.position=(shore.on_bank[m.stage-1].position+Vector3.UP*.35).lerp(shore.shell.position,k)
		if swapping>=1.04:swapping=-1.

func card(r,col,radius=28,line=Color.TRANSPARENT):
	var s=StyleBoxFlat.new()
	s.bg_color=col
	s.set_corner_radius_all(radius)
	s.shadow_color=Color("1534382d")
	s.shadow_offset=Vector2(0,4)
	s.shadow_size=5
	if line.a>0.:
		s.set_border_width_all(2)
		s.border_color=line
	draw_style_box(s,r)

func label(r,txt,fs,col=SAND,center=true):
	while fs>16 and F.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>r.size.x-4.:fs-=1
	draw_string(F,Vector2(r.position.x,r.get_center().y+fs*.345),txt,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,r.size.x,fs,col)

func button(r,txt,primary=false):
	card(r,SUN if primary else INK,29,SAND if primary else Color("fff8d85f"))
	label(r,txt,25 if primary else 22,INK if primary else SAND)

func _draw():
	if not g or ended or t<.25:return
	if not street and swapping>.35 and swapping<1.04:
		var k=clampf((swapping-.35)/.69,0.,1.)
		var c=project(T.HOMES[m.layout][m.stage-int(saved)],.32)
		for i in 12:
			var a=Vector2.from_angle(i*TAU/12.+.4)
			var p=c+a*(44.+k*62.)-Vector2(0,k*39.)
			var s=sin(k*PI)*(7. if i%2==0 else 4.)
			draw_colored_polygon(PackedVector2Array([p+Vector2.UP*s,p+Vector2.RIGHT*s*.56,p+Vector2.DOWN*s,p+Vector2.LEFT*s*.56]),SUN if i%2==0 else SAND)
	button(EXIT,"先离开" if street else "回岸上")
	if street:
		card(Rect2(40,30,327,70),INK,33)
		label(Rect2(48,30,311,70),"烤炉街    /    靴里的潮声",24,SUN)
		card(Rect2(75,639,1130,137),INK,33,Color("f9df9f84"))
		label(Rect2(116,654,712,48),"船工去取汤，留在炉边的靴子动了一下。" if shore.soup.visible else "早班船的人走了，留在炉边的靴子动了一下。",25,SAND,false)
		label(Rect2(116,707,715,43),"螺壳裂了条缝。竹篮里垫块湿布，送它去青瓷坡东岸吧。",22,SKY,false)
		button(YES,"放进竹篮，标出海岸",true)
		if note_time>0.:label(Rect2(128,563,1024,60),note,24)
		return
	card(Rect2(36,29,378,67),INK,32)
	label(Rect2(51,29,152,67),"换壳湾",28,SUN)
	draw_line(Vector2(211,44),Vector2(211,81),Color("b1ceb796"),2.)
	label(Rect2(223,29,169,67),["细浪","退潮","南风","回流"][m.layout]+"   ·   "+str(m.count if m.stage<3 else T.data(g).previous)+" 推",21)
	if m.stage==3:
		card(Rect2(75,639,1130,137),INK,33,Color("f9df9f84"))
		var n=T.visits(g)
		var text="那双靴子里的沙，总算回到了海里。" if n==1 else "潮水一退，又空出三间小屋。  最少用了 %d 推。"%T.data(g).best
		var tone=T.NAMES[int(T.data(g).get("tones",[0,0,0])[(n-1)%3])]
		label(Rect2(116,654,737,48),text,25,SAND,false)
		label(Rect2(116,707,706,43),"贝壳 +1     邮票 +1     门廊风铃 · %s   %d / 3"%[tone,n] if n<=3 else "贝壳 +1      退潮后再来看看吧。",22,SKY,false)
		button(YES,"走回岸边",true)
		return
	if m.tint==0:
		for i in 2:
			var spot=project(T.GLASS[m.layout][i],.19)
			var length=7.+4.*sin(t*2.7+i)
			draw_line(spot-Vector2.UP*length,spot+Vector2.UP*length,SAND,3.,true)
			draw_line(spot-Vector2.RIGHT*length,spot+Vector2.RIGHT*length,SAND,3.,true)
	card(Rect2(817,30,254,65),INK,29)
	draw_circle(Vector2(849,62),10,Color(T.COLORS[m.tint]),true,-1.,true)
	label(Rect2(862,29,196,66),"可捎一颗海玻璃" if not m.tint else T.NAMES[m.tint]+"  ·  风铃",20)
	var badges=Rect2(482,29,316,67)
	card(badges,INK,33)
	for i in 3:
		var x=540+i*100
		if i<2:draw_line(Vector2(x+23,62),Vector2(x+77,62),SKY if i<m.stage else Color("70938a"),2.)
		draw_circle(Vector2(x,62),20.-i*2,[Color("ffad9e"),SKY,SUN][i] if i<=m.stage else Color("4a7474"),true,-1.,true)
		label(Rect2(x-21,41,42,42),["大","中","小"][i],19,INK if i<=m.stage else SAND)
	if t>=.41 and swapping<0.:
		var at=project(m.at)
		if not m.moving:
			var r=73.*T.FREE[m.stage]+4.*sin(t*3.2)
			at.y-=26.*T.FREE[m.stage]
			for i in 8:
				var curve=PackedVector2Array()
				for j in 6:
					var a=TAU*(i+j*.135)/8.+.32*t
					curve.append(at+Vector2(cos(a),sin(a)*.77)*r)
				draw_polyline(curve,SAND,3.,true)
			var q=project(goal_pos(),1.21*T.BODY[m.stage])+Vector2(0.,sin(5.*t)*5.-24.)
			draw_polyline(PackedVector2Array([q+Vector2(-14,-11),q,q+Vector2(14,-11)]),INK,12.,true)
			draw_polyline(PackedVector2Array([q+Vector2(-14,-11),q,q+Vector2(14,-11)]),SUN,6.,true)
		for i in path.size():
			var p=project(path[i])
			draw_circle(p,6.,Color("244038aa"),true,-1.,true)
			draw_circle(p,4.,SAND,true,-1.,true)
		if not path.is_empty():draw_arc(project(path[-1]),16.,0.,TAU,32,SAND,3.,true)
	if not m.moving and swapping<0.:
		button(RESET,"壳归位")
		if last.is_finite():button(UNDO,"撤回一推")
	var line=["先把粉色空壳送给大蟹","它腾出一只青螺壳，正好给中蟹","最后一只圆螺，给最小的那只"][m.stage]
	if swapping>=0. and not saved:line="等它试一试……"
	elif finger_id!=-1 and pressed=="sand":line="白点是路线，移到顶栏或底栏松手可取消"
	elif m.moving:line=T.TITLES[m.stage]+"顺着水纹滑过去了"
	elif note_time>0.:line=note
	card(Rect2(216,681,848,100),INK,31)
	label(Rect2(240,688,800,43),line,25,SUN)
	var help="轻点沙地推壳   ·   按住拖动看路线   ·   让壳滑过海玻璃，给风铃选音" if m.tint==0 else "轻点沙地推壳   ·   按住拖动看路线   ·   换壳时记下风铃的声音"
	if T.visits(g)>=3:help="滑过海玻璃会更换窗前第 %d 枚风铃的声音，绕开就能保留原声。"%(T.visits(g)%3+1)
	label(Rect2(238,735,804,35),help,20,SAND)
