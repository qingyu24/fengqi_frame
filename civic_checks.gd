extends "res://tide_checks.gd"
const C=preload("res://civic.gd")
const SLOT="user://civic27_qa.json"
const BROKEN="user://no_path_civic27/save.json"

func stage(v,label):
	for i in 190:
		if v.phase==label:return
		v._process(.05)
	assert(false,v.phase+" expected "+label)

func work(b,m,j=0,retry=false):
	var g=b.game
	var key=C.STEPS[m-14]
	C.start(b,key)
	await wait(b,5)
	var v=b.active
	assert(is_instance_valid(v))
	await snap(b,key+"_start")
	match m:
		14:
			drag(b,v.HANDLE,v.HANDLE+Vector2.DOWN*285)
			stage(v,"find")
			for i in [4,0,2,3,1]:
				drag(b,v.slip(i),v.slot(i))
				tick(v,14)
			stage(v,"compare")
			await snap(b,"printed")
			tap(b,v.PRINT if j==0 else v.DATE)
		15:
			drag(b,v.CENTER,v.CENTER+Vector2(144,31))
			tick(v,12)
			for i in 5:
				stage(v,"press")
				drag(b,v.seal(v.wanted()),v.CENTER)
				tick(v,21)
			stage(v,"display")
			tap(b,v.choice_rect(j).get_center())
		16:
			drag(b,v.GRIP,v.socket(j))
			stage(v,"bind")
			await snap(b,"tie")
			for i in 2:drag(b,v.tie(i),v.tie(i,true))
		17:
			drag(b,v.LAMP,v.MARK)
			stage(v,"seal")
			await snap(b,"backlit")
			drag(b,v.STAMP,v.WAX)
		18:
			for i in [2,0,3,1]:
				drag(b,v.grip(i),v.socket(i))
				tick(v,14)
			await snap(b,"reply")
	stage(v,"done")
	tick(v,35)
	await snap(b,key+"_done")
	if retry:g.save_path=BROKEN
	tap(b,v.NEXT.get_center())
	await wait(b)
	if retry:
		assert(not C.data(g).has(key))
		g.save_path=SLOT
		press(b,"重新保存")
		await wait(b)
	assert(C.data(g).has(key))
	if m==17:
		assert(not C.ready(g))
		press(b,"陪她去" if j==0 else "公示栏")
		assert(g.bay.guiding() and C.task(g)==("mail" if j==0 else "board"))
		assert(not C.near(g,C.task(g)))
		C.post(b,C.task(g))
		assert(not C.ready(g))
		b.walk_to_next_room()
		if retry:
			g.save_path=BROKEN
			press(b,"贴上" if j==1 else "投进")
			assert(not C.ready(g))
			g.save_path=SLOT
		press(b,"贴上" if j==1 else "投进")
	assert(C.reply(g,j if m!=18 else 0))

func revisit(b,k):
	C.mark(b,k)
	b.walk_to_next_room()
	await wait(b)
	assert(C.near(b.game,k) and b.game.locked)

