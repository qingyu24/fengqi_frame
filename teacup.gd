extends Control

signal fired(pattern:Dictionary)
signal closed()
var game
var guest:int=-1
var design:Dictionary={}

const Paint=preload("res://teacup_paint.gd")
const Studio=preload("res://teacup_studio.gd")
const Cup=preload("res://teacup_model.gd")
const PEOPLE=preload("res://town.gd").PEOPLE
const FONT=preload("res://NotoFarm.ttf")
const WORK=Rect2(36,116,704,534)
const BACK=Rect2(36,30,137,68)
const TURN=Rect2(36,679,151,85)
const FACE=Rect2(199,679,145,85)
const UNDO=Rect2(356,679,145,85)
const RANDOM=Rect2(513,679,166,85)
const CLEAR=Rect2(691,679,182,85)
const FIRE=Rect2(899,679,346,85)
const CONFIRM=Rect2(823,507,358,86)
const EDIT=Rect2(823,401,358,84)
const TOGETHER=Rect2(1068,28,166,65)
const BAND=Rect2(1031,124,187,54)
const PALE=Color("fff7de")
const MILK=Color("fffaf0")
const INK=Color("253e3b")
const MOSS=Color("1f6b59")
const DEEP=Color("144e47")
const GOLD=Color("efbf72")
const LIGHT=Color("bee2be")
const RIM=Color("e3c799")
const RED=Color("ac462c")
const SOFT=Color("806953")
const BAND_NAME=["雨点","潮纹","珠链","素线"]
const FRIEND_ART=[5,4,6,2,3,1,5,4,7,7,4,3]
const REPLIES=["青叶夹进信里，寄去春天。","树桩旁也会开出小花。","橘子和草莓，能熬出好酱。","画一只守着烤炉的兔子。","小鱼来给白帆领航了。","猫咪也得看看小鸡。","留一片绿荫给白鹭。","窑火里，一朵花开了。","再盖一颗星，算数了。","纸鸢飞到星星那儿啦！","听，花开也有声音。","小鱼会带你找到珍珠。"]
const VOICES=["画一封不用写地址的信吧。","年轮就像一圈圈的生日。","我把第一颗熟橘子留给你。","烤麦子的香味，画得出来吗？","让白帆停在你的杯沿吧。","看，小鸡也想来踩个脚印。","留一片浅滩给歇脚的白鹭。","等窑火凉了，釉色才会亮。","这是我给你盖的小小印章。","我想让纸鸢飞过杯子那一头。","喝茶碰杯，也能敲出钟声。","潮水退了，珍珠还在这里。"]
var mobile=false
var paint=Paint.new()
var studio=Studio.new()
var view=SubViewport.new()
var icons=[]
var styles={}
var history=[]
var rng=RandomNumberGenerator.new()
var tool="ink"
var ink=0
var size_id=1
var seal=0
var yaw=0.
var goal=0.
var mode="edit"
var hand_id=-2
var grabbed=""
var press_at=Vector2.ZERO
var start_angle=0.
var active=PackedVector2Array()
var budget=0
var note=""
var note_for=0.
var done=false
var glimmer=0.
var glint=Vector2.ZERO
var reply_time=0.

func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	mouse_filter=Control.MOUSE_FILTER_STOP
	size=Vector2(1280,800)
	position=Vector2.ZERO
	rng.randomize()
	mobile=OS.has_feature("mobile") or OS.has_feature("web")
	if guest<0:guest=Paint.clean(design).guest
	guest=clampi(guest,0,11)
	var draft=Paint.recipe(guest) if design.is_empty() else Paint.clean(design)
	if draft.guest!=guest:
		for mark in draft.marks:
			if not mark[2] is String and mark[0]==0:mark[0]=8+draft.guest
		draft.guest=guest
	ink=4 if draft.glaze==4 else 0
	paint.setup(draft,384)
	for i in 8:icons.append(Paint.new().icon(i,guest))
	view.size=Vector2i(WORK.size)
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	if not mobile:view.msaa_3d=Viewport.MSAA_2X
	add_child(view)
	view.add_child(studio)
	studio.setup(self)
	_render()

func _sound(key,tone=1.):
	if game!=null and game.get("sounds")!=null:game.sounds.play(key,-17.,tone)

func _render():
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	queue_redraw()

