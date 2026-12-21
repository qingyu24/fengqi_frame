extends "res://conversation_page.gd"
const L=preload("res://lunch.gd")
const N=preload("res://shared_notes.gd")
const Stage=preload("res://lunch_stage.gd")
const PAPER=Color("fff7e2")
const SAGE=Color("246654")
const PINE=Color("113d37")
const RED=Color("a83e28")
const RUSSET=Color("834325")
const HONEY=Color("ffc862")
const TINT=[Color("c98c44"),Color("c85050"),Color("c4512e"),Color("f5ac42"),Color("6a932f")]
const DARK=Color("103b37ec")
const CUT=Rect2(296,88,688,604)
var town
var layer_3d
var stage
var small=false
var phase=""
var k=-1
var food=0
var pair=[]
var style=0
var patch=-1
var puzzle={}
var measure={}
var result={}
var flipped=false
var normal=Vector2.RIGHT
var h=0.
var top=0.
var spread=0.
var serve=0.
var speaker=-1
var mood="wait"
var seated=false
var clock=0.
var age=0.
var message=""
var ttl=0.
var first=Vector2.INF
var last=Vector2.INF
var guide=false
var traced=false
var valid=false
var cue=0
var line_no=0
var snapshots=[]
var memory=-1
var now={}
var current_cut=""

func start(book):
	b=book
	g=b.game
	town=g.bay.lunch
	k=L.ticket(g)
	if k<0:k=L.main_key(g)
	small=g.compact or g.light_mode
	size=Vector2(1280,800)
	pair=L.people(g,k)
	patch=int(L.data(g).get("patch",-1))
	if k in [56,57]:patch=k-56
	snapshots=L.data(g).get("album",{}).keys()
	snapshots.sort_custom(func(a,c):return L.report(g,a).day>L.report(g,c).day)
	var record=L.data(g).get("receipt",{})
	if L.paid(g):
		result=record
		_load_recipe(record)
	else:
		food=1 if L.enough(g,1) else 0
		puzzle=L.recipe(g.day,k,int(L.data(g).get("meals",0)),food)
		style=int(L.data(g).get("style",puzzle.style))
	layer_3d=SubViewport.new()
	layer_3d.size=Vector2i(896,560) if small else Vector2i(1280,800)
	layer_3d.msaa_3d=Viewport.MSAA_DISABLED if small else Viewport.MSAA_2X
	layer_3d.world_3d=World3D.new()
	layer_3d.gui_disable_input=true
	layer_3d.handle_input_locally=false
	add_child(layer_3d)
	stage=Stage.new()
	layer_3d.add_child(stage)
	seated=L.paid(g) or town.arriving(g.bay)>=.999
	stage.start(self)
	if L.paid(g):
		stage.halve()
		serve=1.
		show_page("after")
	else:
		show_page("menu")
		if L.ticket(g)>=0 and town.group.is_empty():inform(L.busy(g,k),10.)

func _load_recipe(rec):
	food=int(rec.f)
	style=int(rec.style)
	normal=Vector2.from_angle(rec.angle)
	h=float(rec.offset)
	flipped=rec.flip
	puzzle=L.recipe(int(rec.day),k,int(rec.meals),food)
	measure=L.measure(puzzle.bits,normal,h,flipped)

func recall(index):
	if memory<0:
		now={"k":k,"pair":pair,"seated":seated,"patch":patch,"puzzle":puzzle,"food":food,"style":style,"result":result}
	memory=posmod(index,snapshots.size())
	k=int(snapshots[memory])
	result=L.report(g,k)
	pair=[int(result.guests[0]),int(result.guests[1])]
	patch=int(result.get("patch",-1))
	seated=true
	_load_recipe(result)
	stage.update_table()
	stage.halve()
	top=1.
	spread=1.
	serve=0.
	show_page("memory")

