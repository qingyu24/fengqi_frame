extends Control
signal closed
const Rules=preload("res://arcade_rules.gd")
const LINK=Rules.LINK
const MEMORY=Rules.MEMORY
const CATCH=Rules.CATCH
const CARD=preload("res://arcade_symbols.svg")
const FONT=preload("res://NotoFarm.ttf")
const PAPER=Color("fff4d9")
const CREAM=Color("fffbe9")
const INK=Color("25443b")
const SUB=Color("587265")
const NIGHT=Color("133e39")
const TEAL=Color("1a7464")
const GOLD=Color("ffcc59")
const RUST=Color("ac4229")
const SHADOW=Color("391f1833")
const PAINT=[Color("d85b35"),Color("278970"),Color("347aa0")]
const SHADE=[Color("943c29"),Color("175c52"),Color("204e72")]
const LIGHT=[Color("ffe1b4"),Color("cff0c5"),Color("cce6ed")]
const FIELD=Rect2(53,155,864,542)
const RULES=[
	["点两个一样的果蔬，连线只能横竖走。","最多转两次弯，可以绕到棋盘外一格。","4.2 秒内继续配对，连击得分更高。","没有可连的图案时，自动免费重排。"],
	["开局可点「慢慢看」，记好再盖牌。","点两张牌配对，翻错时暂停计时。","连续配对可叠加连击，翻错就重新累计。","每关可再看两次，看牌不占答题时间。"],
	["按住拖动果篮，也可轻触位置让它过去。","接住水果和金星，避开紫色刺球。","漏接水果、金星或接到刺球，损失一颗心。","金星加倍得分，三颗心用完则本局结束。"]
]
const Shortcuts=["方向键移动    空格配对    H 提示    R 重排","方向键移动    空格翻牌    H 再看","左右方向键或 A / D 移动果篮"]
const LEVEL_NAMES=["晨露","花信","青穗","午晴","流萤","满仓","小满","麦浪","溪石","南风","雨脚","双虹","桂雨","晚霞","柿红","月出","星河","丰年"]
const CHAPTERS=["春风","夏雨","秋收"]
const PAGE_SIZE=6
var save_path="user://bay_arcade.json"
var rules=Rules.new()
var music=preload("res://arcade_music.gd").new()
var theme_art=preload("res://arcade_sky.gd").new()
var profile:
	get:return rules.state
var run:
	get:return rules.s
var page="lobby"
var game_index=0
var target_level=1
var history_page=0
var closing=false
var elapsed=0.
var t=0.
var refresh=0.
var clock_save=0.
var result={}
var zones={}
var down=""
var hot=""
var finger=-1
var kb=false
var pointer=Vector2.ZERO
var select_idx=0
var return_page="lobby"
var toast=""
var toast_left=0.
var highlight=[]
var hint_left=0.
var flash={}
var flash_t=0.
var spark=[]
var praise=""
var praise_at=Vector2.ZERO
var praise_t=0.
var touching=false
var glow=[0.,0.,0.]
var result_lock=0.
var _cache={}
var _pressed={}
var _last_second=0
var warn_origin="lobby"
var flips={}


func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	size=Vector2(1280,800)
	position=Vector2.ZERO
	mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(theme_art)
	add_child(music)
	rules.restore(save_path)
	music.muted=profile.muted
	if rules.recovered:_notice("已从备份恢复进度" if rules.state!=rules.fresh() else "没有完整存档，已开启新的游戏记录",3.8)
	touching=DisplayServer.is_touchscreen_available()
	queue_redraw()

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		if page=="play" and not closing and is_inside_tree():_pause()

func _exit_tree():
	if not closing and page=="play" and not rules.file_path.is_empty():rules.save()

func _notice(msg,seconds=2.):
	toast=msg
	toast_left=seconds
	queue_redraw()

func _commit():
	clock_save=0.
	if rules.save():return true
	_notice("本次进度暂未写入，请确认存储空间后再试",4.5)
	return false

func _goto(to):
	page=to
	elapsed=0.
	zones.clear()
	down=""
	hot=""
	finger=-1
	_pressed.clear()
	refresh=0.
	toast_left=0.
	flips.clear()
	if page!="result" and page!="play":
		spark.clear()
		praise_t=0.
	if page not in ["play","pause"]:
		highlight=[]
		hint_left=0.
		flash_t=0.
	queue_redraw()

func _leave(force=false):
	if closing:return
	if not force and rules.storage_failed and not _commit():
		warn_origin=page
		_goto("unsaved")
		return
	closing=true
	set_process_input(false)
	closed.emit()

func _select_game(g):
	game_index=clampi(g,0,2)
	target_level=profile.sessions[game_index].get("level",profile.unlocked[game_index])
	_goto("choose")

func _start(level):
	if not rules.start(game_index,level):return
	target_level=level
	select_idx=0 if game_index==CATCH else _first_available()
	highlight=[]
	flash_t=0.
	hint_left=0.
	_last_second=0
	_goto("play")
	_commit()

func _play_new():
	if not rules.can_play(game_index,target_level):
		target_level=profile.unlocked[game_index]
		queue_redraw()
		return
	if profile.sessions[game_index].is_empty():
		_start(target_level)
	else:
		return_page=page
		_goto("confirm")

func _resume():
	if not rules.resume(game_index):return
	select_idx=0
	if not run.board.is_empty():
		select_idx=_first_available()
	target_level=run.level
	_last_second=0
	_goto("play")
	clock_save=0.

func _pause():
	if page!="play":return
	if game_index==CATCH:run.aim=run.basket
	_goto("pause")
	_commit()

