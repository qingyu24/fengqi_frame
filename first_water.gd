extends Control
# The first flow stays on the actual planted field. The rig is temporary,
# and control returns to the exact camera the farmer was using.
const FONT=preload("res://NotoFarm.ttf")
const EXIT=Rect2(1070,31,161,65)
var game
var elapsed=0.
var rig
var seen=[]
var ready_to_exit=false
var stream
var cask_row=-2
var amount=0
var bed=0.
var focus=0.
var last_change=0.
var patrol=[]

func _tab(i):
	return Rect2(48+151*i,30,140,68)

func _watch(row):
	bed=float(row)
	last_change=elapsed
	caption="小鸭打开了第 %d 行的水阀。明早再来巡田。"%(int(bed)+1)

var caption
var button_style=StyleBoxFlat.new()

func _ready():
	size=Vector2(1280,800)
	mouse_filter=Control.MOUSE_FILTER_STOP
	bed=float(game.story.canal.rows[0]) if cask_row==-2 else maxf(0.,cask_row)
	focus=bed
	if cask_row==-2 and game.story.canal.get("auto",false):
		patrol=game.story.canal.rows
	for obj in get_tree().get_nodes_in_group("shore_cover")+[game.hero,game.cursor,game.get_node_or_null("GardenWeather/Farm_wings")]+game.flock.actors:
		if is_instance_valid(obj) and obj.visible:
			seen.append(obj)
			obj.hide()
	if cask_row>=0:
		stream=game.group(game,Vector3(3.448,.036,-.732))
		game.shape(stream,Vector3(0,.11,0),Vector3(.045,.22,.045),"59e5fa",12)
		for i in 8:game.shape(stream,Vector3.ZERO,Vector3(.04,.049,.04),"acffff",-3)
	rig=Camera3D.new()
	game.add_child(rig)
	rig.environment=game.cam.environment
	rig.fov=33.
	rig.current=true
	button_style.bg_color=Color("103d35ec")
	button_style.set_corner_radius_all(21)
	caption="第 %d 行通水了。明早，它会自己转起来。"%(int(bed)+1)
	if cask_row==-1:caption="旧闸板箍成了桶。头一桶从水泵接，往后靠雨。"
	elif cask_row>=0:caption="第 %d 行喝到了水，浇了 %d 格。下场雨再接满。"%[cask_row+1,amount]
	elif game.story.canal.get("auto",false):caption="小鸭打开了第 %d 行的水阀。明早再来巡田。"%(int(bed)+1)
	_position()
	game.sounds.play("water",-17.,.83)

func _position():
	var k=smoothstep(.52,2.95,elapsed)
	var at=Vector3(3.96,.48,.045).lerp(Vector3(3.83,.38,focus+.16),k)
	var eye=Vector3(5.96,1.67,1.79).lerp(Vector3(5.24,2.22,focus+3.23),k)
	if cask_row!=-2:
		var shift=0. if cask_row==-1 else smoothstep(1.12,3.49,elapsed)
		at=Vector3(3.34,.42,-.91).lerp(Vector3(2.45,.32,bed),shift)
		eye=Vector3(4.93,2.67,.39).lerp(Vector3(4.32,2.67,bed+3.26),shift)
	eye.x+=.22*sin(elapsed*.72)
	rig.position=eye
	rig.look_at(at)

func _process(dt):
	elapsed+=dt
	if stream:
		stream.visible=elapsed<2.35
		stream.scale.y=1.-smoothstep(2.,2.35,elapsed)
		for i in 8:
			var p=fmod(elapsed*2.7+i*.121,1.)
			stream.get_child(i+1).position=Vector3(cos(i*2.4)*p*.16,sin(p*PI)*.08,sin(i*2.4)*p*.16)
	focus=move_toward(focus,bed,dt*1.65)
	var m=game.bay.meadow
	if m.bird:
		m.elapsed+=dt
		m._flock(game,dt,int(bed))
	_position()
	if elapsed-last_change>=4.72:_finish()
	queue_redraw()

func _input(e):
	if e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventKey:
		get_viewport().set_input_as_handled()
		if elapsed<.16 or not e.pressed:return
		if e is InputEventKey:
			if e.keycode in [KEY_ESCAPE,KEY_ENTER,KEY_SPACE,KEY_E]:_finish()
			elif e.keycode in range(KEY_1,KEY_5+1) and e.keycode-KEY_1 in patrol:_watch(e.keycode-KEY_1)
		elif e.device!=InputEvent.DEVICE_ID_EMULATION:
			var pos=get_global_transform_with_canvas().affine_inverse()*e.position
			if EXIT.has_point(pos):_finish()
			elif patrol.size()>1:
				for i in patrol.size():
					if _tab(i).has_point(pos):_watch(patrol[i])

func _restore():
	if is_instance_valid(stream):stream.queue_free()
	stream=null
	if not rig:return
	for obj in seen:
		if is_instance_valid(obj):obj.show()
	if is_instance_valid(game) and is_instance_valid(game.cam):game.cam.current=true
	if is_instance_valid(rig):rig.queue_free()
	rig=null

func _finish():
	if ready_to_exit:return
	ready_to_exit=true
	set_process(false)
	set_process_input(false)
	_restore()
	var b=game.book
	b.active=null
	b.close()

func _exit_tree():
	_restore()

func _draw():
	if patrol.size()>1:
		for i in patrol.size():
			var box=_tab(i)
			draw_style_box(button_style,box)
			draw_string(FONT,box.position+Vector2(0,43),"第 %d 行"%(patrol[i]+1),HORIZONTAL_ALIGNMENT_CENTER,140,24,Color("ffce69" if bed==patrol[i] else "fff2cc"))
	draw_style_box(button_style,EXIT)
	draw_string(FONT,Vector2(1070,72),"跳过",HORIZONTAL_ALIGNMENT_CENTER,161,23,Color("fff2cc"))
	if elapsed>1.28:
		draw_style_box(button_style,Rect2(333,683,614,71))
		draw_string(FONT,Vector2(333,728),caption,HORIZONTAL_ALIGNMENT_CENTER,614,24,Color("fff2cc"))
