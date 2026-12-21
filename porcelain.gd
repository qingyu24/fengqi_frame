extends Control
## The old serving plate from the ferry. A tap turns a fragment; a drag
## places it. The wall's blue high-water mark is independent of the glaze.
signal finished(result:Dictionary)
var game
var review=false
var practice=false
const FONT=preload("res://NotoFarm.ttf")
const ROOM=preload("res://porcelain_room.gd")
const PAINT=preload("res://porcelain_paint.gd")
const INK=Color("133f3e")
const DEEP=Color("0b3431")
const CREAM=Color("ffefd4")
const GOLD=Color("ffcd79")
const MINT=Color("aef4d0")
const RED=Color("c06938")
const BLUE=Color("8bdeff")
const TEXTURE_SIZE=768
const EXIT=Rect2(1081,23,160,66)
const NEXT=Rect2(917,670,286,89)
const TIPS=Rect2(954,673,241,82)
const CENTER=Vector2(640,361)
const R=220.
const SLOTS=[Vector2(208,222),Vector2(208,493),Vector2(1072,222),Vector2(1072,493)]
const ANGLE=PI/2.
const MOTIFS=["归帆","晓月","春潮","渡云","听雨"]
const NO_ID=-501
const NO_BUTTON=-14
const PLAY=-16
const AGAIN=Rect2(640,670,254,89)
const FIT=-15
const CARRY=-13
const SLIDE=-12
const BACK=-11
const HELP=-10
const FINISH=-9
const LEVEL=352.
const SALT=17.
var phase="join"
var turns=[0,0,0,0]
var filled=[false,false,false,false]
var misses=0
var day=1
var motif=0
var quality=3
var selected=0
var rail=0
var assist=false
var offsets=[-78.,91.]
var aligned=[false,false]
var viewing=0.
var _shapes=[]
var _breaks=[]
var _origins=[]
var _homes=[]
var _groups=[]
var _surfaces=[]
var _backdrop
var _painting
var _base
var _overlay
var _done=false
var _clock=0.
var _stage=0.
var _last_draw=0.
var _next=0.
var _pointer=NO_ID
var _action=NO_BUTTON
var _start=Vector2.ZERO
var _delta=Vector2.ZERO
var _slipped=false
var _before=0.
var _hover=-1
var _position=[]
var _angles=[]
var _targets=[]
var _spark=[-2.,-2.,-2.,-2.]
var _styles={}
var _hint=""
var _until=0.
var _key=false
var _salt=[]
var _touch=false
var _tray
var _disk
var _brush_mat

func grip(i:int)->Vector2:
	return socket(i) if filled[i] else _homes[i]

func socket(i:int)->Vector2:
	return CENTER+_origins[i]

func water(i:int)->Vector2:
	return Vector2(314.+652.*i,LEVEL)

func pin(i:int)->Vector2:
	return water(i)+Vector2(0,offsets[i])

func _ready():
	size=Vector2(1280,800)
	clip_contents=true
	mouse_filter=Control.MOUSE_FILTER_STOP
	focus_mode=Control.FOCUS_ALL
	if game and game.get("day")!=null:day=maxi(1,int(game.day))
	_touch=DisplayServer.is_touchscreen_available() or game and game.get("mobile_ui")==true
	motif=1+posmod(day-1,4) if practice else 0
	if review:
		practice=false
		var plate={}
		if game and game.get("story") is Dictionary:
			var record=game.story.get("porcelain")
			if record is Dictionary and record.get("plate") is Dictionary:plate=record.plate
		for k in ["motif","day","quality","misses"]:
			if not typeof(plate.get(k)) in [TYPE_INT,TYPE_FLOAT]:continue
			match k:
				"day":day=maxi(1,int(plate[k]))
				"motif":motif=clampi(int(plate[k]),0,4)
				"misses":misses=maxi(0,int(plate[k]))
				"quality":quality=clampi(int(plate[k]),1,3)
		phase="done"
		viewing=1.
		filled.fill(true)
		aligned.fill(true)
		offsets.fill(0.)
		_stage=2.
	_prepare()
	# Separate sub-viewport for a single rasterization of the cobalt painting.
	var cache=SubViewport.new()
	cache.size=Vector2i(560,570)
	cache.transparent_bg=true
	cache.render_target_update_mode=SubViewport.UPDATE_ONCE
	cache.handle_input_locally=false
	add_child(cache)
	_painting=SubViewport.new()
	_painting.size=Vector2i(TEXTURE_SIZE,TEXTURE_SIZE)
	_painting.transparent_bg=true
	_painting.render_target_update_mode=SubViewport.UPDATE_ONCE
	_painting.handle_input_locally=false
	cache.add_child(_painting)
	var paint=PAINT.new()
	paint.motif=motif
	paint.position=Vector2.ONE*(TEXTURE_SIZE*.5)
	paint.scale=Vector2.ONE*(TEXTURE_SIZE/(R*2.))
	_painting.add_child(paint)
	var board=ColorRect.new()
	board.size=size
	board.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_backdrop=ROOM.material(ROOM.SURFACE)
	board.material=_backdrop
	add_child(board)
	_base=Node2D.new()
	cache.add_child(_base)
	_base.position=Vector2(280,280)-CENTER
	_base.draw.connect(_draw_tray)
	_tray=Sprite2D.new()
	_tray.texture=cache.get_texture()
	_tray.position=CENTER+Vector2(0,5)
	add_child(_tray)
	# A shared distance stamp keeps tiny grains of white salt in one batch.
	var tex=Image.create(48,48,false,Image.FORMAT_RGBA8)
	for y in 48:
		for x in 48:
			var d=Vector2(x-23.5,y-23.5).length()
			tex.set_pixel(x,y,Color(1.,1.,1.,1.-smoothstep(20.,24.,d)))
	tex.generate_mipmaps()
	_disk=ImageTexture.create_from_image(tex)
	_brush_mat=ROOM.material(ROOM.GLAZE)
	for i in 4:_create_piece(i)
	_overlay=Node2D.new()
	add_child(_overlay)
	_overlay.draw.connect(_draw_overlay)
	grab_focus()
	_refresh(0.)

