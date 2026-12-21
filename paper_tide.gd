extends RefCounted
# A single save record belongs to the farm. No wall-clock timers or daily reset.
const KEY="river_post"
const NAMES=["蓝窗","红帆","橘灯"]
const INK=["247aa0","c75036","d68b24"]
const REPLY=[
	"我把窗框补漆剩下的蓝，刷在了信箱上。\n今早，送面包的船头一次没吹哨问路。\n你的画，我贴在了窗里。\n\n住在船上的阿禾",
	"我娘从旧帆上裁了个三角，缝在船头。\n她说风一吹，远远就认得出家。\n今天她自己去桥上取了信。\n\n住在船上的阿禾",
	"我把床头的小灯挪到了舷窗前。\n夜船经过时，也朝我亮了两下灯。\n小时候，我爹收网回家就打这个信号。\n\n住在船上的阿禾"]
const PLACE=Vector2(9.73,-.52)
var boat
var ribbon
var badge
var marker
var porch
var garden=preload("res://floating_garden.gd").new()
var painted=-1
var last_day=-1
var elapsed=0.
var leaving=-1.
var rang=false
var second=-1.
var hot=Rect2()

static func record(g):
	var row=g.story.get(KEY,{})
	if not row is Dictionary:return {}
	for k in ["day","seal","copy"]:
		if typeof(row.get(k)) not in [TYPE_FLOAT,TYPE_INT] or int(row[k])!=row[k]:return {}
	if row.day<2 or row.day>g.day or row.seal<0 or row.seal>2 or row.copy<0 or row.copy>2:return {}
	return row

static func stage(g):
	if g.day<2:return -1
	var r=record(g)
	if r.is_empty():return 0
	if r.day==g.day:return 1
	return 2 if r.copy==0 else 3

static func save(g,seal,copy):
	if seal not in [0,1,2] or copy not in [0,1,2]:return false
	var prev=record(g)
	if copy==0:
		if stage(g)!=0:return false
	elif stage(g)!=2 or int(prev.seal)!=seal:return false
	var had=g.story.has(KEY)
	var old=g.story.get(KEY)
	g.story[KEY]={"day":g.day if copy==0 else int(prev.day),"seal":seal,"copy":copy}
	if copy>0:g.story[KEY].placed=g.day
	if g.save_game():return true
	if had:g.story[KEY]=old
	else:g.story.erase(KEY)
	return false

# Double-sided folds so the sail is readable from the reverse approach.
func fold(root,pts,tint):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in [0,1,2,2,1,0]:st.add_vertex(pts[i])
	st.generate_normals()
	var part=MeshInstance3D.new()
	part.mesh=st.commit()
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(tint)
	m.emission_enabled=true
	m.emission=m.albedo_color
	m.emission_energy_multiplier=.34
	m.roughness=.94
	part.material_override=m
	root.add_child(part)

func emblem(g,holder,k):
	var a=g.group(holder)
	g.box(a,0,0,0,.52,.55,.085,"ffedc0")
	g.box(a,0,0,.048,.445,.47,.028,INK[k])
	if k==0:
		g.box(a,0,0,.08,.045,.44,.025,"fff4d2")
		g.box(a,0,.02,.08,.42,.045,.025,"fff4d2")
	elif k==1:
		fold(a,[Vector3(-.14,-.09,.08),Vector3(.09,.18,.08),Vector3(.09,-.09,.08)],"fff2d6")
		g.box(a,0,-.14,.08,.34,.04,.035,"fff4d2")
	else:
		g.ball(a,0,-.015,.076,.32,.3,.078,"*ffbc48")
		g.ball(a,.045,.14,.085,.16,.065,.05,"487540").rotation.z=.48
	g.batch(a)
	return a

func build(g):
	boat=g.group(g)
	boat.name="RiverPost"
	for side in [-1.,1.]:
		var p=Vector3(0,.01,side*.205)
		var end=Vector3(side*.59,.31,0)
		fold(boat,[Vector3(-.606,.33,0),p,Vector3(.606,.33,0)],"fff3c8" if side>0 else "d69b60")
		fold(boat,[p,end,Vector3(0,.01,-side*.205)],"ebb265")
	fold(boat,[Vector3(-.47,.333,0),Vector3(.32,.835,0),Vector3(.32,.333,0)],"fff6d8")
	fold(boat,[Vector3(-.32,.388,.012),Vector3(.26,.76,.012),Vector3(.26,.388,.012)],"de543a")
	g.tube(boat,.34,.58,0,.038,.82,"814724")
	ribbon=g.group(boat,Vector3(.34,.94,0))
	fold(ribbon,[Vector3.ZERO,Vector3(-.42,-.07,0),Vector3(0,-.18,0)],"ffb439")
	g.ball(boat,.34,1.,0,.106,.106,.106,"*ffe797")
	g.ball(boat,0,.21,.136,.144,.14,.089,"c84129")
	boat.hide()

