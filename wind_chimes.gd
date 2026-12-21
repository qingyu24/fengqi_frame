extends Control

signal finished(result:Dictionary)
var game
const FACE=preload("res://NotoFarm.ttf")
const HARBOR=preload("res://wind_chimes_harbor.gd")
const BRONZE=preload("res://wind_chimes_bronze.gd")
const INK=Color("163c38")
const PEARL=Color("fff1d4")
const GOLD=Color("f5bc65")
const MINT=Color("95edd3")
const EXIT=Rect2(1110,25,137,59)
const AGAIN=Rect2(63,683,177,70)
const CLOSE=Rect2(432,680,416,70)
const TEMPO=1.08
const NOTES=["预警","分洪","点清人数"]
const KEYS=[KEY_A,KEY_S,KEY_D]
var has_rubbing=false
var lookout=preload("res://night_signal.gd").new()
var stage=0
var phase="listen"
var beat_left=.86
var step=0
var ages=[9.,9.,9.]
var clock=0.
var hits=0
var errors=0
var hint=""
var hint_age=0.
var paused=false
var sent=false
var harbor
var scene
var hud
var voices=[]
static var shared_clips=[]
var clips=[]
var replace_at=-1
var _pcm=PackedByteArray()
var _sample=0
var mouse=-1
var mobile=false
var _styles={}
var _last_hit=-1.
var _on_beat=[false,false,false]


func _ready():
	size=Vector2(1280,800)
	if game!=null and game.get("story") is Dictionary:
		var workshop=game.story.get("workshop")
		has_rubbing=workshop is Dictionary and workshop.has("first")
		if has_rubbing:lookout.face=int(workshop.get("study",-1))
	mouse_filter=Control.MOUSE_FILTER_STOP
	focus_mode=Control.FOCUS_ALL
	mobile=OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	harbor=HARBOR.new()
	harbor.size=size
	harbor.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(harbor)
	var screen=SubViewportContainer.new()
	screen.size=size
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	screen.stretch=true
	add_child(screen)
	var view=SubViewport.new()
	view.own_world_3d=true
	view.transparent_bg=true
	view.size=Vector2i(1280,800)
	view.msaa_3d=Viewport.MSAA_DISABLED if mobile else Viewport.MSAA_2X
	screen.add_child(view)
	# This is a decorative viewport. All controls remain on the main canvas.
	view.gui_disable_input=true
	scene=BRONZE.new()
	view.add_child(scene)
	scene.build()
	hud=Control.new()
	hud.size=size
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	hud.draw.connect(_hud)
	for i in 5:
		var player=AudioStreamPlayer.new()
		add_child(player)
		voices.append(player)
	if shared_clips.size()==3:clips=shared_clips.duplicate()
	if composing:_load_score()
	grab_focus()

func target_center(i):
	return Vector2(292+i*348,313)

func wanted():
	return step if phase=="echo" and not paused else -1

func _finish(result):
	if sent:return
	sent=true
	set_process(false)
	set_process_input(false)
	for p in voices:p.stop()
	finished.emit(result)

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		paused=true
		for p in voices:p.stop()
		if is_instance_valid(hud):hud.queue_redraw()

func _input(event):
	if sent or not is_visible_in_tree():return
	if event is InputEventKey and event.pressed:
		get_viewport().set_input_as_handled()
		if event.echo:return
		if lookout.open:
			if paused:_resume()
			elif event.keycode in [KEY_ESCAPE,KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]:lookout.open=false
			elif event.keycode in KEYS:lookout.pick(KEYS.find(event.keycode))
			elif event.keycode in [KEY_1,KEY_2,KEY_3]:lookout.pick(event.keycode-KEY_1)
			return
		if phase=="done" and not paused and event.keycode==KEY_L:
			lookout.open=true
			return
		if event.keycode==KEY_ESCAPE:
			_back()
		elif paused:
			_resume()
		elif event.keycode==KEY_T:slow=not slow
		elif composing and event.keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_R,KEY_BACKSPACE]:
			var shortcuts={KEY_SPACE:PLAY,KEY_R:REST,KEY_BACKSPACE:UNDO}
			_edit(shortcuts.get(event.keycode,KEEP).get_center())
		elif event.keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
			_press(CLOSE.get_center() if phase=="done" else AGAIN.get_center())
		elif event.keycode in KEYS:
			_strike(KEYS.find(event.keycode))
		elif event.keycode in [KEY_1,KEY_2,KEY_3]:
			_strike(event.keycode-KEY_1)
	elif event is InputEventScreenTouch or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if event.device==InputEvent.DEVICE_ID_EMULATION or not event.pressed or event.canceled:return
		if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT:return
		_press(get_global_transform_with_canvas().affine_inverse()*event.position)
	elif event is InputEventMouseMotion and not mobile:
		mouse=_bell_at(get_global_transform_with_canvas().affine_inverse()*event.position)

