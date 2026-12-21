extends RefCounted
# The road, the living room and the hill share a resident. No extra NPC.
const D=preload("res://town.gd")
const FIELD=preload("res://first_walk.gd")
const Table=preload("res://hearth_table.gd")
const FOOD=Table.PICNIC
const PLATES=["鲜橘和面包","橘子酱面包","鱼汤和草莓"]
const FLIGHTS=["归燕","锦鲤"]
const BLUFF=preload("res://orange_bluff.gd")
const SPOT=BLUFF.SPOT
const SEAT=BLUFF.SEAT
const POSTCARDS=[
	"给自己寄信的好处，是能挑个刮风的日子拆。",
	"收线慢点。我给那根竹骨开了孔，你听，它会响。",
	"头一回你送我面包，我还在想，这孩子哪有空坐下吃一顿。",
	"风大得很。回去做面包，我要把这一层层的浪也烤进去。",
	"从这里看，船小得像橘子瓣。可我认得每一盏灯。",
	"夹板刚拆的那只白鹭，在坡顶站了一上午，才敢往下跳。",
	"你看，那只鸟没有拍翅膀。它找到了一条咱俩看不见的路。",
	"浪花落下去之前，边上有一圈青。下回试釉，我就照这个颜色。",
	"今天我没带表。面包吃完就算中午，影子碰到水就回去。",
	"厨房那扇窗正对这儿。我哥看见风筝，就知道我没走远。",
	"总觉得钟声只往水上走。原来站在这儿，也能听见最后一下。",
	"那次你来送面包，我忙着记水位。好像还没跟你说过，谢谢。"]
const CANCEL="先收起来"
var point={"target":"outing","title":"东岸风筝坡","zone":"","pos":Vector3(SPOT.x,.05,SPOT.y),"npc":null,"node":null}
var bluff
var scene_key=""
var partner=-1
var stride=preload("res://side_by_side.gd").new()
var backlog=[]
var pending_time=0.
var quiet=0.
var where=Vector2.INF
var pointing=0.
var previous=""
var spoken={}
var comment=""
var timer=0.
var exposure=false

static func record(g):
	var o=g.story.get("outing",{})
	return o if o is Dictionary else {}
static func today(g):
	var o=record(g)
	return o if int(o.get("day",-1))==g.day else {}
static func friend_id(g):
	var who=int(today(g).get("with",-1))
	return who if who in range(12) else -1
static func name_of(i):
	return "独自出门" if i<0 else D.PEOPLE[i][0]
static func key(g):
	return int(g.story.choices[23]) if g.story.m>=24 and g.story.choices.size()>=24 else -1
static func first_visitor(g):
	return 11 if g.story.choices.size()>2 and int(g.story.choices[2])==1 else 2
static func flew(g):return today(g).has("kite")
static func shared(g):return today(g).has("plate")
static func partner_free(g):
	return g.story.m>=3 and not today(g).has("joined") and not shared(g)
static func mail_ready(g):
	return key(g)==1 and partner_free(g) and not g.tea.is_hosting(g) and g.tea.status(g)=="waiting"
static func arrive(g):
	# Part of the sleep transaction. A reservation made by the player wins.
	if key(g)!=0 or record(g).has("offered"):return
	var t=g.tea.data(g)
	if int(t.get("tomorrow",-1))==g.day or int(g.story.get("lantern",{}).get("last_day",-2))==g.day-1:return
	var id=first_visitor(g)
	var times=t.get("visits",{}).duplicate(true)
	times[str(id)]=int(times.get(str(id),0))+1
	t.merge({"state":"visiting","day":g.day,"guest":id,"visits":times},true)
	g.story.teatime=t
	var o=record(g)
	o.offered=g.day
	g.story.outing=o

static func alarm(g):
	if int(record(g).get("offered",-1))==g.day:return name_of(first_visitor(g))+"在客厅，门边多了一只风筝。"
	if mail_ready(g) and not record(g).has("joined"):return "叶舟在红邮筒留了张小纸条。"
	return ""

static func join(g,id,mail=false):
	if not partner_free(g) or not id in range(12):return false
	if mail:
		if not mail_ready(g) or id!=0 or not g.bay.at_point(g.bay._link("B","story")):return false
	else:
		if g.tea.status(g)!="visiting" or g.tea.guest(g)!=id:return false
		if not is_instance_valid(g.book.active) or g.book.active.get("room_id")!="home" or not g.book.active.panel_active:return false
	var before=g.market_snapshot()
	var o=current(g)
	o["with"]=id
	o.joined=g.day
	o.source="post" if mail else "tea"
	var t=g.tea.data(g)
	t.merge({"day":g.day,"state":"finished","guest":id},true)
	g.story.teatime=t
	if not g.save_game():
		g.market_restore(before)
		return false
	g.bay.refresh_tea()
	return true
