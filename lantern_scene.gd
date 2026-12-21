extends Control
signal closed()
signal finished(score:int,total:int)
var game
var hue=0
var guests=[]
var wish=""

const Bay=preload("res://lantern_scene_bay.gd")
const FestivalSky=preload("res://lantern_scene_sky.gd")
const Stick=preload("res://thumbstick.gd")
const FONT=preload("res://NotoFarm.ttf")
const TOTAL=18
const TINT=["ffad33","46dcff","ff4764"]
const PAPER=Color("fff6df")
const GOLD=Color("ffe598")
const INK=Color("142449")
const NAVY=Color("101c3cde")
const MINT=Color("a0fff2")
const START=Rect2(446,646,388,94)
const BACK=Rect2(38,35,143,73)
const PAUSE=Rect2(1111,35,133,73)
const AGAIN=Rect2(350,650,266,88)
const EXIT=Rect2(664,650,266,88)
const RESUME=Rect2(449,370,382,90)
const ABORT=Rect2(449,483,382,84)
const TRAVEL=40.
const SPEED=2.71
const SWAY=3.08
const NOTES=[62,66,69,71,74,71,76,78,81,78,76,74,69,71,74,76,81,86]
const RIFF=[50,57,66,69,59,66,67,74,55,62,69,71,57,64,69,76]
const STARS=[0.,-1.5,-2.66,-1.61,.32,2.02,2.78,.461,-2.22,-.383,1.561,2.642,.04,-2.717,-.381,2.67,.86,-1.77]
var phase="dock"
var paused=false
var done=false
var compact=false
var tint:Color
var sky=FestivalSky.new()
var bay=Bay.new()
var screen=SubViewport.new()
var stick=Stick.new()
var lead=-2
var left=false
var right=false
var point=false
var target=0.
var offset=0.
var turn=0.
var t=0.
var voyage=0.
var distance=0.
var depart=0.
var rise=0.
var score=0
var best=-1
var streak=0
var record=0
var index=0
var sparkle=-9.
var next_note=0.
var note=0
var launch_note=-1
var cache={}
var drag_origin=Vector2.ZERO
var pointer_origin=0.
var pointer_star=false
var route=STARS.duplicate()
var round_number=0

func _ready():
	size=Vector2(1280,800)
	position=Vector2.ZERO
	mouse_filter=Control.MOUSE_FILTER_STOP
	process_mode=Node.PROCESS_MODE_ALWAYS
	compact=OS.has_feature("web") or OS.has_feature("mobile")
	stick.floating=game.story.get("floating_stick",false)
	hue=clampi(int(hue),0,2)
	tint=Color(TINT[hue])
	wish=str(wish).strip_edges().replace("\n"," ").left(16)
	add_child(screen)
	screen.size=Vector2i(960,600) if compact else Vector2i(1280,800)
	screen.own_world_3d=true
	screen.transparent_bg=true
	screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	if not compact:screen.msaa_3d=Viewport.MSAA_2X
	screen.add_child(bay)
	bay.setup(self)
	sky.setup(hue)
	bay.tick(0.,0.,0.,0.,0.,0.,0.)
	queue_redraw()

func _sound(id,db,pitch):
	if game.get("sounds")!=null:game.sounds.play(id,db,pitch)

func _music():
	if game.get("sounds")==null or game.sounds.get("music")==false:return
	if t>=next_note:
		var chord=RIFF[note%16]
		if phase=="rise":
			chord=[50,57,62,66,69,74,78,81][note%8]
		_sound("plucked",-21. if note%4==0 else -24.,pow(2.,(chord-62)/12.))
		next_note=t+(.211 if phase=="rise" else .497 if phase=="sail" else .704)
		note+=1

func _reset_input():
	stick.reset()
	left=false
	right=false
	point=false
	lead=-2
	turn=0.

