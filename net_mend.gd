extends Control

signal finished(result:Dictionary)
var game
const PIER=preload("res://net_mend_pier.gd")
const ART=preload("res://net_mend_weave.gd")
const EXIT=Rect2(1090,20,158,71)
const BACK=Rect2(986,667,236,89)
const PICK=Rect2(903,667,294,89)
const NONE=-12
const ROW=15
const SQUARE=[-ROW,1,ROW,-1]
const GRIP=.68
const TIE=Rect2(675,666,287,90)
var phase="weave"
var ordinal=0
var time=0.
var since=0.
var errors=0
var first=true
var thread=[]
var holes=[]
var anchors=[]
var seam=[]
var knots=[]
var positions=PackedVector2Array()
var fibers=[]
var moves=[]
var placed={}
var complete=false
var keyboard=false
var selected=0
var idle=0.
var instant=0.
var hold=0.
var pointer=NONE
var touching=""
var tip=Vector2.ZERO
var tension=Vector2.ZERO
var aim=Vector2.ZERO
var key_down=0
var note=""
var warning=0.
var flashes=[]
var board
var view
var _edge_cache={}
var _sent=false
var _cooldown=0.
var _blocked=-1
var _hover=-1
var _drag_hit=-1

func _ready():
	size=Vector2(1280,800)
	mouse_filter=Control.MOUSE_FILTER_STOP
	focus_mode=Control.FOCUS_ALL
	grab_focus()
	var day=1
	if game!=null:
		if game.get("day")!=null:day=int(game.day)
		if game.get("story") is Dictionary and game.story.get("sites") is Dictionary:
			first=not game.story.sites.has("F")
	board=PIER.new()
	add_child(board)
	_make_net(posmod(day-1,8))
	view=ART.new()
	view.mend=self
	add_child(view)
	_begin()

# A single missing diamond followed by two with a common edge. There are two
# odd vertices in the latter, so start at one of them to weave without a cut.
func _make_net(seed):
	var a=3+(2 if seed&2 else 0)+(2 if seed&1 else 4)*ROW
	var b=9+(2 if seed&1 else 0)+(2 if seed&4 else 4)*ROW
	var c=10+3*ROW
	holes=[_rim(a),_rim(b)]
	for edge in _rim(c):
		if edge not in holes[1]:holes[1].append(edge)
	for edges in holes:
		var corners=[]
		for edge in edges:
			for i in [edge.x,edge.y]:
				if not i in corners:corners.append(i)
		anchors.append(corners)
		var start=corners[0]
		for corner in corners:
			var degree=0
			for edge in edges:
				if corner==edge.x or corner==edge.y:degree+=1
			if degree==3:
				start=corner
				break
		knots.append(start)
	positions.resize(ROW*7)
	for row in 7:
		for col in ROW:
			if (row+col)%2:continue
			var x=col+row*ROW
			moves.append(x)
			if row==6:continue
			for offset in [-1,1]:
				if col+offset not in range(ROW):continue
				var e=Vector2i(x,x+ROW+offset)
				if e not in holes[0] and e not in holes[1]:fibers.append(e)
	_pose()

func _rim(center):
	var a=[]
	for i in 4:a.append(_edge(center+SQUARE[i],center+SQUARE[(i+1)%4]))
	return a

func _edge(a,b):
	return Vector2i(mini(a,b),maxi(a,b))

func _begin():
	phase="weave"
	since=0.
	idle=0.
	instant=0.
	warning=0.
	thread=[knots[ordinal]]
	seam=[]
	selected=0
	_release()
	_choices()
	view.queue_redraw()

func _choices():
	_edge_cache.clear()
	for e in holes[ordinal]:
		if e in seam:continue
		if e.x==thread.back():_edge_cache[e.y]=e
		elif e.y==thread.back():_edge_cache[e.x]=e
	selected=0
	assert(phase!="weave" or not _edge_cache.is_empty())