static func current(g):
	var o=record(g)
	if int(o.get("day",-1))!=g.day:
		for k in ["with","joined","plate","kite","source","picture","pack"]:o.erase(k)
		o.day=g.day
	g.story.outing=o
	return o
func finish_chat():
	# A conversation the player has chosen supersedes passing remarks.
	timer=0.
	pending_time=0.
	backlog.clear()
	comment=""

func start_day():
	partner=-1
	previous=""
	spoken.clear()
	finish_chat()
	stride.reset()
	where=Vector2.INF
	quiet=0.
	pointing=0.
	scene_key=""
func near(g):return g.bay.active=="" and g.bay.xz(g.hero.position).distance_to(SPOT)<1.55
func update_world(b,dt):
	var g=b.game
	var hero=b.xz(g.hero.position)
	quiet=quiet+dt if where.distance_squared_to(hero)<.0002 else 0.
	where=hero
	if not b.ducks.focused() and not b.trail.arrived and not g.photo:
		if timer<=0. and not backlog.is_empty() and quiet>.37:
			comment=backlog.pop_front()
			timer=pending_time if pending_time>0. else 3.8
			pending_time=0.
		if quiet>.15:timer=maxf(0.,timer-dt)
		elif timer>0.:
			# Finish this sentence at the next stop.
			if timer>1.05:
				backlog.push_front(comment)
				pending_time=timer
			timer=0.
	var dist=hero.distance_squared_to(SPOT)
	if dist<390. and not is_instance_valid(bluff):
		bluff=load("res://orange_bluff.gd").new()
		g.add_child(bluff)
		bluff.build(g)
		point.pos=b.flat(SPOT)
	if is_instance_valid(bluff):
		bluff.visible=dist<480. or g.overview
		bluff.set_process(bluff.visible)
		var p=int(today(g).get("plate",{}).get("course",-1))
		var k=int(today(g).get("kite",{}).get("variant",-1))
		var tag=str(p)+"/"+str(k)
		if scene_key!=tag:
			scene_key=tag
			bluff.show_lunch(p,k)
	if partner<0:return
	var zone=b.area_at(hero)
	if zone=="" and dist<26.:zone="hill"
	if zone=="" and hero.x>32 and hero.y>3. and hero.y<17.:zone="shore"
	if zone==previous:return
	previous=zone
	if zone=="" or spoken.has(zone):return
	var voices={"A":"风筝我拿着，你腾出手来。","D":"七号树底下好香。给咱俩留一颗吧。","F":"这会儿去渡口，还能闻到刚出炉的面包。","B":"面包房后墙那扇小窗，能闻到黄油味。","I":"昨天那班船，是从这里进港的。","G":"往南走吧。风从湖面上过来，正好。","shore":"你看草尖，风是从水面吹来的。","hill":"我想坐靠水那一边。"}
	if voices.has(zone):
		spoken[zone]=true
		if zone!="A" or not shared(g):
			if backlog.size()>=2:backlog.pop_back()
			backlog.append(voices[zone])
func begin_step(b):
	var i=friend_id(b.game)
	if partner!=i:
		var old=partner
		partner=i
		finish_chat()
		stride.reset()
		var crew=b.residents
		if old>=0 and old!=crew.housed:
			var r=crew.all[old]
			crew._depart(b,r,crew._shift(old,b.game.clock))
		if i<0:return
		var n=crew.all[i]
		n.way.clear()
		var here=b.xz(b.game.hero.position)
		for delta in [Vector2(-1.04,.55),Vector2(1.12,-.16),Vector2(.21,1.08),Vector2.ZERO]:
			if b.can_walk(here+delta) and b.straight(here,here+delta):
				n.at=here+delta
				break
		crew._rehome(b,n)
		spoken.clear()
		previous=""
	return
