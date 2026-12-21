extends "res://conversation_page.gd"
const N=preload("res://shared_notes.gd")
const AT=Vector3(2.62,0,-3.2)
const SAGE=Color("21483c")
const PAPER=Color("fff3d4")
const DARK=Color("133f38f5")
const NAMES=["七号橘篮","水尺草席"]
const GOODS=["orange","fiber"]
const PEOPLE=[2,6]
var table
var route
var point
var hands=[]
var picks=[]
var saved
var masked=[]
var timer=0.
var message=""
var paid=false
var begun=false
var stamp
var focus

static func route_for(game):
	var c=game.story.choices
	return int(c[3]) if c.size()>3 and game.story.m>=4 and (c[3]==0 or c[3]==1) else -1

static func memory(game,i):
	var r=route_for(game)
	if r<0 or PEOPLE[r]!=i:return ""
	var last=int(game.story.get("bank_share",-20))
	if last==game.day:
		return "那两只橘子，剥开一只就满院子香。另一只我留给林岫了。" if r==0 else "你挑的那两束草，正好给水尺旁的小灯换根芯。今晚不用摸黑量水了。"
	if last==game.day-1:
		return "昨天那只橘子，林岫吃完留下三粒籽。她在窗台排了三个小碗。" if r==0 else "昨晚我提着新灯去读尺，水面上亮了两点。凑近一看，是鱼眼睛。"
	return ""

static func build(t):
	var r=route_for(t.game)
	if r<0:return null
	var p=t._spot(NAMES[r],"bank_sort",AT.x,AT.z,1.19)
	p.zone="C"
	var a=t.group(t,AT)
	p.node=a
	a.add_to_group("shore_cover")
	var wood=t.group(a)
	for x in [-.94,.94]:
		for z in [-.32,.32]:
			t.box(wood,x,.28,z,.11,1.06,.11,"6c432a")
		t.box(wood,x,.55,0,.14,.09,.87,"894a25")
	for j in 5:t.box(wood,0,.76,(j-2)*.202,2.23,.092,.198,"b4693e" if j%2 else "cb8651")
	for x in [-1.06,1.06]:
		t.box(wood,x,.8,0,.057,.1,1.04,"614029")
		for z in [-.39,.39]:t.tube(wood,x,.86,z,.048,.022,"ffd366")
	t.box(wood,0,.63,.474,2.04,.19,.061,"267165" if r else "ba452b")
	for j in 19:t.box(wood,(j-9)*.106,.526,.478,.048,.077,.037,"f6d394")
	t.batch(wood)
	var seq=[[0,2,3,1],[2,1,0,3],[1,3,0,2],[3,0,2,1],[0,1,2,3],[2,3,1,0]][(int(t.game.day)+r)%6]
	p.seq=seq
	p.trays=[]
	for j in 4:
		var slot=t.group(a,Vector3((j-1.5)*.51,.822,0))
		p.trays.append(slot)
		t.tube(slot,0,0,0,.479,.044,"754322",1.04)
		t.tube(slot,0,.026,0,.473,.021,"ffcd7c")
		t.tube(slot,0,.04,0,.408,.012,"984e30")
		var s=seq[j]
		if r==0:
			t.ball(slot,0,.19,0,.322,.293,.32,["ff9415","f77414","88b53f","75a947"][s])
			t.tube(slot,0,.338,0,.036,.08,"73492c")
			t.ball(slot,.086,.365,0,.189,.057,.103,"387137").rotation.z=.31
			t.ball(slot,-.066,.322,.072,.047,.024,.04,"ffea9a")
			for k in 5:t.ball(slot,-.09+.046*k,.157+.05*sin(k*2.),.143,.012,.014,.012,"b36027")
		else:
			for k in 9:
				var x=(k%3-1)*.065
				var v=Vector3(x,.095+.041*floor(k/3.),.234)
				t.rod(slot,v,v+Vector3(.032,.044,-.5),.047,"fac567" if s<2 else "519746",.78)
			t.rod(slot,Vector3(-.119,.146,0),Vector3(.118,.146,0),.103,"b63e22")
			t.rod(slot,Vector3(-.074,.198,.01),Vector3(.098,.198,.01),.031,"fff2bd")
			if s>=2:
				for k in 3:t.ball(slot,-.078+k*.076,.22,-.157,.082,.094,.177,"335e33")
		t.batch(slot)
		if int(t.game.story.get("bank_day",-1))>=t.game.day and s<2:slot.hide()
	return p

func start(book,p):
	b=book
	g=b.game
	point=p
	table=p.node
	route=route_for(g)
	stamp=g.day
	size=Vector2(1280,800)
	b.root.get_child(0).hide()
	g.journal.hide()
	# Keep the field framing on both sides of the camera cut.
	g.tree_view=true
	g.frame_field()
	saved=g.cam.transform
	focus=g.attributes.dof_blur_amount
	g.attributes.dof_blur_amount=0.
	for n in [g.hero,g.bay.pup.dog]:
		if is_instance_valid(n) and n.visible:
			n.hide()
			masked.append(n)
	for n in g.bay.residents.all:
		if n.actor.visible:
			n.actor.hide()
			masked.append(n.actor)
	begun=true
	paid=int(g.story.get("bank_day",-1))>=stamp
	message=("今天已经收好。明早再来，桌上会有新的一批。" if paid else ["只挑两只熟透的橘子。青的还得等几天。","挑出两束晒干的金黄灯芯草。青的留着阴干。"][route])
	zones={"leave":Rect2(1048,45,164,66)}

