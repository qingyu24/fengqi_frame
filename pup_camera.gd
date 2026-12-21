extends "res://conversation_page.gd"
const Corner=preload("res://pup_corner.gd")
const Stage=preload("res://pup_studio.gd")
const SEA=Color("176459")
const CREAM=Color("fff2d4")
const GOLD=Color("f8cc78")
var guest_id=-1
var room
var port
var studio
var mode="live"
var preview
var selected=0
var notice=""
var photos={}
var draft={}
var confirm=false
var delay=0

func open(r):
	room=r
	if is_instance_valid(r.visitor) and r.visitor.visible:guest_id=r.visitor.index
	g=r.game
	size=Vector2(1280,800)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	port=SubViewport.new()
	port.size=Vector2i(740,518)
	port.own_world_3d=true
	port.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	port.msaa_3d=Viewport.MSAA_DISABLED if g.compact else Viewport.MSAA_2X
	add_child(port)
	studio=Stage.new()
	port.add_child(studio)
	studio.prepare(g)
	for j in 3:
		var data=Corner.pages(g).get(str(j),{})
		if data is Dictionary and not data.is_empty():
			var tex=Corner.picture(g,j)
			if tex:photos[j]=tex
	choose_free()
	layout()

func choose_free():
	selected=0
	while selected<2 and photos.has(selected):selected+=1

func layout():
	zones={"close":Rect2(1052,68,148,64),"main":Rect2(853,536,315,80),"other":Rect2(853,423,315,73)}
	if mode=="live":
		if guest_id>=0:zones.guest=Rect2(853,146,315,68)
		zones.theme=Rect2(853,233,315,73)
		zones.pose=Rect2(853,327,315,73)
		zones.pet=Rect2(320 if studio.companion()>=0 else 457,272,312,361)
	for j in 3:zones["slot"+str(j)]=Rect2(99+j*233,654,217,75)
	if mode!="live" and not preview:zones.erase("main")
	port.render_target_update_mode=SubViewport.UPDATE_ALWAYS if mode=="live" else SubViewport.UPDATE_DISABLED
	queue_redraw()

func _process(dt):
	if mode!="live":return
	studio.animate(dt)
	if delay>0:
		delay-=1
		if delay==0:snap()
	queue_redraw()

func snap():
	if DisplayServer.get_name()=="headless":
		notice="当前无法拍摄。"
		return
	var im=port.get_texture().get_image()
	if not im or im.is_empty():
		notice="没有拍清，再试一次。"
		return
	im.convert(Image.FORMAT_RGB8)
	var data=Marshalls.raw_to_base64(im.save_jpg_to_buffer(.9))
	if data.length()>174000:data=Marshalls.raw_to_base64(im.save_jpg_to_buffer(.74))
	draft={"frame":data,"day":g.day,"theme":studio.theme_id,"pose":studio.pose_id,"guest":studio.companion()}
	preview=Corner.Album.image_of(draft)
	if not preview:
		notice="没能生成照片。"
		return
	mode="proof"
	choose_free()
	notice="选下方空位，再保存到相册。" if photos.size()<3 else "相册已满，选择要替换的照片。"
	layout()

func act(key):
	if not live or not zones.has(key) or delay>0:return
	notice=""
	if key!="main":confirm=false
	if key=="close":back();return
	if key.begins_with("slot"):
		var n=int(key.right(1))
		if mode=="proof":
			selected=n
		elif photos.has(n):
			selected=n
			mode="album"
			preview=photos[n]
		else:notice="这里还空着，拍一张吧。"
	elif key=="guest":studio.invite(g,guest_id)
	elif key=="pet":studio.dog.cheer=1.1
	elif key=="pose":studio.pose_id=(studio.pose_id+1)%3
	elif key=="theme":studio.dress_set((studio.theme_id+1)%3)
	elif key=="other":
		if mode=="live":
			if photos.is_empty():notice="拍好第一张，照片就会出现在这里。"
			else:
				selected=photos.keys()[0]
				mode="album"
				preview=photos[selected]
		else:
			mode="live"
			draft={}
			preview=null
	elif key=="main":
		if mode=="live":
			delay=3
			room._sound("seed")
		elif mode=="proof" and photos.has(selected) and not confirm:
			confirm=true
			notice="会替换第 %d 张，旧照片将不再保留。"%(selected+1)
		elif Corner.commit(g,selected,draft if mode=="proof" else {}):
			photos[selected]=preview
			mode="album"
			draft={}
			confirm=false
			room.pup_corner.refresh()
			room._sound("ding")
			notice="已摆在小麦的窝边。"
		else:notice="保存失败，原来的照片还在。"
	layout()

