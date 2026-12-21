extends "res://conversation_page.gd"
const Clockwork=preload("res://clockwork_book.gd")
const L=preload("res://bread_line.gd")
const DARK=Color("163e36")
const HINT=Color("77674c")
const INK_RED=Color("ad4425")
const PARCHMENT=Color("fff4d9")
const BROWN=Color("78472b")
const TEAL=Color("106f5d")
const GOLD=Color("ffc651")
const PAINT=[Color("af6714"),Color("146556"),Color("a33f2e")]
var page=""
var age=0.
var choice=0
var paid=false
var note=""
var returned=false
var old=[]
var hidden_nodes=[]
var hook
var lane
var day=0
var light
var focus
var entries=[]
var index=0
var drag=Vector2.ZERO
var lifted=false
var on_watch=0.
var after=0.
var paused=false
var visitor=-1
var vignette


func start(book):
	b=book
	g=book.game
	day=g.day
	lane=g.bay.loaves
	hook=g.bay.parts.B.hook
	size=Vector2(1280,800)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	old=[g.cam.transform,g.cam.near,g.attributes.dof_blur_amount,g.attributes.dof_blur_far_distance,g.attributes.dof_blur_far_transition,g.attributes.dof_blur_near_enabled]
	g.cam.near=.052
	g.attributes.dof_blur_near_enabled=false
	g.attributes.dof_blur_amount=.18
	g.attributes.dof_blur_far_transition=2.4
	var center=hook.global_position+Vector3(.608,.969,0)
	var axis=Vector3(.09,.177,1.).normalized()
	var zoom=3.32
	focus=Transform3D(Basis.looking_at(-axis),center+axis*zoom)
	vignette=focus
	g.attributes.dof_blur_far_distance=zoom+.62
	for n in [g.hero,g.get_node_or_null("GardenWeather")]:
		_hide(n)
	for n in g.bay.residents.near:_hide(n.actor)
	light=OmniLight3D.new()
	g.add_child(light)
	light.position=hook.global_position+Vector3(-1.07,1.9,1.78)
	light.omni_range=4.7
	light.light_energy=1.32+smoothstep(17.,19.,g.clock)
	light.light_color=Color("ffddaa")
	entries=L.flags(g)
	index=entries.size()-1
	paid=L.supply(g)==0
	choose("")

func _hide(n):
	if is_instance_valid(n) and n.visible:
		hidden_nodes.append(n)
		n.hide()

func choose(mode):
	pressed=""
	finger=-2
	lifted=false
	note=""
	if page=="watch":
		lane.sound.hush()
		for n in g.bay.residents.near:_hide(n.actor)
	page=mode
	if page=="":
		if not L.pending(g).is_empty():page="wait"
		elif L.served(g):page="notes"
		else:page="give"
	zones={"close":Rect2(39,34,157,68)}
	if page=="give":
		if not entries.is_empty():zones.history=Rect2(402,34,235,68)
		for i in 3:zones["cloth"+str(i)]=Rect2(724+162*i,231,148,124)
		zones.stock=Rect2(724,482,231,81)
		zones.buy=Rect2(966,482,231,81)
		zones.leave=Rect2(724,614,473,81)
	elif page=="notes":
		var item=entries[index]
		if not Clockwork.invitation(g,int(item.who)).is_empty():
			zones.route=Rect2(56,641,560,81)
		if index>0:zones.prev=Rect2(724,502,157,69)
		if index<entries.size()-1:zones.next=Rect2(1040,502,157,69)
		zones.done=Rect2(724,614,473,81)
	elif page=="wait":
		if not entries.is_empty():zones.history=Rect2(402,34,235,68)
		zones.undo=Rect2(724,508,473,68)
		zones.done=Rect2(724,614,473,81)
	elif page=="take":
		zones.back=Rect2(724,508,473,68)
		zones.take=Rect2(724,614,473,81)
	if page=="watch":
		on_watch=0.
		after=0.
		visitor=lane.who
		lane.cool=0.
		zones.back=Rect2(1049,34,196,68)
	elif page=="notes":
		var anchor=hook.global_position+Vector3(.553+hook.pennants[index].position.x,2.03,.04)
		var axis=Vector3(.062,.042,1.).normalized()
		focus=Transform3D(Basis.looking_at(-axis),anchor+axis*2.64)
		g.attributes.dof_blur_far_distance=3.3
		hook.pennants[index].rotation.x=-.12
	else:
		focus=vignette
		g.attributes.dof_blur_far_distance=3.88
	if page=="wait" and g.clock<18.5:
		zones.watch=Rect2(71,641,471,85)
	hook.refresh(g,choice if page=="give" else -1)
	queue_redraw()

