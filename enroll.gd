extends CanvasLayer

## The profile is independent of farm1.json so edits never reset the harvest.
signal entered(profile: Dictionary)
var slot=1
var PROFILE_PATH="user://bay_profile.json"
const SEA := Color("195f54")
const DEEP := Color("143d39")
const GOLD := Color("c4863f")
const INK := Color("514333")
const MUTED := Color("705a44")
const SHELL := Color("fff9e7")
const PAPER := Color("fff4d9")
const RED := Color("b83f26")
const WIDTH := 506.0
const CX := WIDTH / 2.0
const FONT := preload("res://NotoFarm.ttf")
const BAY := preload("res://bay.png")

var account: Dictionary = {}
var draft := {"name":"", "farm":"风栖农场", "gender":""}
var page := "title"
var art: TextureRect
var shade: ColorRect
var mail: Button
var _home := Vector2.ZERO
var _aspect: int
var dusk: TextureRect
var card: Control
var root: Control
var submit_button: Button
var name_edit: LineEdit
var farm_edit: LineEdit
var gender_buttons := {}
var note: Label
var ui_font: Font
var _finished := false
var _keyboard_shift := 0.0
var _enter_anim: Tween
var _progress: Dictionary
var _review_actor
var _letter_time := 0.
var _nick_index := -1
const NICKS := ["青禾","南星","松子","栗栗","小满","白露","橘夏","晚晴","阿柚","团子","小溪","春芽"]

func _ready() -> void:
	layer = 90
	var system := SystemFont.new()
	system.font_names = PackedStringArray(["PingFang SC", "Noto Sans CJK SC", "Microsoft YaHei", "Heiti SC", "WenQuanYi Micro Hei"])
	ui_font = FONT.duplicate()
	ui_font.fallbacks = [system, ThemeDB.fallback_font]
	root = Control.new()
	add_child(root)
	root.size = Vector2(1280, 800)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.gui_input.connect(_blur)
	art = TextureRect.new()
	root.add_child(art)
	art.texture = BAY
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.size = root.size
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A faint warm veil keeps the paper legible without obscuring the illustration.
	shade = ColorRect.new()
	shade.size = root.size
	shade.color = Color("4628050d")
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	# Frame the title without putting a dialog over the painting.
	dusk=TextureRect.new()
	var veil:=GradientTexture2D.new()
	veil.width=1280
	veil.height=1
	veil.fill_from=Vector2(0,0)
	veil.fill_to=Vector2(1,0)
	var stops:=Gradient.new()
	stops.offsets=PackedFloat32Array([0.,.32,.43,.53,.62,.81,1.])
	stops.colors=PackedColorArray([Color("0a2d2c00"), Color("0a2d2c00"), Color("0a2d2c32"), Color("0a2d2c9a"), Color("0a2d2cd5"), Color("0a2d2ce0"), Color("0a2d2cd0")])
	veil.gradient=stops
	dusk.texture=veil
	dusk.mouse_filter=Control.MOUSE_FILTER_IGNORE
	dusk.size=root.size
	root.add_child(dusk)
	if FileAccess.file_exists("user://last_bay.txt"):
		slot=clampi(int(FileAccess.get_file_as_string("user://last_bay.txt")),1,3)
	mail=Button.new()
	mail.name="Mailbox"
	mail.flat=true
	mail.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	mail.tooltip_text="打开信箱"
	for state in ["normal","hover","pressed"]:
		mail.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	mail.draw.connect(_mail_mark)
	mail.pressed.connect(_page.bind("letter"))
	root.add_child(mail)
	_aspect=get_window().content_scale_aspect
	get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	get_viewport().size_changed.connect(_fit)
	_fit()
	_select_account(slot)
	_page("title")

func _fit():
	if _finished:return
	var view:=get_viewport().get_visible_rect().size
	root.size=view
	shade.size=view
	dusk.size=view
	# Preserve the mailbox on the left and the farmer's face on short screens.
	var image:=BAY.get_size()
	art.size=image*maxf(view.x/image.x,view.y/image.y)
	art.position=Vector2((view.x-art.size.x)*.31,(view.y-art.size.y)*.61)
	mail.size=Vector2(228,218)
	mail.position=art.position+art.size*Vector2(.136,.589)-Vector2(114,93)
	mail.position.x=maxf(8.,mail.position.x)
	_home=Vector2(roundf(view.x*.747-CX),roundf((view.y-632.)*.5))
	if is_instance_valid(card):
		if _enter_anim and _enter_anim.is_running():_enter_anim.kill()
		card.modulate.a=1.
		card.position=_home-Vector2(0,_keyboard_shift)