func _lobby():
	_goto("lobby")
	if not profile.sessions[game_index].is_empty():_commit()

func _finish(win):
	if page!="play":return
	result=rules.settle(win)
	result_lock=.38
	music.chord(win)
	_goto("result")
	if rules.storage_failed:_notice("成绩暂未写入，返回大厅时将重试",3.5)

func _back():
	match page:
		"lobby":_leave()
		"play":_pause()
		"pause":_resume()
		"confirm":_goto(return_page)
		"unsaved":_goto(warn_origin)
		_:_lobby()

func _action(key):
	if key=="" or closing:return
	if key.begins_with("tile"):
		_tap(int(key.substr(4)))
		return
	if key=="field":return
	music.tap()
	if key.begins_with("stall"):
		_select_game(int(key.substr(5)))
		return
	if key.begins_with("chapter"):
		var start=int(key.substr(7))*PAGE_SIZE+1
		target_level=clampi(profile.unlocked[game_index],start,start+PAGE_SIZE-1)
		queue_redraw()
		return
	if key.begins_with("level"):
		target_level=int(key.substr(5))
		queue_redraw()
		return
	match key:
		"back":_back()
		"save":
			if _commit():
				if page=="unsaved":_goto(warn_origin)
				_notice("当前进度已保存")
		"exit":
			_commit()
			_leave()
		"discard":_leave(true)
		"sound":
			profile.muted=not profile.muted
			music.muted=profile.muted
			if not profile.muted:music.tap()
			_commit()
		"history":
			history_page=0
			_goto("history")
		"old":history_page=mini(history_page+1,(profile.history.size()-1)/7)
		"recent":history_page=maxi(0,history_page-1)
		"lobby":_lobby()
		"play":_play_new()
		"confirm":_start(target_level)
		"continue":_resume()
		"pause":_pause()
		"retry":
			target_level=run.level
			_play_new()
		"next":
			if result.get("won",false) and result.level<Rules.LEVELS:_start(result.level+1)
		"study":
			if rules.study():_commit()
		"cover":
			if rules.cover():_commit()
		"clue":_hint()
		"shuffle":_shuffle()
		"select":_select_game(game_index)
	queue_redraw()

func _first_available():
	for i in run.board.size():
		if run.board[i]>=0:return i
	return 0

func _hint():
	if game_index==CATCH:return
	var next=rules.clue()
	if next.is_empty():
		_notice("次数已用完" if run.clues<=0 else "请等翻牌结束",1.4)
		return
	if game_index==LINK:
		highlight=next
		hint_left=4.2
		select_idx=next[0]
	_commit()

func _shuffle():
	if rules.manual_shuffle():
		highlight=[]
		flash_t=0.
		select_idx=_first_available()
		_commit()
		_notice("已重新排列，剩余 %d 次"%run.shuffle,1.35)
	elif game_index==LINK:_notice("主动重排次数已用完，无解时仍会自动重排",2.)

func _tap(i):
	if page!="play":return
	var was_open=i in run.open
	var event=rules.tap(i)
	if event.is_empty():return
	select_idx=i
	if game_index==MEMORY and not was_open and event.kind!="match":
		flips[i]=t
	match event.kind:
		"choose":music.tap()
		"other":music.tap()
		"blocked":
			music.miss()
			_notice("线路被挡住了，最多可拐两次弯",1.55)
		"mismatch":music.miss()
		"match":
			flash=event
			flash_t=.38
			highlight=[]
			hint_left=0.
			var pos=_cell(i)
			_reward(event.gain,pos)
			_burst(_cell(event.a),GOLD,10)
			if event.win:
				_finish(true)
				return
			if event.shuffled:_notice("没有可连的图案，已免费重排",1.85)
			if kb:select_idx=_first_available()
	_commit()
	queue_redraw()

func _burst(at,c,count):
	for i in count:
		if spark.size()>85:spark.pop_front()
		var angle=TAU*i/count
		var v=Vector2(cos(angle),sin(angle))*(72.+(i*97)%130)
		spark.append([at,v,.57,c,4+i%5])

func _reward(points,pos):
	music.good(run.chain)
	_burst(pos,GOLD,12)
	praise="+%d"%points
	if run.chain>=2:praise+="  连击%d"%run.chain
	praise_t=.74
	praise_at=pos

func _update(dt):
	if game_index==CATCH:
		var dir=int(_pressed.has(KEY_RIGHT) or _pressed.has(KEY_D))-int(_pressed.has(KEY_LEFT) or _pressed.has(KEY_A))
		if dir!=0:rules.aim(run.basket+dir*dt*1000.)
	if down in ["study","cover"] and run.peek>0.:return
	for evt in rules.tick(dt):
		match evt.kind:
			"time":
				_finish(false)
				return
			"fruit":
				_reward(evt.gain,FIELD.position+Vector2(evt.x,Rules.NET_Y-25.))
				if evt.win:
					_finish(true)
					return
			"miss","thorn":
				music.miss()
				_burst(FIELD.position+Vector2(evt.x,Rules.NET_Y),Color("ff6f36"),11)
				if evt.out:
					_finish(false)
					return
				_notice("当心刺球！" if evt.kind=="thorn" else "漏接了一颗",.8)
		_commit()
	if run.peek<=0. and run.time<6 and _last_second!=ceili(run.time):
		_last_second=ceili(run.time)
		music.tap()

