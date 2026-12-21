extends "res://conversation_page.gd"
const Prints=preload("res://print_book.gd")
const D=preload("res://stoop.gd")
const A=preload("res://life_art.gd")
const Atlas=preload("res://paired_pages.gd")
const DARK=Color("113c3af3")
const MOSS=Color("166056")
const GOLD=Color("ffd477")
const PAPER=Color("fff6de")
const CREAM=Color("fffdf3")
const LINE=Color("dac598")
const CLAY=Color("a54925")
const DIM=Color("785e45")
const HONEY=Color("f5e5bd")
const BLUE=Color("b4e6cd")
var lane
var mode=""
var bag=[]
var tags=[]
var cloth=0
var slot=0
var saved=[]
var origin
var focus
var clip=[]
var gone=[]
var age=0.
var clock=0.
var bystanders=[]
var tip=""
var timer=0.
var gesture=-1
var drag_id=""
var source=-1
var down_at=Vector2.ZERO
var pos=Vector2.ZERO
var moved=false
var paused=false
var index=0
var order=[]
var summary={}
var wait_time=0.
var counted=0
var picked=-1
var returned=false
var light

func start(book):
	b=book
	g=book.game
	lane=g.bay.stoop
	size=Vector2(1280,800)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	origin=g.cam.transform
	clip=[g.cam.near,g.attributes.dof_blur_amount,g.attributes.dof_blur_far_distance,g.attributes.dof_blur_far_transition,g.attributes.dof_blur_near_enabled]
	g.attributes.dof_blur_near_enabled=false
	g.attributes.dof_blur_amount=.18
	g.attributes.dof_blur_far_transition=2.8
	for node in [g.hero,g.get_node_or_null("GardenWeather"),g.get_node_or_null("SeventhTree")]:
		if is_instance_valid(node) and node.visible:
			node.hide()
			gone.append(node)
	light=OmniLight3D.new()
	g.add_child(light)
	light.omni_range=4.9
	light.omni_attenuation=1.25
	light.light_energy=.69+1.4*smoothstep(16.,20.,g.clock)
	light.light_color=Color("ffe1be")
	light.position=lane.HOME+Vector3(-.95,2.45,1.56)
	load_draft()
	page("edit")

func load_draft():
	bag=D.slots(g)
	tags=D.levels(g)
	cloth=D.style(g)
	saved=[bag.duplicate(),tags.duplicate(),cloth]
	order=D.lineup(g)
	if lane.who in order and lane.fresh:
		order.erase(lane.who)
		order.push_front(lane.who)
	slot=maxi(0,bag.find(""))

func dirty():
	return saved!=[bag,tags,cloth]

func left(id):
	return D.spare(g,id)+int(saved[0].count(id))-bag.count(id)

func show_note(line):
	tip=line
	timer=2.7

func focus_stand(watch):
	var center=lane.HOME+Vector3(1.405,.718,.16)
	var shift=Vector3(0,.305,.952).normalized()
	var zoom=7.1
	if watch:
		center=Vector3(2.47,.835,-2.39)
		shift=Vector3(-.49,.39,.92).normalized()
		zoom=8.32
	if mode=="book":
		center=lane.HOME+Vector3(1.92,1.04,.16)
		zoom=7.9
	focus=Transform3D(Basis.looking_at(-shift),center+shift*zoom)
	g.attributes.dof_blur_far_distance=zoom+.75

func _show_walkers(showing):
	for person in bystanders:
		if is_instance_valid(person):person.show()
	bystanders.clear()
	if not showing:
		for n in g.bay.residents.all:
			if n.actor.visible:
				bystanders.append(n.actor)
				n.actor.hide()