func today():
	memory=-1
	k=now.k
	pair=now.pair
	patch=now.patch
	seated=now.seated
	puzzle=now.puzzle
	food=now.food
	style=now.style
	result=now.result
	stage.update_table()
	now={}
	if L.paid(g):
		_load_recipe(result)
		stage.halve()
		serve=1.
		show_page("after")
	else:
		serve=0.
		spread=0.
		flipped=false
		measure={}
		show_page("menu")

func _notification(what):
	super._notification(what)
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		first=Vector2.INF
		guide=false
		valid=false

func leave():
	if not live:return
	dispose()
	layer_3d.render_target_update_mode=SubViewport.UPDATE_DISABLED
	town.refresh(g.bay)
	b.active=null
	b.close()

func back():
	match phase:
		"memory":today()
		"cut":show_page("menu")
		"split":recut()
		"cancel":show_page("menu")
		"toast","chew","speak":show_page("after")
		_:leave()

func inform(s,seconds=2.8):
	message=s
	ttl=seconds

func show_page(next):
	if next=="after" and memory>=0:
		next="memory"
		serve=0.
	phase=next
	age=0.
	guide=false
	traced=false
	first=Vector2.INF
	message=""
	ttl=0.
	mood="wait"
	speaker=-1
	pressed=""
	finger=-2
	zones={"leave":Rect2(1105,29,140,65)}
	if next in ["menu","after"] and not snapshots.is_empty():
		zones.memory=Rect2(335,29,193,65)
	match next:
		"memory":
			if snapshots.size()>1:
				zones.prev=Rect2(40,698,230,72)
				zones.forward=Rect2(287,698,230,72)
			zones.review=Rect2(541,698,395,72)
			zones.today=Rect2(952,698,287,72)
		"menu":
			for n in 5:zones["dish"+str(n)]=Rect2(75+n*157,608,145,71)
			zones.cloth=Rect2(869,608,330,71)
			zones.go=Rect2(856,696,343,70)
			if L.ticket(g)>=0:zones.stop=Rect2(903,29,184,65)
		"cancel":
			zones.stop_yes=Rect2(685,654,420,78)
			zones.resume=Rect2(175,654,420,78)
		"cut","split":
			zones.menu=Rect2(33,697,212,74)
			if next=="cut":
				zones.hint=Rect2(1029,697,218,74)
			else:
				zones.again=Rect2(266,697,216,74)
				zones.swap=Rect2(502,697,214,74)
				zones.serve=Rect2(741,697,506,74)
		"toast":
			cue=0
			zones.skip=Rect2(885,701,350,70)
		"chew":
			mood="eat"
			cue=0
			zones.skip=Rect2(913,701,322,70)
		"speak":
			speaker=line_no
			mood="chat"
			zones.next=Rect2(897,663,268,73)
		"after":
			mood="joy"
			zones.again_watch=Rect2(102,667,277,76)
			zones.book=Rect2(402,667,324,76)
			zones.end=Rect2(749,667,428,76)
	queue_redraw()

func recut():
	stage.whole()
	measure={}
	flipped=false
	guide=false
	valid=false
	spread=0.
	show_page("cut")

func invite():
	var why=L.busy(g,k)
	if why!="":
		inform(why)
		return false
	if L.ticket(g)==k:return true
	if not L.reserve(g,k):
		inform("没能记下邀约，食材还在。")
		return false
	town.refresh(g.bay)
	return true

