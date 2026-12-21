extends RefCounted
const S=preload("res://rain_score.gd")
const Voice=preload("res://rain_voice.gd")
const Sound=preload("res://rain_audio.gd")
const Umbrella=preload("res://rain_parasol.gd")
var audio
var props=[null,null,null]
var display
var points=[]
var old_flags=-1
var installed=false
var timer=0.
var entry=0
var memory=[]
var tail={}
var nearby=false
var house_roll=-1
var pause=0.
var time=0.
var read=false

func _init():
	for i in 4:
		var base=[Vector2(24,-1.25),Vector2(0,-24),Vector2(24,-24),Vector2.ZERO][i]
		var p=S.POINTS[i]-base
		points.append({"title":S.NAMES[i],"target":"rain","zone":S.ZONES[i],"pos":Vector3(p.x,.05,p.y),"height":1.85,"node":null,"npc":null,"stop":i})

func setup(g):
	audio=Sound.new()
	audio.name="Rainfall"
	audio.setup(g)
	g.add_child(audio)

func reset(b):
	old_flags=-1
	entry=0
	memory=[]
	nearby=false
	house_roll=-1
	pause=0.
	for node in props:
		if is_instance_valid(node):node.hide()
	if is_instance_valid(display):display.hide()
	installed=false
	if S.wet(b.game) and S.playable(b.game):_install(b)

func _install(b):
	installed=true
	for i in 3:
		var p=S.POS[i]
		var cell=Vector2i((p/b.STEP).round())
		b.grid.fill_solid_region(Rect2i(cell-Vector2i(3,3),Vector2i(7,7)),true)

func blocked(g,p):
	if not S.wet(g) or not S.playable(g):return false
	for i in 3:
		if absf(S.POS[i].x-p.x)<.796 and absf(S.POS[i].y-p.y)<.79:return true
	return false

func at(b):
	var j=S.ZONES.find(b.active)
	if j in range(3) and S.close(b.game,j):return points[j]
	return {}

func tick(g,dt):
	if not is_instance_valid(audio):return
	audio.set_rain(S.wet(g) and (not g.locked or read or g.angling_here) and g.visible,read)
	if g.locked:
		if g.bay.stoop.watching:return
		if S.wet(g):Umbrella.hide_all(g)
		return
	Umbrella.tick(g,dt)

func _eaves(b):
	var g=b.game
	var flags=S.flags(g)
	if is_instance_valid(display) and old_flags==flags:return
	if is_instance_valid(display):
		display.hide()
		display.queue_free()
	display=g.group(g,Vector3(-5.41,1.99,-2.705))
	old_flags=flags
	var board=g.group(display)
	g.box(board,0,0,0,1.08,.094,.124,"845437")
	g.box(board,0,.026,.046,.984,.031,.045,"f9d596")
	# Ceramic beads under the eave remain on dry days.
	for i in 3:
		if not S.earned(g,i):continue
		var x=(i-1)*.318
		var h=.26+.088*i
		g.rod(board,Vector3(x,0,0),Vector3(x,-h,0),.013,"472d2a")
		g.ball(board,x,-.126,0,.04,.051,.044,"ffd575")
		g.ball(board,x,-h,0,.125,.135,.119,S.COLORS[i])
		g.ball(board,x,-h-.058,.007,.114,.053,.118,"ffe7ac")
		g.box(board,x,-h-.21,0,.104,.241,.018,S.COLORS[i]).rotation.z=.13*(i-1)
	g.batch(board)

