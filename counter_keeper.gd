extends "res://residents_actor.gd"

# The counter is separate from the twelve outdoor residents.
const Market=preload("res://market.gd")
const Ledger=preload("res://shop_ledger.gd")
var room
var point=-1
var speaking=false
var elapsed=0.
var topic=0
var lines=[]
var normal:Transform3D
var closeup:Transform3D
var catalog={}

# Indoor time is paused. Choose the staffed or self-service counter on entry.
const CLOSE=19.
var late=false
var glow
var phase=0.

func _lantern(h):
	var a=h.group(h,Vector3(-.55,.994,-1.98))
	var lamp=h.group(a,Vector3(.73,0,-.12))
	for y in [.075,.731]:
		h.tube(lamp,0,y,0,.552,.116,"26463f")
		h.tube(lamp,0,y+.047,0,.555,.036,"f0ac52")
	h.tube(lamp,0,.852,0,.63,.165,"28544d",.43)
	h.tube(lamp,0,.946,0,.23,.067,"eca14a")
	h.ball(lamp,0,1.012,0,.121,.118,.121,"d69942")
	for i in 6:
		var d=Vector3(.203,0,0).rotated(Vector3.UP,TAU*i/6.)
		h.rod(lamp,d+Vector3.UP*.11,d+Vector3.UP*.74,.029,"804329")
		var p=Vector3(.151,0,0).rotated(Vector3.UP,TAU*(i+.5)/6.)
		h.ball(lamp,p.x,.41,p.z,.149,.493,.154,"*ffbc4a")
	for j in [-1.,1.]:
		h.tube(lamp,0,.42+j*.207,0,.456,.026,"cc8739")
	h.ball(lamp,0,.423,.226,.141,.143,.038,"9f3522")
	h.ball(lamp,0,.423,.252,.078,.081,.024,"ffc66c")
	h.tube(lamp,0,.413,0,.334,.547,"*ffcd66")
	for side in [-1.,1.]:
		var page=h.group(a,Vector3(-.14+side*.268,.111,.088))
		page.rotation.z=side*.114
		h.box(page,0,-.044,0,.565,.066,.72,"22564e")
		h.box(page,0,0,0,.521,.071,.677,"f6d395")
		h.box(page,0,.036,0,.516,.021,.669,"fff1c2")
		for j in 6:
			h.box(page,0,.049,j*.084-.207,.424,.006,.009,"bb8965")
			if j%2==0:h.box(page,.04,.052,j*.084-.229,.254,.007,.021,"724331")
		h.box(page,-.14,.052,0,.009,.005,.591,"bd5d34")
	h.box(a,-.14,.166,.179,.044,.022,.723,"af3723")
	h.tube(a,.251,.192,.232,.125,.018,"c54423")
	h.rod(a,Vector3(-.571,.202,.275),Vector3(-.241,.206,-.157),.023,"895332")
	h.batch(a)
	glow=h._point(Vector3(.16,1.53,-1.59),"ffac45",.82,2.68)
	glow.shadow_enabled=false

func _customer():
	if topic>=lines.size() or lines[topic].size()<4:return -1
	var row=Market.jobs_on(room.game.day).get(lines[topic][3])
	if row==null:return -1
	var book=room.game.book
	var i=book.index_of_person(row[3])
	return i if book.D.PEOPLE[i][0]==row[3] else -1

func _where(i):
	var b=room.game.bay
	var zone=b.resident_zone(i)
	var area="风栖农舍" if i==b.residents.housed else (b.name_of(zone) if zone in b.PLACES else "镇外小路")
	return area+"   ·   "+b.resident_action(i)

func mount(h):
	room=h
	name="桂姨"
	h.add_child(self)
	late=h.game.clock>=CLOSE
	if late:
		name="夜间账本"
		_lantern(h)
	else:build(5,h.game.compact,true)
	position=Vector3(-.55,.075,-2.87)
	scale=Vector3.ONE*1.055
	for row in preload("res://goods.gd").LIST:catalog[row[0]]=row
	point=h.points.size()
	var p=h.points.back().duplicate()
	p.action="keeper"
	p.title="灯下留言" if late else "问桂姨"
	p.bounds=AABB(Vector3(-1.22,.88,-3.41),Vector3(1.32,1.62,1.04))
	p.head=position+Vector3(1.13,1.81,0)
	if late:
		p.bounds=AABB(Vector3(-.17,1.04,-2.41),Vector3(.72,1.04,.67))
		p.head=Vector3(.21,2.16,-1.98)
	h.points.append(p)
	h.blockers.append(Rect2(-1.96,-3.84,2.82,1.73))

