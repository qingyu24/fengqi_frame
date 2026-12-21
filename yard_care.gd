extends RefCounted
const D=preload("res://yard_log.gd")
const Bird=preload("res://yard_bird.gd")
const Shelter=preload("res://yard_shelter.gd")
const BASE=Vector3(-1.55,0,.34)
const BOARD=Rect2(0,0,1280,800)
const PAW=Rect2(178,216,392,360)
const NEST=Rect2(620,382,220,188)
var view:SubViewport
var stage
var bird
var grain=[]
var choice=-1
var done=true
var eat=-1.
var love=0.
var hop=0.
var pickup=0.
var tap=-9
var grab=""
var at=Vector2.ZERO
var start=Vector2.ZERO
var audio=preload("res://yard_calls.gd").new()
var dart=Vector3.ZERO
var pecks=0
const Stories=preload("res://yard_stories.gd")
var song=preload("res://yard_bell.gd").new()

func open(c):
	done=false
	if not view:
		var lite=c.game.compact or c.game.light_mode
		view=SubViewport.new()
		view.size=Vector2i(896,560) if lite else Vector2i(1280,800)
		view.own_world_3d=true
		view.gui_disable_input=true
		view.render_target_update_mode=SubViewport.UPDATE_ONCE
		if not lite:view.msaa_3d=Viewport.MSAA_2X
		c.add_child(view)
		var cam=Camera3D.new()
		view.add_child(cam)
		cam.projection=Camera3D.PROJECTION_ORTHOGONAL
		cam.size=4.48
		cam.far=17.
		cam.near=.5
		cam.position=Vector3(0,.64+7*sin(deg_to_rad(26.)),7*cos(deg_to_rad(26.)))
		cam.look_at(Vector3(0,.64,0))
		var env=Environment.new()
		env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color=Color("fff7ed")
		env.ambient_light_energy=.51
		env.background_mode=Environment.BG_COLOR
		env.background_color=Color("286961")
		env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
		env.tonemap_exposure=.793
		env.ssao_enabled=not lite
		env.ssao_radius=.398
		env.ssao_intensity=2.3
		cam.environment=env
		var sun=DirectionalLight3D.new()
		sun.rotation_degrees=Vector3(-47,-32,0)
		sun.light_color=Color("fff2df")
		sun.light_energy=1.06
		sun.shadow_normal_bias=.3
		sun.shadow_bias=.04
		sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.shadow_enabled=not lite
		sun.directional_shadow_max_distance=14
		view.add_child(sun)
		stage=Shelter.new()
		view.add_child(stage)
		stage.build(c.game,lite)
		for j in (9 if lite else 14):
			var p=c.game.ball(stage,0,0,0,.071,.056,.047,"fbc75b")
			p.hide()
			grain.append(p)
	pick(c)

func pause():
	if view and is_instance_valid(view):view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	audio.hush()
	release()
	done=true

func release():
	tap=-9
	grab=""

func pick(c):
	release()
	if choice!=c.index:
		if bird:
			view.remove_child(bird)
			bird.queue_free()
		bird=Bird.new()
		view.add_child(bird)
		choice=c.index
		bird.build(c.game,choice,c.game.compact or c.game.light_mode)
		bird.position=BASE
		bird.rotation.y=.57
		audio.play(c.game,choice,"greet")
	song.select(c,stage.bell)
	bird.wear(D.Pin.worn(c.life.birds[choice]))
	love=0.
	hop=.49
	eat=-1.
	pickup=0.
	c.remaining=0.
	stage.eggs(c.life.birds[choice].eggs if c.life.birds[choice].owned else 0)
	for p in grain:p.hide()
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	c.queue_redraw()

func react(c,action):
	var g=c.game
	match action:
		"pet":
			love=1.64
			audio.play(g,choice,"pet")
		"feed":
			eat=0.
			pecks=0
			var colors=[["fbc75b","ffe295"],["62a54b","bddd66"],["f17a28","ffb440"]][c.feed]
			var size=[Vector3(.071,.056,.047),Vector3(.113,.022,.058),Vector3(.088,.066,.068)][c.feed]
			for j in grain.size():
				grain[j].material_override=g.material(colors[j%2])
				grain[j].scale=size
			dart=Vector3(0,.02,.61).rotated(Vector3.UP,.57)+BASE
			audio.play(g,choice,"scatter")
		"adopt":
			hop=1.1
			audio.play(g,choice,"greet")
		"collect":
			stage.eggs(0)
			pickup=1.1
			audio.play(g,choice,"egg")