func _bell_at(p):
	for i in 3:
		if absf(p.x-target_center(i).x)<164 and p.y>=131 and p.y<=592:return i
	return -1

func _resume():
	paused=false
	beat_left=maxf(.74,beat_left)
	grab_focus()

func _press(p):
	if sent:return
	if paused:
		_resume()
	elif lookout.open:lookout.touch(p)
	elif phase=="done" and lookout.BUTTON.has_point(p):lookout.open=true
	elif SLOW.has_point(p):
		slow=not slow
	elif composing:_edit(p)
	elif EXIT.has_point(p):
		_finish({})
	elif phase=="done" and CLOSE.has_point(p):
		_finish({"signal":lookout.found,"quality":3 if hits>=4 and errors==0 else (2 if hits>=2 else 1)})
	elif phase!="done" and AGAIN.has_point(p):
		for v in voices:v.stop()
		ages.fill(9.)
		stage=0
		step=0
		hits=0
		errors=0
		phase="listen"
		beat_left=.86
		_on_beat.fill(false)
		_last_hit=-1.
		hint_age=0.
	else:
		var bell=_bell_at(p)
		if bell>=0:_strike(bell)

func _strike(i):
	if sent or paused or phase in ["wait","turn"]:return
	if composing:
		_edit(target_center(i))
		return
	if clock-_last_hit<.09:return
	_last_hit=clock
	if phase=="listen":
		_tip("先看两道笔痕，等光圈亮起再试。")
		return
	# Save the unrecorded note until the pause. The player can improvise
	# freely on all three bells once the last one has been tested.
	if i==2 and wanted()!=2 and phase!="done":
		_tip("第三声先留空。照着两道笔痕敲。")
		return
	_ring(i)
	if phase=="done":return
	if i!=wanted():
		errors+=1
		beat_left=TEMPO
		_tip("听见了。再试一试「"+NOTES[step]+"」这口钟。")
		return
	hint_age=0.
	var in_time=absf(beat_left)<.26
	_on_beat[i]=in_time
	if in_time:hits+=1
	if stage==0 and step==1:
		stage=1
		step=0
		phase="turn"
		beat_left=1.45
	elif step==2:
		phase="done"
	else:
		step+=1
		if step==1:
			beat_left=TEMPO
		else:
			phase="wait"
			beat_left=2.65
		if in_time and step==1:_tip("合拍了。再敲分洪钟。")

func _tip(s):
	hint=s
	hint_age=1.08

func _process(dt):
	if paused:return
	dt=minf(dt,.12)
	if confirm_left>0.:
		confirm_left-=dt
		if confirm_left<=0.:response=""
	if slow:dt*=.68
	clock+=dt
	beat_left-=dt
	hint_age-=dt
	for i in 3:ages[i]+=dt
	# Synthesize the chimes in small chunks while the score is introduced.
	var audible=_audible()
	if audible and clips.size()<3:_make_clip(clips.size())
	if not audible:
		for p in voices:
			if p.playing:p.stop()
	if composing:_play_step(dt)
	if phase=="echo" and beat_left<-.26:
		# A missed beat comes around again without dropping a correct note.
		beat_left+=TEMPO+.26
	if phase in ["turn","wait"] and beat_left<=0:
		phase="echo"
		beat_left=TEMPO
	elif phase=="listen" and beat_left<=0:
		if step<2:
			_ring(step)
			step+=1
			beat_left=TEMPO if step==1 else 1.65
		else:
			step=0
			beat_left=TEMPO
			phase="echo"
	scene.animate(ages,clock)
	harbor.time=clock
	harbor.stillness=move_toward(harbor.stillness,1. if phase=="wait" else 0.,dt*.92)
	harbor.queue_redraw()
	hud.queue_redraw()

func _audible():
	if game==null or game.get("sounds")==null:return false
	return game.sounds.enabled and not game.sounds.muted