func next_point()->Vector2:
	if phase=="done":return PICK.get_center()
	if phase=="weave":return positions[_edge_cache.keys()[selected]]
	return positions[thread.back()]

func _pose():
	for i in moves:
		var col=int(i)%ROW
		var row=floori(i/float(ROW))
		var fx=(col-7.)/7.
		var fy=row/6.
		var bend=(1.-fx*fx)
		var p=Vector2(640.+fx*(471.+51.*fy),133.+fy*440.)
		p.x+=sin(fy*PI)*fx*9.+2.5*sin(col*1.61+row*4.3+sin(.7*time))
		p.y+=bend*(15.+10.*sin(PI*fy)+4.1*sin(.64*col+time*.87))+4.6*sin(row*1.18+col*2.5+time*.17)
		if thread.size():
			var d=Vector2(col-int(thread.back())%ROW,row-floori(thread.back()/float(ROW)))
			p+=tension*clampf(1.-.22*d.length(),0.,1.)*(.38+.62*bend)
		for f in flashes:
			var dd=p.distance_to(f[0])
			var ripple=f[1]*370.-dd
			if ripple>=0. and ripple<173.:
				p+=Vector2(.33,1.)*sin(ripple*.051)*(1.-ripple/173.)*f[2]*maxf(0.,1.-dd/320.)
		positions[i]=p

func _process(delta):
	if _sent:return
	var dt=minf(delta,.1)
	time+=dt
	since+=dt
	idle+=dt
	instant+=dt
	_cooldown=maxf(0.,_cooldown-dt)
	warning=maxf(0.,warning-dt)
	for f in flashes:f[1]+=dt
	while flashes and flashes[0][1]>1.34:flashes.pop_front()
	if phase=="knot":
		if touching in ["grip","tighten"] or key_down:
			hold+=dt
			if hold>=GRIP:_tie()
		else:hold=maxf(0.,hold-3.*dt)
	elif phase=="switch" and since>=.54:
		ordinal=1
		_begin()
	elif phase=="drop" and since>=1.48:
		phase="done"
		since=0.
		_sound("seed",-17.,.93)
	aim=Vector2.ZERO
	if touching=="thread" and phase=="weave":
		aim=(tip-positions[thread.back()]).limit_length(99.)*.128
	elif phase=="knot":
		aim=Vector2(1,-1)*hold*13.
	tension=tension.lerp(aim,minf(1.,dt*13.))
	_pose()
	board.step(time)
	view.queue_redraw()

func _sound(clip,db,pitch):
	if game!=null and game.get("sounds")!=null and game.sounds.has_method("play"):
		game.sounds.play(clip,db,pitch)

func _place(i):
	if phase!="weave" or i<0 or i==thread.back():return
	if i not in _edge_cache:
		if i==_blocked or _cooldown>0.:return
		_blocked=i
		errors+=1
		_cooldown=.24
		warning=1.75
		note="这条边已经补过了。" if _edge(i,thread.back()) in placed else "沿网绳的斜向穿，别横过网眼。"
		_sound("foot",-12.,1.27)
		return
	_blocked=-1
	warning=0.
	idle=0.
	instant=0.
	var e=_edge_cache[i]
	seam.append(e)
	placed[e]=true
	thread.append(i)
	flashes.append([positions[i],0.,6.])
	_sound("plucked",-14.,[1.,1.122,1.335,1.498,1.682,1.998,2.243][seam.size()-1])
	_sound("foot",-23.,1.55)
	if seam.size()==holes[ordinal].size():
		phase="knot"
		since=0.
		hold=0.
		_release()
	else:_choices()

func _undo():
	if thread.size()<=1 or phase not in ["weave","knot"]:return
	_release()
	phase="weave"
	hold=0.
	thread.pop_back()
	placed.erase(seam.pop_back())
	_choices()
	idle=0.
	instant=1.
	warning=0.
	_sound("foot",-21.,.95)