func _start():
	if done:return
	phase="sail"
	paused=false
	_reset_input()
	round_number+=1
	for i in TOTAL:route[i]=STARS[i]*(1. if round_number%2 else -1.)
	voyage=0.
	distance=0.
	depart=0.
	rise=0.
	offset=0.
	target=0.
	score=0
	index=0
	streak=0
	record=0
	sparkle=-9.
	note=0
	next_note=t+.13
	launch_note=-1
	_sound("water",-13.,.91)
	_sound("ding",-13.,.8)
	bay.tick(t,0.,0.,0.,0.,0.,0.)
	queue_redraw()

func _leave():
	if done:return
	done=true
	set_process(false)
	set_process_input(false)
	_reset_input()
	if best>=0:finished.emit(best,TOTAL)
	else:closed.emit()

func _pause(value):
	if phase!="sail" and phase!="rise":return
	paused=value
	_reset_input()
	screen.render_target_update_mode=SubViewport.UPDATE_DISABLED if paused else SubViewport.UPDATE_ALWAYS
	_sound("plucked",-17.,.883 if paused else 1.447)
	queue_redraw()

func _notification(what):
	if not is_node_ready() or done:return
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		if not paused and phase in ["sail","rise"]:_pause(true)

func _back():
	if phase in ["dock","result"] or paused:_leave()
	else:_pause(true)

func _key(e):
	if e.echo:return
	var k=e.keycode if e.keycode!=0 else e.physical_keycode
	if e.pressed:
		if k==KEY_ESCAPE:_back()
		elif k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
			if paused:_pause(false)
			elif phase=="dock":_start()
			elif phase=="result":_leave()
		elif k==KEY_R and phase=="result":_start()
		elif k==KEY_P:_pause(not paused)
	if phase=="sail" and not paused:
		if k in [KEY_LEFT,KEY_A]:left=e.pressed
		if k in [KEY_RIGHT,KEY_D]:right=e.pressed
		if left or right:point=false

func _tap(v):
	if paused:
		if ABORT.has_point(v):_leave()
		elif RESUME.has_point(v) or PAUSE.has_point(v):_pause(false)
		return true
	if phase=="dock":
		if BACK.has_point(v):_leave()
		elif START.has_point(v):_start()
		return true
	if phase=="result":
		if AGAIN.has_point(v):_start()
		elif EXIT.has_point(v):_leave()
		return true
	if PAUSE.has_point(v):
		_pause(true)
		return true
	return phase!="sail"

func _screen(p):
	return bay.view.unproject_position(p)*(1280./screen.size.x)

func _mark(i):
	var d=SPEED*(3.03+i*2.05)
	return Vector3(Bay.river(d)+route[i],.68+.103*sin(t*3.+i),-d)

func _aim(v,begin):
	if begin:
		drag_origin=v
		pointer_origin=offset
		pointer_star=false
		for i in range(index,mini(TOTAL,index+3)):
			var p=_mark(i)
			if -p.z-distance>15.:break
			if _screen(p).distance_to(v)<59. or _screen(p-Vector3.UP*p.y).distance_to(v)<46.:
				target=route[i]
				point=true
				pointer_star=true
				return
		var at=_screen(bay.boat.position)
		if absf(v.x-at.x)<82 and v.y>at.y-172.:
			target=offset
		else:
			target=clampf((v.x-640.)/101.,-SWAY,SWAY)
			pointer_origin=target
	elif not pointer_star or absf(v.x-drag_origin.x)>19.:
		target=clampf(pointer_origin+(v.x-drag_origin.x)/94.,-SWAY,SWAY)
		pointer_star=false
	point=true

func _input(event):
	if done or not is_visible_in_tree():return
	if not (event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventKey):return
	get_viewport().set_input_as_handled()
	if event is InputEventKey:
		_key(event)
		return
	if event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION:return
	var e=make_input_local(event)
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
	if phase=="sail" and not paused and lead==-2 and stick.consume(e):
		point=false
		return
	if stick.owner!=Stick.FREE:return
	var press=e is InputEventMouseButton or e is InputEventScreenTouch
	var id=Stick.MOUSE if e is InputEventMouse else e.index
	if press and e.pressed:
		if lead!=-2 or e.canceled or _tap(e.position):return
		lead=id
		_aim(e.position,true)
	elif lead==id:
		if press or (e is InputEventMouseMotion and not e.button_mask&MOUSE_BUTTON_MASK_LEFT):lead=-2
		else:_aim(e.position,false)