func _prepare():
	# Shared fracture paths are sampled in opposite directions so the pieces
	# interlock even at the smallest chipped edge.
	var rng=RandomNumberGenerator.new()
	rng.seed=227+motif*419
	var a=[-1.735,-.196,1.427,3.019]
	var origin=Vector2(3.,-4.)
	for i in 4:
		a[i]+=rng.randf_range(-.079,.079)
		var n=Vector2.from_angle(a[i])
		var crack=PackedVector2Array([origin])
		for j in range(1,17):
			var u=j/17.
			var dist=rng.randf_range(-9.,9.)+9.*sin(u*9.+i*.68)
			crack.append(origin.lerp(n*R,u)+n.orthogonal()*dist)
		crack.append(n*R)
		_breaks.append(crack)
	rng.seed=427+day*231
	var shuffle=[0,1,2,3]
	for i in [3,2,1]:
		var j=rng.randi_range(0,i)
		var x=shuffle[j]
		shuffle[j]=shuffle[i]
		shuffle[i]=x
	for i in 4:
		var next=(i+1)%4
		var polygon=_breaks[i].duplicate()
		var span=fposmod(a[next]-a[i],TAU)
		for k in range(1,52):polygon.append(Vector2.from_angle(a[i]+span*k/52.)*R)
		for k in range(_breaks[next].size()-1,0,-1):polygon.append(_breaks[next][k])
		var box=Rect2(polygon[0],Vector2.ZERO)
		for p in polygon:box=box.expand(p)
		var origin_i=box.get_center()
		_origins.append(origin_i)
		for j in polygon.size():polygon[j]-=origin_i
		_shapes.append(polygon)
		_homes.append(SLOTS[shuffle[i]])
		_position.append(grip(i))
		turns[i]=0 if review else posmod(shuffle[i]+day*3,4)
		_angles.append(turns[i]*ANGLE)
		_targets.append(_angles[i])
	for i in 78:
		var x=lerpf(-213.,213.,i/77.)
		_salt.append(Vector2(x,rng.randf_range(-3.,3.)+sin(.08*x)*1.4))

func _create_piece(i):
	var group=Node2D.new()
	_groups.append(group)
	add_child(group)
	var shadow=Polygon2D.new()
	shadow.polygon=_shapes[i]
	shadow.color=Color("01131e80")
	group.add_child(shadow)
	var back=Polygon2D.new()
	back.polygon=_shapes[i]
	back.color=Color("957456")
	group.add_child(back)
	var side=Polygon2D.new()
	side.polygon=_shapes[i]
	side.color=Color("e7bf8e")
	group.add_child(side)
	var face=Polygon2D.new()
	face.z_index=1
	face.polygon=_shapes[i]
	var uv=PackedVector2Array()
	for p in _shapes[i]:uv.append((p+_origins[i]+Vector2.ONE*R)*(TEXTURE_SIZE/(R*2.)))
	face.uv=uv
	face.texture=_painting.get_texture()
	face.material=_brush_mat if i==0 else _brush_mat.duplicate()
	group.add_child(face)
	var edge=Line2D.new()
	edge.z_index=2
	edge.width=1.75
	edge.points=_shapes[i]
	edge.closed=true
	edge.joint_mode=Line2D.LINE_JOINT_ROUND
	edge.antialiased=true
	group.add_child(edge)
	_surfaces.append([shadow,back,side,face.material,edge])

