extends "res://conversation_page.gd"

const SEND=Rect2(865,650,322,80)
const BACK=Rect2(1027,44,164,63)
const ORIGIN=Vector2(433,375)
const CELL=Vector2(182,152.88)
const DIST=1.82
const DARK=Color("103b39")
const HONEY=Color("ffd081")
const IVORY=Color("fff2cf")
const AQUA=Color("8af4da")
const TRAILS=[[6,7,4,1,2],[6,3,4,1,2],[6,7,8,5,4,1,2],[6,3,0,1,4,7,8,5,2]]
var side=0
var path=[]
var spins=[]
var parts=[]
var water=[]
var src
var timer=0.
var stream=0.
var prompt=""
var replay=false
var moves=0
var step_count=5
var finished_round=false
var guide=false
var timer_help=0.
var view
var keyboard=false
var selected=0
var table

func start(book,route,practice=false):
	b=book
	g=book.game
	size=Vector2(1280,800)
	mouse_filter=MOUSE_FILTER_STOP
	replay=practice
	side=route
	path=TRAILS[route]
	step_count=path.size()
	spins=[1,3,1,2,1] if side==0 else [3,2,3,1,1]
	if route>=2:spins=[1,3,2,1,2,3,1] if route==2 else [2,1,3,1,1,2,1,3,1]
	zones={"back":BACK,"go":SEND}
	if replay:
		for j in 3:zones["level"+str(j)]=Rect2(855,213+84*j,323,71)
	for i in step_count:zones[str(i)]=Rect2(center(i)-Vector2(87,73),Vector2(174,146))
	build()

func grid(n):
	return Vector2(n%3-1,floori(n/3.)-1)

func center(i):
	return ORIGIN+grid(path[i])*CELL

func ends(i):
	var p=grid(path[i])
	return [grid(path[i-1])-p if i>0 else Vector2.LEFT,grid(path[i+1])-p if i+1<step_count else Vector2.RIGHT]

func connected(i):
	var e=ends(i)
	return posmod(spins[i],2 if e[0]==-e[1] else 4)==0

func through():
	for i in step_count:
		if not connected(i):return i
	return step_count

func ready_to_send():
	return through()==step_count and stream>=step_count

func make_tile(i):
	var p=grid(path[i])
	var joint=g.group(view,Vector3(p.x*DIST,0.,p.y*DIST))
	var top=g.group(joint)
	g.box(top,0,-.135,0,1.735,.245,1.735,"a36539")
	g.box(top,0,-.035,0,1.69,.145,1.69,"e8ce99")
	g.box(top,0,.03,0,1.585,.079,1.585,"f8edcc")
	for x in [-.67,.67]:
		for z in [-.67,.67]:
			g.tube(top,x,.093,z,.125,.034,"bb7e42")
			g.tube(top,x,.112,z,.068,.015,"ffdf8c")
	var flows=[]
	for d in ends(i):
		var branch=g.group(top)
		branch.rotation.y=atan2(-d.y,d.x)
		for s in [-1,1]:
			g.box(branch,.56,.128,s*.265,.60,.15,.088,"2a6378")
			g.box(branch,.55,.214,s*.265,.58,.026,.043,"67b8b2")
		g.box(branch,.458,.075,0,.916,.04,.437,"394e50")
		var a=g.group(joint)
		a.rotation.y=branch.rotation.y
		flows.append(g.box(a,.46,.113,0,.91,.049,.396,"228e98"))
	g.tube(top,0,.08,0,.534,.043,"394e50")
	g.batch(top)
	joint.rotation.y=-spins[i]*PI/2.
	parts.append(joint)
	water.append(flows)
	for f in flows:f.hide()