func step_with(b,n,dt,hero):
	var look=b.ducks.glance(b,hero)
	stride.step(b,n,dt,hero,hero.distance_squared_to(SPOT)<3.9,SEAT,look)
	var aim=1. if look.is_finite() and not b.ducks.done() and stride.idle>.12 else 0.
	pointing=move_toward(pointing,aim,dt*3.5)
	if pointing>0.:
		var a=n.actor
		var tilt=a.rig.get_bone_pose_rotation(a.head)
		a.rig.set_bone_pose_rotation(a.head,tilt*Quaternion(Vector3.RIGHT,.64*pointing))
		var arm=a.arms[0]
		for k in 2:
			var from=a.rig.get_bone_pose_rotation(arm[k])
			var to=Quaternion.from_euler(Vector3(-.84,.13,-.18) if k==0 else Vector3(-.23,0.,0.))
			a.rig.set_bone_pose_rotation(arm[k],from.slerp(to,pointing))
func draw(b,u):
	var g=b.game
	var d=b.xz(g.hero.position).distance_to(SPOT)
	if d<5.6:
		var at=g.cam.label_at(b.flat(SPOT)+Vector3(.51,2.56,0))
		b.label(u,at,"东岸 · 风筝坡",point,b.GOLD)
	if timer>0 and partner>=0 and not g.photo and not b.trail.arrived and not b.ducks.focused():
		var n=b.residents.all[partner]
		var p=g.cam.label_at(n.actor.position+Vector3.UP*2.93)
		p.x=clampf(p.x,270,1010)
		p.y=clampf(p.y-59,136,491)
		var w=comment.length()*19.+42
		b.signs.append([Rect2(p.x-w*.5,p.y-28,w,53),n.p])
		u.pill(p.x-w*.5,p.y-28,w,53,Color("fff5dbf5"),22)
		u.text(p.x,p.y+6,comment,19,Color("285349"),true,0)
func guide(b):
	b.close()
	b.game.bay.mark_point(point)
func greet(b):
	var g=b.game
	if not mail_ready(g) or not g.bay.at_point(g.bay._link("B","story")):return
	b.wipe()
	FIELD.panel(b,0,"邮筒背面    /    东岸来的风","你把备用钥匙放在我这儿，我就没往你家跑。\n倒是今天，信送完了。能不能陪我去坡上放一回风筝？")
	b.button("下回再约",354,655,310,66,b.close,false)
	b.button("和叶舟去东岸",686,655,470,66,from_post.bind(b))
func from_post(b):
	var g=b.game
	if not join(g,0,true):
		g.say("没能保存邀约。请稍后再试。")
		return
	guide(b)


func prompt(g):
	if friend_id(g)>=0:return name_of(friend_id(g))+"和我    ·    风筝坡"
	if mail_ready(g):return "邮筒上夹着叶舟的字条"
	if alarm(g)!="":return name_of(first_visitor(g))+"带了风筝，在客厅等你"
	return "风筝坡    ·    野餐与相册"
func _ingredient(b,id,x,y):
	var art=preload("res://conversation_page.gd").new()
	art.live=false
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	art.position=Vector2(x,y)
	art.size=Vector2(54,54)
	art.draw.connect(preload("res://life_art.gd").icon.bind(art,id,27,27,.78))
	b.root.add_child(art)