func refresh(g):
	if not is_instance_valid(boat):build(g)
	var r=record(g)
	var step=stage(g)
	var k=int(r.get("seal",0))
	var key=step*100+k*10+int(r.get("copy",0))
	if g.day!=last_day or key!=painted:
		for item in [badge,marker,porch]:
			if is_instance_valid(item):
				item.hide()
				item.queue_free()
		badge=null
		marker=null
		porch=null
		rang=false
		second=-1.
		leaving=-1.
		last_day=g.day
		painted=key
		if step>=1:
			badge=emblem(g,boat,k)
			badge.position=Vector3(.082,.506,.033)
			badge.scale=Vector3.ONE*.53
			marker=g.group(g,Vector3(9.91,.015,.18))
			g.tube(marker,0,.85,0,.079,1.73,"775337")
			g.rod(marker,Vector3(-.06,1.65,0),Vector3(.78,1.65,0),.084,"98623e")
			g.tube(marker,.42,1.54,0,.033,.24,"bb823e")
			var tab=emblem(g,marker,k)
			tab.position=Vector3(.42,1.19,0.)
			tab.scale=Vector3.ONE*1.27
			g.ball(marker,.42,.82,0,.099,.118,.099,"*ffca62")
			if step==3:
				porch=g.group(g,Vector3(-.59,1.31,-1.81) if int(r.copy)==1 else Vector3(5.72,.91,.077))
				if int(r.copy)==1:
					g.rod(porch,Vector3(0,-1.31,0),Vector3(0,.38,0),.094,"80502c")
					g.ball(porch,0,.38,0,.17,.14,.17,"dfad49")
				else:
					g.tube(porch,0,.326,0,.037,.18,"faba57")
				var twin=emblem(g,porch,k)
				twin.position.z=.07
				twin.scale=Vector3.ONE*1.19
				twin.rotation.y=.2
	return step

func tick(b,dt,hero):
	hot=Rect2()
	var g=b.game
	if g.day<2 and not is_instance_valid(boat):return
	var step=refresh(g)
	garden.tick(b,record(g),dt)
	var d=hero.distance_to(PLACE)
	if is_instance_valid(marker):marker.visible=d<18.
	if is_instance_valid(porch):porch.visible=porch.position.distance_to(g.hero.position)<17.
	if step==3:elapsed+=dt
	if d>12. or step<0 or step==3:
		boat.hide()
		rang=false
		leaving=-1.
		second=-1.
		return
	elapsed+=dt
	if leaving>=0.:
		leaving+=dt
		if leaving>2.7:leaving=-1.
	boat.visible=step!=1 or leaving>=0.
	if not boat.visible:return
	var run=maxf(0.,leaving)
	boat.position=Vector3(9.69+.085*sin(elapsed*1.9)-run*.28,-.221+.033*sin(elapsed*3.2),1.12+.12*cos(elapsed*1.68)+run*run*.57)
	boat.rotation=Vector3(.07*sin(elapsed*2.1),.21+.19*sin(elapsed)+run*.46,.076*sin(elapsed*2.5))
	boat.scale=Vector3.ONE*(1.-smoothstep(2.12,2.68,run))
	ribbon.rotation.y=sin(elapsed*6.)*.34
	if d>7.:rang=false
	if not rang and d<3.28 and step in [0,2] and not g.photo and not g.overview:
		rang=true
		second=.245
		g.sounds.play("ding",-21.,1.19)
	elif second>0.:
		second-=dt
		if second<=0.:g.sounds.play("ding",-24.,1.50 if step==0 else .94)

func at_home(b):
	return is_instance_valid(porch) and porch.visible and b.active=="A" and b.xz(porch.position).distance_to(b.xz(b.game.hero.position))<2.88 and not b.game.cam.is_position_behind(porch.position)

func available(b):
	var g=b.game
	if at_home(b):return not (g.photo or g.overview or g.tour or b.on_way() or b.guiding() or g.furrow.running)
	return is_instance_valid(boat) and boat.visible and leaving<0. and not g.photo and not g.overview and not b.on_way() and not b.ducks.focused() and not (b.guiding() and b.trail.arrived and b.trail.focus.target!="river_letter") and b.xz(g.hero.position).distance_to(PLACE)<2.32 and not g.cam.is_position_behind(boat.position)

func paint(b,u):
	if not available(b):return
	if at_home(b):
		var home=b.game.cam.label_at(porch.position+Vector3(0,0,.12))
		if not Rect2(193,204,901,392).has_point(home) or b.clear_sight.has_point(home):return
		hot=Rect2(home-Vector2(31,31),Vector2(62,62))
		if is_instance_valid(garden.envelope) and garden.envelope.visible:
			var letter=b.game.cam.label_at(garden.envelope.position)
			if home.distance_to(letter)<78.:hot=hot.merge(Rect2(letter-Vector2(26,21),Vector2(52,42)))
		u.draw_arc(home,34.+2.*sin(elapsed*3.),0.,TAU,42,Color("ffe5a988"),2,true)
		return
	var p=b.game.cam.label_at(boat.position+Vector3.UP*.42)
	if not Rect2(294,197,744,418).has_point(p) or b.clear_sight.has_point(p):return
	hot=Rect2(p-Vector2(41,44),Vector2(82,88))
	var t=p+Vector2(36,-40+sin(elapsed*3.)*3.)
	u.dot(t.x,t.y,18,Color("15423c"))
	u.dot(t.x,t.y,15,Color("ffe7a3"))
	u.pill(t.x-9,t.y-6,18,13,Color("fff9e0"),2,Color("9d542e"))
	u.stroke(t.x-8,t.y-5,t.x,t.y+1,1.7,Color("9d542e"))
	u.stroke(t.x,t.y+1,t.x+8,t.y-5,1.7,Color("9d542e"))
	hot=hot.merge(Rect2(t-Vector2.ONE*19,Vector2.ONE*38))

func open(b):
	if not available(b):return
	if b.guiding() and b.trail.focus.target=="river_letter":b.unmark()
	var book=b.game.book
	book.wipe()
	book.page=150
	var panel=preload("res://river_letter.gd").new()
	book.root.add_child(panel)
	panel.start(book,self)
