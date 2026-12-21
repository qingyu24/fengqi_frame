extends "res://conversation_page.gd"
const PrintCard=preload("res://south_print.gd")
const Launch=preload("res://launch_lights.gd")
const PierBread=preload("res://pier_bread.gd")
const Signals=preload("res://road_signals.gd")
const Meal=preload("res://skillet_rules.gd")
const Prints=preload("res://print_book.gd")
const Rain=preload("res://rain_score.gd")
var answer={}
var beat_index=-1
var music_delay=0.
const L=preload("res://lunch.gd")
const N=preload("res://shared_notes.gd")
const O=preload("res://plot_orders.gd")
const WALK=preload("res://first_walk.gd")
const TINT=["287e77","9d5531","8b4656","ad542f","346886","34755d","546839","5663a2","815385","b34c53","446680","9b523b"]
var lens=preload("res://pavement_camera.gd").new()
var i=-1
var color=Color("397766")
var mood="warm"
var phrase=""
var note=""
var actions=[]
var elapsed=0.
var talking=0.
var prop
var source=-1
var pending_key=""
var tune_key=-1
var bar_t=-1.
var note_index=0
var held=false
var nonce=-1
var kind=""
var love_gain=false
var pitch=1.
const PINE=Color("155649")
var part=0
var companion=preload("res://yard_stories.gd").new()
var pulse=0.
var mode=""
var rows=[]
var px=29

const Dawn=preload("res://dawn_mail.gd")
const Ribbon=preload("res://ribbon_flower.gd")
var cloth=0
func start(book,who,msg=""):
	cloth=0
	b=book
	g=b.game
	i=who
	size=Vector2(1280,800)
	if not lens.setup(g,i):
		b.close()
		return
	lens._hide(g.bay.pup.dog)
	companion.setup(self)
	color=Color(TINT[i])
	pitch=[1.05,.76,.88,.95,.83,1.21,1.07,.92,.97,1.41,.82,1.13][i]
	greet(msg)

func dispose():
	_remove()
	companion.restore()
	lens.restore()
	super.dispose()

var sheet
func _remove():
	if is_instance_valid(sheet):
		sheet.dispose()
		sheet.queue_free()
		sheet=null
	lens.receiving_food=false
	if is_instance_valid(prop):
		prop.hide()
		prop.queue_free()
	prop=null

func back():
	if mode in ["first","intro","done"]:b.close()
	else:greet()

