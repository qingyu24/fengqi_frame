extends RefCounted
const S=preload("res://rain_score.gd")
var slot="user://qa_rain_%d.json"%OS.get_process_id()
var bad="user://qa_no_rain_%d/bad.json"%OS.get_process_id()
var g
var b
var bay
var lane

func place(p):
	g.hero.position=bay.flat(p)
	g.dst=g.hero.position
	bay.sync(.016)
	g.update_camera(1.)

func frames(n=2):
	for j in n:await g.get_tree().process_frame

func press(v,key):
	var p=v.zones[key].get_center()
	b.send_finger(3,p,"down")
	b.send_finger(3,p,"up")

func run(book):
	if not OS.has_feature("editor"):return
	b=book
	g=b.game
	bay=g.bay
	lane=bay.rain
	g.set_process(false)
	g.sounds.enabled=false
	g.save_path=slot
	g.story.m=2
	g.story.choices=[0,0]
	g.story.minimal=true
	g.mobile_ui=true
	g.day=19
	bay.new_day()
	place(S.POINTS[0])
	assert(not lane.installed and not S.available(g,0) and not lane.blocked(g,S.POS[0]))
	g.story.m=3
	g.story.choices=[0,0,0]
	place(S.HOME)
	assert(lane.installed and S.available(g,0) and not S.available(g,3))
	assert(S.collect(g,0,S.MUSIC[0]).is_empty())
	for i in 3:
		assert(bay.grid.is_point_solid(Vector2i((S.POS[i]/bay.STEP).round())))
		assert(lane.blocked(g,S.POS[i]) and not lane.blocked(g,S.POINTS[i]))
		place(S.POINTS[i])
		assert(S.close(g,i) and lane.at(bay)==lane.points[i])
		assert(S.collect(g,i,[0]).is_empty())
	place(S.POINTS[0])
	var first=g.story.stamps
	var old=g.market_snapshot()
	g.save_path=bad
	assert(S.collect(g,0,S.MUSIC[0]).is_empty() and old==g.market_snapshot())
	g.save_path=slot
	var clip=g.cam.near
	var cam=g.cam.transform
	lane.open(bay,0)
	var v=b.active
	press(v,"start")
	press(v,"key0")
	assert(v.echo and v.reply.is_empty())
	v.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await frames()
	assert(v.suspended)
	v.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await frames(158)
	assert(not v.echo and v.reply.is_empty())
	press(v,"key0")
	press(v,"key1")
	assert(v.wrong==1 and v.reply==[0])
	press(v,"hint")
	for n in [2,2,1]:press(v,"key"+str(n))
	await frames(19)
	assert(v.mode=="found" and v.help and S.flags(g)==1)
	press(v,"leave")
	assert(not lane.read and g.cam.near==clip and g.cam.transform.is_equal_approx(cam))
	print("RAIN_WALK_OK unlock while raining, three spots, distance, rollback, focus, mistake, hint, camera")
	place(S.HOME)
	var part=S.current(g)
	part[0]=3
	part[8]=1
	assert(not S.save(g,part,2,true))
	part[8]=-1
	assert(S.save(g,part,2,true))
	g.day=20
	bay.new_day()
	place(S.POINTS[0])
	assert(not lane.blocked(g,S.POS[0]) and not S.available(g,0) and S.available(g,3))
	assert(S.collect(g,0,S.phrase(g,0)).is_empty())
	g.day=24
	bay.new_day()
	for i in [2,1]:
		place(S.POINTS[i])
		var r=S.collect(g,i,S.MUSIC[i])
		assert(r.fresh and r.gain==(2 if i==1 else 0))
	assert(S.current(g)[0]==3 and S.current(g).slice(8)==S.example(g).slice(8))
	assert(S.flags(g)==7 and g.story.stamps==first+2)
	for i in 3:
		place(S.POINTS[i])
		var song=S.phrase(g,i)
		assert(song.size()==5+i and song[0]!=S.MUSIC[i][0])
		assert(S.collect(g,i,song).gain==int(i==0))
		assert(not S.collect(g,i,song).paid)
	assert(g.story.stamps==first+3)
	print("RAIN_PHRASE_OK partial song, dry day, new tracks, varied phrases, bonuses once")
	place(S.HOME)
	assert(not S.save(g,S.blank(),0,true))
	lane.open(bay,3)
	v=b.active
	var u=v.studio
	var o=u.notes.duplicate()
	var p=Vector2(383,450)
	b.send_finger(4,p,"down")
	b.send_finger(6,p+Vector2.RIGHT*128,"down")
	b.send_finger(6,p+Vector2.RIGHT*128,"up")
	b.send_finger(4,p+Vector2.UP*160,"drag")
	assert(u.notes[1]==4 and u.notes[2]==o[2])
	v.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	v.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	assert(u.notes==o and u.grabbed==-1)
	b.send_finger(4,p,"down")
	b.send_finger(4,p+Vector2.RIGHT*503,"drag")
	b.send_finger(4,p+Vector2.RIGHT*503,"up")
	assert(u.notes.slice(1,6).count(u.notes[1])==5 and u.dirty())
	press(v,"undo")
	assert(u.notes==o)
	press(v,"erase")
	press(v,"close")
	assert(v.mode=="confirm")
	press(v,"resume")
	press(v,"undo")
	press(v,"tempo")
	old=g.market_snapshot()
	g.save_path=bad
	press(v,"save")
	assert(old==g.market_snapshot() and u.dirty())
	g.save_path=slot
	press(v,"save")
	assert(S.stored(g)==o and not u.dirty())
	press(v,"close")
	assert(S.greeting(g,3)=="")
	print("RAIN_MIX_OK vertical, paint, undo, cancel, multi-touch, confirmation, save and rollback")
	g.day=25
	bay.new_day()
	place(S.HOME)
	assert(S.answer(g,9).is_empty() and not S.accept(g,3))
	g.story.lunch={"album":{"54":{}}}
	for i in [3,6,9,10]:
		var reply=S.answer(g,i)
		assert(not reply.is_empty() and reply.notes.size()==8)
		var idx=8*reply.track
		var row=o.slice(idx,idx+8)
		assert(reply.notes!=row)
		if i==6:
			row.reverse()
			assert(reply.notes==row)
		place(bay.residents.all[i].at)
		g.save_path=bad
		old=g.market_snapshot()
		assert(not S.accept(g,i) and old==g.market_snapshot())
		g.save_path=slot
		assert(S.accept(g,i) and S.response(g)==reply and S.stored(g)==o)
	g.restore()
	assert(S.response(g).id==10 and S.stored(g)==o)
	print("RAIN_REPLY_OK four residents, shared lunch, distance, reply rollback and reload")
	place(S.POINTS[2])
	place(S.HOME)
	assert(lane.house_roll==0)
	for j in 16:
		lane.update(bay,.59,S.HOME)
		assert(lane.house_roll==(-1 if j==15 else j+1))
	for j in 3:lane.update(bay,.7,S.HOME)
	assert(lane.house_roll==-1)
	assert(S.save(g,o,1,true,false))
	place(S.POINTS[0])
	place(S.HOME)
	for j in 8:lane.update(bay,.59,S.HOME)
	assert(lane.house_roll==-1)
	assert(S.save(g,o,1,false))
	place(S.POINTS[0])
	place(S.HOME)
	assert(lane.house_roll==-1)
	print("RAIN_CHIME_OK sixteen, eight, silent, no retrigger")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(slot+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
	await frames()
	g.get_tree().quit()
