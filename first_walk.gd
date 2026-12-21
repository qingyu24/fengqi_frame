extends RefCounted
# The second loaf travels separately from sellable stock. Both hand-offs
# commit in the same save as the inventory and the chapter they affect.
const BIRDS=preload("res://heron_album.gd")
const INK=Color("234839")
const CLAY=Color("97502f")
const CREAM=Color("fff6df")
const WARM=Color("efd5a1")
const SMALL=Color("716344")

static func recipient(g):
	var d=g.story.get("delivery")
	if g.story.m!=2 or not d is Dictionary or d.get("state")!="carrying":return -1
	var who=d.get("person")
	if typeof(who) not in [TYPE_FLOAT,TYPE_INT] or int(who)!=who or int(who) not in [2,11]:return -1
	return int(who)

static func destination(b):
	var g=b.game
	if g.story.sleep_until>g.day or g.story.m>=24:return "A"
	var i=recipient(g)
	if i>=0:
		var z=g.bay.resident_zone(i)
		return z if z in g.bay.PLACES else "A"
	if g.story.m==2 and g.cargo==0:return "A"
	return b.D.MAIN[g.story.m][4]

static func mark(b):
	var g=b.game
	var target=destination(b)
	var i=recipient(g)
	if b.layer==83 and is_instance_valid(b.active):b.active._say("位置已标好。出门后看路上的箭头。")
	if is_instance_valid(b.root):b.close()
	if i>=0:return g.bay.mark_resident(i)
	if g.story.m==2 and target=="B":return g.bay.mark_point(b.entrances.list[3])
	if target=="A":return g.bay.mark_point(b.entrances.list[0])
	if target in b.SITES and not g.story.sites.has(target):return g.bay.mark_site(target)
	return g.bay.mark_region(target)

static func bake(b,j):
	var g=b.game
	if g.story.m!=2 or g.cargo<=0 or recipient(g)>=0 or j not in [0,1]:return false
	if not (at_baker(b) or g.bay.resident_near(3)):return false
	var snapshot=g.market_snapshot()
	g.cargo-=1
	g.change_item("bread",1)
	g.story.delivery={"state":"carrying","person":[2,11][j],"baked":g.day}
	if is_instance_valid(b.get("rubbing")) and b.rubbing.seen>0:
		g.story.delivery.seen=b.rubbing.seen
	if not g.save_game():
		g.market_restore(snapshot)
		return false
	return true

static func guest_here(b,i):
	if b.layer!=83 or not is_instance_valid(b.active) or b.active.get("room_id")!="home":return false
	var r=b.active
	return r.panel_active and is_instance_valid(r.visitor) and r.visitor.index==i and b.game.tea.is_hosting(b.game)

static func give(b,i,topic=-1):
	var g=b.game
	if i<0 or i!=recipient(g) or not (g.bay.resident_near(i) or guest_here(b,i)):return false
	var snapshot=g.market_snapshot()
	var s=g.story
	if topic in [0,1]:
		s.delivery.asked=topic
		s.reed_question=topic
	s.delivery.state="given"
	s.delivery.day=g.day
	s.delivery.place=g.bay.name_of(g.bay.active)
	s.choices.append(0 if i==2 else 1)
	s.m=3
	s.sleep_until=g.day+1
	var name=b.D.PEOPLE[i][0]
	var rec=s.friends.get(name,{"done":0,"love":0})
	rec.love=mini(10,int(rec.get("love",0))+1)
	s.friends[name]=rec
	if not g.save_game():
		g.market_restore(snapshot)
		return false
	g.bay.unmark()
	g.sounds.play("ding")
	return true

static func at_baker(b):
	return is_instance_valid(b.active) and b.active.get("room_id")=="oven" and b.active.panel_active