func _say(s):
	note=s
	note_for=2.3
	queue_redraw()

func _process(dt):
	if done:return
	if glimmer>0.:
		glimmer-=dt
		queue_redraw()
	if reply_time>0.:
		reply_time-=dt
		if reply_time<=0.:queue_redraw()
	if note_for>0.:
		note_for-=dt
		if note_for<=0.:queue_redraw()
	if absf(yaw-goal)>.0001:
		yaw=lerpf(yaw,goal,1.-exp(-dt*14.))
		if absf(goal-yaw)<.0005:yaw=goal
		studio.cup.rotation.y=yaw
		_render()
	if paint.dirty:
		paint.flush()
		_render()

func _keep():
	history.append(paint.data.duplicate(true))
	if history.size()>24:history.pop_front()

func _refresh():
	paint.repaint()
	paint.flush()
	Cup.coat(studio.cup,paint)
	_render()

func _exit():
	if done:return
	done=true
	set_process(false)
	set_process_input(false)
	closed.emit()

func _fire():
	if done or mode!="fire":return
	done=true
	set_process(false)
	set_process_input(false)
	_sound("coin",1.183)
	fired.emit(paint.data.duplicate(true))

func _reset_hand():
	hand_id=-2
	grabbed=""
	active=PackedVector2Array()

func _complete(cancel=false):
	if grabbed=="ink" and not active.is_empty():
		if cancel:_refresh()
		else:
			_keep()
			paint.data.marks.append([ink,size_id,Paint.pack(active)])
			paint.flush()
			_render()
	_reset_hand()

func _dot(uv):
	if active.size()>=budget:
		_say("笔迹已经画满了，可以撤销一笔")
		return
	var prev=uv if active.is_empty() else active[active.size()-1]
	var dist=absf(uv.x-prev.x)
	var step=Vector2(minf(dist,1.-dist)*3.,uv.y-prev.y)
	if active.size()>0 and step.length()<.008:return
	# Normalize to exactly the same grid used after JSON round-trip.
	uv=Vector2(roundf(uv.x*65535.)/65535.,roundf(uv.y*255.)/255.)
	if active.is_empty():prev=uv
	active.append(uv)
	paint.stroke(prev,uv,ink,size_id)

func _together():
	if paint.data.marks.size()>=Paint.MAX_MARKS:
		_say("图案已满，撤销一笔后再试")
		return
	# Look for room on this side, favouring open areas away from the
	# visitor's seal or a recent brush stroke. The gesture is undoable.
	var choices=[Vector2(116,-38),Vector2(-116,-47),Vector2(104,56),Vector2(-104,52),Vector2(0,13),Vector2(49,-52),Vector2(-45,55)]
	var best=-1000.
	var mark=Vector2(.5,.47)
	var occupied=[]
	for item in paint.data.marks:
		if item[2] is String:
			var pts=Paint.unpack(item[2])
			for i in range(0,pts.size(),5):occupied.append(Vector3(pts[i].x,pts[i].y,.018))
		else:
			var rad=.27 if item[0]==0 or item[0]>=8 else .14 if item[0]<=3 else .094
			occupied.append(Vector3(item[1]/65535.,item[2]/255.,rad))
	for delta in choices:
		var at=Vector2(353,407)+delta
		var uv=studio.uv(at)
		if uv.x<0.:continue
		var gap=.38
		for item in occupied:
			var dx=absf(uv.x-item.x)
			gap=minf(gap,Vector2(minf(dx,1.-dx)*3.,uv.y-item.y).length()-item.z)
		if gap>best:
			best=gap
			mark=uv
			glint=at
	_keep()
	paint.data.marks.append([FRIEND_ART[guest],roundi(mark.x*65535.),roundi(mark.y*255.)])
	goal=yaw
	_refresh()
	_sound("ding",1.+guest*.024)
	glimmer=.617
	reply_time=4.3
	_say(PEOPLE[guest][0]+"添上了"+Paint.LABELS[FRIEND_ART[guest]]+"，不满意可以撤销")

