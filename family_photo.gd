extends Control
## A framed 3:2 print. Custom photographs stay beside their character's save.
signal closed()
var game
var surface:MeshInstance3D
const FONT=preload("res://NotoFarm.ttf")
# The bundled image is the landscape Rain's End. Never use a picked file
# as the fallback, or share it with another player slot.
const DEFAULT="res://family.png"
const PRINT_SIZE=Vector2i(1080,720)
const WINDOW=Rect2(132,145,720,480)
var sheet:ImageTexture
var pan=Vector2.ZERO
var limit=Vector2.ZERO
var drag_at=Vector2.ZERO
var pan_start=Vector2.ZERO
const CREAM=Color("fff5d9")
const INK=Color("25433d")
const TEAL=Color("16635a")
const COPPER=Color("ac512b")
const LIMIT=20*1024*1024
const REQUEST="user://windfarm_pick.request"
const EGRET=preload("res://heron_album.gd")
var prints=[]
var page=-1
var mounted:Texture2D
var preview:Texture2D
var custom=false
var original:Image
var path:String
var controls={}
var pressed=""
var portrait_pointer=-3
var hint=""
var dialog:FileDialog
var pending=""
var timer=0.
var tick=0.
var confirm_reset=false
var cover=false
var web_callback

func _ready():
	hide()
	set_process(false)
	size=Vector2(1280,800)
	if (OS.has_feature("macos") or OS.has_feature("linux") or OS.has_feature("windows")):get_window().files_dropped.connect(_dropped)
	path=game.save_path.get_basename()+"_family.jpg"
	var pic=Image.new()
	if FileAccess.file_exists(path) and pic.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path))==OK:
		_mount(ImageTexture.create_from_image(pic),true)
	else:_mount(load(DEFAULT),false)
	_pin_prints()

# Small, separate mementos. None of these use the portrait import path.
func _pin_prints():
	var diary=EGRET.book(game)
	for i in 3:
		var data=diary.get(str(i))
		var texture=EGRET.image_of(data)
		if not texture:continue
		prints.append({"image":texture,"title":EGRET.NAMES[i],"day":int(data.day),"place":data.place,"from":EGRET.SIGN[i],"note":EGRET.WORDS[i]})
		var pin=Node3D.new()
		surface.add_child(pin)
		pin.position=Vector3((i-1)*.98,-1.509,.025)
		pin.rotation.z=[-.074,.056,-.043][i]
		for j in 3:
			var panel=MeshInstance3D.new()
			panel.mesh=QuadMesh.new()
			panel.mesh.size=[Vector2(.751,.555),Vector2(.657,.438),Vector2(.102,.065)][j]
			panel.position=Vector3(0,[0.,.016,.253][j],.006*j)
			var mat=StandardMaterial3D.new()
			mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color=[CREAM,Color.WHITE,COPPER][j]
			if j==1:mat.albedo_texture=texture
			panel.material_override=mat
			panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pin.add_child(panel)

func _mount(t,local):
	mounted=t
	custom=local
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture=mounted
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	surface.material_override=mat

func show_panel():
	_clear_edit()
	show()
	queue_redraw()

func _clear_edit():
	portrait_pointer=-3
	page=-1
	pressed=""
	confirm_reset=false
	preview=null
	sheet=null
	pan=Vector2.ZERO
	original=null
	hint=""
	cover=false
	queue_redraw()

func _close():
	if page>=0:
		_clear_edit()
		return
	if pending!="":
		if FileAccess.file_exists(REQUEST) and FileAccess.get_file_as_string(REQUEST)==pending:
			DirAccess.remove_absolute(REQUEST)
		_done()
		return
	if preview or confirm_reset:
		_clear_edit()
		return
	hide()
	closed.emit()

func _error(s):
	hint=s
	queue_redraw()