func _mail_mark():
	var p:=Vector2(114,19)
	var ink:=Color("134941")
	mail.draw_style_box(_box(Color("11272566"),24),Rect2(21,0,186,54))
	mail.draw_style_box(_box(SHELL,24,Color("d3aa65"),2),Rect2(21,-4,186,54))
	mail.draw_colored_polygon(PackedVector2Array([p+Vector2(-10,29),p+Vector2(10,29),p+Vector2(0,41)]),SHELL)
	mail.draw_rect(Rect2(42,12,33,22),ink,false,2.)
	mail.draw_polyline(PackedVector2Array([Vector2(43,13),Vector2(58,25),Vector2(74,13)]),ink,2.,true)
	mail.draw_circle(Vector2(74,12),6.,RED)
	mail.draw_string(ui_font,Vector2(88,31),"上回记事" if _progress.has("day") else "渡口来信",HORIZONTAL_ALIGNMENT_LEFT,-1,23,ink)

const MEMORIES := [
	"渡船到岸了。钥匙就在江渡手里，他却先问起院门口的树。",
	"树皮底下还绿着。许婆在门缝里夹了张便条，问的是田里的水。",
	"铜牌又挂回了树上。拓纸背面只抄了两个字，『下湾』。",
	"许婆说七号是棵树，程汐的图上，同一个地方却是一道沟。白鹭会往哪儿走？",
	"白鹭知道旧沟在哪里。可要弄明白水为什么改了道，还得问当年守闸的人。",
	"旧闸板留下了字。那天，镇上的人听见过什么？",
	"钟能传到海湾的另一边。潮水呢？院里的井，喝起来有点咸。",
	"树下摆过三碟水。盐圈能留下水走的路，旧船票能不能留下人走的路？",
	"五个饭团，五个船记。窑里还有一只碎了的盘子，见过那年的水位。",
	"残片上的蓝线接上了。石窟里传来一声叫，隔了一会儿，又是一声。",
	"小鸭从石窟里出来了。水进得去，却退得慢。闸门究竟卡在哪儿？",
	"水槽里的漂木停住了。要问那天住在水上的人，信封上该写哪条街？",
	"五封信找到了去处。那几户人家的位置，地契图上却没标全。",
	"照片上的人有了住址。闸后面，漂木还抵着门。",
	"闸门开了，旧账却缺了一页。或许当年收信的人还留着回执。",
	"五张回执摊在桌上。有人愿意留下名字，也有人只想留个船印。",
	"五只碗排成一行。天气转凉了，七号树还得挨过一个冬天。",
	"接穗缠了两圈布。镇公所的账本上，也有一处旧伤等着补。",
	"更正写完了。钟声传不到的地方，夜里得有盏灯。",
	"山坡和浪口都能看见灯了。接下来，谁来修路，谁来采果？",
	"沙盘上的一天排得满满当当。可天一黑，闸边还得有人值班。",
	"昨夜的灯守住了。天亮以后，长绳那头还要听见五声回答。",
	"五家船上的回音都到了。桌上压着一份草案，还没贴邮票。",
	"第十三封信寄出去了。租期将满，钥匙还在口袋里。"
]

func _recap(m:int)->String:
	var line:String=MEMORIES[m]
	if m==1:
		line=("红绳系在树上。" if _progress.tied else "船票的归期还空着。")+"许婆在门缝里夹了张便条，问的是田里的水。"
	if m==2 and _progress.carrying:
		line="何满把胡萝卜切进面团，烤出了两只面包。另一只还在包里。"
	return line