func act(id):
	if not live or id not in zones:return
	if id.begins_with("cloth"):
		choice=int(id.right(1))
		hook.refresh(g,choice)
		lane.sound.effect(g,"paper")
		note=""
		return
	match id:
		"close":leave()
		"stock","buy":
			paid=id=="buy"
			note=""
		"leave":
			if not paid and L.supply(g)==0:note="背包里没有多余的热面包。"
			elif paid and g.gold<L.PRICE:note="金币不够，也可以用自己的面包。"
			elif L.hang(g,choice,paid,day):
				lane.refresh(g.bay)
				lane.cool=.46
				lane.sound.effect(g,"bell")
				hook.impact=1.
				choose("wait")
			else:note="这次没能挂好，请稍后再试。"
		"watch":choose("watch")
		"undo":choose("take")
		"take":
			if L.retrieve(g):
				lane.refresh(g.bay)
				lane.sound.effect(g,"paper")
				choose("")
				note="已取回。"
			else:note="没能取回，面包仍留在篮里。"
		"back":
			if page=="watch":_return_from_watch()
			else:choose("")
		"route":
			var i=int(entries[index].who)
			leave()
			g.bay.mark_point(g.bay.doors[Clockwork.STOPS[i]])
			return
		"history":
			index=entries.size()-1
			choose("notes")
		"done":
			if page=="notes" and not L.served(g):choose("")
			else:leave()
		"prev","next":
			index=clampi(index+(1 if id=="next" else -1),0,entries.size()-1)
			choose("notes")
			lane.sound.effect(g,"paper")
	queue_redraw()

func leave():
	cleanup()
	dispose()
	b.active=null
	b.close()
	g.redraw()

func back():
	if page=="watch":_return_from_watch();return
	if page=="take" or (page=="notes" and not L.served(g)):choose("")
	else:leave()

func cleanup():
	if returned:return
	returned=true
	if page=="watch":lane.sound.hush()
	if is_instance_valid(light):light.queue_free()
	if is_instance_valid(g) and is_instance_valid(g.cam) and not old.is_empty():
		g.cam.transform=old[0]
		g.cam.near=old[1]
		g.attributes.dof_blur_amount=old[2]
		g.attributes.dof_blur_far_distance=old[3]
		g.attributes.dof_blur_far_transition=old[4]
		g.attributes.dof_blur_near_enabled=old[5]
		if is_instance_valid(hook):hook.refresh(g)
		for n in hidden_nodes:
			if is_instance_valid(n):n.show()

func _exit_tree():cleanup()

func _return_from_watch():
	entries=L.flags(g)
	index=entries.size()-1
	choose("")

func watch(dt):
	on_watch+=dt
	var bay=g.bay
	var r=bay.residents
	var h=bay.xz(g.hero.position)
	g.clock=minf(21.,g.clock+dt*.02167)
	lane.tick(bay,dt,h)
	if lane.who>=0:visitor=lane.who
	if lane.who>=0:
		var n=r.all[lane.who]
		lane.step(bay,n,dt,h)
		# The rest of the street is held in place, so keep a single entry
		# in the proximity list while this neighbour walks past the window.
		r.near.erase(n)
		if n not in r.near:r.near.append(n)
		if g.day%5==4:preload("res://rain_parasol.gd").tick(g,dt)
	var subject=hook.global_position+Vector3(0,.97,.04)
	var face=Vector3(0,.20,.97)
	var distance=5.8
	if visitor>=0:
		var n=r.all[visitor]
		var offset=n.actor.position+Vector3.UP*.99-subject
		var ft=clampf(offset.x,-1.48,1.48)
		subject+=Vector3(.47*ft,.042,minf(.72,offset.z*.44))
		var side=1. if lane.goal.x>hook.global_position.x else -1.
		face=Vector3(.22*side,.23,.97)
		distance=4.83+clampf((offset.length()-1.2)*1.05,0.,2.6)
	focus=Transform3D(Basis.looking_at(-face.normalized()),subject+face.normalized()*distance)
	g.attributes.dof_blur_far_distance=distance+.49
	if L.served(g):
		after+=dt
		if after>=3.28:_return_from_watch()
	elif (visitor<0 and on_watch>5.) or (visitor>=0 and lane.who<0) or on_watch>16.:
		_return_from_watch()
		note="人还没到，晚些时候再回来吧。"