func act(key):
	if not live or not zones.has(key):return
	if key.begins_with("dish"):
		var n=int(key.right(1))
		if n==food:return
		food=n
		puzzle=L.recipe(g.day,k,int(L.data(g).get("meals",0)),food)
		stage.update_table()
		if food>0 and L.Kitchen.sale(g,L.FOOD[food])<1:inform("可用的"+L.NAMES[food]+"不够，选杏仁也好吃。")
		else:ttl=0.
		return
	match key:
		"memory":recall(0)
		"prev":recall(memory-1)
		"forward":recall(memory+1)
		"review":show_page("toast")
		"today":today()
		"leave","end":leave()
		"book":
			leave()
			b.open_notes(pair[1],k)
		"stop":show_page("cancel")
		"resume":show_page("menu")
		"stop_yes":
			if not L.cancel(g):inform("没能保存，约定还在。");return
			leave()
			g.say("今天先不约了，大家各自回去忙。")
		"cloth":
			style=(style+1)%3
			stage.update_table()
		"go":
			if not L.enough(g,food):
				if not L.first(g) and L.Kitchen.sale(g,"bread")==0:inform("还缺一个热面包。去杂货铺看看，或在小灶烤一个。")
				else:inform("食材不够。订菜和厨房预留会保留。")
				return
			if invite():recut()
		"menu":
			stage.whole()
			measure={}
			spread=0.
			flipped=false
			show_page("menu")
		"hint":
			if guide:
				guide=false
				measure={}
			else:
				guide=true
				normal=puzzle.axis
				h=puzzle.offset
				_hint()
		"again":recut()
		"swap":
			if age<.34:return
			flipped=not flipped
			measure=L.measure(puzzle.bits,normal,h,flipped)
			age=0.
			g.sounds.play("glass_sea",-18.,1.15)
		"serve":
			if not seated:inform("给他们一点时间，已经在路上了。");return
			if age<.34:return
			result=L.serve(g,k,food,style,normal,h,flipped)
			if result.is_empty():inform("没能开饭，请检查材料和存档。东西都留着。");return
			if str(k) not in snapshots:snapshots.push_front(str(k))
			town.refresh(g.bay)
			g.sounds.play("glass_sun",-15.,.93)
			show_page("toast")
		"skip":dialogue(0)
		"next":
			if line_no==0:dialogue(1)
			else:show_page("after")
		"again_watch":show_page("chew")

func dialogue(idx):
	line_no=idx
	serve=1.
	show_page("speak")
	g.sounds.play("plucked",-17.,.9+.23*idx)

# A failed stroke never changes inventory or the mesh. A new stroke
# can be made from either side of the board. Keep the left serving stable.
func _hint():
	measure=L.measure(puzzle.bits,normal,h,flipped)
	valid=false
	inform("从一个圆点划到另一个，沿虚线试试。",3.3)

func begin(at):
	traced=guide
	guide=false
	flipped=false
	current_cut=""
	measure={}
	valid=false
	ttl=0.
	first=stage.local(at)
	last=first

func aim(at):
	last=stage.local(at)
	var along=last-first
	valid=false
	if along.length()<.21:
		measure={}
		current_cut="再划长一点"
		return
	normal=Vector2(along.y,-along.x).normalized()
	if normal.x<0 or (is_zero_approx(normal.x) and normal.y<0):normal=-normal
	h=normal.dot(first)
	measure=L.measure(puzzle.bits,normal,h)
	if absf(h)>L.LIMIT:current_cut="靠中间一点，两边都要有面包"
	elif not measure.clean:current_cut="切线碰到了配料，挪开一点"
	elif measure.count in [0,7]:current_cut="给两边都留点配料"
	elif along.length()<.65:current_cut="再划长一点"
	else:
		valid=true
		current_cut="松手看看，开饭前都能重切"

func _input(e):
	if not live:return
	if phase=="cut" and (e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouseButton or e is InputEventMouseMotion):
		if e.device==InputEvent.DEVICE_ID_EMULATION:return
		if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
		var id=e.index if e is InputEventScreenTouch or e is InputEventScreenDrag else -1
		var at=get_global_transform_with_canvas().affine_inverse()*e.position
		if e is InputEventMouseMotion or e is InputEventScreenDrag:
			if first.is_finite() and finger==id:
				aim(at)
				get_viewport().set_input_as_handled()
			return
		if e.pressed and finger==-2 and CUT.has_point(at) and top>.995:
			get_viewport().set_input_as_handled()
			finger=id
			begin(at)
			return
		if not e.pressed and finger==id and first.is_finite():
			get_viewport().set_input_as_handled()
			finger=-2
			if not e.canceled:aim(at)
			first=Vector2.INF
			if e.canceled or not valid:
				if not e.canceled:inform(current_cut)
				measure={}
				valid=false
				return
			stage.halve()
			g.sounds.play("hoe",-17.,1.57)
			g.sounds.play("seed",-17.,.96)
			show_page("split")
			return
	super._input(e)

