extends "res://tide_checks.gd"
var PATH="user://outing_test29_%d.json"%OS.get_process_id()

func homestead(b):
	var g=b.game
	var h=b.active
	assert(h.room_id=="home" and h.visitor.index==2 and g.bay.residents.housed==2)
	tick(h,60)
	await snap(b,"home")
	h.talk_guest()
	await wait(b)
	var ui=h.hud.get_child(-1)
	await snap(b,"invite")
	assert(ui.mode=="table")
	g.save_path=BAD
	ui.pack_walk()
	assert(g.tea.is_hosting(g) and g.bay.outing.friend_id(g)==-1)
	g.save_path=PATH
	ui.pack_walk()
	await wait(b,7)
	assert(not is_instance_valid(b.active) and g.bay.guiding() and g.bay.residents.housed==-1)
	assert(g.bay.outing.partner==2)
	g.restore()
	assert(g.bay.outing.friend_id(g)==2)
	await snap(b,"left")

func walk(b):
	var g=b.game
	var bay=g.bay
	var o=bay.outing
	var i=o.friend_id(g)
	var previous=g.hero.position
	var length=0.
	var sum=0.
	var gap=0.
	var seen=0
	for k in 1800:
		if not bay.guiding() or bay.trail.arrived:break
		var delta=(bay.trail.node-bay.xz(g.hero.position)).limit_length(.151)
		g.hero.position=bay.manual(Vector3(delta.x,0,delta.y))
		g.dst=g.hero.position
		bay.sync(.037)
		var n=bay.residents.all[i]
		assert(n.actor.visible and bay.residents.housed<0 and n.built and bay.can_walk(n.at))
		var d=n.at.distance_to(bay.xz(g.hero.position))
		gap=maxf(gap,d)
		sum+=d
		length+=previous.distance_to(g.hero.position)
		previous=g.hero.position
		seen+=1
		if k in [50,161,245]:
			g.update_camera(1.)
			await snap(b,"s"+str(i)+"_"+str(k))
	print("ROAD_TRACE ",i," steps ",seen," gap ",gap," average ",sum/maxi(1,seen)," distance ",length)
	assert(bay.trail.arrived and gap<4.6)
	for t in 48:bay.sync(.04)
	g.update_camera(1.)
	if o.near(g):
		assert(bay.residents.all[i].at.distance_to(o.SEAT)<.35)
	await snap(b,"here"+str(i))
	bay.trigger(34)
	await wait(b,6)
	assert(g.locked)

func lunch(b,k,retry=false):
	var g=b.game
	var o=g.bay.outing
	for item in o.FOOD[k]:g.change_item(item,1)
	var id=o.friend_id(g)
	var n=o.name_of(id)
	var love=g.story.friends.get(n,{}).get("love",0)
	var qty=g.stock(o.FOOD[k][0])
	press(b,"铺野餐布")
	await snap(b,"basket"+str(k))
	o.start(b,"plate",k)
	await wait(b,6)
	var v=b.active
	if retry:
		drag(b,v.at(0),v.rest(0))
		tick(v,9)
		tap(b,v.EXIT.get_center())
		await wait(b,5)
		assert(g.stock(o.FOOD[k][0])==qty and not o.shared(g))
		o.hill(b)
		o.start(b,"plate",k)
		await wait(b,6)
		v=b.active
	for j in 4:
		drag(b,v.at(j),v.rest(j))
		tick(v,11)
	await snap(b,"picnic"+str(k))
	tap(b,v.NEXT.get_center())
	tick(v,51)
	assert(v.phase=="served")
	await snap(b,"served"+str(k))
	if retry:g.save_path=BAD
	tap(b,v.NEXT.get_center())
	await wait(b,6)
	if retry:
		assert(not o.shared(g) and g.stock(o.FOOD[k][0])==qty)
		g.save_path=PATH
		press(b,"重新保存")
		await wait(b,5)
	assert(o.shared(g) and g.stock(o.FOOD[k][0])==qty-1)
	assert(int(g.story.friends[n].love)==int(love)+1)
	o.start(b,"plate",k)
	assert(not is_instance_valid(b.active))
	g.restore()
	assert(o.shared(g) and o.friend_id(g)==id)

func kite(b,k,retry=false):
	var g=b.game
	var o=g.bay.outing
	var stamps=g.story.stamps
	var first=not o.flew(g)
	press(b,"放风筝" if first else "再放一次")
	press(b,"归燕" if k==0 else "锦鲤")
	await wait(b,9)
	var v=b.active
	if retry:
		tap(b,v.EXIT.get_center())
		await wait(b,6)
		assert(g.story.stamps==stamps and not o.flew(g))
		o.hill(b)
		o.start(b,"kite",k)
		await wait(b,9)
		v=b.active
	await snap(b,"flier"+str(k))
	for i in 2:
		tap(b,v.flower(i))
		for j in 150:
			if v.buds[i]:break
			tick(v,1)
		assert(v.buds[i])
	for i in 3:
		tap(b,v.flag_screen())
		for j in 200:
			if v.passed>i:break
			tick(v,1)
		assert(v.passed>i)
	tick(v,45)
	assert(v.phase=="done")
	await snap(b,"score"+str(k))
	if retry:g.save_path=BAD
	tap(b,v.NEXT.get_center())
	await wait(b,6)
	if retry:
		assert(not o.flew(g) and g.story.stamps==stamps)
		g.save_path=PATH
		press(b,"重新保存")
		await wait(b)
	assert(o.flew(g) and g.story.stamps==stamps+int(first) and o.today(g).kite.stars==3)
	await snap(b,"hill"+str(k))