func _notification(what):
	super._notification(what)
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		paused=true
		lifted=false
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:paused=false

func _process(dt):
	if not live or paused:return
	dt=minf(dt,.1)
	age+=dt
	if page=="watch":watch(dt)
	if age<.39:g.cam.transform=old[0].interpolate_with(focus,smoothstep(0.,.36,age))
	else:g.cam.transform=g.cam.transform.interpolate_with(focus,1.-exp(-dt*8.87))
	hook.tick(dt,1.)
	queue_redraw()

func _input(e):
	if not live or not is_visible_in_tree():return
	if e is InputEventKey and e.pressed and not e.echo:
		if page=="give" and e.keycode in [KEY_1,KEY_2,KEY_3]:
			act("cloth"+str(e.keycode-KEY_1))
		elif page=="notes" and e.keycode==KEY_LEFT:act("prev")
		elif page=="notes" and e.keycode==KEY_RIGHT:act("next")
		elif e.keycode==KEY_ESCAPE:back()
		get_viewport().set_input_as_handled()
		return
	if pressed.begins_with("cloth") and finger!=-2:
		var motion=e is InputEventScreenDrag or e is InputEventMouseMotion
		var release=(e is InputEventScreenTouch or e is InputEventMouseButton) and not e.pressed
		if motion or release:
			var which=e.index if e is InputEventScreenTouch or e is InputEventScreenDrag else -1
			if which!=finger:
				get_viewport().set_input_as_handled()
				return
			drag=get_global_transform_with_canvas().affine_inverse()*e.position
			if motion:
				lifted=not zones[pressed].has_point(drag)
				get_viewport().set_input_as_handled()
				return
			if lifted:
				var k=pressed
				finger=-2
				lifted=false
				pressed=""
				if not e.canceled and Rect2(68,150,571,496).has_point(drag):act(k)
				get_viewport().set_input_as_handled()
				return
	super._input(e)

func _button(id,title,accent=false):
	if not zones.has(id):return
	var r=zones[id]
	var selected=accent or pressed==id
	_card(r.position.x,r.position.y+4,r.size.x,r.size.y,Color("59362175"),18)
	_card(r.position.x,r.position.y,r.size.x,r.size.y,TEAL if selected else PALE,18,DARK if selected else Color("dcbe8e"),2)
	_text(r.position.x+4,r.get_center().y,r.size.x-8,title,25,PALE if selected else DARK,true,selected)

func _mark(i,x,y,k):
	draw_set_transform(Vector2(x,y),0.,Vector2.ONE*k)
	var c=Color(L.KNOTS[i])
	_shape([-46,-44,46,-44,46,18,0,49,-46,18],c)
	for j in 6:_card(-38+13*j,-36,8,2.5,PALE,1)
	if i==0:
		draw_line(Vector2(0,21),Vector2(0,-24),PALE,3.,true)
		for j in 3:
			for s in [-1,1]:
				var pt=Vector2(0,17-j*12)
				draw_line(pt,pt+Vector2(s*14,-9),PALE,6.,true)
		_dot(0,-19,4,PALE)
	elif i==1:
		for j in 3:
			var p=PackedVector2Array()
			for t in 27:p.append(Vector2(-26+2*t,-14+j*12+sin(t*.467)*3.6))
			draw_polyline(p,PALE,4,true)
	else:
		_dot(0,-1,11,PALE)
		for j in 8:
			var d=Vector2.from_angle(j*TAU/8.)
			draw_line(d*16,d*24,PALE,4.,true)
	draw_set_transform(Vector2.ZERO)

func _body(s,y,font=25):
	var text=""
	for i in s.length():
		var k=s[i]
		if FONT.get_string_size(text+k,HORIZONTAL_ALIGNMENT_LEFT,-1,font).x>432. and not k in "。，？、！":
			_text(746,y,461,text,font,DARK)
			y+=39.
			text=""
		text+=k
	if text!="":_text(746,y,461,text,font,DARK)

