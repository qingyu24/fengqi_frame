extends Control

signal finished(result:Dictionary)
var game
var cup:bool=false
var review=false

const FONT=preload("res://NotoFarm.ttf")
const GLAZE=preload("res://salt_dishes_glaze.gd")
const TWIG=preload("res://salt_dishes_orange.gd")
const INK=Color("153a35")
const DEEP=Color("0f3330")
const CREAM=Color("fff2d4")
const GOLD=Color("ffcb71")
const MINT=Color("98f2c2")
const BLUE=Color("7bdbeb")
const CELADON=Color("359381")
const EARTH=Color("896035")
const EXIT=Rect2(1080,24,162,68)
const NEXT=Rect2(910,665,306,95)
const SOURCES=["rain","river","well"]
const TITLE={"rain":"雨水","river":"河水","well":"井水"}
const SIGNS={"rain":"只剩釉色","river":"一点泥沙","well":"一圈白盐"}
const VOLUME={"rain":.534,"river":.626,"well":.475}
const DRY_TIME=2.86
const NO_POINTER=-419
const MOUSE=-1
const KEY=-2
var day=1
var order=[]
var levels=[0.,0.,0.]
var phase="pour"
var spills=0
var misses=0
var quality=3
var _clock=0.
var _dry_age=0.
var _flow=[0.,0.,0.]
var _drain=[0.,0.,0.]
var _over=-1
var _alert=""
var _until=0.
var _check=[false,false,false]
var _tested=[false,false,false]
var _active=NO_POINTER
var _key=0
var _before=0.
var _pressed=-1
var _hidden=false
var _glug_left=0.
var _dishes=[]
var _board
var _overlay
var _styles={}
var _next_draw=0.
var _glugs=[]
var _glug_sequence=0
var _audio

func center(i:int):
	return Vector2(285.+355.*i,389.)

func _ready():
	size=Vector2(1280,800)
	clip_contents=true
	mouse_filter=Control.MOUSE_FILTER_STOP
	focus_mode=Control.FOCUS_ALL
	if game and game.get("day")!=null:day=maxi(1,int(game.day))
	var shift=posmod(day,3)
	for i in 3:order.append(SOURCES[(i+shift)%3])
	if posmod(day,2)==0:order.reverse()
	if review:
		var proof={}
		if game and game.get("story") is Dictionary:
			var d=game.story.get("orchard")
			if d is Dictionary and d.get("proof") is Dictionary:proof=d.proof
		var sequence=proof.get("order")
		if sequence is Array and sequence.size()==3 and "well" in sequence and "rain" in sequence and "river" in sequence:
			order=sequence.duplicate()
		var old=proof.get("levels")
		for i in 3:
			levels[i]=clampf(float(old[i]),.64,.8) if old is Array and old.size()==3 and typeof(old[i]) in [TYPE_INT,TYPE_FLOAT] else .72
		day=int(proof.get("day",day))
		cup=proof.get("cup",cup)==true
		_dry_age=DRY_TIME
		phase="done"
	_board=GLAZE.plate(self,GLAZE.make(GLAZE.DESK),Rect2(Vector2.ZERO,size))
	add_child(TWIG.new())
	var shader=GLAZE.make(GLAZE.GLAZE)
	for i in 3:
		var mat=GLAZE.plate(self,shader,Rect2(center(i)-Vector2(182,153),Vector2(376,334)))
		mat.set_shader_parameter("kind",float(SOURCES.find(order[i])))
		mat.set_shader_parameter("seed_value",3.41*float(i)+.11)
		_dishes.append(mat)
	_overlay=Control.new()
	_overlay.size=size
	_overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	_overlay.draw.connect(_display)
	_audio=AudioStreamPlayer.new()
	add_child(_audio)
	grab_focus()
	_update_art()

func _announce(text,duration=2.):
	_until=_clock+duration
	_alert=text

func _sound(name,volume,pitch):
	if game and game.get("sounds"):game.sounds.play(name,volume,pitch)