# Keep the road, the people and the current light in view. Only the conversation
# owns input. Dismissing an offer never consumes a carrot or a parcel.
static func panel(b,i,tag,msg,hint="",cancel=true):
	b.root.get_child(0).hide()
	b.game.journal.hide()
	b.blank(78,481,1124,277,Color("102c2840"),37)
	b.blank(78,473,1124,277,CREAM,37,WARM)
	b.blank(105,493,220,232,Color("f3e6c8"),28)
	var shot=BIRDS.image_of(b.state.get("reed_watch",{})) if i==6 else null
	if shot:
		b.blank(89,514,254,201,Color("fffdf2"),8)
		var snap=b.image_at(shot,96,522,240,164)
		snap.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		b.label("林岫的观察记录",100,684,233,29,18,SMALL,true)
	else:b.person(i,111,504,207)
	b.label(b.D.PEOPLE[i][0],357,489,130,45,29,INK)
	b.label(tag,489,491,519,42,19,CLAY)
	var words=b.label(msg,357,536,795,102,25,INK)
	if hint!="":b.label(hint,358,637,466,76,19,SMALL)
	if cancel:b.button("暂别" if at_baker(b) else "收起",1054,486,114,49,b.close,false,19)
	var ui=b.root
	ui.position.y=16
	var t=ui.create_tween().set_parallel()
	t.tween_property(ui,"position:y",0.,.19).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	ui.modulate.a=.2
	t.tween_property(ui,"modulate:a",1.,.15)

	return words