func _begin(at):
	if not WORK.has_point(at):return
	press_at=at
	var uv=studio.uv(at)
	if tool=="turn" or uv.x<0.:
		goal=yaw
		start_angle=yaw
		grabbed="turn"
		return
	goal=yaw
	if paint.data.marks.size()>=Paint.MAX_MARKS:
		_say("杯面已经画满了，撤销后可以再画")
		return
	if tool=="seal":
		glimmer=.42
		glint=at
		var pad=[.27,.169,.169,.169,.119,.119,.119,.119][seal]
		_keep()
		paint.data.marks.append([seal,roundi(uv.x*65535.),roundi(clampf(uv.y,.059+pad,.916-pad)*255.)])
		_refresh()
		_sound("seed",.664+seal*.067)
	else:
		budget=paint.remaining()
		if budget<1:
			_say("笔迹已满，可以压印或撤销一笔")
			return
		grabbed="ink"
		_dot(uv)

func _move(at):
	match grabbed:
		"turn":
			yaw=start_angle+(at.x-press_at.x)*.009
			goal=yaw
			studio.cup.rotation.y=yaw
			_render()
		"ink":
			var uv=studio.uv(at)
			if uv.x>=0. and WORK.has_point(at):_dot(uv)
			else:_complete()

func _swatch(i,brush):
	return Vector2(812.+i*76.,312. if brush else 212.)

func _tile(i):
	return Rect2(781.+(i%4)*112.,459.+(i/4)*89.,104.,83.)

func _locate(at):
	if mode!="edit":
		if EDIT.has_point(at) or BACK.has_point(at):return "edit"
		if CONFIRM.has_point(at):return "yes"
		if WORK.has_point(at):return "inspect"
		return ""
	for b in [[TOGETHER,"together"],[BACK,"back"],[TURN,"turn"],[FACE,"face"],[UNDO,"undo"],[RANDOM,"random"],[CLEAR,"clear"],[FIRE,"fire"],[BAND,"band"]]:
		if b[0].has_point(at):return b[1]
	for i in 6:
		if _swatch(i,false).distance_to(at)<35.:return "g"+str(i)
		if _swatch(i,true).distance_to(at)<35.:return "i"+str(i)
	for i in 3:
		if Rect2(781+149*i,353,142,56).has_point(at):return "w"+str(i)
	for i in 8:
		if _tile(i).has_point(at):return "s"+str(i)
	return ""

func _action(id):
	if id=="":return
	_sound("plucked",1.124)
	note_for=0.
	if id=="together" and mode=="edit":_together()
	elif id=="edit":mode="edit"
	elif id=="yes":
		if mode=="fire":
			_fire()
			return
		if mode=="clear":
			_keep()
			paint.data.marks=[]
			mode="edit"
			tool="ink"
			_refresh()
	elif mode!="edit":return
	elif id=="back":
		_exit()
		return
	elif id in ["clear","fire"]:mode=id
	elif id=="turn":tool="turn" if tool!="turn" else "ink"
	elif id=="face":goal=yaw+wrapf(-yaw,-PI,PI)
	elif id=="undo":
		if history.is_empty():_say("还没有可以撤销的笔迹")
		else:
			paint.data=history.pop_back()
			_refresh()
	elif id=="random":
		_keep()
		paint.data=Paint.recipe(guest)
		paint.data.glaze=rng.randi_range(0,5)
		paint.data.band=rng.randi_range(0,3)
		var pick=rng.randi_range(1,6)
		for j in 6:
			paint.data.marks.append([pick if j%2==0 else 7,[21028,44394,15968,49881,0,6121][j],112 if j%2==0 else 157])
		goal=yaw+wrapf(-yaw,-PI,PI)
		tool="ink"
		_refresh()
		_say("新灵感已上色，撤销可恢复原稿")
	elif id=="band":
		_keep()
		paint.data.band=(paint.data.band+1)%4
		_refresh()
	elif id.begins_with("g"):
		var chosen=int(id.substr(1))
		if chosen!=paint.data.glaze:
			_keep()
			paint.data.glaze=chosen
			_refresh()
	elif id.begins_with("i"):
		tool="ink"
		ink=int(id.substr(1))
	elif id.begins_with("w"):
		tool="ink"
		size_id=int(id.substr(1))
	elif id.begins_with("s"):
		tool="seal"
		seal=int(id.substr(1))
	queue_redraw()

func _notification(what):
	if is_node_ready() and what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_complete(true)

