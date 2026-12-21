extends "res://tide_checks.gd"
const C=preload("res://commons.gd")
const R=preload("res://council_rules.gd")
const SLOT="user://commons28_qa.json"

func pier_step(b,v):
	match v.phase:
		"walk":
			if v.target<0:tap(b,v.post(v.lit))
		"duel":
			if v.can_ring():tap(b,v.ACTION)
		"wick":
			if v.in_band():b.send_finger(2,v.ACTION,"up")
			elif not v.pressing():b.send_finger(2,v.ACTION,"down")
func pier(b,v):
	for i in 1200:
		if v.phase=="done":break
		pier_step(b,v)
		tick(v,1)
	assert(v.phase=="done")
	tick(v,17)
	await snap(b,"night"+str(v.choice))

func received(b,m,retry):
	var g=b.game
	await wait(b,5)
	if retry:
		assert(g.story.m==m and g.story.choices.size()==m)
		g.save_path=SLOT
		press(b,"重新保存")
		await wait(b)
	assert(g.story.m==m+1)
	b.close()
	await wait(b)

func play_story(b,m,j,retry=false):
	var g=b.game
	b.story_mark()
	b.walk_to_next_room()
	await wait(b,5)
	assert(C.near(g,m-19) and g.locked)
	press(b,["摆开沙盘","我来摇铃" if j==0 else "我来照亮栈桥","我来敲钟" if j==0 else "我举旗"][m-19])
	await wait(b,5)
	var v=b.active
	if m==19:
		if v.balance()!=0:v._key(KEY_R)
		for k in [1,2,0]:
			tap(b,v.tab(k).get_center())
			drag(b,v.MODEL.get_center(),v.MODEL.get_center()+Vector2(97,0))
			await snap(b,"council"+str(k))
		tap(b,v.minus(0).get_center())
		tap(b,v.plus(1).get_center())
		assert(v.rows[0]==[55,30,15])
		tap(b,v.NEXT.get_center())
		await snap(b,"test")
		tap(b,v.NEXT.get_center())
		await snap(b,"ask")
		if retry:g.save_path=BAD
		tap(b,v.promise(j).get_center())
	elif m==20:
		await snap(b,"lights")
		await pier(b,v)
		if retry:g.save_path=BAD
		tap(b,v.NEXT.get_center())
	else:
		await snap(b,"call")
		for i in [2,4,0,3,1]:
			drag(b,v.note(i),v.boat(i))
			tick(v,7)
		tick(v,26)
		assert(v.phase=="pull")
		await snap(b,"pull")
		drag(b,v.grip(),v.goal())
		tick(v,146)
		assert(v.phase=="done")
		for i in [0,2,4]:tap(b,v.note(i))
		await snap(b,"ring")
		if retry:g.save_path=BAD
		tap(b,v.NEXT.get_center())
	await received(b,m,retry)
	assert(g.story.choices[m]==j)

func ending(b,i,j,retry=false):
	var g=b.game
	b.story_mark()
	b.walk_to_next_room()
	await wait(b)
	press(b,"摊开三份草案")
	await wait(b)
	var v=b.active
	tap(b,v.tab(i).get_center())
	for k in 2:tap(b,v.NEXT.get_center())
	assert(v.phase=="sign")
	drag(b,v.STAMP,v.WAX)
	assert(v.sealed)
	await snap(b,"wax")
	if retry:g.save_path=BAD
	tap(b,v.NEXT.get_center())
	await received(b,22,retry)
	b.choose(0)
	assert(g.story.m==23 and g.story.sleep_until==g.day+1)
	g.command(2)
	b.story_mark()
	b.walk_to_next_room()
	await wait(b,7)
	assert(b.active.room_id=="home")
	b.active._swap()
	await wait(b,7)
	assert(b.active.bedroom)
	b.use_home_furniture("story")
	await wait(b,6)
	var letter=b.root.get_child(-1)
	await snap(b,"mail")
	tap(b,letter.NEXT.get_center())
	tick(letter,15)
	drag(b,letter.KEY,letter.TARGET[j].get_center())
	assert(letter.choice==j)
	await snap(b,"key")
	if retry:
		g.save_path=BAD
		tap(b,letter.NEXT.get_center())
		await wait(b)
		assert(g.story.m==23 and g.story.choices.size()==23)
		g.save_path=SLOT
	tap(b,letter.NEXT.get_center())
	await wait(b)
	assert(g.story.m==24 and b.active.bedroom)
	await snap(b,"after")
	press(b,"留在卧室")
	await wait(b)
	b.active._swap()
	await wait(b,6)
	b.active._exit("")
	await wait(b,6)