func picture(b):
	var g=b.game
	var o=g.bay.outing
	var i=o.friend_id(g)
	press(b,"拍张合照" if i>=0 else "留张照片")
	await wait(b,26)
	await snap(b,"album"+str(i))
	var n=o.record(g).get("photos",{}).size()
	g.save_path=BAD
	press(b,"放进相册")
	assert(o.record(g).get("photos",{}).size()==n)
	g.save_path=PATH
	press(b,"放进相册")
	await wait(b)
	g.restore()
	assert(o.record(g).photos.size()==n+1)
	var frame=o.record(g).photos[str(i)].frame
	if DisplayServer.get_name()!="headless":assert(frame.length()>5000 and frame.length()<175000)
	print("SNAPSHOT ",i," bytes ",frame.length())
	b.close()
	await wait(b)

func run(b):
	if not OS.has_feature("editor"):return
	var g=b.game
	g.sounds.enabled=false
	g.mobile_ui=true
	g.save_path=PATH
	g.story.m=24
	g.story.minimal=true
	g.story.choices=[1,0,0,1,0,0,0,0,1,0,0,0,0,0,1,1,1,1,0,0,0,0,0,0]
	g.story.sites={"C":1,"B":1,"D":1,"E":1,"F":1,"G":1,"I":1}
	g.story.stamps=19
	g.day=8
	var o=g.bay.outing
	assert(g.save_game())
	shots=true
	await wait(b,10)
	assert(o.friend_id(g)==-1)
	var before=g.day
	g.save_path=BAD
	g.command(2)
	assert(g.day==before and not g.tea.is_hosting(g))
	g.save_path=PATH
	g.command(2)
	assert(g.day==9 and g.tea.status(g)=="visiting" and g.tea.guest(g)==2)
	g.bay.mark_region("A")
	b.walk_to_next_room()
	await wait(b,8)
	await homestead(b)
	var pos=g.hero.position
	o.start(b,"plate",0)
	o.start(b,"kite",0)
	assert(g.hero.position==pos and not is_instance_valid(b.active) and not g.locked)
	g.bay.mark_point(g.bay._link("D","graft"))
	await walk(b)
	b.close()
	g.bay.mark_point(b.entrances.list[4])
	await walk(b)
	if is_instance_valid(b.active):
		assert(b.active.room_id!="home")
		b.active._exit("")
		await wait(b,6)
	else:b.close()
	assert(o.friend_id(g)==2)
	o.guide(b)
	await walk(b)
	await lunch(b,0,true)
	await kite(b,1,true)
	await kite(b,0)
	await picture(b)
	g.command(2)
	assert(o.friend_id(g)==-1 and not o.shared(g) and not o.flew(g))
	assert(g.tea.book_next(g,7))
	o.record(g).erase("offered")
	g.command(2)
	assert(g.tea.guest(g)==7 and g.tea.status(g)=="waiting")
	g.story.choices[23]=1
	g.command(2)
	assert(o.mail_ready(g) and not o.join(g,0,true))
	b.open_page(7)
	await snap(b,"ledger")
	press(b,"叶舟的字条")
	press(b,"标出红邮筒")
	b.walk_to_next_room()
	await wait(b,5)
	press(b,"叶舟的字条")
	await snap(b,"post")
	g.save_path=BAD
	press(b,"和叶舟去东岸")
	assert(o.friend_id(g)==-1 and o.mail_ready(g))
	g.save_path=PATH
	press(b,"和叶舟去东岸")
	await wait(b,6)
	assert(o.friend_id(g)==0 and not o.mail_ready(g))
	await walk(b)
	await lunch(b,1)
	await picture(b)
	o.part(b)
	press(b,"道别")
	await wait(b,7)
	assert(o.friend_id(g)==-1 and not o.partner_free(g) and o.partner==-1)
	g.command(2)
	assert(o.mail_ready(g))
	g.bay.mark_point(g.bay._link("B","story"))
	b.walk_to_next_room()
	press(b,"叶舟的字条")
	press(b,"和叶舟去东岸")
	await wait(b,7)
	await walk(b)
	await lunch(b,2)
	b.close()
	# The album should still work in the bedroom, and it must not displace
	# the living room's family portrait or consume today's invitation.
	g.command(2)
	o.guide(b)
	b.walk_to_next_room()
	await wait(b)
	assert(o.friend_id(g)==-1 and not o.shared(g))
	await kite(b,0)
	await picture(b)
	assert(o.record(g).photos.size()==3)
	assert(str(o.record(g).pin)=="2")
	b.back_home()
	b.walk_to_next_room()
	await wait(b,6)
	assert(b.active.room_id=="home" and is_instance_valid(b.active.photo_surface))
	b.active._swap()
	await wait(b,12)
	var room=b.active
	assert(room.bedroom and room.zones.has("photos"))
	room._tap(room.zones.photos.get_center())
	for k in 140:
		if room._panel_open():break
		room._process(.05)
	await wait(b)
	assert(room.panel_active and b.layer==83)
	press(b,"下一张")
	await wait(b)
	await snap(b,"chooseprint")
	g.save_path=BAD
	press(b,"摆到书桌上")
	assert(str(o.record(g).pin)=="2")
	g.save_path=PATH
	press(b,"摆到书桌上")
	await wait(b,8)
	assert(not room.panel_active and str(o.record(g).pin)=="0")
	g.restore()
	assert(str(o.record(g).pin)=="0")
	if DisplayServer.get_name()!="headless":assert(is_instance_valid(room.outing_frame))
	await snap(b,"desk")
	room._exit("outdoors")
	await wait(b,8)
	assert(not g.locked and not is_instance_valid(b.active) and g.cam.current)
	print("OUTING_DESK_OK three pictures, solo, change, failed writes, physical frame, restore")

	print("OUTING_OK two keys, walking, reserved tea, three meals, kite stars, one stamp, rollback, album, goodbye")
	b.get_tree().quit()