func _letter():
	var returning:=_progress.has("day")
	var chapter:=clampi(int(_progress.get("chapter",0)),0,24)
	var heading:="给新房客"
	var sub:="下湾旧园   /   许婆"
	var body:="门口那棵橘子树，我没舍得锯。\n\n去年冬天，园里的人来过两回。第二回走的时候，把树上的铜牌摘了。\n\n牌子在我这儿。你到了，先替我看一眼，树皮底下还有没有绿。"
	var foot:="船靠岸后，找江渡拿钥匙。"
	if returning:
		heading="上回记事"
		sub="存档 0%d   /   "%slot+_day(_progress)
		body="旧园的事告一段落。回家看看来信，或去看看街坊们在忙什么。"
		foot="自由耕作"
		if chapter<24:
			var part=preload("res://town.gd").MAIN[chapter]
			foot=part[1]+"   /   "+part[2]
			body=part[6]
			if chapter==1:
				if _progress.wet and _progress.carrot:body="胡萝卜和浇水的事都办好了。再读一次许婆的信，拓下七号枝牌。"
				elif _progress.wet:body="田里浇过水了。收一根胡萝卜，再读许婆的信。"
				elif _progress.carrot:body="胡萝卜已经备好了。给幼苗浇水，再读许婆的信。"
			if chapter==2 and not _progress.carrot:body="先备一根胡萝卜，再过东桥，往烤炉街的红顶面包房去。"
			if chapter==23:body="回农舍卧室，去书桌旁拆信。想想钥匙留给谁。"
			if _progress.waiting:
				body="信还在路上。今天可以先忙田里的事，回家睡一晚，明早再拆信。"
			elif _progress.carrying:
				body="趁热带给%s，到了她身边再开口。"%("许婆" if _progress.recipient==2 else "程汐")
			body=_recap(chapter)+"\n\n"+body
	_label(heading,46,43,338,51,34,DEEP,false,true)
	_label(sub,46,96,332,34,20,MUTED,false)
	var text:=_label(body,49,163,408,302,24,INK,false)
	text.name="LetterBody"
	text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	text.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	_label(foot,47,456,413,54,21,SEA,false,true)
	_button("收起",46,535,128,62,false,_page.bind("title"))
	var resume:=not account.is_empty()
	var caption:="继续生活" if resume else ("补登记" if returning else "开始新生活")
	if resume and _progress.get("backup",false):caption="从备份继续"
	_button(caption,186,535,274,62,true,_continue if resume else _open_form)

func _profile_file(i:int) -> String:
	return "user://bay_profile.json" if i==1 else "user://bay_profile%d.json"%i

func _select_account(i:int) -> void:
	slot=i
	PROFILE_PATH=_profile_file(slot)
	account=_load_account(PROFILE_PATH)
	_progress=_farm_record(slot)

# Keep the same order of preference as farm.restore, including the legacy
# six-element format. An unreadable farm is never presented as an empty slot.
func _farm_record(i:int) -> Dictionary:
	var file:="user://farm%d.json"%i
	var found:=false
	for path in [file,file+".bak"]:
		if not FileAccess.file_exists(path):continue
		found=true
		var data=get_parent().read_farm(path)
		if data.is_empty():continue
		var story=data[6] if data.size()==7 else {}
		var chapter:=int(story.get("m",0))
		var opens=story.get("sleep_until",0)
		var parcel=story.get("delivery")
		# JSON restores numeric IDs as floats. Array.has uses type-sensitive equality.
		var person=parcel.get("person") if parcel is Dictionary else null
		var recipient:=int(person) if typeof(person) in [TYPE_INT,TYPE_FLOAT] and (person==2 or person==11) else -1
		return {
			"day":int(data[0]),"backup":path!=file,"look":story.get("look",{}),
			"tied":chapter>0 and story.choices[0]==1,
			"wet":story.get("wet",false)==true, "carrot":int(data[3])>0,
			"chapter":chapter, "recipient":recipient,
			"waiting":typeof(opens) in [TYPE_INT,TYPE_FLOAT] and int(opens)>int(data[0]),
			"carrying":chapter==2 and parcel is Dictionary and parcel.get("state")=="carrying" and recipient>=0
		}
	return {"broken":true} if found else {}

func _day(info:Dictionary) -> String:
	if not info.has("day"):return ""
	return ("备份 · " if info.backup else "")+"第 %d 天"%info.day

func _load_account(path:String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parser:=JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path))!=OK:return {}
	var data=parser.data
	if not data is Dictionary or not data.get("gender") in ["男","女"]:
		return {}
	for key in ["name","farm"]:
		if not data.get(key) is String or data[key].strip_edges().is_empty():
			return {}
	return {"name":data.name, "farm":data.farm, "gender":data.gender}