func pack_list(b,k=-1,hint=""):
	var g=b.game
	if is_instance_valid(b.active):return
	if shared(g):route(b);return
	var chosen=Table.planned(g)
	if k<0:k=maxi(0,chosen)
	if k not in range(3):return
	b.wipe()
	b.sheet()
	b.label("东岸出游    /    今天的野餐篮",118,85,840,66,29,b.TEAL)
	b.button("回到邀约",827,88,195,53,route.bind(b),false,20)
	for n in 3:
		var title=PLATES[n]+("   ·   已留" if n==chosen else "")
		b.button(title,117+n*354,167,336,72,pack_list.bind(b,n),n==k,23)
	var lines=Table.shopping(g,k)
	var price=Table.price(lines)
	var recipe=Table.cook_for(g,k)
	var need=Table.needs(g,k)
	b.blank(114,260,483,309,Color("f3e2be"),25)
	b.label("每样备一份" if recipe<0 else "先做一份"+Table.RECIPES[recipe][1],141,274,423,58,25,b.TEAL)
	var index=0
	for id in need:
		var count=g.stock(id)
		var y=344+index*65
		var have=count>=need[id]
		b.blank(135,y,441,54,Color("fff6df"),17)
		_ingredient(b,id,144,y)
		b.label(b.item_name(id)+" × "+str(need[id]),207,y,160,54,22,b.INK)
		b.label("已有 "+str(count) if have else "还缺 "+str(need[id]-count),362,y,190,54,21,b.TEAL if have else b.RED,true)
		index+=1
	b.blank(614,260,545,309,Color("1a4841"),25)
	var shop=not lines.is_empty()
	var post=mail_ready(g)
	var who=friend_id(g)
	var title="一起去风筝坡"
	var detail="食材已经备齐。到了坡上，选「铺野餐布」。"
	var dest="hill"
	if shop:
		title="杂货铺    /    还需 %d 金"%price
		var missing=[]
		for x in lines:missing.append(x[3]+" × "+str(x[1]))
		detail="、".join(missing)+"。\n"+("可先去采集，或在家里翻翻收纳箱。" if price>g.gold else ("买齐后去农舍小灶做饭。" if recipe>=0 else "到店后按清单逐样买，途中也能自己采。"))
		dest="store"
	elif recipe>=0:
		title="农舍    /    客厅小灶"
		detail="材料齐了。做一份"+Table.RECIPES[recipe][1]+"，收进背包后再出发。"
		dest="home"
	elif who<0:
		dest="meet"
		title="烤炉街    /    红邮筒" if post else ("农舍    /    客厅" if g.tea.is_hosting(g) else "农舍    /    门前风铃")
		detail="和叶舟约好再去湖边。" if post else "先和来访的朋友聊聊，再带上风筝出门。"
	b.label(title,640,276,502,62,26,Color("ffdb91"))
	b.label(detail,640,338,497,115,22,Color("fff3d7"))
	b.label("口袋里有 %d 金    ·    不会自动购买"%g.gold,640,470,494,68,20,Color("addbc6"))
	var info="留到今天结束，出售时会留足食材。只记一餐，改选后替换。"
	if chosen==k:info="今日已预留。去手账点东岸邀约，可以随时查看下一站。"
	b.label(hint if hint!="" else info,120,574,1040,50,20,b.RED if hint!="" else b.HINT,true)
	b.button("取消预留" if chosen==k else "记下这餐",120,628,292,69,_save_pack.bind(b,k,"cancel" if chosen==k else "stay",g.day),false,22)
	var action={"store":"标出杂货铺","home":"标出农舍","meet":("标出红邮筒" if post else ("标出农舍" if g.tea.is_hosting(g) else "标出风铃")),"hill":("铺野餐布" if near(g) else "标出风筝坡")}[dest]
	b.button(("" if chosen==k else "记下并")+action,620,628,539,69,_save_pack.bind(b,k,dest,g.day),true,23)

func _save_pack(b,k,dest,day):
	var g=b.game
	if day!=g.day or k not in range(3) or shared(g) or is_instance_valid(b.active):return
	if Table.planned(g)!=k or dest=="cancel":
		var old=g.market_snapshot()
		var o=current(g)
		if dest=="cancel":o.erase("pack")
		else:o.pack=k
		if not g.save_game():
			g.market_restore(old)
			pack_list(b,k,"清单没能保存，原来的预留还在。请重试。")
			return
		g.sounds.play("ding")
		g.say("野餐预留已取消" if dest=="cancel" else "今日野餐   ·   "+PLATES[k])
	match dest:
		"store","home":
			b.close()
			g.bay.mark_point(b.entrances.list[4 if dest=="store" else 0])
		"meet":rendezvous(b,mail_ready(g))
		"hill":
			if near(g):menu(b)
			else:guide(b)
		_:pack_list(b,k,"预留已取消，食材还在背包里。" if dest=="cancel" else "")