func _choose():
	if not pending.is_empty():return
	_clear_edit()
	if OS.has_feature("web"):
		_web_choose()
	elif OS.has_feature("ios"):
		pending=str(int(Time.get_unix_time_from_system()*1000))
		var tmp=FileAccess.open(REQUEST+".tmp",FileAccess.WRITE)
		if tmp:
			tmp.store_string(pending)
			tmp.close()
			if DirAccess.rename_absolute(REQUEST+".tmp",REQUEST)==OK:
				timer=0.
				tick=0.
				set_process(true)
				_error("请在相册中选一张照片")
				return
		pending=""
		_error("暂时无法打开相册")
	else:
		if not dialog:
			dialog=FileDialog.new()
			dialog.title="选择要挂在客厅的照片"
			dialog.access=FileDialog.ACCESS_FILESYSTEM
			dialog.file_mode=FileDialog.FILE_MODE_OPEN_FILE
			dialog.use_native_dialog=true
			dialog.filters=PackedStringArray(["*.jpg,*.jpeg,*.png,*.webp ; 照片 ; image/jpeg,image/png,image/webp"])
			if OS.has_feature("macos"):dialog.add_filter("*.heic,*.heif","HEIC 照片")
			add_child(dialog)
			dialog.file_selected.connect(_file)
		dialog.popup_centered_ratio(.8)

func _process(dt):
	if pending=="":return
	timer+=dt
	tick+=dt
	if tick<.2:return
	tick=0.
	var base="user://windfarm_pick."+pending
	if FileAccess.file_exists(base+".jpg"):
		var raw=FileAccess.get_file_as_bytes(base+".jpg")
		DirAccess.remove_absolute(base+".jpg")
		_done()
		if not raw.is_empty():_decode(raw)
	elif FileAccess.file_exists(base+".cancel"):
		DirAccess.remove_absolute(base+".cancel")
		_done()
	elif timer>600. and FileAccess.file_exists(REQUEST):
		DirAccess.remove_absolute(REQUEST)
		_done()
		_error("暂时无法连接相册，请重试")
	elif timer>600.:_done()

func _done():
	set_process(false)
	pending=""
	_error("")

func _web_choose():
	web_callback=JavaScriptBridge.create_callback(_web_result)
	JavaScriptBridge.eval("""window.chooseWindFarmPhoto=function(callback) {
		const picker=document.createElement('input');
		picker.type='file';picker.accept='image/jpeg,image/png,image/webp';
		picker.onchange=async function() {
			const file=picker.files[0]; if (!file) return;
			try {
				if(file.size>20971520) throw Error();
				const bitmap=await createImageBitmap(file);
				const c=document.createElement('canvas');
				const factor=Math.min(1,1600/Math.max(bitmap.width,bitmap.height));
				c.width=Math.max(1,Math.round(bitmap.width*factor));
				c.height=Math.max(1,Math.round(bitmap.height*factor));
				const ctx=c.getContext('2d');
				ctx.fillStyle='#fff5d9';ctx.fillRect(0,0,c.width,c.height);
				ctx.drawImage(bitmap,0,0,c.width,c.height);bitmap.close();
				callback(c.toDataURL('image/jpeg',.93).split(',')[1]);
			} catch { callback(''); }
		};
		picker.click();
	}""",true)
	var browser=JavaScriptBridge.get_interface("window")
	if browser:browser.chooseWindFarmPhoto(web_callback)
	else:_error("请使用系统浏览器打开游戏")

func _web_result(args):
	if visible and args.size()>0:_decode(Marshalls.base64_to_raw(args[0]))

func _dropped(files):
	if not is_visible_in_tree() or not pending.is_empty() or page>=0 or confirm_reset:return
	if files.size()!=1:
		_error("一次只能选一张照片")
		return
	_file(files[0])

func _file(file):
	if not is_visible_in_tree():return
	var f=FileAccess.open(file,FileAccess.READ)
	if not f:
		_error("无法读取，请重新选择")
		return
	if f.get_length()>LIMIT:
		_error("请选择 20 MB 以内的图片")
		return
	if OS.has_feature("macos") and file.get_extension().to_lower() in ["heic","heif"]:
		# Use macOS's local HEIF decoder. Never edit the source, and discard
		# the transient conversion before showing the preview.
		f.close()
		var tmp=FileAccess.create_temp(FileAccess.READ_WRITE,"frame","jpg",true)
		if not tmp:
			_error("暂时无法转换这张照片")
			return
		var dest=tmp.get_path_absolute()
		tmp.close()
		var status=OS.execute("/usr/bin/sips",["-s","format","jpeg","-Z","1600",file,"--out",dest],[])
		var raw=FileAccess.get_file_as_bytes(dest) if status==0 else PackedByteArray()
		if FileAccess.file_exists(dest):DirAccess.remove_absolute(dest)
		if raw.is_empty():
			_error("请试试 JPG 或 PNG 照片")
			return
		_decode(raw)
		return
	_decode(f.get_buffer(f.get_length()))

