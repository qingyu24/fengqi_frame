extends "res://conversation_page.gd"
const SEA=Color("235950")
const RED=Color("b84d32")
const PAPER=Color("fff3cf")
var tide
var phase=0
var selected=-1
var sealed=false
var missed=false
var age=0.
var drop=0.
var garden_page=false
var seed_choice=-1
var feedback=""
var history=-1
const Garden=preload("res://floating_garden.gd")

func start(book,post):
	b=book
	g=b.game
	tide=post
	size=Vector2(1280,800)
	phase=tide.stage(g)
	selected=int(tide.record(g).get("seal",-1))
	sealed=selected>=0
	garden_page=phase==3 and tide.record(g).get("invited",false)
	g.sounds.play("water",-18.,.87)
	layout()

func layout():
	zones={"close":Rect2(1013,83,135,62)}
	if phase==3 and tide.record(g).get("invited",false):
		if garden_page:
			zones["letter"]=Rect2(700,83,285,62)
			garden_layout()
		else:
			zones["garden"]=Rect2(700,83,285,62)
			zones["done"]=Rect2(588,589,536,77)
	elif phase==0:
		for j in 3:zones["seal"+str(j)]=Rect2(588+185*j,443,166,93)
		if selected>=0 and not sealed:zones["press"]=Rect2(207,216,276,234)
		if sealed:zones["launch"]=Rect2(588,589,536,77)
	elif phase==2:zones["post"]=Rect2(588,589,536,77)
	else:zones["done"]=Rect2(588,589,536,77)
	queue_redraw()

func act(key):
	if not live or not zones.has(key):return
	if key in ["close","done"]:
		back()
		return
	if key=="post":
		b.walk_resident(0)
		return
	if key in ["letter","garden"]:
		garden_page=key=="garden"
		seed_choice=-1
		feedback=""
		history=-1
		layout()
		return
	if garden_page:
		garden_act(key)
		return
	if phase!=0:return
	missed=false
	if key.begins_with("seal"):
		selected=int(key.right(1))
		sealed=false
		g.sounds.play("seed",-17.,.94+.11*selected)
	elif key=="press":
		sealed=true
		drop=.32
		g.sounds.play("hoe",-13.,.66)
	elif key=="launch" and sealed:
		if not tide.save(g,selected,0):
			missed=true
			layout()
			return
		tide.refresh(g)
		tide.leaving=0.
		g.sounds.play("water",-13.,1.16)
		b.close()
		g.say("小船顺水漂走了。明早再来东桥看看。")
		return
	layout()

func _process(dt):
	age+=dt
	drop=maxf(0.,drop-dt)
	queue_redraw()

func seal(x,y,k,scale_factor):
	draw_set_transform(Vector2(x,y),-.08,Vector2.ONE*scale_factor)
	var c=Color(tide.INK[k])
	_dot(0,2,37,Color("68412544"))
	_dot(0,0,36,PAPER)
	draw_arc(Vector2.ZERO,33,0.,TAU,60,c,2.4,true)
	_dot(0,0,28,c)
	if k==0:
		_card(-16,-18,32,36,c,3,PAPER,3)
		_stroke(0,-18,0,18,3,PAPER)
		_stroke(-16,-3,16,-3,3,PAPER)
	elif k==1:
		_shape([-17,7,9,-19,9,7],PAPER)
		_shape([-20,10,20,10,13,16,-11,16],PAPER)
	else:
		_dot(0,4,15,PAPER)
		_stroke(0,-10,-4,-16,3,INK)
		_leaf(-2,-12,-.3,16,Color("42774b"))
	draw_set_transform(Vector2.ZERO)

