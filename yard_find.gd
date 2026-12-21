extends "res://conversation_page.gd"
## Keep the live street, outfit, weather and companion in frame.
const D=preload("res://yard_log.gd")
const Art=preload("res://life_art.gd")
var lens=preload("res://pavement_camera.gd").new()
var i
var timer=0.
var gift
var taking=-1.
var special=false
var tray
var other
var earned=false
var visit=""
var error=""
var bird
var old_bird
var old_fov=0.
var centre

func start(book,bird_id):
	b=book
	g=b.game
	i=bird_id
	size=Vector2(1280,800)
	if D.leader(g)!=i or D.found(g) or not g.bay.at_point(D.place(g.bay,i)):
		b.close()
		return
	bird=g.flock.actors[i]
	old_bird=bird.transform
	old_fov=g.cam.fov
	lens.game=g
	lens.active=true
	lens.old_camera=g.cam.transform
	lens.old_body=g.body.transform
	lens.old_lens=g.cam.attributes
	lens.old_sky=g.cam.environment
	lens.old_near=g.cam.near
	lens._save(g.pilot)
	for n in g.bay.residents.all:lens._hide(n.actor)
	lens._hide(g.cursor)
	centre=g.hero.position+Vector3(.65,0,.53)
	lens.centre=centre+Vector3.UP*.97
	lens._clear_path(g)
	g.cam.fov=34.
	g.cam.attributes=g.cam.attributes.duplicate()
	g.cam.attributes.dof_blur_far_distance=7.34
	g.cam.attributes.dof_blur_far_transition=2.31
	g.cam.attributes.dof_blur_near_enabled=false
	g.cam.attributes.dof_blur_amount=.13
	lens._light(centre+Vector3(.1,2.46,1.85),Color("ffdec0"),.77,5.4)
	gift=g.group(g)
	special=i==0 and D.Packet.ready(g)
	match -1 if special else i:
		-1:
			D.Packet.roll(g,gift)
			tray=g.group(g)
			tray.position=centre+Vector3(.016,.019,.57)
			D.Packet.board(g,tray)
			other=g.group(g)
			_packet(other)
			g.batch(other)
			other.position=tray.position+Vector3(-.345,.155,0)
		0:_packet(gift)
		1:
			g.ball(gift,0,.18,0,.412,.365,.403,"f59218")
			g.ball(gift,.087,.374,0,.24,.06,.107,"4b953d").rotation.z=.32
		2:
			for j in range(-1,2):
				g.rod(gift,Vector3.ZERO,Vector3(.107*j,.394,.055*j),.017,"49794b")
				for h in 4:
					var side=-1 if h%2 else 1
					g.ball(gift,.079*j+side*.052,.169+h*.063,.052*j,.134,.085,.061,"87bf53" if h%2 else "60a64f").rotation.z=.58*side
			g.tube(gift,0,.086,0,.142,.047,"d4743b")
		3:
			for j in range(-4,5):
				g.ball(gift,j*.036,.188-abs(j)*.015,0,.075,.349,.129,"ffb88c" if j%2 else "ffe6c3").rotation.z=-j*.233
	g.batch(gift)
	zones={"close":Rect2(1075,36,164,63),"present":Rect2(892,639,281,88)}
	if special:
		zones.seeds=Rect2(671,644,232,76)
		zones.present=Rect2(931,644,256,76)
	_position(0.)
	g.flock.calls.play(g,i,"greet")

func _position(dt):
	var k=smoothstep(.02,.91,timer)
	g.cam.position=centre+Vector3(-.15,4.06-.68*k,6.24-.45*k)
	g.cam.look_at(centre+Vector3(0,.59,.12))
	var meet=0. if taking<0. else smoothstep(.0,.62,taking)
	var bend=0. if taking<0. else sin(PI*minf(1.,taking/1.03))
	var blink=clampf(absf(fposmod(timer+.48,2.64)-.15)*13.,.038,1.)
	for eye in g.eyes:g.pilot.set_bone_pose_scale(eye,Vector3(1.,blink,1.))
	g.body.position=centre-g.hero.position+Vector3(-.78+.21*bend,0,0)
	g.body.rotation.y=.98
	g.pilot.set_bone_pose_position(g.pelvis,Vector3(0,.51-.073*bend,.001))
	g._pose(g.chest,.16+.61*bend)
	g._pose(g.head,.32-.48*bend+.046*sin(timer*3.2))
	for j in 2:
		var side=j*2-1
		g._pose(g.legs[j][0],-.26*bend,.095*side,.018*side)
		g._pose(g.legs[j][1],.51*bend)
		g._pose(g.legs[j][2],-.25*bend)
		g._pose(g.arms[j][0],-.15-.37*bend-.52*meet,0.,side*.148)
		g._pose(g.arms[j][1],-.17-.66*meet)
		g._pose(g.arms[j][2],.068)
	var peck=0. if taking>=0. else pow(maxf(0.,sin(timer*5.6)),4.)
	bird.position=centre+Vector3(.79,.071*bend,.17)
	var turn=smoothstep(.44,1.18,taking) if earned else 0.
	bird.rotation.y=-.95+.31*meet+turn*(.89+.12*sin(timer*2.3))
	bird.pose(timer,0.,peck,bend,bend)
	var base=centre+Vector3(.31,.024,.56)
	if tray:base=tray.position+Vector3(.21 if special else -.345,.155,0)
	gift.position=base.lerp(centre+Vector3(-.35,.934,.32),meet)
	gift.scale=Vector3.ONE*(1.-smoothstep(.43,.65,taking))
	gift.visible=taking<.64
	if visit=="" and tray:
		zones.item=Rect2(g.cam.label_at(gift.position+Vector3.UP*.2)-Vector2(51,56),Vector2(109,115))
		zones.packet=Rect2(g.cam.label_at(other.position+Vector3.UP*.17)-Vector2(45,48),Vector2(87,96))
	elif visit=="":zones.item=Rect2(g.cam.label_at(gift.position+Vector3.UP*.17)-Vector2(75,71),Vector2(150,142))