func run(b):
	if not OS.has_feature("editor"):return
	var g=b.game
	g.save_path=SLOT
	g.sounds.enabled=false
	g.mobile_ui=true
	g.story.minimal=true
	g.story.m=19
	g.story.choices=[1,0,0,1,0,0,0,0,1,0,0,0,0,0,1,1,1,1,0]
	g.story.sites={"C":1,"B":1,"D":1,"E":1,"F":1,"G":1,"I":1}
	g.story.stamps=16
	var count=0
	for k in 3:
		for a in range(0,101,5):
			for d in range(0,101-a,5):
				var r=[a,d,100-a-d]
				assert(R.valid(r) and R.output(r)==mini(a/5,2*(d/5)))
				assert(R.tally(k,r)!="" and R.voice(k,r)!="")
				count+=1
	assert(count==693 and not R.valid([33,32,35]) and not R.valid([50,55,-5]))
	assert(g.save_game())
	shots=true
	await wait(b,9)
	var start=g.hero.position
	b.open_page(0)
	b.choose(0)
	assert(g.story.m==19 and not C.available(g,0,"main"))
	b.open_page(1)
	var map=b.root.get_child(-1)
	assert(map._show_errand() and map.errand==C.point(g,0))
	await snap(b,"atlas")
	map._go("walk")
	assert(g.hero.position==start and g.bay.guiding() and g.bay.route.is_empty())
	b.walk_to_next_room()
	await wait(b)
	press(b,"摆开沙盘")
	await wait(b)
	var v=b.active
	tap(b,v.minus(0).get_center())
	tap(b,v.NEXT.get_center())
	assert(v.phase=="edit" and v.balance()==5)
	tap(b,v.BACK.get_center())
	assert(v.balance()==0)
	tap(b,v.minus(0).get_center())
	tap(b,v.STORE.get_center())
	await wait(b)
	g.restore()
	assert(g.story.m==19 and R.pages(g)[0]==[55,25,15])
	for m in range(19,22):
		await play_story(b,m,1 if m==19 else 0,true)
		g.restore()
		assert(g.story.m==m+1)
	await ending(b,0,0,true)
	g.restore()
	assert(R.complete(g)==[55,30,15] and R.output(R.complete(g))==11)
	var prev=g.story.commons
	g.story.erase("commons")
	assert(R.complete(g)==R.BASE[0])
	g.story.commons=prev
	var stamps=g.story.stamps
	b.work_day()
	assert(g.story.stamps==stamps and not C.work_near(g))
	C.mark_work(b)
	b.walk_to_next_room()
	await wait(b)
	assert(C.work_near(g))
	var row=b.WEEKLY[0][int((g.day-1)/7)%2]
	g.change_item(row[2],1)
	b.weekly()
	var stock=g.stock(row[2])
	await snap(b,"weekly")
	g.save_path=BAD
	b.work_day()
	assert(g.story.stamps==stamps and g.stock(row[2])==stock)
	g.save_path=SLOT
	b.work_day()
	b.work_day()
	await snap(b,"signed")
	assert(g.story.stamps==stamps+1 and g.stock(row[2])==stock-1+int(R.extra(g).get(row[2],0)))
	b.close()
	g.command(2)
	C.mark(b,1)
	b.walk_to_next_room()
	await wait(b)
	press(b,"替他点灯")
	await wait(b)
	v=b.active
	var copper=g.stock("copper")
	await pier(b,v)
	tap(b,v.NEXT.get_center())
	await wait(b)
	assert(g.stock("copper")>copper and not C.available(g,1,"visit"))
	b.close()
	C.mark(b,2)
	b.walk_to_next_room()
	await wait(b)
	press(b,"去奏一曲")
	await wait(b,6)
	v=b.active
	assert(v.practice and v.phase=="done")
	tap(b,v.NEXT.get_center())
	await wait(b)
	assert(g.story.m==24 and not g.locked and g.cam.current)
	print("COMMONS28_OK 693 budgets; partial draft; rollback; location; letter; work; watch; chime")
	b.get_tree().quit()