func _sound(label,volume,pitch):
	if game and game.get("sounds"):game.sounds.play(label,volume,pitch)

func _notice(text):
	_hint=text
	_until=_clock+2.6

func _goto(step):
	phase=step
	_stage=0.
	_until=0.
	_hover=-1
	_clear()

func _complete():
	quality=clampi(3-misses/2,1,3)
	_sound("ding",-16.,1.189)
	_goto("done")

func playable():
	return review and phase=="done" and game.story.m>8

func _close(ok,play=false):
	if _done:return
	_done=true
	_clear()
	set_process_input(false)
	set_process(false)
	var result={}
	if ok and not review and phase=="done":
		result={"motif":motif,"quality":quality,"day":day,"misses":misses}
		if not practice:
			result.level=int(LEVEL)
			result.minute=21
	if play and playable():result={"replay":true}
	finished.emit(result)

func _turn(i,d=1):
	if phase!="join" or filled[i]:return
	selected=i
	turns[i]=posmod(turns[i]+d,4)
	_targets[i]+=d*ANGLE
	_until=0.
	_sound("seed",-17.,.76+turns[i]*.155)

func _drop(i,end,keyboard=false):
	if phase!="join" or filled[i]:return
	var right=keyboard or socket(i).distance_to(end)<97. or end.distance_to(CENTER)<60.
	if turns[i]==0 and right:
		filled[i]=true
		_spark[i]=_clock
		_sound("plucked",-14.,[.84,1.,1.26,1.498][filled.count(true)-1])
		_until=0.
		selected=filled.find(false)
		if selected==-1:_goto("firing")
	elif keyboard or end.distance_to(CENTER)<311.:
		if not keyboard:misses+=1
		if turns[i]!=0:_notice("弧边朝外。轻点瓷片转个方向，再合上青花。")
		else:_notice("方向对了。看看哪两处花纹能连上。")
		_sound("plucked",-22.,.61)
	else:_notice("把瓷片放进木圈里。")

func _release_rail(i,via_key=false):
	if absf(offsets[i])<=14.:
		aligned[i]=true
		offsets[i]=0.
		rail=aligned.find(false)
		_sound("plucked",-13.,1.189 if rail>=0 else 1.498)
		if rail==-1:
			rail=i
			_goto("reveal")
	elif not via_key:
		misses+=1
		_notice("白痕在蓝线下面，往上推一点。" if offsets[i]>0 else "白痕还在蓝线上面，再放下一点。")
		_sound("seed",-17.,.87)

func _clear():
	_pointer=NO_ID
	_action=NO_BUTTON
	_delta=Vector2.ZERO
	_slipped=false

func _cancel():
	if _action==SLIDE:offsets[rail]=_before
	_clear()
	_hover=-1
	_key=false

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		_cancel()

func _hit(p):
	if EXIT.has_point(p):return BACK
	if playable() and AGAIN.has_point(p):return PLAY
	if phase=="done" and NEXT.has_point(p):return FINISH
	if phase=="join":
		if TIPS.has_point(p):return HELP
		if assist and socket(selected).distance_to(p)<78.:return FIT
		for i in 4:
			if filled[i]:continue
			var d=p-grip(i)
			if d.length()<55. or Geometry2D.is_point_in_polygon(d.rotated(-_angles[i]),_shapes[i]):return i
			if absf(d.x)<118. and absf(d.y)<109.:return i
	elif phase=="align":
		for i in 2:
			if not aligned[i] and (absf(p.x-pin(i).x)<114. and absf(p.y-LEVEL)<172. or pin(i).distance_to(p)<99.):return i
	return NO_BUTTON

func _press(id,p):
	if _pointer!=NO_ID:return
	var target=_hit(p)
	if target==NO_BUTTON:return
	_key=false
	_pointer=id
	_start=p
	_action=target
	if target>=0 and phase=="join":
		selected=target
		_action=CARRY
		_until=0.
		_sound("seed",-22.,1.35)
	elif target>=0 and phase=="align":
		rail=target
		_action=SLIDE
		_before=offsets[rail]
		_until=0.

func _move(p):
	_delta=p-_start
	_slipped=_slipped or _delta.length()>13.
	if _action==CARRY and _slipped:
		_position[selected]=(grip(selected)+_delta).clamp(Vector2(68,66),Vector2(1212,716))
	elif _action==SLIDE:
		offsets[rail]=clampf(_before+_delta.y,-112.,112.)

