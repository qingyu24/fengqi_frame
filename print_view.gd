extends "res://conversation_page.gd"
const Book=preload("res://print_book.gd")
const Plate=preload("res://print_paper.gd")
const Seal=preload("res://print_seal.gd")
const Atlas=preload("res://paired_pages.gd")
const CARD=Rect2(58,148,800,500)
const IVORY=Color("fff4da")
const WARM=Color("ffcf77")
const MINT=Color("a8d9cd")
const BLUE=Color("214653")
const NIGHT=Color("112f39")
const FAINT=Color("557479")
const RUST=Color("b03b24")
var h
var rows=[]
var row=0
var sheet
var mode="rub"
var color=1
var dye=1
var preview=false
var undo=[]
var prompt=""
var erasing=false
var paper_down=false
var previous
var changed=false
var existing=false
var quiet=false
var grain=0.
var confirm=""
var modal
var held=""
var was_touch=false
var threshold=false
var shelf=false
var done=false
func open(room):
	h=room
	g=h.game
	b=g.book
	size=Vector2(1280,800)
	mouse_filter=MOUSE_FILTER_IGNORE
	shelf=h.room_id=="home"
	rows=Book.pages(g) if shelf else h.print_orders
	if rows.is_empty():
		back()
		return
	sheet=Plate.new()
	add_child(sheet)
	sheet.position=CARD.position
	sheet.scale=Vector2.ONE*1.25
	pick(0)
func pick(index):
	row=posmod(index,rows.size())
	var r=rows[row]
	mode="gallery" if shelf else "rub"
	undo.clear()
	changed=false
	dye=1
	existing=false
	for p in Book.pages(g):
		if int(p.who)==int(r.who):existing=true
	if not shelf and h.has_node("PrintSample"):h.get_node("PrintSample").build(r.item,h.compact)
	sheet.reset(r)
	rebuild()
func rebuild():
	prompt=""
	zones={"close":Rect2(1108,36,123,66)}
	if mode in ["rub","gallery"] and rows.size()>1:
		zones.prev=Rect2(673,36,80,66)
		zones.next=Rect2(767,36,80,66)
	if mode=="rub":
		for i in 3:zones["ink"+str(i)]=Rect2(43+i*199,683,187,76)
		zones.undo=Rect2(646,683,226,76)
		zones.stamp=Rect2(933,666,295,92)
	elif mode=="seal":
		for i in 3:zones["red"+str(i)]=Rect2(43+i*147,683,136,78)
		zones.rotate=Rect2(486,683,177,78)
		zones.rub=Rect2(677,683,196,78)
		zones.keep=Rect2(933,666,295,92)
	elif mode=="gallery":
		zones.hang=Rect2(933,666,295,92)
	else:zones.finish=Rect2(933,666,295,92)
	queue_redraw()
func close():
	dispose()
	if not shelf and row!=0:
		var current=rows.pop_at(row)
		rows.push_front(current)
	h.impression=null
	h._close_panel()
	queue_free()
func back():
	if not live:return
	if confirm!="":cancel_prompt()
	elif mode=="seal":act("rub")
	elif mode=="rub" and changed:ask("close")
	else:close()
func ask(key):
	confirm=key
	sheet.hide()
	zones={"stay":Rect2(300,455,314,82),"accept":Rect2(650,455,327,82)}
	queue_redraw()
func cancel_prompt():
	confirm=""
	sheet.show()
	rebuild()
func act(key):
	if key=="close" or key=="finish":back();return
	if key=="stay":cancel_prompt();return
	if key=="accept":
		var next=confirm
		cancel_prompt()
		if next=="close":close();return
		if next=="keep":save();return
		changed=false
		act(next)
		return
	if key in ["prev","next"]:
		if changed:ask(key)
		else:pick(row+(-1 if key=="prev" else 1))
		return
	prompt=""
	if key.begins_with("ink"):dye=1+int(key.right(1))
	if key.begins_with("red"):
		sheet.imprint.stamp=int(key.right(1))
		sheet.seal_layer.queue_redraw()
	match key:
		"rotate":
			sheet.imprint.turn=(int(sheet.imprint.turn)+1)%5
			sheet.seal_layer.queue_redraw()
		"undo":
			if not undo.is_empty():
				sheet.import_marks(undo.pop_back())
				changed=sheet.area>0
			else:prompt="还没有可撤的笔触。"
		"stamp":
			if sheet.complete:
				mode="seal"
				rebuild()
			else:prompt="再擦一些，拓到 65% 就能落印。"
		"rub":
			mode="rub"
			sheet.imprint.x=0
			sheet.seal_layer.queue_redraw()
			rebuild()
		"keep":
			if sheet.imprint.x==0:prompt="先在画面上点一下，选好落印的位置。"
			elif existing:ask(key)
			else:save()
		"hang":
			if row==0:close();return
			if Book.store(g,rows[row]):
				h.print_frame.change(rows[row])
				close()
				h._say("已换上《"+Book.TITLES[int(rows[row].who)]+"》。")
			else:prompt="保存失败，画框没有变。请重试。"
	queue_redraw()