func _gather():
	# Each star has a forgiving time window. A miss never stops the current.
	while index<TOTAL:
		var diff=SPEED*(3.03+index*2.05)-distance
		if diff>1.404:break
		if diff>=-1.16 and absf(offset-route[index])<=1.08:
			score+=1
			streak+=1
			record=maxi(record,streak)
			sparkle=t
			_sound("ding",-13.,pow(2.,(NOTES[index]-76)/12.))
			if streak%3==0:_sound("coin",-20.,1.19)
		elif diff< -1.16:streak=0
		else:break
		index+=1

func _process(dt):
	if done or paused:return
	t+=dt
	_music()
	if phase in ["sail","rise","result"]:voyage+=dt
	if phase=="sail":
		depart=smoothstep(.071,1.841,voyage)
		distance=SPEED*minf(voyage,TRAVEL)
		var axis=stick.axis.x+float(right)-float(left)
		var steering=clampf(axis,-1.,1.)
		var wanted=offset+steering*dt*4.64
		if point:wanted=move_toward(offset,target,dt*5.278)
		wanted=clampf(wanted,-SWAY,SWAY)
		turn=lerpf(turn,clampf((wanted-offset)/maxf(.001,dt*4.64),-1.,1.),minf(1.,dt*8.))
		offset=wanted
		_gather()
		if voyage>=TRAVEL:
			phase="rise"
			best=maxi(best,score)
			note=0
			next_note=t
			_reset_input()
	if phase=="rise":
		var sec=voyage-TRAVEL
		rise=smoothstep(.0,3.5,sec)
		offset=move_toward(offset,0.,dt*1.464)
		distance=SPEED*TRAVEL+8.9*(1.-pow(1.-minf(1.,sec/5.4),2))
		var j=int(sec/.73)
		if launch_note!=j:
			launch_note=j
			_sound("ding",-15.,[.738,.884,1.,1.11,1.332,1.67,2.,1.33][j%8])
		if sec>=5.6:phase="result"
	bay.tick(t,distance,offset,turn,depart,rise,dt,maxf(0.,voyage-TRAVEL))
	queue_redraw()

func _text(at,s,n,c=PAPER):
	var baseline=Vector2(at.x-620.,at.y+(FONT.get_ascent(n)-FONT.get_descent(n))*.5)
	draw_string_outline(FONT,baseline,s,HORIZONTAL_ALIGNMENT_CENTER,1240.,n,6,Color(.026,.047,.13,c.a*.61))
	draw_string(FONT,baseline,s,HORIZONTAL_ALIGNMENT_CENTER,1240.,n,c)

func _box(rect,col,edge=Color.TRANSPARENT,r=31):
	var key=[col,edge,r]
	if not cache.has(key):
		var style=StyleBoxFlat.new()
		style.set_corner_radius_all(r)
		style.bg_color=col
		style.border_color=edge
		style.set_border_width_all(2 if edge.a>0. else 0)
		cache[key]=style
	draw_style_box(cache[key],rect)

func _button(rect,s,selected=false,n=28):
	var c=rect.get_center()
	_box(Rect2(rect.position+Vector2(0,5),rect.size),Color("060d2666"),Color.TRANSPARENT,rect.size.y*.46)
	if selected:
		_box(rect,Color("ffe4a2"),Color("fff3ba"),rect.size.y*.46)
		draw_string(FONT,Vector2(c.x-240,c.y+(FONT.get_ascent(n)-FONT.get_descent(n))*.5),s,HORIZONTAL_ALIGNMENT_CENTER,480,n,INK)
		sky.diamond(self,c-Vector2(rect.size.x*.379,0),8.4,Color("ac5f2c"))
		sky.diamond(self,c+Vector2(rect.size.x*.379,0),8.4,Color("ac5f2c"))
	else:
		_box(rect,NAVY,Color("ccb99baf"),rect.size.y*.46)
		_text(c,s,n,PAPER)