func _save_profile() -> bool:
	var temp = PROFILE_PATH + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(draft))
	file.flush()
	var success := file.get_error() == OK
	file.close()
	if not success or JSON.parse_string(FileAccess.get_file_as_string(temp)) != draft:
		return false
	# Keep the old registration when replacing a malformed profile.
	if account.is_empty() and FileAccess.file_exists(PROFILE_PATH) and not FileAccess.file_exists(PROFILE_PATH+".bak"):
		if DirAccess.copy_absolute(PROFILE_PATH,PROFILE_PATH+".bak")!=OK:return false
	return DirAccess.rename_absolute(temp, PROFILE_PATH) == OK

func _box(bg: Color, radius: int, edge: Color = Color.TRANSPARENT, thickness: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.set_corner_radius_all(radius)
	if edge.a > 0.:
		style.set_border_width_all(thickness)
		style.border_color = edge
	return style

func _label(txt: String, x: float, y: float, width: float, height: float, px: int, ink: Color, center := true, bold := false) -> Label:
	var l := Label.new()
	l.text = txt
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", ui_font)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", ink)
	if bold:
		l.add_theme_constant_override("outline_size", 1 if px < 50 else 3)
		l.add_theme_color_override("font_outline_color", ink)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.position = Vector2(x,y)
	l.size = Vector2(width,height)
	card.add_child(l)
	return l