func _audible():
	if not game or not game.get("sounds"):return false
	return game.sounds.enabled and not game.sounds.muted

# Each bubble is a cluster of small upward pitch sweeps. They are generated
# lazily once and reused rather than competing with the farm music voices.
func _glug():
	if not _audible():return
	var k=_glug_sequence%4
	if k>=_glugs.size():
		var sample=AudioStreamWAV.new()
		sample.format=AudioStreamWAV.FORMAT_16_BITS
		sample.mix_rate=16000
		var pcm=PackedByteArray()
		pcm.resize(5120)
		var wash=0.
		var rng=RandomNumberGenerator.new()
		rng.seed=206+k
		var f0=[764.,1327.,883.,995.][k]
		for n in 2560:
			var t=n/16000.
			wash=lerpf(wash,rng.randf_range(-1.,1.),.53)
			var wave=sin(TAU*(f0*t+2526.*t*t))*exp(-44.*t)*.73
			var q=maxf(0.,t-.054)
			wave+=sin(TAU*(f0*.646*q+1426.*q*q))*exp(-56.*q)*.43
			wave=(wave+wash*.25)*minf(1.,t*500.)*minf(1.,(.16-t)*35.)
			pcm.encode_s16(n*2,int(clampf(wave,-1.,1.)*27400.))
		sample.data=pcm
		_glugs.append(sample)
	_audio.stream=_glugs[k]
	_audio.pitch_scale=.705+.168*levels[_pressed]
	_audio.volume_db=-22.
	_audio.play()
	_glug_sequence+=1

func _cancel():
	if _pressed in [0,1,2] and phase=="pour":levels[_pressed]=_before
	_active=NO_POINTER
	_pressed=-1
	_key=0
	_over=-1
	if _audio:_audio.stop()

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		_cancel()

func _finish(ok:bool):
	if _hidden:return
	_hidden=true
	_cancel()
	set_process_input(false)
	set_process(false)
	var result={}
	if ok and not review and phase=="done":
		result={"order":order.duplicate(),"levels":levels.duplicate(),"spills":spills,"misses":misses,"day":day,"cup":cup,"quality":quality}
	finished.emit(result)

func _in_band(i):
	return levels[i]>=.64 and levels[i]<=.80

func _pour(dt):
	var i=_pressed
	if i<0 or i>=3 or _check[i] or _drain[i]>0. or phase!="pour":return
	var v=levels[i]
	var slow=smoothstep(.51,.638,v)
	var speed=lerpf(VOLUME[order[i]],.181,slow)+.38*smoothstep(.81,.92,v)
	levels[i]=minf(1.,v+dt*speed)
	_flow[i]=move_toward(_flow[i],1.,dt*12.)
	if _glug_left<=0.:
		_glug()
		_glug_left=.133
	if v<.64 and levels[i]>=.64:
		_sound("seed",-12.,1.09)
	elif v<=.80 and levels[i]>.80:
		_announce("水过了线。松手，舀回一点。")
	elif levels[i]>=1.:
		_unpress(-1,false)

func _dry():
	if phase!="ready":return
	phase="dry"
	_dry_age=0.
	_sound("bird",-21.,.86)
	_until=0.

func _test(i):
	if phase!="pick":return
	if order[i]=="well":
		quality=clampi(3-maxi(misses,spills),1,3)
		phase="done"
		_until=0.
		_sound("plucked",-12.,1.498)
	elif not _tested[i]:
		_tested[i]=true
		misses+=1
		_announce("这碟留下的是细沙。再找找白色的结晶。" if order[i]=="river" else "这碟很干净。再看看边上有没有白圈。",3.)
		_sound("plucked",-17.,.677)

func _hit(p):
	if EXIT.has_point(p):return 4
	if phase in ["ready","done"] and NEXT.has_point(p):return 3
	for i in 3:
		var d=p-center(i)
		if (d/Vector2(169.,149.)).length_squared()<=1. or absf(d.x)<145. and ((d.y>135. and d.y<230.) or (d.y< -135. and d.y> -253.)):
			return i
	return -1

