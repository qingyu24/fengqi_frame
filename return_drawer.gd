extends Control
## A cabinet and its carbon copy. Neither the original receipts nor the
## player's earlier choices are modified while looking back through the book.
signal finished(result:Dictionary)

var game
var amend=false
var review=false
var phase="closed"
var choice=-1
var day=1
var found=[]
var misses=0

const ART=preload("res://return_drawer_art.gd")
const HANDLE=Vector2(400,214)
const PRINT=Vector2(819,693)
const DATE=Vector2(1078,693)
const NEXT=Rect2(931,652,273,83)
const EXIT=Rect2(1065,21,156,63)
const LAMP=Vector2(1065,473)
const MARK=Vector2(183,473)
const STAMP=Vector2(1090,291)
const WAX=Vector2(819,497)
const SLIPS=[Vector2(403,214),Vector2(294,364),Vector2(604,202),Vector2(195,214),Vector2(505,358)]
const POS=[3,0,2,1,4]
const IDLE=-503
const INK=Color("173e38")
const CREAM=Color("ffefce")
const GOLD=Color("ffcf78")
const MINT=Color("b6e3cc")
const TEXT=[
	"青帆号。拇指按了两次，头一回墨太淡。",
	"银鱼号。纸角的短线，跟那把水尺一样。",
	"芦花号。纸缝里还夹着一小片芦叶。",
	"弦月号。船记刻反了，月牙正好朝里。",
	"归雁号。末尾这两点，是笔尖滴下的水。"]
const REG=preload("res://river_registry.gd")
var pending=-1
var detail=-1
var map_name=""
var _art=ART.new()
var _front
var _t=0.
var _age=0.
var _closed=false
var _owner=IDLE
var _hit=""
var _index=-1
var _from=Vector2.ZERO
var _point=Vector2.ZERO
var _distance=0.
var _preview=0.
var _drawer=0.
var _lamp=0.
var _stamp=STAMP
var _fly=[0.,0.,0.,0.,0.]
var _source=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var _last=-1
var _cursor=0
var _keys=false
var _hover=""
var _warning=""
var _warn_time=0.
var _ink=0.
var _kick=0.
var _pass=0
var _entry=STAMP

func slip(i):return SLIPS[i]
func slot(i):return Vector2(1050,216+74*i)

func _ready():
	size=Vector2(1280,800)
	clip_contents=true
	mouse_filter=MOUSE_FILTER_STOP
	if game and game.get("day")!=null:day=int(game.day)
	if game and game.get("story") is Dictionary:map_name=REG.survey(game)
	if amend:phase="lamp"
	if review:
		var r={}
		if game and game.get("story") is Dictionary:
			var data=game.story.get("register",{})
			if data is Dictionary and data.get("correction" if amend else "drawer") is Dictionary:
				r=data["correction" if amend else "drawer"]
		choice=clampi(int(r.get("choice",0)),0,1)
		day=maxi(int(r.get("day",day)),1)
		misses=maxi(int(r.get("misses",0)),0)
		phase="done"
		_drawer=1.
		_lamp=1.
		_ink=1.
		for i in REG.sequence(r,range(5)):
			found.append(i)
			_fly[i]=1.
	_art.setup(self,amend)
	_front=Control.new()
	_front.mouse_filter=MOUSE_FILTER_IGNORE
	_front.size=size
	add_child(_front)
	_front.draw.connect(_paint)
	_art.light(self)

func _sound(label,volume=-16.,pitch=1.):
	if game and game.get("sounds"):game.sounds.play(label,volume,pitch)

func _clear():
	_owner=IDLE
	_hit=""
	_index=-1
	_preview=0.
	_distance=0.
	_hover=""

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_clear()
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():_finish(false)

func _set_phase(name_):
	_clear()
	phase=name_
	_age=0.
	_warning=""
	_warn_time=0.

func _finish(ok):
	if _closed:return
	_closed=true
	_clear()
	set_process(false)
	set_process_input(false)
	var r={}
	if ok and not review and phase=="done":
		r={"choice":choice,"day":day}
		if amend:
			r.checked=true
			r.sealed=true
		else:
			r.homes=5
			r.first=ART.NAMES[found[0]]+"号"
			r.misses=misses
			r.order=found.duplicate()
	finished.emit(r)