func _button(txt: String, x: float, y: float, w: float, h: float, primary: bool, callback: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.size = Vector2(w,h)
	b.position = Vector2(x,y)
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", ui_font)
	b.add_theme_font_size_override("font_size", 24 if primary else 21)
	var normal := _box(SEA if primary else SHELL, 16, DEEP if primary else Color("d9b77b"), 2)
	normal.shadow_color = Color("773c1f2b")
	normal.shadow_size = 3
	normal.shadow_offset = Vector2(0,3)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("focus", _box(Color.TRANSPARENT,16,Color("edad48"),3))
	b.add_theme_stylebox_override("hover", _box(Color("287b66") if primary else Color("ffebbc"), 16,GOLD,2))
	b.add_theme_stylebox_override("pressed", _box(DEEP,16,SEA,2))
	for state in ["normal","hover","focus","pressed","hover_pressed"]:
		b.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color", SHELL if primary or "pressed" in state else SEA)
	if page=="title":
		b.add_theme_stylebox_override("normal",_box(Color("f4d197") if primary else Color.TRANSPARENT,14))
		b.add_theme_stylebox_override("hover",_box(SHELL if primary else Color("fff9e722"),14))
		b.add_theme_stylebox_override("pressed",_box(Color("e6a864") if primary else Color("fff9e733"),14))
		b.add_theme_stylebox_override("focus",_box(Color.TRANSPARENT,14,Color("fff0cf"),2))
		for state in ["normal","hover","focus","pressed","hover_pressed"]:
			b.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color", DEEP if primary else SHELL)
	b.pressed.connect(callback)
	card.add_child(b)
	return b

func _field(value: String, placeholder: String, y: float) -> LineEdit:
	var field := LineEdit.new()
	field.position = Vector2(46,y)
	field.size = Vector2(414,62)
	field.add_theme_font_override("font",ui_font)
	field.add_theme_font_size_override("font_size",24)
	field.add_theme_color_override("font_color",DEEP)
	field.add_theme_color_override("caret_color",SEA)
	field.add_theme_color_override("font_placeholder_color",MUTED)
	field.add_theme_color_override("clear_button_color",SEA)
	field.add_theme_color_override("clear_button_color_pressed",DEEP)
	field.add_theme_color_override("selection_color",Color("90c3ad"))
	for state in ["normal","focus"]:
		var style := _box(Color("fffcf2"),15,SEA if state=="focus" else Color("dec59c"),2)
		style.content_margin_left=17
		style.content_margin_right=17
		field.add_theme_stylebox_override(state,style)
	field.text=value
	field.placeholder_text=placeholder
	field.clear_button_enabled=true
	field.virtual_keyboard_enabled=true
	field.select_all_on_focus=true
	field.text_submitted.connect(_submitted.bind(field))
	card.add_child(field)
	return field

func _page(id: String) -> void:
	if _finished:
		return
	if is_instance_valid(card):
		card.hide()
		card.queue_free()
	page=id
	dusk.visible=page=="title"
	_review_actor=null
	_letter_time=0.
	gender_buttons.clear()
	card=Control.new()
	root.add_child(card)
	card.position=_home
	mail.visible=page=="title" and not _progress.get("broken",false)
	mail.queue_redraw()
	card.size=Vector2(WIDTH,632)
	card.draw.connect(_draw_paper)
	card.gui_input.connect(_blur)
	_keyboard_shift=0.
	match page:
		"title": _title()
		"form": _form()
		"review": _review()
		"slots": _slots()
		"letter": _letter()
	if _enter_anim and _enter_anim.is_running():
		_enter_anim.kill()
	_enter_anim=create_tween().set_parallel(true)
	_enter_anim.tween_property(card, "position:x",_home.x,.23).from(_home.x+16.).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_enter_anim.tween_property(card,"modulate:a",1.,.2).from(.25)

func _slots():
	_label("选择本机存档",42,39,350,65,34,DEEP,false,true)
	_label("农场各自保存，游戏厅记录共用",46,97,357,40,20,MUTED,false)
	for i in range(1,4):
		var data=_load_account(_profile_file(i))
		var info=_farm_record(i)
		var who="新生活" if data.is_empty() else data.name
		var where="" if data.is_empty() else data.farm
		if info.get("broken",false):
			who="无法读取" if data.is_empty() else who
			where="存档异常，已保留原文件"
		elif info.has("day"):
			if data.is_empty():who="待补登记"
			who+="   ·   "+_day(info)
		elif data.is_empty():where="空位"
		var txt="0%d    %s"%[i,who]
		if not where.is_empty():txt+="\n"+where
		var b:=_button(txt,43,164+113*(i-1),419,92,i==slot,_slot.bind(i))
		b.add_theme_font_size_override("font_size",21 if txt.length()<31 else 19)
		b.clip_text=true
	_button("返回",143,526,220,62,false,_page.bind("title"))

func _slot(i):
	_select_account(i)
	_page("title")

func _title() -> void:
	const HONEY:=Color("f9d69c")
	_label("风 栖 农 场",0,127,WIDTH,120,78,SHELL,true,true)
	_label("第 十 三 封 回 信",10,246,486,45,24,HONEY)
	if _progress.get("broken",false):
		_label("存档 0%d 暂时无法读取"%slot,34,338,438,44,25,HONEY)
		_label("已保留原文件，请选择其他存档",32,383,442,49,21,SHELL)
		submit_button=_button("选择其他存档",51,465,404,72,true,_page.bind("slots"))
		return
	if account.is_empty():
		var resume:=_progress.has("day")
		_label(_day(_progress)+"，补登记后接着玩" if resume else "致明年还在这里种地的人",10,345,486,48,24,SHELL)
		submit_button=_button("补登记，继续生活" if resume else "开始新生活",56,417,394,70,true,_open_form)
	else:
		_label(account.name+"   ·   "+account.farm,5,324,496,41,22,SHELL)
		var m:=int(_progress.get("chapter",0))
		var title:String=preload("res://town.gd").MAIN[mini(m,23)][2] if m<24 else "自由耕作"
		if _progress.get("waiting",false):title="明早再拆信"
		elif _progress.get("carrying",false):title="还没送出的面包"
		_label((_day(_progress)+"    /    " if _progress.has("day") else "")+title,10,367,486,34,20,HONEY)
		if _progress.get("backup",false):
			_label("主存档不可用，将从备份继续。",23,578,460,41,20,HONEY)
		submit_button=_button("从备份继续" if _progress.get("backup",false) else "继续生活",56,417,265,70,true,_continue)
		_button("改登记",327,417,123,70,false,_open_form)
	_button("切换存档   ·   0%d"%slot,115,504,276,64,false,_page.bind("slots"))

func _open_form() -> void:
	draft=account.duplicate() if not account.is_empty() else {"name":"","farm":"风栖农场","gender":""}
	_page("form")

func _form() -> void:
	_label("风栖湾居民登记",45,43,351,53,35,DEEP,false,true)
	var stay:=_progress.has("day") or not account.is_empty()
	_label("存档 0%d   ·   "%slot+("原有进度会保留" if stay else "只保存在本机"),46,96,333,34,20,MUTED,false)
	_label("名字",46,151,80,39,22,INK,false,true)
	_button("帮我取名",312,147,148,44,false,_nickname)
	name_edit=_field(draft.name,"输入昵称，最多 8 个字",197)
	_counter(name_edit,8,123,152)
	_label("性别",46,262,90,38,22,INK,false,true)
	var saved:=_saved_look()
	_label("保留已保存的造型" if saved else "试衣镜里还能换装",143,262,317,38,19,MUTED,false)
	for i in 2:
		var g: String = ["男","女"][i]
		var b := _button(g,46+215*i,303,199,78,false,_choose.bind(g))
		b.toggle_mode=true
		b.add_theme_font_size_override("font_size",25)
		b.add_theme_stylebox_override("pressed",_box(SEA,39,DEEP,2))
		b.add_theme_stylebox_override("hover_pressed",_box(SEA,39,DEEP,2))
		if not saved:
			b.alignment=HORIZONTAL_ALIGNMENT_RIGHT
			for state in ["normal","hover","hover_pressed","pressed","focus"]:
				b.get_theme_stylebox(state).content_margin_right=45
			_portrait(g,Vector2(b.position.x+14,303),Vector2(94,78),false)
		gender_buttons[g]=b
	_label("农场名称",46,384,158,37,22,INK,false,true)
	farm_edit=_field(draft.farm,"农场名称，最多 12 个字",425)
	_counter(farm_edit,12,175,384)
	note=_label("",20,490,466,40,20,RED)
	_button("返回",46,535,128,62,false,_page.bind("title"))
	submit_button=_button("核对登记",186,535,274,62,true,_check)
	_choose(draft.gender)

func _saved_look() -> bool:
	var look=_progress.get("look",{})
	return look is Dictionary and not look.is_empty()

func _counter(field:LineEdit,limit:int,x:int,y:int):
	var tag:=_label("",x,y,114,38,19,MUTED,false)
	var update:=func(value:String):
		var n:=_normalize(value).length()
		tag.text="%d / %d"%[n,limit]
		tag.add_theme_color_override("font_color",RED if n>limit else MUTED)
		if is_instance_valid(note):note.text=""
	update.call(field.text)
	field.text_changed.connect(update)
	# Some IMEs commit at focus loss without a separate key event.
	field.focus_exited.connect(func():update.call(field.text))

func _nickname():
	if _nick_index<0:_nick_index=RandomNumberGenerator.new().randi_range(0,NICKS.size()-1)
	_nick_index=(_nick_index+1)%NICKS.size()
	if NICKS[_nick_index]==name_edit.text:_nick_index=(_nick_index+1)%NICKS.size()
	name_edit.text=NICKS[_nick_index]
	name_edit.text_changed.emit(name_edit.text)

func _blur(event:InputEvent):
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed and page=="form":
		var focus:=get_viewport().gui_get_focus_owner()
		if focus is LineEdit:focus.release_focus()

func _submitted(_value:String,field:LineEdit):
	if field==name_edit:
		name_edit.release_focus()
		if draft.gender.is_empty():note.text="请选择性别"
		else:farm_edit.grab_focus()
	else:
		farm_edit.release_focus()
		_check.call_deferred()

func _choose(g: String) -> void:
	draft.gender=g
	for key in gender_buttons:
		gender_buttons[key].set_pressed_no_signal(key==g)
	note.text=""

func _normalize(s: String) -> String:
	var words:=PackedStringArray()
	var visible_word:=""
	for ch in s:
		var n:=ch.unicode_at(0)
		if n<32 or (n>=127 and n<=159) or n in [0x200b,0x200c,0x200d,0x2028,0x2029,0xfeff] or (n>=0x202a and n<=0x202e) or (n>=0x2066 and n<=0x2069):
			return ""
		if n==32 or n==0x3000 or n==0xa0 or (n>=0x2000 and n<=0x200a):
			if not visible_word.is_empty():
				words.append(visible_word)
				visible_word=""
		else:
			visible_word+=ch
	if not visible_word.is_empty():
		words.append(visible_word)
	return " ".join(words)

func _check() -> void:
	if page!="form" or _finished:return
	draft.name=_normalize(name_edit.text)
	draft.farm=_normalize(farm_edit.text)
	if draft.name.is_empty() or draft.name.length()>8:
		note.text="请填写 1 至 8 个字的名字"
		return
	if draft.gender.is_empty():
		note.text="请选择性别"
		return
	if draft.farm.is_empty() or draft.farm.length()>12:
		note.text="请填写 1 至 12 个字的农场名称"
		return
	_page("review")

func _review() -> void:
	var fresh:=_progress.is_empty() and account.is_empty()
	_label("农舍租约" if fresh else "居民登记副本",45,43,355,53,35,DEEP,false,true)
	_label("风栖湾试种田　·　租期一年" if fresh else "请核对你的居民证",46,96,346,34,20,MUTED,false)
	_portrait(draft.gender,Vector2(289,152),Vector2(157,184),true)
	for i in 3:
		_label(["承租人" if fresh else "居民姓名","性别","农场名称"][i],50,161+97*i,400,35,18,MUTED,false)
		_label([draft.name,draft.gender,draft.farm][i],50,196+97*i,406,45,28,DEEP,false,true)
	var old:=_day(_progress)
	var status:="存档 0%d   ·   "%slot+("确认后保存在本机" if old.is_empty() else "保留进度   ·   "+old)
	note=_label("附记　清走院里的枯树。" if fresh else status,47,467,410,49,21,INK,not fresh)
	_button("修改",46,535,128,62,false,_page.bind("form"))
	submit_button=_button("确认入镇",186,535,274,62,true,_accept)

func _accept() -> void:
	if _finished:
		return
	if not _save_profile():
		note.text="保存失败，请检查本机存储空间"
		note.add_theme_color_override("font_color", RED)
		return
	account=draft.duplicate()
	_continue()

func _continue() -> void:
	if _finished or account.is_empty() or _progress.get("broken",false):
		return
	_finished=true
	var f=FileAccess.open("user://last_bay.txt",FileAccess.WRITE)
	if f:
		f.store_string(str(slot))
		f.close()
	var result=account.duplicate()
	result.slot=slot
	get_window().content_scale_aspect=_aspect
	entered.emit(result)

func _process(dt: float) -> void:
	_letter_time+=dt
	if is_instance_valid(_review_actor):
		var actor=_review_actor
		actor.motion(dt,_letter_time,false)
		actor._pose(actor.arms[0][0],-.29,0.,-2.16-.223*sin(_letter_time*8.5))
		actor._pose(actor.arms[0][1],-.48)
	if page!="form" or not is_instance_valid(card) or not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):return
	var shift:=0.
	var focus:=get_viewport().gui_get_focus_owner()
	if focus==farm_edit or focus==name_edit:
		var height:=DisplayServer.virtual_keyboard_get_height()
		if height>0:
			var available:=root.size.y-float(height)*root.size.y/maxf(1.,DisplayServer.window_get_size().y)
			shift=_lift(focus,available)
	_keyboard_shift=lerpf(_keyboard_shift,shift,minf(1.,dt*17.))
	card.position.y=_home.y-_keyboard_shift