func _process(dt):
	if closing:return
	# Process only foreground time. Keep catch collision steps short even
	# if a slow device occasionally drops a frame.
	var delta=minf(.15,dt)
	t+=delta
	elapsed+=delta
	refresh-=delta
	result_lock=maxf(0.,result_lock-delta)
	toast_left=maxf(0.,toast_left-delta)
	if page=="play":
		var todo=delta
		while todo>.00001 and page=="play":
			var slice=minf(.025,todo)
			_update(slice)
			todo-=slice
		if page=="play":
			clock_save+=delta
			if clock_save>=4.:_commit()
			flash_t=maxf(0.,flash_t-delta)
			hint_left=maxf(0.,hint_left-delta)
		praise_t=maxf(0.,praise_t-delta)
	if page=="lobby":
		for i in 3:
			var hover=hot=="stall"+str(i) or (kb and game_index==i)
			glow[i]=move_toward(glow[i],1. if hover else 0.,delta*6.)
	for i in range(spark.size()-1,-1,-1):
		var p=spark[i]
		p[0]+=p[1]*delta
		p[1].y+=245.*delta
		p[2]-=delta
		if p[2]<=0:spark.remove_at(i)
	if refresh<=0.:
		refresh=.048 if page in ["choose","history","pause","confirm"] else (.0 if page=="play" and game_index==CATCH else .027)
		queue_redraw()

func _hit(point):
	for key in zones:
		if zones[key].has_point(point):return key
	return ""

func _pointer(point,kind):
	pointer=point
	kb=false
	hot=_hit(point)
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hot!="" and hot!="field" else Control.CURSOR_ARROW
	match kind:
		"press":down=hot
		"release":
			var target=down
			down=""
			if target!="" and hot==target and result_lock<=0.:_action(target)
			return
	if down=="field" and page=="play" and game_index==CATCH:
		rules.aim(point.x-FIELD.position.x)
	queue_redraw()

func _next_live(step):
	for i in range(1,run.board.size()+1):
		var index=posmod(select_idx+i*step,run.board.size())
		if run.board[index]>=0:
			select_idx=index
			return

func _move_focus(dx,dy):
	var p=rules.point(select_idx)
	for i in range((run.rows if dy else run.cols)-1):
		p.x=posmod(p.x+dx,run.cols)
		p.y=posmod(p.y+dy,run.rows)
		var id=p.y*run.cols+p.x
		if run.board[id]>=0:
			select_idx=id
			return
	_next_live(dx+dy)

func _key(e):
	var key=e.keycode
	if not e.pressed:
		_pressed.erase(key)
		if page=="play" and game_index==CATCH and key in [KEY_D,KEY_A,KEY_LEFT,KEY_RIGHT]:rules.aim(run.basket)
		return
	if result_lock>0.:return
	var left=key in [KEY_LEFT,KEY_A]
	var right=key in [KEY_RIGHT,KEY_D]
	var up=key in [KEY_UP,KEY_W]
	var bottom=key in [KEY_DOWN,KEY_S]
	if e.echo and not (left or right or up or bottom):return
	_pressed[key]=true
	var ok=key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
	kb=true
	hot=""
	if key==KEY_ESCAPE:_back()
	elif key==KEY_M:_action("sound")
	elif page=="lobby":
		if key in [KEY_1,KEY_2,KEY_3]:_select_game(key-KEY_1)
		elif left or right:game_index=posmod(game_index+(-1 if left else 1),3)
		elif ok:_select_game(game_index)
		elif key==KEY_H:_action("history")
	elif page=="choose":
		if left or right or up or bottom:
			var delta=(-1 if left else 1) if left or right else (-3 if up else 3)
			target_level=clampi(target_level+delta,1,Rules.LEVELS)
		elif ok:_action("play")
		elif key==KEY_C and not profile.sessions[game_index].is_empty():_action("continue")
	elif page=="history":
		if right and (history_page+1)*7<profile.history.size():_action("old")
		if left and history_page>0:_action("recent")
	elif page=="play":
		if key==KEY_P:_pause()
		elif game_index==MEMORY and run.peek>0.:
			if ok:_action("cover")
			elif key==KEY_H:_action("study")
		elif game_index!=CATCH:
			if left or right or up or bottom:_move_focus(int(right)-int(left),int(bottom)-int(up))
			elif key==KEY_TAB:_next_live(-1 if e.shift_pressed else 1)
			elif ok:_tap(select_idx)
			elif key==KEY_H:_hint()
			elif key==KEY_R and game_index==LINK:_shuffle()
	elif page=="confirm":
		if ok:_action("confirm")
	elif page=="unsaved":
		if ok:_action("save")
		elif key==KEY_X:_action("discard")
	elif page=="pause":
		if key==KEY_X:_action("exit")
		elif ok or key==KEY_P:_resume()
		elif key==KEY_R:_action("retry")
		elif key==KEY_B:_lobby()
	elif page=="result":
		if ok:_action("next" if result.won and result.level<Rules.LEVELS else "retry")
		elif key==KEY_R:_action("retry")
		elif key==KEY_B:_lobby()
	queue_redraw()

func _input(e):
	if not is_visible_in_tree() or closing:return
	if e is InputEventScreenTouch:
		touching=true
		if e.pressed and finger==-1:
			finger=e.index
			_pointer(e.position,"press")
		elif finger==e.index:
			finger=-1
			if e.canceled:down=""
			else:_pointer(e.position,"release")
	elif e is InputEventScreenDrag:
		if e.index==finger:_pointer(e.position,"move")
	elif e is InputEventMouse:
		if e.device!=InputEvent.DEVICE_ID_EMULATION and finger==-1:
			if e is InputEventMouseMotion:_pointer(e.position,"move")
			elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
				_pointer(e.position,"press" if e.pressed else "release")
	elif e is InputEventKey:_key(e)
	else:return
	if is_inside_tree():get_viewport().set_input_as_handled()