func _process(dt):
	if not live:return
	timer+=dt
	if taking>=0.:taking+=dt
	_position(dt)
	queue_redraw()

func dispose():
	if not live:return
	if is_instance_valid(bird) and old_bird!=null:bird.transform=old_bird
	for prop in [gift,other,tray]:
		if is_instance_valid(prop):prop.queue_free()
	if lens.active:
		g.cam.fov=old_fov
		lens.restore()
	super.dispose()

func _exit_tree():
	if live:dispose()

func _input(e):
	if live and e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_E,KEY_ENTER,KEY_SPACE]:
		get_viewport().set_input_as_handled()
		act("present" if visit=="" else "again")
		return
	super._input(e)

func act(key):
	if not live:return
	if key=="close" or key=="again":
		b.close()
		return
	if key=="home":
		b.close()
		g.bay.mark_region("A")
		return
	if key=="packet":key="seeds"
	if visit!="" or key not in ["present","item","seeds"]:return
	if key=="seeds" and not special:return
	var loaf=special and key!="seeds"
	var known=D.Pin.record(g,i).get("keepsake")==true
	if not D.collect(g,i,loaf):
		error="没能存下，礼物还在。请再试一次。"
		return
	error=""
	visit=D.MEMORY[i] if g.story.life.birds[i].visits==1 else D.SECOND[i]
	if special:
		visit="何满笑了，原来那包种子还能发芽。面团盯着面包，歪了歪头。" if loaf else "何满又包了两粒种子。下回带面团来，给你留一炉热的。"
		if not loaf:
			var tmp=gift
			gift=other
			other=tmp
			other.position=tray.position+Vector3(.21,.155,0)
		special=loaf
	elif i==0:
		visit="何满从窗沿取下一包菜籽。种下第一粒时，记得插上小鸡牌。" if g.story.life.birds[0].visits==1 else ("何满把纸包裹了两层。雨天种下去，泥土自己会抱住种子。" if g.day%5==4 else D.SECOND[0])
	var rec=D.Pin.record(g,i)
	earned=not known and rec.get("keepsake")==true
	if earned:
		bird.wear(true)
		visit=D.Pin.STORY[i]
	elif known and i>0 and rec.visits%2==1:visit=D.Pin.LATER[i]
	elif not known and i>0 and rec.visits==1:visit=D.MEMORY[i].split("。")[0]+"。"+D.Pin.ASK[i]
	zones.erase("seeds")
	zones.erase("packet")
	taking=0.
	g.flock.calls.play(g,i,"pet")
	zones.erase("item")
	zones.erase("present")
	zones.home=Rect2(931,644,256,76)
	zones.again=Rect2(671,644,232,76)

func _button(key,title,fill,col):
	var r=zones[key]
	_card(r.position.x,r.position.y,r.size.x,r.size.y,fill.lightened(.14) if pressed==key else fill,25)
	_text(r.position.x,r.get_center().y,r.size.x,title,23,col,true,true)

func _draw():
	if not live:return
	var ink=Color("143e38")
	var green=Color("116357")
	var milk=Color("fff7db")
	_card(42,36,362,65,Color("153e38ec"),25)
	_text(59,68,328,D.NAMES[i]+"的脚印    /    "+D.STOPS[i],22,milk,true,true)
	_button("close","离开",ink,PALE)
	_card(55,604,1170,166,Color("24201366"),36)
	_card(55,595,1170,166,milk,36,PALE,3)
	_dot(135,679,56,Color("f4db9f"))
	Art.icon(self,"bread" if special else D.ITEMS[i],135,676,1.08)
	if earned:
		_card(427,36,322,65,Color("ffde98"),25)
		_text(430,68,316,"新饰物   ·   "+D.Pin.NAMES[i],23,ink,true,true)
	var label="小鸡面包 × 1" if special else D.FIND[i]
	_text(216,633,425,label if visit=="" else "收好了    "+label,25,green,false,true)
	if special and visit=="":
		_text(216,679,427,error if error!="" else "「那块小鸡牌下，真长出胡萝卜了？」",21,INK)
		_text(216,716,427,"何满揭开布巾。今天想带哪样回去？",21,INK)
		_button("seeds","再种两粒",Color("efdbac"),ink)
		_button("present","拿面包",green,milk)
	elif visit=="":
		_text(216,688,638,error if error!="" else D.NAMES[i]+"停下了脚步，把一样东西推到你面前。",24,INK)
		_button("present","收好礼物",green,milk)
	else:
		var text=visit
		var split=text.find("。」")+2 if "。」" in text else text.find("。")+1
		_text(216,679,428,text.left(split),22,INK)
		_text(216,716,428,text.substr(split),22,INK)
		_button("again","接着逛",Color("efdbac"),ink)
		_button("home","标出回家的路",green,milk)

func _packet(p):
	g.box(p,0,.159,0,.313,.32,.18,"e99a39")
	g.box(p,0,.26,0,.33,.043,.194,"fff1c9")
	g.box(p,0,.332,0,.287,.052,.153,"ab6234")
	g.ball(p,0,.12,.1,.18,.15,.026,"fff7df")
	for j in [-1,1]:
		g.ball(p,.03*j,.126,.12,.053,.081,.015,"4e904a").rotation.z=-.74*j
