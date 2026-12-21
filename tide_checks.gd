extends RefCounted
const T=preload("res://tide_marks.gd")
const FILE="user://flow25_qa.json"
const BAD="user://no_path_flow25/save.json"
var shots=false

func wait(b,n=3):
	for i in n:await b.get_tree().process_frame
func snap(b,tag):
	if shots:await b.capture(tag)
func press(b,title):
	for c in b.root.get_children():
		if c is Button and title in c.text:
			c.pressed.emit()
			return
	assert(false,"missing "+title)
func tap(b,p):
	for s in ["down","up"]:b.send_finger(2,p,s)
func drag(b,p,q):
	b.send_finger(2,p,"down")
	for i in range(1,25):b.send_finger(2,p.lerp(q,i/24.),"drag")
	b.send_finger(2,q,"up")
func tick(v,n=30):
	for i in n:v._process(.05)

func plate(b,kind="plate"):
	T.start(b,kind)
	await wait(b)
	var v=b.active
	tick(v,15)
	await snap(b,kind+"_start")
	for i in 4:
		for j in 4:
			if v.turns[i]==0:break
			tap(b,v.grip(i))
			tick(v,6)
		drag(b,v.grip(i),v.socket(i))
		tick(v,6)
		assert(v.filled[i])
	tick(v,25)
	if kind=="plate":
		assert(v.phase=="align")
		await snap(b,"blue")
		for i in 2:drag(b,v.pin(i),v.water(i))
		tick(v,26)
	assert(v.phase=="done")
	await snap(b,kind+"_done")
	tap(b,v.NEXT.get_center())
	await wait(b)
	assert(not is_instance_valid(b.active))

func rescue(b,n,fail=false):
	await wait(b)
	var v=b.active
	var d=v.duck
	assert(d and d.phase=="seek")
	tick(v,11)
	await snap(b,"jar")
	tap(b,d.JAR)
	tick(v,40)
	assert(d.near(v))
	await snap(b,"which")
	tap(b,d.BELL.get_center() if n==0 else d.WATER.get_center())
	assert(d.phase=="lead" and d.choice==n)
	tick(v,4)
	tap(b,d.BANK)
	tick(v,26)
	assert(d.ready(v))
	await snap(b,"bank")
	tap(b,v.ACT_RECT.get_center())
	assert(d.phase=="rush")
	tap(b,d.JAR)
	tick(v,27)
	assert(d.near(v))
	if fail:
		b.game.save_path=BAD
		tap(b,v.ACT_RECT.get_center())
		assert(not T.rescued(b.game))
		b.game.save_path=FILE
	tap(b,v.ACT_RECT.get_center())
	tick(v,12)
	assert(T.rescued(b.game) and b.state.mine.duck.choice==n)
	await snap(b,"saved")
	tick(v,45)
	await snap(b,"echo")

