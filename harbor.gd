extends RefCounted
## The bay's field journal only reads fish records, so older saves and
## release-only anglers count just like players who keep their catch.
const ALBUM=preload("res://heron_album.gd")
const WATERS=["白鹭溪","浮灯渡口","风栖外湾"]
const NAMES=["林岫","江渡","程汐"]
const GIFTS=["herb","shell","wood"]
const SUPPLIES=["香草 × 2","贝壳 × 2","木材 × 2"]
const VOICES=["我在芦苇旁等白鹭。帮我记一尾溪鱼，看看浅滩是不是又热闹了。","晚班船一开，船灯边就聚起一群小鱼。替我看看今天来的是谁？","今年的潮线挪了些。想知道闸外还有谁，能捎一条鱼的记录来吗？"]
const RESPONSE=["小鱼回来了，明天我会把观鸟棚往后挪几步。","船灯往上挂一尺吧，把水面留给它们。","你记录的这条鱼，也会画在明年的潮汐表上。"]
const SEASON_VOICE=[
	["柳絮掉进了溪里，和鱼鳞一模一样。帮我查查，溪里的老朋友都回来了吗？","我在沙地画了条船。赶在潮水擦掉它以前，能帮我看看渡口的春鱼吗？","春天的潮水绕过旧闸门，留下几道细纹。想知道是谁游过了外湾。"],
	["白鹭总往树荫下走。晴天的鱼群，会不会也在那儿乘凉？","昨晚我把西边的船灯摘了。今夜的渡口，还会有鱼追着船跑吗？","七月的海水晒得发烫，能替我看一看外湾礁石旁的鱼吗？"],
	["红叶落下来的时候，小鱼总要追上两步。帮我看看今天是哪种鱼？","我想把秋天的鱼绣在新帆上。你今天在浮灯渡口看到了谁？","涨潮后沙地上全是贝壳。秋天第一张外湾记录，就交给你了。"],
	["别踩白鹭留下的三趾脚印。沿着脚印去溪边，帮我记下越冬的鱼。","今年最后一班船出发前，我想知道浮灯底下还有哪些朋友。","围巾借你。风大的时候，记一尾外湾的鱼就好，早些回来。"]]
const FOLLOW_UP=["你看，浅滩那串爪印是新添的，白鹭回来了。","昨晚灯船出港时，鱼群跟着我们游了好一段。","我给你的记录涂了蓝色，图纸上终于有水里的居民了。"]
const TINT=["cde8c7","fde4b6","c7e6e7"]

class Shoal extends Control:
	var water=0
	var data={}
	func _dot(x,y,r,c):draw_circle(Vector2(x,y),r,c,true,-1,true)
	func _stroke(x,y,u,v,w,c):draw_line(Vector2(x,y),Vector2(u,v),c,w,true)
	func _shape(coords,c):
		var polygon=PackedVector2Array()
		for i in range(0,coords.size(),2):polygon.append(Vector2(coords[i],coords[i+1]))
		draw_colored_polygon(polygon,c)
	func _card(x,y,w,h,c,r):
		var box=StyleBoxFlat.new()
		box.set_corner_radius_all(int(r))
		box.bg_color=c
		draw_style_box(box,Rect2(x,y,w,h))
	func _spark(x,y):
		_shape([x,y-5,x+1,y-1,x+5,y,x+1,y+1,x,y+5,x-1,y+1,x-5,y,x-1,y-1],Color.WHITE)
	func _draw():
		var deep=[Color("5e9982"),Color("b57a4e"),Color("47869c")][water]
		for j in 3:
			var x=61+j*101
			var id=water*3+j
			var caught=int(data.get(str(id),[0])[0])>0
			_dot(x,43,39,deep.lightened(.28))
			_dot(x,40,38,Color("fff9df" if caught else "eff5db"))
			preload("res://life_art.gd").fish(self,x,41,id,1.04,caught)
			if caught:
				_dot(x+26,66,10,Color("176557"))
				_stroke(x+21,65,x+25,69,2.2,Color.WHITE)
				_stroke(x+25,69,x+31,62,2.2,Color.WHITE)

