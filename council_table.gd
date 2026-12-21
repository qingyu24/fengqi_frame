extends Control
signal finished(result:Dictionary)
const RULE=preload("res://council_rules.gd")
const FONT=preload("res://NotoFarm.ttf")
const OAT=Color("fff4d9")
const INK=Color("173f3b")
const TEAL=Color("15635a")
const GOLD=Color("ffca74")
const SHADE=Color("113531")
const RUSSET=Color("a84626")
const PALETTE=[Color("dc703a"),Color("338476"),Color("b99141")]
const MODEL=Rect2(44,138,730,460)
const EXIT=Rect2(1094,20,144,52)
const NEXT=Rect2(932,667,284,77)
const BACK=Rect2(804,667,113,77)
const STORE=Rect2(854,20,221,52)
const REVERT=Rect2(655,20,180,52)
const STAMP=Vector2(895,536)
const WAX=Vector2(1118,536)
var game
var vote=false
var mode="main"
var plan=0
var rows=[]
var history=[]
var phase="edit"
var model
var overlay
var index=0
var message=""
var timer=0.
var finger=-9
var held=""
var origin=Vector2.ZERO
const PORTRAITS=[preload("res://people1.png"),preload("res://people2.png")]
var pointer=Vector2.ZERO
var closed=false
var feedback=0.
var sealed=false
var keyboard=false
var turned=false
func _ready():
	size=Vector2(1280,800)
	mouse_filter=MOUSE_FILTER_STOP
	rows=RULE.pages(game)
	plan=clampi(int(RULE.book(game).get("draft",{}).get("plan",0)),0,2)
	if mode=="review":
		plan=int(game.story.choices[22])
		rows[plan]=RULE.complete(game)
		phase="display"
	queue_redraw()
	model=load("res://council_model.gd").new()
	model.position=MODEL.position
	model.size=MODEL.size
	model.clip_contents=true
	add_child(model)
	overlay=Control.new()
	overlay.size=size
	overlay.mouse_filter=MOUSE_FILTER_IGNORE
	overlay.draw.connect(_paint)
	add_child(overlay)
	_refresh()
func _draw():
	draw_rect(Rect2(0,0,1280,800),Color("112b2acc"))
	var mat=StyleBoxFlat.new()
	mat.bg_color=Color("224e44")
	mat.set_corner_radius_all(34)
	draw_style_box(mat,Rect2(16,9,1248,782))
	for i in 17:draw_line(Vector2(32,120+i*39),Vector2(1246,120+i*39),Color("afd9cd0b"),2.)
func _refresh():
	model.set_plan(plan,rows[plan].duplicate(),phase!="edit")
	overlay.queue_redraw()
func _process(dt):
	if closed:return
	if timer>0 or feedback>0:
		timer=maxf(0.,timer-dt)
		feedback=maxf(0.,feedback-dt)
		if timer<=0:message=""
		overlay.queue_redraw()
func _tell(s):
	message=s
	timer=2.7
	overlay.queue_redraw()
func _sound(which="seed",pitch=1.):
	if game.sounds:game.sounds.play(which,-14.,pitch)
func tab(i):return Rect2(44+i*246,80,238,58)
func minus(i):return Rect2(965,206+i*111,70,65)
func plus(i):return Rect2(1141,206+i*111,70,65)
func promise(i):return Rect2(825+i*197,500,188,76)
func balance():
	var a=rows[plan]
	return 100-int(a[0]+a[1]+a[2])
func _memo():
	history.append([plan,rows[plan].duplicate()])
	if history.size()>60:history.pop_front()
func _adjust(i,d):
	if phase!="edit":return
	if d<0 and rows[plan][i]<=0:_tell("这里已没有多余的工日。");return
	if d>0 and balance()<d:_tell("先从另一栏取回五天。");return
	_memo()
	index=i
	message=""
	rows[plan][i]+=d
	_sound("seed",1.16 if d>0 else .78)
	_refresh()
func _finish(action,j=-1):
	if closed:return
	closed=true
	set_process_input(false)
	var r={}
	if action!="":r={"action":action,"plan":plan,"rows":rows.duplicate(true),"choice":j,"day":game.day}
	finished.emit(r)
