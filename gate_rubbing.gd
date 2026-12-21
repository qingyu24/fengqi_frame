extends Control

signal finished(result:Dictionary)
var game
var review=false
var study=-1
const REMEMBER=["旧沟换新尺那年，赵伯把旧尺钉在了闸板上。","蓝漆下的铜钉，是陆笙父亲替赵伯补的。","第二道划得深。赵伯那时已经握不住笔了。"]

const Art=preload("res://gate_rubbing_art.gd")
const FONT=preload("res://NotoFarm.ttf")
const CREAM=Color("fff1d4")
const GOLD=Color("f5bc65")
const DARK=Color("163c38")
const PAPER=Rect2(154,162,972,436)
const BACK=Rect2(1054,9,211,92)
const TAKE=Rect2(948,669,282,96)
const KEYS=["日期","闸令","印章","铅笔记号"]
const FIELDS=[
	Rect2(287,221,333,62),
	Rect2(286,317,558,125),
	Rect2(897,314,115,146),
	Rect2(524,494,246,66),
]
const LINES=[
	"何满　十八时十六分。那会儿，我送饭的篮子已经空了。",
	"赵伯　「南闸即开」。当时递到我手里的，就这四个字。",
	"何满　吴芹。你看，章的右下角缺了一块。",
	"赵伯　每响一声，我就拿铅笔划一下。"
]
const MOUSE=-1
const NONE=-2
const CENTER=Vector2(128,128)
const RADIUS=22
var _coverage=PackedByteArray()
var _grain=PackedByteArray()
var _map:ImageTexture
var _changed=false
var _found=[]
var _tip=Vector2.ZERO
var _finger=NONE
var _pressed=""
var _stopped=false
var _elapsed=0.
var _redraw_at=0.
var _idle=0.
var _key_target=-1
var _key_t=0.
var _key_held=false
var _sound_delay=0.
var _last_discovery=-1.
var _scratch:AudioStreamPlayer
var _paper:Control
var _ink:Control
var _hud:Control

func _layer(callback:Callable,mat:Material=null) -> Control:
	var part=Control.new()
	part.size=size
	part.mouse_filter=Control.MOUSE_FILTER_IGNORE
	part.material=mat
	add_child(part)
	part.draw.connect(callback.bind(part))
	return part

func _ready():
	size=Vector2(1280,800)
	mouse_filter=Control.MOUSE_FILTER_STOP
	_coverage.resize(256*128)
	for y in range(-RADIUS,RADIUS+1):
		for x in range(-RADIUS,RADIUS+1):
			var d=Vector2(x,y).length()/RADIUS
			_grain.append(int(255.*(1.-smoothstep(.46,1.,d))))
	_map=ImageTexture.create_from_image(_image())
	_paper=_layer(_board,Art.material_for(Art.BOARD,_map))
	_layer(_objects)
	_ink=_layer(_imprint,Art.material_for(Art.INK,_map))
	_hud=_layer(_overlay)
	set_notify_transform(true)
	_align_layer()
	if review:
		for i in FIELDS.size():
			_found.append(i)
			_finish_field(i)
		_upload()

func _image() -> Image:
	return Image.create_from_data(256,128,false,Image.FORMAT_R8,_coverage)

func _upload():
	if _changed:
		_map.update(_image())
		_changed=false

# One texel covers four logical pixels. Deposit pigment along a continuous
# segment even if a mobile device combines several pointer events.
func _dust(p:Vector2):
	var cell=Vector2i((p-CENTER)*.25)
	var left=maxi(-RADIUS,-cell.x)
	var right=mini(RADIUS+1,256-cell.x)
	for y in range(maxi(-RADIUS,-cell.y),mini(RADIUS+1,128-cell.y)):
		var offset=(cell.y+y)*256+cell.x
		var brush=(y+RADIUS)*(2*RADIUS+1)+RADIUS
		for x in range(left,right):
			_coverage[offset+x]=maxi(_coverage[offset+x],_grain[brush+x])
	_changed=true

func _finish_field(i:int):
	var r:Rect2=FIELDS[i]
	for dx in range(0,int(r.size.x)+39,40):
		_dust(Vector2(minf(r.end.x,r.position.x+dx),r.get_center().y-r.size.y*.26))
		_dust(Vector2(minf(r.end.x,r.position.x+dx),r.get_center().y+r.size.y*.26))