func update(b,dt,foot):
	var g=b.game
	if not S.playable(g):return
	if not installed and S.wet(g):_install(b)
	time+=dt
	timer-=dt
	pause=maxf(0.,pause-dt)
	for i in 3:
		if not S.wet(g) or foot.distance_squared_to(S.POS[i])>225.:
			if is_instance_valid(props[i]):props[i].hide()
			continue
		if not is_instance_valid(props[i]):
			var voice=Voice.new()
			g.add_child(voice)
			voice.position=b.flat(S.POS[i])
			voice.build(i,true)
			props[i]=voice
		props[i].show()
		if foot.distance_squared_to(S.POS[i])<110.:
			props[i].step(dt)
			if timer<=0. and foot.distance_to(S.POS[i])<4.65:
				timer=2.3
				if is_instance_valid(audio):audio.tap(i,(entry*2+i)%5,.28)
				entry+=1
				props[i].ping(.46)
	var d=foot.distance_to(S.HOME)
	if S.flags(g)>0 and d<14.:
		_eaves(b)
		display.show()
		display.rotation.z=sin(time*2.17)*.035
	elif is_instance_valid(display):display.hide()
	if d>5.5:
		pause=0.
		nearby=false
		house_roll=-1
	elif d<2.65 and not nearby:
		nearby=true
		if S.data(g).get("chime",false) and not g.photo and pause<=0.:
			memory=S.stored(g)
			tail=S.response(g) if S.data(g).get("listen",true) else {}
			if memory.size()==24:
				house_roll=0
				pause=.51
	if house_roll>=0 and pause<=0.:
		if house_roll<8:
			for i in 3:
				var pitch=memory[i*8+house_roll]
				if pitch>=0 and is_instance_valid(audio):audio.tap(i,pitch,.56)
		elif not tail.is_empty():
			var pitch=int(tail.notes[house_roll-8])
			if pitch>=0 and is_instance_valid(audio):audio.tap(int(tail.track),pitch,.75)
		house_roll+=1
		pause=S.TEMPO[S.speed(g)]
		if house_roll>=(8 if tail.is_empty() else 16):house_roll=-1

func tab(b):
	if not S.playable(b.game) or b.game.tour or not b.route.is_empty() or b.guiding() or b.ducks.focused():return Rect2()
	var g=b.game
	if b.active=="A":
		if not S.wet(g) and b.xz(g.hero.position).distance_to(S.HOME)>3.8:return Rect2()
		return Rect2(272,29,186,69) if g.story.get("minimal",false) else Rect2(29,119,186,66)
	if not S.wet(g) or g.story.m<24:return Rect2()
	return Rect2(479,27,197,66)

func paint(b,u):
	var g=b.game
	if not S.playable(g):return
	var r=tab(b)
	if r.has_area():
		var x=r.position.x
		var y=r.position.y
		var count=S.count(g)
		var txt="雨谱" if count==0 else ("听雨" if count<3 else "合奏")
		if not S.wet(g):txt="窗前雨谱"
		u.pill(x,y,r.size.x,r.size.y,Color("14445bf4") if u.down!=45 else Color("297376"),23,Color("a2e8de"))
		u.dot(x+28,y+39,8,Color("ffcb73"))
		u.stroke(x+34,y+39,x+34,y+17,3,Color("ffcb73"))
		u.stroke(x+34,y+17,x+48,y+23,4,Color("ffcb73"))
		u.text(x+(83 if S.wet(g) else 112),y+42,txt,22,u.OAT)
		if S.wet(g):
			for i in 3:
				u.dot(x+125+19*i,y+34,7,Color(S.COLORS[i]) if S.earned(g,i) else Color("689492"))
				if not S.earned(g,i):u.dot(x+125+19*i,y+34,4,Color("19465a"))
	var i=S.ZONES.find(b.active)
	if i not in range(3) or not S.available(g,i) or not is_instance_valid(props[i]):return
	var top=props[i].global_position+Vector3.UP*1.96
	if g.cam.is_position_behind(top):return
	if b.xz(g.hero.position).distance_to(S.POS[i])>6.65:return
	var loc=points[i]
	var pin=g.cam.label_at(top)
	b.label(u,pin,loc.title,loc,b.MINT if S.earned(g,i) else b.GOLD)
	var pos=g.cam.label_at(props[i].global_position+Vector3.UP*.85)
	var w=clampf(pos.distance_to(pin)*.82,44.,89.)
	var bound=Rect2(pos-Vector2(w,w),Vector2(w*2.,w*2.)).intersection(Rect2(26,118,1228,530))
	if bound.has_area():b.signs.append([bound,loc])

func open(b,i=-1):
	var g=b.game
	if g.locked or not S.playable(g) or (i!=-1 and not S.close(g,i)):return
	if i!=-1:b.unmark()
	b.clear()
	Umbrella.hide_all(g)
	var book=g.book
	book.wipe()
	book.root.get_child(0).hide()
	book.page=35
	house_roll=-1
	read=true
	book.active=load("res://rain_view.gd").new()
	book.root.add_child(book.active)
	book.active.start(book,i)

func route(b,i):
	if not S.available(b.game,i):return
	if S.close(b.game,i):open(b,i)
	else:b.mark_point(points[i])