func _records(game):
	var data=game.story.get("life",{}).get("records",{})
	return data if data is Dictionary else {}

func total(game):
	var n=0
	var records=_records(game)
	for i in 9:n+=int(records.get(str(i),[0])[0])
	return n

func species(game,spot=-1):
	var n=0
	var records=_records(game)
	for i in 9:
		if spot!=-1 and int(i/3)!=spot:continue
		if int(records.get(str(i),[0])[0])>0:n+=1
	return n

func observed(game,i):
	var life=game.story.get("life",{})
	var counts=life.get("counts",[])
	return int(life.get("catch_day",0))==game.day and counts.size()==3 and int(counts[i])>0

func capacity(game,spot):
	var life=game.story.get("life",{})
	var left=3+clampi(int(life.get("rod",0)),0,2)
	if observed(game,spot):
		var kept=life.get("kept",life.counts)
		left-=int(kept[spot] if kept is Array and kept.size()==3 else life.counts[spot])
	return maxi(0,left)

func request(game):
	return (game.day-1)%3

func greeting(b,person,original):
	var i=[6,4,11].find(person)
	if i<0:return original
	var g=b.game
	if i==request(g):
		if completed(g):return RESPONSE[i]
		if observed(g,i):return "听说你在"+WATERS[i]+"见到鱼了。记得在手账里把观察记录寄来呀。"
		return SEASON_VOICE[b.season()][i]
	if int(g.story.get("tide_sent",-10))==g.day-1 and (g.day+1)%3==i:return FOLLOW_UP[i]
	return original

func demand(game):
	var i=request(game)
	return NAMES[i]+"想了解"+WATERS[i] if not completed(game) else "今天的观察已交给"+NAMES[i]

func completed(game):
	return int(game.story.get("tide_sent",0))>=game.day

func today(b):
	var g=b.game
	var jobs=g.todo()
	if not jobs[0].is_empty():
		return ["菜地里有 %d 格成熟了。收完再浇水，一早就能忙完。"%jobs[0].size(),"去收获",b.open_page.bind(18)]
	if not jobs[1].is_empty():
		return ["还有 %d 格需要浇水。浇过水的幼苗才会在夜里长大。"%jobs[1].size(),"去浇水",b.open_page.bind(18)]
	if not completed(g):
		var text="今天的记录备好了。把它寄给"+NAMES[request(g)]+"，不用交出鱼。" if observed(g,request(g)) else demand(g)+"的鱼群。放流也能记入观察簿。"
		return [text,"查看渔讯",show_log.bind(b)]
	if g.stock("fish")>0 and (g.stock("herb")>=2 or g.stock("tomato")>=1):
		return ["背包里正好有煮汤的食材。带一碗去矿洞，最多能恢复五颗心。","去做鱼汤",b.fish_recipe]
	if g.story.get("guestbook",{}).size()<12:
		return ["还有 %d 处没有拜访。打听一下镇里的新鲜事，或顺路找一封信。"%(12-g.story.get("guestbook",{}).size()),"去串门",b.entrances.page.bind(b)]
	return ["厨房有菜，屋里有灯。今晚睡前有什么想写在信里的？","看看回信",b.open_page.bind(0)]

func result(g):
	var recent=g.story.get("life",{}).get("last_catch",{})
	if not completed(g) and observed(g,request(g)):return "观察已完成，点手账里的「今日渔讯」寄给"+NAMES[request(g)]
	if recent.get("released",false):return "鱼儿游回水里了，水族箱里留下了它的样子"
	return "钓获已记录。手账里的今日渔讯可做汤、卖鱼或查看水族箱"

func _walk(book,spot):
	book.close()
	book.game.bay.mark_fishing(spot)