func _enough(i:int) -> bool:
	var r:Rect2=FIELDS[i]
	var count=0
	for x in 9:
		for y in 3:
			var p=r.position+r.size*Vector2((x+.5)/9.,(y+.5)/3.)
			var cell=Vector2i((p-CENTER)*.25)
			if _coverage[cell.x+cell.y*256]>118:count+=1
	return count>=19

# A brief, softly filtered scrape under a moving stick. Respect the farm's
# effects toggle without adding this one-off sound to its persistent library.
func _stroke_sound():
	if not game or not "sounds" in game or not game.sounds:return
	if "muted" in game.sounds and game.sounds.muted:return
	if "enabled" in game.sounds and not game.sounds.enabled:return
	if not _scratch:
		var rand=RandomNumberGenerator.new()
		rand.seed=224
		var pcm=PackedByteArray()
		pcm.resize(5600)
		var low=0.
		var high=0.
		for i in 2800:
			var wave=rand.randf_range(-1.,1.)
			low=lerpf(low,wave,.15)
			high=lerpf(high,wave,.73)
			var env=sin(PI*i/2800.)*(.76+.24*sin(float(i)*.018))
			pcm.encode_s16(2*i,int((high-low)*env*18200.))
		var audio=AudioStreamWAV.new()
		audio.format=AudioStreamWAV.FORMAT_16_BITS
		audio.mix_rate=22050
		audio.data=pcm
		_scratch=AudioStreamPlayer.new()
		_scratch.stream=audio
		_scratch.volume_db=-27.
		add_child(_scratch)
	_scratch.pitch_scale=.92+.18*sin(_elapsed*6.)
	_scratch.play()

func _sound(db:float,pitch:float):
	if game and "sounds" in game and game.sounds:
		game.sounds.play("plucked",db,pitch)

func _swipe(p:Vector2):
	if _complete():return
	_idle=0.
	var dest=p.clamp(PAPER.position,PAPER.end)
	var steps=maxi(1,ceili(dest.distance_to(_tip)/27.))
	for t in steps:
		var at=_tip.lerp(dest,(t+1.)/steps)
		_dust(at)
		for i in FIELDS.size():
			if i in _found or not FIELDS[i].grow(85.).has_point(at):continue
			if not _enough(i):continue
			_found.append(i)
			_last_discovery=_elapsed
			_finish_field(i)
			_sound(-14.,[.75,.89,1.,1.33][_found.size()-1])
			if _complete():
				_key_target=-1
				break
	_tip=dest
	if _sound_delay<=0 and not _complete():
		_sound_delay=.11
		_stroke_sound()

func _complete() -> bool:
	return _found.size()==FIELDS.size()

func _next_field() -> int:
	for i in FIELDS.size():
		if i not in _found:return i
	return -1

func _keyboard():
	_key_target=_next_field()
	_key_t=0.
	if _key_target>=0:
		var r:Rect2=FIELDS[_key_target]
		_tip=Vector2(r.position.x,r.get_center().y)
		_swipe(_tip)

func _process(dt):
	if _stopped:return
	_elapsed+=dt
	_idle+=dt
	_sound_delay-=dt
	if _key_target>=0:
		var r:Rect2=FIELDS[_key_target]
		_key_t=clampf(_key_t+dt*460./r.size.x,0.,1.)
		_swipe(Vector2(r.position.x+r.size.x*_key_t,r.get_center().y+sin(_key_t*4.*PI)*14.))
		if _key_target in _found or _key_t>=1.:
			_key_target=-1
			if _key_held and not _complete():_keyboard()
	if _changed or _finger!=NONE or _elapsed>=_redraw_at:
		_upload()
		_hud.queue_redraw()
		_redraw_at=_elapsed+1./30.

func _release_all():
	_finger=NONE
	_pressed=""
	if _scratch:_scratch.stop()
	_key_held=false
	_key_target=-1

func _align_layer():
	var inv=get_global_transform().affine_inverse()
	for layer in [_ink,_paper]:
		layer.material.set_shader_parameter("inverse_x",Vector3(inv.x.x,inv.y.x,inv.origin.x))
		layer.material.set_shader_parameter("inverse_y",Vector3(inv.x.y,inv.y.y,inv.origin.y))

