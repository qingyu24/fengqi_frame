extends RefCounted
const Visit=preload("res://cup_visit.gd")
const Dates=preload("res://tea_dates.gd")
const WORDS=preload("res://tea_words.gd")
const PEOPLE=preload("res://town.gd").PEOPLE

func data(g):
	var t=g.story.get("teatime",{})
	return t if t is Dictionary else {}

func status(g):
	var t=data(g)
	if int(t.get("day",0))!=g.day:return "waiting"
	return t.get("state","waiting")

func guest(g):
	var t=data(g)
	if int(t.get("day",0))==g.day:return clampi(int(t.get("guest",0)),0,11)
	if int(t.get("tomorrow",0))==g.day:return clampi(int(t.get("booked",0)),0,11)
	var last=g.story.get("lantern",{})
	if int(last.get("last_day",-2))==g.day-1:return clampi(int(last.get("recent",0)),0,11)
	# Step by seven so an unbooked fortnight includes every household.
	return posmod((g.day-1)*7,12)

func is_hosting(g):
	return status(g) in ["invited","visiting"]

func commit(g,patch):
	var prev=g.market_snapshot()
	var t=data(g).duplicate(true)
	t.merge(patch,true)
	g.story.teatime=t
	return store_change(g,prev)

func store_change(g,prev):
	if not g.save_game():
		g.market_restore(prev)
		return false
	if g.bay and g.bay.has_method("refresh_tea"):g.bay.refresh_tea()
	return true

func arrange(g,state):
	if state=="visiting" and not is_hosting(g):return false
	if state=="finished" and status(g)!="visiting":return false
	if state in ["invited","declined"] and status(g) not in ["waiting","declined"]:return false
	var patch={"state":state,"day":g.day,"guest":guest(g)}
	if state=="visiting" and status(g)=="invited":
		var visits=data(g).get("visits",{}).duplicate(true)
		var key=str(guest(g))
		visits[key]=int(visits.get(key,0))+1
		patch.visits=visits
	return commit(g,patch)

func book_next(g,id,kind=-1):
	return Dates.schedule(g,id,kind)

func memory(g,i,spot):
	var t=data(g)
	if spot=="pup":
		var album=g.story.get("pup_snaps",{})
		var shot=album.get(g.story.get("pup_display",""),{}) if album is Dictionary else {}
		if shot is Dictionary:
			var friend=int(shot.get("guest",-1))
			if friend==i:
				return ["小麦盯着镜头，倒比我坐得稳。你听，连相框都让它摇响了。","我刚抬手，它就以为我要扔球。怪不得照片里耳朵竖得那么高。","这张我记得。你们俩碰鼻尖的时候，它的尾巴一直扫我的袖口。"][clampi(int(shot.get("pose",0)),0,2)]
			if friend in range(12):return "照片里是"+PEOPLE[friend][0]+"吧？小麦也肯挨着我坐了。咱们也去小窝旁边拍一张？"
		return "你看，它的尾巴停不下来。点一下小麦的小窝，咱们一起拍张照？"
	var home=g.story.get("home_decor",{})
	var events=g.story.get("lantern",{})
	var entry=events.get("pages",{}).get(str(i),{})
	var display=int(home.get("display",0))
	if spot=="table" and not t.get("display",{}).is_empty():
		var entry_cup=Visit.old(g,i)
		if Visit.on_table(g,i) and not entry_cup.is_empty():
			if entry_cup.has("yaw"):
				var label=Visit.facing(Visit.details(entry_cup.pattern),Visit.angle(entry_cup))
				if label:return "一进屋就看见"+label+"了。你还记得咱们把杯子转到这一面的时候吗？"
				return "还是咱们挑的那个角度。我隔着窗户就认出来了。"
			return "上次一起烧的那只杯子还在。让我转过来瞧瞧，好吗？"
		if int(t.display.get("guest",-1))==i:return "你把我们一起画的杯子摆出来了！这个角度的釉色特别好看。"
		return "这只杯子是和"+PEOPLE[clampi(int(t.display.get("guest",0)),0,11)][0]+"一起做的吧？把手上还留着指印。"
	if spot=="plant":
		if display==2:return "那盏星帆夜灯……我记得，你写的是「"+g.book.lights.WISHES[int(entry.get("wish",0))]+"」。" if not entry.is_empty() else "听说只有亲手放过灯，才能把这样的星帆带回家。"
		if display==3:return "你把一整片海藏在了这颗珊瑚宝珠里。"
		if display==1:return "小风车的叶片转起来时，墙上的影子也跟着转。"
	if spot=="mini" and g.book.port_log.species(g)>0:
		for water in 3:
			if g.book.port_log.species(g,water)==3:return "这缸鱼可真漂亮。你认得 %d 种鱼，能教我怎么分辨吗？"%g.book.port_log.species(g)
	if spot=="bench" and home.get("layout",{}).has("bench"):
		var row=home.layout.bench
		if absf(row[0]-3.59)>.01 or absf(row[1]-2.39)>.01 or int(row[2])!=2:return "沙发搬过了吧？从这里看窗子，连天都好像高了一点。"
	if spot=="door" and int(entry.get("day",-5))==g.day-1:return "昨晚咱们拾了 %d 颗星。今天想跟你做件能留得更久的东西。"%int(entry.score)
	if spot=="door" and g.day%5==4:return "刚才我在檐下站了一会儿，等雨滴把风铃敲响。"
	return WORDS.VISIT.get(spot,WORDS.VISIT.door)