# All drawing coordinates use the project's fixed 1280 × 800 logical viewport.
func _box(x,y,w,h,c,r=16,border=0,edge=INK):
	var key=[c,r,border,edge]
	if not _cache.has(key):
		var st=StyleBoxFlat.new()
		st.bg_color=c
		st.set_corner_radius_all(int(r))
		st.set_border_width_all(border)
		st.border_color=edge
		_cache[key]=st
	draw_style_box(_cache[key],Rect2(x,y,w,h))

func _txt(msg,x,y,n,c=INK,strong=false):
	var line=str(msg)
	var p=Vector2(round(x-FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x*.5),round(y+(FONT.get_ascent(n)-FONT.get_descent(n))*.5))
	if strong:draw_string_outline(FONT,p,line,HORIZONTAL_ALIGNMENT_LEFT,-1,n,2,c)
	draw_string(FONT,p,line,HORIZONTAL_ALIGNMENT_LEFT,-1,n,c)

func _icon(i,x,y,w):
	var a=Rect2(Vector2(i%4,i/4)*256.,Vector2(256,256))
	draw_texture_rect_region(CARD,Rect2(x-w*.5,y-w*.5,w,w),a)

func _disc(x,y,r,c):draw_circle(Vector2(x,y),r,c,true,-1.,true)
func _star(x,y,r,c=GOLD):
	var p=PackedVector2Array()
	for i in 10:p.append(Vector2(x,y)+Vector2.UP.rotated(i*PI*.2)*r*(1. if i%2==0 else .49))
	draw_colored_polygon(p,c)

func _stars(x,y,k,r):
	for j in 3:
		var a=x+(j-1)*r*2.45
		if j<k:
			_star(a,y+2,r,Color("b76322"))
			_star(a,y,r,Color("ffb634"))
			_star(a-r*.14,y-.16*r,r*.5,GOLD)
		else:_star(a,y,r,Color("d7ccac"))

func _sheet(x,y,w,h,c=PAPER):
	_box(x,y+10,w,h,SHADOW,31)
	_box(x,y+6,w,h,Color("815240"),31)
	_box(x,y,w,h,c,31,4,Color("644332"))
	_box(x+8,y+8,w-16,h-16,Color.TRANSPARENT,24,2,Color("cca26f"))

func _button(key,label,x,y,w,h,main=false,active=true,n=23):
	var pressed=down==key and active
	var fill=TEAL if main else CREAM
	var edge=NIGHT if main else Color("a57c51")
	if not active:
		fill=Color("dfdac6")
		edge=Color("b6b49c")
	else:
		zones[key]=Rect2(x,y,w,h+4)
		if hot==key:fill=fill.lightened(.13) if main else Color("ffdf86")
	_box(x,y+4,w,h,edge,17)
	if pressed:y+=4
	_box(x,y,w,h,fill,17,2,edge)
	_txt(label,x+w*.5,y+h*.5,n,(CREAM if main else INK) if active else SUB,main)

func _masthead(title):
	_button("back","离开游戏厅" if page=="lobby" else "返回大厅",44,38,170,61)
	_box(408,25,464,98,Color("693d29"),32)
	_box(406,18,468,99,NIGHT,32,5,GOLD)
	_box(417,29,446,77,TEAL,24,2,Color("9bd9b9"))
	for x in [461,819]:_star(x,68,22)
	_txt(title,640,69,42,CREAM,true)
	_button("sound","声音开" if not profile.muted else "声音关",1098,38,137,61)
	if page=="lobby":_button("history","战绩簿",933,38,140,61,true)

func _footer(line):
	_box(235,727,810,54,NIGHT,28,2,Color("9dcf9c"))
	_txt(line,640,754,20,CREAM)

# Use a two-leaf gold seal unique to the backs. Never reuse a playable face.
func _back_seal(x,y,w):
	var origin=Vector2(x,y)
	var green=Color("196256")
	var rim=Color("91dbad")
	draw_circle(origin,.291*w,green,true,-1.,true)
	draw_arc(origin,.278*w,0.,TAU,42,rim,1.7,true)
	draw_line(origin+Vector2(0,.155)*w,origin+Vector2(0,-.06)*w,GOLD,.033*w,true)
	for side in [-1.,1.]:
		var a=origin+Vector2(0,.07 if side<0 else .012)*w
		var b=origin+Vector2(.182*side,-.079 if side<0 else -.15)*w
		var edge=(b-a).normalized().orthogonal()*w*.061
		var c=PackedVector2Array()
		for j in 20:
			var v=TAU*float(j)/20.
			c.append(a.lerp(b,(1.-cos(v))*.5)+sin(v)*edge)
		draw_colored_polygon(c,Color("ffd273") if side<0 else Color("fff2ba"))
	draw_line(origin+Vector2(-.075,.156)*w,origin+Vector2(.075,.156)*w,GOLD,.028*w,true)
	_disc(x-w*.063,y-.144*w,.024*w,GOLD)

func _small_tile(i,x,y,w):
	_box(x-w*.5,y-w*.5+4,w,w,Color("a17755"),w*.2)
	_box(x-w*.5,y-w*.5,w,w,CREAM,w*.2,2,Color("fffffa"))
	if i==-1:
		_box(x-w*.43,y-w*.43,w*.86,w*.86,TEAL,w*.15)
		_back_seal(x,y,w)
	else:_icon(i,x,y,w*.88)

