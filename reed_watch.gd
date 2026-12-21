extends Node
# Borrow the actual marsh, light and camera. No second world or render target.
var b
var g
var bird
var saved
var hidden=[]
var rushes
var next=2.1
var elapsed=0.
var wait=0.
var hint
var shot
var done=false
var old_sun
var old_light
var old_focus
var prior=false
var brackets=[]
var poses=[]
var marked=""
var prints={}
var phase=-1
var attempts=0
var pace
var gentle=false
var dial=[]
var manual_slow=false

func toggle_slow():
	if not done:
		manual_slow=true
		set_gentle(not gentle)

func set_gentle(value):
	gentle=value
	pace.text="慢看  ·  开" if gentle else "慢看  ·  关"
	pace.modulate=Color("ffdd85") if gentle else Color.WHITE
const FRAME=Rect2(274,102,780,532)
const CUES=["留意长喙。等它衔起银鱼，再按快门。","它低头了，等鱼露出水面。","银鱼出水了！","它咽下去了。等下一圈水纹。"]
const ALBUM=preload("res://heron_album.gd")

func enter(book):
	b=book
	g=b.game
	var town=g.bay.parts.C
	saved=g.cam.transform
	old_focus=g.attributes.dof_blur_amount
	old_light=g.cam.environment.ambient_light_energy
	prior=g.hero.visible
	g.hero.hide()
	g.attributes.dof_blur_amount=0.
	old_sun=g.sun.light_energy
	g.sun.light_energy=old_sun*.72
	g.cam.environment.ambient_light_energy=maxf(.47,old_light*.86)
	var weather=g.get_node_or_null("GardenWeather")
	if weather and weather.visible:
		weather.hide()
		hidden.append(weather)
	for n in g.get_tree().get_nodes_in_group("shore_cover"):
		if town.is_ancestor_of(n) and n.visible:
			n.hide()
			hidden.append(n)
	for n in g.bay.residents.all:
		if n.actor.visible:
			n.actor.hide()
			hidden.append(n.actor)
	bird=preload("res://shore_heron.gd").new()
	g.add_child(bird)
	bird.position=town.position+Vector3(.52,-.29,-4.79)
	bird.setup(g)
	if int(g.day)%5==4:
		var film=MeshInstance3D.new()
		bird.add_child(film)
		film.mesh=PlaneMesh.new()
		film.mesh.size=Vector2(7.,5.)
		film.position.y=.017
		film.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		film.material_override=bird._effect(SHOWERS)
	# A low back bank, reed beds and the old enamel gauge. Keep the bill
	# unobstructed even when the local pond vegetation has a different seed.
	rushes=g.group(g,bird.position)
	for j in 24:
		var x=-4.6+.4*j
		var z=-2.62-.55*cos(j*1.23)
		var h=.32+.23*cos(j*.87)
		g.ball(rushes,x,-.26,z,2.2,h+1.02,1.12,"669463" if j%3 else "91aa55")
		if j%2==0:g.ball(rushes,x,.02,z+.61,.72,.31,.74,"727662")
		for a in 3:
			var root=Vector3(x+.11*a,.01,z+.7+.062*a)
			var tip=root+Vector3(.11*sin(j+a),.46+.42*sin(j*3.16+a),0)
			g.rod(rushes,root,tip,.028,"86a14c" if a==1 else "70914b",.52)
			if a==1:g.rod(rushes,tip,tip+Vector3(.031,.184,0),.066,"a46d32",.8)
	for i in 4:
		g.leaf_spray(rushes,Vector3(-1.55+i*1.37,.07,-1.64),.29 if i==3 else .56,"86ac5d",8)
	# Layers behind the far bank only appear in the borrowed low camera.
	for k in 13:
		var x=(k-6)*1.28+2.
		var z=-6.7+.43*sin(k*3.)
		g.ball(rushes,x,.46,z-1.8,4.7,5.5+sin(k*2.1),3.2,"668c78" if k%2 else "719d7b")
		g.ball(rushes,x,-.16,z,3.68,1.06,2.16,"95aa5c")
		g.tube(rushes,x,.92,z,.25,2.27,"66523b",.74)
		g.ball(rushes,x,1.72+.34*sin(k*4),z,2.92,1.83,2.15,"56835a" if k%2 else "819f48")
		for n in 3:
			g.ball(rushes,x+n*.45,.35,z+1.05,.94,.72+.33*cos(k*2+n),.96,["699443","9dac4d","457445"][n])
			g.ball(rushes,x+n*.37,.018,z+1.48,.63,.42,.57,"727662")
	g.batch(rushes)
	bird.animate(.01,bird.position+Vector3(2.5,.12,.81),false)
	b.root.get_child(0).hide()
	b.blank(55,41,376,61,Color("173b37e6"),28)
	b.label("白鹭林    /    雨中的旧沟" if int(g.day)%5==4 else "白鹭林     /     旧沟观察点",72,41,343,61,23,b.PAPER,true)
	prints=ALBUM.series(g.story)
	for i in 3:
		var x=464+184*i
		b.blank(x,34,164,55,Color("153b37e6"),23)
		poses.append(b.label("",x,34,164,55,21,b.PAPER,true))
	update_poses("")
	b.button("离开",1074,41,151,61,depart,false)
	# Keep the finder completely outside the saved photograph.
	for edge in [Vector2(-1,-1),Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
		var at=FRAME.get_center()+(FRAME.size*.5+Vector2(8,8))*edge
		for side in [Vector2(38,5),Vector2(5,38)]:
			var origin=at-side*Vector2(maxf(edge.x,0.),maxf(edge.y,0.))
			brackets.append(b.blank(origin.x,origin.y,side.x,side.y,Color.WHITE,2))
	b.blank(55,644,1170,104,Color("133d38eb"),38)
	hint=b.label("看它的喙。衔起银鱼时，按下快门。",95,654,719,82,26,b.PAPER)
	shot=b.button("快门",893,657,306,78,record,false,25)
	look_button=b.button("对照拓印",63,198,181,62,inspect_bank,true,23)
	pace=b.button("慢看  ·  关",63,123,181,60,toggle_slow,false,21)
	for j in 3:
		dial.append(b.blank(465+184*j,92,1,5,Color("ffc55f"),2))
		dial[j].hide()
	if has_picture(g):
		b.button("交溪边的照片",30,553,229,67,submit.bind(true),false,21)

func update_poses(current):
	marked=current
	for i in poses.size():
		var name_of_pose=ALBUM.POSES[i]
		var prefix="●  " if name_of_pose==current else ("已拍  " if prints.has(name_of_pose) else "0%d  "%(i+1))
		poses[i].text=prefix+name_of_pose
		poses[i].add_theme_color_override("font_color",Color("ffda7a") if name_of_pose==current else b.PAPER)

static func has_picture(game):
	var photo=preload("res://heron_album.gd").book(game).get("0")
	return photo is Dictionary and preload("res://heron_album.gd").image_of(photo)!=null

func _process(dt):
	if done or not bird:return
	if studying:
		frame_bank(dt)
		return
	if returning:
		blend+=dt
		g.cam.transform=before_pan.interpolate_with(origin,smoothstep(0.,.5,blend))
		if blend>=.5:
			returning=false
			for node in masked:node.show()
			masked.clear()
		return
	elapsed+=dt
	wait-=dt
	var speed=.55 if gentle and bird.eating and bird._meal>.5 and bird._meal<2.19 else 1.
	next-=dt*speed
	if next<=0:
		bird.catch_fish()
		next=randf_range(4.35,6.7)
	var slow=bird.eating and bird._meal>.54 and bird._meal<2.15
	bird.animate(dt*speed*((.39 if bird._meal>1.78 else .65) if slow else 1.),bird.position+Vector3(2.48,.08,.93+sin(elapsed)*.45),false)
	var eye=bird.position+Vector3(-.89,2.84,3.76)
	var aim=bird.position+Vector3(.32,.73,0)
	var target=Transform3D(Basis.IDENTITY,eye).looking_at(aim,Vector3.UP)
	g.cam.transform=saved.interpolate_with(target,smoothstep(0.,.72,elapsed))
	var now=0
	if bird.eating:now=2 if can_record() else (1 if bird._meal<.77 else 3)
	var current=moment() if now==2 else ""
	if current!=marked:update_poses(current)
	if now==2:
		var cuts=[.77,1.14,1.84,2.12]
		for j in 3:
			var f=clampf(inverse_lerp(cuts[j],cuts[j+1],bird._meal),0.,1.)
			dial[j].visible=f>0.
			dial[j].size.x=maxf(1.,162.*f)
	elif phase==2:
		for part in dial:part.hide()
	if now!=phase:
		phase=now
		for corner in brackets:corner.modulate=Color("ffca55") if now==2 else Color("fff9dcca")
		shot.text="拍下银鱼" if now==2 else "快门"
		shot.modulate=Color("ffda7a") if now==2 else Color.WHITE
	if now==2:
		hint.text=current+"   ·   "+ALBUM.NOTES[ALBUM.POSES.find(current)]
	elif wait<=0:
		hint.text="等它抬头，取景框变金色就拍。" if now==0 and attempts>0 else CUES[now]

func moment():
	if bird._meal<1.14:return "破水"
	if bird._meal<1.84:return "衔银"
	return "仰首"

func print_photo():
	for corner in brackets:corner.hide()
	var photo=ALBUM.image_of(g.story.reed_watch)
	if not photo:return
	var card=b.blank(68,155,362,297,Color("fff6df"),8)
	var picture=b.image_at(photo,81,168,336,229)
	picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var line=b.label("第 %d 天   /   "%g.day+str(g.story.reed_watch.get("moment","溪边照片")),81,400,336,47,21,b.INK,true)
	var t=card.create_tween().set_parallel()
	for piece in [card,picture,line]:
		t.tween_property(piece,"position:y",piece.position.y,.33).from(piece.position.y+30.).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(piece,"modulate:a",1.,.23).from(0.)

func can_record():
	return bird and bird.eating and bird._meal>=.77 and bird._meal<=2.12

func _input(e):
	if studying and (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT)) and e.pressed:
		var local=b.root.get_global_transform_with_canvas().affine_inverse()*e.position
		for k in 2:
			if aims[k].visible and local.distance_to(aims[k].position+Vector2(21,21))<36.:
				get_viewport().set_input_as_handled()
				study_mark(k)
				return
	if not e is InputEventKey or not e.pressed or e.echo:return
	if e.keycode in [KEY_ENTER,KEY_SPACE,KEY_E,KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		if returning:return
		if studying:
			if e.keycode==KEY_ESCAPE:resume_bird()
			else:study_mark(1 if focus==0 else 0)
			return
		if e.keycode==KEY_ESCAPE:depart()
		elif done:depart(true)
		else:record()

func record():
	if studying or returning:return
	if done or (wait>.7 and not can_record()):return
	if not can_record():
		attempts+=1
		hint.text="还没叼住。等它把头抬起来。" if not bird.eating or bird._meal<.77 else "银鱼已经咽下去了。再等一会儿。"
		if attempts==2 and not manual_slow:
			set_gentle(true)
			hint.text="已放慢捕鱼动作。等取景框变金色，再按快门。"
		wait=1.15
		return
	submit(false)

func submit(existing):
	if studying or returning:return
	if done or (existing and not has_picture(g)) or (not existing and not can_record()):return
	if not g.bay.at_site("C"):return
	var s=g.story
	if int(s.sites.get("C",0))>=g.day:return
	var snap=g.market_snapshot()
	var first=not s.sites.has("C")
	if first:s.stamps+=1
	s.sites.C=g.day
	var history=ALBUM.series(s)
	if not existing:history.erase(moment())
	s.reed_history=history
	s["reed_watch"]={"day":g.day,"source":"溪边照片" if existing else "旧沟衔鱼"}
	if match_bits:s.reed_watch.marks=match_bits
	if existing:s.reed_watch.frame=s.egret["0"].frame
	else:s.reed_watch.moment=moment()
	if not existing and DisplayServer.get_name()!="headless":
		var frame=g.get_viewport().get_texture().get_image()
		if frame and frame.get_width()>=320:
			var scale_px=Vector2(frame.get_size())/Vector2(1280.,800.)
			var crop=frame.get_region(Rect2i(Rect2(FRAME.position*scale_px,FRAME.size*scale_px)))
			crop.resize(420,286,Image.INTERPOLATE_LANCZOS)
			s.reed_watch.frame=Marshalls.raw_to_base64(crop.save_jpg_to_buffer(.86))
	g.change_item("herb",2)
	if not g.save_game():
		g.market_restore(snap)
		attempts=0
		hint.text="记录没能保存。请检查存储空间再试。"
		wait=2.
		return
	done=true
	look_button.hide()
	pace.hide()
	for part in dial:part.hide()
	prints=ALBUM.series(s)
	update_poses("")
	print_photo()
	g.sounds.play("ding")
	hint.text=("林岫收下了溪边的照片。" if existing else "「"+s.reed_watch.moment+"」  旧沟里还有鱼。")+"   香草 × 2"+("   邮票 × 1" if first else "")
	shot.modulate=Color.WHITE
	shot.text="听林岫说" if s.m==3 and s.sleep_until<=g.day else "收好记录"
	shot.pressed.disconnect(record)
	shot.pressed.connect(depart.bind(true))
	for c in b.root.get_children():
		if c is Button and c.text=="交溪边的照片":c.hide()
	if not existing and DisplayServer.get_name()!="headless":
		# A short shutter flash freezes this animation pose, never the UI.
		var pane=b.blank(0,0,1280,800,Color("fff3dcbb"),0)
		pane.create_tween().tween_property(pane,"modulate:a",0.,.29)

func depart(next_page=false):
	if not is_instance_valid(b):return
	restore()
	b.active=null
	if next_page and g.story.m==3 and g.story.sleep_until<=g.day:b.open_page(0)
	else:b.close()

func restore():
	if not is_instance_valid(bird):return
	rushes.hide()
	rushes.queue_free()
	bird.hide()
	bird.queue_free()
	bird=null
	if not is_instance_valid(g) or not g.is_inside_tree():return
	if is_instance_valid(g.cam):g.cam.transform=saved
	g.sun.light_energy=old_sun
	g.attributes.dof_blur_amount=old_focus
	if is_instance_valid(g.cam):g.cam.environment.ambient_light_energy=old_light
	if is_instance_valid(g.hero):g.hero.visible=prior
	for n in hidden:
		if is_instance_valid(n):n.show()
	hidden.clear()

func _exit_tree():restore()

# Tiny surface rings follow the plane of the pond. No screen overlay on the bird.
const SHOWERS="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment(){
	vec2 cell=UV*vec2(10.,7.);
	float salt=fract(sin(dot(floor(cell),vec2(13.41,45.67)))*1642.61);
	float t=fract(TIME*.79+salt*6.);
	vec2 p=fract(cell)-vec2(.35+.30*salt,.35+.30*fract(salt*19.));
	float d=length(p);
	float ring=1.-smoothstep(.006,.020,abs(d-.34*t));
	float edge=smoothstep(.08,.26,length(UV-.5));
	ALBEDO=vec3(.73,.9,1.);
	ALPHA=ring*(1.-t)*.57*edge;
}
"""

var look_button
var study=[]
var masked=[]
var studying=false
var returning=false
var origin
var blend=0.
var match_bits=0
var focus=-1
var paper
var caption
var markers=[]
var aims=[]
var before_pan
var pan_time=0.

func inspect_bank():
	if done or studying or returning:return
	studying=true
	origin=g.cam.transform
	blend=0.
	for node in b.root.get_children():
		if node is Control and node.visible and not node in study:
			masked.append(node)
			node.hide()
	if study.is_empty():
		study.append(b.blank(63,47,375,66,Color("143732e8"),32))
		study.append(b.label("下湾     /     七号的两枝",67,47,366,66,25,b.PAPER,true))
		study.append(b.blank(56,631,1168,125,Color("123932f5"),34))
		paper=FieldPaper.new()
		paper.position=Vector2(87,645)
		b.root.add_child(paper)
		study.append(paper)
		caption=b.label("",286,646,645,92,24,b.PAPER)
		study.append(caption)
		study.append(b.button("回到取景框",938,655,252,75,resume_bird,true,24))
		for k in 2:
			var btn=b.button(["看斜口","看钉孔"][k],0,0,153,64,study_mark.bind(k),false,23)
			study.append(btn)
			markers.append(btn)
			var ring=b.blank(0,0,42,42,Color("ffdb671c"),21,Color("fff7cb"))
			study.append(ring)
			aims.append(ring)
	for node in study:node.show()
	paper.side=0
	paper.queue_redraw()
	caption.text="对着拓印找一找。\n哪一株留着刀口，哪一株钉过水尺？"
	focus=-1
	before_pan=origin
	pan_time=0.
	frame_bank(0.)

func study_mark(k):
	if not studying or focus==k:return
	match_bits|=1<<k
	focus=k
	paper.side=k
	paper.queue_redraw()
	before_pan=g.cam.transform
	pan_time=0.
	g.sounds.play("seed")
	markers[k].text=["✓  斜口","✓  钉孔"][k]
	caption.text=["树皮把斜口包成了小月牙。\n和农舍门前的「七」一样。","水尺顶上有个旧钉孔。往下看，\n白印比今天的水面高了两寸。"][k]
	if match_bits==3:
		caption.text+= "  都在沟边。"

func frame_bank(dt):
	pan_time+=dt
	var base=g.bay.parts.C.position+g.bay.parts.C.BANK
	var aim=base+Vector3([0.,-.27,.27][focus+1],.49 if focus==1 else .59,0.)
	var eye=aim+Vector3(.04,1.09,4.94 if focus<0 else 4.29)
	var dest=Transform3D(Basis.IDENTITY,eye).looking_at(aim,Vector3.UP)
	var f=smoothstep(0.,.55,pan_time)
	g.cam.transform=before_pan.interpolate_with(dest,f)
	for k in 2:
		var point=base+[Vector3(-.64,.69,.216),Vector3(.66,1.19,.335)][k]
		var screen=g.cam.unproject_position(point)
		markers[k].position=screen+Vector2(-190 if k==0 else 37,-32)
		aims[k].position=screen-Vector2(21,21)
		markers[k].visible=f>.85
		aims[k].visible=f>.85

func resume_bird():
	if not studying:return
	for node in study:node.hide()
	returning=true
	studying=false
	before_pan=g.cam.transform
	blend=0.

# Small paper facsimile, outside the photographic frame and hidden on exit.
class FieldPaper extends Control:
	var side=-1
	func _ready():
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		size=Vector2(166,96)
		pivot_offset=size*.5
		rotation=-.052

	func _draw():
		draw_rect(Rect2(3,5,166,96),Color("08191e80"))
		draw_rect(Rect2(0,0,166,96),Color("f4d698"))
		draw_rect(Rect2(6,6,154,84),Color("846038"),false,2)
		var ink=Color("513520")
		var font=preload("res://NotoFarm.ttf")
		if side==1:
			draw_string(font,Vector2(41,63),"下湾",HORIZONTAL_ALIGNMENT_LEFT,-1,42,ink)
			draw_circle(Vector2(143,20),9,Color("b8894a"))
			draw_circle(Vector2(143,20),5,ink)
			draw_rect(Rect2(14,64,17,17),Color("bc4024"))
		else:
			draw_arc(Vector2(83,48),34,0,TAU,36,ink,2,true)
			draw_string(font,Vector2(61,64),"七",HORIZONTAL_ALIGNMENT_LEFT,-1,44,ink)
			draw_line(Vector2(34,21),Vector2(19,76),ink,3,true)