func step(c,dt):
	if done:return
	stage.step(c.elapsed)
	song.age+=dt
	song.step(c,stage.bell)
	var t=c.elapsed
	love=maxf(0.,love-dt)
	hop=maxf(0.,hop-dt)
	pickup=maxf(0.,pickup-dt)
	var pet=sin(love*PI/1.64)
	var wing=sin(hop*PI/1.11)
	var peck=0.
	if eat>=0.:
		eat+=dt
		var count=clampi(floori((eat-.68)/.46)+1,0,3)
		if count>pecks:
			audio.play(c.game,choice,"peck")
			pecks=count
		for i in grain.size():
			var p=grain[i]
			p.visible=eat<2. and i>=ceili(count*grain.size()/3.)
			if not p.visible:continue
			var k=clampf((eat-.012*i)/.38,0.,1.)
			var spot=dart+Vector3(cos(i*3.8)*.168,.022,sin(i*3.8)*.115)
			p.position=spot.lerp(Vector3(1.73,.69,1.88),1.-k)+Vector3.UP*.69*sin(k*PI)
			p.rotation=Vector3(i*2.,k*6.,i*.28)
		if eat>.46 and eat<1.88:peck=pow(sin((eat-.46)*PI/.46),2.)
		if eat>2.:eat=-1.
	bird.position=BASE+Vector3.UP*.065*wing
	bird.rotation.y=.57+sin(t*.97)*.097*(1.-peck)
	bird.pose(t,0.,peck,pet,maxf(wing,pet*.25))
	view.render_target_update_mode=SubViewport.UPDATE_ONCE

func action(c,key):
	var g=c.game
	var i=c.index
	var r=c.life.birds[i]
	if key in ["ring","bell"]:
		song.play(c)
	elif key=="street":
		var dst=Stories.target(g,i)
		if dst<0:return true
		if g.bay.residents.housed==dst:
			c._notice(Stories.who(dst)+"在屋里喝茶。等回到街上再去找人。")
			return true
		if not D.go(g,i):
			c._sync()
			c._notice("先在院里摸摸它或喂一份食物，再一起出门。",true)
			return true
		g.flock.call_delay=.15
		g.bay.mark_resident(dst)
		c._close()
	elif key=="keepsake":
		if r.get("keepsake")!=true or not r.owned:return true
		var before=g.market_snapshot()
		r.wearing=not D.Pin.worn(r)
		if c._save(before,("戴上" if r.wearing else "收起")+D.Pin.NAMES[i],false):
			bird.wear(r.wearing)
			hop=.8
	elif key=="walk":
		if not D.go(g,i):
			c._sync()
			c._notice("先回院子，摸摸它或喂一次再出门。",true)
			return
		g.flock.call_delay=.15
		g.bay.mark_point(D.place(g.bay,i))
		c._close()
	elif key=="stay":
		var dest=Stories.target(g,i)
		if D.stop(g):
			if dest>=0 and g.bay.trail.focus.get("resident")==dest:g.bay.unmark()
			hop=.6
			c._notice(D.NAMES[i]+" 留在家里了")
		else:
			c._sync()
			c._notice("回到农舍院子再让它留下。",true)
	elif key=="pat":
		if r.pet!=g.day:c._perform("pet")
		else:react(c,"pet")
	elif key=="basket":c._perform("collect")
	else:return false
	c.queue_redraw()
	return true

func gesture(c,e):
	if done:return false
	if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION:return true
	var finger=e is InputEventScreenTouch or e is InputEventScreenDrag
	if not finger and not e is InputEventMouse:return false
	var id=e.index if finger else -1
	if not finger and e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return false
	if e is InputEventScreenDrag or e is InputEventMouseMotion:
		if tap==-9:return false
		if id==tap:
			at=e.position
			c.queue_redraw()
		return true
	if tap==-9 and not e.pressed:return false
	if tap==-9:
		var key=c._hit(e.position)
		if not (key.begins_with("meal") or key in ["pat","basket"]):return false
		if c.menu_finger!=-1 or c.pressed!="":return true
		tap=id
		grab=key
		start=e.position
		at=start
		return true
	if tap!=id or e.pressed:return true
	at=e.position
	var key=grab
	release()
	if not e.canceled:
		if key.begins_with("meal"):
			if PAW.grow(68).has_point(at):
				c._perform(key)
				c._perform("feed")
			elif c._hit(at)==key:c._perform(key)
		elif key=="pat" and PAW.grow(40).has_point(at):action(c,key)
		elif key=="basket" and (NEST.has_point(at) or c._hit(at)=="collect"):action(c,key)
	c.queue_redraw()
	return true