func _lift(p):
	_move(p)
	var match_target=_hit(p)==_action
	var action=_action
	var moved=_slipped
	_clear()
	match action:
		CARRY:
			if moved:_drop(selected,_position[selected])
			else:_turn(selected)
		FIT:
			if match_target and not moved:
				if turns[selected]==0:_drop(selected,socket(selected))
				else:_turn(selected)
		SLIDE:_release_rail(rail)
		BACK:
			if match_target:_close(false)
		PLAY:
			if match_target:_close(false,true)
		FINISH:
			if match_target:_close(true)
		HELP:
			if match_target:
				assist=not assist
				_until=0.
				_sound("seed",-17.,1.14)

func _cycle(d):
	for j in range(1,5):
		var n=posmod(selected+j*d,4)
		if not filled[n]:
			selected=n
			return

func _keyboard(e):
	if not e.pressed:return
	var code=e.keycode
	if e.echo and (phase!="align" or code not in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]):return
	if code==KEY_ESCAPE:
		_close(false)
		return
	if _pointer!=NO_ID:return
	_key=true
	var act=code in [KEY_E,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
	if phase=="join":
		if code in [KEY_1,KEY_2,KEY_3,KEY_4]:
			var i=_homes.find(SLOTS[code-KEY_1])
			if not filled[i]:selected=i
		elif code in [KEY_UP,KEY_TAB,KEY_DOWN]:_cycle(-1 if code==KEY_UP else 1)
		elif code in [KEY_RIGHT,KEY_D,KEY_R]:_turn(selected)
		elif code in [KEY_LEFT,KEY_A,KEY_Q]:_turn(selected,-1)
		elif code==KEY_H:assist=not assist
		elif act:_drop(selected,socket(selected),true)
	elif phase=="align":
		if code in [KEY_RIGHT,KEY_LEFT,KEY_D,KEY_A,KEY_TAB]:
			if not aligned[1-rail]:rail=1-rail
		elif code in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]:
			offsets[rail]=clampf(offsets[rail]+(-8. if code in [KEY_UP,KEY_W] else 8.),-112.,112.)
			_until=0.
		elif act:_release_rail(rail)
	elif playable() and code==KEY_R:_close(false,true)
	elif phase=="done" and act:_close(true)

func _input(e):
	if _done or not is_visible_in_tree():return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		_keyboard(e)
		return
	if not (e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag):return
	get_viewport().set_input_as_handled()
	if e.device==InputEvent.DEVICE_ID_EMULATION:return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
	var p=get_global_transform_with_canvas().affine_inverse()*e.position
	var id=-1 if e is InputEventMouse else e.index
	if e is InputEventMouseMotion or e is InputEventScreenDrag:
		if id==_pointer:_move(p)
		elif id==-1 and _pointer==NO_ID:_hover=_hit(p)
		return
	if e.canceled:
		if _pointer==id:_cancel()
	elif e.pressed:_press(id,p)
	elif _pointer==id:_lift(p)

func _process(dt):
	if _done:return
	dt=minf(dt,.084)
	_clock+=dt
	_stage+=dt
	if phase=="firing" and _stage>.89:
		if practice:_complete()
		else:_goto("align")
	elif phase=="reveal" and _stage>.54:_complete()
	if _next<=_clock or _pointer!=NO_ID:
		_refresh(minf(.09,_clock-_last_draw))
		_last_draw=_clock
		_next=_clock+.024

func _wall():
	if phase=="join" or practice:return 0.
	if phase=="firing":return smoothstep(.26,.875,_stage)
	return 1.

func _pivot():
	var shift=Vector2(-243.*viewing,(offsets[0]+offsets[1])*.5)
	return Vector2(640.,LEVEL)+shift

func _tilt():
	return atan2(offsets[1]-offsets[0],652.)

func _center():
	return _pivot()-Vector2(0,SALT).rotated(_tilt())

func _refresh(dt):
	var wall=_wall()
	if phase=="done" and not practice and not review:viewing=smoothstep(0.,.5,_stage)
	_backdrop.set_shader_parameter("age",fmod(_clock,120.))
	_backdrop.set_shader_parameter("wall",wall)
	_backdrop.set_shader_parameter("trace",float(aligned.count(true))*.5)
	for i in 4:
		var group=_groups[i]
		var carried=_action==CARRY and selected==i
		var hot=phase=="join" and not filled[i] and (selected==i and (_key or assist) or _hover==i or carried)
		var glowing=maxf(0.,1.-(_clock-_spark[i])/.46)
		var spin=_tilt()*wall
		var rest=grip(i)
		if filled[i]:rest=rest.lerp(_center()+_origins[i].rotated(_tilt()),wall)
		var desired=_targets[i]+spin
		if wall>=1.:
			_position[i]=rest
			_angles[i]=desired
		else:
			if not carried:_position[i]=_position[i].lerp(rest,1.-exp(-27.*dt))
			_angles[i]=move_toward(_angles[i],desired,dt*14.5)
		group.position=_position[i]
		group.rotation=_angles[i]
		group.z_index=7 if carried else (1 if filled[i] else 4)
		var ink=_surfaces[i]
		var down=Vector2.DOWN.rotated(-group.rotation)
		ink[0].position=Vector2(12.,27.).rotated(-group.rotation) if carried else Vector2(4.,12.).rotated(-group.rotation)
		ink[1].position=down*7.
		ink[2].position=down*4.
		ink[3].set_shader_parameter("hover",1. if hot else glowing)
		ink[3].set_shader_parameter("glimmer",fmod(_clock*.72,5.9)-2.)
		ink[4].default_color=(GOLD if hot else Color("f4c077")) if not filled[i] else Color("a06b2c").lerp(GOLD,.46+.53*glowing)
		ink[4].width=3.5 if hot else (2.2 if filled[i] else 1.52)
	_tray.modulate=Color(Color.WHITE,1.-wall)
	_tray.visible=wall<1.
	_overlay.z_index=10
	_overlay.queue_redraw()

