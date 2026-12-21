extends RefCounted
const Music=preload("res://clockwork_book.gd")
const L=preload("res://bread_line.gd")
var slot="user://qa_chime_%d.json"%OS.get_process_id()
var bad="user://qa_no_chime_%d/out.json"%OS.get_process_id()
var g
var b
var bay
var h

func frames(n=3):
	for k in n:await g.get_tree().process_frame
func tap(v,key):
	assert(v.zones.has(key))
	var at=v.zones[key].get_center()
	b.send_finger(2,at,"down")
	b.send_finger(2,at,"up")
func approach():
	var point=h.music_stand.point
	var idx=h.points.find(point)
	assert(idx>=0 and not h.grid.get_point_path(h._nearest_cell(h.entrance),h._nearest_cell(point.approach)).is_empty())
	h.hero.position=h._vec(point.approach)
	h.dst=h.hero.position
	h._target(idx)
func sample(i,d):
	return {"day":d,"cloth":d%3,"paid":false,"who":i,"collected":d}
func run(book):
	if not OS.has_feature("editor"):return
	b=book
	g=b.game
	g.set_process(false)
	g.sounds.enabled=false
	g.mobile_ui=true
	bay=g.bay
	g.save_path=slot
	g.story.m=3
	g.story.choices=[0,0,0]
	g.story.minimal=true
	g.day=12
	g.clock=9.
	bay.new_day()
	var old_gold=g.gold
	var bread=g.stock("bread")
	g.story.music_boxes={"pin":"x","pieces":{"0":{"cloth":4,"day":1},"5":{"cloth":0,"day":57},"11":{"cloth":1,"day":10,"got":12.5},"2":null}}
	assert(Music.ledger(g).size()==1 and Music.rows(g,"home").is_empty())
	g.story.erase("music_boxes")
	g.story.loaf_line={"flags":[sample(0,12)]}
	assert(not Music.invitation(g,0).is_empty() and Music.rows(g,"post").is_empty() and Music.rows(g,"home").is_empty())
	g.day+=1
	assert(Music.rows(g,"post").size()==1 and not Music.morning(g).is_empty() and not Music.greeting(g,0).is_empty())
	Music.remember(g)
	g.story.loaf_line.flags=[]
	for j in 10:
		g.story.loaf_line.flags=[sample(1,j+1)]
		Music.remember(g)
	assert(Music.info(g,0).day==12 and Music.info(g,1).day==1)
	print("CHIME_ARCHIVE_OK damaged entries, existing notes, next morning, no expiration, first cloth")
	g.story.erase("music_boxes")
	g.story.erase("loaf_line")
	var dst=bay.PLACES.B+L.POST
	var order=[]
	for d in range(14,20):
		g.day=d
		g.clock=17.
		bay.new_day()
		g.hero.position=bay.flat(dst)
		g.dst=g.hero.position
		bay.sync(.016)
		g.story.bag.bread=4
		assert(L.hang(g,d%3,false,d))
		var lane=bay.loaves
		lane.refresh(bay)
		lane.cool=0.
		for k in 630:
			lane.tick(bay,.034,dst)
			bay.residents.update(bay,.034)
			if lane.saved:break
		assert(lane.saved)
		var i=L.recent(g).who
		print("street ",d," ",i)
		assert(i not in order)
		order.append(i)
		assert(not Music.info(g,i).is_empty())
	assert(order.size()==6)
	print("CHIME_VISITS_OK six different neighbours on six walkable evenings ",order)
	g.story.bag.bread=bread
	g.day=22
	g.clock=9.
	bay.new_day()
	for i in Music.ORDER:
		b.enter_house(Music.room(i))
		await frames()
		h=b.active
		assert(is_instance_valid(h) and h.music_stand and h.music_stand.rows.size()==1)
		approach()
		await frames()
		var v=h.music_ui
		assert(is_instance_valid(v) and v.current.who==i and not v.heard)
		assert(not Music.store(h,v.current,g.day))
		var stand=h.music_stand
		b.send_finger(2,v.KEY,"down")
		b.send_finger(3,v.KEY,"down")
		b.send_finger(3,v.KEY,"up")
		b.send_finger(2,v.KEY,"cancel")
		assert(not v.heard)
		tap(v,"key")
		assert(stand.left>13.5)
		stand.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		v.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		var before=stand.left
		await frames(6)
		assert(stand.left==before)
		stand.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		v.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		await frames(3)
		assert(stand.left<before and v.heard)
		assert(not Music.store(h,v.current,g.day-1))
		var old=g.market_snapshot()
		g.save_path=bad
		tap(v,"take")
		assert(not v.kept and old==g.market_snapshot())
		g.save_path=slot
		tap(v,"take")
		assert(v.kept and Music.rows(g,"home")[0].who==i and Music.rows(g,Music.room(i)).is_empty())
		assert(not Music.store(h,v.current,g.day))
		v.back()
		await frames()
		h._exit()
		await frames(6)
		assert(not g.locked and not is_instance_valid(h))
	assert(g.stock("bread")==bread and g.gold==old_gold)
	print("CHIME_WORKSHOPS_OK six actual rooms, walkable approach, focus, stale day, write failure and duplicate guard")
	b.enter_house("home")
	await frames()
	b.active._swap()
	await frames(21)
	h=b.active
	assert(h.bedroom and h.music_stand and h.music_stand.selected==11)
	approach()
	await frames()
	var v=h.music_ui
	assert(v.rows.size()==6)
	tap(v,"index")
	assert(v.catalog)
	tap(v,"who0")
	assert(not v.catalog and v.current.who==0)
	tap(v,"key")
	tap(v,"take")
	assert(v.kept and h.music_stand.selected==0)
	v.back()
	await frames()
	assert(h.music_stand.left>0.)
	assert(JSON.parse_string(FileAccess.get_file_as_string(slot))[6].music_boxes.pin==0)
	h._exit("outdoors")
	await frames(8)
	assert(not is_instance_valid(h) and not g.locked)
	print("CHIME_DESK_OK six entries, shelf selection, continued playback, stored pin, room cleanup")
	for ext in ["",".bak",".tmp"]:
		if FileAccess.file_exists(slot+ext):DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+ext))
	await frames()
	g.get_tree().quit()