func _locate(p):
	if EXIT.has_point(p):return "exit"
	if phase in ["closed","lamp","seal","done"] and NEXT.has_point(p):return "next"
	if not amend and phase in ["find","done"] and p.x>=788 and p.x<=1205:
		for i in 5:
			if absf(p.y-slot(i).y)<36:return "row"+str(i)
	match phase:
		"closed":
			if Rect2(220,150+_drawer*285,360,126).has_point(p):return "handle"
		"find":
			for i in 5:
				if i not in found and Rect2(slip(i)-Vector2(97,68),Vector2(194,136)).has_point(p):return "slip"+str(i)
		"compare":
			if Rect2(691,648,254,93).has_point(p) or Rect2(781,155,424,425).has_point(p):return "print"
			if Rect2(949,648,272,93).has_point(p) or Rect2(131,158,538,259).has_point(p):return "date"
		"lamp":
			if p.distance_to(LAMP.lerp(MARK,_lamp))<93.:return "lamp"
		"seal":
			if p.distance_to(STAMP)<106.:return "stamp"
	return ""

func _move(p):
	_point=p
	var delta=p-_from
	_distance=maxf(_distance,delta.length())
	match _hit:
		"handle":
			_preview=clampf(delta.y/285.,0.,1.)
			_drawer=_preview
		"lamp":
			_preview=clampf(-delta.x/(LAMP.x-MARK.x),0.,1.)
			_lamp=_preview
			_clicks()
		"stamp":_stamp=(STAMP+delta).clamp(Vector2(59,104),Vector2(1221,590))

func _clicks():
	var n=clampi(int((_lamp-.06)*4.8),0,4)
	if n>_pass:
		_pass=n
		_sound("seed",-21.,.82+n*.063)

func _return(i,start):
	if i in found or phase!="find":return
	pending=-1
	_source[i]=start
	found.append(i)
	_last=i
	_warn_time=0.
	_sound("seed",-14.,1.01+found.size()*.08)
	if found.size()==5:_set_phase("filing")
	else:
		for j in 5:
			if POS[j] not in found:
				_cursor=j
				break

func _select(i):
	if i in found:return
	pending=i if pending!=i else -1
	_warn_time=0.
	_sound("seed",-15.,.78)

func _match_row(i):
	if phase=="done" and not amend:
		detail=i if detail!=i else -1
		_sound("seed")
	elif phase=="find":
		if pending<0:
			_warning="先从抽屉里挑一张退单。"
			_warn_time=1.8
		elif pending==i:_return(i,slip(i))
		else:_error("泊位对不上。"+REG.memory(game,pending))

func _error(line):
	misses+=1
	_warn_time=2.45
	_warning=line
	_sound("hoe",-21.,.72)

func _act(label):
	if label=="exit":
		_finish(false)
		return
	if label=="next":
		label={"closed":"handle","lamp":"lamp","seal":"stamp","done":"done"}.get(phase,"")
	match label:
		"handle":
			_set_phase("opening")
			_sound("hoe",-16.,.61)
		"print","date":
			choice=0 if label=="print" else 1
			_set_phase("study")
			_sound("seed",-14.,.81)
		"lamp":
			_set_phase("lighting")
			_sound("coin",-18.,.72)
		"stamp":
			_entry=_stamp
			_set_phase("pressing")
			choice=0
		"done":_finish(true)

func _release(p):
	_move(p)
	var action=_hit
	var id=_index
	var tap=_distance<25.
	var ok=tap and _locate(p)==action
	match action:
		"date":
			var area=Rect2(131,158,538,259)
			if area.has_point(_from) and area.has_point(p) and _distance>=88.:ok=true
		"print":
			var area=Rect2(781,155,424,425)
			if area.has_point(_from) and area.has_point(p) and _distance>=74.:ok=true
		"handle":ok=ok or _preview>=.53
		"lamp":ok=ok or _preview>=.85
		"stamp":
			ok=ok or _stamp.distance_to(WAX)<97.
			if not ok:_error("印面落在红色方框里，纸才盖得匀。")
	if id>=0:
		var on_page=p.x>=775 and p.x<=1226 and absf(p.y-slot(id).y)<=36.
		if on_page:_return(id,p)
		elif ok:_select(id)
		elif p.x>=745:
			pending=id
			_error("再看船记。"+REG.memory(game,id))
		_clear()
		return
	_clear()
	if ok and action.begins_with("row"):_match_row(int(action.right(1)))
	elif ok:_act(action)