func _notification(what):
	if what==NOTIFICATION_TRANSFORM_CHANGED and is_inside_tree() and _ink:
		_align_layer()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT or what==NOTIFICATION_APPLICATION_PAUSED:
		_release_all()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_visible_in_tree():
		_finish(false)

func _finish(keep:bool):
	if _stopped:return
	_stopped=true
	_release_all()
	var result={}
	if keep and _complete() and not review:
		result.first=KEYS[_found[0]]
		if study in [0,1,2]:result.study=study
	finished.emit(result)

func _pointer(id:int,p:Vector2,pressed:bool):
	if pressed:
		if _finger!=NONE:return
		_release_all()
		_finger=id
		if BACK.has_point(p):_pressed="back"
		elif TAKE.has_point(p) and _complete():_pressed="take"
		elif PAPER.grow(30.).has_point(p) and not _complete():
			_pressed="brush"
			_tip=p.clamp(PAPER.position,PAPER.end)
			_swipe(_tip)
	elif id==_finger:
		var prior=_pressed
		if prior=="brush":_swipe(p)
		_release_all()
		if prior=="back" and BACK.has_point(p):_finish(false)
		elif prior=="take" and TAKE.has_point(p):_finish(true)

func _input(e):
	if _stopped or not is_visible_in_tree():return
	if e is InputEventKey:
		var key=e.keycode if e.keycode!=KEY_NONE else e.physical_keycode
		if key not in [KEY_E,KEY_SPACE,KEY_ENTER,KEY_ESCAPE]:return
		get_viewport().set_input_as_handled()
		if e.echo:return
		if key==KEY_ESCAPE:
			if e.pressed:_finish(false)
		elif not e.pressed:_key_held=false
		elif _complete():_finish(true)
		elif _finger==NONE:
			_key_held=true
			if _key_target<0:_keyboard()
	elif e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouse:
		get_viewport().set_input_as_handled()
		if e.device==InputEvent.DEVICE_ID_EMULATION:return
		var p=get_global_transform_with_canvas().affine_inverse()*e.position
		var id=MOUSE if e is InputEventMouse else e.index
		if e is InputEventScreenTouch and e.canceled:
			if id==_finger:_release_all()
		elif e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT):
			_pointer(id,p,e.pressed)
		elif (e is InputEventScreenDrag or e is InputEventMouseMotion) and id==_finger and _pressed=="brush":
			_swipe(p)

func _board(c):
	c.draw_rect(Rect2(0,0,1280,800),Color.WHITE)