func paint(c):
	var g=c.game
	var i=c.index
	var r=c.life.birds[i]
	var carry=D.leader(g)
	var away=g.bay.active!="A" and carry==i
	var here=g.bay.active=="A"
	var extra=D.found(g)
	var name=D.NAMES[i]
	var fg=c.PAPER
	var dark=Color("123d37f5")
	var honey=Color("ffcf70")
	c.draw_texture_rect(view.get_texture(),BOARD,false)
	c._card(38,35,330,73,dark,26)
	c.Art.icon(c,"egg",83,71,.8)
	c._text(118,70,118,"院子里",26,fg,false,true)
	c._text(213,70,136,"第 %d 天"%g.day,19,honey,true)
	c._pill("fish",490,40,131,60,"钓鱼",false,21)
	c._pill("craft",635,40,131,60,"手作",false,21)
	c._pill("close",786,40,132,60,"离开",true,21)
	if r.owned:
		
		if r.get("keepsake")==true:
			c._pill("keepsake",46,131,199,58,("摘下" if D.Pin.worn(r) else "戴上")+D.Pin.NAMES[i],false,20)
		var dest=Stories.target(g,i)
		if dest>=0:
			c._pill("street",46,201,206,57,"去找"+Stories.who(dest)+"  ›",true,20)
		elif Stories.stage(r)==3:
			c._pill("ring",46,201,206,57,"听听铜铃  ♪",true,20)
			c.zones.bell=Rect2(474,182,66,146)
		c.zones.pat=PAW
		if r.eggs>0:c.zones.basket=NEST
		var a=Vector2(380,239+3*sin(c.elapsed*2.))
		if love>0.:
			for j in 3:
				var left=love/1.64
				c._heart(a.x+(j-1)*56,a.y+45-145*(1.-left)+j*9,(14+j*3)*minf(1.,left*5))
		elif eat<0. and r.pet!=g.day:
			c._card(a.x-72,a.y-23,144,46,dark,22)
			c._text(a.x-68,a.y,136,"摸摸"+name,19,fg,true)
		if r.eggs>0 or pickup>0.:
			c._card(646,335,172,49,dark,23)
			c._text(650,359,164,("窝里有 %d 枚蛋"%r.eggs if r.eggs>0 else "收进背包了"),20,honey,true,true)
			if r.eggs>0:c.zones.basket=Rect2(620,335,220,230)
			if pickup>0.:
				var k=1.-pickup/1.1
				c.Art.icon(c,"egg",735+348*k,464-315*k-127*sin(PI*k),1.19-.43*k)
	c._card(943,38,303,721,Color("27151461"),31)
	c._card(943,31,303,721,c.PAPER,31,Color("fffcec"),3)
	c._text(971,84,106,name,33,c.BAY,false,true)
	if r.owned:
		c._heart(1137,86,11)
		c._text(1156,84,67,str(r.love),21,c.RED,false,true)
	else:c._text(1082,84,135,"等一个家",19,c.MUTE,true)
	c._text(972,134,244,["白羽母鸡","红羽母鸡","小黄鸭","绿头鸭"][i]+"   ·   "+("每天 1 枚蛋" if i<2 else "每天 2 枚蛋"),18,c.MUTE)
	c._stroke(966,166,1222,166,1.5,c.RULE)
	if r.owned:
		c._pill("pet",965,187,258,57,"再摸一摸" if r.pet==g.day else "摸摸"+name,false,21)
		var full=r.fed==g.day
		c._text(966,281,258,("明早能捡 %d 枚蛋"%c._yield_for(i) if full else "把食物拖到它面前"),19,c.MUTE,true)
		for j in 3:
			var x=960+89*j
			var id=c.FEEDS[j]
			var key="meal"+str(j)
			var n=g.sellable(id)
			var chosen=j==c.feed and not full
			c._card(x,307,82,97,Color("dbecd2") if chosen else c.PALE,14,c.TEAL if chosen else c.RULE,2)
			c.Art.icon(c,id,x+41,338,.71)
			c._text(x+2,380,78,["种子","香草","胡萝卜"][j]+" "+str(n),16,c.INK if n else c.RED,true)
			if not full:c.zones[key]=Rect2(x,307,82,97)
		var n=g.sellable(c.FEEDS[c.feed])
		c._pill("feed",965,423,258,63,"今天吃饱了" if full else ("喂一份"+c._label(c.FEEDS[c.feed]) if n else "换一种食物"),true,21,not full and n>0)
		c._pill("collect",965,502,258,61,"捡蛋 × %d"%r.eggs if r.eggs else "窝里还没有蛋",true,21,r.eggs>0)
		c._text(971,594,245,"背包里的蛋   "+str(g.stock("egg")),18,c.MUTE,true)
		if carry==i and here:
			c._pill("stay",966,620,257,44,"今天留在家里",false,17)
		var title="去"+D.STOPS[i]+"散步" if carry!=i else "再标一次路"
		if not here and carry!=i:title="回院子再出门"
		elif carry!=i and r.pet!=g.day and not full:title="先摸一摸再出门"
		elif extra:title="今天已收到礼物"
		c._pill("walk",965,674,258,61,title,true,19,not extra and (away or (here and (carry==i or r.pet==g.day or full))))
	else:
		c._bird(1092,277,i,1.8,1,true)
		c._text(963,381,260,["喜欢听锅盖响","爱在橘树下翻叶子","闻得到薄荷的香气","学得一口好汽笛"][i],19,c.BAY,true)
		c._text(962,457,262,"带回家后会在田边等你",18,c.MUTE,true)
		c._text(962,521,262,"随身有 %d 金"%g.gold,22,c.INK,true)
		var cost=c._adoption_cost(i)
		c._pill("adopt",965,618,258,79,"领养   ·   %d 金"%cost,true,23,g.gold>=cost)
	var tip=D.INVITE[i]
	if i==0 and D.Packet.hint(g)!="":tip=D.Packet.hint(g)
	elif D.Pin.hint(r,i)!="":tip=D.Pin.hint(r,i)
	elif not r.owned and g.gold<c._adoption_cost(i):tip="领养还差 %d 金。可以先去街上卖些收成。"%(c._adoption_cost(i)-g.gold)
	elif carry==i and extra:tip="今天已经收到一份礼物了。它还会陪着你，晚上就回窝。"
	elif r.owned and r.pet!=g.day and (r.love+1)%3==0:tip="再摸一次就满三次了。今天记得喂它，明早能多捡一枚蛋。"
	elif c.touch_ui==false and fmod(c.elapsed,14.)>9.:tip="方向键换鸡鸭    F 换食物    空格照料    V 去散步"
	if D.Pin.worn(r) and Stories.stage(r)<3:
		tip="带"+name+"去找"+Stories.who(Stories.target(g,i))+"，聊聊"+D.Pin.NAMES[i]+"。"
		if carry!=i and not here:tip="回到农场院子，可以带"+name+"去找"+Stories.who(Stories.target(g,i))+"。"
		elif carry!=i and r.pet!=g.day and r.fed!=g.day:tip="先摸摸"+name+"，再去找"+Stories.who(Stories.target(g,i))+"聊聊"+D.Pin.NAMES[i]+"。"
	elif Stories.stage(r)==3:tip=Stories.TITLES[i]+"   ·   点一下门口的铜铃"
	if c.remaining>0.:tip=c.toast
	c._card(58,590,832,55,dark,24)
	c._text(71,617,805,tip,20,honey if c.remaining>0. else fg,true)
	for k in 4:
		var x=43+221*k
		var q=c.life.birds[k]
		var key="bird"+str(k)
		c.zones[key]=Rect2(x,664,207,101)
		c._card(x,664,207,101,c.PAPER if i==k else dark,25,honey if i==k else Color("ffffff40"),3)
		c._bird(x+51,716,k,.76,1,q.owned)
		c._text(x+100,698,98,D.NAMES[k],22,c.BAY if i==k else fg,false,true)
		var status="等领养" if not q.owned else ("蛋 × %d"%q.eggs if q.eggs else ("同行中" if carry==k else ("吃饱了" if q.fed==g.day else "还没吃")))
		c._text(x+101,735,97,status,17,c.MUTE if i==k else honey)
	if grab.begins_with("meal") and start.distance_to(at)>11.:
		c._dot(at.x,at.y-23,38,fg)
		c.Art.icon(c,c.FEEDS[int(grab.right(1))],at.x,at.y-23,.98)
