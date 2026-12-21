extends Control
# The stakes are projected from the live scene. A rope may start from
# either side, and either two taps or a drag will fasten it.
const FONT=preload("res://NotoFarm.ttf")
const EXIT=Rect2(1081,695,153,67)
const TEXT=Color("fff3cf")
const INK=Color("12463def")
var g
var book
var site
var rig
var tying=false
var day
var ends=[]
var anchor=-1
var finger=-1
var tip=Vector2.ZERO
var drag=false
var start=Vector2.ZERO
var done=false
var t=0.
var crab=-1.
var ripple=Vector2(-100,-100)
var age=1.

func _ready():
	g=book.game
	day=g.day
	site=g.bay.parts.I
	size=Vector2(1280,800)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var basin=site.position+site.sluice.BASIN
	for signum in [-1,1]:
		ends.append(rig.unproject_position(basin+Vector3(signum*1.076,.609,-.43)))
	tip=ends[0]

func _process(dt):
	if done or not rig.current or not is_visible_in_tree():return
	site.time+=dt
	site.sluice.update(site)
	t+=dt
	age+=dt
	if crab>=0:
		crab+=dt
		var pose=site.sluice.crab
		pose.position.y=site.sluice.BASIN.y+.29+.129*absf(sin(crab*13.))*maxf(0.,1.-crab)
		if crab>1.:crab=-1.
		else:pose.position.x+=.414*sin(crab*PI)
	if tying or age<1.:queue_redraw()

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		finger=-1
		anchor=-1
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and tying:finish(false)

func finish(ok):
	if done or not tying:return
	done=true
	set_process_input(false)
	book.active=null
	if ok:book.TIDES.tend(book,"open","seed",day)
	else:book.TIDES.pool(book)

func _near(p):
	for i in 2:
		if ends[i].distance_to(p)<112:return i
	return -1

func _input(e):
	if done or not visible or not is_visible_in_tree() or not rig.current:return
	if e is InputEventKey and e.pressed and not e.echo and tying:
		get_viewport().set_input_as_handled()
		if e.keycode==KEY_ESCAPE:finish(false)
		elif e.keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_LEFT,KEY_RIGHT] and finger<0:
			if anchor==-1:
				anchor=1 if e.keycode==KEY_RIGHT else 0
				tip=ends[anchor]
			else:finish(true)
		return
	if not (e is InputEventMouseButton or e is InputEventMouseMotion or e is InputEventScreenTouch or e is InputEventScreenDrag):return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
	var p=e.position
	var move=e is InputEventMouseMotion or e is InputEventScreenDrag
	if not tying:
		if not move and e.pressed and p.y<443 and p.x>179 and p.x<1095:
			ripple=p
			age=0.
			if p.distance_to(rig.unproject_position(site.sluice.crab.global_position))<104:crab=0.
			g.sounds.play("water",-24.,1.2)
		return
	get_viewport().set_input_as_handled()
	var id=e.index if e is InputEventScreenDrag or e is InputEventScreenTouch else 99
	if finger!=-1 and finger!=id:return
	if e is InputEventScreenTouch and e.canceled:
		anchor=-1
		finger=-1
		return
	if move:
		if finger==id and anchor!=-1:
			drag=drag or start.distance_to(p)>25.
			tip=p
		return
	if e.pressed:
		if EXIT.has_point(p):finish(false);return
		if _near(p)<0:return
		if anchor==-1:anchor=_near(p)
		start=p
		tip=p
		drag=false
		finger=id
	elif finger==id:
		finger=-1
		if _near(p)==1-anchor:finish(true)
		elif drag:anchor=-1
		else:tip=ends[anchor]

func _tag(rect,line,px):
	var sb=StyleBoxFlat.new()
	sb.bg_color=INK
	sb.set_corner_radius_all(24)
	draw_style_box(sb,rect)
	draw_string(FONT,rect.position+Vector2(0,rect.size.y*.5+px*.342),line,HORIZONTAL_ALIGNMENT_CENTER,rect.size.x,px,TEXT)

func _draw():
	if age<.9:
		for j in 2:draw_arc(ripple,10+age*84+j*12,0,TAU,60,Color(1.,.99,.83,.8-age*.88),3.,true)
	if not tying:return
	var msg="从一根桩子拉到另一根。也可以各点一下。" if anchor==-1 else "把草绳系在另一根木桩上。"
	_tag(Rect2(154,611,968,69),msg,28)
	_tag(EXIT,"先不系",23)
	_tag(Rect2(378,693,524,64),"系好用 1 灯芯草    ·    第 %d 日收珠"%(day+2),21)
	for i in 2:
		var hot=anchor!=i
		draw_arc(ends[i],64.+6.*sin(t*4),0,TAU,48,Color("ffdf87") if hot else TEXT,5.,true)
		draw_arc(ends[i],57.+6.*sin(t*4),0,TAU,48,INK,2.,true)
	if anchor==-1 or tip.distance_to(ends[anchor])<30:return
	var points=PackedVector2Array()
	for j in 33:
		var u=j/32.
		points.append(ends[anchor].lerp(tip,u)+Vector2.DOWN*48*sin(PI*u))
	draw_polyline(points,Color("764522"),13.,true)
	draw_polyline(points,Color("f0c16a"),8.,true)
	for j in range(3,32,5):
		draw_circle(points[j],14.,Color("7d451d"))
		draw_circle(points[j],12.,Color("fff0b8") if j%2 else Color("f97935"))
	draw_circle(tip,21.,TEXT)