func art():
	_card(145,159,397,481,Color("316e69"),27)
	_dot(345,323,149,Color("559288"))
	_dot(345,302,118,Color("9ac2a2"))
	_dot(405,254,42,Color("ffdb85"))
	_shape([159,387,229,282,298,333,356,298,472,357,526,325,526,409,159,409],Color("40766a"))
	_card(145,397,397,217,SEA,0)
	for j in 27:
		var x=170+fmod(67.*j+age*8.,290.)
		var y=414+fmod(j*31.,153.)
		_stroke(x,y,x+17+j%4*11,y,2,Color("8ecdb586"))
	draw_set_transform(Vector2(345,411+sin(age*2.)*4.),sin(age*1.24)*.032)
	_shape([-155,-29,15,-5,155,-41,87,25,-88,25],Color("f6c682"))
	_shape([-155,-29,-88,25,24,25],PAPER)
	_shape([-47,25,155,-41,87,25],Color("ffe7ae"))
	_shape([-111,-26,72,-158,72,-12],Color("fff9df"))
	_shape([72,-158,85,-23,72,-12],Color("dba968"))
	_stroke(78,-175,78,-18,5,Color("855430"))
	_shape([76,-174,15,-168,76,-149],RED)
	_dot(78,-177,6,COIN)
	if not sealed:draw_arc(Vector2(15,-65),28+sin(age*4.)*2,0.,TAU,45,RED,2,true)
	draw_set_transform(Vector2.ZERO)
	if sealed:
		seal(361,345+sin(age*2.)*4.,selected,.81+drop*1.35)
		for j in 6:
			var a=TAU*j/6.
			if drop>.025:_spark(361+cos(a)*(70.-90.*drop),345+sin(a)*(70.-90.*drop))
	_text(160,592,368,"东桥水邮   /   "+(tide.NAMES[selected]+"号" if sealed else "试投第一封"),21,PAPER,true)

func _draw():
	_card(111,79,1058,658,Color("18383180"),36)
	_card(111,68,1058,657,PAPER,36)
	_text(153,115,360,"风 栖 湾    /    水 上 邮 路",20,SEA,false,true)
	_card(1013,83,135,62,Color("edd9af"),22)
	_text(1013,114,135,"收起   ×",21,INK,true)
	if zones.has("garden") or garden_page:
		_card(700,83,285,62,Color("d6e4c5"),22)
		_text(700,114,285,"读最初的回信" if garden_page else "水上的小菜园",21,SEA,true)
	if garden_page:
		garden_draw()
		return
	art()
	_text(588,193,537,"没有门牌的家" if phase==0 else "从下游捎来的回信",35,INK,false,true)
	if phase==0:
		for j in 4:
			_text(588,259+j*42,545,["阿禾住在船上，每到涨潮就换地方。","昨天，写给她的信又退回来了。","替我挑个远远就认得出的记号吧。","桥上挂一个，船上也留一个。    —— 叶舟"][j],23)
		for j in 3:
			var x=588+185*j
			_card(x,443,166,93,SEA if selected==j else Color("f1dfb8"),22)
			seal(x+42,490,j,.81)
			_text(x+79,490,78,tide.NAMES[j],22,PALE if selected==j else INK,true,true)
		if not sealed:
			_card(588,589,536,77,Color("eee3bd"),20)
			_text(588,627,536,"先选一枚印章" if selected<0 else "点左边的船帆，盖上"+tide.NAMES[selected]+"印",23,SEA,true,true)
		if missed:_text(588,562,536,"没能保存，纸船还在。请再试一次。",18,RED,true)
	else:
		var lines=tide.REPLY[selected].split("\n")
		for j in lines.size():
			_stroke(588,280+j*49,1123,280+j*49,1,Color("dccba8"))
			_text(588,255+j*49,535,lines[j],23)
		var foot="叶舟在信背面写着：我还刻了一块。"
		if phase==3:foot="第二块牌子挂在了"+("农场信箱旁。" if tide.record(g).copy==1 else "田头的路灯下。")
		_text(588,537,535,foot,20,SEA)
	for key in ["launch","post","done"]:
		if zones.has(key):
			_card(588,589,536,77,RED if pressed==key else SEA,22)
			_text(588,627,536,{"launch":"把纸船放回河里","post":"标出叶舟的位置","done":"把信叠好"}[key],25,PALE,true,true)