func _preview(g,x,y):
	var bob=sin(t*2.6+g)*5
	if g==LINK:
		draw_polyline(PackedVector2Array([Vector2(x-78,y+30),Vector2(x-78,y+83),Vector2(x+78,y+83),Vector2(x+78,y+30)]),RUST,6,true)
		for i in 6:_small_tile([3,7,2,0,6,0][i],x+(i%3-1)*79,y-46+i/3*79+(bob if i==0 or i==2 else 0),69)
	elif g==MEMORY:
		for i in 3:
			draw_set_transform(Vector2(x+(i-1)*78,y+(12 if i!=1 else -8)+bob),(i-1)*.24)
			_small_tile(8 if i!=1 else -1,0,0,101)
			draw_set_transform(Vector2.ZERO)
		for i in [-1,1]:_star(x+i*82,y-75+bob,15,PAINT[g])
	else:
		_icon(0,x-94,y-34+bob,73)
		_icon(6,x+91,y-19-bob,72)
		_icon(12,x,y-57+bob,85)
		_icon(14,x,y+33,150)
		_icon(1,x-106,y+45-bob,52)
		_icon(8,x+106,y+51+bob,55)

func _stalls():
	_masthead("风栖游戏厅")
	for i in 3:
		var key="stall"+str(i)
		var x=52+398*i
		var y=171-glow[i]*10+(4 if down==key else 0)
		var cx=x+190
		var session=profile.sessions[i]
		_sheet(x,y,380,520)
		_box(x+18,y+23,344,235,LIGHT[i],20)
		_preview(i,cx,y+150)
		_box(x-3,y-9,386,54,SHADE[i],19)
		for j in 9:
			var shade=PAINT[i] if j%2==0 else CREAM
			var a=x+22+j*42
			_disc(a,y+35,21,SHADE[i])
			_disc(a,y+30,21,shade)
			_box(a-21,y-6,42,37,shade,5)
		_box(cx-37,y-14,74,60,SHADE[i],24,3,GOLD)
		_txt("0"+str(i+1),cx,y+15,29,CREAM,true)
		_txt(Rules.NAMES[i],cx,y+297,36,SHADE[i],true)
		_txt(["绕过障碍，连接同类果蔬","记住位置，找出相同的牌","左右移动，接住掉落的水果"][i],cx,y+345,21,SUB)
		_star(cx-117,y+396,18,Color("f3a328"))
		_txt("%d / %d"%[rules.total_stars(i),3*Rules.LEVELS],cx-62,y+396,22)
		_txt("最高分  %d"%profile.best[i],cx+68,y+396,21)
		_box(x+36,y+440,308,58,SHADE[i],20)
		_box(x+36,y+435,308,58,PAINT[i],20,2,SHADE[i])
		_txt("选关    %d / %d"%[profile.unlocked[i],Rules.LEVELS] if session.is_empty() else "继续挑战  ·  第 %d 关"%session.level,cx,y+464,25,CREAM,true)
		zones[key]=Rect2(x,y-9,380,530)
	_footer("已完成 %d 局    ·    每款游戏独立保存进度    ·    %s"%[rules.total_rounds(),"点选摊位进入" if touching else "按 1 / 2 / 3 选游戏"])

func _choose():
	_masthead(Rules.NAMES[game_index])
	_sheet(52,157,1176,538)
	var g=game_index
	var n=target_level-1
	var cfg=Rules.ORCHARD[n] if g==CATCH else Rules.GRID[g][n]
	var m=profile.sessions[g]
	_box(77,181,479,490,LIGHT[g],20)
	_preview(g,316,283)
	for i in 4:_txt(RULES[g][i],317,413+43*i,21)
	_box(97,578,439,75,SHADE[g],20)
	_txt("通关得 1 星，剩余 23% 时间再得 1 星",316,599,20,CREAM)
	var streak=mini(5,cfg[2]) if g==MEMORY else 5
	_txt("最高连击达到 %d 次，再得 1 星"%streak,316,630,20,CREAM)
	var group=n/PAGE_SIZE
	for i in CHAPTERS.size():
		var first=i*PAGE_SIZE+1
		var x=588+i*205
		_button("chapter"+str(i),"%s   %d – %d"%[CHAPTERS[i],first,first+PAGE_SIZE-1],x,184,188,57,group==i,true,22)
	for i in PAGE_SIZE:
		var k=i+group*PAGE_SIZE
		var x=588+i%3*205
		var y=265+i/3*115
		var key="level"+str(k+1)
		var ok=rules.can_play(g,k+1)
		var on=n==k
		zones[key]=Rect2(x,y,188,101)
		_box(x,y+4,188,101,SHADE[g] if on else Color("c8bc9e"),17)
		_box(x,y,188,101,SHADE[g] if on else (CREAM if ok else Color("eae2ca")),17,3,GOLD if on or hot==key else Color("c8bc9e"))
		_txt("%02d   %s"%[k+1,LEVEL_NAMES[k]],x+94,y+30,24,CREAM if on else SUB,on)
		if ok:_stars(x+94,y+70,profile.stars[g][k],15)
		else:_txt("未解锁",x+94,y+70,19,CREAM if on else SUB)
	var spec=""
	if g==CATCH:
		spec="接住 %d 个   ·   %d 秒   ·   "%[cfg[0],cfg[1]]+("无刺球" if cfg[4]==0. else "留意紫刺球")
	elif g==MEMORY:
		spec="%d 张   ·   看牌 %d 秒   ·   翻牌 %d 秒"%[cfg[2]*2,cfg[4],cfg[3]]
	else:spec="%d 对   ·   %d 种果蔬   ·   %d 秒"%[cfg[0]*cfg[1]/2,cfg[2],cfg[3]]
	_txt("第 %d 关    "%target_level+spec,890,534,23,INK,true)
	var available=rules.can_play(g,target_level)
	var label="开始挑战" if m.is_empty() else "新开一局"
	if m.get("legacy",false):label="新版第 %d 关"%target_level
	if not available:label="回到第 %d 关"%profile.unlocked[g]
	if m.is_empty():_button("play",label,589,581,599,66,true)
	else:
		_button("play",label,590,581,223,66)
		var resume="继续旧局" if m.get("legacy",false) else "继续"
		_button("continue","%s  ·  第 %d 关  ·  %d 分"%[resume,m.level,m.score],834,581,353,66,true,true,21)
	_footer("通关第 %d 关即可开启这一关"%(target_level-1) if not available else ("已解锁 %d / %d 关    ·    点上方季节切换关卡"%[profile.unlocked[g],Rules.LEVELS] if touching else "方向键选关    回车开局    C 继续上次挑战    Esc 返回大厅"))