# Check dimensions before allocating a full phone image. All integers in
# JPEG segments and PNG IHDR are big-endian.
func _bounds(raw):
	var h=StreamPeerBuffer.new()
	h.big_endian=true
	h.data_array=raw
	if raw.size()<32:return Vector2i.ZERO
	match h.get_u16():
		0x8950:
			h.seek(16)
			return Vector2i(h.get_u32(),h.get_u32())
		0xffd8:
			while h.get_available_bytes()>10:
				if h.get_u8()!=255:break
				var kind=h.get_u8()
				while kind==255 and h.get_available_bytes()>0:kind=h.get_u8()
				if h.get_available_bytes()<8:break
				var length=h.get_u16()
				if length<2 or length-2>h.get_available_bytes():break
				if kind in [192,193,194]:
					h.get_u8()
					var height=h.get_u16()
					return Vector2i(h.get_u16(),height)
				h.seek(h.get_position()+length-2)
		0x5249:
			h.big_endian=false
			h.seek(12)
			var tag=h.get_data(4)[1].get_string_from_ascii()
			if tag=="VP8 ":
				h.seek(26)
				return Vector2i(h.get_u16()&16383,h.get_u16()&16383)
			if tag=="VP8L":
				h.seek(21)
				var bits=h.get_u32()
				return Vector2i((bits&16383)+1,((bits>>14)&16383)+1)
			if tag=="VP8X":
				return Vector2i((raw.decode_u32(24)&0xffffff)+1,(raw.decode_u32(27)&0xffffff)+1)
	return Vector2i.ZERO

func _decode(raw):
	var extent=_bounds(raw)
	if extent.x<=0 or extent.y<=0:
		_error("请使用 JPG、PNG 或 WebP")
		return
	if extent.x>10000 or extent.y>10000 or extent.x*extent.y>21000000:
		_error("请选较小的照片，或先截屏")
		return
	var pic=Image.new()
	var status=ERR_INVALID_DATA
	match raw[0]:
		255:status=pic.load_jpg_from_buffer(raw)
		137:status=pic.load_png_from_buffer(raw)
		82:status=pic.load_webp_from_buffer(raw)
	if status!=OK:
		_error("图片没有读完整，请重新选择")
		return
	var scale_down=minf(1.,1600./maxi(pic.get_width(),pic.get_height()))
	if scale_down<1.:pic.resize(maxi(1,roundi(pic.get_width()*scale_down)),maxi(1,roundi(pic.get_height()*scale_down)),Image.INTERPOLATE_BILINEAR)
	original=pic
	cover=false
	hint=""
	_compose()

func _compose():
	sheet=null
	pan=Vector2.ZERO
	var img=original.duplicate()
	var zoom=Vector2(1080.,720.)/Vector2(img.get_size())
	var factor=maxf(zoom.x,zoom.y) if cover else minf(zoom.x,zoom.y)
	var dims=Vector2i((Vector2(img.get_size())*factor).round()).maxi(1)
	if dims.x>4096 or dims.y>4096:
		cover=false
		_compose()
		_error("这张照片适合完整显示")
		return
	img.resize(dims.x,dims.y,Image.INTERPOLATE_BILINEAR)
	img.convert(Image.FORMAT_RGBA8)
	if cover and dims!=PRINT_SIZE:
		limit=Vector2(dims-PRINT_SIZE)
		pan=(limit*.5).round()
		sheet=ImageTexture.create_from_image(img)
	var paper=Image.create(PRINT_SIZE.x,PRINT_SIZE.y,false,Image.FORMAT_RGBA8)
	paper.fill(Color("fff2d4"))
	paper.blend_rect(img,Rect2i(Vector2i.ZERO,dims),(PRINT_SIZE-dims)/2)
	paper.convert(Image.FORMAT_RGB8)
	preview=ImageTexture.create_from_image(paper)
	queue_redraw()