func _press(id,target):
	if _hidden or _active!=NO_POINTER or target<0:return
	if target<3:
		if phase not in ["pour","pick"]:return
		if phase=="pour":
			if _check[target] or _drain[target]>0.:return
			_before=levels[target]
			_glug_left=0.
			_until=0.
	_active=id
	_pressed=target

func _unpress(target,cancelled):
	var i=_pressed
	_active=NO_POINTER
	_pressed=-1
	_key=0
	if cancelled or i<0:return
	if i<3 and phase=="pour":
		if _in_band(i):
			_check[i]=true
			_announce("水刚好停在刻线上。",.8)
			_sound("plucked",-14.,[1.,1.26,1.495][_check.count(true)-1])
			if not _check.has(false):
				phase="ready"
				_until=0.
		elif levels[i]>.80:
			spills+=1
			_drain[i]=.55
			_announce("舀回一点，接着倒这碟就好。")
			_sound("water",-12.,.64)
		else:_announce("还差一点。按住继续添。")
	elif target==i:
		if i==4:_finish(false)
		elif i==3 and phase=="done":_finish(true)
		elif i==3:_dry()
		else:_test(i)

func _key_target(key):
	for keys in [[KEY_A,KEY_S,KEY_D],[KEY_1,KEY_2,KEY_3],[KEY_LEFT,KEY_DOWN,KEY_RIGHT]]:
		if key in keys:return keys.find(key)
	if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_E]:
		if phase=="pour":return _check.find(false)
		if phase in ["ready","done"]:return 3
	return -1

func _input(e):
	if _hidden or not is_visible_in_tree():return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if e.echo:return
		if e.pressed:
			if e.keycode==KEY_ESCAPE:
				_finish(false)
				return
			if _active!=NO_POINTER:return
			_press(KEY,_key_target(e.keycode))
			if _active==KEY:_key=e.keycode
		elif _active==KEY and e.keycode==_key:
			_unpress(_pressed,false)
		return
	if not (e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag):return
	get_viewport().set_input_as_handled()
	if e.device==InputEvent.DEVICE_ID_EMULATION:return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
	var p=get_global_transform_with_canvas().affine_inverse()*e.position
	var target=_hit(p)
	if e is InputEventMouseMotion:
		_over=target
		return
	if e is InputEventScreenDrag:return
	var id=MOUSE if e is InputEventMouse else e.index
	if e.canceled:
		if _active==id:_cancel()
	elif e.pressed:_press(id,target)
	elif _active==id:_unpress(target,false)

func _process(delta):
	if _hidden:return
	var dt=minf(delta,.084)
	_clock+=dt
	_glug_left-=dt
	if _audio.playing and not _audible():_audio.stop()
	for i in 3:
		if _drain[i]>0.:
			_drain[i]=maxf(0.,_drain[i]-dt)
			levels[i]=maxf(.42,levels[i]-dt*1.25)
		if i!=_pressed:_flow[i]=maxf(0.,_flow[i]-dt*5.)
	_pour(dt)
	if phase=="dry":
		_dry_age=minf(DRY_TIME,_dry_age+dt)
		if _dry_age>=DRY_TIME:
			phase="pick"
			_sound("plucked",-16.,.91)
	if _clock>=_next_draw:
		_update_art()
		_next_draw=_clock+.025

func _sun():
	return sin(_dry_age/DRY_TIME*PI)

func _update_art():
	_board.set_shader_parameter("sunlight",_sun())
	_board.set_shader_parameter("drift",fmod(_clock,360.))
	for i in 3:
		var mat=_dishes[i]
		mat.set_shader_parameter("fill",levels[i])
		mat.set_shader_parameter("age",fmod(_clock,360.))
		mat.set_shader_parameter("dry",smoothstep(.18,DRY_TIME,_dry_age))
		mat.set_shader_parameter("flux",_flow[i])
		mat.set_shader_parameter("sun",_sun())
		mat.set_shader_parameter("emphasis",1. if _over==i or _pressed==i else 0.)
	_overlay.queue_redraw()