func page(next):
	stop_drag()
	mode=next
	age=0.
	timer=0.
	lane.watching=mode=="watch"
	_show_walkers(lane.watching)
	focus_stand(lane.watching)
	zones={"close":Rect2(1118,30,131,66)}
	match mode:
		"edit":
			zones.book=Rect2(887,30,213,66)
			zones.cloth=Rect2(461,30,207,66)
			for j in 3:
				zones["slot"+str(j)]=Rect2(38+221*j,446,209,100)
				zones["tag"+str(j)]=Rect2(38+171*j,570,161,78)
			zones.take=Rect2(555,570,134,78)
			zones.clear=Rect2(38,675,194,82)
			zones.save=Rect2(245,675,444,82)
			for j in 10:
				zones["add"+str(j)]=Rect2(739+248*(j%2),171+74*(j/2),237,66)
			for j in 3:zones["person"+str(j)]=Rect2(739,582+60*j,486,56)
			lane.stand.show_stock(bag,cloth,bag!=D.EMPTY,D.till(g)>0)
		"watch":
			zones.back=Rect2(899,30,205,66)
			zones.book=Rect2(960,674,277,83)
			lane.cool=0.
			counted=D.visits(g).size()
			summary={}
			wait_time=0.
			picked=-1
		"book":
			index=0
			zones.back=Rect2(891,30,208,66)
			zones.cash=Rect2(53,652,398,91)
			zones.prev=Rect2(569,672,183,70)
			zones.next=Rect2(1017,672,181,70)
		"confirm":
			zones={"cancel":Rect2(172,474,275,75),"discard":Rect2(465,474,275,75),"commit":Rect2(758,474,346,75)}
	queue_redraw()

func cleanup():
	if returned:return
	returned=true
	if is_instance_valid(light):light.queue_free()
	if not is_instance_valid(g) or not is_instance_valid(g.cam):return
	_show_walkers(true)
	g.cam.transform=origin
	g.cam.near=clip[0]
	g.attributes.dof_blur_amount=clip[1]
	g.attributes.dof_blur_far_distance=clip[2]
	g.attributes.dof_blur_far_transition=clip[3]
	g.attributes.dof_blur_near_enabled=clip[4]
	for n in gone:
		if is_instance_valid(n):n.show()
	lane.watching=false
	if g.bay and is_instance_valid(lane.stand):lane.refresh(g.bay)

func _exit_tree():
	if g and not clip.is_empty():cleanup()

func leave():
	cleanup()
	dispose()
	b.active=null
	b.close()
	g.redraw()

func back():
	if mode=="confirm":page("edit");return
	if mode=="book":page("edit");return
	if dirty() and mode=="edit":page("confirm");return
	leave()

func set_item(j,id,from=-1):
	var oldlevel=1
	if from>=0:
		if from==j:return
		oldlevel=tags[from]
		bag[from]=bag[j]
		tags[from]=tags[j]
	elif left(id)<=0 and bag[j]!=id:
		var reserved=g.stock(id)-D.spare(g,id)
		show_note(D.name(id)+("已留给小灶或订菜。" if reserved>0 else "没有余量。先准备一份。"))
		return
	bag[j]=id
	tags[j]=oldlevel
	if from<0:
		var next=bag.find("")
		slot=next if next>=0 else j
	else:slot=j
	if mode=="edit":lane.stand.show_stock(bag,cloth,true,D.till(g)>0)
	g.sounds.play("seed",-16.,.87+.09*j)
	timer=0.

func apply():
	if not D.stock(g,bag,tags,cloth):
		page("edit")
		show_note("没摆上。检查余量和存档空间再试。")
		return false
	lane.refresh(g.bay)
	load_draft()
	return true