func _history():
	_masthead("战绩簿")
	_sheet(91,153,1098,549)
	for i in 6:_txt(["日期","游戏","关卡","得分","连击","星级"][i],[239,447,619,779,931,1075][i],196,22,SUB,true)
	if profile.history.is_empty():
		_icon(14,640,352,176)
		_txt("还没有战绩，去挑一款游戏试试吧",640,503,27)
	for i in 7:
		var idx=i+history_page*7
		if idx>=profile.history.size():break
		var a=profile.history[idx]
		var y=252+51*i
		if i%2==0:_box(115,y-24,1050,48,CREAM,10)
		_txt(a[5],239,y,20)
		_txt(Rules.NAMES[a[0]],447,y,22,SHADE[a[0]],true)
		_txt(a[1],619,y,23)
		_txt(a[2],779,y,23)
		_txt(a[4],931,y,23)
		if a[3]:_stars(1075,y,a[3],15)
		else:_txt("未通过",1075,y,19,SUB)
	_button("recent","上一页",133,605,183,61,false,history_page>0)
	_button("old","下一页",963,605,183,61,false,(history_page+1)*7<profile.history.size())
	_txt("%d / %d"%( [history_page+1,maxi(1,ceili(profile.history.size()/7.))] ),640,632,25)
	_footer("累计完成 %d 局    ·    显示最近 30 局成绩"%rules.total_rounds())

func _step():return minf(minf(764./run.cols,460./run.rows),139.)

func _cell(i):return _from_grid(rules.point(i))

func _from_grid(pt):
	var center=FIELD.get_center()
	var xy=Vector2(pt)-Vector2(run.cols-1,run.rows-1)*.5
	return (center+xy*_step()).clamp(FIELD.position+Vector2(17,17),FIELD.end-Vector2(17,17))

func _tiles():
	_box(53,155,864,542,NIGHT,23)
	_box(60,162,850,528,Color("206154"),19)
	var s=_step()
	var width=s-9.
	var offset=Vector2.ONE*width*.5
	var edge=int(width*.19)
	for i in run.board.size():
		var pt=_cell(i)
		var pos=pt-offset
		if run.board[i]<0:
			_disc(pt.x,pt.y,s*.057,Color("327464"))
			continue
		var key="tile"+str(i)
		zones[key]=Rect2(pos,Vector2.ONE*width)
		var picked=i in run.open
		var suggest=i in highlight and hint_left>0
		var focused=(kb and i==select_idx) or (not touching and hot==key)
		var lit=picked or suggest or focused
		var face=game_index==LINK or run.peek>0. or picked
		var anim=flips.has(i) and t-flips[i]<.22
		if anim:
			var beat=(t-flips[i])/.22
			var scale_x=maxf(.04,absf(cos(beat*PI)))
			draw_set_transform(Vector2(pt.x*(1.-scale_x),0),0,Vector2(scale_x,1.))
			face=beat>=.5
			if not face:picked=false
		var bg=CREAM
		if picked:bg=GOLD if run.lock==0 else Color("ffbb98")
		elif suggest:bg=Color("a4ffca")
		elif focused:bg=Color("fff4be")
		if lit:
			var outline=Color("99ffbd") if suggest else (Color("f37d2e") if picked else GOLD)
			_box(pos.x-4,pos.y-5,width+8,width+10,outline,edge+4)
		_box(pos.x,pos.y+3,width,width,Color("bca879"),edge)
		_box(pos.x,pos.y-2,width,width,bg,edge)
		if face:
			_icon(run.board[i],pt.x,pt.y-2,width*.89)
		else:
			_box(pos.x+5,pos.y+3,width-10,width-10,Color("249976"),edge-3)
			_box(pos.x+10,pos.y+8,width-20,width-20,TEAL,edge-5,2,Color("a2e9ce"))
			_back_seal(pt.x,pt.y-2,width)
			for dir in [-1,1]:_star(pt.x+width*.3*dir,pt.y-2+width*.29*dir,6,GOLD)
		if anim:draw_set_transform(Vector2.ZERO)
	if flash_t>0 and not flash.is_empty():
		var factor=flash_t/.38
		var pts=PackedVector2Array()
		for p in flash.path:pts.append(_from_grid(p))
		if pts.size()>1:
			draw_polyline(pts,Color(1,.77,.15,factor),13,true)
			draw_polyline(pts,Color(1,1,.97,factor),6,true)
			for p in pts:_disc(p.x,p.y,6,Color(1,1,.97,factor))
		for i in [flash.a,flash.b]:
			var p=_cell(i)
			_icon(flash.value,p.x,p.y,width*factor*.95)
	if run.peek>0.:
		_box(283,656,404,36,NIGHT,13)
		var text="记好后点右边的「开始翻牌」" if run.get("study",false) else "先记位置，盖牌后才开始计时"
		_txt(text,485,674,20,CREAM,true)