func _rect(rect:Rect2,tint:Color,curve:int=20,border=Color.TRANSPARENT):
	var key=[tint,curve,border]
	if not _styles.has(key):
		var skin=StyleBoxFlat.new()
		skin.bg_color=tint
		skin.set_corner_radius_all(curve)
		if border.a>0.:
			skin.border_color=border
			skin.set_border_width_all(2)
		_styles[key]=skin
	_overlay.draw_style_box(_styles[key],rect)

func _text(p:Vector2,line:String,sz:int,color:Color,middle=false,strong=false):
	var x=FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*.5 if middle else 0.
	var at=(p+Vector2(-x,(FONT.get_ascent(sz)-FONT.get_descent(sz))*.5)).round()
	_overlay.draw_string(FONT,at,line,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,color)
	if strong:_overlay.draw_string(FONT,at+Vector2(.86,0),line,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,color)

func _line(a,b,c,w=2.):
	_overlay.draw_line(a,b,c,w,true)

func _circle(p,r,c):
	_overlay.draw_circle(p,r,c,true,-1.,true)

func _oval(p:Vector2,r:Vector2,tint:Color,a=0.):
	_overlay.draw_set_transform(p,a,r/32.)
	_circle(Vector2.ZERO,32.,tint)
	_overlay.draw_set_transform(Vector2.ZERO)

func _tick(p,c):
	_line(p+Vector2(-9,-1),p+Vector2(-3,6),c,3.5)
	_line(p+Vector2(-3,6),p+Vector2(10,-8),c,3.5)

func _sun_icon(p,c,s=1.):
	_circle(p,8.*s,c)
	for j in 8:
		var v=Vector2.from_angle(j*TAU/8.)*s
		_line(p+v*11.,p+v*16.,c,2.6*s)

func _watermark(p,c):
	for j in 2:
		var points=PackedVector2Array()
		for k in 28:
			points.append(p+Vector2(k-14,8*j+sin(k*.285)*3.))
		_overlay.draw_polyline(points,c,2.85,true)

func _star(p,r,c):
	var points=PackedVector2Array()
	for i in 8:
		var a=i*PI/4.
		points.append(p+Vector2(cos(a)*.67,sin(a))*r*(1. if i%2==0 else .3))
	_overlay.draw_colored_polygon(points,c)

func _tag(i,p):
	var blind=phase=="pick" and not _tested[i] or phase=="dry" and _dry_age>.74
	var chosen=phase=="done" and order[i]=="well"
	var rect=Rect2(p-Vector2(90,28),Vector2(180,56))
	_rect(Rect2(rect.position+Vector2(3,6),rect.size),Color("491a0d59"),15)
	_rect(rect,GOLD if chosen else CREAM,15,Color("d7a760"))
	_rect(rect.grow(-5),Color.TRANSPARENT,11,Color("8e562332"))
	_circle(p+Vector2(-71.,0.),4.,EARTH)
	_circle(p+Vector2(71.,0.),4.,EARTH)
	if blind:
		_text(p,["甲","乙","丙"][i],27,INK,true,true)
	else:
		_text(p,TITLE[order[i]],28,INK,true,true)