func act(key):
	if not zones.has(key):return
	if key=="close":back();return
	if key.begins_with("slip"):
		var k=index*5+int(key.right(1))
		if k>=D.history(g).size():return
		var r=D.history(g)[k]
		if not Prints.real(r):return
		if dirty():
			show_note("先回去保存摊位，再出发。")
			return
		var door=g.bay.doors[Prints.SHOP[int(r.who)]]
		b.print_slip=r.duplicate()
		leave()
		g.bay.mark_point(door)
		return
	if key=="book":
		if mode=="watch":load_draft()
		page("book")
		return
	if key=="back":
		if mode=="watch":load_draft()
		page("edit")
		return
	if key.begins_with("slot"):
		slot=int(key.right(1))
		timer=0.
		return
	if key.begins_with("add"):
		var id=D.IDS[int(key.right(1))]
		set_item(slot,id)
		return
	if key.begins_with("tag"):
		if bag[slot]=="":
			show_note("先往选中的盘子放一样货。")
			return
		tags[slot]=int(key.right(1))
		timer=0.
		return
	if key.begins_with("person"):
		var j=int(key.right(1))
		if j<order.size():
			var i=order[j]
			var pick=D.choose(g,i,bag,tags)
			var text="想买"+D.name(D.wish(g,i)[0])+"或"+D.name(D.wish(g,i)[1])
			if pick>=0:text="会先挑"+D.name(bag[pick])+"，愿付 %d 金"%D.price(bag[pick],tags[pick])
			elif bag!=D.EMPTY:text+="，试试邻里价"
			if D.cap(g,i)>1:text+="  ·  能接受精选价"
			show_note(D.Names.name_of(i)+"  ·  "+text)
		return
	match key:
		"take":
			bag[slot]=""
			tags[slot]=1
		"cloth":cloth=(cloth+1)%3
		"clear":
			bag=D.EMPTY.duplicate()
			tags=D.MID.duplicate()
			slot=0
		"save":
			if bag==D.EMPTY and saved[0]==D.EMPTY:
				if dirty():
					if apply():show_note("棚布已经换好。")
				else:show_note("点右边的一份货，摆好就能营业。")
				return
			if dirty() and not apply():return
			if bag==D.EMPTY:
				show_note("都放回背包了。")
				return
			lane.paused=false
			if order.is_empty():
				show_note("今天的三位街坊都来过了，货能留到明天。")
				return
			page("watch")
			return
		"prev":index=maxi(0,index-1)
		"next":index=mini(index+1,maxi(0,(D.history(g).size()-1)/5))
		"cash":
			var old=D.till(g)
			var amount=D.collect(g)
			if amount>0:
				lane.refresh(g.bay)
				g.sounds.play("coin",-13.)
				show_note("收下 %d 金，背包里有 %d 金。"%[amount,g.gold])
			else:show_note("保存失败，钱还在盒里。" if old else "钱盒已经空了。")
		"discard":leave()
		"cancel":page("edit")
		"commit":
			if apply():leave()
	if mode=="edit":lane.stand.show_stock(bag,cloth,bag!=D.EMPTY,D.till(g)>0)

func stop_drag():
	gesture=-2
	drag_id=""
	source=-1
	moved=false

func _notification(code):
	super._notification(code)
	if code==NOTIFICATION_APPLICATION_FOCUS_OUT:
		paused=true
		stop_drag()
	if code==NOTIFICATION_APPLICATION_FOCUS_IN:paused=false

func _input(e):
	if not live or paused:return
	if mode=="edit" and e is InputEventKey and e.keycode==KEY_ESCAPE and gesture!=-2:
		stop_drag()
		get_viewport().set_input_as_handled()
		return
	var touch=e is InputEventScreenTouch or e is InputEventScreenDrag
	if mode=="edit" and (touch or e is InputEventMouseButton or e is InputEventMouseMotion) and e.device!=InputEvent.DEVICE_ID_EMULATION:
		if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
		var id=e.index if touch else -1
		if gesture!=-2 and gesture!=id:
			get_viewport().set_input_as_handled()
			return
		var keypos=get_global_transform_with_canvas().affine_inverse()*e.position
		var key=hit(keypos)
		if e is InputEventScreenDrag or e is InputEventMouseMotion:
			if gesture!=id:return
			pos=keypos
			if pos.distance_to(down_at)>12.:moved=true
		elif e.pressed:
			if finger!=-2 or not (key.begins_with("add") or key.begins_with("slot")):
				super._input(e)
				return
			gesture=id
			source=int(key.right(1)) if key.begins_with("slot") else -1
			drag_id=bag[source] if source>=0 else D.IDS[int(key.right(1))]
			down_at=keypos
			pos=keypos
		elif gesture==id:
			if not e.canceled:
				if not moved and hit(down_at)==key:act(key)
				elif moved and drag_id!="" and key.begins_with("slot"):set_item(int(key.right(1)),drag_id,source)
			stop_drag()
		else:
			super._input(e)
			return
		get_viewport().set_input_as_handled()
		return
	super._input(e)