func _orchard():
	_box(53,155,864,542,Color("74c9d4"),23)
	for i in 28:
		draw_rect(Rect2(53,180+i*13,864,13),Color("74c9d4").lerp(Color("fcf0c0"),i/28.))
	for i in 3:
		var x=[165,460,758][i]+36*sin(i+run.age*.18)
		var y=308+sin(i*4.)*62
		_box(x-70,y,140,40,Color("fff9df"),20)
		for k in 3:_disc(x-31+k*31,y+9,26+12*(k%2),Color("fff9df"))
	for i in 6:
		var x=53+i*144
		var y=534+51*sin(i*2.6)
		_box(x,y,144,636-y,Color("8fca83"),65)
	_box(53,565,864,132,Color("86b859"),24)
	for i in 24:
		var x=76+35*i
		_box(x,535+5*cos(i),21,65,Color("dfac6f"),11)
	_box(53,559,864,18,Color("c98e55"),4)
	_box(53,558,864,10,Color("f4c988"),4)
	for i in 27:
		var x=72+31*i
		var y=615+34*sin(i*5.)
		_disc(x,y,8,Color("fff2ac"))
		_disc(x+6,y+5,6,Color("f69546"))
		_box(x-12,y+22,27,7,Color("569648"),3)
	var n=run.basket+53
	var radius=rules.orchard()[5]
	_box(n-radius,658,radius*2.,19,Color("35704699"),10)
	_icon(14,n,611,radius*2.26)
	if absf(run.aim-run.basket)>28:
		_box(53+run.aim-30,649,60,9,CREAM,5)
	for d in run.drops:
		if d[1]<0:continue
		var x=53+d[0]
		var y=155+d[1]
		var growth=clampf(d[1]/43.,0.,1.)
		if growth==0.:continue
		if d[2]==13:
			_disc(x,y,39*growth,Color("ffddd6"))
			_box(x-20,635,40,8,RUST,4)
		elif d[2]==12:_disc(x,y,42*growth,Color("fff9b6"))
		draw_set_transform(Vector2(x,y),sin(d[4]+run.age*2)*.21)
		_icon(d[2],0,0,76*growth)
		draw_set_transform(Vector2.ZERO)
	zones["field"]=FIELD

func _hud():
	_box(38,28,877,87,NIGHT,24,3,GOLD)
	_txt(Rules.NAMES[game_index],206,71,36,CREAM,true)
	_txt("第 %d 关   %s"%[run.level,LEVEL_NAMES[run.level-1]],462,71,26,GOLD)
	if run.peek>0.:
		_txt("慢慢看" if run.get("study",false) else "看牌   %.1f 秒"%maxf(.1,run.peek),748,71,33,GOLD,true)
		if not run.get("study",false):
			var total=float(Rules.GRID[MEMORY][run.level-1][4])
			if run.get("legacy",false):total=2.4 if run.level<=2 else 1.75
			if run.clues<2:total=minf(Rules.PREVIEW,2.+float(run.goal)*.25)
			_box(629,97,238,6,Color("37665a"),3)
			_box(629,97,maxf(4.,238.*minf(run.peek/total,1.)),6,GOLD,3)
	else:_txt("剩余  %02d : %02d"%[ceili(run.time)/60,ceili(run.time)%60],748,71,33,CREAM if run.time>=10 else Color("ff966f"),true)
	_button("pause","暂停",946,37,136,63,true)
	_button("sound","声音关" if profile.muted else "声音开",1100,37,136,63)
	_sheet(37,139,896,574)
	if game_index==CATCH:_orchard()
	else:_tiles()
	_sheet(953,139,288,574)
	_txt("本局得分",1097,195,23,SUB)
	_txt(run.score,1097,253,53,SHADE[game_index],true)
	_box(978,304,238,57,LIGHT[game_index],18)
	_txt(("已接  %d / %d" if game_index==CATCH else "消除  %d / %d")%[run.matched,run.goal],1097,332,26,INK,true)
	_box(979,377,237,14,Color("d5d3b5"),7)
	if run.matched:_box(979,377,237.*run.matched/run.goal,14,TEAL,7)
	_txt("连击  × %d"%run.chain,1097,436,31,RUST if run.chain>1 else SUB,true)
	if game_index==LINK and run.combo>0:_box(1008,460,178.*run.combo/4.2,6,Color("ef8e36"),4)
	_txt("最高连击  %d"%run.peak,1097,489,20,SUB)
	if game_index==CATCH:
		for j in 3:
			var x=1033+64*j
			var c=Color("e75442") if j<run.lifes else Color("d4d2b4")
			var pts=PackedVector2Array()
			for k in 48:
				var a=TAU*k/48.
				pts.append(Vector2(x+22*pow(absf(sin(a)),3)*signf(sin(a)),552-1.36*(13*cos(a)-5*cos(a*2)-2*cos(3*a)-cos(4*a))))
			draw_colored_polygon(pts,c)
		var hazard=rules.orchard()[4]>0.
		_icon(13 if hazard else 12,1015,621,68)
		_txt("避开紫刺球" if hazard else "金星双倍分",1127,621,23)
		_txt("拖动果篮接水果",1097,666,21,SUB)
	elif game_index==LINK:
		_button("clue","提示   × %d"%run.clues,979,536,237,60,true,run.clues>0)
		_button("shuffle","重排   × %d"%run.shuffle,979,613,237,60,false,run.shuffle>0)
	else:
		if run.peek>0.:
			if run.clues==2 and run.turns==0:
				_button("study","恢复倒数" if run.get("study",false) else "慢慢看",979,526,237,61)
			else:_txt("再看机会剩 %d 次"%run.clues,1097,557,22,SUB)
			_button("cover","开始翻牌" if run.clues==2 else "继续翻牌",979,609,237,62,true)
		else:
			_txt("翻牌  %d 次"%run.turns,1097,559,22)
			_button("clue","再看   × %d"%run.clues,979,609,237,62,true,run.clues>0 and run.lock<=0.)
	if run.peek>0.:
		var study=run.clues==2
		_footer(("点「慢慢看」可以停住倒数" if touching else "H 暂停看牌倒数    空格开始翻牌") if study and not run.get("study",false) else ("慢慢记，记住就可以盖牌" if touching else "按空格盖牌"))
	elif game_index==CATCH and rules.orchard()[4]==0.:_footer("这一关没有刺球，接住水果和金星" if touching else Shortcuts[CATCH]+"    P 暂停")
	else:_footer((RULES[game_index][1] if touching else Shortcuts[game_index]+"    P 暂停"))
	for p in spark:_star(p[0].x,p[0].y,p[4]*p[2]*2,p[3])
	if praise_t>0.:
		var p=praise_at.clamp(Vector2(148,235),Vector2(813,617))
		var y=p.y-20-50*(1.-praise_t/.74)
		_box(p.x-85,y-21,170,43,NIGHT,20)
		_txt(praise,p.x,y,22,GOLD,true)