func run(b):
	if not OS.has_feature("editor"):return
	shots=true
	var g=b.game
	var bay=g.bay
	g.save_path=FILE
	g.mobile_ui=true
	g.sounds.enabled=false
	g.story.minimal=true
	g.story.m=8
	g.story.choices=[0,1,0,1,0,0,0,1]
	g.story.sites={"B":1,"C":1,"D":1,"E":1,"F":1}
	g.story.stamps=10
	assert(g.save_game())
	await wait(b,8)
	assert(not T.can(g,"plate") and T.install(g,{"rows":[0],"level":1},1)==-1)
	b.open_page(0)
	b.choose(1)
	assert(g.story.m==8)
	press(b,"标出青瓷窑")
	b.walk_to_next_room()
	assert(bay.at_site("G") and b.page==14)
	press(b,"接过四块")
	await wait(b)
	tap(b,b.active.EXIT.get_center())
	await wait(b)
	assert(not T.has_plate(g) and not g.locked)
	b.open_page(14)
	g.save_path=BAD
	await plate(b)
	assert(not T.has_plate(g) and not g.story.sites.has("G") and g.stock("clay")==0)
	g.save_path=FILE
	press(b,"重新保存")
	assert(T.has_plate(g) and g.story.stamps==11 and g.stock("clay")==3)
	assert(not T.can(g,"plate") and not T.can(g,"practice"))
	b.close()
	g.restore()
	b.open_page(7)
	press(b,"旧盘")
	await wait(b)
	assert(b.active.review and b.active.phase=="done")
	tap(b,b.active.NEXT.get_center())
	await wait(b)
	assert(b.page==7 and g.story.stamps==11)
	b.open_page(0)
	press(b,"翻开闸簿")
	await wait(b)
	var board=b.active
	assert(g.story.m==8 and not board.ready_to_send())
	for j in 5:
		for k in 4:
			if board.connected(j):break
			tap(b,board.center(j))
			tick(board,6)
		assert(board.connected(j))
	tick(board,60)
	assert(board.ready_to_send())
	tap(b,board.SEND.get_center())
	await wait(b)
	assert(g.story.m==9 and g.story.porcelain.channel==0)
	print("PLATE_OK remote, rotation, salt, retry, reread, once")
	b.choose(0)
	assert(g.story.m==9)
	press(b,"标出矿洞入口")
	b.walk_to_next_room()
	await wait(b)
	assert(bay.at_site("H") and b.active.stage==1)
	tap(b,b.active.EXIT_RECT.get_center())
	await wait(b)
	assert(not T.rescued(g))
	b.open_page(6)
	await rescue(b,0,true)
	assert(g.stock("stone")==1 and g.stock("copper")==1)
	tap(b,b.active.EXIT_RECT.get_center())
	await wait(b)
	g.restore()
	b.open_page(6)
	assert(not b.active.duck)
	b.active._close()
	await wait(b)
	b.open_page(0)
	b.choose(1)
	assert(g.story.m==9)
	press(b,"收下唐杏")
	assert(g.story.m==10 and g.story.choices[9]==0)
	print("GROTTO_OK physical approach, bell, retry, once, legacy lift")
	press(b,"标出田边水口")
	b.walk_to_next_room()
	await wait(b)
	assert(T.at_spout(g) and b.active)
	var v=b.active
	tap(b,v.valve(0))
	await snap(b,"plan")
	var old=g.field.duplicate(true)
	g.save_path=BAD
	tap(b,v.APPLY.get_center())
	await wait(b)
	assert(not g.locked and not g.story.has("canal") and old==g.field and g.stock("stone")==1)
	g.save_path=FILE
	for q in [{"rows":[],"level":1},{"rows":[3,4],"level":1},{"rows":[0],"level":2},{"rows":[5],"level":1}]:
		assert(T.install(g,q,g.day)==-1)
	T.water(b)
	await wait(b)
	v=b.active
	tap(b,v.valve(0))
	tap(b,v.APPLY.get_center())
	await wait(b)
	assert(g.story.canal.level==1 and g.story.canal.rows==[0])
	var scene=b.active
	tick(scene,7)
	await snap(b,"wheel")
	assert(not g.cam.current and not g.hero.visible)
	tap(b,scene.EXIT.get_center())
	await wait(b)
	assert(not g.locked and g.cam.current and g.hero.visible)
	assert(g.field["1"][1] and not g.field["5"][1] and not g.field["8"][1])
	assert(g.stock("stone")==0 and g.stock("clay")==1 and g.stock("copper")==0)
	assert(T.install(g,{"level":1,"rows":[1]},1)==1 and g.stock("clay")==1)
	assert(T.install(g,{"level":2,"rows":[1,2]},1)==-1)
	assert(T.install(g,{"level":1,"rows":[]},1)==0)
	g.field["2"]=[0,false,"psd"]
	assert(T.install(g,{"level":1,"rows":[0]},1)==1)
	g.restore()
	g.save_path=BAD
	g.command(2)
	assert(g.day==1 and g.field["2"][0]==0 and g.field["2"][1])
	g.save_path=FILE
	g.command(2)
	g.restore()
	assert(g.day==2 and g.field["2"][0]==1 and g.field["2"][1] and not g.field["1"][1])
	assert(g.story.canal.flow==1 and g.story.mine.duck.choice==0)
	T.mark(b,"water")
	b.walk_to_next_room()
	await wait(b)
	v=b.active
	tap(b,v.EXIT.get_center())
	await wait(b)
	assert(g.bay.meadow.bird.visible)
	await snap(b,"built")
	for id in ["clay","copper","stone","iron","crystal"]:g.change_item(id,5)
	assert(T.install(g,{"level":2,"rows":[1,1]},2)==-1)
	assert(T.install(g,{"level":2,"rows":[1,2]},2)>=0)
	assert(T.install(g,{"level":3,"rows":[0,3,4]},2)>=0)
	assert(g.stock("iron")==4 and g.stock("crystal")==4 and g.stock("clay")==2)
	assert(T.install(g,{"level":1,"rows":[0]},2)==-1)
	await snap(b,"expanded")
	print("WATER_OK atomic, retry, valve, closed, 1-3 rows, morning, reload, pet")
	var meadow=bay.meadow
	var patch=meadow.patches[0]
	var p=patch.point
	var start=g.stock(patch.id)
	meadow.gather(bay,p)
	assert(g.stock(patch.id)==start)
	bay.mark_point(p)
	b.walk_to_next_room(false)
	assert(g.stock(patch.id)==start+1 and not meadow.fresh(bay,p))
	patch=meadow.patches[1]
	p=patch.point
	start=g.stock(patch.id)
	bay.mark_point(p)
	g.save_path=BAD
	b.walk_to_next_room(false)
	assert(g.stock(patch.id)==start and meadow.fresh(bay,p))
	g.save_path=FILE
	for i in 32:bay.sync(.05)
	g.msg_time=0.
	await snap(b,"flower")
	bay.trigger(32)
	assert(g.stock(patch.id)==start+2)
	g.restore()
	meadow.gather(bay,p)
	assert(g.stock(patch.id)==start+2)
	g.command(2)
	assert(not meadow.fresh(bay,p) and meadow.patches.size()==7)
	b.travel_to("G")
	b.walk_to_next_room()
	var clay=g.stock("clay")
	await plate(b,"practice")
	assert(g.stock("clay")==clay+3 and g.story.stamps==11 and g.story.porcelain.plate.day==1)
	g.story.erase("porcelain")
	b.open_page(14)
	await plate(b)
	assert(T.has_plate(g) and g.stock("clay")==clay+3 and g.story.stamps==11)
	b.close()
	print("MEADOW_OK daily, movement, quiet bonus, retry, remote, legacy mending")
	b.get_tree().quit()
