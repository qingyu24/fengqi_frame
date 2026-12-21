extends RefCounted
# Isolated state-machine and input checks. Interactive player runs separately.
var slot="user://brook_%d.json"%OS.get_process_id()
var bad="user://unwritable_brook_%d/farm1.json"%OS.get_process_id()
var g
var b
var birds
var near=Vector2(14.06,-1.21)

func sync(at,n=1):
	assert(b.can_walk(at))
	g.hero.position=b.flat(at)
	g.dst=g.hero.position
	for k in n:b.sync(.04)

func play_notes():
	sync(b.xz(g.hero.position),100)
	assert(birds.playing and birds.heard==birds.score.size())
	for i in birds.score:
		assert(birds.key(b,KEY_1 if i==0 else KEY_2))
		sync(b.xz(g.hero.position),6)
func run(book):
	if not OS.has_feature("editor"):return
	g=book.game
	b=g.bay
	birds=b.ducks
	g.set_process(false)
	g.sounds.enabled=false
	g.save_path=slot
	g.story.m=2
	g.story.choices=[0,0]
	g.day=9
	g.mobile_ui=true
	sync(near)
	assert(not birds.focused() and birds.team.is_empty())
	g.story.m=3
	g.story.choices.append(0)
	sync(near,4)
	assert(birds.focused() and birds.primary(b)!="" and birds.team.size()==3)
	assert(birds.pos[1]!=birds.pos[2] and b.coast.wet(birds.pos[1]) and b.coast.wet(birds.pos[2]))
	assert(b.outing.partner==-1)
	assert(b.mark_region("F"))
	var dest=b.trail.focus
	for j in 60:sync(near.lerp(Vector2(14.2,11.),j/59.))
	assert(b.trail.focus==dest and not g.story.has("creek") and not g.locked)
	sync(near,10)
	b.unmark()
	assert(birds.hit(b,birds.UI.START.get_center())==38 and g.journal.guiding())
	b.outing.backlog.append("留在上条街的话")
	b.outing.timer=2.2
	b.trigger(38)
	assert(b.outing.backlog.is_empty() and b.outing.timer==0.)
	sync(near,90)
	assert(birds.immersed() and not g.journal.guiding() and not g.locked)
	assert(birds.score.size()==3 and birds.heard==3)
	var start=birds.score[0]
	b.trigger(39 if start else 40)
	assert(birds.heard==0 and birds.echo==0 and birds.playing)
	assert(birds.key(b,KEY_R))
	assert(birds.key(b,KEY_ESCAPE))
	assert(not birds.focused() and not birds.playing and g.journal.guiding())
	sync(Vector2(14.,8.))
	sync(near)
	assert(birds.key(b,KEY_F))
	g.save_path=bad
	play_notes()
	assert(not g.story.has("creek") and birds.playing and not birds.done())
	g.save_path=slot
	play_notes()
	assert(g.story.has("creek") and birds.state=="lead" and not birds.playing)
	print("BROOK_FIRST_OK solo, walk past, retain pin, journal, wrong note, cancel and retry")
	sync(Vector2(14.06,5.4),12)
	assert(birds.wait_for_me)
	sync(near,10)
	assert(birds.primary(b)=="吹哨等它")
	b.trigger(38)
	for k in 41:sync(near.lerp(Vector2(13.51,2.4),k/40.))
	assert(g.save_game())
	var stop=birds.pos[0]
	g.restore()
	b.new_day()
	sync(Vector2(13.51,2.4))
	assert(birds.wait_for_me and birds.pos[0].distance_to(stop)<.001)
	b.trigger(38)
	g.save_path=bad
	for j in 60:
		sync(Vector2(13.51,2.4).lerp(birds.BANK,j/59.))
		assert(b.can_walk(birds.pos[0]))
	sync(birds.BANK,50)
	assert(birds.error and not birds.done() and not g.story.creek.has("home"))
	g.save_path=slot
	b.trigger(38)
	sync(birds.BANK,24)
	assert(birds.done() and birds.state=="swim")
	sync(birds.BANK,210)
	assert(birds.state=="home" and not birds.immersed())
	for p in birds.pos:assert(b.coast.wet(p))
	g.restore()
	assert(int(birds.data(g).home)==9 and not birds.data(g).has("pause") and not birds.read_water(g,"农场东桥"))
	print("BROOK_SAVED_OK fast walk, loss, recall, interrupted save and resume, reunion rollback, three on water")
	var first=g.stock("fiber")
	for j in 9:
		g.day+=1
		b.new_day()
		sync(birds.BANK,12)
		assert(birds.primary(b)=="跟它对唱")
		var row=birds.GIFTS[j%3]
		var prev=g.stock(row[0])
		b.trigger(38)
		assert(birds.score.size()==(4 if j<2 else 5))
		if j==0:
			g.save_path=bad
			play_notes()
			assert(g.stock("fiber")==first and not birds.read_water(g,"农场东桥"))
			assert(int(birds.data(g).last)==9 and int(birds.data(g).visits)==0)
			g.save_path=slot
		play_notes()
		assert(g.stock(row[0])==prev+1 and not birds.playing)
		assert(birds.lilies.level==mini(j+1,3))
		assert(birds.read_water(g,"萤草河滩") and birds.read_water(g,"农场东桥") and birds.read_water(g,"磨坊溪潭"))
		assert(not birds.read_water(g,"浮灯内湖"))
		g.restore()
		b.new_day()
		sync(birds.BANK,65)
		assert(int(birds.data(g).visits)==j+1 and birds.primary(b)=="看看小鸭")
		b.trigger(38)
		sync(birds.BANK,31)
		assert(not birds.playing and g.stock(row[0])==prev+1)
		assert(birds.team[0].scale.x<=1.185)
		for duck in birds.team:assert(duck.transform.is_finite())
		for p in birds.pos:assert(b.coast.wet(p))
		b.trigger(42)
		sync(Vector2(28.,-.68),10)
		for v in birds.team:assert(not v.visible)
		assert(not birds.lilies.visible)
	assert(g.stock("fiber")==first+3)
	print("BROOK_VISITS_OK nine mornings, three flowers, growth cap, four/five tones, no double rewards")
	sync(birds.BANK,10)
	var ctx=b.near_water()
	assert(not ctx.is_empty() and b.coast.cast(b,ctx))
	for i in 4:await book.get_tree().process_frame
	var p=book.active
	assert(p.live_bank and p.angler.bank)
	for n in birds.team:assert(not n.visible)
	var prev=p.sport.aim
	p.life.assist=true
	assert(p.angler.knows_creek(p))
	for j in 3:
		for f in p.sport.schools:f.feeding=0.
		p.sport.schools[j].feeding=.82
		assert(p.angler.feeding_lure(p)==j)
	p.life.assist=false
	assert(not p.angler.knows_creek(p) and p.angler.feeding_lure(p)==-1)
	assert(prev==p.sport.aim)
	p._fish_action("close")
	for i in 6:await book.get_tree().process_frame
	for n in birds.team:assert(n.visible)
	assert(not g.locked)
	g.story.creek={"pause":[-500.,12.]}
	birds.start_day(b)
	assert(birds.state=="lost" and birds.pos[0]==birds.LOST)
	print("BROOK_FISH_OK three lures, free aim, two modes, casting lane and malformed checkpoint")
	book.get_tree().quit()