func _apply():
	if not preview or pressed=="pan":return
	var img=preview.get_image()
	if sheet:
		var src=sheet.get_image()
		var cut=Image.create(PRINT_SIZE.x,PRINT_SIZE.y,false,Image.FORMAT_RGBA8)
		cut.fill(Color("fff2d4"))
		cut.blend_rect(src,Rect2i(Vector2i(pan),PRINT_SIZE),Vector2i.ZERO)
		cut.convert(Image.FORMAT_RGB8)
		img=cut
	var bytes=img.save_jpg_to_buffer(.94)
	var tmp=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if tmp:
		tmp.store_buffer(bytes)
		tmp.close()
		if bytes.size()>0 and FileAccess.get_file_as_bytes(path+".tmp")==bytes and DirAccess.rename_absolute(path+".tmp",path)==OK:
			_mount(ImageTexture.create_from_image(img),true)
			_clear_edit()
			_error("新照片已挂好")
			return
	if FileAccess.file_exists(path+".tmp"):DirAccess.remove_absolute(path+".tmp")
	_error("未能保存，原画面已保留")

func _reset():
	if FileAccess.file_exists(path) and DirAccess.remove_absolute(path)!=OK:
		_error("无法取下，请重试")
		return
	_mount(load(DEFAULT),false)
	_clear_edit()
	_error("已挂回《雨后归家》")

func _box(r,c,radius=16):
	var b=StyleBoxFlat.new()
	b.bg_color=c
	b.set_corner_radius_all(radius)
	draw_style_box(b,r)

func _text(x,y,w,s,px,c):
	draw_string(FONT,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER,w,px,c)

func _button(k,x,y,w,s,c):
	var r=Rect2(x,y,w,65)
	controls[k]=r
	_box(r,c.lightened(.14) if pressed==k else c,18)
	_text(x,y+41,w,s,22,CREAM)

func _draw():
	controls.clear()
	draw_rect(Rect2(0,0,1280,800),Color("091e20c9"))
	_box(Rect2(59,69,1162,669),Color("28180987"),39)
	_box(Rect2(59,56,1162,669),CREAM,39)
	_box(Rect2(82,81,819,619),Color("d8bb89"),26)
	_box(Rect2(87,85,809,607),Color("885137"),24)
	_box(Rect2(101,99,781,579),Color("c88145"),15)
	_box(Rect2(109,107,765,563),Color("583325"),10)
	_box(Rect2(117,115,749,547),Color("fff6e1"),6)
	if page>=0:
		var card=prints[page]
		draw_texture_rect(card.image,Rect2(132,145,720,480),false)
		_text(132,653,720,"第 %d 天   ·   %s    /    %d 张中的第 %d 张"%[card.day,card.place,prints.size(),page+1],19,INK)
		_text(913,144,277,"潮 痕 与 白 鹭",19,COPPER)
		_text(908,204,287,card.title,34,INK)
		draw_line(Vector2(960,231),Vector2(1143,231),Color("d8b681"),2.)
		_text(914,279,267,card.from+" 的回信",22,TEAL)
		draw_multiline_string(FONT,Vector2(931,325),card.note,HORIZONTAL_ALIGNMENT_LEFT,244,21,6,INK)
		if prints.size()>1:
			_button("prev",927,507,115,"上一张",TEAL)
			_button("next",1058,507,115,"下一张",TEAL)
		_button("close",927,601,246,"回到相框",Color("785038"))
		return
	if sheet:
		draw_rect(WINDOW,Color("fff2d4"))
		draw_texture_rect_region(sheet,WINDOW,Rect2(pan,Vector2(PRINT_SIZE)))
		_text(132,652,720,"拖动照片调整取景",18,TEAL)
	else:draw_texture_rect(preview if preview else mounted,WINDOW,false)
	_text(913,144,277,"风 栖 农 舍",19,COPPER)
	_text(908,204,287,"照片预览" if preview else ("我的照片" if custom else "雨后归家"),35,INK)
	draw_line(Vector2(960,231),Vector2(1143,231),Color("d8b681"),2.)
	if preview:
		_text(910,282,284,"预览   /   只保存在本机",19,TEAL)
		_button("rotate",936,322,109,"旋转",TEAL)
		_button("fit",1058,322,109,"留边" if cover else "铺满",TEAL)
		_button("apply",936,409,231,"挂上照片",COPPER)
	elif confirm_reset:
		_text(910,294,284,"换回《雨后归家》？",22,INK)
		_text(910,332,284,"只移除游戏里的副本",18,TEAL)
		_button("reset",936,409,231,"恢复默认画",COPPER)
	else:
		if not custom or prints.is_empty():
			_text(910,290,284,"已挂在客厅" if custom else "风栖湾的午后",22,TEAL)
			_text(910,330,284,"照片只存在本机这个存档",18,INK)
		_button("choose",936,376,231,"换一张照片" if custom else "选择我的照片",TEAL)
		if custom and prints.is_empty():_button("remove",936,459,231,"取下自选照片",COPPER)
		if not prints.is_empty():
			_button("birds",936,459,231,"观鸟照片    %d / 3"%prints.size(),INK)
			if custom:
				_button("remove",936,291,231,"取下自选照片",COPPER)
	if hint!="":_text(895,569,312,hint,17,COPPER)
	elif (OS.has_feature("macos") or OS.has_feature("linux") or OS.has_feature("windows")) and not confirm_reset and not preview:_text(895,569,312,"也可把图片拖进窗口",17,TEAL)
	_button("close",936,601,231,"取消" if (preview or confirm_reset) else "回到客厅",Color("785038"))

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		if pressed=="pan":pan=pan_start
		portrait_pointer=-3
		pressed=""
		queue_redraw()