func _process(dt):
	if not begun:return
	timer+=dt
	if timer-dt<.47:
		var aim=table.global_position+Vector3(0,1.,0)
		var dest=Transform3D(Basis.IDENTITY,aim+Vector3(0,2.17,1.91)).looking_at(aim,Vector3.UP)
		g.cam.transform=saved.interpolate_with(dest,smoothstep(0.,.46,timer))
	if timer<.47:return
	if not paid:
		if not zones.has("0"):
			# FieldCamera preserves the scale of the centred 1280 x 800 canvas.
			var local=get_global_transform_with_canvas().affine_inverse()
			for k in 4:
				var pos=local*g.cam.unproject_position(table.global_position+Vector3((k-1.5)*.51,1.,0))
				zones[str(k)]=Rect2(pos-Vector2(130,160),Vector2(260,320))
			queue_redraw()
		for k in picks:
			var tray=point.trays[k]
			tray.position.y=move_toward(tray.position.y,.923,dt*.66)
	if paid or picks.is_empty() or point.trays[picks[-1]].position.y>=.9229:
		set_process(false)

func act(key):
	if not live:return
	if key=="leave":b.close();return
	if paid or not zones.has(key):return
	if key in ["keep","give"]:
		settle(key=="give")
		return
	var k=int(key)
	if point.seq[k]>=2:
		message=["这只还有青皮，先留在桌上。看一看橙黄色的两只。","这束还带着青叶，点灯会冒烟。找两束金黄的。"][route]
	elif not k in picks:
		picks.append(k)
		set_process(true)
		g.sounds.play("seed")
		message="挑好了一份。再找一份。"
	if picks.size()==2:
		message=["果皮一捏就冒油。带回家熬酱，还是给许婆留着？","晒透了。拿去做灯，还是留给林岫巡夜？"][route]
		zones.keep=Rect2(664,646,248,83)
		zones.give=Rect2(931,646,250,83)
	queue_redraw()

func settle(gift):
	if paid or not live or picks.size()!=2 or stamp!=g.day or route_for(g)!=route:return
	if not g.bay.at_point(point) or int(g.story.get("bank_day",-1))>=stamp:return
	var before=g.market_snapshot()
	var person=PEOPLE[route]
	var who=N.name_of(person)
	var old=int(N.friend(g,person).get("love",0))
	g.story.bank_day=stamp
	if gift:
		var rec=N.friend(g,person)
		rec.love=mini(10,old+1)
		g.story.friends[who]=rec
		g.story.bank_share=stamp
	else:g.change_item(GOODS[route],2)
	if not g.save_game():
		g.market_restore(before)
		message="没能保存，东西还在桌上。再试一次。"
		queue_redraw()
		return
	paid=true
	for k in picks:point.trays[k].hide()
	zones={"leave":zones.leave}
	message=(who+("收到了。交情 +1" if old<10 else "收到了。交情已满")+"，见面时听听她怎么说。") if gift else (["橘子","灯芯草"][route]+" × 2 已收进背包。明早这里还有新的一批。")
	g.say(message)
	g.sounds.play("ding")
	queue_redraw()

func _draw():
	_card(68,45,366,66,DARK,30)
	_text(74,78,354,"白鹭林    /    "+NAMES[route],25,PAPER,true,true)
	_card(1048,45,164,66,PAPER,30)
	_text(1048,78,164,"离开",24,SAGE,true,true)
	for k in 4:
		if not zones.has(str(k)):continue
		var c=zones[str(k)].get_center()
		if k in picks:draw_arc(c,112,0,TAU,64,Color("ffdc75"),5,true)
		_card(c.x-48,c.y+102,96,50,DARK,22)
		_text(c.x-48,c.y+127,96,"✓" if k in picks else str(k+1),24,PAPER,true,true)
	_card(62,616,1156,141,DARK,37)
	if not zones.has("keep"):
		_text(96,685,1088,message,27,PAPER,true,true)
		return
	_text(94,686,548,message,22,PAPER,false,true)
	for key in ["keep","give"]:
		var r=zones[key]
		_card(r.position.x,r.position.y,r.size.x,r.size.y,PAPER if key=="keep" else Color("ffcb66"),29)
		_text(r.position.x,r.get_center().y,r.size.x,"带回家  × 2" if key=="keep" else "留给"+N.name_of(PEOPLE[route]),25,SAGE,true,true)

func dispose():
	if begun and is_instance_valid(g):
		g.tree_view=false
		b.offset=Vector2.ZERO
		g.frame_field()
		g.cam.transform=saved
		g.attributes.dof_blur_amount=focus
		for n in masked:
			if is_instance_valid(n):n.show()
		for t in point.trays:
			if is_instance_valid(t):t.position.y=.822
	begun=false
	super.dispose()

func _exit_tree():
	if begun and is_instance_valid(g) and g.is_inside_tree():dispose()
