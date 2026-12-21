extends "res://conversation_page.gd"
const S=preload("res://rain_score.gd")
const Camera=preload("res://rain_camera.gd")
const C=preload("res://rain_composer.gd")
const Paint=preload("res://rain_paper.gd")
const DEEP=Color("163f47")
const WHITE=Color("fff8e7")
const CYAN=Color("88e5dc")
const BROWN=Color("8f4329")
const GLASS=Color("123942ee")
const GOLD=Color("ffcb6a")
const TEAL=Color("116962")
const FOG=Color("daeeeb")
var lane
var audio
var camera
var studio
var mode=""
var i=-1
var time=0.
var age=0.
var notes=[]
var reply=[]
var phase=-1
var delay=0.
var glow=[0.,0.,0.,0.,0.]
var current=-1
var echo=true
var help=false
var tag=""
var note_time=0.
var wrong=-1
var found={}
var mouth=""
var pending=false
var preview=-1
var demo_phase=-1
var demo_timer=0.
var tapped={}
var previous=-1
var suspended=false
var paint=Paint.new()

func start(book,index):
	b=book
	g=b.game
	lane=g.bay.rain
	audio=lane.audio
	size=Vector2(1280,800)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	i=index
	if i<0:page("guide")
	else:
		camera=Camera.new()
		camera.start(g,i)
		if i==3:
			studio=C.new()
			studio.start(g)
			page("edit")
		else:
			notes=S.phrase(g,i)
			mouth=S.ROWS[i]
			if i==2 and S.duet(g):mouth="上回麦芽拿茶杯试了好几个音。雨点落在这只碗里，她说，就是它。"
			if S.earned(g,i):mouth="雨换了个调。再试一回，听听比上次多出来的那一声。"
			page("stand")

func notify_player(s,t=2.):
	tag=s
	note_time=t

func _notification(what):
	super._notification(what)
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		suspended=true
		tapped.clear()
		preview=-1
		if studio:studio.cancel()
		if mode=="echo" and echo:phase=-1
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN:
		suspended=false
		if mode=="echo" and echo:listen()

func _exit_tree():
	if live and lane:
		lane.read=false
		if camera:camera.finish()

func leave(dest=-1):
	if not live:return
	if studio:studio.cancel()
	if camera:camera.finish()
	lane.read=false
	dispose()
	b.active=null
	b.close()
	if dest>=0:lane.route(g.bay,dest)

func back():
	match mode:
		"echo":page("stand")
		"confirm":page("edit")
		"edit":
			if studio.dirty():
				studio.playing=false
				page("confirm")
			else:leave()
		_:leave()

func page(m):
	mode=m
	tag=""
	note_time=0.
	finger=-2
	tapped.clear()
	pressed=""
	age=0.
	current=-1
	wrong=-1
	preview=-1
	zones={"close":Rect2(1112,27,138,68)}
	match m:
		"guide":
			for j in 3:
				zones["road"+str(j)]=Rect2(109+360*j,224,340,348)
				zones["hear"+str(j)]=Rect2(109+360*j,579,340,67)
			zones.home=Rect2(751,676,417,73)
		"stand":
			zones.start=Rect2(833,590,337,85)
			zones.try_it=Rect2(160,274,498,289)
		"echo":
			zones.replay=Rect2(719,424,230,65)
			zones.hint=Rect2(963,424,219,65)
			for j in 5:zones["key"+str(j)]=Rect2(81+j*226,569,213,162)
		"found":
			zones.map=Rect2(795,620,236,76)
			zones.leave=Rect2(1045,620,149,76)
		"retry":zones.retry=Rect2(794,592,380,74)
		"edit":studio.buttons(self)
		"confirm":
			zones.resume=Rect2(189,477,262,79)
			zones.discard=Rect2(465,477,276,79)
			zones.save_exit=Rect2(755,477,337,79)
	queue_redraw()

func act(key):
	if not live or key=="" or not zones.has(key):return
	if key=="close":
		back()
		return
	if key.begins_with("road"):
		var j=int(key.right(1))
		if not S.available(g,j):
			notify_player("下一场雨在第 %d 天。谱子在家，今天也能听。"%(g.day+posmod(4-g.day,5)))
		else:leave(j)
	elif key.begins_with("hear"):
		var j=int(key.right(1))
		if not S.earned(g,j):notify_player("先去"+S.LAND[j]+"听一回，回来就能重听。")
		elif preview==j:preview=-1
		else:
			preview=j
			demo_phase=0
			demo_timer=0.
	elif mode=="edit":
		studio.act(self,key)
	else:
		match key:
			"home":
				if S.count(g)==0:notify_player("先收一段雨声，再回农舍编曲。")
				else:leave(3)
			"try_it":
				audio.tap(i,posmod(previous+1,5))
				previous=posmod(previous+1,5)
				camera.ping(i)
			"start":
				help=false
				listen()
			"replay":listen()
			"hint":
				help=not help
				note_time=0.
				wrong=-1
			"map":
				leave()
				lane.open(g.bay)
			"leave":leave()
			"retry":complete()
			"resume":page("edit")
			"discard":leave()
			"save_exit":
				if studio.save(self):leave()
				else:page("edit");notify_player("还没保存。谱子里至少留一个音，再试一次。")