func _lift(field:Control,available:float)->float:
	var bottom:=_home.y+field.position.y+field.size.y+18.
	return clampf(bottom-available,0.,_home.y+field.position.y-6.)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():return
	if event.is_action_pressed("ui_cancel") and page!="title":
		get_viewport().set_input_as_handled()
		_page("form" if page=="review" else "title")
	elif event.is_action_pressed("ui_accept") and page=="title":
		get_viewport().set_input_as_handled()
		submit_button.pressed.emit()

func _portrait(g:String,at:Vector2,extent:Vector2,live:bool):
	var view:=SubViewport.new()
	view.msaa_3d=Viewport.MSAA_2X
	view.size=Vector2i(extent*2.)
	view.transparent_bg=true
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS if live else SubViewport.UPDATE_ONCE
	card.add_child(view)
	var lens:=Camera3D.new()
	view.add_child(lens)
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	lens.size=2.49 if live else 1.605
	var h:=1.045 if live else 1.493
	lens.position=Vector3(0,h+1.17,4.14)
	lens.look_at(Vector3(0,h,0))
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color.TRANSPARENT
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fff0db")
	env.ambient_light_energy=.66
	lens.environment=env
	for side in [-1.,1.]:
		var light:=DirectionalLight3D.new()
		view.add_child(light)
		light.position=Vector3(3.*side,5.,4. if side<0. else -2.)
		light.look_at(Vector3.UP)
		light.light_energy=1.07
		light.light_color=Color("fff5dd")
	var farmer=preload("res://player.gd").new()
	farmer.avatar_gender=g
	farmer.outfit=_progress.get("look",{}) if live and _saved_look() else {}
	view.add_child(farmer)
	farmer.farmer()
	farmer.hero.position=Vector3.ZERO
	farmer.body.rotation.y=-.245 if live else .183
	if live:_review_actor=farmer
	var art:=TextureRect.new()
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.position=at
	art.size=extent
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	card.add_child(art)
	# A new viewport has no image until its first draw. In particular
	# this can happen on the frame the mobile keyboard submits a field.
	await RenderingServer.frame_post_draw
	if is_instance_valid(art):art.texture=view.get_texture()