func _gauge(i,p):
	var good=_check[i]
	var hot=i==_pressed and phase=="pour"
	var rect=Rect2(p-Vector2(131,30),Vector2(262,60))
	var max_width=195.
	var from=p.x-108
	var at=Vector2(from,p.y)
	var goal=at+Vector2(max_width*.64,0)
	var end=at+Vector2(max_width*.8,0)
	_rect(rect,DEEP if not good else Color("14584c"),25,GOLD if hot else Color("eac78b81"))
	if good:
		_circle(p-Vector2(52,0),15.,MINT)
		_tick(p-Vector2(52,0),INK)
		_text(p+Vector2(24,0),"齐线了",23,CREAM,true,true)
		return
	_rect(Rect2(at-Vector2(0.,6.),Vector2(max_width,12)),Color("406863"),6)
	_rect(Rect2(goal-Vector2(0.,11.),Vector2(end.x-goal.x,22)),Color("cf9742"),3)
	if levels[i]>.01:
		var width=max_width*levels[i]
		var tint=MINT if _in_band(i) else (Color("f79167") if levels[i]>.8 else BLUE)
		_rect(Rect2(at-Vector2(0.,6.),Vector2(width,12.)),tint,6)
		_circle(at+Vector2(width,0.),8.,tint)
		_circle(at+Vector2(width-2,-2.),2.6,CREAM)
	for k in [goal,end]:
		_line(k-Vector2(0,12),k+Vector2(0,12),GOLD,2.)
	for j in [1,2,3,4,5]:
		var q=at+Vector2(max_width*j*.1,-12)
		_line(q,q+Vector2(0,3.),Color("a0c7af"),2.)
	if _in_band(i):
		_tick(p+Vector2(108,0),MINT)
	else:_text(p+Vector2(108,0),str(i+1),20,GOLD,true,true)

func _mini_label(i,p):
	var selected=phase=="done" and order[i]=="well"
	var found=phase=="done" or _tested[i]
	var label=SIGNS[order[i]] if found else ["看甲碟","看乙碟","看丙碟"][i]
	var rect=Rect2(p-Vector2(102,29),Vector2(204,58))
	_rect(rect,GOLD if selected else INK,24,GOLD if selected or _over==i else Color("80dac789"))
	_text(p,label,24,INK if selected else CREAM,true,true)

func _stream(i,p):
	var step=_flow[i]
	if step<.025:return
	var fall=maxf(.01,minf(1.,step*1.5))
	var top=p+(Vector2(-32,-189) if cup else Vector2(-30,-166))
	var bottom=p+Vector2(0.,-15.)
	var glass=p+Vector2(-84,-199)
	glass=top.lerp(glass,step)
	# Tilt the vessel by hand. Its lip tracks the start of the free jet.
	var tint=Color("c2f6efcc")
	var water=PackedVector2Array()
	for j in 22:
		var u=j/21.*fall
		var x=lerpf(top.x,bottom.x,u)+7.*sin(u*PI)+sin(u*16.-_clock*21.)*.9
		water.append(Vector2(x,top.y+u*u*(bottom.y-top.y)))
	for k in 3:
		_overlay.draw_polyline(water,[Color("15524b86"),Color("70dfeb"),tint][k],[16.,12.,7.][k]*fall,true)
	if step>.6:
		for j in 7:
			var u=fposmod(.19*j+_clock*1.68,1.)
			var drop=bottom+Vector2((27.+5.*j)*u*(-1 if j%2 else 1),-81.*sin(u*PI)*(.43+.052*j)+u*6.)
			_oval(drop,Vector2(2.28,4.5),CREAM if j%2==0 else tint,u*1.3)
	if cup:
		_oval(glass+Vector2(16,18),Vector2(68,38)*step,Color("3720084d"),.47)
		_overlay.draw_set_transform(glass,.963,Vector2(step,step))
		var edge=PackedVector2Array([Vector2(-48,-44),Vector2(60,-44),Vector2(41,-21),Vector2(34,53),Vector2(-34,53)])
		_overlay.draw_colored_polygon(edge,Color("b3edf4b4"))
		_overlay.draw_colored_polygon(PackedVector2Array([Vector2(-40,-5),Vector2(50,-39),Vector2(32,47),Vector2(-30,47)]),Color("27b9d2b8"))
		_overlay.draw_polyline(edge,CREAM,3.,true)
		_line(Vector2(-49,-44),Vector2(-36,50),CREAM,3.)
		_line(Vector2(-32,-42),Vector2(-20,38),Color("ffffffa8"),6.)
		for j in 6:
			var y=-26+12*j
			_line(Vector2(19,y),Vector2(-10 if j%2==0 else 6,y),INK,2.8)
		_overlay.draw_set_transform(Vector2.ZERO)
		_oval(glass+Vector2(35,-25)*step,Vector2(50,16)*step,CREAM,.97)
		_oval(glass+Vector2(35,-25)*step,Vector2(45,12)*step,Color("329db9"),.97)
		_oval(glass+Vector2(48,-7)*step,Vector2(19,5)*step,Color("75e1ee"),.74)
		_oval(glass+Vector2(28,-44)*step,Vector2(12,2)*step,Color("cbfbff"),.96)
		_oval(glass+Vector2(-41,28)*step,Vector2(31,4)*step,Color("85dbe780"),.96)
	else:
		_oval(glass+Vector2(12,15)*step,Vector2(84,58)*step,Color("41201255"),.4)
		_oval(glass+Vector2(-16,14)*step,Vector2(73,49)*step,Color("11504d"),.61)
		_oval(glass+Vector2(-6,5)*step,Vector2(82,52)*step,Color("277c72"),.61)
		_oval(glass+Vector2(-5,4)*step,Vector2(81,51)*step,Color("e6b654"),.61)
		_oval(glass+Vector2(-4,3)*step,Vector2(81,49)*step,Color("176a64"),.61)
		_oval(glass,Vector2(80,45)*step,CREAM,.61)
		_oval(glass,Vector2(73,38)*step,CELADON,.61)
		_oval(glass+Vector2(7,6)*step,Vector2(65,31)*step,Color("59c6ce"),.61)
		_oval(glass+Vector2(28,26)*step,Vector2(31,5)*step,Color("bafdfd"),.61)
		_overlay.draw_set_transform(glass,.61,Vector2(step,step))
		_overlay.draw_colored_polygon(PackedVector2Array([Vector2(-64,-30),Vector2(-53,-18),Vector2(-44,-35)]),Color("84614b"))
		for j in 6:
			_circle(Vector2(-38.+j*11.,46.-pow((j-3.)/3.,2)*5.),1.67,GOLD)
		_overlay.draw_set_transform(Vector2.ZERO)
	if step>.72:
		_oval(top,Vector2(9.,4.),Color("b2eff5"),.59)