func _ring(i):
	ages[i]=0.
	_on_beat[i]=false
	if not _audible():return
	# A quick first strike must still sound after a cold launch.
	while clips.size()<=i:_make_clip(clips.size())
	var v=voices[0]
	for a in voices:
		if not a.playing:
			v=a
			break
		if a.get_playback_position()>v.get_playback_position():v=a
	v.stream=clips[i]
	v.volume_db=-10.5 if phase=="listen" else -8.5
	v.play()

func _make_clip(i:int):
	# Hum, strike, slightly split prime, tierce and a quickly fading metal partial.
	if _sample==0:_pcm.resize(64000)
	var freq:float=[293.665,440.,587.33][i]
	var end_sample=_sample+4000
	for s:int in range(_sample,end_sample):
		var t:=s/16000.
		var a:=t*TAU*freq
		var y:=(.22*sin(a*.501)+.28*sin(a)+.126*sin(a*1.006))*exp(-1.94*t)
		y+=(.091*sin(a*1.19)+.126*sin(a*2.014))*exp(-4.3*t)
		y+=(.082*sin(a*2.83)+.064*sin(a*4.33))*exp(-19.*t)
		_pcm.encode_s16(2*s,int(30500.*y*minf(t*380.,1.)*minf((2.-t)*8.,1.)))
	_sample=end_sample
	if _sample<32000:return
	var stream=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=16000
	stream.data=_pcm
	clips.append(stream)
	if clips.size()==3:shared_clips=clips.duplicate()
	_sample=0
	_pcm=PackedByteArray()

func _plate(r,c,border,radius=22):
	var key=[c,border,radius]
	if not _styles.has(key):
		var st=StyleBoxFlat.new()
		st.bg_color=c
		st.border_color=border
		st.set_border_width_all(2)
		st.set_corner_radius_all(radius)
		st.anti_aliasing=true
		_styles[key]=st
	hud.draw_style_box(_styles[key],r)