func route(b):
	var g=b.game
	if near(g) and friend_id(g)>=0:hill(b);return
	b.wipe()
	b.sheet()
	var i=friend_id(g)
	var post=mail_ready(g)
	var house=(g.tea.is_hosting(g) or g.tea.status(g)=="waiting" and not post) and partner_free(g)
	var person=i if i>=0 else (0 if post else g.tea.guest(g))
	b.label("一起出门    /    东岸风筝坡",113,86,905,58,27,b.TEAL)
	b.blank(117,166,381,405,Color("e8cd99"),22)
	b.person(person,128,176,359)
	b.label(name_of(person),120,530,375,42,21,b.TEAL,true)
	b.label("双潮闸和青瓷坡之间，靠水那条路。",535,173,624,81,28,b.TEAL)
	var note="想自己放风筝，空手就能去。和茶客一起出门，还可以在湖边分一顿午饭。"
	if i>=0:note="风筝由"+name_of(i)+"背着。可以绕去旧园摘果，去烤炉街买面包。走到坡上再决定吃什么。"
	elif post:note="我把今天的信都送完了。要是愿意散散步，在烤炉街红邮筒等我吧。     —— 叶舟"
	elif house:note="去客厅和"+name_of(person)+"聊聊，带上风筝一起出门。" if g.tea.is_hosting(g) else "先在门口的风铃约人喝茶，再到客厅请客人一起出门。风筝我先替你搁在这儿。"
	if key(g)==0 and house and not g.tea.is_hosting(g) and not record(g).has("offered"):
		note="今天可去门前摇风铃约茶。若没另约人，"+name_of(first_visitor(g))+"会找个早晨带风筝来客厅。"
	if shared(g):note="今天的野餐布还在。手里有线，风筝想放几次都行。"
	if i<0 and not partner_free(g) and not shared(g):note="今天已经道过别了。风筝还能自己放，明天再约一顿野餐。"
	b.label(note,539,253,600,129,24,b.INK)
	var pack=Table.planned(g)
	b.blank(528,395,621,175,Color("f0e3c4"))
	if shared(g):
		b.label("今天一起吃了"+PLATES[int(today(g).plate.course)]+"。",551,408,565,74,24,b.TEAL)
		b.label("去坡上拍张合照，或在相册选一张摆上书桌。",551,482,578,62,20,b.INK)
	elif i<0 and not partner_free(g):
		b.label("风筝已经收好，独自出发不需要带食物。",549,413,576,130,22,b.TEAL,true)
	else:
		var ready=[]
		for n in 3:
			if enough(g,n):ready.append(PLATES[n])
		var text="还没备齐，先看看需要带什么。" if ready.is_empty() else "可带  "+ "、".join(ready)
		if pack>=0:text=PLATES[pack]+("    ·    已备齐" if enough(g,pack) else "    ·    还需准备")
		b.label(text,546,400,583,77,21,b.TEAL,true)
		b.button("查看野餐篮" if pack>=0 else "准备野餐篮",553,484,571,66,pack_list.bind(b),true,23)
	b.button("翻开相册",123,605,250,77,album.bind(b),false)
	if post or house:
		b.button("自己去放风筝",393,605,343,77,guide.bind(b),false)
		b.button("标出红邮筒" if post else ("标出农舍" if g.tea.is_hosting(g) else "标出风铃"),756,605,396,77,rendezvous.bind(b,post))
	else:
		if i>=0:b.button("今天先告别",393,605,343,77,part.bind(b),false)
		b.button("标出风筝坡",756,605,396,77,guide.bind(b))
func rendezvous(b,post):
	b.close()
	if post:b.game.bay.mark_point(b.game.bay._link("B","story"))
	else:b.game.bay.mark_tea()
func part(b,error=""):
	var g=b.game
	var i=friend_id(g)
	if i<0:return
	b.wipe()
	FIELD.panel(b,i,"沿途    /    今天先到这儿？","我再顺着这条路走一段就回去。\n明天还想见面的话，在门前的风铃留个口信。",error)
	b.button("继续同行",356,655,339,68,b.close,false)
	b.button("道别",715,655,444,68,bye.bind(b,i))
func bye(b,i):
	var g=b.game
	if i!=friend_id(g):return
	var before=g.market_snapshot()
	current(g).erase("with")
	current(g).erase("pack")
	if not g.save_game():
		g.market_restore(before)
		part(b,"没有存好，再试一次吧。")
		return
	b.close()
	g.bay.unmark()
	g.say(name_of(i)+"朝你挥了挥手。")
func talk(b):
	var i=friend_id(b.game)
	if i<0:return
	finish_chat()
	b.wipe()
	var s=POSTCARDS[i] if shared(b.game) else "我留了半天给你。去风筝坡也好，沿路逛逛也好。"
	s=b.game.bay.ducks.memory(b.game,i,s)
	FIELD.panel(b,i,"一起出门    /    "+b.date_str(),s)
	b.button("在镇上聊聊",356,655,239,68,b.meet.bind(i),false)
	b.button("先告别",609,655,207,68,part.bind(b),false)
	b.button("野餐与风筝",831,655,329,68,route.bind(b))
func enough(g,k):
	return k in range(3) and g.stock(FOOD[k][0])>0 and g.stock(FOOD[k][1])>0