func _process(dt):
	if not live:return
	dt=minf(.1,dt)
	clock+=dt
	age+=dt
	ttl-=dt
	var cutting=phase in ["cut","split","memory"]
	if not seated and L.ticket(g)>=0 and not town.group.is_empty():
		town.cook_time(g.bay,dt)
		if town.arriving(g.bay)>=.999:
			seated=true
			g.sounds.play("ding",-18.,.82)
	top=move_toward(top,1. if cutting else 0.,dt*1.52)
	spread=move_toward(spread,1. if phase in ["split","toast","chew","speak","after","memory"] else 0.,dt*3.1)
	if phase=="toast":
		serve=smoothstep(.04,1.22,age)
		if age>1.37:show_page("chew")
	if phase=="chew":
		if cue<2 and age>1.12+cue*.88:
			g.sounds.play("seed",-18.,.81+cue*.28)
			g.sounds.play("hoe",-23.,1.35+cue*.16)
			cue+=1
		if age>5.32:dialogue(0)
	stage.pose(dt,smoothstep(0.,1.,top),smoothstep(0.,1.,spread),serve)
	queue_redraw()

func _words():
	if k==54:
		return "刚才面包皮咔嚓响了一声。我还在等你那只手落下来。" if line_no==0 else "我在等你吃完呀。刚才差一点，你就把手拍进茶杯里了。"
	if k==55:
		return "你收住那半拍的时候，连隔壁炉子的铃都听得见。" if line_no==0 else "我记住啦。下回等铃响过，就一起去找哥哥吃面包。"
	if k in [56,57]:
		if line_no==0:
			if k==56:return "我刚才又想去添柴。围裙一响，才想起先把这口咽了。"
			return "以前总把第一块掰给别人。边上这圈最焦的，今天让我先挑了。"
		if k==56:return "纸包我再折一个，给他装明天的。听见沙沙响就得回来吃饭。"
		return "你慢点儿。你看，围裙上这只蓝口袋，我照着你的手缝的。"
	return L.GRATITUDE[pair[line_no]]

func _button(key,label,primary=false,enabled=true,px=23):
	var r=zones[key]
	var x=r.position.x
	var y=r.position.y+(4 if pressed==key else 0)
	var w=r.size.x
	var hgt=r.size.y-5
	var fill=(SAGE if primary else PAPER) if enabled else Color("e0d8bb")
	var ink=(PALE if primary else PINE) if enabled else Color("756c52")
	_card(x,r.position.y+5,w,hgt,PINE if primary and enabled else Color("c8a46a"),26)
	_card(x,y,w,hgt,fill,26,Color("ffffff82"),2)
	_text(x+9,y+hgt*.49,w-18,label,px,ink,true,true)

func _ribbon(x,y,w,text,color=DARK):
	_card(x,y,w,54,color,23)
	_text(x+9,y+26,w-18,text,22,PALE,true,true)

func _sheet(y1):
	_card(43,y1+7,1194,801-y1,Color("33211643"),45)
	_card(43,y1,1194,828-y1,PAPER,42,Color("fffdf6"),5)
	_card(57,y1+12,1166,822-y1,Color.TRANSPARENT,35,Color("edd7aa"),2)