func _text(s,x,y,px=24,color=PEARL):
	var w=FACE.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	hud.draw_string(FACE,Vector2(round(x-w*.5),round(y+px*.34)),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _sparkles(x,i,t):
	# A short shower shows the beat landing even with sound switched off.
	var u=t/.91
	for j in 12:
		var span=124.+u*(37.+(j*29)%74)
		var p=Vector2(x+span*(-1. if j%2 else 1.),372-i*13-u*(80.+(j*61)%157)+u*u*59.)
		var s=(1.-u)*(4.+j%4)
		var c=Color(PEARL if j%3 else GOLD,1.-u)
		hud.draw_line(p-Vector2(0,s),p+Vector2(0,s),c,2.,true)
		hud.draw_line(p-Vector2(s*.68,0),p+Vector2(s*.68,0),c,2.,true)

func _hud():
	_plate(Rect2(32,25,302,59),INK,GOLD,28)
	_text("钟岬    /    风中的旧谱",183,53,23)
	_plate(EXIT,INK,Color("accaac"),28)
	_text("返回" if composing else "离开",1178,53,23)
	_plate(SLOW,GOLD if slow else INK,PEARL,28)
	_text("慢速中" if slow else "放慢节奏",981,53,21,INK if slow else PEARL)
	# Pencil marks on the back of the flood warrant. The third space stays blank.
	_plate(Rect2(428,26,424,73),PEARL,GOLD,12)
	_text("自由写曲   ·   钟声" if composing else ("十二年前的手令   ·   钟响" if has_rubbing else "十二年前的旧谱   ·   钟响"),582,61,21,INK)
	for i in 3:
		var p=Vector2(735+i*38,62)
		if composing:_text(str(i+1),p.x,p.y-3,20,INK)
		elif i<2:
			hud.draw_line(p+Vector2(6,-15),p+Vector2(-5,12),Color("5f594c"),2.1+2.1*i,true)
			hud.draw_line(p+Vector2(3,-12),p+Vector2(-8,14),Color("95826a"),1.5,true)
		if ages[i]<.75:
			hud.draw_circle(p,24.,Color(GOLD,.45*(1.-ages[i]/.75)))
		hud.draw_line(p+Vector2(-13,18),p+Vector2(13,18),Color("b89973"),1.5,true)
	for i in 3:
		var x=target_center(i).x
		var t=ages[i]
		if _on_beat[i] and t<.91:_sparkles(x,i,t)
		if t<1.45:
			for j in 2:
				var u=(t-j*.18)/1.27
				if u<0. or u>1.:continue
				var pts=PackedVector2Array()
				for k in 65:
					var a=k*TAU/64.
					pts.append(Vector2(x+(122+86*u)*cos(a),386-i*16+(12+25*u)*sin(a)))
				hud.draw_polyline(pts,Color(PEARL,1.-u),3.8-2.*u,true)
		var active=i==wanted()
		var hot=active or (t<.54 and phase not in ["wait","echo"])
		var r=Rect2(x-126,505,252,78)
		_plate(r,GOLD if hot else INK,PEARL if hot or mouse==i else Color("80ada0"),32)
		var c=INK if hot else PEARL
		_text(("钟声 "+str(i+1)) if composing else NOTES[i],x+27,542,26,c)
		var center=Vector2(x-77,544)
		hud.draw_circle(center,23,c)
		_text(["A","S","D"][i] if not mobile else str(i+1),center.x,center.y-1,21,GOLD if hot else INK)
		if active:
			_beat_arrow(x)
			var radius=24.+42.*clampf(beat_left/TEMPO,0.,1.)
			if beat_left<0.:radius+=absf(sin(beat_left*4.))*6.
			hud.draw_arc(center,radius,0,TAU,52,PEARL,3.2,true)
	_plate(Rect2(34,609,1212,164),Color("103432f7"),Color("bfab76"),29)
	if composing:_score_ui()
	elif phase=="done":
		_text("下湾没有回灯。那一晚，绳子停在第二声。" if lookout.found else "三口钟都能响。那一晚，他在等什么？",640,643,26)
		_plate(CLOSE,GOLD,PEARL,28)
		_text("收好钟谱",640,714,25,INK)
		_plate(lookout.BUTTON,INK,MINT,25)
		_text("望向两岸" if mobile else "望向两岸   L",1042,716,23,MINT)
		_text("合拍   %d / 5"%hits,239,716,21,MINT)
	else:
		var title="先看示范    ·    预警，然后分洪。"
		var line="看哪口钟在摇，稍后照着敲。"
		if phase=="echo":
			title="照着笔痕敲两声" if stage==0 else "再敲一遍。第二声之后，先等一等。"
			line="看箭头，出现「现在敲」时合拍。错过可等下一拍。"
			if step==2:
				title="手令上没记第三声。" if has_rubbing else "旧谱上没记第三声。"
				line="现在只试钟。点右边，听听它还能不能响。"
		if phase=="turn":
			title="两道笔痕，两声钟。"
			line="第二声之后，听听对岸。"
		if phase=="wait":
			title="两岸都点完人，才该敲第三声。"
			line="这边亮灯了。再看看对岸。" if beat_left>1.2 else "……下湾的灯一直没亮。"
			for j in 2:
				var x=[194,1086][j]
				_plate(Rect2(x-89,411,178,57),INK,GOLD if j==0 else PEARL,24)
				_text("这岸  ·  已齐" if j==0 else ("下湾  ·  等待" if beat_left>1.2 else "下湾  ·  未应"),x,439,21,PEARL)
		if phase=="listen" and step==2:
			title="第二道笔痕之后，只有风声。"
		_text(title,640,645,26)
		_plate(AGAIN,INK,Color("80ada0"),24)
		_text("从头示范",151,717,22)
		_text(hint if hint_age>0. else line,626,714,21,MINT if hint_age>0. else PEARL)
		for k in 3:
			var p=Vector2(1031+k*63,717)
			var marked=k<step and k<2
			hud.draw_circle(p,22,MINT if marked else Color("24504b"))
			hud.draw_arc(p,22,0.,TAU,40,GOLD if k==wanted() else Color("809f90"),2.,true)
			_text(str(k+1) if k<2 or stage>0 else "?",p.x,p.y-1,20,INK if marked else PEARL)
	if lookout.open:lookout.paint(self)
	if paused:
		hud.draw_rect(Rect2(0,0,1280,800),Color("092122d9"))
		_text("试钟暂停   ·   轻点继续",640,400,30)

# An eight-pulse phrase stays local to this page until explicitly put away.
const SLOW=Rect2(897,25,168,59)
const REST=Rect2(65,690,144,64)
const UNDO=Rect2(224,690,137,64)
const CLEAR=Rect2(376,690,156,64)
const PLAY=Rect2(548,690,192,64)
const KEEP=Rect2(920,690,288,64)
const FIRST=Vector2(460,651)
var composing=false
var tune=[]
var saved=[]
var cursor=-1
var playing=false
var pulse=0.
var slow=false
var confirm_left=0.
var response=""

static func valid_score(seq):
	if not seq is Array or seq.is_empty() or seq.size()>8:return false
	var sound=false
	for item in seq:
		if not (item is int or item is float):return false
		if not is_finite(item) or item< -1 or item>2 or item!=int(item):return false
		if item>=0:sound=true
	return sound

func _load_score():
	var old=game.story.get("workshop",{}).get("tune",[])
	if valid_score(old):
		for item in old:tune.append(int(item))
	saved=tune.duplicate()
	phase="write"

func _stop_music():
	playing=false
	cursor=-1
	for p in voices:p.stop()

func _back():
	if composing and saved!=tune and confirm_left<=0.:
		confirm_left=2.5
		response="再点返回放弃本次改动"
		return
	_finish({})

func _edit(p):
	if sent:return
	if EXIT.has_point(p):
		_back()
		return
	response=""
	confirm_left=0.
	for j in tune.size():
		if Rect2(FIRST.x+j*66-32,618,64,64).has_point(p):
			_stop_music()
			replace_at=j if replace_at!=j else -1
			return
	if PLAY.has_point(p):
		replace_at=-1
		if playing:_stop_music()
		elif valid_score(tune):
			playing=true
			cursor=-1
			pulse=0.
		else:response="先敲一口钟"
		return
	if KEEP.has_point(p):
		if valid_score(tune):_finish({"tune":tune.duplicate()})
		else:response="至少留一个钟声"
		return
	var i=_bell_at(p)
	if i<0 and not (REST.has_point(p) or UNDO.has_point(p) or CLEAR.has_point(p)):return
	_stop_music()
	var slot=replace_at
	replace_at=-1
	if UNDO.has_point(p):
		if not tune.is_empty():tune.pop_back()
	elif CLEAR.has_point(p):tune.clear()
	elif slot>=0 and slot<tune.size():
		tune[slot]=i
		if i>=0:_ring(i)
	elif tune.size()<8:
		tune.append(i)
		if i>=0:_ring(i)
	else:response="点选一拍可替换"

func _play_step(dt):
	if not playing:return
	if _audible() and clips.size()<3:return
	pulse-=dt
	if pulse>0.:return
	cursor+=1
	if cursor>=tune.size():
		playing=false
		cursor=-1
		return
	pulse+=.47
	var i=tune[cursor]
	if i>=0:_ring(i)

func _score_ui():
	_text("我的钟曲   /   %d 拍"%tune.size(),183,651,23,GOLD)
	for j in 8:
		var x=FIRST.x+66*j
		var active=j==cursor or j==replace_at
		var color=GOLD if active else (PEARL if j<tune.size() else Color("315653"))
		_plate(Rect2(x-26,626,52,50),color,MINT if j==tune.size() else color,13)
		if active:
			hud.draw_line(Vector2(x-15,681),Vector2(x+15,681),PEARL,4.,true)
		if j<tune.size():
			_text("休" if tune[j]<0 else str(tune[j]+1),x,651,23,INK)
		elif j==tune.size():_text("+",x,650,24)
	var msg=response if response!="" else ("回放中" if playing else "点钟写入下一拍")
	if response=="" and replace_at>=0:msg="点钟替换第 %d 拍"%(replace_at+1)
	elif response=="" and not playing and tune.size()==8:msg="点选一拍可替换"
	_text(msg,1074,651,19,PEARL)
	for entry in [[REST,"休一拍"],[UNDO,"撤回"],[CLEAR,"重写"],[PLAY,"停止" if playing else "回放"],[KEEP,"保存钟曲" if saved.is_empty() or saved!=tune else "收好"]]:
		var area=entry[0]
		_plate(area,GOLD if area==KEEP else INK,PEARL if area==KEEP else MINT,24)
		_text(entry[1],area.get_center().x,721,23,INK if area==KEEP else PEARL)
	_text("最多 8 拍",832,721,19,MINT)

func _beat_arrow(x):
	var y=469.-36.*clampf(beat_left/TEMPO,0.,1.)
	var pts=PackedVector2Array([Vector2(x-18,y),Vector2(x,y+13),Vector2(x+18,y)])
	hud.draw_polyline(pts,INK,12.,true)
	hud.draw_polyline(pts,PEARL,6.,true)
	if absf(beat_left)<=.26:
		_plate(Rect2(x-54,408,108,44),INK,GOLD,19)
		_text("现在敲",x,429,20,PEARL)