func _draw():
	if not live:return
	_button("close","回到街上")
	_button("history","檐下的布签")
	if page=="watch":
		_button("back","看看挂篮")
		var hint="有人会从街角经过吗？"
		if visitor>=0:
			var who=L.Names.name_of(visitor)
			hint=who+"往这边来了。"
			if lane.phase in ["look","pay"]:hint=who+"停下来看了看布签。"
			if after>0.:hint=who+"收下了面包。"
		_card(311,665,658,74,Color("123932ee"),29)
		_text(325,703,630,hint,25,PALE,true,true)
		return
	_card(686,65,548,678,Color("361c2477"),33)
	_card(680,56,548,678,PARCHMENT,33,Color("ffffda"),3)
	for j in 24:_card(714+j*20,74,11,3,Color("d5af76"),2)
	_text(725,123,460,"何满面包房     /     街角的挂篮",21,INK_RED)
	var title="给过路人留一份" if page=="give" else ("系在檐下的回信" if page=="notes" else ("要取回来吗？" if page=="take" else "等下一位路过的人"))
	_text(723,180,477,title,36,DARK,false,true)
	if page=="give":
		for j in 3:
			var r=zones["cloth"+str(j)]
			var x=r.position.x
			_card(x,r.position.y,148,124,Color("fde6b3") if choice==j else PALE,17,PAINT[j] if choice==j else Color("e6ce9e"),4 if choice==j else 2)
			_mark(j,x+74,278,.73)
			_text(x,331,148,L.STITCHES[j],21,PAINT[j],true,choice==j)
		_text(722,401,473,"“"+L.WISHES[choice]+"”",28,PAINT[choice],true,true)
		_text(724,450,467,"背包可用  %d 份       随身  %d 金"%[L.supply(g),g.gold],21,HINT,true)
		_button("stock","用自己的  × 1",not paid)
		_button("buy","现买一份  18 金",paid)
		_button("leave","挂上面包     ·     "+("付 18 金" if paid else "用 1 份"),true)
		_card(75,661,534,74,Color("103d38ea"),21)
		_text(88,698,508,"试试布签，点选或拖到篮子上",23,PALE,true)
	elif page=="notes" and index>=0:
		var item=entries[index]
		var j=int(item.cloth)
		_mark(j,778,274,.98)
		_text(858,254,330,"第 %d 天   ·   %s"%( [int(item.collected),L.Names.name_of(int(item.who))] ),25,PAINT[j],false,true)
		_text(858,297,338,L.WISHES[j],21,HINT)
		_body(L.reply(item),368)
		if zones.has("route"):
			var i=int(item.who)
			_card(56,640,560,82,Color("143f39f8"),21,Color("ffcd77"),2)
			_text(66,667,538,Clockwork.invitation(g,i),22,PALE,true,true)
			_text(80,700,512,"在地图标出"+Clockwork.place(i)+"   ›",19,GOLD,true,true)
		var knot=g.cam.label_at(hook.pennants[index].global_position-Vector3.UP*.33)
		if knot.x>98 and knot.x<580 and knot.y>175 and knot.y<602:
			_card(knot.x-83,knot.y+10,166,52,Color("123f37f2"),19)
			_text(knot.x-78,knot.y+36,156,L.Names.name_of(int(item.who)),24,PALE,true,true)
		_button("prev","上一张")
		_button("next","下一张")
		_text(895,536,132,"%d / %d"%[index+1,entries.size()],24,HINT,true)
		_button("done","回到街上" if L.served(g) else "回到挂篮",true)
	else:
		var item=L.pending(g)
		if item.is_empty():return
		var j=int(item.cloth)
		_mark(j,788,286,1.12)
		_text(872,272,320,"留在篮子里的话",20,HINT)
		_text(872,313,322,L.WISHES[j],24,PAINT[j],false,true)
		var msg="人还没来，面包会一直留在这儿。也可以先去忙，回来看谁留下了布签。" if g.clock<18.5 else "天快黑了。明早路过的人还能拿到这份。"
		if page=="take":msg="没人取走之前可以拿回，"+("18 金照原价退给你。" if item.paid else "一份热面包放回背包。")
		_body(msg,384,23)
		_button("watch","等一会儿，看看谁会来",true)
		_button("undo","取回面包")
		_button("back","仍然留在篮子里")
		_button("take","确认取回",true)
		_button("done","回街上看看",true)
	if note!="":_text(709,589,488,note,21,INK_RED,true,true)
	if lifted and pressed.begins_with("cloth"):_mark(int(pressed.right(1)),drag.x,drag.y,1.)