func listen():
	page("echo")
	reply=[]
	echo=true
	phase=0
	delay=.49
	for j in 5:glow[j]=0.

func hit_key(n):
	if n<0 or n>=5 or mode!="echo":return
	if echo or pending:return
	play_note(n)
	if n==notes[reply.size()]:
		wrong=-1
		reply.append(n)
		tag=""
		note_time=0.
		if reply.size()==notes.size():
			pending=true
			delay=.43
	else:
		wrong=n
		notify_player("刚才那几声都在，从这一拍接着来。",1.59)

func play_note(n):
	current=n
	glow[n]=1.
	camera.ping(i)
	audio.tap(i,n)

func complete():
	pending=false
	found=S.collect(g,i,reply)
	if found.is_empty():
		page("retry")
		return
	page("found")

func _input(e):
	if not live or suspended:return
	if mode=="edit" and studio.input(self,e):return
	if mode=="echo" and (e is InputEventKey or e is InputEventMouseButton or e is InputEventScreenTouch):
		if e is InputEventKey:
			if e.keycode>=KEY_1 and e.keycode<=KEY_5:
				get_viewport().set_input_as_handled()
				if e.pressed and not e.echo:hit_key(e.keycode-KEY_1)
				return
		elif e.device!=InputEvent.DEVICE_ID_EMULATION:
			var id=e.index if e is InputEventScreenTouch else -1
			var at=get_global_transform_with_canvas().affine_inverse()*e.position
			var k=hit(at)
			if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
			if e.pressed and k.begins_with("key") and finger==-2:
				get_viewport().set_input_as_handled()
				tapped[id]=true
				hit_key(int(k.right(1)))
				return
			elif not e.pressed and tapped.has(id):
				get_viewport().set_input_as_handled()
				tapped.erase(id)
				return
	if pending:
		get_viewport().set_input_as_handled()
		return
	super._input(e)

func _process(dt):
	if not live or suspended:return
	dt=minf(dt,.125)
	time+=dt
	age+=dt
	note_time-=dt
	if camera:camera.step(dt)
	for j in 5:glow[j]=maxf(0.,glow[j]-dt*1.97)
	if mode=="echo":
		delay-=dt
		if pending and delay<=0.:complete()
		elif echo and phase>=0 and delay<=0.:
			if phase<notes.size():
				play_note(notes[phase])
				phase+=1
				var step=(S.beat(i,phase)-S.beat(i,phase-1)) if phase<notes.size() else 2
				delay+=step*.452
			else:
				echo=false
				current=-1
				tapped.clear()
	elif mode=="guide" and preview>=0:
		demo_timer-=dt
		if demo_timer<=0.:
			if demo_phase>=S.MUSIC[preview].size():preview=-1
			else:
				audio.tap(preview,S.MUSIC[preview][demo_phase])
				demo_phase+=1
				demo_timer+=.32*(S.beat(preview,demo_phase)-S.beat(preview,demo_phase-1))
	elif mode=="edit":studio.step(self,dt)
	queue_redraw()

func button(k,title,accent=false,px=23,active=true):
	var r=zones[k]
	var p=r.position
	var w=r.size.x
	var h=r.size.y-5
	var fill=(TEAL if accent else WHITE) if active else Color("dfdbc7")
	var line=Color("073f3e") if accent and active else Color("bfa16e")
	var ink=(WHITE if accent else DEEP) if active else Color("706253")
	_card(p.x,p.y+5,w,h,line,21)
	var y=p.y+(4 if pressed==k else 0)
	_card(p.x,y,w,h,fill,21,Color("ffffff7a"),2)
	_text(p.x+9,y+h*.491,w-18,title,px,ink,true,true)

func banner(x,y,w,title,color=GLASS,px=22):
	_card(x,y,w,56,color,26)
	_text(x+9,y+27,w-18,title,px,WHITE,true,true)

func _draw():
	if not live:return
	paint.draw(self)
