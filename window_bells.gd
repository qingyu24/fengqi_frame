extends "res://exchange_view.gd"
var beats=[3.,3.,3.]
var fingers={}
var score=[]
var playback=-1.
var index=0
const DUET=Rect2(482,30,313,67)
var duet_playing=false
const LISTEN=Rect2(36,663,222,86)

func start(game,_street):
	g=game
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(1280,800)
	street=true
	shore=g.bay.shells
	g.bank_out.clear()
	for node in [g.hero,g.get_node_or_null("GardenWeather")]+g.bay.residents.all.map(func(n):return n.actor):
		if is_instance_valid(node) and node.visible:
			node.hide()
			muted_actors.append(node)
	origin=g.cam.transform
	was_blur=g.attributes.dof_blur_amount
	g.attributes.dof_blur_amount=.0
	var target=shore.HOOK-Vector3.UP*.626
	var offset=Vector3(.025,.054,3.42)
	dest=Transform3D(Basis.looking_at(-offset.normalized()),target+offset)
	lamp=OmniLight3D.new()
	g.add_child(lamp)
	lamp.position=target+Vector3(-.26,.39,.632)
	lamp.light_color=Color("ffe7bf")
	lamp.omni_range=2.12
	lamp.light_energy=.49+smoothstep(15.,20.,g.clock)*.52
	for i in shore.notes.size():score.append(i)
	playback=.44

func learned():
	return score.size()==3 and g.story.get("duet") is Dictionary and int(g.story.duet.get("branch",-1)) in [0,1]

func pad(i):
	return Rect2(297+i*319,664,301,85)

func which(p):
	for i in shore.notes.size():
		if pad(i).has_point(p):return i
		var v=shore.notes[i].get_child(-1).global_position
		if g.cam.label_at(v+Vector3.UP*.11).distance_to(p)<88.:return i
	return -1

func pluck(i):
	shore.play(g,i)
	beats[i]=0.

func _input(e):
	if ended or not g:return
	if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		leave()
		return
	if e.device==InputEvent.DEVICE_ID_EMULATION:return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
	if not (e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventMouseMotion or e is InputEventScreenDrag):return
	get_viewport().set_input_as_handled()
	var id=e.index if e is InputEventScreenTouch or e is InputEventScreenDrag else -2
	var p=e.position
	if e is InputEventScreenDrag or e is InputEventMouseMotion:
		if not fingers.has(id):return
	elif e.pressed:
		if EXIT.has_point(p):
			fingers[id]=-4
			return
		if DUET.has_point(p) and learned():
			fingers[id]=-5
			return
		if LISTEN.has_point(p):
			fingers[id]=-3
			return
		fingers[id]=-1
	else:
		var v=fingers.get(id,-1)
		fingers.erase(id)
		if not e.canceled:
			if v==-4 and EXIT.has_point(p):leave()
			if v==-5 and DUET.has_point(p) and learned():
				index=0
				playback=.04
				duet_playing=true
			if v==-3 and LISTEN.has_point(p):
				duet_playing=false
				index=0
				playback=0.
		return
	if t<.42 or fingers[id]<=-3:return
	var tone=which(p)
	if tone>=0 and fingers[id]!=tone:
		playback=-1.
		pluck(tone)
	fingers[id]=tone

func _process(dt):
	if ended or not g:return
	t+=dt
	g.cam.transform=origin.interpolate_with(dest,smoothstep(.0,.425,t))
	if playback>=0.:
		playback-=dt
		if playback<=0.:
			if duet_playing:
				var melody=[0,1,2,1,2,0] if int(g.story.duet.branch)==0 else [2,1,0,1,2,0]
				pluck(melody[index])
				index+=1
				playback=clampf(g.story.duet.pause,.32,.83) if index==5 else (.435 if index<6 else -1.)
			else:
				pluck(score[index])
				index+=1
				playback=.41 if index<score.size() else -1.
	for i in score.size():
		beats[i]+=dt
		shore.notes[i].rotation.z=.057*sin(3.*t+i)+sin(11.*beats[i])*.42*exp(-2.65*beats[i])
	queue_redraw()

func _draw():
	if not g or ended or t<.29:return
	card(Rect2(39,30,339,67),INK,32)
	label(Rect2(40,30,335,67),"窗前的海   /   风铃  %d / 3"%score.size(),24,SUN)
	button(EXIT,"回院子")
	if learned():button(DUET,"最后半拍    ♪" if playback<0 or not duet_playing else "和陆笙一起    %d / 6"%index,true)
	for j in score.size():
		if beats[j]>.74:continue
		var p=g.cam.label_at(shore.notes[j].get_child(-1).global_position+Vector3.UP*.115)
		var radius=58.+82.*beats[j]
		draw_arc(p,radius,-1.,4.5,64,Color(SAND,1.-beats[j]/.75),3.,true)
	var hint_text="明天去换壳湾，捎一颗海玻璃回来。"
	if score.size()==3:hint_text="下一趟海玻璃会换掉第 %d 枚的声音。"%(T.visits(g)%3+1)
	card(Rect2(279,567,722,68),INK,30)
	label(Rect2(290,568,700,67),"划过贝壳试试。  "+hint_text,21,SAND)
	button(LISTEN,"依次听听",true)
	for i in 3:
		var r=pad(i)
		if i>=score.size():
			card(r,Color("153e40b9"),29)
			label(r,"还空着",21,Color("fff6dcc8"))
		else:
			var k=int(shore.tune[i])
			card(r,INK,29,SUN if beats[i]<.5 else SKY)
			draw_circle(r.position+Vector2(39,42),12,Color(T.COLORS[k]),true,-1.,true)
			label(r,["圆螺","尖螺","棘螺"][i]+"  ·  "+T.NAMES[k],24)