static func show(b):
	var g=b.game
	var s=g.story
	var m=int(s.m)
	var script=b.D.LINES[m]
	var msg=b.line(script[0])
	var i=recipient(g)
	if m<2 and b.seventh():b.seventh().look()
	if m==0:
		panel(b,4,"渡口捎来的钥匙   /   租约背面",msg)
		b.button(script[1],357,655,374,68,b.choose.bind(0),false,22)
		b.button(script[2],750,655,409,68,b.choose.bind(1),true,22)
	elif m==1:
		var ready=g.cargo>0 and s.wet
		if ready:
			msg="水渗下去了？那条沟还通着。你看树皮上那道斜口，\n是我十二年前嫁接的。铜牌上的「七」就是它的号。"
		var hint=("已收胡萝卜" if g.cargo else "收一根胡萝卜")+"    ·    "+("苗已浇过" if s.wet else "浇一株幼苗")
		panel(b,2,"夹在门缝的便条   /   七号树",msg,hint)
		if ready:b.button(script[1],821,655,330,68,b.choose.bind(0))
		elif g.cargo==0 and g.seeds==0 and g.gold<5:b.button("领两粒种子",821,655,330,68,b.relief)
		else:b.button("看看田地",821,655,330,68,b.close)
	elif m==2 and i>=0:
		var near=g.bay.resident_near(i) or guest_here(b,i)
		var who=b.D.PEOPLE[i][0]
		var loc=g.bay.name_of(g.bay.resident_zone(i))
		if near and not guest_here(b,i):
			b.chat_local(i)
			return
		if near:
			var text="这牌子还在？七号树的皮上有一道斜口，是我接的。你先别动锯，让我看看。" if i==2 else "这钉孔离牌底正好两寸。头一天跟师傅去量水，就淹到这儿了。"
			panel(b,i,loc+"   /   七号枝牌",text,"" if guest_here(b,i) else "何满把第二只面包单独包了起来。")
			if guest_here(b,i):b.button("先喝杯茶",357,655,250,68,b.tea_first,false)
			b.button("把面包递给"+who,823,655,335,68,b.offer_loaf.bind(i))
		else:
			panel(b,3,"烤炉街   /   油纸上的字","这只给"+who+"。"+g.bay.resident_plan(i)+"\n要是错过了，就沿着路问问。","随身带着一只包好的面包，不会卖掉。")
			b.button("标出"+who+"的位置",824,655,333,68,b.story_mark)
	elif m==2:
		if g.cargo<=0:
			var away=at_baker(b) and not is_instance_valid(b.active.baker)
			var request="面包留在柜上了。带根胡萝卜来，放在篮子里就好。" if away else "炉里还有地方。带一根胡萝卜来，顺道让我瞧瞧那块铜牌。"
			panel(b,3,"面包房   /   缺一根胡萝卜",request,"先在田里收一根，或从家里取出来。")
			b.button("收起",823,655,335,68,b.close)
		elif at_baker(b) or g.bay.resident_near(3):
			if s.get("scraps",{}).has("1"):msg=b.D.BRIDGE_KNOT
			var tag="第一炉   /   选定后用掉一根胡萝卜"
			if at_baker(b) and not is_instance_valid(b.active.baker):
				tag="纸包上的便条   /   胡萝卜  −1"
				msg="我先出门了。把胡萝卜留在篮里，面包你留一只。\n七号枝牌，许婆和程汐都认得。另一只想捎给谁？"
			var words=panel(b,3,tag,msg)
			if not at_baker(b) and b.layer!=83 and g.bay.resident_near(3):
				var scene=Rubbing.new()
				b.root.add_child(scene)
				scene.start(b,words)
			if not at_baker(b) and preload("res://market.gd").response_for(g,"何满")!="":
				b.button("问问餐包",919,391,260,66,b.chat_local.bind(3),false,22)
			b.button(script[1],357,655,373,68,b.choose.bind(0))
			b.button(script[2],747,655,413,68,b.choose.bind(1),false)
		else:
			panel(b,3,"面包房的订条   /   烤炉街","今早的炉火还旺。带一根胡萝卜来，顺便带上枝牌的拓印。我知道有两个人认得它。","从农场往东，过桥找面包房。")
			b.button("标出面包房",823,655,335,68,b.story_mark)
	elif m==3:
		var x=int(s.choices[2])
		if g.day<s.sleep_until:
			panel(b,[2,11][x],"散步归来   /   约在明早",b.line(b.D.LINES[2][3+x]),"回农舍，进卧室在床边过夜。")
			b.button("标出农舍",822,655,331,68,b.back_home)
		elif s.sites.has("C"):
			var evidence=s.get("reed_watch",{})
			var note=b.D.SAW_EGRET
			if evidence.get("source")=="溪边照片":
				note="这段溪水从旧沟流过去。填了沟，鱼就游不过来了。镇上想多种几排橘树，可外婆亲手接的两枝七号，就在沟边。"
			elif evidence.has("moment"):
				note="水尺边上就是外婆接的两枝七号。镇上想填掉这条沟，再种一排橘树。你看，白鹭刚从沟里捉走一条鱼。" if x==0 else "程汐图上的弯就在水尺旁。水这么浅，白鹭都能捉到鱼。镇上想填沟种橘树，外婆接的两枝七号也在沟边。"
			var q=int(s.get("reed_question",-1))
			if q==0:note="你问七号？看，树皮上这道斜口，和你家门口的一样。\n镇上想填旧沟，多种一排。可白鹭刚在这儿捉到鱼。"
			elif q==1:note="水尺上那道白印，比今天的水面高两寸。\n要是把沟填了种橘树，白鹭明天去哪儿找鱼？"
			match int(evidence.get("marks",0)):
				1:note="你也找到那道小月牙了。外婆说，接活一枝得等三年。\n可要填沟种树，埋掉这片浅滩只用一上午。"
				2:note="你看见尺上的白印了？去年这时候，水还到那儿。\n再把旧沟填了，白鹭下回得去哪里找鱼？"
				3:note="一个刀口，一枚钉孔。外婆接树，程汐量水，都在这儿。\n镇上想填沟多种一排树。可你也看见白鹭衔鱼了。"
			panel(b,6,"白鹭林   /   "+str(evidence.get("moment","沟渠记录")),note)
			b.button(script[1],357,655,374,68,preload("res://ditch_notes.gd").open.bind(b,0),q!=1)
			b.button(script[2],750,655,409,68,preload("res://ditch_notes.gd").open.bind(b,1),q==1)
		else:
			MorningNote.new().place(b,x,BIRDS.image_of(BIRDS.book(g).get("0"))!=null)