# Linework, seals and branches are vector details drawn in viewport coordinates.
func _draw_paper() -> void:
	if page=="title":
		var gold:=Color("ffdfab")
		# The ferryman's postmark and the two tide lines frame the chapter title.
		_seal(Vector2(CX,64),.79)
		for side in [-1.,1.]:
			_line(CX+side*122,269,CX+side*193,269,1.5,gold)
			_star(Vector2(CX+side*122,269),5.,gold)
		return
	var paper:=_box(PAPER,23,Color("fff8e4"),6)
	paper.shadow_size=20
	paper.shadow_offset=Vector2(1,11)
	paper.shadow_color=Color("2e241954")
	card.draw_style_box(paper,Rect2(0,0,WIDTH,632))
	card.draw_style_box(_box(Color.TRANSPARENT,15,Color("d8b980"),2),Rect2(13,13,WIDTH-26,606))
	card.draw_style_box(_box(Color.TRANSPARENT,12,Color("e3c996")),Rect2(18,18,WIDTH-36,596))
	_seal(Vector2(419,85),.58)
	card.draw_dashed_line(Vector2(46,144),Vector2(WIDTH-46,144),Color("ba996f"),1.5,7.)
	if page=="review":
		card.draw_set_transform(Vector2(367,329),0.,Vector2(1.,.21))
		card.draw_circle(Vector2.ZERO,44.,Color("af7b3e48"),true,-1,true)
		card.draw_set_transform(Vector2.ZERO)
		for i in 3:
			_line(49,248+i*97,273 if i==0 else 455,248+i*97,1.,Color("dac29c"))
		if _progress.is_empty() and account.is_empty():
			# The ink mark belongs to the contract. The same clause returns in M24.
			card.draw_polyline(PackedVector2Array([Vector2(110,510),Vector2(139,508),Vector2(217,506),Vector2(267,507)]), Color("b65534d3"),2.,true)