func _draw():
	if not is_node_ready():return
	sky.paint(self)
	draw_texture_rect(screen.get_texture(),Rect2(0,0,1280,800),false)
	sky.scene_fx(self)
	if phase=="dock":
		draw_texture_rect(sky.fade,Rect2(0,469,1280,333),false)
		_button(BACK,"返回",false,26)
		_box(Rect2(913,36,327,75),NAVY,Color("ffd6969d"),36)
		_text(Vector2(1076,73),"浮灯渡口  ·  归灯夜航",26,GOLD)
		_text(Vector2(640,605),"拖动灯船或点亮星光，顺流抵达灯塔",29)
		_button(START,"放 灯 出 航",true,32)
		_text(Vector2(640,770),"约 46 秒     ·     摇杆 / 方向键左右掌舵     ·     抵达即完成",21,Color("c8dcff"))
	elif phase=="sail":
		_box(Rect2(37,35,211,73),NAVY,Color("f7e8ab99"))
		sky.star(self,Vector2(82,71),23.,GOLD)
		_text(Vector2(164,71),str(score)+" / "+str(TOTAL),30,GOLD)
		_box(Rect2(306,48,670,47),Color("081335b0"),Color("cdd4f661"),24)
		var fill=clampf(voyage/TRAVEL,0.,1.)
		draw_line(Vector2(331,71),Vector2(951,71),Color("949baf97"),4,true)
		draw_line(Vector2(331,71),Vector2(331+620.*fill,71),GOLD,5,true)
		for j in 5:sky.diamond(self,Vector2(331+155*j,71),8.7,PAPER if j*.25<=fill else Color("acaac3"))
		sky.diamond(self,Vector2(331+620.*fill,71),15.,MINT)
		_button(PAUSE,"暂停",false,26)
		stick.paint(self)
		if voyage<6.9:
			_box(Rect2(265,689,750,76),NAVY,Color("95f1d778"))
			_text(Vector2(640,726),"点星光或左右拖动，让灯船靠近水面的光圈",26,MINT)
		elif streak>1:
			_box(Rect2(990,687,241,74),NAVY,Color("f7e8ab99"))
			_text(Vector2(1111,724),str(streak)+" 颗连续点亮",25,GOLD)
	elif phase=="rise":
		_button(PAUSE,"暂停",false,26)
		if rise>.29:
			var a=smoothstep(.29,.91,rise)
			_box(Rect2(323,588,634,83),Color(.047,.078,.184,.74*a),Color(.88,.763,.467,.78*a),42)
			_text(Vector2(640,629),wish if not wish.is_empty() else "每一盏灯，都记得回家的路。",30,Color(GOLD,a))
	elif phase=="result":
		draw_texture_rect(sky.fade,Rect2(0,180,1280,620),false)
		_box(Rect2(232,314,816,452),NAVY,Color("ffd890b8"),46)
		_text(Vector2(640,368),"万 灯 归 湾",44,GOLD)
		for i in [-1,1]:
			draw_line(Vector2(640+i*152,368),Vector2(640+i*251,368),Color("ffcc6eaa"),2,true)
			sky.diamond(self,Vector2(640+i*264,368),8.,GOLD)
		_text(Vector2(640,441),wish if not wish.is_empty() else "你的小船，带着全镇的愿望回了家。",29)
		_text(Vector2(640,523),"点亮  "+str(score)+" / "+str(TOTAL)+"  颗星光",38,MINT)
		_text(Vector2(640,592),"最长连续  "+str(record)+"  颗     ·     今夜最佳  "+str(best)+"  颗",24)
		_button(AGAIN,"再航一次")
		_button(EXIT,"收灯上岸",true)
	if paused:
		draw_rect(Rect2(0,0,1280,800),Color("070b26ab"))
		_box(Rect2(344,225,592,405),NAVY,Color("ffdc9cb0"),42)
		_text(Vector2(640,301),"夜航暂停",38,GOLD)
		_button(RESUME,"继续夜航",true)
		_button(ABORT,"按最佳成绩上岸" if best>=0 else "中途离开")
		_text(Vector2(640,597),"已完成的一局会保留" if best>=0 else "中途离开不会结算本次航行",21)