static func after_gift(b,i):
	b.wipe()
	var who=b.D.PEOPLE[i][0]
	panel(b,i,"七号枝牌   /   "+b.game.bay.name_of(b.game.bay.active),b.line(b.D.LINES[2][3 if i==2 else 4]),"明早，在卧室的书桌旁读信。")
	if guest_here(b,i):b.button("坐下喝杯茶",832,655,325,68,b.tea_first)
	else:b.button("标出农舍",832,655,325,68,b.back_home)

# The question stays a draft until the player pins the habitat.
class MorningNote extends "res://conversation_page.gd":
	const PINE=Color("205449")
	const RED=Color("a54227")
	const RULE=Color("ddcfa8")
	const MILK=Color("fff7df")
	const GOLD=Color("efab37")
	var sender=0
	var question=0
	var choices=[]
	var failure=false
	var already=false

	func place(book,who,photo):
		b=book
		g=b.game
		live=false
		sender=who
		already=photo
		question=int(g.story.get("reed_question",who))
		if question not in [0,1]:question=who
		size=Vector2(1280,800)
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		b.root.add_child(self)
		b.person([2,11][who],138,104,96)
		b.button("收起",1010,116,135,58,b.close,false)
		b.button("查看栖地" if g.bay.at_site("C") else "标出白鹭栖地",799,613,343,74,pin)
		refresh()

	func refresh():
		for t in choices:
			t.hide()
			t.queue_free()
		choices.clear()
		for i in 2:
			var title=["七号树","旧水沟"][i]
			choices.append(b.button(("✓  " if question==i else "")+title,287+201*i,617,188,66,pick.bind(i),question==i,22))
		queue_redraw()

	func pick(i):
		question=i
		failure=false
		g.sounds.play("seed", -22.)
		refresh()

	func pin():
		var s=g.story
		if b.root!=get_parent() or s.m!=3 or s.sleep_until>g.day or s.sites.has("C"):return
		if s.get("reed_question",-1)!=question:
			var old=s.get("reed_question")
			s.reed_question=question
			if not g.save_game():
				if old==null:s.erase("reed_question")
				else:s.reed_question=old
				failure=true
				queue_redraw()
				return
		if g.bay.at_site("C"):b.open_page(14)
		else:b.story_mark()

	func oval(x,y,w,h,c):
		var points=PackedVector2Array()
		for i in 40:points.append(Vector2(x,y)+Vector2(w,h)*Vector2.from_angle(i*TAU/40.))
		draw_colored_polygon(points,c)

	func illustration():
		# Folded survey sheet, stream, orchard and an egret at the bend.
		_card(727,223,402,303,Color("bdab82"),6)
		_card(721,216,402,303,Color("ede2bd"),6)
		for i in 13:_stroke(743+i*30,229,743+i*30,504,1,Color("b3a16e40"))
		for i in 9:_stroke(733,246+i*30,1110,246+i*30,1,Color("b3a16e40"))
		var track=PackedVector2Array()
		for i in 60:
			var t=i/59.
			track.append(Vector2(920+57*sin(t*6.-.35),238+t*259))
		for k in 3:draw_polyline(track,[Color("b0b988"),Color("79b6af"),Color("a1d7c7")][k],[64.,47.,35.][k],true)
		for j in 3:
			var x=[792,850,1038][j]
			var y=[321,343,272][j]
			_stroke(x,y-2,x,y+22,5,Color("916133"))
			_dot(x,y,23,Color("53865b"))
			_dot(x-5,y-6,19,Color("81a652"))
			for a in [-10,8]:_dot(x+a,y+a*.6,5,GOLD)
		_stroke(1006,409,1001,444,3,PINE)
		_stroke(1015,409,1021,443,3,PINE)
		oval(1016,405,34,16,PINE)
		oval(1017,402,34,16,Color.WHITE)
		oval(1026,399,21,10,Color("d1ded1"))
		for j in 2:
			var color=PINE if j==0 else Color.WHITE
			draw_polyline(PackedVector2Array([Vector2(993,404),Vector2(991,389),Vector2(1004,365),Vector2(991,351)]),color,13.-3*j,true)
		_shape([992,346,954,355,991,356],Color("c87730"))
		_dot(989,350,11,Color.WHITE)
		_dot(985,348,2.8,PINE)
		for i in 4:_leaf(1062+i*8,459,-2.+i*.28,47+9*sin(i),PINE)
		var ring=Vector2(821,337) if question==0 else Vector2(933,379)
		draw_arc(ring,61 if question==0 else 39,-.4,TAU-.1,56,RED,3,true)
		_text(737,251,138,"下湾旧园",19,PINE,true,true)
		_text(991,486,110,"白鹭林",20,PINE,true,true)
		oval(793,491,76,15,Color("72583b55"))
		if sender==0:
			oval(790,452,67,43,PINE)
			oval(790,445,67,43,Color("45978b"))
			oval(790,423,75,28,PINE)
			oval(790,420,73,25,Color("b7ddca"))
			oval(790,422,62,19,Color("3a796e"))
			_shape([823,398,839,402,829,412],Color("ede2bd"))
			draw_arc(Vector2(790,422),56,.64,2.5,28,MILK,3,true)
		else:
			_card(746,365,88,126,Color("f2c363"),17,PINE,3)
			oval(790,369,44,14,PINE)
			oval(790,369,39,10,Color("ce853a"))
			for i in 6:_stroke(757,390+i*15,774+(i%2)*17,390+i*15,3,PINE)
			for y in [437,457]:_stroke(753,y,828,y,3,MILK)

	func _draw():
		_card(98,87,1096,650,Color("112a2766"),31)
		_card(92,80,1096,650,MILK,31,RULE,3)
		_card(138,104,96,96,Color("f6e1b7"),26)
		_text(259,136,595,["许婆的字条","程汐的旧图"][sender],32,PINE,false,true)
		_text(260,178,612,["青碗下压着一张面包纸","刻度杯下压着一张描图纸"][sender],20,RED)
		var lines=[
			["面包我留了半只，给外孙女林岫。","她小时候一听见鸟叫，就往北边跑。","如今还是。你去白鹭林找她，","看见两株挨着的橘树，就到了。","那都是从你门前的七号接出去的。"],
			["我把旧图描了一遍，面包屑也描进去了。","擦掉那几粒，才看清水沟拐了个弯。","量水那年，我在弯边钉过一把尺。","去北边白鹭林找林岫吧。问问她，","尺上那道白印，还在水面上头吗？"]
		][sender]
		var delivery=g.story.get("delivery")
		if delivery is Dictionary and (delivery.get("asked")==0 or delivery.get("asked")==1):
			var ditch=delivery.asked==1
			if sender==0:
				lines[1]="钉钉子那天，帮我扶尺的就是她。" if ditch else "那道斜口，她小时候管它叫小月牙。"
				lines[2]="她今早带着旧尺去了北边的白鹭林。" if ditch else "她去北边白鹭林看那两枝小月牙了。"
			else:
				lines[0]="昨晚翻了水簿，找到了钉尺那天的记录。" if ditch else "你问那道斜痕，我找到了图边的小字。"
				lines[1]="那次涨水，水刚好漫过了两寸。" if ditch else "「绕开七号」。怪不得沟拐了个弯。"
		for i in lines.size():
			_text(152,255+54*i,541,lines[i],25,PINE)
			_stroke(148,282+54*i,677,282+54*i,1.5,RULE)
		_text(144,561,1001,"没能保存，原来的记录还在。请再试一次。" if failure else ("带上溪边的照片，去问林岫。" if already else "林岫的附言   ·   镇上要填旧沟。能帮我拍下白鹭衔起鱼的那一刻吗？"),22,RED if failure else PINE)
		_text(146,651,138,"想问她",22,RED,false,true)
		illustration()