func _input(e):
	if done or not is_visible_in_tree():return
	if not (e is InputEventKey or e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag):return
	get_viewport().set_input_as_handled()
	if e is InputEventKey:
		if not e.pressed or e.echo:return
		if e.keycode==KEY_ESCAPE:
			_complete(true)
			_action("back" if mode=="edit" else "edit")
		elif hand_id==-2:
			match e.keycode:
				KEY_LEFT,KEY_A:goal-=PI*.25
				KEY_RIGHT,KEY_D:goal+=PI*.25
				KEY_Z:_action("undo")
				KEY_R:_action("face")
				KEY_ENTER,KEY_KP_ENTER:_action("fire" if mode=="edit" else "yes")
		return
	if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION:return
	var ev=make_input_local(e)
	var press=ev is InputEventMouseButton or ev is InputEventScreenTouch
	if ev is InputEventMouseButton and ev.button_index!=MOUSE_BUTTON_LEFT:
		if ev.pressed and hand_id==-2 and WORK.has_point(ev.position):
			if ev.button_index==MOUSE_BUTTON_WHEEL_UP:goal+=.213
			if ev.button_index==MOUSE_BUTTON_WHEEL_DOWN:goal-=.213
		return
	var which=-1 if ev is InputEventMouse else ev.index
	if press and ev.pressed:
		if hand_id!=-2 or ev.canceled:return
		hand_id=which
		var id=_locate(ev.position)
		if id=="inspect":
			start_angle=yaw
			goal=yaw
			press_at=ev.position
			grabbed="turn"
		elif id!="":grabbed="btn:"+id
		elif mode=="edit":_begin(ev.position)
	elif hand_id==which:
		if press:
			var btn=grabbed.trim_prefix("btn:") if grabbed.begins_with("btn:") else ""
			if grabbed=="ink" and not ev.canceled:_move(ev.position)
			_complete(ev.canceled)
			if btn!="" and not ev.canceled and btn==_locate(ev.position):_action(btn)
		elif which==-1 and not ev.button_mask&MOUSE_BUTTON_MASK_LEFT:_complete()
		else:_move(ev.position)

func _box(rect,col,r=19,edge=Color.TRANSPARENT,b=2):
	var key=[col,r,edge,b]
	if not styles.has(key):
		var s=StyleBoxFlat.new()
		s.bg_color=col
		s.border_color=edge
		s.set_corner_radius_all(r)
		s.set_border_width_all(0 if edge==Color.TRANSPARENT else b)
		styles[key]=s
	draw_style_box(styles[key],rect)

func _text(p,s,n,col=INK):
	var y=p.y+(FONT.get_ascent(n)-FONT.get_descent(n))*.5
	draw_string(FONT,Vector2(p.x-370,y),s,HORIZONTAL_ALIGNMENT_CENTER,740,n,col)

func _button(r,s,primary=false,n=27):
	_box(Rect2(r.position+Vector2(0,4),r.size),Color("af8055"),24)
	_box(r,MOSS if primary else MILK,24,DEEP if primary else RIM)
	_text(r.get_center(),s,n,PALE if primary else INK)

func _disc(p,i,brush):
	var selected=(tool=="ink" and ink==i) if brush else paint.data.glaze==i
	if selected:draw_circle(p,32.,MOSS,true,-1,true)
	draw_circle(p,28.,Color("f0d8ba"),true,-1,true)
	draw_circle(p,25.,Color(Paint.INKS[i] if brush else Paint.GLAZES[i]),true,-1,true)
	draw_circle(p+Vector2(-8,-8),6.,Color("ffffff77"),true,-1,true)
	if selected:
		var c=INK if (brush and i in [3,4]) or (not brush and i!=4) else MILK
		draw_polyline(PackedVector2Array([p+Vector2(-10,1),p+Vector2(-3,8),p+Vector2(11,-9)]),c,4.,true)