func watch(dt):
	var bay=g.bay
	var r=bay.residents
	if lane.who>=0 and picked==-1 and lane.phase in ["walk","shop","look","listen"]:picked=lane.who
	var speed=1.
	if lane.phase=="walk" and lane.who>=0 and r.all[lane.who].at.distance_to(D.PORT)>6.:speed=3.5
	if summary.is_empty() and (lane.who<0 or (picked<0 and lane.phase in ["carry","away"])):speed=3.5
	var total=minf(.32,dt*speed)
	while total>0.:
		var part=minf(.049,total)
		g.clock=minf(21.,g.clock+part*.02167)
		lane.tick(bay,part)
		r.update(bay,part)
		total-=part
	if g.day%5==4:preload("res://rain_parasol.gd").tick(g,dt)
	if lane.phase in ["pay","skip"] and not lane.receipt.is_empty() and D.visits(g).size()>counted:summary=lane.receipt
	if lane.paused:
		load_draft()
		page("edit")
		show_note("没能保存。钱和货都没动，请再试。")
	elif not summary.is_empty() and lane.phase not in ["pay","skip"]:
		wait_time+=dt
		if wait_time>2.55 or (picked>=0 and picked!=lane.who):
			load_draft()
			page("edit")
			show_note(lane.note+"    ·    小票在钱盒里。")
	elif lane.who==-1 and not lane.fresh and age>2.:
		load_draft()
		page("edit")

func _process(dt):
	if not live or paused:return
	dt=minf(.1,dt)
	age+=dt
	timer-=dt
	clock+=dt
	if mode=="watch":watch(dt)
	else:lane.stand.step(dt)
	var anchor=focus
	if mode=="watch" and lane.who>=0 and lane.phase in ["listen","carry","away","walk"]:
		var person=g.bay.residents.all[lane.who].actor.position
		var weight=1.
		var center=person+Vector3(.292,.884,-.29)
		var dir=Vector3(-.475,.251,.78)
		var base=7.51
		if lane.phase in ["carry","away"]:
			dir=Vector3(.374,.435,.917)
			base=8.32
			center=person+Vector3(.26,.91,-.19)
			weight=smoothstep(0.,.95,lane.elapsed)
		if lane.phase=="walk":
			weight=1.-smoothstep(1.5,5.,person.distance_to(Vector3(lane.LISTEN.x,0,lane.LISTEN.y)))
		var shift=dir.normalized()
		anchor=anchor.interpolate_with(Transform3D(Basis.looking_at(-shift),center+shift*base),weight)
	anchor.origin.x+=.016*sin(clock*.92)
	g.cam.transform=g.cam.transform.interpolate_with(anchor,1.-exp(-dt*10.7))
	g.cam.near=lerpf(g.cam.near,(5.65 if lane.phase in ["listen","walk"] else 6.42) if mode=="watch" else 4.65,1.-exp(-dt*10.7))
	queue_redraw()

