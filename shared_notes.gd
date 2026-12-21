extends RefCounted
const Signals=preload("res://road_signals.gd")
# Each story can cross paths with a second person. Old conversations are
# snapshots, so a later season or a revised greeting never rewrites them.
const V=preload("res://voices_by_the_road.gd")
const Town=preload("res://town.gd")
const Table=preload("res://hearth_table.gd")
const O=preload("res://plot_orders.gd")
static func name_of(i):
	return Town.PEOPLE[i][0] if i in range(12) else ""

static func friend(g,i):
	return g.story.friends.get(name_of(i),{"love":0,"done":0})

static func chatted(g,i):
	return int(friend(g,i).get("chat",-1))==g.day

static func pages(g):
	var v=g.story.get("sides",{})
	return v if v is Dictionary else {}

static func row(g,key):
	return pages(g).get(str(key),{})

static func total(g):
	var done={}
	for page in pages(g).values():
		if page is Dictionary and page.get("heard",0)>0:done[int(page.topic)]=true
	return done.size()

static func pending(g,i=-1):
	var list=[]
	for key in pages(g):
		var v=row(g,key)
		if v.get("heard",0)==0 and (i<0 or i==int(v.peer)):list.append(key)
	list.sort_custom(func(a,b):return row(g,a).day>row(g,b).day or (row(g,a).day==row(g,b).day and int(a)<int(b)))
	return list

static func recent(g,i):
	var key=friend(g,i).get("said","")
	return row(g,key)

static func next(g,i):
	var round_index=int(friend(g,i).get("discussions",0))
	return V.topic(g,i,round_index)

static func gift_count(g,id):
	return maxi(0,Table.surplus(g,id)-O.keep(g,id))

static func _deepen(g,r,count):
	var old=int(r.love)
	r.love=mini(10,old+count)
	if r.love>=10 and not r.has("gift"):
		r.gift=true
		g.story.stamps+=2
	return r.love-old

static func _save(g,old,idx,rec,words):
	g.story.friends[name_of(idx)]=rec
	if not g.save_game():
		g.market_restore(old)
		return {}
	var before=old[3]
	var previous=before.friends.get(name_of(idx),{"love":0})
	return {"line":words,"love":int(rec.love)-int(previous.love),"stamps":int(g.story.stamps-before.stamps),"gold":int(g.gold-old[0])}

static func answer(g,i,choice):
	if choice not in [0,1] or not g.bay.resident_near(i) or chatted(g,i):return {}
	var old=g.market_snapshot()
	var r=friend(g,i)
	var round_index=int(r.get("discussions",0))
	var topic=3*i+round_index%3
	var v=next(g,i)
	var key=str(topic*2+choice)
	var d=pages(g)
	if not d.has(key):d[key]={"who":i,"topic":topic,"choice":choice,"day":g.day,"peer":v.peer,"heard":0,
		"question":v.line,"words":v.choices[choice],"answer":v.answers[choice],"other":v.echo[choice],
		"later":v.later[choice],"place":g.bay.name_of(g.bay.active)}
	g.story.sides=d
	r.said=key
	r.discussions=round_index+1
	r.chat=g.day
	_deepen(g,r,1)
	return _save(g,old,i,r,v.answers[choice])

static func listen(g,i,key):
	var v=row(g,key)
	if v.is_empty() or int(v.peer)!=i or int(v.get("heard",0))>0 or not g.bay.resident_near(i):return {}
	var old=g.market_snapshot()
	var twin=row(g,int(key)^1)
	var new_page=int(twin.get("heard",0))==0
	v.heard=g.day
	if new_page:g.story.stamps+=1
	var r=friend(g,i)
	if int(r.get("heard_day",0))!=g.day:
		r.heard_day=g.day
		_deepen(g,r,1)
	return _save(g,old,i,r,v.other)

static func gift(b,i,cloth=0):
	if cloth not in [0,1]:return {}
	if i not in range(12):return {}
	var g=b.game
	var id=b.PRESENTS[i]
	var r=friend(g,i)
	if not g.bay.resident_near(i) or int(r.get("gave",0))==g.day or gift_count(g,id)<1:return {}
	var old=g.market_snapshot()
	g.change_item(id,-1)
	r.flower_old=preload("res://ribbon_flower.gd").active(r,g.day)
	r.flower_cloth=cloth
	r.gave=g.day
	_deepen(g,r,2)
	return _save(g,old,i,r,V.gift(g,i))

static func wish(b,i,k):
	var g=b.game
	var r=friend(g,i)
	var j=int(r.done)
	if not g.bay.resident_near(i) or j>=2 or int(r.get("last",0))==g.day:return {}
	if k!=b.ERRANDS[i][j][3]:return {}
	var old=g.market_snapshot()
	r.last=g.day
	r.done=j+1
	g.gold+=12+j*8
	if j==1:g.story.stamps+=1
	_deepen(g,r,2)
	return _save(g,old,i,r,b.ERRANDS[i][j][4])

static func greeting(b,i):
	var g=b.game
	var prev=recent(g,i)
	if int(friend(g,i).get("chat",-1))==g.day-1 and prev.has("later"):return prev.later
	var fallback=g.bay.resident_line(i)
	var words=b.lights.greeting(b,i,b.port_log.greeting(b,i,fallback))
	if words==fallback and not prev.is_empty() and chatted(g,i):return prev.answer
	return words

static func passing(g,i):
	if g.book.parcel_person()==i:return "这只面包是给我的？"
	if O.buyer(g)==i and O.ready(g):return "是说好的那篮菜吗？"
	if not pending(g,i).is_empty():return "那件事，我也在场。"
	var prev=recent(g,i)
	if not prev.is_empty() and int(friend(g,i).get("chat",-1))==g.day-1:return "昨天说的，后来啊……"
	var normal=V.passing(g,i)
	if Signals.available(g,i) and normal in [V.MORNING[i],V.MIDDAY[i],V.EVENING[i]]:return Signals.line(g,i)
	return normal

static func verb(g,i):
	if g.book.parcel_person()==i:return "送面包"
	if O.buyer(g)==i and O.ready(g):return "交菜"
	return "交谈"

# The last half-beat is an optional duet. Rehearsing again can change
# the arrangement at the window, but it never grants currency.
static func tune_choice(g):
	var latest=-1
	var branch=-1
	for n in 2:
		var heard=int(row(g,54+n).get("heard",0))
		if heard>0 and heard>=latest:
			branch=n
			latest=heard
	return branch

static func record(g,key,rest):
	var branch=int(key)-54
	if branch not in [0,1] or not g.bay.resident_near(10):return false
	if int(row(g,key).get("heard",0))<1 or rest<.32 or rest>.83:return false
	var old=g.market_snapshot()
	g.story.duet={"branch":branch,"pause":rest,"day":g.day}
	if g.save_game():return true
	g.market_restore(old)
	return false