func _draw_editor():
	_text(Vector2(827,151),"釉色",25)
	_box(BAND,Color("f5e4c8"),21)
	_text(BAND.get_center(),"边饰  "+BAND_NAME[paint.data.band]+"  ›",22,DEEP)
	_text(Vector2(827,266),"彩笔",25)
	_text(Vector2(1116,266),str(paint.data.marks.size())+" / "+str(Paint.MAX_MARKS)+"   笔与印",19,SOFT)
	for i in 6:
		_disc(_swatch(i,false),i,false)
		_disc(_swatch(i,true),i,true)
	for i in 3:
		var rect=Rect2(781+149*i,353,142,56)
		var hot=i==size_id and tool=="ink"
		_box(rect,Color("d5efda") if hot else Color("f5e4ca"),17,MOSS if hot else RIM)
		var a=rect.get_center()
		draw_line(a-Vector2(45,0),a-Vector2(1,0),MOSS,[3.,7.,13.][i],true)
		_text(a+Vector2(31,0),["细","中","粗"][i],21)
	_text(Vector2(827,433),"压印",25)
	_text(Vector2(1088,433),PEOPLE[guest][0]+"的"+Paint.PERSONAL[guest]+"与小镇花样",19,SOFT)
	for i in 8:
		var rect=_tile(i)
		var hot=i==seal and tool=="seal"
		_box(rect,Color("cfead7") if hot else Color("f6e5c9"),17,MOSS if hot else RIM,3 if hot else 1)
		var p=rect.get_center()
		draw_texture_rect(icons[i],Rect2(p-Vector2(31,39),Vector2(62,62)),false)
		_text(p+Vector2(0,27),Paint.PERSONAL[guest] if i==0 else Paint.LABELS[i],17,DEEP)
	_button(TURN,"回画笔" if tool=="turn" else "转杯",tool=="turn")
	_button(FACE,"正面")
	_button(UNDO,"撤销")
	_button(RANDOM,"灵感")
	_button(CLEAR,"清空图案")
	_button(FIRE,"送入窑火",true,30)

func _draw_confirm():
	var cook=mode=="fire"
	draw_texture_rect(icons[0],Rect2(943,142,118,118),false)
	_text(Vector2(1002,286),"烧成这只杯子？" if cook else "清空所有图案？",32,DEEP)
	_text(Vector2(1002,348),"可以先转动杯子，看一看背面。" if cook else "釉色与边饰会保留，清空后可撤销。",22,SOFT)
	_button(EDIT,"继续描画")
	_button(CONFIRM,"确认烧成" if cook else "确认清空",true)
	_text(Vector2(640,715),"拖动杯身可转动查看     ·     Esc 返回绘制",25,INK)

func _draw():
	if done or not is_node_ready():return
	draw_rect(Rect2(0,0,1280,800),Color("f5dfb9"))
	_box(Rect2(0,0,1280,113),Color("f8e9cd"),0)
	_button(BACK,"返回" if mode=="edit" else "继续",false,25)
	_text(Vector2(341,61),"两个人的陶杯",39,DEEP)
	_box(Rect2(503,22,743,78),Color("fff7e4"),31,RIM)
	draw_texture_rect(icons[0],Rect2(509,26,70,70),false)
	_text(Vector2(622,61),PEOPLE[guest][0],25,MOSS)
	_text(Vector2(861,61),REPLIES[guest] if reply_time>0. else VOICES[guest],21,INK)
	if mode=="edit":
		_box(TOGETHER,Color("d3e9d4"),24,Color("84b28a"))
		_text(TOGETHER.get_center(),"一起添一笔",23,DEEP)
	_box(WORK.grow(6),Color("915d37"),9,GOLD)
	draw_texture_rect(view.get_texture(),WORK,false)
	if glimmer>0.:
		for i in 11:
			var r=glimmer*14.
			var p=glint+Vector2.UP.rotated(i*TAU/11.)*(114.-glimmer*120.+i)
			var tone=Color(PALE if i%2 else GOLD,clampf(glimmer*3.,0.,1.))
			draw_line(p-Vector2(r,0),p+Vector2(r,0),tone,3.,true)
			draw_line(p-Vector2(0,r),p+Vector2(0,r),tone,3.,true)
	var help="在杯身上画画，拖动桌面转杯"
	if tool=="seal":help="点杯身压印，拖动旁边的桌面转杯"
	elif tool=="turn" or mode!="edit":help="左右拖动转杯，也可用方向键"
	if note_for>0.:help=note
	_box(Rect2(83,584,610,53),Color("152e2dde"),24)
	_text(Vector2(388,610),help,23,PALE)
	_box(Rect2(759,113,485,540),MILK,28,RIM)
	if mode=="edit":_draw_editor()
	else:_draw_confirm()