func _title():
	var label=("今日留影" if phase=="after" else "街角餐桌") if phase not in ["cut","split"] else L.NAMES[food]+"面包"
	_card(33,28,285,65,DARK,30)
	_dot(72,60,20,HONEY)
	_dot(66,56,8,Color("9b5029"))
	_dot(78,56,8,Color("9b5029"))
	_dot(72,64,8,Color("9b5029"))
	_text(101,60,193,label,25,PAPER,false,true)
	_button("leave","收起    ×")
	if zones.has("memory") and ttl<=0.:_button("memory","桌边小记")
	if phase=="menu" and zones.has("stop"):_button("stop","取消邀约")
	if ttl>0.:_ribbon(329,30,565,message,RED)
	elif not seated and L.ticket(g)>=0 and not town.group.is_empty():
		var progress=town.arriving(g.bay)
		_ribbon(535,30,357,"正在赶来   ·   %d%%"%roundi(progress*100.))
		if progress>.002:_card(558,73,310*progress,6,HONEY,3)

func _menu():
	_sheet(514)
	var names=N.name_of(pair[0])+"  和  "+N.name_of(pair[1])
	_text(86,565,460,names,32,PINE,false,true)
	_text(545,564,646,"第一炉何满请客。挑一份配料，再分给他们。" if L.first(g) else "你的面包，他们的故事。挑一份配料吧。",23,RUSSET,false,true)
	for n in 5:
		var key="dish"+str(n)
		var r=zones[key]
		var down=pressed==key
		var bg=SAGE if n==food else Color("efe1be")
		var x=r.position.x
		var y=r.position.y+(3 if down else 0)
		_card(x,y,r.size.x,64,bg,23)
		_dot(x+24,y+32,10,TINT[n])
		var stock="" if n==0 else " "+str(L.Kitchen.sale(g,L.FOOD[n]))
		_text(x+38,y+31,96,L.NAMES[n]+stock,22,PALE if n==food else PINE,true,true)
	_button("cloth","换桌布   ·   "+L.CLOTH[style],false)
	_text(83,728,750,L.bill(g,food)+"     开饭时再扣",23,RED if not L.enough(g,food) else PINE,false,true)
	_button("go","试着切一刀" if L.ticket(g)==k else "约他们来吃饭",true,L.enough(g,food))

func _request(i):
	var x=28 if i==0 else 953
	var y=246
	var who=pair[i]
	var has=not measure.is_empty()
	var passed=has and (absf(measure.part-puzzle.size)<=.087 if i==0 else 7-measure.count==int(7-puzzle.want))
	var bg=Color("e4f6dc") if passed else PAPER
	_card(x,y+7,299,200,Color("2018054a"),33)
	_card(x,y,299,200,bg,33,PALE,4)
	_card(x+49,y-26,201,55,SAGE if passed else DARK,26)
	_text(x+57,y,185,N.name_of(who)+("    ✓" if passed else ""),24,PALE,true,true)
	_text(x+10,y+70,279,L.request(puzzle)[i],26,INK,true,true)
	draw_dashed_line(Vector2(x+30,y+109),Vector2(x+269,y+109),Color("d6b688"),2.,7.)
	if has:
		var fraction=roundi(measure.part*100.)
		var n=measure.count
		if i==1:
			fraction=100-fraction
			n=7-n
		_text(x+7,y+152,285,"%d%%   ·   %d 片"%[fraction,n],24,SAGE if passed else RUSSET,true,true)
	else:_text(x+13,y+152,273,"左盘" if i==0 else "右盘",23,RUSSET,true,true)