func icon(id,x,y,k=1.):
	if id in ["bread","carrot"]:
		draw_set_transform(Vector2(x,y),-.16,Vector2.ONE*k)
		if id=="bread":
			_dot(-11,0,15,CLAY)
			_dot(11,0,15,CLAY)
			_card(-26,-14,52,26,Color("d57821"),14)
			_card(-24,-14,48,21,Color("f0a243"),12)
			for j in [-1,0,1]:_stroke(j*12-3,-10,j*12+1,-3,4,Color("ffe09a"))
		else:
			_shape([-4,-15,12,-8,-13,23,-15,18],Color("ec7320"))
			_dot(3,-6,11,Color("f89027"))
			for i in 3:_leaf(6,-11,-2.+.69*i,17,Color("54864a"))
			_stroke(-5,-3,0,-1,3,Color("ffcc76"))
		draw_set_transform(Vector2.ZERO,0.,Vector2.ONE)
	elif id!="":A.icon(self,id,x,y,k)

func face(i,x,y,w):
	var j=Atlas.FACES[i]
	var atlas=Atlas.ATLAS[j/6]
	var region=atlas.get_size()/Vector2(3,2)
	draw_texture_rect_region(atlas,Rect2(x,y,w,w),Rect2(Vector2(j%3,j/3%2)*region+Vector2.ONE*4,region-Vector2.ONE*8))

func pill(key,words,fill=CREAM,ink=INK,px=23):
	var r=zones[key]
	var p=r.position
	var size1=r.size
	_card(p.x,p.y+4,size1.x,size1.y,Color("58361e73"),20)
	_card(p.x,p.y,size1.x,size1.y,fill.lightened(.12) if pressed==key else fill,20,Color("fce7b353"),2)
	_text(p.x+9,p.y+size1.y/2.,size1.x-18,words,px,ink,true,true)

func top():
	_card(34,29,344,66,DARK,32)
	_leaf(70,70,-1.95,26,GOLD)
	_leaf(70,70,-.61,27,BLUE)
	_text(105,62,248,"窗下小摊   /   第 %d 天"%g.day,22,PAPER,false,true)
	pill("close","离开 ×" if mode!="book" else "收起 ×")

