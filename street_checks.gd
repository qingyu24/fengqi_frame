extends RefCounted
const N=preload("res://shared_notes.gd")
const O=preload("res://plot_orders.gd")
var slot="user://qa_dialogue_%d.json"%OS.get_process_id()
var bad="user://qa_no_path_%d/blocked.json"%OS.get_process_id()
var g
var b

func frames(n=2):
	for idx in n:await g.get_tree().process_frame
func place(p):
	g.hero.position=g.bay.flat(p)
	g.dst=g.hero.position
	g.bay.sync(.02)
	g.update_camera(1.)
func near(i):
	place(g.bay.residents.all[i].at)
	if not g.bay.resident_near(i):place(g.bay.residents.all[i].at)
	assert(g.bay.resident_near(i))
func tap_chat(key):
	var p=b.street_chat.zones[key].get_center()
	b.send_finger(2,p,"down")
	b.send_finger(2,p,"up")

func run(book):
	if not OS.has_feature("editor"):return
	g=book.game
	b=book
	g.set_process(false)
	g.sounds.enabled=false
	g.save_path=slot
	g.story.m=3
	g.story.choices=[0,0,0]
	g.story.minimal=true
	g.mobile_ui=true
	g.day=10
	place(Vector2.ZERO)
	await frames()
	var old=g.market_snapshot()
	assert(N.total(g)==0 and N.pending(g).is_empty())
	for i in 12:
		near(i)
		var before=g.cam.transform
		var root=g.body.transform
		var at=g.hero.position
		var now=g.clock
		b.meet(i)
		var v=b.street_chat
		assert(v.lens.active and v.i==i and v.rows.size() in [1,2])
		tap_chat("talk")
		var point=v.zones.a.get_center()
		b.send_finger(3,point,"down")
		b.send_finger(3,point,"cancel")
		b.send_finger(3,point,"down")
		b.send_finger(3,v.zones.b.get_center(),"up")
		assert(not N.chatted(g,i) and v.zones.has("a"))
		g.go_back()
		assert(is_instance_valid(b.street_chat))
		g.go_back()
		assert(not g.locked and not b.street_chat and now==g.clock and g.hero.position==at)
		assert(g.cam.transform.is_equal_approx(before) and g.body.transform.is_equal_approx(root))
		await frames(1)
	print("LOCAL_CAMERA_OK all twelve, canceled finger, slide off, back twice, no movement")
	for j in 6:
		g.day=10+j
		var seen={}
		for i in 12:
			near(i)
			var who=N.next(g,i)
			var k=int(j/3)
			var peer=int(who.peer)
			assert(peer!=i and peer>=0 and peer<12 and not seen.has(peer))
			seen[peer]=true
			if j==0:
				g.save_path=bad
				var previous=g.market_snapshot()
				assert(N.answer(g,i,k).is_empty() and previous==g.market_snapshot())
				g.save_path=slot
			var row=N.answer(g,i,k)
			assert(row.line==who.answers[k] and N.chatted(g,i) and N.answer(g,i,1-k).is_empty())
			var key=str(6*i+(j%3)*2+k)
			var entry=N.row(g,key)
			assert(entry.answer==row.line and entry.words==who.choices[k])
			assert(N.listen(g,i,key).is_empty() and N.pending(g,peer).has(key))
			near(peer)
			var stamps=g.story.stamps
			if j==0:
				g.save_path=bad
				var previous=g.market_snapshot()
				assert(N.listen(g,peer,key).is_empty() and previous==g.market_snapshot())
				g.save_path=slot
			var connection=N.listen(g,peer,key)
			assert(connection.line==who.echo[k] and N.listen(g,peer,key).is_empty())
			assert(int(g.story.stamps)-stamps-int(connection.love>0 and N.friend(g,peer).love==10)*2==int(j<3))
			assert(not N.pending(g,peer).has(key))
			near(i)
			g.day+=1
			assert(N.greeting(b,i)==who.later[k])
			g.day-=1
		assert(seen.size()==12 and N.pending(g).is_empty())
		await frames()
	assert(N.total(g)==36 and N.pages(g).size()==72)
	g.restore()
	assert(N.total(g)==36 and N.pages(g).size()==72)
	var first=N.row(g,0).duplicate(true)
	g.day+=1
	near(0)
	assert(not N.answer(g,0,0).is_empty() and N.row(g,0)==first and not N.pending(g).has("0"))
	g.restore()
	assert(N.row(g,0)==first)
	print("TWO_SIDES_OK 36 pairs, 72 branches, 72 returning lines, first receipts persist on repeat, no double stamps")
	b.open_notes(9)
	var v=b.street_chat
	for i in 12:
		tap_chat("who:"+str(i))
		for k in 3:
			tap_chat("topic:"+str(k))
			for n in 2:
				tap_chat("choice:"+str(n))
				assert(int(v.page.topic)==3*i+k and v.choice==n and v.target==i)
	b.close()
	await frames()
	print("NOTEBOOK_OK all 72 pages via touch")
	near(10)
	b.meet(10)
	v=b.street_chat
	tap_chat("more")
	tap_chat("jam")
	var p=v.zones.hold.get_center()
	b.send_finger(2,p,"down")
	b.send_finger(2,p,"cancel")
	assert(not v.held and not g.story.has("duet"))
	for seconds in [.16,3.11]:
		b.send_finger(2,p,"down")
		v.play_bar(seconds)
		b.send_finger(2,p,"up")
		assert(not g.story.has("duet"))
		tap_chat("jam")
	g.save_path=bad
	assert(not N.record(g,54,.51) and not g.story.has("duet"))
	g.save_path=slot
	for branch in 2:
		v.tune_key=54+branch
		for fps in [24,30,60,120]:
			v.rehearse()
			b.send_finger(2,p,"down")
			for frame in roundi((v.LAST+.52)*fps):v.play_bar(1./fps)
			b.send_finger(2,p,"up")
			assert(g.story.duet.branch==branch and absf(g.story.duet.pause-.52)<.03)
	b.close()
	g.restore()
	assert(g.story.duet.branch==1)
	print("STREET_DUET_OK short long canceled holds, two scores at 24 30 60 120, failed writes, reload")
	g.market_restore(old.duplicate(true))
	g.story.hearth={}
	for ix in 4:
		var who=O.PEOPLE[ix]
		g.day+=1
		place(Vector2.ZERO)
		assert(O.NAMES[ix]==N.name_of(who) and O.FACES[ix]==[0,1,6,3,5,11,4,7,8,9,10,2][who])
		assert(O.sign(g,ix))
		var id=O.item(g,ix)
		var amt=O.NEED[ix]
		g.change_item(id,amt-g.stock(id))
		g.story.stats[id]=int(g.story.stats.get(id,0))+amt
		var snapshot=g.market_snapshot()
		assert(O.ready(g) and not O.hand_over(g,who))
		near(who)
		assert(not O.hand_over(g,(who+1)%12))
		if ix in [1,2]:assert(N.gift(b,who).is_empty())
		g.save_path=bad
		var before=g.market_snapshot()
		assert(not O.hand_over(g,who) and g.market_snapshot()==before)
		g.save_path=slot
		assert(O.hand_over(g,who))
		assert(g.gold==before[0]+O.GOLD[ix] and g.stock(id)==0 and int(N.friend(g,who).love)==1)
		assert(not O.hand_over(g,who) and not O.sign(g,ix) and O.data(g).hand)
		var seed=g.stock(O.SEEDS[(ix+1)%4])
		var after=g.market_snapshot()
		g.market_restore(snapshot)
		var stall=g.bay.world_point(b.entrances.list[4])
		place(stall+Vector2(0.,.4))
		b.open_page(4)
		var market=b.active
		await frames()
		assert(O.deliver(market) and not O.deliver(market))
		assert(g.gold==after[0] and g.stock(id)==0 and g.stock(O.SEEDS[(ix+1)%4])==seed)
		assert(not O.data(g).hand and not O.hand_over(g,who))
		market._close()
		await frames(4)
		g.market_restore(after)
	assert(O.flags(g)==4)
	print("PERSONAL_BASKET_OK same harvest handed over or sold once at counter, all 4 receipts, reservation and rollback")
	g.day+=1
	near(2)
	g.change_item("orange",1)
	g.save_path=bad
	var cur=g.market_snapshot()
	assert(N.gift(b,2).is_empty() and N.wish(b,2,1).is_empty() and cur==g.market_snapshot())
	g.save_path=slot
	assert(N.gift(b,2).love==2 and N.gift(b,2).is_empty())
	assert(N.wish(b,2,1).gold==12 and N.wish(b,2,1).is_empty())
	g.restore()
	assert(N.friend(g,2).done==1 and N.friend(g,2).love==5)
	print("STREET_GIFT_OK save rollback, gift once, help once, shared friendship and four flags")
	var tales=preload("res://yard_stories.gd")
	var yard=preload("res://yard_log.gd")
	g.market_restore(old.duplicate(true))
	g.story.m=3
	g.story.choices=[0,0,0]
	g.day=18
	var all_birds=yard.settle(g)
	for bird in all_birds:
		bird.owned=true
		bird.keepsake=true
		bird.wearing=true
		bird.pet=g.day
	place(Vector2.ZERO)
	for j in 4:
		for k in 2:
			var row=yard.Pin.record(g,j)
			row.erase("street_step")
			row.erase("street_choice")
			place(Vector2.ZERO)
			assert(yard.go(g,j))
			var prev=g.market_snapshot()
			for n in 3:
				var dest=tales.PATHS[j][n]
				near(dest)
				var a=g.flock.actors[j]
				var old_pose=a.transform
				var old_cam=g.cam.transform
				assert(tales.target(g,j)==dest)
				if n==0:
					yard.Pin.record(g,j).wearing=false
					assert(not tales.near(g,j,dest))
					yard.Pin.record(g,j).wearing=true
				b.meet(dest)
				assert(b.street_chat.zones.has("keepsake"))
				tap_chat("keepsake")
				assert(b.street_chat.mode=="tail" and b.street_chat.rows.size()<=2)
				var answer=("tail_a" if k==0 else "tail_b") if n==0 else "tail_pass"
				var pos=b.street_chat.zones[answer].get_center()
				b.send_finger(7,pos,"down")
				b.send_finger(7,pos,"cancel")
				assert(tales.stage(yard.Pin.record(g,j))==n)
				g.save_path=bad
				tap_chat(answer)
				g.save_path=slot
				assert(tales.stage(yard.Pin.record(g,j))==n)
				tap_chat("back")
				tap_chat("keepsake")
				tap_chat(answer)
				assert(b.street_chat.mode=="tail_done" and b.street_chat.rows.size()<=2)
				assert(not tales.advance(g,j,dest,n,k))
				tap_chat("later")
				assert(not g.locked and g.cam.transform.is_equal_approx(old_cam) and a.transform.is_equal_approx(old_pose))
				g.restore()
				assert(tales.stage(yard.Pin.record(g,j))==n+1 and yard.Pin.record(g,j).street_choice==k)
				await frames(1)
			assert(tales.target(g,j)<0 and g.gold==prev[0] and g.story.bag.size()==prev[3].bag.size())
			for id in g.story.bag:assert(g.stock(id)==int(prev[3].bag[id]))
			b.open_page(12)
			await frames(3)
			var page=b.active
			var bell=page.zones.bell.get_center()
			b.send_finger(2,bell,"down")
			b.send_finger(2,bell,"up")
			assert(page.yard.song.tune==preload("res://yard_bell.gd").TUNES[j][k])
			page._close()
			await frames()
	print("YARD_STREET_OK 12 residents, 8 endings, 24 cancellations and failed saves, reload, camera, 8 bells")
	for end in ["",".bak",".tmp"]:
		if FileAccess.file_exists(slot+end):DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+end))
	g.get_tree().quit()