func run(b):
	if not OS.has_feature("editor"):return
	var g=b.game
	g.mobile_ui=true
	g.save_path=SLOT
	g.sounds.enabled=false
	g.story.minimal=true
	g.story.m=14
	g.story.choices=[1,0,0,1,0,0,0,0,1,0,0,0,0,0]
	g.story.sites={"C":1,"B":1,"D":1,"E":1,"F":1,"G":1,"I":1}
	g.story.stamps=14
	assert(g.save_game())
	shots=true
	await wait(b,9)
	for m in range(14,19):
		var k=C.STEPS[m-14]
		var old=g.hero.position
		b.open_page(0)
		b.choose(0)
		assert(g.story.m==m and not C.allowed(g,k,"main"))
		b.open_page(1)
		var map=b.root.get_child(-1)
		assert(map._show_errand() and map.errand==C.point(g,k))
		if m==16:await snap(b,"nursery_atlas")
		map._go("walk")
		assert(g.hero.position==old and g.bay.guiding() and g.bay.route.is_empty())
		b.walk_to_next_room()
		assert(g.locked and C.near(g,k))
		press(b,C.ACT[m-14])
		await wait(b)
		var v=b.active
		tap(b,v.EXIT.get_center())
		await wait(b)
		assert(not g.locked and not C.data(g).has(k) and g.cam.current and g.hero.visible)
		b.open_page(0)
		await work(b,m,1,true)
		g.restore()
		assert(g.story.m==m and C.ready(g))
		if m<18:
			b.choose(0)
			assert(g.story.m==m)
		b.close()
		b.open_page(0)
		press(b,C.ACK[m-14])
		assert(g.story.m==m+1)
		b.close()
		await wait(b)
	assert(g.story.stamps==16)
	print("REGISTER_OK 5 physical errands, no remote completion, retry, saved alternate routes, 5 return slips")
	assert(g.story.register.graft.due==4)
	assert(C.next_date(2,1)==4 and C.next_date(5,1)==8 and C.next_date(5,0)==7)
	assert(not C.allowed(g,"lamps","visit"))
	g.command(2)
	await revisit(b,"lamps")
	var n=g.stock("fiber")
	press(b,"帮忙试灯")
	await wait(b)
	var v=b.active
	for i in 4:drag(b,v.grip(i),v.socket(i));tick(v,12)
	stage(v,"done")
	tap(b,v.NEXT.get_center())
	await wait(b)
	assert(g.stock("fiber")==n+2 and not C.allowed(g,"lamps","visit"))
	b.close()
	await revisit(b,"board")
	await snap(b,"board")
	press(b,"标出五碗架")
	b.walk_to_next_room()
	await wait(b,8)
	assert(b.active.review and b.active.choices==1)
	tap(b,b.active.EXIT.get_center())
	await wait(b)
	b.close()
	b.open_page(7)
	press(b,"沿途旧物")
	press(b,"更正存根")
	await wait(b)
	assert(b.active.review and b.active.amend)
	tap(b,b.active.EXIT.get_center())
	await wait(b)
	b.close()
	print("SIGNALS_OK repeat, daily cap, public name policy, proof review")
	for i in 2:g.command(2)
	await revisit(b,"graft")
	press(b,"到树下")
	await wait(b)
	v=b.active
	await snap(b,"ripe")
	assert(v.total==3)
	n=g.stock("orange")
	tap(b,v.fruit_pos(1))
	assert(v.picked.size()==1)
	tap(b,v.EXIT.get_center())
	await wait(b)
	assert(g.cam.current and g.hero.visible and g.stock("orange")==n)
	await revisit(b,"graft")
	press(b,"到树下")
	await wait(b)
	v=b.active
	for i in 3:tap(b,v.fruit_pos(i))
	assert(v.phase=="basket")
	g.save_path=BROKEN
	tap(b,v.NEXT.get_center())
	await wait(b)
	assert(g.stock("orange")==n)
	g.save_path=SLOT
	press(b,"重新保存")
	g.restore()
	assert(g.stock("orange")==n+3 and C.tree(g).crops==1 and not C.allowed(g,"graft","visit"))
	b.close()
	for i in 3:g.command(2)
	await revisit(b,"graft")
	press(b,"到树下")
	await wait(b)
	v=b.active
	tap(b,v.BIRD.get_center())
	tap(b,v.NEXT.get_center())
	await wait(b)
	assert(g.stock("orange")==n+3 and C.tree(g).birds==g.day+1)
	b.close()
	g.command(2)
	await revisit(b,"graft")
	press(b,"看白鹭")
	await wait(b)
	v=b.active
	await snap(b,"egret")
	var seeds=g.stock("tsd")
	tap(b,v.guest())
	tap(b,v.NEXT.get_center())
	await wait(b)
	g.restore()
	assert(g.stock("orange")==n+4 and g.stock("tsd")==seeds+2 and C.tree(g).crops==2 and g.cam.current)
	b.close()
	for i in 3:
		g.command(2)
		await revisit(b,"lamps")
		n=g.stock("fiber")
		press(b,"替晚船引路")
		await wait(b)
		v=b.active
		assert(v.phase=="watch" and v.tune.size()==3+g.day%3)
		var seq=v.tune.duplicate()
		tick(v,31)
		if i==0:await snap(b,"guide")
		tap(b,v.EXIT.get_center())
		await wait(b)
		await revisit(b,"lamps")
		assert(g.stock("fiber")==n and C.allowed(g,"lamps","visit"))
		press(b,"替晚船引路")
		await wait(b)
		v=b.active
		assert(seq==v.tune)
		stage(v,"echo")
		if i==0:
			tap(b,v.socket((seq[0]+1)%4))
			assert(v.beat==0 and v.light_hint())
			await snap(b,"hint")
		for j in seq.size():
			if i==1:v._key(KEY_1+seq[j])
			else:tap(b,v.socket(seq[j]))
			assert(v.beat==j+1)
			if j==0:
				if i==1:v._key(KEY_R)
				else:tap(b,v.NEXT.get_center())
				assert(v.phase=="watch")
				stage(v,"echo")
				assert(v.beat==1)
		stage(v,"done")
		if i==2:g.save_path=BROKEN
		tap(b,v.NEXT.get_center())
		await wait(b)
		if i==2:
			assert(g.stock("fiber")==n)
			g.save_path=SLOT
			press(b,"重新保存")
			await wait(b)
		assert(g.stock("fiber")==n+(2 if i==0 else 3) and not C.allowed(g,"lamps","visit"))
		b.close()
	print("FLAGSHIP_OK 3 lengths, replay, persistence, error assist, cancel, daily cap, failed save")

	await revisit(b,"graft")
	b.close()
	g.story.erase("register")
	assert(C.tree(g).choice==1 and C.allowed(g,"graft","visit"))
	print("GRAFT_OK season, rain, partial cancel, harvest retry, fruit once, bird seeds, camera, old choice")
	b.get_tree().quit()