func answered(g):
	return int(data(g).get("last_answer",0))==g.day

func answer(g,branch):
	if status(g)!="visiting" or answered(g) or branch not in [0,1]:return false
	var id=guest(g)
	var name=PEOPLE[id][0]
	var prev=g.market_snapshot()
	var friend=g.story.friends.get(name,{"love":0,"done":0})
	var t=data(g).duplicate(true)
	var key=str(id)+"-"+str(branch)
	var notes=t.get("notes",{})
	# An unread letter never gets removed by a later visit.
	if not notes.has(key):notes[key]=g.day
	t.notes=notes
	t.last_answer=g.day
	t.branch=branch
	t.reward=1
	t.love=1 if friend.love<10 else 0
	friend.love+=int(t.love)
	if friend.love>=10 and not friend.has("gift"):
		friend.gift=true
		t.reward+=2
	g.story.stamps+=int(t.reward)
	g.story.friends[name]=friend
	g.story.teatime=t
	return store_change(g,prev)

func mail(g,all_letters=false):
	var t=data(g)
	var entries=[]
	var later=[]
	for key in t.get("notes",{}):
		var day=int(t.notes[key])
		var pair=key.split("-")
		var taken=t.get("opened",{}).has(key)
		if day>=g.day:continue
		var rec=[key,int(pair[0]),int(pair[1]),day,taken]
		if not taken:entries.push_front(rec)
		elif all_letters:later.push_front(rec)
	entries.append_array(later)
	return entries

func open_letter(g,key):
	var t=data(g).duplicate(true)
	if key not in t.get("notes",{}) or key in t.get("opened",{}) or int(t.notes[key])>=g.day:return false
	var pair=key.split("-")
	var item=WORDS.STORIES[int(pair[0])][3+int(pair[1])]
	var old=g.market_snapshot()
	var opened=t.get("opened",{})
	opened[key]=g.day
	t.opened=opened
	g.change_item(item[3],item[4])
	g.story.teatime=t
	return store_change(g,old)

func keep(g,pattern):
	if not is_hosting(g) or pattern.is_empty():return false
	var id=guest(g)
	var new_cup=pattern.duplicate(true)
	new_cup.guest=id
	var cups=data(g).get("cups",{}).duplicate(true)
	cups[str(id)]={"pattern":new_cup,"day":g.day}
	var patch={"display":new_cup.duplicate(true),"cups":cups,"moments":data(g).get("moments",{})}
	Dates.mark(patch,id,1,g.day)
	return commit(g,patch)

func speak(room,spot="door"):
	if room._panel_open() or room.exiting or not is_hosting(room.game):return
	room._reset_route()
	room.stick.reset()
	room.press_id=-9
	room.panel_active=true
	room.overlay.hide()
	var ui=load("res://tea_panel.gd").new()
	ui.game=room.game
	ui.room=room
	ui.spot=spot
	room.hud.add_child(ui)

func outside(b):
	if is_instance_valid(b.active):return
	b.wipe()
	var ui=load("res://tea_panel.gd").new()
	ui.game=b.game
	b.active=ui
	b.root.add_child(ui)

func open_shelf(room):
	if room._panel_open() or room.exiting:return
	room._reset_route()
	room.stick.reset()
	room.press_id=-9
	room.panel_active=true
	room.overlay.hide()
	var ui=load("res://tea_panel.gd").new()
	ui.game=room.game
	ui.room=room
	ui.shelf_only=true
	room.hud.add_child(ui)

const SNACKS=["","bread","orange","berry"]
const PLANTS=[1,3,5,5]

func served(g):
	return int(data(g).get("served",0))==g.day

func serve(g,n):
	if status(g)!="visiting" or served(g) or n<0 or n>=SNACKS.size():return false
	var id=SNACKS[n]
	var plots=g.todo()[1]
	var count=mini(plots.size(),PLANTS[n])
	if n>0 and (count==0 or g.sellable(id)<1):return false
	var before=g.market_snapshot()
	var old_field=g.field.duplicate(true)
	if n>0:g.change_item(id,-1)
	var t=data(g).duplicate(true)
	t.served=g.day
	t.dish=n
	t.watered=count
	Dates.mark(t,guest(g),0,g.day)
	g.story.teatime=t
	for i in count:g.field[g.tile(plots[i])][1]=true
	if count>0:g.story.wet=true
	if not store_change(g,before):
		g.field=old_field
		return false
	for i in count:g.redraw(plots[i])
	g.update_tip()
	return true