func garden_layout():
	var r=tide.record(g)
	var list=Garden.rows(r)
	for j in list.size():
		if list[j].get("picked",false):zones["read"+str(j)]=Rect2(162+125*j,298,115,251)
	if history>=0:
		zones["latest"]=Rect2(588,589,536,77)
	elif Garden.waiting(r):
		if list.back().sent:zones["take"]=Rect2(588,589,536,77)
		else:zones["done"]=Rect2(588,589,536,77)
	elif list.size()==3:zones["done"]=Rect2(588,589,536,77)
	else:
		for j in 3:
			if not list.any(func(e):return e.seed==Garden.KINDS[j]):
				zones["pick"+str(j)]=Rect2(588+185*j,430,166,96)
		if seed_choice>=0 and g.stock(Garden.KINDS[seed_choice])>0:zones["send"]=Rect2(588,589,536,77)

func garden_act(key):
	var r=tide.record(g)
	feedback=""
	if key.begins_with("pick"):
		seed_choice=int(key.right(1))
		g.sounds.play("seed",-19.,.94+seed_choice*.12)
	elif key.begins_with("read"):
		history=int(key.right(1))
	elif key=="latest":history=-1
	elif key=="send" and seed_choice>=0:
		if Garden.send(g,Garden.KINDS[seed_choice]):
			g.sounds.play("water",-15.,1.24)
			seed_choice=-1
		else:feedback="没能寄出，种子仍在背包里。"
	elif key=="take" and Garden.waiting(r):
		var id=r.crates.back().seed
		if Garden.collect(g):
			g.sounds.play("ding",-14.,1.16)
			g.say("收到阿禾捎来的"+g.CROP[id][0]+"和一包种子")
			feedback=g.CROP[id][0]+(" × 2" if r.crates.back().get("bee",false) else " × 1")+" 和种子 × 1 已收好"
			history=r.crates.size()-1
		else:feedback="没有保存成功，纸袋还在这里。"
	layout()

func paint_garden(list):
	_card(145,159,397,481,SEA,27)
	_dot(344,354,164,Color("619c89"))
	_dot(410,283,53,Color("ffe499"))
	for j in 17:
		var x=199+j*18
		_dot(x,361,16+10*cos(j*.71),Color("42796b"))
	_card(180,361,328,98,Color("397f78"),3)
	for j in 8:
		var x=388+9*sin(age+j)
		_stroke(x,366+j*9,x+34-j*3,366+j*9,2,Color("efc782"))
	for j in 3:
		var x=266+j*25+sin(age*.6)*11
		var y=264+13*sin(j*4.)
		for d in [-1,1]:_stroke(x,y,x+d*9,y-5-sin(age*3.+j)*2,3,PAPER)
	var hull=389.+sin(age*2.)*2.
	_stroke(298,hull,298,hull-89,4,Color("683e31"))
	draw_colored_polygon(PackedVector2Array([Vector2(293,hull-86),Vector2(293,hull-16),Vector2(246,hull-16)]),PAPER)
	draw_colored_polygon(PackedVector2Array([Vector2(304,hull-65),Vector2(304,hull-16),Vector2(338,hull-16)]),COIN)
	draw_colored_polygon(PackedVector2Array([Vector2(231,hull-9),Vector2(354,hull-9),Vector2(337,hull+7),Vector2(246,hull+7)]),Color("87472b"))
	_stroke(232,hull-9,354,hull-9,4,COIN)
	for j in 12:
		var x=168+fmod(49*j+age*9.,287.)
		var y=496+fmod(23.*j,72.)
		_stroke(x,y,x+32,y,2,Color("83b9a6"))
	_text(153,204,380,tide.NAMES[selected]+"号    /    东桥下",23,PAPER,true,true)
	for j in 3:
		var x=220+j*125
		var y=450+sin(2.*age+j*.53)*4.
		_card(x-56,y,113,56,Color("89472e"),6)
		_card(x-56,y,113,15,Color("efad68"),5)
		_card(x-54,y+21,109,26,Color("cb8147"),3)
		for d in [-1,1]:_dot(x+d*42,y+33,3,PAPER)
		if j>=list.size():continue
		var row=list[j]
		var k=Garden.KINDS.find(row.seed)
		var h=g.CROP[row.seed][2]
		var growth=clampf((g.day-row.day)/float(h),0.,1.)
		var y1=y-37.-growth*85.
		_stroke(x,y-4,x,y1,5,Color("367046"))
		for d in [-1,1]:
			_leaf(x,y1+27,(-.7 if d>0 else -2.44),54,Color("bddd69"))
			_leaf(x,y1+45,(-.24 if d>0 else -2.9),39,Color("68a54b"))
		if growth>=1.:
			var c=Color(Garden.TONES[k])
			for d in [-1,0,1]:_dot(x+d*14,y1+abs(d)*4,20 if k==2 else 16,c)
			_leaf(x-6,y1-12,-.72,28,Color("347046"))
			_dot(x-17,y1-1,4,PALE)
		elif growth>=.4:
			for a in 5:_dot(x+sin(a*TAU/5)*12,y1+cos(a*TAU/5)*12,8,PALE)
			_dot(x,y1,8,COIN)
		if row.get("picked",false):
			_card(x-45,y+65,90,42,PAPER if history!=j else COIN,19)
			_text(x-45,y+86,90,"读信",19,SEA,true)
	_text(151,600,382,"船边菜箱     "+str(list.size())+" / 3",20,PAPER,true)