func _modal():
	zones.clear()
	draw_rect(Rect2(0,0,1280,800),Color("082826bb"))
	if page=="unsaved":
		_sheet(307,221,666,352)
		_txt("进度尚未保存",640,288,37,RUST,true)
		_txt("暂时无法写入设备。",640,363,25)
		_txt("仍然离开将丢失上次存档之后的进度。",640,409,22,SUB)
		_button("back","取消",362,465,265,66,true)
		_button("discard","仍然离开",651,465,265,66)
	elif page=="confirm":
		_sheet(307,221,666,352)
		_txt("重新开始第 %d 关？"%target_level,640,288,37,RUST,true)
		var legacy=profile.sessions[game_index].get("legacy",false)
		_txt("按新版规则开局，将替换原来的未完成进度。" if legacy else "将替换这款游戏的未完成进度。",640,363,25)
		_txt("已获得的星星、战绩和解锁关卡都会保留。",640,409,22,SUB)
		_button("back","取消",362,465,265,66)
		_button("confirm","确认开始",651,465,265,66,true)
	elif page=="pause":
		_sheet(298,130,684,537)
		_txt("已暂停",640,201,41,TEAL,true)
		_txt("%s    ·    第 %d 关    ·    %d 分"%[Rules.NAMES[game_index],run.level,run.score],640,269,25)
		_txt("返回大厅或离开后，仍能继续本局。" if not rules.storage_failed else "无法保存，建议先检查可用存储空间。",640,321,22,SUB)
		_button("continue","继续游戏",354,367,572,69,true)
		_button("retry","重新开始",354,457,272,66)
		_button("lobby","返回大厅",654,457,272,66)
		_button("exit","保存并离开游戏厅",354,551,572,65)
	else:
		var win=result.won
		var more=win and result.level<Rules.LEVELS
		if win:
			for i in 56:
				var sec=elapsed*(1.+(i%4)*.13)
				var x=(i*161)%1280+sin(i+sec*3.)*48.
				var y=fposmod((i*181)%850+sec*142.,850.)-25
				_star(x,y,(7.+i%9)*(.65+.35*sin(sec*6+i)),[GOLD,CREAM,Color("8eeee0"),Color("ff9d6c")][i%4])
		_sheet(282,80,716,634)
		var title=("过关啦！" if more else "全关通过！") if win else ("时间到了" if run.time<=0. else "爱心用完啦")
		_txt(title,640,151,40,TEAL if win else RUST,true)
		_stars(640,236,mini(result.stars,int(elapsed*7)+1),41)
		_txt("%s   ·   第 %d 关   ·   %d / %d"%[Rules.NAMES[game_index],result.level,result.matched,result.goal],640,313,24)
		_txt("%d 分"%result.score,640,377,47,SHADE[game_index],true)
		if result.best:
			_box(802,352,119,49,RUST,16)
			_txt("新纪录",862,376,23,CREAM,true)
		_txt("基础分 %d    通关奖励 +%d    最高连击 %d"%[result.base,result.bonus,result.peak],640,439,23,SUB)
		_txt("已解锁第 %d 关"%(result.level+1) if more else ("试着集齐所有星星吧！" if win else RULES[game_index][1]),640,490,23)
		_button("next" if more else "retry","下一关" if more else "再来一局",348,533,584,63,true)
		_button("retry" if more else "select","再玩本关" if more else "选择关卡",348,616,278,59)
		_button("lobby","返回大厅",653,616,279,59)

func _draw():
	zones.clear()
	match page:
		"lobby":_stalls()
		"choose":_choose()
		"history":_history()
		"play":_hud()
		"pause","result","confirm","unsaved":_modal()
	if toast_left>0.:
		_box(249,724,782,56,RUST if rules.storage_failed else NIGHT,27,2,GOLD)
		_txt(toast,640,752,22,CREAM,true)
	if rules.storage_failed and page!="play":_button("save","重试保存",1073,730,174,53)