func hill(p,k):
	var a=g.group(table,Vector3(p.x*DIST,0,p.y*DIST))
	g.box(a,0,-.06,0,1.73,.22,1.73,"657557")
	g.box(a,0,.056,0,1.68,.09,1.68,"8eb866")
	for j in 6:
		var x=.47*cos(2.4*j)
		var z=.46*sin(2.4*j)
		g.ball(a,x,.153,z,.50,.29,.43,"afca67" if j%2 else "739b56")
	if k==8 or k==0:
		g.box(a,.08,.33,0,1.03,.55,.79,"f0c588")
		for s in [-1,1]:
			g.box(a,.08,.735,s*.235,1.28,.124,.66,"af522e").rotation.x=s*.49
			for j in 7:g.box(a,-.45+j*.17,.79,s*.235,.049,.065,.66,"dc7640").rotation.x=s*.49
			g.box(a,.08+s*.32,.41,.40,.18,.21,.054,"435452")
		g.box(a,.08,.34,.404,.28,.41,.043,"743d32")
		g.tube(a,-.39,.84,-.23,.216,.56,"76493d")
	else:
		g.ball(a,0,.15,0,1.28,1.02,1.19,"537364")
		g.ball(a,0,.18,.36,.685,.661,.75,"173f40")
		for j in 2:g.box(a,0,.502,.38+j*.11,.52,.045,.045,"*56bacc")
	for j in 3:
		var x=[-.64,.62,.41][j]
		var z=[.39,-.29,.58][j]
		var h=.6+.19*cos(k+2*j)
		g.tube(a,x,.28,z,.092,.46,"654830")
		for r in 2:g.tube(a,x,h+r*.21,z,.54-r*.13,.56,"246355" if r==0 else "3a9271",.08)

func build():
	view=SubViewport.new()
	view.size=Vector2i(585,399) if g.compact else Vector2i(780,532)
	view.transparent_bg=true
	view.own_world_3d=true
	view.gui_disable_input=true
	view.msaa_3d=Viewport.MSAA_DISABLED if g.compact else Viewport.MSAA_2X
	add_child(view)
	var cam=Camera3D.new()
	view.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect=Camera3D.KEEP_WIDTH
	cam.size=7.8
	cam.position=Vector3(0,8.4,sqrt(100.-8.4*8.4))
	cam.look_at(Vector3.ZERO)
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fff0d7")
	env.ambient_light_energy=.85
	cam.environment=env
	var light=DirectionalLight3D.new()
	view.add_child(light)
	light.rotation_degrees=Vector3(-55,-33,0)
	light.light_energy=1.15
	table=g.group(view)
	g.box(table,0,-.31,0,5.78,.26,5.78,"71412a")
	g.box(table,0,-.20,0,5.65,.10,5.65,"b37b42")
	g.box(table,0,-.15,0,5.51,.10,5.51,"5e3827")
	for i in 9:
		if i not in path:hill(grid(i),i)
	for s in [-1,1]:
		g.box(table,s*3.17,-.03,-s*DIST,1.,.19,.69,"b37536")
		g.box(table,s*3.17,.091,-s*DIST,1.,.077,.47,"228e98" if s==-1 else "394e50")
		for j in [-1,1]:g.box(table,s*3.17,.134,-s*DIST+j*.289,1.,.15,.09,"f3d59b")
	g.batch(table)
	for i in step_count:make_tile(i)
	src=g.box(view,3.17,.13,-DIST,.992,.034,.41,"228e98")
	src.hide()

func back():
	if not live:return
	dispose()
	b.active=null
	b.open_page(7 if replay else 0)

func change_level(level):
	dispose()
	b.wipe()
	var board=load("res://glaze_run.gd").new()
	b.active=board
	b.root.add_child(board)
	board.start(b,level,true)

func best(i):
	return int(g.story.porcelain.get("turn_records",{}).get(str(i),0))

func record():
	if finished_round:return
	if best(side)>0 and moves>=best(side):
		finished_round=true
		return
	var old=g.market_snapshot()
	var d=g.story.porcelain
	if not d.has("turn_records"):d.turn_records={}
	d.turn_records[str(side)]=moves
	if not g.save_game():
		g.market_restore(old)
		prompt="成绩没能保存。留在这里可以重试。"
		return
	if prompt!="":g.say("成绩已保存")
	finished_round=true
	prompt=""