func _button(text,icon=false):
	var r=NEXT.grow(-5)
	var active=_pressed==3 or _over==3
	_rect(Rect2(r.position+Vector2(0,5),r.size),Color("031f1c7d"),31)
	_rect(r,Color("ffdd93") if active else GOLD,31)
	if icon:_sun_icon(r.get_center()-Vector2(78,0),INK)
	_text(r.get_center()+Vector2(14 if icon else 0,0),text,28,INK,true,true)

func _caption():
	var title="三碟水"
	var line="按住瓷碟倒水，水线进了金色刻度就松手。"
	var tag="程汐借你的刻度杯" if cup else "许婆的缺口青碗"
	var touch=DisplayServer.is_touchscreen_available()
	if phase=="pour":
		title=tag+"    ·    "+str(_check.count(true))+" / 3"
		if _pressed in [0,1,2]:
			title="正在倒入"+TITLE[order[_pressed]]
			if _in_band(_pressed):line="到刻度了，现在松手。"
			elif levels[_pressed]>.8:line="稍多了，松手就能舀回一点。"
		elif _clock<_until:line=_alert
		if not touch:_text(Vector2(1044,713),"按住  1  /  2  /  3  也能倒水",21,CREAM,true)
	elif phase=="ready":
		title=tag+"    ·    三碟同高"
		line="我把瓷碟摆在窗边。等太阳把水晒干吧。"
		_button("晒一晒",true)
	elif phase=="dry":
		title="下湾的午后"
		line="风从橘树那头吹过来。水浅了。"
		var u=_dry_age/DRY_TIME
		_line(Vector2(919,714),Vector2(1184,714),Color("ffffff56"),2.)
		_sun_icon(Vector2(930+241*u,714-26*sin(u*PI)),GOLD,1.18)
	elif phase=="pick":
		title="把那碟留下来"
		line=_alert if _clock<_until else "细沙会沉在底下。沿着碟边，哪一碟结了圈白盐？"
		if not touch:_text(Vector2(1044,713),"点瓷碟，或按  1 / 2 / 3",21,CREAM,true)
	elif phase=="done":
		title="手账    /    第 %d 天    ·    "%day+tag if review else "程汐    ·    下湾的老井"
		line="雨水干净，河水有沙。只有井水留下了一圈白盐。" if review else "这口井，过去每天都要给树浇三担水。"
		_button("返回手账" if review else "收好记录")
	_text(Vector2(73,684),title,23,GOLD,false,true)
	_text(Vector2(72,737),line,29,CREAM,false,true)