func save():
	if not Book.store(g,sheet.export_page(),h.room_id):
		prompt="保存失败。画还在，腾出空间后再试。"
		queue_redraw()
		return
	g.sounds.play("seed",-12.,.86)
	changed=false
	mode="saved"
	rebuild()
func end_stroke():
	if sheet:
		sheet.hovering=false
		sheet.seal_layer.queue_redraw()
	paper_down=false
	finger=-2
	previous=null
func _notification(what):
	super._notification(what)
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		quiet=true
		end_stroke()
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN:quiet=false
func _input(e):
	if quiet or not live:return
	if e is InputEventKey and paper_down:
		if e.pressed and e.keycode==KEY_ESCAPE:end_stroke()
		get_viewport().set_input_as_handled()
		return
	var touch=e is InputEventScreenTouch or e is InputEventScreenDrag
	var move=e is InputEventScreenDrag or e is InputEventMouseMotion
	if not (touch or move or e is InputEventMouseButton):
		super._input(e)
		return
	get_viewport().set_input_as_handled()
	if e.device==InputEvent.DEVICE_ID_EMULATION:return
	var id=e.index if touch else -1
	var at=get_global_transform_with_canvas().affine_inverse()*e.position
	if paper_down:
		if finger!=id:return
		if not move and not e.pressed:
			end_stroke()
			return
		if not move:return
		if not CARD.has_point(at):
			previous=null
			sheet.hovering=false
			sheet.seal_layer.queue_redraw()
			return
	elif not move and e.pressed and finger==-2 and confirm=="" and mode in ["rub","seal"] and CARD.has_point(at):
		if not touch and e.button_index!=MOUSE_BUTTON_LEFT:return
		finger=id
		pressed=""
		paper_down=true
		changed=true
		prompt=""
		if mode=="rub":
			undo.append(sheet.marks.duplicate())
			if undo.size()>14:undo.pop_front()
		else:g.sounds.play("seed",-17.,.68)
	else:
		if not move:super._input(e)
		return
	var point=(at-CARD.position)/1.25
	if mode=="rub":
		var was=sheet.complete
		sheet.dab(point if previous==null else previous,point,dye)
		grain+=point.distance_to(previous) if previous!=null else 120.
		if not was and sheet.complete:g.sounds.play("plucked",-18.,1.18)
		elif grain>=118:
			grain=0.
			g.sounds.play("seed",-34.,.60+.055*dye)
	else:sheet.stamp_at(point)
	previous=point
	queue_redraw()
func button(key,label,bg,fg,fs=22):
	var r=zones[key]
	var pos=r.position
	_card(pos.x,pos.y,r.size.x,r.size.y,bg.lightened(.15) if pressed==key else bg,17)
	_text(pos.x+11,r.get_center().y,r.size.x-22,label,fs,fg,true,true)
func portrait(i,x,y,w):
	var j=Atlas.FACES[i]
	var atlas=Atlas.ATLAS[j/6]
	var region=atlas.get_size()/Vector2(3,2)
	draw_texture_rect_region(atlas,Rect2(x,y,w,w),Rect2(Vector2(j%3,j/3%2)*region+Vector2.ONE*4,region-Vector2.ONE*8))