func hill(b,err=""):
	var g=b.game
	if is_instance_valid(b.active) or not near(g):return
	var i=friend_id(g)
	b.wipe()
	var title="风筝坡    /    "+("餐后的风" if shared(g) else "湖边的午后")
	var line="木牌上写着，风筝用过就请绕好线。\n底下还有一行小字。下回，带个朋友来吃饭。"
	if i>=0:
		line="我拿了两只风筝。那只燕子放得稳，锦鲤的尾巴好看。\n先吃一点，还是先去跑两圈？"
		if shared(g):line=POSTCARDS[i]+"\n把风筝留在天上，咱们一起拍张照片吧。"
	if flew(g) and not shared(g):line="风筝挂在天上了。趁风还在，慢慢把线放出去。"
	FIELD.panel(b,i if i>=0 else 9,title,line)
	if i<0 and partner_free(g) and key(g)>=0:b.button("去找同伴",822,395,343,65,route.bind(b),false)
	if err!="":b.label(err,354,617,806,35,18,b.RED)
	if i>=0 and not shared(g):
		b.button("铺野餐布",356,661,234,63,menu.bind(b),true)
	else:b.button("翻开相册",356,661,234,63,album.bind(b),false)
	b.button("再放一次" if flew(g) else "放风筝",606,661,242,63,select_kite.bind(b),i<0 or shared(g))
	b.button("拍张合照" if i>=0 else "留张照片",863,661,295,63,shutter.bind(b),false)
func menu(b):
	var g=b.game
	if not near(g) or shared(g) or friend_id(g)<0:return
	b.wipe()
	b.sheet()
	b.label("野餐篮    /    "+name_of(friend_id(g))+"和我",112,91,872,53,26,b.TEAL)
	for k in 3:
		var y=175+k*136
		var row=FOOD[k]
		b.blank(108,y,1059,122,Color("f4e3be") if enough(g,k) else Color("f0e9d3"))
		b.label(PLATES[k]+("  ·  已留" if k==Table.planned(g) else ""),142,y+12,357,47,25,b.TEAL)
		b.label(["分半个橘子，剩下一半留给路上。","厨房熬的酱，趁面包还热。","先掀汤盖，让风把热气带走。"][k],143,y+61,487,44,20,b.HINT)
		b.label("%s  %d\n%s  %d"%[b.item_name(row[0]),g.stock(row[0]),b.item_name(row[1]),g.stock(row[1])],623,y+12,214,95,20,b.INK)
		if enough(g,k):b.button("带上这两样",856,y+24,274,74,start.bind(b,"plate",k))
		else:b.button("查看缺料",856,y+24,274,74,pack_list.bind(b,k),false,21)
	b.label("每样一份，确认后取用。",123,608,400,72,22,b.INK)
	b.button("备餐清单",554,611,273,69,pack_list.bind(b),false)
	b.button("放回篮子",855,611,273,69,hill.bind(b),false)
func select_kite(b):
	var g=b.game
	if not near(g):return
	b.wipe()
	var i=friend_id(g)
	var best=record(g).get("best",0)
	FIELD.panel(b,i if i>=0 else 9,"风筝坡    /    风从水面来","车上有两卷线。让风筝挨着风标飞过去，看看能放多高。\n"+("最好的一回，放到了 %d 米。"%int(best) if best>0 else "我把线轴交给你。"),"")
	b.button("归燕",356,655,370,68,start.bind(b,"kite",0))
	b.button("锦鲤",747,655,412,68,start.bind(b,"kite",1),false)
func start(b,kind,j):
	var g=b.game
	var i=friend_id(g)
	if not near(g) or is_instance_valid(b.active):return
	if kind=="plate" and (not enough(g,j) or i<0 or shared(g)):return
	if kind=="kite" and j not in [0,1]:return
	var v=load("res://"+("picnic_cloth" if kind=="plate" else "kite_flight")+".gd").new()
	v.game=g
	v.companion=i if i>=0 else 9
	if kind=="plate":v.course=j
	else:v.variant=j
	b.wipe()
	b.root.get_child(0).hide()
	g.journal.hide()
	b.active=v
	v.finished.connect(finish.bind(b,v,g.day,i,kind,j),CONNECT_ONE_SHOT|CONNECT_DEFERRED)
	b.root.add_child(v)
func finish(result,b,v,day,i,kind,j):
	if not is_instance_valid(v) or b.active!=v:return
	v.hide()
	v.set_process_input(false)
	b.active=null
	if result.is_empty():b.close();return
	settle(b,day,i,kind,j,result)