func _draw_tray():
	if review:return
	_base.draw_circle(CENTER+Vector2(9,18),265.,Color("030f1859"),true,-1,true)
	_base.draw_circle(CENTER+Vector2(4,9),260.,Color("2f1f1b"),true,-1,true)
	_base.draw_circle(CENTER,259.,Color("ab5927"),true,-1,true)
	for row in [[257.,3.1,"e9a653"],[252.,3.3,"d18340"],[247.,4.9,"844225"],[243.,2.25,"f3bb70"],[238.,6.3,"813d1d"],[234.,2.4,"ffd497"]]:
		_base.draw_arc(CENTER,row[0],0.,TAU,191,Color(row[2]),row[1],true)
	_base.draw_arc(CENTER,250.,-2.92,-1.47,92,Color("ffcc7c"),6.,true)
	_base.draw_arc(CENTER,250.,-2.63,-1.76,78,Color("fff2ad"),1.89,true)
	_base.draw_circle(CENTER,233.,Color("542815"),true,-1,true)
	_base.draw_circle(CENTER+Vector2(0,3),229.,Color("a3643c"),true,-1,true)
	_base.draw_circle(CENTER,224.,Color("553d31"),true,-1,true)
	_base.draw_circle(CENTER,220.,Color("644f3e"),true,-1,true)
	for k in 59:
		var a1=-1.61+k*.29
		_base.draw_arc(CENTER,13.+k*3.55,a1,a1+2.38,52,Color("d4995b2e"),1.3,true)
	for i in 4:
		var points=PackedVector2Array()
		for p in _breaks[i]:points.append(p+CENTER)
		_base.draw_polyline(points,Color("2c1d1b"),6.5,true)
		_base.draw_polyline(points,Color("ffce80"),2.15,true)
		var start=TAU*i/4.-.166
		_base.draw_arc(CENTER,245.,start-.074,start+.074,12,Color("f8c071"),13.,true)
		_base.draw_arc(CENTER,245.,start-.027,start+.027,12,Color("713113"),8.,true)
		if not filled[i]:
			var color=Color("ffdd9872")
			_base.draw_circle(socket(i),3.,color)
			for n in 8:
				var theta=n*PI*.25
				_base.draw_arc(socket(i),12.,theta,theta+.56,7,color,1.65,true)
			# A chalk image on the joiner's block lets a player follow brush
			# strokes without having to read numbers or match identical colors.
			var uv=PackedVector2Array()
			var pts=PackedVector2Array()
			for p in _shapes[i]:
				uv.append((p+_origins[i]+Vector2.ONE*R)/(R*2.))
				pts.append(p+socket(i))
			_base.draw_colored_polygon(pts,Color(Color.WHITE,.22),uv,_painting.get_texture())
func _rect(r,tint,radius=25,edge=Color.TRANSPARENT):
	var key=[tint,radius,edge]
	if not _styles.has(key):
		var s=StyleBoxFlat.new()
		s.bg_color=tint
		s.set_corner_radius_all(radius)
		if edge.a>0.:
			s.border_color=edge
			s.set_border_width_all(2)
		_styles[key]=s
	_overlay.draw_style_box(_styles[key],r)

func _circle(p,r,c):
	_overlay.draw_texture_rect(_disk,Rect2(p-Vector2.ONE*r,Vector2.ONE*(2.*r)),false,c)

func _arc(p,r,a,z,c,w=2.):
	_overlay.draw_arc(p,r,a,z,80,c,w,true)

func _line(a,b,c,w=2.):
	_overlay.draw_line(a,b,c,w,true)