func _reset():
	finger=-9
	held=""
	if is_instance_valid(overlay):overlay.queue_redraw()
func _part(p):
	if EXIT.has_point(p):return "exit"
	if MODEL.has_point(p):return "model"
	if phase=="display":return "exit" if NEXT.has_point(p) else ""
	if NEXT.has_point(p) and phase!="ask":return "next"
	if BACK.has_point(p):return "back"
	if phase=="sign":
		if not sealed and p.distance_to(STAMP)<73:return "seal"
		return ""
	if phase=="ask":
		for i in 2:
			if promise(i).has_point(p):return "pledge"+str(i)
		return ""
	if phase=="discard":return ""
	if STORE.has_point(p):return "save"
	for i in 3:
		if tab(i).has_point(p):return "plan"+str(i)
	if phase=="edit":
		if REVERT.has_point(p):return "restore"
		for i in 3:
			if minus(i).has_point(p):return "-"+str(i)
			if plus(i).has_point(p):return "+"+str(i)
	return ""
func _go(s):
	if s=="exit":
		if mode!="review" and not history.is_empty() and phase!="discard":
			phase="discard"
			_refresh()
		else:_finish("")
		return
	if s=="save":_finish("draft");return
	if s=="next" and phase=="display":_finish("");return
	if phase=="display":return
	if s.begins_with("plan") and phase in ["edit","test"]:
		plan=int(s.right(1))
		phase="edit"
		_sound("plucked",1.+.125*plan)
	elif s.begins_with("-") or s.begins_with("+"):
		_adjust(int(s.right(1)),5 if s.begins_with("+") else -5)
		return
	elif s=="restore" and phase=="edit":
		_memo()
		rows[plan]=RULE.BASE[plan].duplicate()
	elif s=="back":
		if phase=="edit":
			if history.is_empty():_tell("还没挪过工日。");return
			var last=history.pop_back()
			plan=last[0]
			rows[plan]=last[1]
		else:
			phase="edit"
			sealed=false
	elif s=="next":
		match phase:
			"edit":
				if balance()!=0:_tell("还有 %d 天没排。点加号分给一处。"%balance());return
				phase="test"
				_sound("ding")
			"test":
				if vote:phase="sign";sealed=false
				elif mode=="visit":_finish("draft");return
				else:phase="ask"
			"ask":_tell("点一下想写进提案的那项约定。");return
			"discard":_finish("draft");return
			"sign":
				if not sealed:_tell("把木印移到右边的圆里。也可以轻点木印。");return
				_finish("posted",plan)
				return
	elif s.begins_with("pledge") and phase=="ask":
		_finish("pledge",int(s.right(1)))
		return
	elif s=="seal" and phase=="sign":
		sealed=true
		feedback=.42
		_sound("hoe",.68)
	else:return
	message=""
	_refresh()
func _key(k):
	if k==KEY_ESCAPE:_go("exit");return
	if k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_E]:
		_go("seal" if phase=="sign" and not sealed else "next")
	elif k==KEY_BACKSPACE:_go("back")
	elif k==KEY_S and phase in ["edit","test"]:_go("save")
	elif k in [KEY_1,KEY_2,KEY_3]:
		if phase=="ask" and k!=KEY_3:_go("pledge"+str(k-KEY_1))
		else:_go("plan"+str(k-KEY_1))
	elif k==KEY_R and phase=="edit":_go("restore")
	elif k in [KEY_UP,KEY_DOWN,KEY_TAB]:
		index=posmod(index+(-1 if k==KEY_UP else 1),3)
		overlay.queue_redraw()
	elif k in [KEY_LEFT,KEY_RIGHT]:_adjust(index,5 if k==KEY_RIGHT else -5)
	elif k in [KEY_A,KEY_D]:model.turn(-48. if k==KEY_A else 48.)