func back():
	if mode!="live":
		mode="live"
		draft={}
		confirm=false
		preview=null
		notice=""
		layout()
		return
	dispose()
	room._close_panel()
	queue_free()

func button(key,label,primary=false):
	if not zones.has(key):return
	var r=zones[key]
	_card(r.position.x,r.position.y,r.size.x,r.size.y,SEA if primary else GOLD,25)
	_text(r.position.x+5,r.get_center().y,r.size.x-10,label,24,PALE if primary else INK,true,true)

func _draw():
	if not live:return
	draw_rect(Rect2(0,0,1280,800),Color("132c35bf"))
	_card(54,40,1172,720,CREAM,36,GOLD,4)
	_text(102,99,441,"小麦和我    /    "+("合影" if mode=="live" else ("相册" if mode=="album" else "预览")),33,SEA,false,true)
	button("close","回客厅  ×" if mode=="live" else "返回  ›")
	_card(89,134,722,506,PALE,17)
	var pic=port.get_texture() if mode=="live" else preview
	if pic:draw_texture_rect(pic,Rect2(100,142,700,490),false)
	if mode=="live":
		if guest_id>=0:
			var who=preload("res://town.gd").PEOPLE[guest_id][0]
			button("guest","邀请"+who+"入镜" if studio.companion()<0 else "只和小麦拍",studio.companion()>=0)
		else:_text(852,181,317,"点小麦，它会眯起眼睛",20,SEA,true)
		button("theme","布景    "+Stage.THEMES[studio.theme_id]+"   ›")
		button("pose","动作    "+Stage.POSES[studio.pose_id]+"   ›")
		button("other","查看相册    %d / 3"%photos.size())
		button("main","拍一张" if not delay else "拍摄中",true)
	else:
		var info=draft if mode=="proof" else Corner.pages(g).get(str(selected),{})
		var label="第 %d 天"%int(info.get("day",0))
		var friend=int(info.get("guest",-1))
		if friend in range(12):label+="   ·   "+preload("res://town.gd").PEOPLE[friend][0]+"来做客"
		_text(846,217,329,label,24,SEA,true)
		_text(846,278,329,Stage.THEMES[clampi(int(info.get("theme",0)),0,2)],35,INK,true,true)
		_text(846,342,329,Stage.POSES[clampi(int(info.get("pose",0)),0,2)],23,INK,true)
		button("other","重拍" if mode=="proof" else "再拍一张")
		button("main",("确认替换第 %d 张" if confirm else "保存到第 %d 格")%(selected+1) if mode=="proof" else "摆在窝边",true)
	for j in 3:
		var x=99+233*j
		var on=selected==j and mode!="live"
		_card(x,654,217,75,SEA if on else Color("eedfbe"),19)
		if photos.get(j):draw_texture_rect(photos[j],Rect2(x+11,661,86,60),false)
		var label="窝边" if str(j)==g.story.get("pup_display","") else ("照片" if photos.has(j) else "空位")
		_text(x+(99 if photos.has(j) else 0),691,110 if photos.has(j) else 217,"%d  ·  "%(j+1)+label,21,PALE if on else INK,true,true)
	_text(829,691,366,notice if notice!="" else "独立保存，不更换客厅大相框。",20,SEA,true)