func _input(e):
	if not visible or not e is InputEventKey:return
	get_viewport().set_input_as_handled()
	if e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:_close()
		elif page>=0 and e.keycode in [KEY_LEFT,KEY_RIGHT]:
			page=posmod(page+(-1 if e.keycode==KEY_LEFT else 1),prints.size())
			queue_redraw()
		elif e.keycode==KEY_ENTER and preview:_apply()

func _gui_input(e):
	if not visible:return
	if sheet and pressed=="pan" and (e is InputEventScreenDrag or e is InputEventMouseMotion):
		if e is InputEventScreenDrag:
			if e.index!=portrait_pointer:return
		elif portrait_pointer!=-1 or e.device==InputEvent.DEVICE_ID_EMULATION:return
		pan=(pan_start-(e.position-drag_at)*Vector2(PRINT_SIZE)/WINDOW.size).round().clamp(Vector2.ZERO,limit)
		accept_event()
		queue_redraw()
		return
	var finger=e is InputEventScreenTouch
	if not finger:
		if not e is InputEventMouseButton or e.button_index!=MOUSE_BUTTON_LEFT:return
		if e.device==InputEvent.DEVICE_ID_EMULATION:return
	accept_event()
	var id=e.index if finger else -1
	if e.pressed:
		if portrait_pointer!=-3:return
		portrait_pointer=id
		if sheet and WINDOW.has_point(e.position):
			pressed="pan"
			drag_at=e.position
			pan_start=pan
			return
	elif id!=portrait_pointer:return
	else:
		portrait_pointer=-3
		if pressed=="pan":
			if e.canceled:pan=pan_start
			pressed=""
			queue_redraw()
			return
		if e.canceled:
			pressed=""
			queue_redraw()
			return
	var key=""
	for k in controls:
		if controls[k].has_point(e.position):key=k
	var run=not e.pressed and key==pressed and (pending=="" or key=="close")
	pressed=key if e.pressed else ""
	queue_redraw()
	if not run:return
	match key:
		"birds":page=0
		"prev":page=posmod(page-1,prints.size())
		"next":page=posmod(page+1,prints.size())
		"choose":_choose()
		"close":_close()
		"apply":_apply()
		"remove":confirm_reset=true
		"reset":_reset()
		"rotate":
			original.rotate_90(CLOCKWISE)
			_compose()
		"fit":
			cover=not cover
			_compose()