func act(key):
	if not live or b.active!=self:return
	if key=="back":back();return
	if replay and key.begins_with("level") and zones.has(key):
		change_level([0,2,3][int(key.right(1))])
		return
	if key=="go":
		if not ready_to_send():
			guide=true
			selected=mini(through(),step_count-1)
			timer_help=0.
			return
		if replay:
			if not finished_round:record()
			else:change_level({0:2,2:3,3:0}[side])
			return
		if g.story.m!=8 or not g.story.sites.has("G") or not b.FLOW.has_plate(g):back();return
		b.active=null
		b.complete(side,true)
		if g.story.m==8:
			b.active=self
			prompt="记录没能存下。水路还在，可以重试。"
		else:
			dispose()
			g.say("水路已记进手账")
		return
	if ready_to_send() or not key in zones:return
	var i=int(key)
	spins[i]+=1
	selected=i
	moves+=1
	timer_help=0.
	prompt=""
	g.sounds.play("plucked",-22.,.91+.06*i)
	queue_redraw()

func _input(e):
	if not live or not is_visible_in_tree():return
	if e is InputEventKey and e.pressed and not e.echo and finger==-2:
		keyboard=true
		get_viewport().set_input_as_handled()
		match e.keycode:
			KEY_ESCAPE:back()
			KEY_H,KEY_ENTER,KEY_KP_ENTER:act("go")
			KEY_TAB,KEY_RIGHT,KEY_DOWN:selected=posmod(selected+1,step_count)
			KEY_LEFT,KEY_UP:selected=posmod(selected-1,step_count)
			KEY_SPACE,KEY_E:act(str(selected))
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9:act(str(e.keycode-KEY_1))
		return
	if e is InputEventScreenTouch or e is InputEventMouseButton:keyboard=false
	super._input(e)

func _process(dt):
	if not live:return
	dt=minf(dt,.08)
	timer+=dt
	timer_help+=dt
	var count=through()
	for i in step_count:
		var a=-spins[i]*PI/2.
		var part=parts[i]
		part.rotation.y=move_toward(part.rotation.y,a,dt*10.5)
		if absf(part.rotation.y-a)>.001:count=mini(count,i)
	# Delay the water front until both lips of a joint actually meet.
	var previous=floori(stream)
	stream=move_toward(stream,count,dt*(3.9 if stream<count else 12.))
	if floori(stream)>previous:g.sounds.play("water",-23.,.88+.08*previous)
	for i in step_count:
		for j in 2:
			var fill=clampf((stream-i)*2.-j,0.,1.)
			var f=water[i][j]
			f.visible=fill>0. and i<count
			if f.visible:
				f.scale.x=maxf(.001,.916*fill)
				f.position.x=.458*fill if j==1 else .916-.458*fill
	src.visible=ready_to_send()
	if replay and not finished_round and prompt=="" and ready_to_send():record()
	queue_redraw()