func _key(k):
	if k==KEY_ESCAPE:
		if pending>=0:pending=-1;return
		if detail>=0:detail=-1;return
		_finish(false)
		return
	if _owner!=IDLE:return
	_keys=true
	var go=k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_E]
	match phase:
		"closed":
			if go or k in [KEY_DOWN,KEY_S]:_act("handle")
		"find":
			if k>=KEY_1 and k<=KEY_5:
				if pending>=0:_match_row(k-KEY_1)
				else:_select(POS[k-KEY_1])
			elif k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D,KEY_TAB]:
				for j in 5:
					_cursor=posmod(_cursor+(-1 if k in [KEY_LEFT,KEY_A] else 1),5)
					if (_cursor if pending>=0 else POS[_cursor]) not in found:break
			elif go:
				if pending<0:_select(POS[_cursor])
				else:_match_row(_cursor)
		"compare":
			if k in [KEY_LEFT,KEY_A,KEY_1]:_act("print")
			elif k in [KEY_RIGHT,KEY_D,KEY_2]:_act("date")
		"lamp":
			if go or k in [KEY_LEFT,KEY_A]:_act("lamp")
		"seal","done":
			if phase=="done" and not amend and k>=KEY_1 and k<=KEY_5:_match_row(k-KEY_1)
			elif go:_act("next")

func _input(e):
	if _closed or not is_visible_in_tree():return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if e.pressed and not e.echo:_key(e.keycode)
		return
	if not (e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag):return
	get_viewport().set_input_as_handled()
	if e.device==InputEvent.DEVICE_ID_EMULATION:return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
	var id=-1 if e is InputEventMouse else e.index
	if _owner!=IDLE and id!=_owner:return
	var p=get_global_transform_with_canvas().affine_inverse()*e.position
	if e is InputEventMouseMotion or e is InputEventScreenDrag:
		if _owner==id:_move(p)
		elif id==-1:_hover=_locate(p)
	elif e.canceled:
		if id==_owner:_clear()
	elif e.pressed:
		if _owner!=IDLE:return
		_owner=id
		_keys=false
		_hit=_locate(p)
		_origin_for(p)
	elif id==_owner:_release(p)

func _origin_for(p):
	_point=p
	_from=p
	_distance=0.
	if _hit.begins_with("slip"):_index=int(_hit.right(1))
	_hover=""

func _process(dt):
	if _closed or not is_visible_in_tree():return
	dt=minf(dt,.08)
	_t+=dt
	_age+=dt
	_warn_time=maxf(0.,_warn_time-dt)
	_kick=maxf(0.,_kick-dt)
	if _owner==IDLE:_preview=0.
	for i in found:
		_fly[i]=minf(1.,_fly[i]+dt*4.33)
	match phase:
		"closed":
			if _hit!="handle":_drawer=move_toward(_drawer,0.,dt*4.1)
		"opening":
			_drawer=move_toward(_drawer,1.,dt*3.09)
			if _age>=.358:
				_sound("hoe",-17.,.93)
				_kick=.19
				_set_phase("find")
		"filing":
			if _age>=.268:
				_sound("ding",-15.,.88)
				_set_phase("compare")
		"study":
			_ink=smoothstep(.04,.46,_age)
			if _age>=.48:_set_phase("done")
		"lamp":
			if _hit!="lamp":
				_lamp=move_toward(_lamp,0.,dt*3.8)
				if _lamp==0.:_pass=0
		"lighting":
			_lamp=move_toward(_lamp,1.,dt*2.42)
			_clicks()
			if _age>=.47:_set_phase("seal")
		"seal":
			if _hit!="stamp":_stamp=_stamp.lerp(STAMP,minf(1.,dt*18.))
		"pressing":
			if _age<.19:
				_stamp=_entry.lerp(WAX,smoothstep(0.,.19,_age))
			else:
				if _ink==0.:
					_sound("hoe",-10.,.68)
					_kick=.16
				_ink=1.
				_stamp=WAX.lerp(STAMP,smoothstep(.27,.55,_age))
			if _age>=.56:
				_stamp=STAMP
				_sound("ding",-14.,1.07)
				_set_phase("done")
	_front.queue_redraw()

func _paint():
	_art.begin(_front)
	if amend:
		_art.letter(self,_lamp,_stamp,_ink,_kick,_hit=="stamp")
	else:
		_art.drawer(self,_drawer,_kick,_ink)
		for i in found:
			var f=_fly[i]
			if f>=1.:continue
			var p=_source[i].lerp(slot(i),smoothstep(0.,1.,f))
			_art.ticket(i,p+Vector2(0,-sin(PI*f)*51),-.12*(1.-f),1.-.32*f,true)
		if _index>=0:
			var at=slip(_index)+(_point-_from)
			at=at.clamp(Vector2(58,98),Vector2(1222,581))
			_art.ticket(_index,at,-.06,1.05,true)
	if detail>=0:_art.archive(self,detail)
	_art.header(self)
	_art.panel(self)
	_art.end()