func _draw():
	if not live or not sheet:return
	_card(0,0,1280,800,Color("102a32f9"),0)
	for k in range(-10,28):_stroke(k*65,0,k*65-573,800,1,Color("73999e13"))
	if confirm!="":
		var swap=confirm=="keep"
		_card(217,239,846,358,IVORY,28)
		_text(255,312,770,"换下这一位的旧作？" if swap else "放下还没拓完的画？",35,NIGHT,true,true)
		_text(249,388,781,"每人留一幅，换下的那张不会保留。" if swap else "离开这张纸，刚才留下的笔触也会一起消失。",24,BLUE,true)
		button("stay","继续看看",BLUE,IVORY)
		button("accept","换成新作" if swap else "放下草稿",RUST,IVORY)
		return
	var r=rows[row]
	var i=int(r.who)
	var finished=mode in ["gallery","saved"]
	_text(44,68,274,"卧室  /  木刻集" if shelf else Book.place(i)+"  /  拓印台",27,IVORY,false,true)
	_text(320,68,233,Book.TITLES[i],29,WARM)
	if zones.has("prev"):
		_text(555,68,111,str(row+1)+" / "+str(rows.size()),23,MINT,true)
		button("prev","〈",BLUE,IVORY,27)
		button("next","〉",BLUE,IVORY,27)
	button("close","收起" if finished else ("上一步" if mode=="seal" else "离开"),BLUE,IVORY,21)
	_card(37,132,843,542,Color("0a1e23"),8)
	_card(39,129,838,538,IVORY,4)
	_card(55,145,806,506,NIGHT,1)
	_card(905,129,351,523,IVORY,21)
	portrait(i,929,154,101)
	_text(1054,182,168,Book.D.Names.name_of(i),32,NIGHT,false,true)
	_text(1054,229,179,"第 %d 天  ·  %s"%[int(r.day),Book.D.name(r.item)],20,RUST)
	_stroke(934,277,1226,277,1.5,Color("d2b995"))
	for line in 2:_text(929,320+line*38,302,Book.NOTES[i][line],20,BLUE)
	_stroke(934,398,1226,398,1.5,Color("d2b995"))
	Seal.paint(self,r.item,Vector2(971,464),35.,-.13,Book.STAMPS[int(sheet.imprint.stamp)],IVORY)
	_text(1023,446,208,Book.D.name(r.item)+"印",24,NIGHT,false,true)
	_text(1023,483,207,"窗下小摊   /   %d 金"%int(r.gold),18,FAINT)
	var action=""
	var help=""
	if mode=="rub":
		var pct=sheet.area*100/Book.AREA
		action="纸上擦一擦    %d%%"%pct
		help="还可以叠色，留白也会保留。" if sheet.complete else "点按或拖动，拓到 65% 可落印。"
		for k in 3:
			var key="ink"+str(k)
			var pos=zones[key].position
			var c=[Color("277869"),Color("385d91"),Color("b55533")][k]
			button(key,["    本色","    靛蓝","    暮朱"][k],IVORY if dye==k+1 else BLUE,NIGHT if dye==k+1 else IVORY)
			_dot(pos.x+37,pos.y+38,17,IVORY)
			_dot(pos.x+37,pos.y+38,14,c)
		button("undo","撤回上一笔",BLUE,MINT if undo.is_empty() else IVORY)
		button("stamp","落印" if sheet.complete else "继续拓画",WARM if sheet.complete else BLUE,NIGHT if sheet.complete else MINT,26)
		_card(932,572,296,7,Color("dfceb2"),3)
		if pct>0:_card(932,572,296.*sheet.area/Book.AREA,7,Color("287d72"),3)
		_stroke(1124,568,1124,583,3,RUST)
	elif mode=="seal":
		action="落印在你喜欢的位置"
		help="点画面放印。按住拖动可挪位置。"
		for k in 3:
			var key="red"+str(k)
			button(key,["丹砂","墨蓝","松绿"][k],Book.STAMPS[k],IVORY)
			if k==int(sheet.imprint.stamp):
				draw_rect(zones[key].grow(3),WARM,false,3.,true)
		button("rotate","转印章",BLUE,IVORY)
		button("rub","接着上色",BLUE,IVORY)
		button("keep","装裱带回家",WARM,NIGHT,25)
	else:
		action="已挂在卧室墙上" if mode=="saved" else ("正在墙上" if row==0 else "收在木刻集里")
		help="见到"+Book.D.Names.name_of(i)+"，记得选「给你看画」。"
		_text(53,723,808,"“"+Book.REPLY[i]+"”",26,IVORY,true)
		if mode=="saved":button("finish","收好",WARM,NIGHT,27)
		else:button("hang","收好" if row==0 else "挂上这幅",WARM,NIGHT,26)
	_text(926,542,304,action,24,NIGHT,true,true)
	_text(923,612,314,prompt if prompt else help,19,RUST if prompt else FAINT,true)