func _line(x,y,u,v,w,color):
	card.draw_line(Vector2(x,y),Vector2(u,v),color,w,true)

func _star(p: Vector2,r: float,c: Color) -> void:
	var pts:=PackedVector2Array()
	for i in 8:
		pts.append(p+Vector2.UP.rotated(i*PI/4.)*r*(1. if i%2==0 else .32))
	card.draw_colored_polygon(pts,c)

func _seal(p:Vector2,k:float)->void:
	card.draw_set_transform(p,-.12,Vector2.ONE*k)
	card.draw_circle(Vector2.ZERO,59.,GOLD,true,-1,true)
	card.draw_circle(Vector2.ZERO,56.,SHELL,true,-1,true)
	card.draw_circle(Vector2.ZERO,51.,SEA,true,-1,true)
	card.draw_circle(Vector2(16,-18),10.,Color("ffd368"),true,-1,true)
	card.draw_colored_polygon(PackedVector2Array([Vector2(-6,-32),Vector2(-29,4),Vector2(-6,4)]),SHELL)
	card.draw_colored_polygon(PackedVector2Array([Vector2(-2,-20),Vector2(18,4),Vector2(-2,4)]),Color("ffd98f"))
	card.draw_colored_polygon(PackedVector2Array([Vector2(-34,9),Vector2(34,9),Vector2(22,18),Vector2(-23,18)]),SHELL)
	for i in 2:
		var pts:=PackedVector2Array()
		for n in 47-i*11:
			var x:=n-23.+i*5.5
			pts.append(Vector2(x,25.+i*6.+sin(x*.29)*1.66))
		card.draw_polyline(pts,Color("bbdebb"),2.2,true)
	card.draw_set_transform(Vector2.ZERO)