func _cut():
	for i in 2:_request(i)
	if first.is_finite() and traced:
		var v=puzzle.axis
		var a=v*puzzle.offset
		var d=v.orthogonal()*sqrt(1.096-puzzle.offset*puzzle.offset)
		draw_dashed_line(stage.screen(a+d),stage.screen(a-d),Color("fff8d8ce"),4.,10.,true,true)
	if first.is_finite() or guide:
		if not measure.is_empty() and absf(h)<1.04:
			var extent=sqrt(maxf(0.,1.096-h*h))
			var p=stage.screen(normal*h+normal.orthogonal()*extent)
			var q=stage.screen(normal*h-normal.orthogonal()*extent)
			var color=Color("fff7cd") if guide else (Color("d6ffd0") if valid else Color("ff9874"))
			draw_line(p,q,Color("4c3325"),10,true)
			draw_dashed_line(p,q,color,5.,13.,true,true)
			_dot(p.x,p.y,12,color)
			_dot(q.x,q.y,12,color)
		if first.is_finite():
			var tip=stage.screen(last)
			_dot(tip.x,tip.y,9,Color("fff5e7"))
	_button("menu","换配料")
	if phase=="cut":
		var line="在面包上划一刀    ·    沿配料之间的空隙划"
		if first.is_finite() and current_cut!="":line=current_cut
		elif guide:line="在虚线两端之间划一刀。松手就能试切。"
		_ribbon(273,706,734,line)
		_button("hint","收起参考线" if guide else "看参考线")
	else:
		_button("again","重新切")
		_button("swap","交换两盘")
		_button("serve","开饭    ·    "+L.bill(g,food) if seated else "等他们到齐",true,seated,23)
		if ttl<=0. and seated:
			var rating=L.score(measure,puzzle)
			_ribbon(426,35,428,["两人都愿意分着吃","有一份合了心意","两份都刚刚好"][rating],SAGE if rating==2 else DARK)

func _talk():
	_sheet(571)
	_ribbon(105,546,207,N.name_of(pair[line_no]),SAGE)
	_text(104,647,1059,_words(),28,INK,false,true)
	_button("next","听听"+N.name_of(pair[1]) if line_no==0 else ("回到小记" if memory>=0 else "收好这一页"),true,true,22)

func _memory():
	for i in 2:_request(i)
	var sign="第 %d 天    ·    %s面包    ·    %d / %d"%[int(result.day),L.NAMES[food],memory+1,snapshots.size()]
	_ribbon(366,28,548,sign)
	if zones.has("prev"):
		_button("prev","上一页")
		_button("forward","下一页")
	else:_ribbon(42,701,453,"每一页留住最合口味的一餐")
	_button("review","再听那天的话",true)
	_button("today","回到今天")

func _receipt():
	_sheet(516)
	var grade=int(result.grade)
	var costs="  ·  邮票 +%d"%int(result.stamps) if result.stamps>0 else ""
	_text(103,562,590,["两人分着吃完了","一块正合心意","刚好是两个人喜欢的"][grade],30,PINE,false,true)
	var names=[]
	for i in 2:
		names.append(N.name_of(pair[i])+(" +1" if result.gain[i]>0 else " 已满"))
	_text(672,563,485,"交情   "+"   ".join(names)+costs,22,RUSSET,true,true)
	var message_line="明天翻开剪贴簿，选一页听全的故事，再邀两位街坊。"
	if k in [56,57]:message_line="何满的围裙多了"+("一个会响的纸包口袋" if k==56 else "一只蓝花口袋")+"。明天还可以约别的街坊。"
	_text(105,616,1058,message_line,23,INK,false,true)
	_button("again_watch","再看一遍")
	_button("book","翻开剪贴簿")
	_button("end","回到烤炉街",true)

func _draw():
	if not live or not stage:return
	draw_texture_rect(layer_3d.get_texture(),Rect2(0,0,1280,800),false)
	_title()
	match phase:
		"memory":_memory()
		"menu":_menu()
		"cancel":
			_sheet(528)
			_text(98,590,1060,"请他们先回去忙？没有用掉的面包和配料都留在背包里。",25,INK,true,true)
			_button("resume","继续准备",true)
			_button("stop_yes","取消今天的邀约")
		"cut","split":_cut()
		"toast","chew":
			if phase=="chew":_ribbon(50,703,477,"趁热吃    ·    "+L.NAMES[food]+"面包")
			_button("skip","听听他们怎么说")
		"speak":_talk()
		"after":_receipt()