func _suit(g):
	coat="23605c"
	trim="e7973d"
	hair="533434"
	skin="f2ac7b"
	super._suit(g)

func _hat(g):
	g.oval(.12,.482,-.346,.66,.529,.602,hair)
	g.turn(Vector3(0,.34,-.075),[[-.039,.554],[.018,.556],[.059,.526]],"b44031",Vector3.ONE,Vector3(-.115,0.,.055),24)
	for j in 5:
		var a=j*TAU/5.
		g.oval(.38+.085*cos(a),.34+.085*sin(a),.338,.13,.138,.097,"fff1c8")
	g.oval(.38,.34,.388,.118,.117,.081,GOLD)
	for s in [-1,1]:g.oval(s*.525,-.176,.1,.078,.13,.077,GOLD)
	preload("res://wardrobe_parts.gd").glasses(g,1)

func begin():
	room._reset_route()
	room.stick.reset()
	room.msg_timer=0.
	room.hero.hide()
	room.hero_shadow.hide()
	normal=room.cam.transform
	var aim=position+Vector3(0,1.08,0)
	closeup=Transform3D(Basis.IDENTITY,aim+Vector3(.48,2.1,10.)).looking_at(aim)
	if late:
		aim=Vector3(-.41,1.04,-1.745)
		closeup=Transform3D(Basis.IDENTITY,aim+Vector3(.54,6.73,7.1)).looking_at(aim)
	speaking=true
	elapsed=0.
	topic=0
	if not late:end_talk()
	_prepare()
	room.zones.clear()
	room.overlay.queue_redraw()

func _prepare():
	var g=room.game
	var day=g.day
	var orders=Market.jobs_on(day)
	# Use the same daily rollover and legacy quotas as the counter without
	# modifying a save just because someone asked about today's prices.
	var saved=g.story.get("shop",{})
	var preview={"day":day,"story":{"shop":saved.duplicate(true) if saved is Dictionary else {}}}
	var book=Ledger.sync(preview,catalog)
	var memories=[
		["小时候我站在这儿，踮着脚也够不着秤盘。","现在轮到我守铺子了。你看，柜台还是这么高。"],
		["有人买了两包种子，走出门又折回来。","说隔壁的地也闲着，让我多包一份。"],
		["账本上有一笔没写名字的旧账，旁边画着一条船。","后来有人送了一船木料来，正好够修那座桥。"],
		["这只铃铛以前挂在船头。听见它响，我就往码头跑。","如今铃一响，我还是忍不住往门口望。"],
		["那篮果子里有一个歪的，别替我挑出来。","留给我自己吃。朝阳的那半边，甜得很。"]]
	var pair=memories[(day-1)%memories.size()]
	var hello=pair[0]
	var after=pair[1]
	var sent=_packed_today()
	if room.counter_slip!="":
		hello="你托我留的单子就在手边。"
		after=room.counter_slip
	elif not sent.is_empty():
		var row=sent.back()
		hello=row[3]+"的"+catalog[row[0]][1]+"已经包好了。"
		after=WRAPS[row[0]]
	elif g.clock>=18.:
		hello="天黑了，我给你留了门口那盏灯。"
		after="回去沿着烤炉街走，石阶这边平整些。"
	if late:
		hello="我先回家吃饭了。账本压在灯下，买卖、交货照旧。"
		after=room.counter_slip if room.counter_slip!="" else "翻到委托那页，能看到街坊的去向。明早八点，我再来守柜台。"
	lines=[["桂姨的留条" if late else "柜边闲话",hello,after]]
	var used=book[0].used
	var offers=[]
	for id in book[1]:
		var left=maxi(0,Ledger.SPECIAL[id][1]-int(used.get(id,0)))
		offers.append(catalog[id][1]+("今天的加价份额已经收满了。" if left==0 else "每份 %d 金，还收 %d 份。"%[Ledger.SPECIAL[id][0],left]))
	lines.append(["今日加价",offers[0],offers[1]])
	for row in orders.values():
		if Market.delivered(g,row[0]):continue
		var need=row[1]-Market.Table.sale(g,row[0])
		var item=catalog[row[0]][1]
		var count="还差 %d 份"%need if need>0 else "你带的够了"
		lines.append([row[3]+"的托付",row[4],"%s ×%d，报酬 %d 金。%s。"%[item,row[1],row[2],count],row[0]])