func send_report(b):
	var g=b.game
	var i=request(g)
	if completed(g) or not observed(g,i):return
	var old=g.market_snapshot()
	var f=g.story.friends.get(NAMES[i],{"done":0,"love":0})
	f.love=int(f.get("love",0))+1
	if f.love>=10 and not f.has("gift"):
		f.gift=true
		g.story.stamps+=2
	g.story.friends[NAMES[i]]=f
	g.change_item(GIFTS[i],2)
	ALBUM.invite(g,i,1)
	g.story["tide_sent"]=g.day
	if not g.save_game():
		g.market_restore(old)
		show_log(b,"未能保存，物品与交情已恢复。")
		return
	g.sounds.play("ding")
	show_log(b)

func show_log(b,msg=""):
	if is_instance_valid(b.active):return
	var g=b.game
	var life=g.story.get("life",{})
	var i=request(g)
	var done=completed(g)
	var ready=observed(g,i)
	b.wipe()
	b.sheet()
	b.label("今日渔讯",108,84,180,61,31,b.TEAL)
	b.label(b.date_str(),287,86,300,58,19,b.HINT)
	b.button("观鸟簿   %d / 3"%ALBUM.count(g),594,86,195,56,ALBUM.page.bind(b),false,20)
	b.button("水族箱    %d / 9"%species(g),805,86,215,56,b.open_aquarium,true,20)
	for spot in 3:
		var x=107+spot*358
		b.blank(x,163,337,237,Color(TINT[spot]),22)
		var remain=capacity(g,spot)
		b.label(WATERS[spot],x+19,171,178,47,25,b.TEAL)
		b.label("可留 %d 尾"%remain if remain>0 else "可放流",x+187,171,131,47,18,b.HINT,true)
		var card=Shoal.new()
		card.position=Vector2(x+8,216)
		card.size=Vector2(320,84)
		card.water=spot
		card.data=_records(g)
		card.mouse_filter=Control.MOUSE_FILTER_IGNORE
		b.root.add_child(card)
		var nearby=g.bay.near_water()
		if not nearby.is_empty() and nearby.spot==spot:
			b.button("标出钓点",x+15,318,146,62,_walk.bind(b,spot),false,19)
			b.button("原地抛竿",x+171,318,150,62,b.open_fishing.bind(spot,nearby),true,19)
		else:
			b.button("标出钓点",x+15,318,306,62,_walk.bind(b,spot),true,20)
	b.blank(107,419,1054,178,Color("f1dfb9"),24)
	b.person([6,4,11][i],122,428,157)
	b.label((NAMES[i]+"的回信" if done else NAMES[i]+"的观察委托")+"   ·   "+WATERS[i],304,429,583,44,24,b.TEAL)
	b.label(msg if msg!="" else (RESPONSE[i] if done else (VOICES[i] if g.day<=3 else SEASON_VOICE[b.season()][i])),305,471,585,67,20,b.INK)
	var note="已收到   "+SUPPLIES[i]+"    交情 +1" if done else "今天钓 1 尾，放流也算     ·     "+SUPPLIES[i]+"    交情 +1"
	if done:note+="   ·   "+("白鹭已到" if ALBUM.available(g,i) else "白鹭明日来访")
	b.label(note,305,541,580,39,18,b.RED)
	if done:
		b.button("看水族箱",905,475,233,66,b.open_aquarium,true,21)
	elif ready:
		b.button("寄出观察记录",905,475,233,66,send_report.bind(b),true,21)
	else:
		b.button("标出东桥" if i==0 else "标出钓点",905,475,233,66,_walk.bind(b,3 if i==0 else i),true,21)
	b.label("背包    鲜鱼 %d    鱼汤 %d"%[g.stock("fish"),g.stock("soup")],111,617,417,39,20,b.TEAL)
	b.label("也可直接点地图场景里的水面，沿岸任选位置",111,656,414,36,17,b.HINT)
	b.button("下厨做汤",527,625,194,65,b.fish_recipe,false,20)
	b.button("集市卖鱼",737,625,198,65,b.fish_sale,false,20)
	if int(life.get("rod",0))<2:b.button("改良钓竿",950,625,211,65,b.improve_rod,true,20)
	else:b.button("东桥近钓",950,625,211,65,_walk.bind(b,3),true,20)