func _label(c,at:Vector2,s:String,px:int,col:Color,heavy=false,center=false):
	var origin=at
	if center:origin.x-=FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
	origin.y+=px*.35
	if heavy:c.draw_string_outline(FONT,origin,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,1,col)
	c.draw_string(FONT,origin,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func _box(c,rect:Rect2,col:Color,bend:int):
	var style=StyleBoxFlat.new()
	style.bg_color=col
	style.set_corner_radius_all(bend)
	c.draw_style_box(style,rect)

func _poly(c,pts,col):
	c.draw_colored_polygon(PackedVector2Array(pts),col)

func _rivet(c,p:Vector2,angle:float):
	c.draw_circle(p+Vector2(2,5),18,Color("0e1816a7"))
	c.draw_circle(p,17,Color("543922"))
	c.draw_circle(p-Vector2(0,2),15,Color("a96b37"))
	c.draw_arc(p-Vector2(0,2),14,3.,5.9,22,Color("fbc673"),2.5,true)
	c.draw_circle(p-Vector2(0,2),11,Color("ca8e4d"))
	var d=Vector2.from_angle(angle)*9.
	c.draw_line(p-d,p+d,Color("f0bd75"),3.,true)
	c.draw_line(p-d-Vector2(0,2),p+d-Vector2(0,2),Color("513a27"),3.,true)

func _waves(c,at:Vector2,col:Color):
	for j in 3:
		var pts=PackedVector2Array()
		for t in 29:
			pts.append(at+Vector2(t-14,(j-1)*7.+sin(t*.25)*2.))
		c.draw_polyline(pts,col,2.5,true)

func _objects(c):
	var rng=RandomNumberGenerator.new()
	rng.seed=4920
	for x in [70,1210]:
		c.draw_set_transform(Vector2(x,137),.016 if x==70 else -.01)
		_box(c,Rect2(-30,3,76,486),Color("190e0a78"),29)
		_box(c,Rect2(-34,0,68,480),Color("3f2f23"),25)
		_box(c,Rect2(-34,-4,68,480),Color("485044"),25)
		_box(c,Rect2(-26,-3,52,476),Color("2f4039"),23)
		c.draw_line(Vector2(-32,23),Vector2(-32,453),Color("ba9463b2"),2.)
		for j in 94:
			c.draw_circle(Vector2(rng.randf_range(-30,30),rng.randf_range(15,461)),rng.randf_range(.8,2.5),Color("b8854a33"))
		for y in [40,237,434]:_rivet(c,Vector2(0,y),rng.randf_range(-1.,2.))
	c.draw_set_transform(Vector2(640,380),-.021)
	# Fine dry creases and old water stains at the edge of the sheet.
	for j in 178:
		var dot=Vector2(rng.randf_range(-463,463),rng.randf_range(169,211)*(-1 if j%2 else 1))
		c.draw_circle(dot,rng.randf_range(.5,2.2),Color("7f46132f"))
	for j in 33:
		var p=Vector2(rng.randf_range(-413,414),rng.randf_range(-204,205))
		c.draw_line(p,p+Vector2(7,3),Color("fff9dc47"),1.,true)
	for j in [0,1]:
		c.draw_rect(Rect2(-450-j*6,-183-j*6,900+j*12,366+j*12),Color("81532849"),false,1.+j)
		c.draw_arc(Vector2(287,-136),47.+j*2.5,-1.1,3.7,55,Color("ab75272e"),1.5,true)
	for x in [-1.,1.]:
		for y in [-1.,1.]:
			var v=Vector2(450*x,183*y)
			c.draw_line(v-Vector2(37*x,0),v-Vector2(0,37*y),Color("81532866"),2.,true)
			c.draw_circle(v-Vector2(10*x,10*y),3.8,Color("81532882"))
	# A corner pressed under the brass jaws of an old paper clip.
	c.draw_set_transform(Vector2(204,171),-.24)
	_box(c,Rect2(-30,-10,71,57),Color("381d1762"),8)
	_box(c,Rect2(-36,-13,72,52),Color("673f22"),8)
	_box(c,Rect2(-36,-16,72,51),Color("c69452"),8)
	_box(c,Rect2(-35,-15,70,9),Color("f2d28b"),5)
	_box(c,Rect2(-33,21,66,10),Color("96612b"),4)
	_box(c,Rect2(-35,25,70,9),Color("e3b668"),3)
	_box(c,Rect2(-20,-34,40,46),Color("92632e"),16)
	_box(c,Rect2(-19,-36,38,46),Color("d5a357"),16)
	c.draw_circle(Vector2(0,-19),9.5,Color("684623"))
	c.draw_circle(Vector2(0,-17),8.,Color("372718"))
	# Wheat at the oven and a stick of charcoal leave a recognisable silhouette.
	for side in [0,1]:
		c.draw_set_transform(Vector2(92+side*19,620),.53+side*.41)
		c.draw_line(Vector2.ZERO,Vector2(0,-188),Color("ac7034"),4.,true)
		c.draw_line(Vector2(-1,0),Vector2(-1,-188),Color("efbc6b"),1.4,true)
		for k in 16:
			var start=Vector2(0,-96-k*5)
			var ext=Vector2((-15 if k%2==0 else 15)*(1.-k*.035),-25.)
			var outline=ext.orthogonal().normalized()*5.
			c.draw_line(start,start+ext*1.62,Color("ffd98c"),1.,true)
			_poly(c,[start,start+ext*.46+outline,start+ext,start+ext*.42-outline],Color("9a612c"))
			_poly(c,[start,start+ext*.46+outline,start+ext],Color("ebad50") if k%2==0 else Color("ffdb8c"))
	c.draw_set_transform(Vector2.ZERO)
	for j in 27:
		c.draw_circle(Vector2(rng.randfn(943,14),rng.randfn(537,8)),rng.randf_range(.4,2.1),Color("24262087"))

func _charcoal(c,p:Vector2,a:float,k:float):
	c.draw_set_transform(p,a,Vector2(k,k))
	_box(c,Rect2(4,0,209,34),Color("371d1866"),13)
	_poly(c,[Vector2(0,-9),Vector2(21,-17),Vector2(199,-17),Vector2(207,-8),Vector2(205,17),Vector2(21,17),Vector2(2,8)],Color("151c1d"))
	_poly(c,[Vector2(0,-9),Vector2(21,-17),Vector2(199,-17),Vector2(193,-6),Vector2(14,-4)],Color("525455"))
	_poly(c,[Vector2(14,-4),Vector2(193,-6),Vector2(195,7),Vector2(12,9)],Color("303536"))
	c.draw_line(Vector2(33,-12),Vector2(128,-14),Color("74706b"),1.5,true)
	_box(c,Rect2(102,-18,78,36),Color("194741"),3)
	c.draw_rect(Rect2(103,-18,76,9),Color("42756c"))
	for x in [107,173]:c.draw_line(Vector2(x,-18),Vector2(x,18),Color("d7aa5b"),2.)
	_waves(c,Vector2(140,0),Color("f7cf83"))
	c.draw_set_transform(Vector2.ZERO)

func _imprint(c):
	var ink=Color("282820")
	c.draw_set_transform(Vector2(640,380),-.021)
	_label(c,Vector2(-345,-126),"汛夜　十八时十六分",35,ink,true)
	c.draw_line(Vector2(-354,-96),Vector2(219,-96),ink,2.,true)
	var words="南闸即开"
	for j in 4:
		var a=Vector2(354+141*j,379+[2.,-1.,3.,-2.][j])
		c.draw_set_transform(a,[-.047,.006,-.016,-.044][j])
		_label(c,Vector2.ZERO,words[j],118,ink,true,true)
		if j==2:
			# The drag of the last stroke survives below the baseline.
			_poly(c,[Vector2(9,41),Vector2(19,42),Vector2(19,56),Vector2(15,62),Vector2(9,85),Vector2(10,59)],ink)
			c.draw_line(Vector2(19,44),Vector2(14,77),Color(ink,.72),1.6,true)
	var red=Color("8e281b")
	c.draw_set_transform(Vector2(953,384),.079)
	# The lower right corner broke off at the lock.
	for edge in 2:
		var x=49.-7.*edge
		var y=71.-7.*edge
		c.draw_polyline(PackedVector2Array([Vector2(x,38.+edge*8.),Vector2(x,-y),Vector2(-x,-y),Vector2(-x,y),Vector2(17.+edge*8.,y)]),red,6. if edge==0 else 2.,true)
	_poly(c,[Vector2(46,37),Vector2(52,37),Vector2(51,45),Vector2(47,43)],red)
	_poly(c,[Vector2(15,68),Vector2(19,67),Vector2(23,69),Vector2(19,74),Vector2(15,74)],red)
	for i in 2:_label(c,Vector2(0,-32+i*61),"吴芹"[i],56,red,true,true)
	c.draw_set_transform(Vector2(529,531),-.071)
	_label(c,Vector2(25,-4),"钟响",32,ink)
	for j in 2:
		var pen=Vector2(135+j*43,20)
		var point=pen+Vector2(20+j*3,-50-j*5)
		var graphite=Color(ink,.71) if j==0 else ink
		c.draw_line(pen,point,graphite,3.2 if j==0 else 6.,true)
		c.draw_line(pen+Vector2(4,3),point,graphite,1.4,true)
		if j==1:
			c.draw_line(pen+Vector2(2,0),point+Vector2(4,-2),Color("f9eed187"),1.2,true)
			_poly(c,[pen+Vector2(-6,8),point,pen+Vector2(2,-9)],Color("161413"))
	c.draw_set_transform(Vector2.ZERO)

func _overlay(c):
	if _complete() or (_pressed!="brush" and _key_target<0):
		_charcoal(c,Vector2(939,535),.36,1.)
	for j in 23:
		var p=Vector2(fmod(j*347.3+12.*sin(j+_elapsed),1280.),629.-fmod(j*183.+_elapsed*(12.+j*.4),540.))
		c.draw_circle(p,1.2+sin(j*5.),Color(GOLD,.14+.12*sin(_elapsed*1.8+j)))
	c.draw_circle(Vector2(76,58),30,Color("27594f"))
	c.draw_arc(Vector2(76,58),29,0,TAU,48,Color("d9b476"),1.7,true)
	_waves(c,Vector2(76,58),GOLD)
	_label(c,Vector2(125,56),"南闸拓片" if review else "长凳背面",34,CREAM,true)
	_label(c,Vector2(292,59),"手账  /  烤炉街" if review else "烤炉街  /  旧闸板",22,Color("e1cb9e"))
	_box(c,Rect2(1075,23,166,64),Color("23534b") if _pressed!="back" else DARK,32)
	_label(c,Vector2(1158,54),"合上" if review else ("放弃拓片" if _complete() else "先放下"),24,CREAM,true,true)
	c.draw_line(Vector2(46,654),Vector2(1231,654),Color("d4b97880"),1.5)
	if _complete():
		_label(c,Vector2(63,692),"赵伯　·　当年的闸工" if not review else "手账　·　南闸旧令",23,GOLD,true)
		var line_done="手令是她写的。那两道铅笔印，是我添的。"
		if review and game!=null and game.get("story") is Dictionary:
			var answers=game.story.get("choices",[])
			if answers.size()>4:
				line_done="赵伯记下了两声。他在堤上一直等到天亮。" if int(answers[4])==0 else "镇公所留着副本。值班簿上第三格是空的。"
			if answers.size()>5:line_done+="下湾没有回话。"
		if study in [0,1,2]:line_done=REMEMBER[study]
		_label(c,Vector2(62,744),line_done,27,CREAM,true)
		_box(c,Rect2(965,681,252,75),Color("ad7243") if _pressed=="take" else GOLD,37)
		_label(c,Vector2(1091,718),"返回手账" if review else "收好拓片",28,DARK,true,true)
		return
	if _pressed=="brush" or _key_target>=0:
		c.draw_arc(_tip,58.,0,TAU,44,Color(CREAM,.55),2.2,true)
		_charcoal(c,_tip,-.71,.55)
	elif _idle>2.4 or _found.is_empty():
		# Rotate the grazing light so the first clue need not be the time.
		var index=int(_elapsed/2.8)%FIELDS.size()
		while index in _found:index=(index+1)%FIELDS.size()
		var field:Rect2=FIELDS[index]
		var t=fmod(_elapsed,2.8)/2.8
		var pos=field.get_center()+Vector2((t-.5)*field.size.x,4.*sin(TAU*t))
		var lit=sin(PI*t)
		c.draw_arc(pos,29.+t*17.,0,TAU,38,Color("815128",lit*.32),5.,true)
		c.draw_arc(pos,29.+t*17.,0,TAU,38,Color("fff9e9",lit*.65),2.6,true)
		c.draw_circle(pos,21.,Color("fff8e6",lit*.37))
		c.draw_circle(pos,6.,Color("fff9dc",lit*.8))
	var line="何满　轻点。板缝里的纸，刚才一碰就散了。"
	if _found:line=LINES[_found.back()]
	var hint="在纸面来回擦出印痕"
	if not DisplayServer.is_touchscreen_available():hint+="　·　按住 E 或空格也能拓印"
	_label(c,Vector2(61,691),hint,23,GOLD,true)
	_label(c,Vector2(60,743),line,28,CREAM,true)
	for i in 4:
		var x=1021+i*50
		var color=GOLD if i<_found.size() else Color("79978b")
		c.draw_arc(Vector2(x,702),14,0,TAU,24,color,2.,true)
		if i<_found.size():
			c.draw_circle(Vector2(x,702),9.,GOLD)
			var age=(_elapsed-_last_discovery)*1.8
			if i==_found.size()-1 and age<1.:
				c.draw_arc(Vector2(x,702),16.+age*12.,0,TAU,36,Color(GOLD,1.-age),2.,true)
	_label(c,Vector2(1096,745),"已拓出  %d / 4  处"%_found.size(),23,CREAM,false,true)