func _tie():
	flashes.append([positions[thread.back()],0.,14.])
	_release()
	hold=0.
	_sound("ding",-14.,1.13 if ordinal==0 else 1.52)
	phase="switch" if ordinal==0 else "drop"
	since=0.
	idle=0.
	if ordinal==1:complete=true

func _release():
	pointer=NONE
	touching=""
	key_down=0
	_hover=-1
	_drag_hit=-1
	_blocked=-1

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_release()
		hold=0.

func quality():
	return 3 if errors==0 else (2 if errors<=3 else 1)

func _finish(take):
	if _sent:return
	_sent=true
	set_process_input(false)
	set_process(false)
	_release()
	finished.emit({"quality":quality()} if take and complete else {})

func _near(p,radius=45.)->int:
	var winner=-1
	for i in anchors[ordinal]:
		var d=positions[i].distance_to(p)
		if d<=radius:
			winner=i
			radius=d
	return winner

func _press(id,p):
	if pointer!=NONE or key_down:return
	pointer=id
	tip=p
	keyboard=false
	if EXIT.has_point(p) and not complete:
		touching="back"
	elif phase=="done":
		if PICK.has_point(p) or (first and Rect2(342,225,596,256).has_point(p)):touching="ticket"
	elif phase in ["weave","knot"] and BACK.has_point(p):
		touching="undo"
	elif phase=="knot" and TIE.has_point(p):touching="tighten"
	elif phase=="knot" and p.distance_to(positions[thread.back()])<=67.:
		touching="grip"
	elif phase=="weave" and Rect2(126,90,1026,534).has_point(p):
		touching="thread"
		_hover=_near(p)
	else:touching="off"

func _drag(id,p):
	if id!=pointer:return
	tip=p
	if touching=="tighten" and not TIE.grow(33.).has_point(p):
		hold=0.
		_release()
	elif touching=="grip" and tip.distance_to(positions[thread.back()])>95.:
		hold=0.
		_release()
	elif touching=="thread" and phase=="weave":
		var i=_near(p,39.)
		if i>=0 and i!=_hover:
			_drag_hit=i
			_place(i)
		_hover=i

func _up(id,p,cancel):
	if id!=pointer:return
	var mode=touching
	var prior=_drag_hit
	_release()
	if cancel:
		hold=0.
		return
	if mode=="back" and EXIT.has_point(p):_finish(false)
	elif mode=="undo" and BACK.has_point(p):_undo()
	elif mode=="thread" and phase=="weave":
		var target=_near(p)
		if target!=prior:_place(target)
	elif mode=="ticket" and phase=="done" and (PICK.has_point(p) or (first and Rect2(342,225,596,256).has_point(p))):_finish(true)

func _key(event):
	if event.echo:return
	var k=event.keycode
	if k==KEY_ESCAPE and event.pressed:
		_finish(false)
		return
	if pointer!=NONE:return
	if not event.pressed:
		if k==key_down:key_down=0
		return
	keyboard=true
	if k in [KEY_BACKSPACE,KEY_U]:
		_undo()
	elif k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_A,KEY_D,KEY_TAB] and phase=="weave":
		selected=posmod(selected+(-1 if k in [KEY_LEFT,KEY_A,KEY_UP] else 1),_edge_cache.size())
	elif k in [KEY_E,KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
		if phase=="weave":_place(_edge_cache.keys()[selected])
		elif phase=="knot":key_down=k
		elif phase=="done":_finish(true)

func _input(event):
	if _sent or not is_visible_in_tree():return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		_key(event)
		return
	if not (event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag):return
	get_viewport().set_input_as_handled()
	if event.device==InputEvent.DEVICE_ID_EMULATION:return
	if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT:return
	var p=get_global_transform_with_canvas().affine_inverse()*event.position
	var id=-1 if event is InputEventMouse else event.index
	if event is InputEventMouseMotion or event is InputEventScreenDrag:_drag(id,p)
	elif event.pressed and not event.canceled:_press(id,p)
	else:_up(id,p,event.canceled)