func back():
	reading=false
	speaking=false
	if not late:end_talk()
	room.cam.transform=normal
	room.cam.size=9.42*(1.+room.margin.y/400.)
	room.hero.show()
	room.hero_shadow.show()
	room.zones.clear()
	room.overlay.queue_redraw()

func tick(dt):
	if late:
		phase+=dt
		glow.light_energy=.85+.047*sin(phase*4.7)+.03*sin(phase*7.9)
		if not speaking:return
	if not speaking:
		var look=room.hero.position-position
		look.z=maxf(.8,look.z)
		pose(dt,0.,.11*sin(idle*.82),look,false)
		return
	elapsed+=dt
	var f=smoothstep(0.,.35,elapsed)
	room.cam.transform=normal.interpolate_with(closeup,f)
	room.cam.size=lerpf(9.42,1.91 if reading else (2.52 if late else 3.28),f)*(1.+room.margin.y/400.)
	if reading or late:
		room.overlay.queue_redraw()
		return
	var age=talking_for
	talk_pose(dt,.05,Vector3(.48,2.1,10.),"happy" if topic==0 else "think",1.-smoothstep(2.,2.6,age),sin(PI*clampf(age/1.24,0.,1.)))
	room.overlay.queue_redraw()

func choose(key):
	if elapsed<.25:return
	if reading:
		read_action(key)
		return
	if key=="visit":
		var i=_customer()
		if i>=0:
			back()
			room._exit({"find_worker":i})
		return
	match key:
		"next":
			topic=(topic+1)%lines.size()
			talking_for=0.
			room._sound("seed")
		"trade":
			if lines[topic].size()>3:
				room.game.book.next_forge=lines[topic][3]
				room.game.book.request_day=room.game.day
			back()
			room._exit("shop")
		"back":back()

func paint(c):
	if reading:
		paint_tag(c)
		return
	var line=lines[topic]
	var client=_customer()
	if client>=0:
		var top=425 if late else 41
		room._card(c,312,top,656,74,"fff2d7",20,Color("c99148"),2)
		room._text(c,320,top+37,382,_where(client),21,"69432b",true)
		room._button(c,"visit","出门找"+room.game.book.D.PEOPLE[client][0],715,top+7,242,58,true)
	room._card(c,146,504,988,244,"143831f8",33,Color("f7da94"),3)
	room._card(c,190,478,168,54,"f8c968",21)
	room._text(c,190,505,168,"夜间自助" if late else "桂姨",24,"4b2a1e",true)
	room._text(c,387,534,506,line[0],21,"f9d795",true)
	room._text(c,884,534,209,"08:00 – 19:00" if not late else "08:00  回铺",18,"ffdfac")
	room._text(c,170,581,940,line[1],25,"fff4d9",true)
	room._text(c,170,620,940,line[2],23,"fff4d9")
	room._button(c,"back","先逛逛",204,658,208,62)
	room._button(c,"next",lines[(topic+1)%lines.size()][0]+"  ›",430,658,388,62)
	room._button(c,"trade","核对这单" if line.size()>3 else "看柜台",836,658,238,62,true)

const WRAPS={
	"carrot":"我把泥拍干净了，菜叶留在外头，闷着容易蔫。",
	"fiber":"让草芯在窗边晾一晚，明早点灯就少冒烟。",
	"stone":"我垫了块旧毡布，省得磕坏车板。",
	"copper":"我拿旧报纸裹了两道，铜角就不会划破布袋了。",
	"slime":"试釉只蘸半笔。我给他找了只小口瓶，路上洒不了。",
	"iron":"这几块真压手。你瞧，我把提绳换成了双股。",
	"crystal":"我在晶片之间夹了棉花。等挂起来再听它响吧。",
	"pearl":"我用深色布包着它，刚才关灯还能看见一点亮。",
	"core":"隔着盒盖也听得见。你走近些，像不像矿车过弯？"
}
var rack={}
var packed=[]
var parcels

func _packed_today():
	var g=room.game
	var jobs=Market.jobs_on(g.day)
	var rows=[]
	var ledger=g.story.get("shop",{})
	if ledger is Dictionary and int(ledger.get("day",0))==g.day:
		var receipts=ledger.get("receipts",[])
		if receipts is Array:
			for receipt in receipts:
				if not receipt is Array or receipt.size()<2 or receipt[0]!=3:continue
				var id=receipt[1]
				if jobs.has(id) and Market.delivered(g,id) and not jobs[id] in rows:rows.append(jobs[id])
		for id in jobs:
			if Market.delivered(g,id) and not jobs[id] in rows:rows.push_front(jobs[id])
	return rows