func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:_reset()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready() and not closed:_go("exit")
func _input(e):
	if closed or not is_visible_in_tree():return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if e.pressed and not e.echo and finger==-9:keyboard=true;_key(e.keycode)
		return
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouseButton or e is InputEventMouseMotion):return
	get_viewport().set_input_as_handled()
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
	var id=e.index if e is InputEventScreenTouch or e is InputEventScreenDrag else -1
	if finger!=-9 and finger!=id:return
	var p=e.position
	if e is InputEventScreenTouch and e.canceled:_reset();return
	if e is InputEventScreenDrag or e is InputEventMouseMotion:
		if id!=finger:return
		if held=="model":
			model.turn(p.x-pointer.x)
			turned=true
		pointer=p
		overlay.queue_redraw()
	elif e.pressed:
		finger=id
		held=_part(p)
		keyboard=false
		origin=p
		pointer=p
		overlay.queue_redraw()
	elif id==finger:
		var a=held
		_reset()
		if a=="seal" and (p.distance_to(WAX)<90 or p.distance_to(origin)<25):_go(a)
		elif a!="seal" and a!="" and _part(p)==a:_go(a)
func _box(r,c,curve=17,outline=Color.TRANSPARENT):
	var st=StyleBoxFlat.new()
	st.bg_color=c
	st.set_corner_radius_all(curve)
	if outline.a>0:
		st.border_color=outline
		st.set_border_width_all(2)
	overlay.draw_style_box(st,r)
func _txt(x,y,s,px,col,w,center=false):
	var fs=px
	while fs>15 and FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>w:fs-=1
	overlay.draw_string(FONT,Vector2(x,y+fs*.35),s,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,w,fs,col)
func _btn(r,label,bg,fg=INK,sz=23):
	_box(r,bg,16)
	_txt(r.position.x+4,r.get_center().y,label,sz,fg,r.size.x-8,true)