func draw_editor():
	top()
	pill("book","钱盒    %d 金"%D.till(g),GOLD,DARK)
	pill("cloth","棚布   ·   "+D.FABRIC[cloth])
	_card(21,409,686,368,Color("49301958"),33)
	_card(21,403,686,369,DARK,32,Color("fff3b67b"),2)
	_text(44,425,630,"点选一盘，再放货或改价。也能从右侧拖过来。",19,PAPER)
	for j in 3:
		var k="slot"+str(j)
		var x=zones[k].position.x
		var bright=slot==j or (moved and zones[k].has_point(pos))
		var id=bag[j]
		_card(x,446,209,100,CREAM if bright else Color("34605b"),20,GOLD if bright else Color("92b2a9"),4 if bright else 1.6)
		if id!="":
			icon(id,x+42,495,1.05)
			_text(x+77,476,122,D.name(id),22,DARK if bright else PAPER,false,true)
			_text(x+77,514,124,str(D.price(id,tags[j]))+" 金",23,CLAY if bright else GOLD,false,true)
		else:
			_text(x+8,496,193,"＋   空盘  "+str(j+1),23,MOSS if bright else BLUE,true,true)
	for k in 3:
		var use=bag[slot]!="" and tags[slot]==k
		var key="tag"+str(k)
		var x=zones[key].position.x
		_card(x,570,161,78,GOLD if use else Color("335e58"),18,Color("82b0a7"),1)
		_text(x,594,161,D.LEVEL[k],20,DARK if use else PAPER,true,true)
		_text(x,626,161,"%d 金"%D.price(bag[slot],k) if bag[slot]!="" else "—",21,DARK if use else BLUE,true)
	pill("take","撤下",Color("f0e2c4"),CLAY)
	pill("clear","全部收起",PAPER,INK)
	var action="摆好，看看谁来"
	if bag==D.EMPTY:action="收摊，货放回背包" if saved[0]!=D.EMPTY else ("换好棚布" if dirty() else "先选一份货")
	elif order.is_empty():action="摆好留到明天" if dirty() else "今天已打烊"
	elif not dirty():action="在摊边看一会儿"
	pill("save",action,GOLD,DARK,25)
	_card(716,118,531,658,Color("60362044"),28)
	_card(716,111,531,660,PAPER,28,LINE,2)
	_text(745,142,302,"背包里能摆的",26,DARK,false,true)
	_text(962,142,258,"已留出订菜和小灶用量",18,DIM,true)
	for j in 10:
		var id=D.IDS[j]
		var count=left(id)
		var p=zones["add"+str(j)].position
		var sel=drag_id==id
		_card(p.x,p.y,237,66,Color("ffe294") if sel else (CREAM if count>0 else Color("e8e2d1")),14,LINE,1.3)
		icon(id,p.x+32,p.y+33,.88)
		_text(p.x+66,p.y+33,98,D.name(id),21,INK if count>0 else DIM,false,count>0)
		_text(p.x+169,p.y+33,55,"×"+str(count),21,MOSS if count>0 else DIM,true,count>0)
	_text(745,553,219,"还会路过的人",23,DARK,false,true)
	_text(952,553,268,"雨天 · 想吃口热的" if D.Music.wet(g) else "晴天 · 想带点鲜的",19,DIM,true)
	var temp=bag.duplicate()
	for j in 3:
		var y=582+j*60
		if j>=order.size():
			_card(739,y,486,54,Color("f1e5ca"),17)
			_text(739,y+27,486,"今天来过了",19,DIM,true)
			continue
		var i=order[j]
		var fav=D.wish(g,i)
		var best=D.choose(g,i,temp,tags)
		var msg=" · ".join([D.name(fav[0]),D.name(fav[1])])
		_card(739,y,486,55,Color("dcefd7") if best>=0 else CREAM,15)
		face(i,742,y+1,52)
		_text(804,y+27,78,D.Names.name_of(i),21,DARK,false,true)
		_text(882,y+27,211,msg,19,INK,true)
		var tag1="听曲" if D.hears(g,i) else ("常客" if D.cap(g,i)==2 else "路过")
		if best>=0:
			tag1="挑第 %d 盘"%(best+1)
			temp[best]=""
		_text(1093,y+27,124,tag1,18,MOSS if best>=0 else CLAY,true,true)
	if moved and drag_id!="":
		_dot(pos.x,pos.y,45,GOLD)
		icon(drag_id,pos.x,pos.y,1.38)

func draw_watch():
	top()
	pill("back","回去摆货")
	var i=lane.who
	var action=lane.phase
	var title="稍等片刻"
	var text="小摊开着，去忙也行。"
	var detail="想看下去，留在这儿就好。"
	if i>=0:
		title=D.Names.name_of(i)+"    /    "+lane.activity()
		text=D.LINES[i]
		detail="钱放在盒里，忙完再回来拿。"
		if action=="walk":
			var distance=g.bay.residents.all[i].at.distance_to(D.PORT)
			text="过来了，还差 %d 米。"%ceili(distance)
			detail="路上稍快些。到了摊边，慢慢看。"
		if action=="listen":
			text=D.SOUND[i]
			if i==9 and not D.Music.duet(g):text="我先跟着哼，等到放学，就能唱给哥哥了。"
			detail="窗前雨谱   ·   第 %d 拍"%maxi(1,lane.last_beat+1)
		if action in ["pay","carry","skip","away"] and not lane.receipt.is_empty():
			var rec=lane.receipt
			text=D.THANKS[i]%D.name(rec.item) if rec.item!="" else ("这份留给下一位吧，"+str(rec.note)+"。")
			detail=str(rec.note)+"    ·    "+str(int(rec.gold))+" 金" if rec.item!="" else "下次再来，先回去上工。"
	_card(36,588,895,183,Color("fff9eaf7"),28,LINE,2)
	if i>=0:face(i,54,619,128)
	_text(202,620,692,title,23,MOSS,false,true)
	_text(202,676,690,text,27,INK,false,true)
	_text(202,730,690,detail,21,CLAY)
	pill("book","看钱盒   ·   %d 金"%D.till(g),GOLD,DARK)
	if action=="listen":
		for j in 8:
			_dot(504+39*j,536,12 if j==lane.last_beat else 7,GOLD if j==lane.last_beat else CREAM)