func _display():
	_rect(Rect2(36,24,322,64),INK,22,Color("d8ba7377"))
	_watermark(Vector2(75,53),GOLD)
	_text(Vector2(106,55),"下湾旧园",26,CREAM,false,true)
	_line(Vector2(230,45),Vector2(230,65),Color("e1be73a3"))
	_text(Vector2(248,55),"晒水",25,GOLD,false,true)
	_rect(EXIT,INK if _over!=4 else Color("24645a"),27,Color("acc5ad9e"))
	_text(EXIT.get_center(),"×   合上" if review else "×   离开",25,CREAM,true,true)
	for i in 3:
		var p=center(i)
		if _flow[i]<.02:_tag(i,p-Vector2(0,183))
		if _pressed==i and phase=="pour":
			# Keep the release cue above the finger as well as on the gauge.
			var centered=_in_band(i)
			var at=p+Vector2(80,-185)
			_rect(Rect2(at-Vector2(54,23),Vector2(108,46)),MINT if centered else DEEP,19,GOLD if not centered else INK)
			_text(at,"松手" if centered else ("舀回" if levels[i]>.80 else "添水"),24,INK if centered else CREAM,true,true)
			if centered:
				_overlay.draw_set_transform(p,0.,Vector2(1.,.832))
				_overlay.draw_arc(Vector2.ZERO,159.,0.,TAU,95,MINT,4.,true)
				_overlay.draw_set_transform(Vector2.ZERO)
		if phase in ["pour","ready"]:_gauge(i,p+Vector2(0,188))
		elif phase in ["pick","done"]:_mini_label(i,p+Vector2(0,188))
		if phase in ["pick","done"] and order[i]=="well":
			for j in 12:
				var a=j*2.39996
				var section=.618+.031*sin(8.*a+3.41*i+.11)+.015*cos(13.*a)
				var pt=p+Vector2(cos(a)*155,sin(a)*129)*(section+.097*sin(j*3.12+.27))
				_overlay.draw_set_transform(pt,a*.76)
				var r=1.75+1.58*sin(j*4.)
				_overlay.draw_rect(Rect2(-r,-r,r*2.,r*2.),Color("fcfcffdf"))
				_line(Vector2(-r,r),Vector2(r,-r),Color("99d8d6cf"),1.45)
				_overlay.draw_set_transform(Vector2.ZERO)
			for j in 4:
				var a=j*PI*.5+.471
				var at=p+Vector2(cos(a)*96,sin(a)*79)
				_star(at,maxf(0.,sin(_clock*3.+j*1.63))*12.,Color("fff7de"))
		if _drain[i]>0.:
			var h=_drain[i]
			_oval(p+Vector2(51,-96+108*h),Vector2(33,21),Color("f5dfb0"),-.88)
			_oval(p+Vector2(51,-96+108*h),Vector2(28,17),BLUE,-.88)
			_line(p+Vector2(72,-118+108*h),p+Vector2(136,-199+108*h),Color("c38d59"),12.)
		_stream(i,p)
	for k in 13:
		var w=fmod(_clock*.057+k*.663,1.)
		var pos=Vector2(1401.-1580.*w+18.*sin(_clock+k),127.+434.*w+84.*cos(k*51.))
		if k%5==0:_oval(pos,Vector2(11.,5.+sin(_clock+k)*2.),Color("ffedc3c0"),_clock*.77+k)
		else:_circle(pos,2.4,Color("ffffe2",.26+.23*sin(k+_clock*1.2)))
	_rect(Rect2(37,641,1206,144),DEEP,31,Color("c7b56d8e"))
	_caption()