func garden_draw():
	var r=tide.record(g)
	var list=Garden.rows(r)
	paint_garden(list)
	var heading="把菜园搬上船"
	var lines=["我娘把三只旧木箱绑在船边，装了河泥。","能匀一包种子给我吗？等收了第一茬，","我把果子和留的种都寄给你。    —— 阿禾"]
	var hint="每种只种一箱，选一包寄出去"
	var button=""
	if history>=0 or Garden.waiting(r):
		var entry=list[history]
		var crop=g.CROP[entry.seed]
		if history>=0 or entry.sent:
			heading=crop[0]+"的收成"
			lines=Garden.LETTER[Garden.KINDS.find(entry.seed)].split("\n")
			hint="阿禾的来信   /   已收下果实和留种" if history>=0 else "纸袋里有"+crop[0]+(" × 2、种子 × 1" if entry.get("bee",false) else " × 1、种子 × 1")
			button="回到菜园" if history>=0 else "收下纸袋"
		else:
			heading="船边的"+crop[0]
			var days=Garden.left(g,r)
			lines=["小船系在东桥边。","阿禾会照料你寄去的种子，","花期去东桥点菜箱，可以请蜜蜂帮忙。"]
			hint="还要长 "+str(days)+" 天，收成后叶舟会捎来回信" if days>0 else "已经成熟，等叶舟下次来农场送信"
			button="把信叠好"
	elif list.size()==3:
		heading="装得下春天的船"
		lines=["娘不让我把空箱子拆了。","她说等春天再来一次，桥上的人一看","这三只箱子，就知道是我们。    —— 阿禾"]
		hint="点左边菜箱下的「读信」，可以重读三封回信"
		button="把信叠好"
	else:
		if not list.is_empty():
			lines=["还有空木箱。","要不要试试种点别的？","我给每只箱子都留了位置。    —— 阿禾"]
		for j in 3:
			var x=588+185*j
			var id=Garden.KINDS[j]
			var on=seed_choice==j
			var done=not zones.has("pick"+str(j))
			_card(x,430,166,96,SEA if on else Color("ebdeb8"),18)
			_text(x,460,166,g.CROP[id][0],22,PAPER if on else INK,true,true)
			_text(x,497,166,"已经种下" if done else "种子 × "+str(g.stock(id)),18,COIN if on else SEA,true)
		if seed_choice>=0:
			var id=Garden.KINDS[seed_choice]
			if g.stock(id)>0:
				hint="约 "+str(g.CROP[id][2])+" 天成熟，阿禾会留种寄回"
				button="寄一包"+g.CROP[id][0]+"种子"
			else:hint="背包里没有这种种子，可以到杂货铺看看"
	_text(588,199,537,heading,34,INK,false,true)
	for j in lines.size():
		_text(588,278+j*50,537,lines[j],23,INK)
		_stroke(588,302+j*50,1122,302+j*50,1,Color("dfc99d"))
	_text(588,556,536,feedback if feedback!="" else hint,20,RED if feedback!="" else SEA,true)
	if button!="":
		_card(588,589,536,77,SEA,22)
		_text(588,627,536,button,24,PALE,true,true)