func _parcel_x(i):
	return (i-(packed.size()-1)*.5)*.466

func pack_orders():
	var before=packed.size()
	packed=_packed_today()
	if is_instance_valid(parcels):parcels.queue_free()
	rack.title="看货签" if packed.is_empty() else "今日包裹  ×%d"%packed.size()
	rack.head.y=1.27 if packed.is_empty() else 1.79
	if packed.is_empty():return
	parcels=room.group(room,Vector3(rack.pos.x,.94,rack.pos.y))
	room.box(parcels,0,-.002,0,1.51,.079,.94,"85422b")
	for j in 4:room.box(parcels,0,.049,(j-1.5)*.228,1.48,.034,.222,"c78344")
	for j in [-1,1]:
		room.box(parcels,j*.692,.075,0,.035,.031,.93,"f1bd5c")
	for i in packed.size():
		var p=room.group(parcels,Vector3(_parcel_x(i),.069,.054*sin(i*4.)))
		p.rotation.y=.09-.086*i
		var h=[.39,.526,.434][i]
		var ribbon=["328d7f","b74733","465387"][i]
		room.box(p,0,h/2,0,.388,h,.574,"db974f")
		room.box(p,0,h-.043,0,.401,.088,.588,"ffc66b")
		room.box(p,0,h/2,0,.068,h+.017,.599,ribbon)
		room.box(p,0,h/2,0,.41,h+.019,.062,ribbon)
		room.box(p,.059,h*.56,.307,.172,.136,.016,"fff2cd").rotation.z=-.14
		room.ball(p,.057,h*.58,.324,.063,.063,.019,"be3f29")
		for side in [-1,1]:
			var loop=room.ball(p,side*.063,h+.056,0,.158,.075,.09,ribbon)
			loop.rotation.z=.39*side
			room.box(p,side*.076,h+.022,.077,.04,.016,.17,ribbon).rotation.y=side*.61
		room.ball(p,0,h+.062,0,.075,.078,.091,"ffe2a1")
		for j in [-1,1]:room.box(p,.057,h*.58+j*.047,.32,.126,.009,.006,"ba7739")
	room.batch(parcels)
	if packed.size()>before and is_instance_valid(room.overlay):
		room._say(packed.back()[3]+"的包裹放在门边了。点货签能看今天的交付。")


var reading=false

func read_tags():
	if packed.is_empty():
		room._say("桂姨把空货签压在木箱上。交付街坊委托后，包裹就搁在这里。")
		return
	begin()
	reading=true
	topic=packed.size()-1
	var target=parcels.position+Vector3(0,.05,0)
	closeup=Transform3D(Basis.IDENTITY,target+Vector3(1.8,4.25,8.)).looking_at(target)

func read_action(key):
	match key:
		"next":
			topic=(topic+1)%packed.size()
			room._sound("seed")
		"back":back()
		"trade":
			var index=room.game.book.index_of_person(packed[topic][3])
			back()
			room._exit({"find_worker":index})

func paint_tag(c):
	var row=packed[topic]
	var center=room.label_at(parcels.position+Vector3(_parcel_x(topic),[.39,.526,.434][topic]+.30,0))
	if elapsed>.33:
		var x=center.x
		var y=center.y+4.*sin(elapsed*4.)
		c.draw_colored_polygon(PackedVector2Array([Vector2(x-15,y-18),Vector2(x+15,y-18),Vector2(x,y)]),Color("654433"))
		c.draw_colored_polygon(PackedVector2Array([Vector2(x-12,y-19),Vector2(x+12,y-19),Vector2(x,y-4)]),Color("ffe78c"))
	room._card(c,155,506,970,236,"fff1d1",27,Color("c98244"),4)
	room._card(c,182,533,202,72,"276557",18)
	room._text(c,184,569,198,"给"+row[3],27,"fff5db",true)
	room._text(c,406,548,488,catalog[row[0]][1]+" ×"+str(row[1])+"     ·     已结清 %d 金"%row[2],24,"503128",true)
	room._text(c,408,600,661,WRAPS[row[0]],21,"684234")
	room._text(c,872,548,203,"货签   %d / %d"%[topic+1,packed.size()],21,"9a522a",true)
	var client=room.game.book.index_of_person(row[3])
	room._card(c,397,432,486,58,"fff1d1",19)
	room._text(c,405,461,470,_where(client),21,"503128",true)
	room._button(c,"back","放回去",210,650,220,62)
	if packed.size()>1:room._button(c,"next","下一份",455,650,235,62)
	room._button(c,"trade","出门找"+row[3],723,650,329,62,true)