func settle(b,day,i,kind,j,r):
	var g=b.game
	if day!=g.day or not near(g) or friend_id(g)!=i or is_instance_valid(b.active):b.close();return
	var before=g.market_snapshot()
	var msg=""
	if kind=="plate":
		if shared(g) or i<0 or not enough(g,j) or int(r.get("course",-1))!=j or not r.get("layout") is Array:hill(b,"野餐篮里的东西变了。");return
		var o=current(g)
		for item in FOOD[j]:g.change_item(item,-1)
		o.erase("pack")
		o.plate={"course":j,"layout":r.layout.duplicate(true),"id":i}
		var f=g.story.friends.get(name_of(i),{"done":0,"love":0})
		var gain=int(f.love)<10
		if gain:f.love=int(f.love)+1
		g.story.friends[name_of(i)]=f
		var dinners=o.get("meals",{})
		dinners[str(i)]=int(dinners.get(str(i),0))+1
		o.meals=dinners
		msg=PLATES[j]+"    /    "+name_of(i)+("  好感 +1" if gain else "又陪你坐了一会儿。")
	elif kind=="kite":
		if int(r.get("variant",-1))!=j or int(r.get("stars",0)) not in [1,2,3] or int(r.get("height",-1))<0:b.close();return
		var first=not flew(g)
		var o=current(g)
		o.kite={"variant":j,"stars":int(r.stars),"height":int(r.height)}
		var best=int(o.get("best",0))
		o.best=maxi(best,int(r.height))
		if first:g.story.stamps+=1
		msg=FLIGHTS[j]+"    %d 米"%int(r.height)+("    新纪录" if int(r.height)>best else "")+("    邮票 +1" if first else "")
	else:return
	if not g.save_game():
		g.market_restore(before)
		b.wipe()
		FIELD.panel(b,i if i>=0 else 9,"东岸    /    没能保存","物品和今天的记录都没有改动。\n等手里的事忙完，再试一次。")
		b.button("重新保存",823,655,336,68,settle.bind(b,day,i,kind,j,r))
		return
	g.sounds.play("ding")
	update_world(g.bay,0.)
	hill(b,msg)


func shutter(b):
	var g=b.game
	if exposure or is_instance_valid(b.active) or not near(g):return
	var i=friend_id(g)
	exposure=true
	b.wipe()
	var stage=b.root
	stage.hide()
	g.hud.hide()
	var tr=g.cam.global_transform
	var far=g.attributes.dof_blur_far_distance
	var near_plane=g.attributes.dof_blur_near_distance
	var angle=g.body.rotation.y
	var look=b.game.bay.flat(SPOT)+Vector3(.12,.84,-.24)
	var n=g.bay.residents.all[i] if i>=0 else null
	for j in 17:
		if n:g.bay.outing.step_with(g.bay,n,.064,g.bay.xz(g.hero.position))
		var f=smoothstep(0.,1.,j/16.)
		g.cam.position=tr.origin.lerp(look+Vector3(2.58,8.48,10.16),f)
		g.cam.look_at(g.camera_target.lerp(look,f))
		g.attributes.dof_blur_far_distance=lerpf(far,14.3,f)
		g.attributes.dof_blur_near_distance=lerpf(near_plane,7.9,f)
		g.body.rotation.y=lerp_angle(angle,.27,f)
		if n:n.actor.rotation.y=lerp_angle(n.actor.rotation.y,-.54,f)
		await b.get_tree().process_frame
	g.sounds.play("seed",-8.,1.23)
	var photo=""
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var frame=g.get_viewport().get_texture().get_image()
		if frame and not frame.is_empty():
			frame.resize(640,400,Image.INTERPOLATE_LANCZOS)
			photo=Marshalls.raw_to_base64(frame.save_jpg_to_buffer(.88))
	g.body.rotation.y=angle
	g.cam.global_transform=tr
	g.attributes.dof_blur_far_distance=far
	g.attributes.dof_blur_near_distance=near_plane
	g.hud.show()
	exposure=false
	if b.root!=stage or not is_instance_valid(stage):return
	if photo=="" and DisplayServer.get_name()!="headless":hill(b,"没有拍清楚。请再试一次。");return
	var image={"day":g.day,"id":i,"frame":photo,"dish":int(today(g).get("plate",{}).get("course",-1)),"variant":int(today(g).get("kite",{}).get("variant",-1))}
	preview(b,image)
func collect(b,r):
	var g=b.game
	if not near(g) or g.day!=r.day or r.id!=friend_id(g):b.close();return
	var before=g.market_snapshot()
	var o=current(g)
	var photos=o.get("photos",{}).duplicate()
	photos[str(r.id)]=r
	o.photos=photos
	if not o.has("pin"):o.pin=str(r.id)
	if not g.save_game():
		g.market_restore(before)
		preview(b,r,"没能保存，旧照片还在。")
		return
	g.sounds.play("ding")
	album(b,0)