# A street-side choice borrows the same two-person framing as ordinary chats.
# This node never advances the quest. Only the original choice buttons commit.
class Rubbing extends Node:
	var lens=preload("res://pavement_camera.gd").new()
	var game
	var card
	var words
	var original=""
	var flip
	var side=0
	var lift=0.
	var angle=0.
	var age=0.
	var turns=0.
	var stock=-1
	var seen=0
	var owns_lens=true

	func start(b,label):
		game=b.game
		if not lens.setup(game,3):
			queue_free()
			return
		lens._hide(game.bay.pup.dog)
		stock=lens.actor.rolls
		words=label
		original=label.text
		flip=b.button("看拓印",862,482,173,58,read,false,21)
		build_card()
		b.rubbing=self

	func build_card():
		card=game.group(game)
		game.box(card,0,0,0,.595,.416,.016,"f6dd99")
		for f in [-1.,1.]:
			for s in [-1.,1.]:
				game.box(card,s*.271,0,f*.009,.009,.368,.004,"52604b")
				game.box(card,0,s*.18,f*.009,.55,.01,.004,"52604b")
		for k in 24:
			var a=k*TAU/24.
			var edge=game.box(card,.143*cos(a),.143*sin(a),.013,.041,.009,.006,"623e28")
			edge.rotation.z=a+PI*.5
		game.box(card,.203,-.105,-.015,.067,.067,.008,"b33222").rotation.z=.09
		game.box(card,-.205,0,.013,.012,.205,.004,"936d49").rotation.z=.28
		game.ball(card,-.215,.103,-.014,.054,.054,.016,"b89057")
		game.ball(card,-.215,.103,-.021,.033,.033,.012,"493327")
		game.batch(card)
		for f in [1.,-1.]:
			var ink=Label3D.new()
			ink.text="七" if f>0 else "下湾"
			ink.font=preload("res://NotoFarm.ttf")
			ink.font_size=62
			ink.pixel_size=.0034
			ink.outline_size=0
			ink.modulate=Color("38291f")
			ink.double_sided=false
			ink.position=Vector3(0,0,.018*f)
			ink.rotation.y=0. if f>0 else PI
			card.add_child(ink)
		card.hide()

	func read():
		if not lens.active:return
		side=(side+1)%3
		seen=maxi(seen,side)
		turns=0.
		flip.text=["看拓印","翻到背面","收好拓印"][side]
		words.text=[original,
			"「七」字旁边这道浅印，看着像刀口吧？\n许婆接枝时，习惯把刀往左斜一点。她认得自己的手势。",
			"背面刻着「下湾」。你看，钉孔离牌底正好两寸。\n程汐量水也从这儿起算。她的图上，那棵树怎么成了沟？"][side]
		game.sounds.play("seed")

	func _process(dt):
		if not lens.active:return
		turns+=dt
		lens.tick(dt,"think" if side else "warm",1.-smoothstep(2.35,3.12,turns),sin(PI*clampf(turns/1.65,0.,1.)))
		pose_card(dt)

	func pose_card(dt):
		age+=dt
		lift=move_toward(lift,1. if side else 0.,dt*2.65)
		angle=move_toward(angle,PI if side==2 else 0.,dt*7.8) if side else angle
		var a=smoothstep(0.,1.,lift)
		card.visible=lift>.02
		if not card.visible:
			angle=0.
			return
		var arm=game.arms[1]
		for j in 3:
			var q=Quaternion.from_euler([Vector3(-1.19,-.055,.53),Vector3(-.94,.03,.06),Vector3(.03,0,.08)][j])
			game.pilot.set_bone_pose_rotation(arm[j],game.pilot.get_bone_pose_rotation(arm[j]).slerp(q,a))
		var hand=game.pilot.global_transform*game.pilot.get_bone_global_pose(arm[2])
		var pivot=hand.origin+lens.right*.208+Vector3.UP*.127+lens.front*.099
		card.global_position=pivot
		card.rotation=Vector3(-.27,lens.yaw+angle,-.09+.032*sin(age*2.1))
		card.scale=Vector3.ONE*maxf(.001,a)

	func dispose():
		if is_instance_valid(card):
			card.hide()
			card.queue_free()
			card=null
		if owns_lens and lens.active:
			lens.restore()
			if is_instance_valid(lens.actor):lens.actor.rolls=stock
		set_process(false)

	func _exit_tree():
		dispose()