func _paint():
	var a=rows[plan]
	var u=RULE.units(a)
	var is_day=phase=="edit"
	var live=phase in ["ask","sign","display","discard"]
	_txt(51,48,"下湾旧园    /    明年的一百个工日" if not vote else "烤炉街    /    第十三封回信",27,OAT,580)
	if not live:
		if is_day:_btn(REVERT,"恢复本案",SHADE,OAT,21)
		_btn(STORE,"收好草案",Color("437b6e"),OAT)
	_btn(EXIT,"放弃修改" if phase=="discard" else "离开",SHADE,OAT,21)
	for j in 3:
		var r=tab(j)
		_box(r,OAT if j==plan else SHADE,13)
		_txt(r.position.x,109,RULE.NAMES[j],24,INK if j==plan else (Color("9fbaaf") if live else OAT),238,true)
	_box(Rect2(40,134,738,468),Color.TRANSPARENT,10,OAT)
	var tip="左右拖动，可转动模型。" if not turned else "试摆不会扣除金币。"
	if keyboard:tip="上下选栏，左右调工日，1 到 3 切换。"
	if not is_day:tip="收工时分    /    "+RULE.tally(plan,a)
	_box(Rect2(204,538,410,47),Color("112f31dc"),21)
	_txt(209,561,tip,19,OAT,400,true)
	_box(Rect2(44,613,730,148),SHADE,20)
	var face=RULE.FACES[plan]
	var t=PORTRAITS[face/6]
	var unit=t.get_size()/Vector2(3,2)
	var rect=Rect2(62,627,120,120)
	_box(rect,OAT,18)
	overlay.draw_texture_rect_region(t,rect,Rect2(Vector2(face%3,(face%6)/3)*unit+Vector2.ONE*3,unit-Vector2.ONE*6))
	_txt(205,643,RULE.SPEAKER[plan]+"     /     "+("开工以前" if is_day else "傍晚"),20,GOLD,535)
	var line=["种得再多，棚下没人分拣，晚船也带不走。","桥短一截，最后几筐就得在岸边等一夜。","汤够了，也得留人给工坊烧碗。"][plan]
	_txt(205,687,line if is_day else RULE.shortfall(plan,a),23,OAT,544)
	_txt(205,726,RULE.voice(plan,a),22,Color("c2e8ce"),542)
	_box(Rect2(793,117,443,645),Color("f8edcf"),24)
	_txt(819,161,"工日     %d / 100"%(100-balance()),24,INK,227)
	_txt(1038,161,"可拨 %d 天"%balance(),23,RUSSET,175,true)
	if phase in ["ask","sign","discard"]:
		_txt(827,233,RULE.NAMES[plan],33,TEAL,374)
		for i in 3:_txt(827+128*i,296,RULE.KIND[plan][i]+" "+str(a[i]),20,INK,125)
		_txt(827,347,RULE.tally(plan,a),24,RUSSET,377)
		if phase=="ask":
			_txt(827,408,"有薪轮班   交付 11 份、留 15 天各分一份",19,INK,380)
			_txt(827,451,"夜间照明   交付 9 份、留 20 天各分一份",19,INK,380)
			for i in 2:_btn(promise(i),RULE.PLEDGE[i],TEAL,OAT)
			_txt(827,610,"三案共用这项约定，寄信时再定地点。",19,INK,380)
		elif phase=="sign":
			_txt(827,401,"写进信里    /    "+RULE.PLEDGE[RULE.pledge(game)],21,INK,380)
			_txt(827,445,"把印章拖进圆圈，投递前还可以改。",19,INK,380)
			overlay.draw_arc(WAX,57,0,TAU,56,RUSSET,2,true)
			if sealed:
				overlay.draw_arc(WAX,46+feedback*9.,0,TAU,56,RUSSET,4,true)
				_txt(WAX.x-45,WAX.y,"风栖",32,RUSSET,90,true)
			else:
				_txt(957,538,"→",29,INK,85,true)
				var c=pointer if held=="seal" else STAMP
				_box(Rect2(c-Vector2(46,17),Vector2(92,52)),Color("8e4327"),10)
				_box(Rect2(c-Vector2(30,55),Vector2(60,60)),Color("bb673c"),12)
				_box(Rect2(c-Vector2(48,-34),Vector2(96,10)),RUSSET,5)
				_txt(c.x-43,c.y+8,"公印",21,OAT,86,true)
			_txt(827,619,RULE.forecast(plan,a,RULE.pledge(game)),19,INK,380)
		else:
			_txt(827,435,"草案改过了。要把它收好吗？",25,INK,376)
			_txt(827,499,"点右上方「放弃修改」可恢复上次记录。",19,RUSSET,376)
	else:
		for i in 3:
			var y=236+i*111
			if keyboard and i==index and is_day:_box(Rect2(810,y-44,410,94),Color("ecd49c"))
			_txt(824,y-13,RULE.KIND[plan][i],25,INK,136)
			_txt(824,y+20,"%d %s"%[u[i],RULE.UNIT[plan][i]],18,TEAL,137)
			if is_day:
				_btn(minus(i),"−",TEAL if a[i]>0 else Color("abac90"),OAT,31)
				_btn(plus(i),"＋",TEAL if balance()>0 else Color("d7c9ab"),OAT if balance()>0 else INK,27)
			_txt(1036,y,str(a[i]),29,INK,105,true)
			for j in 20:
				_box(Rect2(824+j*19.25,y+46,16,11),PALETTE[i] if j<a[i]/5 else Color("dfd5bc"),3)
		_txt(820,568,("预计"+RULE.tally(plan,a)) if is_day else ("比原案交付   %+d     留用   %+d"%[RULE.output(a)-RULE.output(RULE.BASE[plan]),u[2]-RULE.units(RULE.BASE[plan])[2]]),22,RUSSET,393)
		_txt(820,614,("按减号取回 5 天，再拨给别处。" if is_day else "还可重排、换提案，或保留这一份。") if phase!="display" else "这是开工前你写下的安排。",20,INK,395)
	if phase!="display":_btn(BACK,"撤销" if is_day else "重排",Color("e3d4b3"),INK,21)
	var lab={"edit":"试排一天","test":"写进信里" if vote else ("收好草案" if mode=="visit" else "听听大家的意见"),"sign":"盖上公印" if not sealed else "投进红邮筒","ask":"先不决定","display":"合上模型","discard":"保存后离开"}[phase]
	if phase!="ask":_btn(NEXT,lab,TEAL,OAT)
	if phase=="ask":_txt(940,701,"点上方的约定，或重排。",20,INK,269,true)
	if message!="":
		_box(Rect2(804,575,420,77),INK)
		_txt(818,612,message,21,GOLD,392,true)