func preview(b,r,notice=""):
	b.wipe()
	b.sheet()
	var old=record(b.game).get("photos",{}).has(str(r.id))
	b.label("东岸    /    刚拍的照片",112,90,870,54,25,b.TEAL)
	mount_photo(b,r)
	b.label(notice if notice!="" else ("相册里有同一位的照片，保存会替换旧照。" if old else "照片只留在这个本机存档里。"),115,615,519,73,19,b.RED if old or notice!="" else b.HINT)
	b.button("再拍一次",621,607,240,78,shutter.bind(b),false)
	b.button("替换旧照" if old else "放进相册",878,607,275,78,collect.bind(b,r))
func mount_photo(b,r):
	b.blank(114,164,648,408,Color("d6bb8e"),13)
	b.blank(109,158,648,408,Color.WHITE,13)
	var shot=preload("res://heron_album.gd").image_of(r) if not r.get("frame","").is_empty() else null
	if shot:b.image_at(shot,119,168,628,388)
	else:b.label("东岸风筝坡",137,303,595,88,32,b.TEAL,true)
	var i=int(r.id)
	b.label("第 %d 天    /    风筝坡"%int(r.day),792,171,370,56,21,b.HINT)
	b.label(name_of(i)+("和我" if i>=0 else ""),792,236,374,69,33,b.TEAL)
	var detail=PLATES[int(r.dish)] if int(r.dish)>=0 else "湖边散步"
	if int(r.variant)>=0:detail+="   ·   "+FLIGHTS[int(r.variant)]
	b.label(detail,793,306,385,56,22,b.RED)
	b.label(POSTCARDS[i] if i>=0 else "把线放出去，岸上的声音就只剩下风和芦苇了。",794,373,349,168,24,b.INK)
func album(b,index=0):
	var g=b.game
	var o=record(g)
	var photos=o.get("photos",{}).values()
	photos.sort_custom(func(a,r):return a.day>r.day)
	b.wipe()
	b.sheet()
	b.label("野餐相册    /    %d 位朋友    ·    最高 %d 米"%[o.get("meals",{}).size(),int(o.get("best",0))],115,88,801,53,24,b.TEAL)
	if photos.is_empty():
		b.label("留着贴第一张合照。",125,237,1010,104,36,b.TEAL,true)
		b.label("去东岸风筝坡，靠近纸鸢车下的草地就可以拍照。",122,352,1021,82,24,b.HINT,true)
	else:
		index=posmod(index,photos.size())
		mount_photo(b,photos[index])
		b.label("%d / %d"%[index+1,photos.size()],103,611,151,74,22,b.HINT,true)
		if photos.size()>1:
			b.button("上一张",269,611,205,74,album.bind(b,index-1),false)
			b.button("下一张",493,611,205,74,album.bind(b,index+1),false)
	if not photos.is_empty() and b.layer==83:
		var id=str(int(photos[index].id))
		if o.get("pin","")==id:b.button("收好相册",852,611,303,74,b.close)
		else:b.button("摆到书桌上",852,611,303,74,pin.bind(b,id))
	else:b.button("回到坡上" if near(g) else "东岸散步",852,611,303,74,route.bind(b))


func pin(b,id):
	var g=b.game
	if b.layer!=83 or not record(g).get("photos",{}).has(id):return
	var before=g.market_snapshot()
	record(g).pin=id
	if not g.save_game():
		g.market_restore(before)
		b.label("没能保存，原来的照片还在。",747,537,403,51,20,b.RED,true)
		return
	frame_on_desk(b.active)
	b.close()

func frame_on_desk(room):
	var o=record(room.game)
	var id=o.get("pin","")
	if not o.get("photos",{}).has(id):return
	var frame=preload("res://heron_album.gd").image_of(o.photos[id]) if o.photos[id].get("frame","")!="" else null
	if not frame:return
	if is_instance_valid(room.outing_frame):room.outing_frame.free()
	var f=room.group(room.home_decor.models.desk,Vector3(-.39,1.206,-.312))
	room.outing_frame=f
	f.rotation.x=-.25
	room.box(f,0,0,0,1.047,.729,.076,"!865230")
	room.box(f,0,0,.037,.971,.664,.02,"fff4d8")
	var panel=MeshInstance3D.new()
	var quad=QuadMesh.new()
	quad.size=Vector2(.874,.546)
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture=frame
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	quad.material=mat
	panel.mesh=quad
	panel.position=Vector3(0,.009,.054)
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.add_child(panel)
