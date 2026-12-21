extends RefCounted
const Pup=preload("res://harbour_pup.gd")
const Mail=preload("res://dawn_mail.gd")
const STOPS=[Vector2(19.41,25.18),Vector2(23.95,-1.25),Vector2(-3.28,-1.23)]
const NAMES=["浮灯渡口","烤炉街","农舍前"]
const TRAILS=[
	["白鹭林",Vector2(-1.5,-24),"herb","香草","一片香草粘在小麦的耳朵上。","顺着气味，找到了石头缝里的嫩芽。"],
	["烤炉街",Vector2(21.5,1.12),"wood","木材","货车走了，留下一截光滑的木头。","小麦叼了回来，等着你接住。"],
	["下湾旧园",Vector2(1.8,24),"orange","橘子","草窠里藏着一颗落果。","小麦闻了闻橘皮，连打两个喷嚏。"],
	["钟岬",Vector2(23.2,-23.6),"fiber","灯芯草","风把一根草吹得直响。","小麦蹲下来，一直听到钟响。"],
	["青瓷坡",Vector2(46.8,-1.25),"clay","陶泥","小麦在湿泥里留了一串爪印。","这一小块，正好带回去烧陶。"],
	["浮灯渡口",Vector2(20.2,24.5),"shell","贝壳","栈板缝里露出一点白。","小麦用爪子拨出了半枚扇贝壳。"]]
var dog
var today=-1
var crumbs=[]
var hot=Rect2()

static func available(g):
	return Mail.step(g)==3 and g.day>int(g.story.get("dawn_landed",0))

static func bond(g):
	return clampi(int(g.story.get("pup_days",0)),0,3)

static func greeted(g):
	return int(g.story.get("pup_last",-1))==g.day

static func follows(g):
	return bond(g)==3 and g.story.get("pup_follow",true)==true

static func stop(g):
	return clampi(bond(g)-int(greeted(g)),0,2)

func here(b):
	if follows(b.game) and is_instance_valid(dog):return b.xz(dog.position)
	return STOPS[stop(b.game)]

func near(b):
	return available(b.game) and b.xz(b.game.hero.position).distance_to(here(b))<1.65

static func find_of(g):
	return TRAILS[posmod(g.day,TRAILS.size())]

static func collected(g):
	return int(g.story.get("pup_treasure",-1))==g.day

static func scent(b):
	return follows(b.game) and not collected(b.game) and b.xz(b.game.hero.position).distance_to(find_of(b.game)[1])<1.85

func search(b):
	if not follows(b.game) or collected(b.game):return
	var row=find_of(b.game)
	b.mark_point({"target":"scent","title":row[0]+"的气味","zone":"","node":null,"npc":null,"pos":b.flat(row[1])})

func dig(b):
	var g=b.game
	if not scent(b) or not near(b):return false
	var old=g.market_snapshot()
	g.change_item(find_of(g)[2],1)
	g.story.pup_treasure=g.day
	if not g.save_game():
		g.market_restore(old)
		return false
	if b.guiding() and b.trail.focus.target=="scent":b.unmark()
	if dog:dog.cheer=1.5
	return true

func mark(b):
	if not available(b.game):return
	if near(b):open(b);return
	b.mark_point({"target":"puppy","title":"船尾的小狗","zone":"","node":null,"npc":null,"pos":b.flat(here(b))})

func change(b,toggle=false):
	var g=b.game
	if not near(b):return false
	var snapshot=g.market_snapshot()
	if toggle:
		if bond(g)<3:return false
		g.story.pup_follow=not follows(g)
	else:
		if greeted(g):return false
		g.story.pup_days=mini(3,bond(g)+1)
		g.story.pup_last=g.day
	if not g.save_game():
		g.market_restore(snapshot)
		return false
	if toggle and b.guiding() and b.trail.focus.target=="scent":b.unmark()
	crumbs.clear()
	if dog:dog.cheer=1.8
	return true

func tick(b,dt,at):
	hot=Rect2()
	var g=b.game
	if not available(g):
		if dog:dog.hide()
		return
	var base=STOPS[stop(g)]
	if not dog:
		if not follows(g) and at.distance_to(base)>16.:return
		dog=Pup.new()
		g.add_child(dog)
		dog.build(true)
	if today!=g.day or not follows(g):
		dog.position=b.flat(base)
		crumbs.clear()
		today=g.day
	var distance=b.xz(dog.position).distance_to(at)
	dog.visible=follows(g) or distance<16.
	if not dog.visible:return
	var speed=0.
	var face=at-b.xz(dog.position)
	if follows(g):
		if distance>7. or (not crumbs.is_empty() and crumbs.back().distance_to(at)>2.):
			crumbs.clear()
			dog.position=b.flat(at)
		if crumbs.is_empty() or crumbs.back().distance_to(at)>.115:crumbs.append(at)
		while crumbs.size()>16:crumbs.pop_front()
		if crumbs.size()>7 or distance>1.3:
			var origin=b.xz(dog.position)
			var next=origin.move_toward(crumbs.front(),dt*6.5)
			face=next-origin
			speed=face.length()/maxf(.001,dt)
			dog.position=b.flat(next)
			if next.distance_to(crumbs.front())<.025:crumbs.pop_front()
	if face.length()>.004 and distance<8.:
		dog.rotation.y=lerp_angle(dog.rotation.y,atan2(face.x,face.y),minf(1.,dt*10.))
	dog.pose(dt,speed)
	if scent(b) and speed<.3:dog.head.rotation.x=.36+.18*sin(dog.clock_time*7.)

func paint(b,u):
	if not dog or not dog.visible or not near(b) or b.game.photo or b.game.cam.is_position_behind(dog.position):return
	var p=b.game.cam.label_at(dog.position+Vector3.UP*1.48)
	if not Rect2(194,158,866,487).has_point(p):return
	if b.clear_sight.has_point(p):p.x=b.clear_sight.end.x+27.
	hot=Rect2(p-Vector2(34,32),Vector2(68,64))
	u.dot(p.x,p.y,23,Color("185b54"))
	u.dot(p.x,p.y,20,Color("ffb343") if scent(b) else Color("ffe9b2"))
	u.dot(p.x,p.y+5,8,Color("984b2b"))
	for j in 4:u.dot(p.x+j*7-10.5,p.y-(6 if j in [0,3] else 11),3.4,Color("984b2b"))

func open(b):
	if not near(b) or b.game.locked:return
	var book=b.game.book
	book.wipe()
	book.page=153
	var page=load("res://harbour_pet.gd").new()
	book.root.add_child(page)
	page.start(book)