func _text(p,v,sz,c,middle=false,bold=false):
	var x=FONT.get_string_size(v,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*.5 if middle else 0.
	var q=(p+Vector2(-x,(FONT.get_ascent(sz)-FONT.get_descent(sz))*.5)).round()
	_overlay.draw_string(FONT,q,v,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)
	if bold:_overlay.draw_string(FONT,q+Vector2(.82,0),v,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func _glint(at,r,c):
	if r<.4:return
	var points=PackedVector2Array()
	for j in 8:
		points.append(at+Vector2(.71,1.)*Vector2.from_angle(j*TAU/8.)*r*(.24 if j%2 else 1.))
	_overlay.draw_colored_polygon(points,c)

func _tick(at,c):
	var pts=PackedVector2Array([at+Vector2(-10,-1),at+Vector2(-3,6),at+Vector2(11,-8)])
	_overlay.draw_polyline(pts,c,4.1,true)

func _tray_highlight():
	for i in 4:
		if not filled[i]:
			if _key:
				var q=grip(i)+Vector2(-132. if grip(i).x<640. else 132.,-76.)
				_circle(q,22.,GOLD if i==selected else INK)
				_text(q,str(SLOTS.find(_homes[i])+1),24,INK if i==selected else CREAM,true,true)
			if selected==i and (_action==CARRY or _key or assist):
				var ready=turns[i]==0
				var pts=PackedVector2Array()
				for p in _shapes[i]:pts.append(socket(i)+p*.958)
				var c=MINT if ready else GOLD
				if assist or _key or _position[i].distance_to(socket(i))<97.:
					_overlay.draw_colored_polygon(pts,Color(c,.13))
					pts.append(pts[0])
					_overlay.draw_polyline(pts,Color(c,.91),3.,true)
					var q=socket(i)
					if (_position[i]-q).length_squared()>66.*66.:
						_circle(q,25.,INK)
						if ready:_tick(q,MINT)
						else:
							_arc(q,12.,-PI*.51,PI*1.16,c,3.25)
							_line(q+Vector2(2,-12),q+Vector2(-4,-18),c,3.6)
							_line(q+Vector2(2,-12),q+Vector2(-4,-6),c,3.6)
			continue
		var q=_homes[i]
		_tick(q,Color("bde0d94d"))
		var t=_clock-_spark[i]
		if t<.6:
			for j in 11:
				var v=Vector2.from_angle(j*2.4)
				var p=socket(i)+v*(32.+96.*t)
				_glint(p,(1.-t/.6)*(7.+j%3*3.),Color("fff2b4"))
	if phase=="firing" and not practice:return
	for i in 4:
		if not filled[i] or not filled[(i+3)%4]:continue
		var pts=PackedVector2Array()
		for p in _breaks[i]:pts.append(p+CENTER)
		_overlay.draw_polyline(pts,Color("f5be66"),2.8,true)
		_overlay.draw_polyline(pts,Color("fff4ac"),1.18,true)
		var t=_clock-maxf(_spark[i],_spark[(i+3)%4])
		if t<=.66:
			for j in 16:
				_glint(pts[j],maxf(0.,1.-absf(j/16.-t*1.6)*11.)*16.,Color("fff2b4"))

func _waterline():
	var a=_wall()
	if a<=0.:return
	var parent_at=_pivot()
	var angle=_tilt()
	_overlay.draw_set_transform(parent_at,angle)
	# Dried salt is distinct from the two brass clips and the blue chalk line.
	for i in 4:
		var seams=PackedVector2Array()
		for p in _breaks[i]:seams.append(p-Vector2(0,SALT))
		_overlay.draw_polyline(seams,Color(GOLD,a),2.,true)
	var points=PackedVector2Array(_salt)
	_overlay.draw_polyline(points,Color("4d675a",.86*a),14.,true)
	_overlay.draw_polyline(points,Color("abcbd2",.95*a),10.,true)
	_overlay.draw_polyline(points,Color("fffbe6",a),6.2,true)
	for i in _salt.size():
		var p=_salt[i]+Vector2(.8*sin(i),sin(i*2.731)*5.91)
		_circle(p,1.33+(i%5)*.41,Color("fffffc",a))
		if i%13==0:_glint(p,4.+7.*sin(i+_clock*2.),Color(Color.WHITE,a))
	_overlay.draw_set_transform(Vector2.ZERO)
	if phase in ["firing","done"]:return
	for i in 2:
		var sign_x=1 if i==0 else -1
		var q=pin(i)
		var w=water(i)
		var d=Vector2.from_angle(angle)*214.
		var close=absf(offsets[i])<=14.
		var picked=rail==i and (_key or _action==SLIDE)
		_rect(Rect2(w-Vector2(14,153),Vector2(28,306)),Color("351e1be3"),13,Color("cf9450"))
		_rect(Rect2(w-Vector2(4,135),Vector2(8,270)),Color("140f1be3"),4)
		_rect(Rect2(w-Vector2(38,7),Vector2(76,14)),BLUE,6)
		for k in range(-6,7):
			if k==0:continue
			var x=sign_x*22.
			_line(w+Vector2(x,k*21.),w+Vector2(x+sign_x*(17. if k%3==0 else 8.),k*21.),Color("ffdcab"),2.27)
		_line(parent_at-d*sign_x,q,Color("331c14"),10.)
		_line(parent_at-d*sign_x,q,CREAM,5.6)
		_circle(q+Vector2(0,5),42.,Color("301d19b5"))
		_circle(q,42.,Color("803812"))
		_circle(q,40.,MINT if close else GOLD)
		_circle(q,35.,Color("207e6f") if close else INK)
		_arc(q,29.,0,TAU,Color("fbeece90"),1.5)
		if close:_tick(q,MINT)
		else:
			for n in [-1.,1.]:
				_line(q+Vector2(-11.,n*9.),q+Vector2(0.,n*19.),GOLD,3.)
				_line(q+Vector2(0.,n*19.),q+Vector2(11.,n*9.),GOLD,3.)
			_line(q+Vector2(-13,0),q+Vector2(13,0),CREAM,3.)
		if picked:_arc(q,49.+sin(_clock*4.)*2.,0.,TAU,MINT,3.4)
		if not aligned[i]:
			var tip=w-Vector2(sign_x*97.,0.)
			_rect(Rect2(tip-Vector2(52,28),Vector2(104,56)),INK,17,BLUE)
			_text(tip,"齐了" if close else "蓝线",22,BLUE,true,true)
	if phase=="reveal":
		var t=minf(1.,_stage/.48)
		_glint(Vector2(394.+t*492.,LEVEL),30.*sin(t*PI),Color("fff5be"))

func _ledger():
	if phase!="done" or practice or viewing<.24:return
	var p=Vector2(717.+(1.-viewing)*260.,160.)
	var r=Rect2(p,Vector2(449,398))
	_rect(Rect2(p+Vector2(7,14),r.size),Color("3c1f1770"),19)
	_rect(r,Color("f9ddb1"),20,Color("b46b34"))
	_rect(r.grow(-7),Color("fff1d3"),16,Color("ddb17f"))
	_line(p+Vector2(27,103),p+Vector2(422,103),Color("ca945e"),2.7)
	_line(p+Vector2(27,109),p+Vector2(422,109),Color("deb787"),1.52)
	for i in 2:
		var q=p+Vector2(43.+363.*i,13.)
		_circle(q,10.,Color("b37242"))
		_circle(q-Vector2(1,2),5.,GOLD)
		_circle(q+Vector2(-3,-4),2.,CREAM)
	_text(p+Vector2(39,56),"下湾旧水尺",30,INK,false,true)
	_text(p+Vector2(41,84),"沈  砚     /     窑  墙  留  痕",17,Color("7a633f"))
	_rect(Rect2(p+Vector2(345,31),Vector2(58,58)),RED,8)
	_rect(Rect2(p+Vector2(349,35),Vector2(50,50)),Color.TRANSPARENT,6,CREAM)
	_text(p+Vector2(374,60),"窑",30,CREAM,true,true)
	var labels=["末班船离岸","内闸开启","海水到窑墙"]
	var records=["船票","值班簿","水尺"]
	for i in 3:
		var y=155.+69.*i
		var c=RED if i==2 else INK
		_line(p+Vector2(33,y+32),p+Vector2(416,y+32),Color("d8b184"),1.26)
		_text(p+Vector2(39,y),["18:12","18:16","18:21"][i],30,c,false,true)
		_text(p+Vector2(157,y),labels[i],25,c,false,true)
		_text(p+Vector2(365,y),records[i],19,Color("7a633f"),true)
	_text(p+Vector2(224,355),"从开内闸到水上墙，隔了多久？",24,RED,true,true)

func _header():
	_rect(Rect2(36,23,326,66),INK,23,Color("dcba7577"))
	_arc(Vector2(74,55),17.,0,TAU,GOLD)
	_arc(Vector2(74,55),11.,0,TAU,GOLD)
	_line(Vector2(75,38),Vector2(68,56),GOLD,2.5)
	_line(Vector2(68,56),Vector2(90,56),GOLD,2.5)
	_line(Vector2(68,56),Vector2(77,69),GOLD,2.5)
	_text(Vector2(110,55),"青瓷坡",26,CREAM,false,true)
	_line(Vector2(214,44),Vector2(214,66),Color("ddbe70a4"))
	var nameplate="补盘" if phase in ["join","firing"] else "比水痕"
	if phase=="done":nameplate="旧水尺" if not practice else "合缝"
	_text(Vector2(238,55),nameplate,25,GOLD,false,true)
	_rect(EXIT,INK if _hover!=BACK else Color("20605a"),27,Color("acc5ad9e"))
	_text(EXIT.get_center(),"×   合上" if review else "×   离开",25,CREAM,true,true)
	if phase in ["join","firing"]:
		_rect(Rect2(488,23,304,61),DEEP,24,Color("e9c38365"))
		_text(Vector2(517,54),MOTIFS[motif]+"纹",24,CREAM,false,true)
		for j in 4:
			var pt=Vector2(635.+38.*j,55.)
			_circle(pt,11.5,MINT if filled[j] else Color("e9cc9b"))
			if not filled[j]:_circle(pt,8.5,DEEP)
			else:_tick(pt,INK)
	elif phase=="done":
		_rect(Rect2(525,23,231,66),DEEP,25,Color("d3b17790"))
		_text(Vector2(640,55),("第 %d 日" % day) if review else (MOTIFS[motif]+"纹" if practice else "窑墙上的时刻"),23,CREAM,true,true)

func _caption():
	_rect(Rect2(37,641,1206,144),DEEP,31,Color("c7b56d8e"))
	var title="沈砚    /    修补"+MOTIFS[motif]+"纹盘"
	var hint="轻点瓷片旋转，拖进木圈，让青花接起来。"
	var hot=_hover==HELP or _action==HELP
	if phase=="join":
		var on=_key or assist
		_rect(TIPS,(GOLD if hot else Color("f9dfa8")) if on else INK,28,Color("cebd86"))
		_text(TIPS.get_center(),"收起提示" if assist else "看一眼落位",24,INK if on else CREAM,true,true)
		if _key:
			title="1 至 4 换片    ·    左右键转动    ·    空格试合"
			hint="青花方向合适，按空格把这片放进去。" if turns[selected]==0 else "弧边朝木圈外，转到合适的方向。"
		elif _action==CARRY and _slipped:
			if _position[selected].distance_to(socket(selected))<97.:
				hint="到这儿了，松手合缝。" if turns[selected]==0 else "缝还没对好，松开后轻点转一转。"
			else:hint="沿着瓷片上的青花，找木圈里相接的笔画。"
		elif assist:
			hint="点盘中金色箭头旋转，变绿再点一次合缝。"
		elif not _touch:title+="       1 – 4 选片    ·    左右键转动    ·    空格试合"
	elif phase=="firing":
		title="窑边的旧手艺"
		hint="四片都合上了，沿着裂纹走一道金线。" if practice else "合上了。你看，这道白痕也跟着接起来了。"
	elif phase in ["align","reveal"]:
		title="沈砚    /    当年的窑墙"
		hint="上下拖动两边的铜扣，让盘上白痕接住蓝线。"
		if not _touch or _key:title+="     左右选扣   ·   上下移动   ·   空格扣紧"
		if aligned.has(true):hint="一边扣好了。再把另一头的白痕对准蓝线。"
		if phase=="reveal":hint="盘边结的白盐，和窑墙上的水痕一样高。"
	else:
		title="手账    /    青花旧盘" if review else "沈砚    /    一道白痕"
		hint="开闸时，水还没到这里。它走的是哪条路？"
		if practice:
			title="沈砚    /    "+MOTIFS[motif]+"纹盘"
			hint=["缝都合上了。搁一宿，等金漆干透。","船还在水面上，这回月亮也圆了。","一尾从上游来，一尾打下游去。总算又碰面了。","燕子飞过了裂痕。还是从前那片云。","雨脚刚落到船头。这盘子，可以交还给人家了。"][motif]
		if playable():
			hint="再试一回山脚的水路。"
			_rect(AGAIN,INK,27,GOLD)
			_text(AGAIN.get_center(),"陶槽挑战",25,CREAM,true,true)
		_rect(NEXT,Color("ffda96") if _hover==FINISH or _action==FINISH else GOLD,27)
		_text(NEXT.get_center(),"返回手账" if review else ("交给沈砚" if practice else "收好记录"),28,INK,true,true)
	if _until>_clock:hint=_hint
	_text(Vector2(73,683),title,22,GOLD,false,true)
	_text(Vector2(72,737),hint,28,CREAM,false,true)

func _draw_overlay():
	if phase=="join" or phase=="firing" or practice:_tray_highlight()
	_waterline()
	_ledger()
	for j in 19:
		var t=fmod(41.*j+_clock*12.3,532.)
		var p=Vector2(62.+fmod(j*247.,1154.)+13.*sin(j+_clock*.8),620.-t)
		if absf(p.x-640.)<267. or phase=="done":continue
		_circle(p,2.+sin(j),Color("fff1bd",.25+.24*sin(_clock*1.25+j)))
	_header()
	_caption()
