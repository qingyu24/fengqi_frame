extends RefCounted
const S=preload("res://rain_score.gd")
const KEY=Rect2(199,406,1012,252)
const IVORY=Color("fffae7")
const SIDE=Color("5e705e")
const GLASS=Color("0b303ce9")
const GOLD=Color("ffcb6a")
var notes=[]
var baseline=[]
var undo=[]
var tempo=1
var chime=true
var listen=true
var answer={}
var outro=false
var playing=false
var col=-1
var delay=0.
var grabbed=-1
var start_pos=Vector2.ZERO
var down=-2
var pre_pitch=2
var pitch=2
var moved=false
var last=[1,0,3]
var state=[0.,0.,0.]
var committed=false
var erase=false
var crossed=false
var pending=[]
var touched=[]
var g

func start(game):
	g=game
	tempo=S.speed(g)
	chime=S.data(g).get("chime",true)
	notes=S.current(g)
	answer=S.response(g)
	listen=S.data(g).get("listen",true)
	committed=not S.stored(g).is_empty() and S.data(g).get("used",0)==S.flags(g)
	baseline=[notes.duplicate(),tempo,chime,listen]

func buttons(v):
	v.zones.undo=Rect2(389,27,151,68)
	v.zones.seed=Rect2(551,27,158,68)
	v.zones.erase=Rect2(719,27,150,68)
	v.zones.chime=Rect2(878,27,221,68)
	v.zones.play=Rect2(64,682,232,81)
	v.zones.tempo=Rect2(311,682,197,81)
	if not answer.is_empty():v.zones.listen=Rect2(526,682,349,81)
	v.zones.save=Rect2(895,682,311,81)
	for i in 3:
		v.zones["jam"+str(i)]=Rect2(63,412+i*84,121,73)
		v.zones["knock"+str(i)]=Rect2(157+i*340,113,287,190)

func dirty():
	return baseline!=[notes,tempo,chime,listen]

func cancel():
	if grabbed>=0 and not pending.is_empty():notes=pending.duplicate()
	release()

func release():
	grabbed=-1
	down=-2
	pending=[]
	touched=[]

func remember(a):
	if not undo.is_empty() and undo.back()==a:return
	undo.append(a.duplicate())
	if undo.size()>32:undo.pop_front()

func ring(v,i,k,accent=1.):
	state[i]=1.
	v.camera.ping(i,accent)
	v.audio.tap(i,k,accent)

func step(v,dt):
	for i in 3:state[i]=maxf(0.,state[i]-dt*2.8)
	if not playing:return
	delay-=dt
	if delay>0.:return
	if col==7:outro=not outro and listen and not answer.is_empty()
	col=(col+1)%8
	delay+=S.TEMPO[tempo]
	if outro:
		var n=int(answer.notes[col])
		if n>=0:ring(v,int(answer.track),n)
		return
	for i in 3:
		var n=notes[i*8+col]
		if n>=0:ring(v,i,n,.97 if col in [0,4] else .8)

func save(v):
	if not S.save(g,notes,tempo,chime,listen):
		v.notify_player("至少留一个音，检查存档空间后再试。")
		return false
	committed=true
	baseline=[notes.duplicate(),tempo,chime,listen]
	v.notify_player("挂好了。下次走近家门，能听见这八拍。" if chime else "谱子收好了。想听的时候再来敲。",3.3)
	return true

func act(v,key):
	if key.begins_with("jam") or key.begins_with("knock"):
		var i=int(key.right(1))
		if not S.earned(g,i):v.notify_player("下雨时，到"+S.LAND[i]+"收这段声音。");return
		ring(v,i,last[i])
		return
	match key:
		"play":
			playing=not playing
			col=-1
			outro=false
			delay=0.
		"listen":
			listen=not listen
			outro=false
		"tempo":tempo=(tempo+1)%3
		"chime":chime=not chime
		"undo":
			if undo.is_empty():v.notify_player("这次没有可以撤销的改动。")
			else:notes=undo.pop_back()
		"erase":
			if notes!=S.blank():
				remember(notes)
				notes=S.blank()
		"seed":
			var song=S.example(g)
			if song!=notes:
				remember(notes)
				notes=song
		"save":
			if not dirty() and committed:v.leave()
			else:save(v)

func point(p):
	if not KEY.has_point(p):return -1
	var q=(p-KEY.position)/KEY.size
	return int(q.y*3)*8+int(q.x*8)

func change(v,p):
	var row=grabbed/8
	var i=point(p)
	var delta=p.y-start_pos.y
	if not crossed and absf(delta)>=17.:moved=true
	if not moved and i>=0 and i/8==row and i!=grabbed:
		for target in range(mini(i,grabbed),maxi(i,grabbed)+1):
			if target in touched:continue
			touched.append(target)
			crossed=true
			notes[target]=-1 if erase else pitch
			if target==i and not erase:ring(v,row,pitch,.81)
	elif moved:
		var now=clampi(pre_pitch-roundi(delta/31.),0,4)
		if now!=pitch:ring(v,row,now)
		pitch=now
		notes[grabbed]=pitch