func _draw():
	if not view or not live:return
	_card(0,0,1280,800,Color("0e2929ed"),0)
	_card(37,23,1206,750,DARK,35,Color("c09452"),2)
	_text(77,73,375,"沈砚的陶槽   /   山脚水路",28,IVORY,false,true)
	_text(462,73,544,"手账    /    陶槽挑战" if replay else ("从值班簿核对开闸时刻" if side==0 else "从江渡家的票根查起"),22,AQUA)
	_card(1027,44,164,63,Color("21514c"),25,IVORY)
	_text(1027,75,164,"返回手账" if replay else "换份记录",21,IVORY,true)
	_card(58,119,750,509,Color("17302f"),23,Color("846b45"),2)
	draw_texture_rect(view.get_texture(),Rect2(43,109,780,532),false)
	var count=through()
	for i in step_count:
		var p=center(i)
		var active=i==count and (guide or timer_help>5.)
		if active or (keyboard and i==selected) or pressed==str(i):
			_card(p.x-85,p.y-72,170,144,Color("ffd37c11"),14,HONEY if active else IVORY,4)
		if active:
			var r=29.+3*sin(6.*timer)
			draw_arc(p,r,-2.9,1.1,33,DARK,8,true)
			draw_arc(p,r,-2.9,1.1,33,HONEY,4,true)
			_shape([p.x+r*.45-9,p.y+r*.88,p.x+r*.45+7,p.y+r*.88-9,p.x+r*.45+1,p.y+r*.88+9],HONEY)
		if i+1<=stream:
			var ds=ends(i)
			var u=fposmod(timer*1.34-.09*i,1.)
			var a=p+ds[0]*CELL*.49
			var z=p+ds[1]*CELL*.49
			var v=a.lerp(p,u*2.) if u<.5 else p.lerp(z,u*2.-1.)
			_dot(v.x,v.y-7,4.,IVORY)
			var tangent=(-ds[0] if u<.5 else ds[1])
			for lane in [-1,1]:
				var glint=v+lane*tangent.orthogonal()*9.-tangent*13.
				_stroke(glint.x,glint.y-7,glint.x-tangent.x*11.,glint.y-7-tangent.y*11.,2,AQUA)
		_dot(p.x-62,p.y-54,15,DARK)
		_text(p.x-77,p.y-54,30,str(i+1),18,IVORY,true)
	for i in 2:
		var x=116+i*630
		var y=472-i*306
		_text(x-48,y,96,"潮口" if i==0 else "窑墙",21,IVORY,true)
	_card(828,119,377,509,Color("eed6a4"),21)
	_card(836,127,361,493,IVORY,18)
	_logbook(count)
	var title="轻点带数字的陶片，每次转四分之一圈。"
	var hint="把左下方的潮口接到右上方的窑墙。"
	if keyboard:hint="数字键转动对应陶片，回车提示或确认。"
	if count==step_count:hint="沿着水流看，哪一段从山脚经过？"
	if ready_to_send():
		title="沈砚把罐口的两道青线描在图上。"
		hint="陶槽能通水，山里的旧沟还得去苔井看一眼。"
		if replay:
			title="通水了！共转动 %d 次。"%moves
			hint="这页最少用了 %d 次。可以点右侧关卡再试。"%best(side)
	if prompt!="":hint=prompt
	_text(84,678,750,title,25,IVORY,false,true)
	_text(84,724,751,hint,22,AQUA)
	_card(865,650,322,80,HONEY,27)
	var accept="记下青线" if not replay else ("再玩一轮" if side==3 else "下一关")
	_text(865,690,322,("重新保存" if prompt!="" else accept) if ready_to_send() else "提示下一片",25,DARK,true,true)

func _logbook(count):
	if replay:
		_text(859,172,310,"选一道水路",28,DARK,false,true)
		for j in 3:
			var k=[0,2,3][j]
			var y=213+84*j
			var tone=PALE if side==k else INK
			_card(855,y,323,71,DARK if side==k else Color("eedcb7"),15)
			_text(874,y+34,158,["山脚 · 5 片","折溪 · 7 片","九曲 · 9 片"][j],22,tone)
			_text(1046,y+34,114,"最佳 %d"%best(k) if best(k)>0 else "未记录",20,tone,true)
		_text(852,512,321,"已接通  %d / %d"%[count,step_count],24,INK,true)
		_text(852,561,321,"转动了 %d 次"%moves,24,DARK,true,true)
		return
	_text(859,172,310,"窑工的记录",28,DARK,false,true)
	for i in 3:
		var y=245+i*87
		var active=i==(1 if side==0 else 0)
		_stroke(860,y-41,1170,y-41,2,Color("d6b88a"))
		_text(860,y,120,["18:12","18:16","18:21"][i],30,Color("ae452b") if active else INK,false,true)
		_text(990,y,176,["末班船离岸","内闸开启","盐水到窑墙"][i],22,INK)
	_card(854,480,325,112,Color("dfedda"),14)
	_text(860,511,313,"内闸到窑墙  ·  五分钟" if ready_to_send() else "陶槽接通    %d / 5"%count,22,DARK,true,true)
	_text(860,556,313,"山脚的旧沟还在吗？" if ready_to_send() else ("沿着水头找下一道缺口。" if count>0 else "先让水从左下角流进来。"),20,DARK,true)