func draw_book():
	top()
	pill("back","回去摆货")
	var hist=D.history(g)
	var visit=preload("res://skillet_rules.gd").hint(g)
	if not visit.is_empty():
		_card(30,305,447,111,DARK,24)
		_text(54,336,400,"面包房  ·  何满和麦芽",21,GOLD,false,true)
		_text(54,378,400,visit,19,CREAM)
	_card(30,432,447,338,DARK,27)
	_text(62,478,376,"还在木盒里",24,BLUE)
	_text(62,547,374,str(D.till(g))+" 金",51,GOLD,false,true)
	_text(62,613,374,"累计卖出 %d 金     /     背包 %d 金"%[int(D.state(g).get("total",0)),g.gold],20,PAPER)
	pill("cash","把钱收进背包" if D.till(g) else "钱盒是空的",GOLD if D.till(g) else LINE,DARK,24)
	_card(509,120,730,651,PAPER,32,LINE,2)
	_text(549,163,309,"窗下小票",30,INK,false,true)
	_text(859,163,345,"点成交小票，标出拓印台",21,DIM,true)
	for j in 5:
		zones.erase("slip"+str(j))
		var k=index*5+j
		if k>=hist.size():
			if hist.is_empty():
				_text(554,347,646,"还没人经过。先挑几个盘子，摆上新鲜的。",25,INK,true)
				_text(554,411,646,"两次光顾后就是常客，愿意多花一点。",21,MOSS,true)
				_text(554,459,646,"当天前三位路过，剩下的货留到明天。",21,DIM,true)
			break
		var r=hist[k]
		var y=202+j*90
		_card(536,y,674,81,CREAM,16,LINE,1.3)
		face(int(r.who),546,y+6,70)
		_text(631,y+24,113,D.Names.name_of(int(r.who)),22,INK,false,true)
		_text(703,y+24,135,"第%d天  %02d:%02d"%[int(r.day),int(r.time)/60,int(r.time)%60],19,DIM)
		if Prints.real(r):
			zones["slip"+str(j)]=Rect2(536,y,674,81)
			_text(631,y+57,294,r.note,17,MOSS)
			_card(845,y+5,95,34,MOSS,10)
			_text(848,y+22,89,Prints.place(int(r.who))+"  ›",17,CREAM,true,true)
		else:_text(631,y+57,363,r.note,19,DIM)
		if r.item!="":icon(r.item,973,y+40,.76)
		_text(996,y+40,99,D.name(r.item) if r.item!="" else "没买",21,INK,true,true)
		_text(1093,y+40,107,"+%d 金"%int(r.gold) if r.item!="" else "—",21,CLAY,true,true)
	pill("prev","上一页",HONEY)
	pill("next","下一页",HONEY)
	_text(756,705,255,"%d / %d"%[index+1,maxi(1,(hist.size()+4)/5)],23,INK,true)

func _draw():
	if not live:return
	match mode:
		"edit":draw_editor()
		"watch":draw_watch()
		"book":draw_book()
		"confirm":
			_card(0,0,1280,800,Color("123533aa"),0)
			_card(119,234,1042,376,PAPER,30,LINE,3)
			_text(156,306,969,"还没收拾好，先走吗？",33,DARK,true,true)
			_text(156,383,969,"保存后才会把摆好的货从背包挪到小摊。",25,DIM,true)
			pill("cancel","接着摆")
			pill("discard","放弃改动")
			pill("commit","保存再走",MOSS,CREAM)
	if timer>0.:
		var y=354 if mode=="edit" else 334
		_card(32,y,651 if mode=="edit" else 451,56,DARK,22,GOLD,2)
		_text(46,y+28,618 if mode=="edit" else 419,tip,22,PAPER,true,true)