func input(v,e):
	if e is InputEventKey:
		if e.keycode==KEY_SPACE:
			v.get_viewport().set_input_as_handled()
			if e.pressed and not e.echo:act(v,"play")
			return true
		if e.keycode==KEY_ESCAPE and grabbed>=0:
			if e.pressed:cancel()
			v.get_viewport().set_input_as_handled()
			return true
		return false
	if not (e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventScreenDrag or e is InputEventMouseMotion):return false
	if e.device==InputEvent.DEVICE_ID_EMULATION:return true
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return false
	var id=e.index if e is InputEventScreenTouch or e is InputEventScreenDrag else -1
	var p=v.get_global_transform_with_canvas().affine_inverse()*e.position
	if e is InputEventScreenDrag or e is InputEventMouseMotion:
		if down!=id or grabbed<0:return false
		change(v,p)
	elif e.pressed:
		if down!=-2:return true
		var k=point(p)
		if k<0 or v.finger!=-2:return false
		if not S.earned(g,k/8):
			v.notify_player("先到"+S.LAND[k/8]+"听雨。其余谱子会留着。")
			v.get_viewport().set_input_as_handled()
			return true
		v.note_time=0.
		down=id
		grabbed=k
		start_pos=p
		pending=notes.duplicate()
		erase=notes[k]>=0
		pre_pitch=notes[k] if erase else last[k/8]
		pitch=pre_pitch
		moved=false
		crossed=false
		notes[k]=pre_pitch
		touched=[k]
		ring(v,k/8,pre_pitch,.8)
	elif down==id and grabbed>=0:
		if e.canceled:cancel()
		else:
			change(v,p)
			if erase and not moved:notes[grabbed]=-1
			last[grabbed/8]=pitch
			if pending!=notes:remember(pending)
			release()
	else:return false
	v.get_viewport().set_input_as_handled()
	return true

func draw(v):
	v.banner(34,30,341,"窗前雨谱    ·    八拍",GLASS,24)
	v.button("undo","撤销",false,22,not undo.is_empty())
	v.button("seed","原谱")
	v.button("erase","清空")
	v.button("chime","门前自动听" if chime else "门前静音",chime,21)
	v._card(30,319,1220,470,GLASS,34,Color("e4ffe45c"),2)
	var tip="点格子写音，再点擦掉。上下拖调音，横划能连写。"
	if outro:tip="街坊回声   ·   "+str(answer.name)+"    /    "+str(col+1)+" 拍"
	if grabbed>=0:tip="正在编第 %d 拍    ·    %s    ·    %s"%[grabbed%8+1,S.NAMES[grabbed/8],S.PITCH[pitch]]
	v._text(74,365,878,tip,24,IVORY,false,true)
	v._text(945,365,250,"有改动" if dirty() else ("已保存" if committed else "试奏中"),22,GOLD,true)
	var dx=KEY.size.x/8.
	for j in 3:
		var y=KEY.position.y+j*84
		var fill=Color(S.COLORS[j])
		var bright=S.earned(g,j)
		v._card(63,y+5,121,73,fill.lerp(IVORY,state[j]*.55) if bright else Color("4f6767"),18)
		v._text(64,y+42,120,S.NAMES[j] if bright else S.LAND[j],21,v.DEEP if bright else IVORY,true,true)
		for k in 8:
			var r=j*8+k
			var x=KEY.position.x+k*dx
			var n=notes[r]
			var playing_here=playing and not outro and col==k
			var bg=Color("396267") if bright else Color("486469")
			if k in [0,4] and bright:bg=Color("4d7473")
			if n>=0:bg=fill.lightened(.28)
			if grabbed==r:bg=IVORY
			v._card(x+3,y+5,dx-7,73,bg,17,GOLD if playing_here else Color.TRANSPARENT,4)
			if n>=0:
				v._text(x+20,y+35,dx-39,S.PITCH[n],25,v.DEEP,true,true)
				for z in n+1:v._dot(x+dx*.5+(z-n*.5)*12,y+57,3.48,Color(S.INKS[j]))
			elif not bright:v._stroke(x+51,y+42,x+74,y+42,3.,Color("8baba9"))
			else:v._dot(x+dx/2,y+42,4,GOLD if playing_here else Color("ABCAC0"))
			if j==0 and k==col:v._dot(x+dx*.5,397,6,GOLD)
			if k==3:v._stroke(x+dx-.5,y+19,x+dx-.5,y+65,2.5,GOLD)
	v.button("play","停下" if playing else "循环试听",true,25)
	v.button("tempo","速度 · "+S.SPEED[tempo],false,23)
	v.button("save","保存雨谱" if dirty() or not committed else "回到门前",true,24)
	if not answer.is_empty():
		v.button("listen","接上「"+str(answer.name)+"」" if listen else "回声已关",listen,22)
	else:v._text(528,719,343,"门前走过会响一遍" if chime else "只在这里演奏",21,IVORY,true)
	if moved and grabbed>=0:
		var x=KEY.position.x+(grabbed%8+.5)*dx
		v._card(x-51,120,102,249,IVORY,26)
		for j in 5:
			var y=336-46*j
			if pitch==j:v._dot(x,y,22,Color(S.COLORS[grabbed/8]))
			v._text(x-40,y,80,S.PITCH[j],22,v.DEEP,true,true)