func say(words,options,margin="",emotion="warm",stage="sub"):
	if stage!="evidence":_remove()
	mode=stage
	bar_t=-1.
	held=false
	mood=emotion
	elapsed=0.
	part=0
	pulse=.1
	phrase=str(words).replace("\n"," ").strip_edges()
	talking=clampf(phrase.length()*.055,.9,3.4)
	note=margin
	actions=options
	love_gain=margin.contains("交情 +")
	zones={"leave":Rect2(1093,29,150,63)}
	if stage=="sub" and not "back" in options.map(func(a):return a[0]):zones["back"]=Rect2(937,29,143,63)
	var w=(1040.-16.*(options.size()-1))/options.size()
	for n in options.size():zones[options[n][0]]=Rect2(120+n*(w+16),666,w,73)
	# Keep punctuation off the left margin when splitting a sentence.
	px=29
	rows=[]
	while px>=18:
		rows=[]
		var rest=phrase
		while not rest.is_empty():
			var cut=rest.length()
			while cut>1 and FONT.get_string_size(rest.left(cut),HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>1036:cut-=1
			if cut<rest.length() and rest.length()-cut<14 and rows.is_empty():
				var middle=rest.length()/2
				cut=middle+2
				for j in range(middle+7,middle-8,-1):
					if "，。？！…".contains(rest[j]):cut=j+1;break
			while cut>2 and cut<rest.length() and ("，？！…」’。、》；：".contains(rest[cut]) or "「《『".contains(rest[cut-1])):cut-=1
			rows.append(rest.left(cut))
			rest=rest.substr(cut).strip_edges()
		if rows.size()<=2:break
		px-=1
	queue_redraw()

func greet(msg=""):
	var prev=N.recent(g,i)
	if b.parcel_person()==i:
		var seen=g.story.delivery.get("seen",0)
		var line="我认得这张纸。七号那两枝接活的那天，我在牌边划了一刀。" if i==2 else "这块牌子我借用过。头一回量水，连把像样的尺都没有。"
		if seen==1:line="何满认出我的刀口了？他小时候捡了根断枝，非让我把它接回去。" if i==2 else "你指的斜痕，我也见过。旧图上有个一模一样的小记号。"
		elif seen==2:line="翻到下湾那面了？我只刻过一个七。那两个字是量水的人添的。" if i==2 else "下湾，是我的字。那阵子天天落雨，第二个字还没刻完，鞋就湿透了。"
		say(line,[["loaf","把面包递给"+N.name_of(i)],["cut","问斜痕"],["hole","问钉孔"],["later","先收好"]],"七号枝牌   /   何满单独包了一只面包","think","intro")
		_delivery_link()
		return
	var opts=[]
	var jobs=N.pending(g,i)
	var first=O.buyer(g)==i and O.ready(g)
	if first:opts.append(["basket","给你带了菜"])
	if jobs.size()>0:
		pending_key=jobs[0]
		source=int(N.row(g,pending_key).who)
		opts.append(["peer","说起"+N.name_of(source)+"…"])
	if not N.chatted(g,i):opts.append(["talk","聊一会儿"])
	elif not prev.is_empty():opts.append(["review","接着刚才的话"])
	if not Meal.wrapped(g,i).is_empty() and opts.size()<3:opts.append(["wrapped","你手里的纸袋"])
	if i in Meal.PEOPLE and Meal.meeting(g) and opts.size()<3:opts.append(["fire","一起烙饼"])
	if i not in Meal.PEOPLE and not Meal.parcel(g).is_empty() and opts.size()<3:opts.append(["offer_cake","分一张饼"])
	if not Prints.find(g,i).is_empty() and opts.size()<3:opts.append(["proof","给你看画"])
	if opts.size()<3 and can_help():opts.append(["wish","帮个忙"])
	if opts.size()<3:opts.append(["gift","送一份礼"])
	opts.append(["more","更多"])
	var s=N.greeting(b,i)
	var pickup=preload("res://porch_basket.gd").memory(g,i)
	if pickup!="":s=pickup
	var reply=preload("res://seed_letters.gd").memory(g,i)
	if reply!="":s=reply
	var market_line=preload("res://stoop.gd").memory(g,i)
	var memory=Rain.greeting(g,i)
	if memory!="":
		s=memory
		opts.insert(1,["echo","听你的回声"])
	if market_line!="":s=market_line
	var bread_line=preload("res://bread_line.gd").latest(g,i)
	var music_greeting=preload("res://clockwork_book.gd").greeting(g,i)
	if not music_greeting.is_empty():s=music_greeting
	if not bread_line.is_empty():s=bread_line
	var shared=Meal.later(g,i)
	if not shared.is_empty():s=shared
	if i in Meal.PEOPLE and Meal.meeting(g):s=market_line+Meal.hint(g)
	var tag=b.D.PEOPLE[i][1].get_slice("，",1)
	if first:
		s=O.note_person(g,i)
		tag="带给"+N.name_of(i)+"的菜篮"
	elif not prev.is_empty() and int(N.friend(g,i).chat)==g.day-1:tag="还记得昨天吗"
	elif not jobs.is_empty():tag="也可以问问"+N.name_of(source)+"的事"
	elif O.buyer(g)==i:s=O.note_person(g,i)
	if i==3 and int(g.story.get(Launch.KEY,-2))==g.day-1 and g.bay.residents.all[3].slot==0 and not first and jobs.is_empty() and shared.is_empty() and prev.is_empty():
		s="昨晚那两下灯，我和面时还记着。今天的面包我划了两刀，出炉一看，像两弯小月亮。"
		tag="昨晚的岸灯"
	elif i==3 and PierBread.open(g.bay) and (Launch.answered(g) or Launch.alongside(g) or PierBread.left(g)==0) and not first and jobs.is_empty() and shared.is_empty():
		s=Launch.line(g)
		tag="南栈道   ·   岸灯" if Launch.answered(g) else "南栈道   ·   18:12"
	var rota=preload("res://council_rules.gd").gossip(g,i)
	if rota!="" and not first and jobs.is_empty() and shared.is_empty() and memory=="" and O.buyer(g)!=i and not (i in Meal.PEOPLE and Meal.meeting(g)):
		s=rota
		tag="这周的公地"
	var supper=preload("res://night_basket.gd").memory(g,i)
	if supper!="" and not first and jobs.is_empty() and shared.is_empty() and memory=="" and O.buyer(g)!=i and not (i in Meal.PEOPLE and Meal.meeting(g)):
		s=supper
		tag="昨晚的栈桥"
	if rota!="" and (s!=rota or msg!=""):opts.insert(opts.size()-1,["rota","这周的公地"])
	var receipt=preload("res://market.gd").response_for(g,N.name_of(i))
	if receipt!="" and msg=="" and not first and jobs.is_empty() and shared.is_empty() and not (i in Meal.PEOPLE and Meal.meeting(g)):
		s=receipt
		tag="今天的街坊委托"
	if preload("res://travel.gd").find_work(g,N.name_of(i))!="" and opts.size()<5:
		opts.insert(opts.size()-1,["trace","去看看成品"])
	var share_note=preload("res://bank_work.gd").memory(g,i)
	if share_note!="" and msg=="" and not first and jobs.is_empty() and receipt=="" and shared.is_empty() and O.buyer(g)!=i:
		s=share_note
		tag="白鹭林   ·   分拣桌上的礼物"
	say(msg if msg!="" else s,opts,tag,"warm","first")
	if receipt!="" and (s!=receipt or msg!="" or not zones.has("trace")):_delivery_link()
	companion.offer(self)
	if i==4 and Dawn.step(g)==2:
		zones["dawn"]=Rect2(36,259,262,62)
	if i==0 and g.bay.water_post.stage(g)>=2:
		zones["paper_post"]=Rect2(36,185 if zones.has("keepsake") else 111,262,62)

	if Ribbon.active(N.friend(g,i),g.day)>=0:
		zones["flower"]=Rect2(36,111+74*(int(zones.has("keepsake"))+int(zones.has("paper_post"))),262,62)

	if i==3 and PierBread.open(g.bay):
		var row=111
		while zones.values().any(func(r):return r.intersects(Rect2(36,row,262,62))):row+=74
		zones["rolls"]=Rect2(36,row,262,62)
	if Signals.available(g,i):
		var y=111
		while zones.values().any(func(r):return r.intersects(Rect2(36,y,262,62))):y+=74
		zones["signal"]=Rect2(36,y,262,62)

var audition=-1
var held_date=-1
var next_guest=-1

func signals():
	if not Signals.available(g,i):return
	var chosen=Signals.style(g,i)
	var label="点一个动作，先试一遍" if chosen<0 else "见面时  ·  "+Signals.LABEL[chosen]
	var items=[["try0","挥两下手"],["try1","点两下头"],["try2","握拳打气"],["invite_home","明天来坐坐"]]
	if chosen>=0:items.append(["forget","恢复平常"])
	say(Signals.recall(g,i),items,label,"warm")

func preview_signal(k):
	if k not in [0,1,2] or not Signals.available(g,i):return
	audition=k
	var lines=["这样挥两下，赶路也能看得见。","要是你正跟别人说话，我就点两下头，不打岔。","就这么给你打气。忙不过来，记得喊我。"]
	say(lines[k],[["agree","就这样打招呼"],["again","再试一遍"],["signal","换一个"],["back","先不改"]],"试一试  ·  "+Signals.LABEL[k],"happy","preview")

func street_invite():
	var id=Signals.Dates.booked(g)
	var text="明天有空。咱们在你家做点什么？"
	if id>=0:
		var k=int(g.tea.data(g).get("next_kind",-1))
		text="明天你已经约了"+N.name_of(id)+(Signals.Dates.LABEL[k] if k in [0,1] else "来做客")+"。要改的话，再确认一回就好。"
	say(text,[["home_tea","喝茶"],["home_art","画杯"],["signal","算了"]],"门前的风铃  ·  明天只约一位","warm")

func propose(k):
	held_date=g.day
	next_guest=Signals.Dates.booked(g)
	audition=k
	var text="明天我带茶来，咱们"+Signals.Dates.LINES[i][0][0]+"。" if k==0 else "我带上笔，明天一起"+Signals.Dates.LINES[i][1][0]+"。"
	var title="明天  ·  "+N.name_of(i)+"  ·  "+Signals.Dates.LABEL[k]
	if next_guest>=0 and next_guest!=i:title+="    /    将替换与"+N.name_of(next_guest)+"的预约"
	say(text,[["confirm_home","确认改约" if next_guest>=0 else "确认邀请"],["invite_home","重新选"],["back","先不约"]],title,"warm","confirm")

func show_flower():
	var k=Ribbon.active(N.friend(g,i),g.day)
	if k<0:greet();return
	var match_pin=int(g.story.get("lapel",-1))==i*2+k
	var opts=[["pair","收起胸花" if match_pin else "别上同款胸花"]]
	if not match_pin and int(g.story.get("lapel",-1))>=0:opts.append(["unpin","收起旧胸花"])
	if i in [0,3]:opts.append(["dawn_tip","晨班早饭"])
	opts.append(["back","再聊聊"])
	say(Ribbon.LATER[i],opts,Ribbon.LABEL[k]+"布花   ·   "+b.item_name(b.PRESENTS[i]),"warm","flower")

func more():
	var opts=[["gift","送一份礼"],["notes","街坊剪贴簿"],["other","来信与夜航"],["back","再聊聊"]]
	if preload("res://travel.gd").find_work(g,N.name_of(i))!="":opts.append(["trace","去看看成品"])
	if can_help():opts[3]=["wish","帮个忙"]
	if i==10 and N.tune_choice(g)>=0:
		tune_key=54+N.tune_choice(g)
		opts[3]=["jam","合奏半拍"]
	if not Meal.wrapped(g,i).is_empty():opts.append(["wrapped","你手里的纸袋"])
	if i in Meal.PEOPLE and Meal.meeting(g):opts.append(["fire","一起烙饼"])
	if not Prints.find(g,i).is_empty():opts.append(["proof","给你看画"])
	if i not in Meal.PEOPLE and not Meal.parcel(g).is_empty():opts.append(["offer_cake","分一张饼"])
	say(g.bay.resident_plan(i),opts,"接下来的打算","think")

func show_topic():
	if N.chatted(g,i):
		if not N.recent(g,i).is_empty():review()
		else:greet("天色不早了，明天还在这儿碰头？")
		return
	var t=N.next(g,i)
	say(t.line,[["a",t.choices[0]],["b",t.choices[1]],["back","等会儿再聊"]],"你会怎么说","think")

func _status(result):
	var changes=[]
	if result.love>0:changes.append("交情 +%d"%result.love)
	if result.stamps>0:changes.append("邮票 +%d"%result.stamps)
	if result.gold>0:changes.append("%d 金"%result.gold)
	return "    ·    ".join(changes)

func review(gain=""):
	var v=N.recent(g,i)
	if v.is_empty():greet();return
	source=int(v.peer)
	var opts=[["notes","翻开剪贴簿"],["back","再聊聊"],["later","回头见"]]
	if int(v.heard)==0:opts.push_front(["find","去找"+N.name_of(source)])
	say(v.answer,opts,("你说   “"+v.words+"”     "+gain).strip_edges(),"happy","done")

func hear():
	var v=N.row(g,pending_key)
	if v.is_empty():greet();return
	var res=N.listen(g,i,pending_key)
	if res.is_empty():oops();return
	g.sounds.play("glass_sun",-20.,pitch)
	var opts=[["clip","看这一页"],["back","再聊聊"],["later","回头见"]]
	if L.allowed(g,pending_key) and not L.paid(g):opts.push_front(["lunch",L.button(g,pending_key)])
	if int(pending_key) in [54,55]:
		if opts.size()>3:opts.remove_at(0)
		tune_key=int(pending_key)
		opts.push_front(["jam","一起试半拍"])
	say(res.line,opts,N.name_of(source)+"的另一页     "+_status(res),"happy","done")

func can_help():
	var r=N.friend(g,i)
	return int(r.done)<2 and int(r.get("last",0))!=g.day

func wish():
	if not can_help():greet();return
	var j=int(N.friend(g,i).done)
	var q=b.ERRANDS[i][j]
	say(q[0],[["w0",q[1]],["w1",q[2]],["back","下回再帮忙"]],b.D.PEOPLE[i][5+j].get_slice(" · ",0),"think")

func do_wish(k):
	if not can_help():greet();return
	var j=int(N.friend(g,i).done)
	if b.ERRANDS[i][j][3]!=k:
		say("嗯……这么办有点难。我再把刚才的事说一遍？",[["wish","我再听听"],["back","聊点别的"]],"","think")
		return
	var res=N.wish(b,i,k)
	if res.is_empty():oops();return
	g.sounds.play("ding",-17.,pitch)
	say(res.line,[["back","再聊聊"],["other","看看来信"],["later","回头见"]],"心愿达成     "+_status(res),"happy","done")

func review_gift():
	var id=b.PRESENTS[i]
	var label=b.item_name(id)
	var count=N.gift_count(g,id)
	if i==O.buyer(g) and O.ready(g) and id==O.item(g,O.current(g)) and count<1:
		say("你带的"+label+"有我的一份吧？",[["basket","看看订菜条"],["back","聊点别的"]],"留给菜篮的收成不会拿来送礼")
	elif int(N.friend(g,i).get("gave",0))==g.day:
		say("今天的那份我还收着呢。明天见面再说吧。",[["back","再聊聊"],["later","回头见"]],"今天已送过礼")
	else:
		var s="你手里的"+label+"，是带给我的？" if count>0 else "说起来，好久没见过新鲜的"+label+"了。"
		if id in ["stone","copper","wood","clay","shell","fiber"] and count<1:s="下回路上遇见"+label+"，帮我留一份好吗？"
		var opts=[["back","下回带来"],["later","告别"]]
		if count>0:opts=[["give","送出"+label+" ×1"],["cloth","换成"+Ribbon.LABEL[1-cloth]+"布"],["back","先收好"]]
		say(s,opts,"可送的"+label+"   ×%d     已留的食材和订菜除外"%count,"think")

func review_order():
	if O.buyer(g)!=i or not O.ready(g):greet();return
	nonce=O.current(g)
	say("我还记着呢。"+O.title(g,nonce)+"要"+["四根","两颗","两颗","一只"][nonce]+"。钱和说好的种子都在这里了。",[["deliver","递过菜篮"],["back","我再想想"]],"收下 %d 金   ·   %s"%[O.GOLD[nonce],O.prize(g,nonce)])

func oops():
	say("这次没能记下来，东西还在原处。",[["back","再看看"],["later","先告别"]],"未保存   ·   请重试","think")

func _delivery_link():
	if preload("res://market.gd").response_for(g,N.name_of(i))!="":
		zones["delivery"]=Rect2(809,29,262,63)

func act(key):
	if key=="keepsake" or key.begins_with("tail_"):
		companion.act(self,key)
		return
	match key:
		"delivery":
			var reply=preload("res://market.gd").response_for(g,N.name_of(i))
			if reply=="":greet();return
			say(reply,[["trace","去看看成品"],["back","接着聊"],["later","先告别"]],"今天的街坊委托","happy")
		"trace":
			var id=preload("res://travel.gd").find_work(g,N.name_of(i))
			if id!="":
				var point=preload("res://travel.gd").work_pin(id)
				var bay=g.bay
				b.close()
				bay.mark_point(point)
		"rota":
			var reply=preload("res://council_rules.gd").gossip(g,i)
			if not reply.is_empty():say(reply,[["back","再聊聊"],["later","下周见"]],"这周的公地")
		"rolls":PierBread.offer(self)
		"buy_roll":PierBread.buy(self)
		"signal":signals()
		"try0","try1","try2":preview_signal(int(key.right(1)))
		"again":
			if mode=="preview":preview_signal(audition)
		"agree","forget":
			if key=="agree" and mode!="preview":return
			var k=audition if key=="agree" else -1
			if not Signals.change(g,i,k):
				oops()
				return
			say("好，还是照原来那样。" if k<0 else "说好了！下回看见你，我就"+Signals.LABEL[k]+"。",[["later","回头见"],["invite_home","明天来坐坐"],["back","再聊聊"]],"见面暗号","happy","done")
		"invite_home":street_invite()
		"home_tea","home_art":propose(0 if key=="home_tea" else 1)
		"confirm_home":
			if mode!="confirm" or not g.bay.resident_near(i) or not Signals.available(g,i):return
			if held_date!=g.day or next_guest!=Signals.Dates.booked(g):
				street_invite()
				return
			if not g.tea.book_next(g,i,audition):
				oops()
				return
			say("明早在你家门口碰头。听见风铃响，记得来叫我。",[["later","明天见"],["back","再聊聊"]],"已约好  ·  "+Signals.Dates.LABEL[audition],"happy","done")
		"paper_post":
			if i!=0 or g.bay.water_post.stage(g)<2:return
			var r=g.bay.water_post.record(g)
			var stamp=g.bay.water_post.NAMES[int(r.seal)]
			if r.get("invited",false):
				var garden=g.bay.water_post.garden
				var note="阿禾找了三只旧木箱。她问我，河上没有地，能不能也种点东西？我把信夹在你那块"+stamp+"牌下面了。"
				if garden.waiting(r):
					note="你那份我送到了，连种子一起放在木牌下。别往包裹上摞东西，底下有熟果子。" if r.crates.back().sent else "今早见阿禾在舀水，船一晃，她先伸手扶那只菜箱。东桥下就能看见。"
				elif not garden.rows(r).is_empty():
					note="以前我记她的住处，得翻半天潮汐表。现在只要说，船边上挂着小菜园的那一家。"
				say(note,[["home","标记家门"],["back","再聊聊"],["later","回头见"]],"水上的小菜园")
			elif r.copy!=0:
				say("阿禾把新地址写得可长了。“过东桥，找"+stamp+"，再往"+("信箱" if r.copy==1 else "田头")+"走。”写完还画了两遍。",[["back","再聊聊"],["later","回头见"]],"东桥的纸船")
			else:
				say("上回退信，我往信封上写了四个字，查无此人。可我明明认识阿禾。现在好多了。多刻的这块"+stamp+"牌，挂你那儿行吗？",[["post_box","挂在信箱旁"],["post_field","挂到田头"],["later","让我想想"]],"东桥的纸船","think","paper")
		"post_box","post_field":
			if i!=0 or mode!="paper" or g.bay.water_post.stage(g)!=2:return
			var r=g.bay.water_post.record(g)
			var place=1 if key=="post_box" else 2
			if not g.bay.water_post.save(g,int(r.seal),place):
				oops()
				return
			g.bay.water_post.refresh(g)
			say("那我告诉她，"+("有回信就搁你家信箱。" if place==1 else "靠岸先看田头的灯。")+"等我下次去收信，说不定还能碰上她。",[["later","回头见"],["back","再聊聊"]],"同一枚记号，两个落脚处","happy","done")
		"leave","later":b.close()
		"back":greet()
		"more":more()
		"wrapped":
			if Meal.wrapped(g,i).is_empty():greet();return
			say(Meal.LINE[i],[["unwrap","收下"+Meal.Goods.name(Meal.RETURN[i])],["back","待会儿再来"]],"带回来的纸袋","warm")
		"unwrap":
			var food=Meal.receive(g,i)
			if food=="":oops();return
			say("纸袋还结实。你看，边上这道折痕还在。",[["back","再聊一会儿"],["later","回头见"]],"收到"+Meal.Goods.name(food)+" × 1","receive","done")
			kind="return_food"
			lens.receiving_food=true
			prop=g.group(g)
			var sample=preload("res://stoop_food.gd").new()
			prop.add_child(sample)
			sample.build(food,g.compact)
			sample.position.y=-.10
			g.sounds.play("ding",-18.,.92)
		"fire":
			if not Meal.meeting(g) or i not in Meal.PEOPLE:greet();return
			b.close()
			g.bay.mark_point(g.bay.doors[3])
		"offer_cake":
			var gift=Meal.parcel(g)
			if gift.is_empty():greet();return
			var taste="我喜欢"+Meal.TASTE[i]+"的。"
			var words="你手里拎的，还是热的？"+taste+"烤出焦边的我也不浪费。"
			say(words,[["pass_cake","递给"+N.name_of(i)],["back","先留着"]],Meal.label(gift.item)+"  ·  "+gift.feel+"口","think")
		"pass_cake":
			var gift=Meal.deliver(g,i)
			if gift.is_empty():oops();return
			var outcome="分了一张"+Meal.label(gift.item)
			if gift.love:outcome+="   ·   交情 +1"
			if gift.stamps:outcome+="   ·   邮票 +%d"%gift.stamps
			say(Meal.ANSWER[i],[["back","再聊一会儿"],["later","回头见"]],outcome,"receive","done")
			kind="pancake"
			prop=g.group(g)
			var bun=preload("res://skillet_cake.gd").new()
			prop.add_child(bun)
			bun.build(gift.item,g.compact)
			bun.toast(float(gift.a),float(gift.b))
			g.tube(prop,0,-.091,0,.61,.054,"fbdeb1",1.11)
			g.sounds.play("ding",-18.,1.15)
		"proof":
			var p=Prints.find(g,i)
			if p.is_empty():greet();return
			say(Prints.response(p),[["back","再聊聊"],["later","回头见"]],"《"+Prints.TITLES[i]+"》  ·  "+Prints.place(i),"happy","woodcut")
			prop=preload("res://print_paper.gd").new()
			add_child(prop)
			prop.position=Vector2(39,192)
			prop.scale=Vector2.ONE*.35
			prop.reset(p)
		"talk":show_topic()
		"a","b":
			var res=N.answer(g,i,0 if key=="a" else 1)
			if res.is_empty():oops();return
			review(_status(res))
		"review":review()
		"peer":hear()
		"lunch":g.bay.lunch.pin(b,int(pending_key))
		"jam":rehearse()
		"echo":
			answer=Rain.answer(g,i)
			if answer.is_empty():greet();return
			beat_index=-1
			music_delay=.44
			var existing=Rain.response(g)
			var title="带回门前" if existing.is_empty() else "换成这一段"
			var options=[["echo","再听听"],["carry",title],["back","再聊聊"]]
			var msg="我借了你谱子里的一行，往后接了八拍。"
			if i==3:msg="借一下开头的声音。最后这一下，算面团还你的。"
			if i==6:msg="把竹声倒过来敲一遍，像它沿着溪水飞回去了。"
			if i==9:msg="你先敲，我隔一拍再追。听出来是哪只杯子了吗？"
			if i==10:msg="高的落下，低的升起。留白的地方，我也没碰。"
			if not existing.is_empty():msg="门前留着「"+str(existing.name)+"」。要换成这一段吗？"
			say(msg,options,"雨谱    /    "+answer.name,"warm","rain")
			talking=.0
		"carry":
			if not Rain.accept(g,i):
				say("这段还在我手里。你再试一次？",[["echo","再听一遍"],["back","改天再说"]],"未保存")
			else:
				var text="走到你家门口，等头八拍过了，后面就是我接的。" if Rain.data(g).get("chime",true) else "这一段夹进谱子里了。你把门前设成了静音，记得回去打开。"
				say(text,[["home","标记家门"],["back","再聊聊"],["later","告别"]],"收到回声    /    "+answer.name,"happy","done")
		"clip":
			b.open_notes(int(N.row(g,pending_key).who),int(pending_key))
		"notes":b.open_notes(i)
		"find":b.walk_resident(source)
		"south_print":
			b.close()
			PrintCard.route(g)
		"home":b.back_home()
		"loaf_hook":
			b.close()
			g.bay.loaves.refresh(g.bay)
			g.bay.mark_point(g.bay.loaves.point)
		"wish":wish()
		"w0","w1":do_wish(0 if key=="w0" else 1)
		"other":
			say(g.bay.resident_action(i),[["mail","个人来信"],["story","读回信"],["night","夜航之约"],["back","再聊聊"]],"湾里的消息")
		"mail":b.inspect_person(i)
		"story":b.open_page(0)
		"night":b.lights.invite(b,i)
		"gift":review_gift()
		"dawn_tip":
			if zones.has(key):say(Dawn.hint(g),[["back","再聊聊"]],"晨班船  ·  早饭单")
		"dawn":
			if not zones.has(key):return
			if not Dawn.advance(g,2,"ferry"):oops();return
			say("正好赶上。上回我一个人吃，另外两个在甲板上闻香。这次他们都有份了。把饭旗捎回去，挂在店里吧。",[["back","再聊聊"],["later","一路顺风"]],"晨班船   ·   邮票 +2","receive","done")
			carry("dawn")
		"flower":
			if zones.has("flower"):show_flower()
		"pair","unpin":
			if not zones.has(key):return
			if not Ribbon.toggle(g,i,N.friend(g,i),key=="unpin"):oops();return
			greet("别针扣紧些。海边的风可不小。" if int(g.story.lapel)>=0 else "替你留着。哪天想戴了，再来找我。")
		"cloth":
			if not zones.has("cloth"):return
			cloth=1-cloth
			review_gift()
		"give":
			if not zones.has("give"):return
			var res=N.gift(b,i,cloth)
			if res.is_empty():oops();return
			say(res.line,[["back","再聊聊"],["later","回头见"]],"明天再来看看这块布   "+_status(res),"receive","done")
			carry("gift")
		"basket":review_order()
		"deliver":
			var love=int(N.friend(g,i).love)
			var stamps=g.story.stamps
			if nonce!=O.current(g) or not O.hand_over(g,i):oops();return
			var gain=_status({"love":int(N.friend(g,i).love)-love,"gold":O.GOLD[nonce],"stamps":g.story.stamps-stamps})
			var opts=[["back","再聊聊"],["later","回头见"]]
			if not N.chatted(g,i):opts.push_front(["talk","聊一会儿"])
			say(O.GIVEN[nonce],opts,gain+"    ·    "+O.prize(g,nonce),"receive","done")
			carry("basket")
		"cut","hole":
			if b.parcel_person()!=i:oops();return
			var cut=key=="cut"
			var line="接枝得斜着削，才贴得紧。那年我手抖，外孙女把我的手握住了。两枝都活了。" if cut else "林岫扶着水尺，我把它钉在树上。第二天她去看，沟里的小鱼游得比钉子还高。"
			if i==11:
				line="图上这道斜线是我画的。挖沟挖到那儿，许婆拿把小刀站在树前。我们就绕了个弯。" if cut else "钉孔往下两寸是沟底。我师傅怕雨一停就找不着水位，托许婆把尺钉在树上。"
			var next="hole" if cut else "cut"
			say(line,[["loaf","递面包，明早查"+("树" if cut else "沟")],[next,"再问钉孔" if cut else "再问斜痕"],["later","先收好"]],"七号枝牌   /   明早读信时还可以改主意","think","evidence")
			if not is_instance_valid(sheet):
				sheet=WALK.Rubbing.new()
				sheet.owns_lens=false
				sheet.game=g
				sheet.lens=lens
				add_child(sheet)
				sheet.set_process(false)
				sheet.build_card()
				sheet.angle=0. if cut else PI
			sheet.side=1 if cut else 2
			g.sounds.play("seed")
		"loaf":
			var topic=sheet.side-1 if is_instance_valid(sheet) else -1
			if not WALK.give(b,i,topic):oops();return
			var share=g.bay.loaves.Line.invite(g)
			var opts=[["home","标出回家的路"],["back","再聊聊"],["loaf_hook","标出窗下的面包篮"] if share else ["later","明天见"]]
			var hint="明早回卧室读信    ·    多的面包可以留在何满窗下，给赶路的人" if share else "明早在卧室书桌旁读信"
			if PrintCard.pending(g):
				opts.insert(1,["south_print","标出南栈道"])
				hint="回家过夜，或去南栈道印张画   ·   18:12 有船" if g.clock<18.2 else "客船停到 18:42   ·   明早回卧室读信"
			say(b.line(b.D.LINES[2][3 if i==2 else 4]),opts,hint,"receive","done")
			carry("bread")

const TONE=[1.,1.25,1.5]
const BARS=[[0,1,2,1,2],[2,1,0,1,2]]
const COUNT_IN=.46
const INTERVAL=.435
const LAST=COUNT_IN+INTERVAL*4.

func rehearse():
	say("按住听我弹五声。等叶子飘进金色那一格，再松开。",[["hold","按住，等最后半拍"],["back","改天再试"]],"最后半拍   /   "+("悬手" if tune_key==54 else "松拳"),"warm","jam")
	note_index=0

func _input(e):
	if mode!="jam" or not live:
		super._input(e)
		return
	if not (e is InputEventScreenTouch or e is InputEventMouseButton):
		super._input(e)
		return
	if e.device==InputEvent.DEVICE_ID_EMULATION:return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
	var id=-1 if e is InputEventMouseButton else e.index
	if e.pressed and finger==-2 and hit(get_global_transform_with_canvas().affine_inverse()*e.position)=="hold":
		get_viewport().set_input_as_handled()
		finger=id
		pressed="hold"
		held=true
		talking=0.
		bar_t=0.
		note_index=0
	elif id==finger and held and not e.pressed:
		get_viewport().set_input_as_handled()
		finger=-2
		pressed=""
		if e.canceled:rehearse()
		else:finish_note()
	else:super._input(e)

func finish_note():
	var gap=bar_t-LAST
	if gap<.32 or gap>.83:
		var tip="风还托着手呢。听完五声，再稍微等一等。" if gap<.32 else "这一回留得真长。下次，叶子刚到金色就好。"
		say(tip,[["jam","再合一次"],["back","歇一会儿"]],"最后半拍","think")
		return
	if not N.record(g,tune_key,gap):
		say("这段曲子没能记下来。",[["jam","再试试"],["back","先歇会儿"]],"未保存","think")
		return
	g.sounds.play("glass_sun",-11.,.75)
	var opts=[["jam","再合一次"],["back","再聊聊"],["later","回头见"]]
	if int(pending_key) in [54,55]:opts[0]=["clip","看这一页"]
	var s="最后一下听见了吗？你一松手，整条街的声音都回来了。"
	if g.bay.shells.notes.size()==3:s+="回家用窗前那三枚螺，也能弹这一段。"
	say(s,opts,"记下曲谱   ·   最后半拍","happy","done")

func play_bar(dt):
	if held and finger==-2:rehearse()
	if not held:return
	bar_t+=dt
	while note_index<5 and bar_t>=COUNT_IN+INTERVAL*note_index:
		g.sounds.play("glass_sun",-14.,.75*TONE[BARS[tune_key-54][note_index]])
		note_index+=1
	if bar_t>LAST+1.22:
		finger=-2
		pressed=""
		finish_note()

func staff():
	var y=616
	var x=163.
	var speed=307.
	_stroke(x,y,x+948,y,5,Color("d7c7a1"))
	_card(x+(LAST+.32)*speed,y-15,.51*speed,30,Color("ffcd54"),15)
	for j in 5:
		var u=x+speed*(COUNT_IN+j*INTERVAL)
		var on=j<note_index
		_dot(u,y,11,Color("508466") if on else Color("c5ac75"))
		_stroke(u+9,y,u+9,y-24-BARS[tune_key-54][j]*5,4,Color("508466") if on else Color("b29353"))
	if held:
		var u=x+speed*bar_t
		_dot(u,y,12,PINE)
		_leaf(u,y-5,-1.-.42*sin(bar_t*8.),34.,Color("539d47"))
		_leaf(u,y-5,-2.24,24.,Color("7eba51"))
		if bar_t>=LAST+.32 and bar_t<=LAST+.83:
			_spark(u,y)
			_text(764,565,368,"现在松手",25,PINE,true,true)


func carry(what):
	kind=what
	prop=g.group(g)
	var p=prop
	if what=="gift":
		Ribbon.parcel(g,p,cloth)
	else:
		g.tube(p,0,-.087,0,.39,.18,"bc7436",1.32)
		for j in 4:g.tube(p,0,-.158+j*.049,0,.433+j*.032,.025,"f7bb62" if j%2 else "efaa4e")
		var tip=Vector3(-.252,.01,0)
		for j in 14:
			var v=Vector3(-.252*cos(PI*(j+1)/14.),.01+.27*sin(PI*(j+1)/14.),0)
			g.rod(p,tip,v,.025,"b06830")
			tip=v
		if what=="dawn":
			for j in 3:
				var x=(j-1)*.142
				g.ball(p,x,.055,.046,.157,.163,.314,"e68a32")
				for t in j+1:
					g.ball(p,x,.133,.06+(t-j*.5)*.052,.111,.019,.026,"ffe5a3").rotation.y=-.25
			g.box(p,0,-.052,.26,.093,.173,.018,"c84829")
			g.ball(p,0,-.047,.272,.068,.068,.014,"ffe9a4")
		elif what=="bread":
			g.ball(p,0,.031,.031,.487,.232,.28,"cf7831")
			for j in [-1,0,1]:
				g.ball(p,.117*j,.105-.019*abs(j),.091,.047,.047,.166,"ffdc8a").rotation.x=.53
		elif nonce==3:
			for j in 8:
				var a=TAU*j/8.
				g.ball(p,.099*cos(a),.071,.099*sin(a),.214,.292,.214,"fe9d18" if j%2 else "ed8115")
			g.tube(p,0,.211,0,.049,.118,"4a7619",.6)
		else:
			for j in O.NEED[nonce]:
				var s=1 if j%2 else -1
				var q=Vector3(.105*s,.006,.079-j/2*.142)
				var a=g.group(p,q)
				a.rotation.z=-s*.21
				if nonce==0:g.tube(a,0,.037,0,.048,.235,"fc7821",2.96)
				else:g.ball(a,0,.058,0,.196,.177,.192,"f64232" if nonce==2 else "df3619")
				for k in 5:
					var t=TAU*k/5.
					g.rod(a,Vector3(0,.142,0),Vector3(.085*cos(t),.229 if nonce==0 else .172,.085*sin(t)),.039,"589530",.23)
					if nonce==2:g.ball(a,.078*cos(t),.057+.026*sin(t*2),.054,.014,.022,.016,"ffe88a")
	g.batch(p)
	p.scale=Vector3.ONE*.001
	g.sounds.play("glass_sun",-21.,pitch*.8)

func _process(dt):
	if not live:return
	elapsed+=dt
	var voice=0.
	if elapsed<talking:
		voice=clampf(.65+.38*sin(elapsed*26.*pitch)+.32*sin(elapsed*15.),.04,1.)
		pulse-=dt
		if pulse<0. and part<3:
			g.sounds.play("plucked",-30.-part*1.2,pitch*[1.,1.26,1.12][part])
			part+=1
			pulse=.142
	var gesture=sin(PI*clampf(elapsed/1.38,0.,1.))
	if mode=="rain":
		music_delay-=dt
		var interval=Rain.TEMPO[Rain.speed(g)]
		if music_delay<=0. and beat_index<8:
			beat_index+=1
			music_delay+=interval
			if beat_index<8 and answer.notes[beat_index]>=0:
				g.bay.rain.audio.tap(answer.track,answer.notes[beat_index])
		if beat_index in range(8) and answer.notes[beat_index]>=0:
			gesture=sin(PI*clampf(music_delay/interval,0.,1.))
		queue_redraw()
	if mode=="jam":
		play_bar(dt)
		gesture=absf(sin(bar_t*PI/INTERVAL)) if held else .0
	if is_instance_valid(prop) and prop is Node3D:
		var w=smoothstep(.25,1.05,elapsed)
		if kind=="return_food":w=1.-w
		gesture=smoothstep(.0,.42,elapsed)*(1.-smoothstep(1.29,1.68,elapsed))
		var scale_k=maxf(.001,smoothstep(0.,.28,elapsed)*(1.-smoothstep(1.34,1.61,elapsed)))
		prop.scale=Vector3.ONE*scale_k
		var h=.145 if kind=="gift" else .177
		var catch_y=.80-.2*(1.-lens.actor.scale.x)
		var center=lens.farmer.lerp(lens.partner,.5)
		var rise=lerpf(.82,catch_y,w)+.051*sin(PI*w)+h*scale_k
		prop.position=center+lens.right*lerpf(-.46,.49 if i==9 else .42,w)+Vector3.UP*rise+lens.front*lerpf(.26,.03,w)
		prop.rotation=Vector3(0,lens.yaw-.17+.22*w,-.096*sin(TAU*w))
		if elapsed>=1.61:_remove()
	lens.tick(dt,mood,voice,gesture)
	if is_instance_valid(sheet):sheet.pose_card(dt)
	if mode=="preview":
		var actor=lens.actor
		var weight=smoothstep(.0,.32,elapsed)*(1.-smoothstep(1.35,1.86,elapsed))
		actor.rotation.y+=weight*.68
		Signals.pose(actor,audition,elapsed)
	companion.update(self)
	if mode=="flower" and elapsed<1.4:
		var friend_actor=lens.actor
		var tilt=sin(PI*elapsed/1.4)
		var rig=friend_actor.rig
		rig.set_bone_pose_rotation(friend_actor.head,rig.get_bone_pose_rotation(friend_actor.head)*Quaternion.from_euler(Vector3(.23,.15,-.08)*tilt))
	if kind in ["gift","dawn","pancake","return_food"] and is_instance_valid(prop) and prop is Node3D:
		var returned=kind=="return_food"
		var passing=smoothstep(.36,1.01,elapsed)
		var actor=lens.actor
		var palm=actor.rig.global_transform*actor.rig.get_bone_global_pose(actor.arms[0][2]).origin
		var hands=Vector3.ZERO
		for arm in g.arms:hands+=g.pilot.global_transform*g.pilot.get_bone_global_pose(arm[2]).origin*.5
		var pos=hands.lerp(palm,1.-passing if returned else passing)
		var sz=prop.scale.x
		prop.position=pos+Vector3.UP*((.15 if kind=="gift" else .11)*sz+.042*sin(PI*passing))+lens.front*.026
		if returned:prop.scale=Vector3.ONE*sz*.76
	if elapsed<2.2 or mode=="jam":queue_redraw()

func _heart(x,y,r,c):
	if r<.9:return
	_dot(x-r*.38,y-r*.19,r*.5,c)
	_dot(x+r*.38,y-r*.19,r*.5,c)
	_shape([x-r*.815,y+r*.05,x,y-r*.18,x+r*.815,y+r*.05,x,y+r*.93],c)

func _draw():
	if not live:return
	companion.paint(self)
	if zones.has("delivery"):
		_card(809,29,262,63,Color("ffda87"),29,PALE,2)
		_text(814,60,252,"说起今天那一单  ›",21,INK,true,true)
	if mode=="first" and zones.has("rolls"):
		var top=zones.rolls.position.y
		var n=PierBread.left(g)
		_card(36,top,262,62,Color("ffda87"),28,PALE,2)
		_card(54,top+17,43,29,Color("b35617"),14)
		for j in 3:_stroke(62+j*10,top+23,68+j*10,top+32,4,Color("ffe6a0"))
		_text(101,top+31,188,"热面包  ·  %d 金 ›"%PierBread.PRICE if n else "今日售完",22,INK,true,true)
	if mode=="first" and zones.has("signal"):
		var r=zones.signal
		var y=r.position.y
		_card(36,y,262,62,Color("ddf1db"),28,PALE,2)
		_card(56,y+25,26,17,Color("25695c"),6)
		draw_arc(Vector2(82,y+32),6.,-PI*.5,PI*.5,10,Color("25695c"),3.,true)
		for n in 2:_stroke(63+n*10,y+20,66+n*10,y+13,2.7,Color("25695c"))
		_text(91,y+31,193,"咱们的暗号  ›",22,INK,true,true)
	if zones.has("dawn"):
		_card(36,259,262,62,Color("ffda87"),28,PALE,2)
		_text(40,290,254,"递上早饭篮  ›",23,INK,true,true)
	if zones.has("flower") or zones.has("cloth"):
		var picking=zones.has("cloth")
		var y=142 if picking else zones.flower.position.y+31
		var tint=cloth if picking else Ribbon.active(N.friend(g,i),g.day)
		_card(36,y-31,262,62,Color("fff1cb"),28,PALE,2)
		for j in 6:
			var a=j*PI/3
			_dot(70+11*cos(a),y+11*sin(a),8,Color(Ribbon.DYE[tint]))
		_dot(70,y,7,Color("ffca42"))
		_text(91,y,194,Ribbon.LABEL[tint]+"包布" if picking else "聊聊那朵花  ›",23,INK,true,true)
	if zones.has("paper_post"):
		var slip=zones.paper_post
		_card(36,slip.position.y,262,62,Color("ffda87"),28,PALE,2)
		_text(40,slip.position.y+31,254,"东桥的纸船   ›",23,INK,true,true)
	var actor=N.name_of(i)
	var title=g.bay.name_of(g.bay.active)
	var green=Color("1b6756")
	var dark=Color("133f3bdc")
	_card(36,31,270,58,dark,29)
	if g.clock>=18.:
		_dot(65,60,15,COIN)
		_dot(71,55,13,Color("234d46"))
		_spark(75,54)
	elif g.day%5==4:
		_dot(61,55,8,PALE)
		_dot(69,51,10,PALE)
		_dot(76,56,7,PALE)
		for j in 3:_stroke(61+j*7,67,59+j*7,72,2.6,Color("99d7ee"))
	else:
		_dot(67,60,9,COIN)
		for j in 8:
			var a=Vector2.from_angle(j*PI*.25)
			_stroke(67+a.x*14,60+a.y*14,67+a.x*17,60+a.y*17,2.6,COIN)
	_text(96,60,194,"%s    %02d:%02d"%[title,int(g.clock),int(g.clock*60)%60],21,PALE,true)
	_card(1093,29,150,63,dark if pressed!="leave" else green,32,Color("ffffff60"),2)
	_text(1103,60,130,"告别    ×",23,PALE,true)
	if zones.has("back") and zones.back.position.y<100:
		_card(937,29,143,63,dark if pressed!="back" else green,32,Color("ffffff60"),2)
		_text(943,60,130,"返回",23,PALE,true)
	var k=clampf(elapsed/1.84,0.,1.)
	if k<1. and (love_gain or mood=="happy" or mood=="receive" or mood=="think"):
		var pos=lens.focus()
		var x=clampf(pos.x+191.+sin(k*TAU)*6.,765.,1060.)
		var y=clampf(pos.y+93.,117.,223.)-k*60.
		var s=smoothstep(0.,.16,k)*(1.-smoothstep(.69,1.,k))
		if mood=="think":
			_dot(x,y,23.,Color("fffbe9",s))
			_text(x-23,y,46,"?",32,Color(color,s),true,true)
		else:
			_heart(x,y,20.*s+.01,Color("fff5df",s))
			_heart(x,y,16.*s+.01,Color("f45e59",s))
			if s>.5:
				_spark(x+23,y-13)
				_spark(x-20,y+11)
	if mode=="woodcut":_card(31,184,240,156,PALE,6)
	var y0=508
	_card(83,y0+10,1114,262,Color("10251e4c"),46)
	_card(83,y0,1114,262,Color("fff6df"),46,Color("fffdf4"),5)
	_card(94,y0+10,1092,241,Color.TRANSPARENT,38,Color("ead9b1"),2)
	_card(119,479,244,65,Color("6c402632"),31)
	_card(119,474,244,64,color,31,Color("fff6df"),4)
	_text(133,505,101,actor,30,PALE,true,true)
	_card(237,487,112,38,Color("361c213d"),20)
	_heart(259,505,11.,Color("ffccb3"))
	_text(274,506,65,"%d / 10"%N.friend(g,i).love,19,PALE,true,true)
	if note!="":
		var tw=clampf(FONT.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+48,170.,761.)
		_card(1154-tw,486,tw,48,Color("ffebb7") if love_gain else Color("e6edce"),24,Color("fff7df"),3)
		_text(1176-tw,509,tw-44,note,21,Color("815123") if love_gain else Color("415e45"),true)
	_leaf(1151,616,-.95,29.,Color("b5cc8e"))
	_leaf(1151,616,-2.07,20.,Color("7dae7a"))
	_stroke(1146,626,1153,612,2.,Color("648f5b"))
	var start_y=594.-(rows.size()-1)*21.
	if mode=="rain":
		_text(133,559,1036,phrase,24,INK,false,true)
		for j in 8:
			var n=answer.notes[j]
			var x=136+j*126
			var fill=COIN if beat_index==j else (Color(Rain.COLORS[answer.track]).lightened(.43) if n>=0 else Color("eedfc5"))
			_card(x,586,114,51,fill,18)
			_text(x,611,114,Rain.PITCH[n] if n>=0 else "·",24,INK,true,true)
	elif mode=="jam":
		if held:_text(133,565,579,"听完五声    ·    金色一格松手",24,INK,false,true)
		else:_text(133,565,1014,phrase,24,INK,false,true)
		staff()
	else:
		for n in rows.size():_text(133,start_y+42*n,1036,rows[n],px,INK,false,true)
	draw_dashed_line(Vector2(128,649),Vector2(1152,649),Color("ddbf8b"),1.75,6.)
	for j in actions.size():
		var key=actions[j][0]
		var r=zones[key]
		var down=key==pressed
		var x=r.position.x
		var y=r.position.y+(4 if down else 0)
		var w=r.size.x
		var chosen=j==0 or (j==1 and actions[0][0] in ["a","w0"])
		var bg=green if chosen else Color("f3e4c3")
		var ink=PALE if chosen else INK
		_card(x,671,w,69,Color("154c42") if chosen else Color("d8bc88"),30)
		_card(x,y,w,69,bg.lightened(.12) if down else bg,30)
		_text(x+14,y+34,w-28,"保持按住" if key=="hold" and held else actions[j][1],24,ink,true,true)
