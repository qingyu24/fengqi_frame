extends Control
## Tide Post. The draw is a single transaction, never tied to animation frames.
signal closed
var game
const CARDS=preload("res://town.gd").CARDS
const PRINTS=preload("res://tide.png")
const FONT=preload("res://NotoFarm.ttf")
const PRICE=[4,8,16]
const BONUS=[1,3,8]
const GOLD=Color("ffce73")
const BUTTER=Color("ffefb4")
const PAPER=Color("fff4da")
const INK=Color("203e3d")
const BAY=Color("154944")
const SAGE=Color("a7ccc2")
const SOFT=Color("58746b")
const SEAL=Color("ad4129")
const TEAL=Color("12685e")
const DEEP=Color("0c3135")
const RANK=[Color("e7b489"),Color("bce5ff"),Color("ffda65")]
var deck:Dictionary
var rng=RandomNumberGenerator.new()
var page="shelf"
var return_to="shelf"
var focus_card=0
var book_page=0
var clock=0.
var elapsed=0.
var result_time=0.
var message=""
var toast_time=0.
var zones={}
var down=""
var hot=""
var tap=Vector2.ZERO
var held=0.
var reverse=false
var flip_t=1.
var sound_mark=0
var confirm=false
var small_fx=false
var sealed=false
var view_size=Vector2(1280,800)
var repaint_time=0.
var paper_bg=Control.new()

func _ready():
	size=view_size
	position=Vector2.ZERO
	mouse_filter=Control.MOUSE_FILTER_STOP
	process_mode=Node.PROCESS_MODE_ALWAYS
	# The repeating wave paper is static. Cache its draw commands separately.
	paper_bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	paper_bg.size=size
	paper_bg.show_behind_parent=true
	paper_bg.draw.connect(_paper_draw)
	add_child(paper_bg)
	rng.randomize()
	if not game.story.get("deck") is Dictionary:game.story.deck={}
	deck=game.story.deck
	deck.merge({"ink":0,"counts":[0,0,0,0,0,0],"silver":0,"gold":0,"draws":0,"history":[],"pending":[],"quiet":false,"frame":false})
	small_fx=bool(deck.quiet)
	if not deck.pending.is_empty():
		# Interruption before acknowledgement resumes the saved deal.
		page="result"
		result_time=2.
		sound_mark=2

func _commit(old):
	if game.save_game():return true
	game.story.deck=old[0]
	deck=game.story.deck
	game.story.stamps=old[1]
	small_fx=bool(deck.quiet)
	_toast("保存失败，本次操作已撤销")
	return false

func _before():
	return [deck.duplicate(true),int(game.story.stamps)]

func _filled():
	var num=0
	for n in deck.counts:
		if n>0:num+=1
	return num

func _rates():
	if deck.gold>=19:return [0,0,100]
	if deck.silver>=4:return [0,95,5]
	return [70,25,5]

func _per_card(i):
	if i>=4 and ((deck.counts[4]>0)!=(deck.counts[5]>0)):
		return float(_rates()[2]) if deck.counts[i]==0 else 0.
	return _rates()[i/2]*.5

func _pick():
	var x=rng.randi_range(0,999)
	var odds=_rates()
	var rank=2 if x<odds[2]*10 else (1 if x<(odds[1]+odds[2])*10 else 0)
	var slot=2*rank+rng.randi_range(0,1)
	if rank==2 and deck.counts[slot]>0 and deck.counts[9-slot]==0:
		slot=9-slot
	return slot

func _obtain(i):
	deck.counts[i]=int(deck.counts[i])+1
	deck.frame=_filled()==6

func _send(n):
	if not n in [1,5] or not deck.pending.is_empty():return
	if game.story.stamps<n:
		_toast("邮票不足，去田里收获或完成委托吧")
		return
	var old=_before()
	game.story.stamps=int(game.story.stamps)-n
	for j in n:
		var i=_pick()
		var rank=i/2
		var fresh=deck.counts[i]==0
		var reward=1 if fresh else 1+BONUS[rank]
		var record=[i,fresh,reward,int(deck.draws)+1]
		deck.silver=int(deck.silver)+1 if rank==0 else 0
		deck.gold=int(deck.gold)+1 if rank!=2 else 0
		deck.draws=int(deck.draws)+1
		deck.ink=int(deck.ink)+reward
		_obtain(i)
		deck.pending.append(record)
		deck.history.push_front(record)
		if deck.history.size()>30:deck.history.pop_back()
	if _commit(old):
		result_time=1.48 if small_fx else 0.
		sound_mark=0
		_open("result")

func _trade(i):
	if i<0 or i>=6 or deck.counts[i]!=0 or not deck.pending.is_empty():return
	var cost=PRICE[i/2]
	if deck.ink<cost:
		_toast("还差 %d 点印泥"%(cost-int(deck.ink)))
		return
	if not confirm:
		confirm=true
		return
	confirm=false
	var old=_before()
	deck.ink=int(deck.ink)-cost
	_obtain(i)
	if _commit(old):
		game.sounds.play("coin")
		_toast("已点亮「%s」"%CARDS[i][4] if not deck.frame else "全册集齐，独立相框已点亮")

func _accept():
	if deck.pending.is_empty():return
	var old=_before()
	deck.pending=[]
	if _commit(old):
		_open("shelf")
		_toast("六枚潮印已集齐，独立相框已点亮" if deck.frame else "已收入纪念册")

func _toast(s):
	message=s
	toast_time=2.25
	queue_redraw()

func _open(to):
	page=to
	confirm=false
	down=""
	hot=""
	elapsed=0.
	reverse=false
	flip_t=1.
	toast_time=0.
	zones.clear()
	queue_redraw()

func _finish():
	if sealed:return
	sealed=true
	closed.emit()

func _action(key):
	if key.begins_with("result"):
		focus_card=int(deck.pending[int(key.substr(6))][0])
		return_to="result"
		_open("detail")
		return
	if key.begins_with("card"):
		focus_card=int(key.substr(4))
		return_to=page
		_open("detail")
		return
	match key:
		"rules":_open("rules")
		"records":
			book_page=0
			_open("records")
		"quiet":
			var old=_before()
			deck.quiet=not small_fx
			if _commit(old):small_fx=bool(deck.quiet)
		"back":
			match page:
				"shelf":_finish()
				"detail":_open(return_to)
				"result":
					if result_time<1.8:_action("skip")
					else:_accept()
				_:_open("shelf")
		"one":_send(1)
		"five":_send(5)
		"collect":_accept()
		"skip":
			if result_time>=.2:
				result_time=1.85
				sound_mark=2
		"trade":_trade(focus_card)
		"cancel":confirm=false
		"older":book_page=mini(book_page+1,(deck.history.size()-1)/10)
		"newer":book_page=maxi(0,book_page-1)
		"flip":
			if flip_t>=1.:
				flip_t=1. if small_fx else 0.
				reverse=not reverse
				confirm=false
				game.sounds.play("seed",-23.,1.23)
	queue_redraw()

func _hit(pos):
	for key in zones:
		if zones[key].has_point(pos):return key
	return ""

func _input(event):
	if not is_visible_in_tree() or sealed:return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_action("back")

func _gui_input(event):
	if sealed:return
	if event is InputEventMouseMotion:
		hot=_hit(event.position)
		mouse_default_cursor_shape=Control.CURSOR_ARROW if hot.is_empty() else Control.CURSOR_POINTING_HAND
		if down=="skip" and absf(event.position.x-tap.x)>118 and result_time>=.2:
			result_time=maxf(.35,result_time)
		queue_redraw()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		hot=_hit(event.position)
		if event.pressed:
			tap=event.position
			down=hot
			held=0.
		else:
			var key=down
			down=""
			if hot==key and key!="":_action(key)
		queue_redraw()

func _process(delta):
	clock+=delta
	elapsed+=delta
	if down!="":
		held+=delta
		if held>.46 and (down.begins_with("card") or down.begins_with("result")) and down==hot:
			_action(down)
			down=""
	if flip_t<1.:
		flip_t=minf(1.,flip_t+delta*3.2)
		queue_redraw()
	if toast_time>0.:
		toast_time-=delta
		if toast_time<=0.:queue_redraw()
	if page=="result" and not deck.pending.is_empty():
		result_time+=delta
		if result_time>.67 and sound_mark==0:
			sound_mark=1
			var best=0
			for item in deck.pending:best=maxi(best,int(item[0])/2)
			game.sounds.play(["hoe","ding","coin"][best],-14.,1.16)
			if best<2:sound_mark=2
		elif result_time>.868 and sound_mark==1:
			sound_mark=2
			game.sounds.play("ding",-11.,1.49)
	var active_fx=flip_t<1. or (page=="result" and result_time<2.25)
	var animated=page=="result" or page=="detail" or (page=="shelf" and (deck.counts[4]>0 or deck.counts[5]>0 or hot.begins_with("card")))
	repaint_time-=delta
	if active_fx or elapsed<.55 or (animated and not small_fx and repaint_time<=0.):
		repaint_time=.033
		queue_redraw()

func _txt(x,y,s,sz,col,center=false,strong=false):
	var pt=Vector2(roundf(x),roundf(y))
	if center:pt.x-=roundf(FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*.5)
	if strong:draw_string_outline(FONT,pt,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,1,col)
	draw_string(FONT,pt,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

func _box(x,y,w,h,r,c,stroke=Color.TRANSPARENT):
	var s=StyleBoxFlat.new()
	s.bg_color=c
	s.set_corner_radius_all(r)
	if stroke.a>0.:
		s.border_color=stroke
		s.set_border_width_all(1)
	draw_style_box(s,Rect2(x,y,w,h))

func _line(x,y,x1,y1,col,w=1.):
	draw_line(Vector2(x,y),Vector2(x1,y1),col,w,true)

func _star(x,y,r,c):
	var p=PackedVector2Array()
	for i in 8:p.append(Vector2(x,y)+Vector2.UP.rotated(i*PI/4.)*r*(1. if i%2==0 else .34))
	draw_colored_polygon(p,c)

func _disc(x,y,r,col):
	draw_circle(Vector2(x,y),r,col,true,-1,true)

func _ring(x,y,r,col,w=1.):
	draw_arc(Vector2(x,y),r,0,TAU,64,col,w,true)

func _button(key,x,y,w,h,label,c,ink,sz=21,on=true):
	if on:zones[key]=Rect2(x,y,w,h)
	var fill=c
	if on and key==hot:fill=c.lightened(.105)
	if on and down==key:y+=2
	if not on:
		fill=Color("d7cfb9")
		ink=Color("817b68")
	_box(x,y+3,w,h,h/2,Color("07202138"))
	_box(x,y,w,h,h/2,fill)
	_txt(x+w*.5,y+h*.5+sz*.37,label,sz,ink,true,true)

func _postmark(x,y,r,c):
	_ring(x,y,r,c,1.85)
	_ring(x,y,r*.84,c)
	_star(x,y-r*.29,r*.226,c)
	for j in 3:
		var pts=PackedVector2Array()
		for i in 23:
			pts.append(Vector2(x+(i-11)*.058*r,y+r*(.082+j*.165+sin(i*.526)*.062)))
		draw_polyline(pts,c,1.87,true)

func _page(x,y,w,h):
	_box(x+4,y+8,w,h,20,Color("04131682"))
	_box(x,y,w,h,20,PAPER)
	_box(x+8,y+8,w-16,h-16,15,Color.TRANSPARENT,Color("cba967a6"))
	for i in 12:
		_disc(x+34+(w-68)/11.*i,y,4,DEEP)
		_disc(x+34+(w-68)/11.*i,y+h,4,DEEP)

func _paper_draw():
	paper_bg.draw_rect(Rect2(0,0,1280,800),DEEP)
	for j in 20:
		for i in range(-1,14):
			var x=i*101+(j%2)*50.5
			var y=23+j*45
			for r in [41,48]:
				paper_bg.draw_arc(Vector2(x,y),r,PI,2.*PI,25,Color("7dbfa712"),1.3,true)
	for j in 8:
		var points=PackedVector2Array()
		for k in 66:
			var x=k*20.
			var y=762.-j*8.+23.*sin(x*.008+j*.12)+sin(.004*x)*35.
			points.append(Vector2(x,y))
		paper_bg.draw_polyline(points,Color("efbe6039"),1.4,true)

func _backdrop():
	for i in 43:
		var p=1. if small_fx else .73+.27*sin(clock*1.85+i*.89)
		_star(44+fmod(i*293.7,1193.),55+fmod(i*143.43,694.),(2.6+i%4)*p,Color("ffe6a654"))
	_box(16,16,1248,768,27,Color.TRANSPARENT,Color("ebc47681"))
	_box(22,22,1236,756,23,Color.TRANSPARENT,Color("c6d6cd33"))

func _top(title,sub,can_return=true):
	_postmark(79,67,27,GOLD)
	_txt(122,80,title,35,PAPER,false,true)
	_txt(340,76,sub,18,SAGE)
	_line(54,108,1226,108,Color("d1be8866"))
	if can_return:_button("back",1087,39,136,53,"收起" if page=="shelf" else "返回",Color("25605b"),PAPER,19)

func _art(i,p:Vector2,w:float,shine=0.,tint=Color.WHITE):
	var h=w*1.494
	var cell=Vector2(PRINTS.get_width()/3.,PRINTS.get_height()/2.)
	var frame=Rect2(Vector2(i%3,i/3)*cell+Vector2(3,4),cell-Vector2(6,8))
	var q=p-Vector2(w,h)*.5
	_box(q.x,q.y+5.,w,h,9.,Color("0818189c"))
	draw_texture_rect_region(PRINTS,Rect2(q,Vector2(w,h)),frame,tint)
	if shine>0.:
		var s=fmod(shine,1.)
		var pos=clampf(s*1.36-.18,0.,1.)
		var a=sin(s*PI)
		_box(q.x+2,q.y+2,w-4,h-4,9.,Color.TRANSPARENT,Color(1.,.91,.54,a*.93))
		for k in 5:
			var sx=q.x+w*pos+(k-2)*w*.036
			var c=Color(1.,.96,.72,a*(.21-.045*abs(k-2)))
			var left=clampf(1.-(q.x+w-sx)/(.35*w),.0,1.)
			var right=clampf(1.-(q.x-sx)/(.35*w),.0,1.)
			if sx>=q.x+w or sx+w*.35<=q.x:continue
			_line(clampf(sx,q.x,q.x+w),q.y+h*right,clampf(sx+w*.35,q.x,q.x+w),q.y+h*left,c,maxf(1.,w*.04))
		_star(p.x-w*.32,p.y-h*.38,a*w*.049,BUTTER)
		_star(p.x+w*.416,p.y+h*.31,a*w*.042,BUTTER)

func _label_stamp(x,y):
	_box(x-21,y-16,42,32,4,Color("e99560"),SEAL)
	_box(x-17,y-12,34,24,2,Color("fff1c8"))
	_line(x-16,y-10,x,y+2,SEAL,2.)
	_line(x,y+2,x+16,y-10,SEAL,2.)
	_disc(x,y+2,5,SEAL)
	_star(x,y+2,3,GOLD)

func _balance(x,y):
	_label_stamp(x+20,y)
	_txt(x+56,y-4,"邮票",17,SOFT)
	_txt(x+56,y+26,str(int(game.story.stamps)),26,INK,false,true)
	_line(x+158,y-18,x+158,y+21,Color("c7bda2"))
	_disc(x+212,y,21,SEAL)
	_ring(x+212,y,16,Color("f8aa63"),2)
	_star(x+212,y,11,GOLD)
	_txt(x+244,y-4,"印泥",17,SOFT)
	_txt(x+244,y+26,str(int(deck.ink)),26,INK,false,true)

func _meter(x,y,label,now,threshold,accent):
	_txt(x,y,label,17,INK)
	_txt(x+307,y,"%d / %d"%[int(now),threshold],17,SOFT)
	_box(x,y+12,359,7,3,Color("e5d9bd"))
	if now>0:_box(x,y+12,359.*now/threshold,7,3,accent)
	if now==threshold-1:_star(x+283,y-6,8,accent)

func _shelf():
	_top("潮印邮局","第 01 册    ·    风栖湾纪念邮片")
	_button("records",802,39,125,53,"收件簿",Color("25524e"),PAPER,19)
	_button("rules",943,39,125,53,"规则",Color("25524e"),PAPER,19)
	var amount=_filled()
	_txt(67,151,"已收藏  %d / 6"%amount,22,BUTTER,false,true)
	_txt(284,150,"点击邮片查看背面与兑换" if amount<6 else "印记团圆 · 独立相框已点亮",18,SAGE)
	for i in 6:
		var x=168+(i%3)*228
		var y=288+(i/3)*293
		var key="card"+str(i)
		var hl=hot==key
		var seen=deck.counts[i]>0
		zones[key]=Rect2(x-104,y-124,208,280)
		var show_glint=hl or (seen and i>=4)
		var size_x=147. if not hl else 154.
		var tint=Color.WHITE if seen or hl else Color("c2d6cf")
		_art(i,Vector2(x,y),size_x,fmod(clock*.79,1.) if show_glint and not small_fx else 0.,tint)
		if seen:
			_box(x+28,y-104,51,29,14,Color("db5831"))
			_txt(x+53,y-83,"×%d"%int(deck.counts[i]),16,PAPER,true,true)
		_txt(x,y+139,CARDS[i][0],21,PAPER,true,true)
		_txt(x,y+162,CARDS[i][1]+"  ·  "+_percent(_per_card(i)),16,RANK[i/2],true)
	_page(763,137,455,597)
	_balance(810,197)
	_line(808,245,1171,245,Color("cebc94"))
	_txt(808,286,"下一封的概率",23,INK,false,true)
	var rates=_rates()
	for i in 3:
		var x=806+i*127
		_box(x,307,111,75,11,[Color("f1d7b6"),Color("d5e6ec"),Color("ffdc84")][i])
		_txt(x+56,334,["纸印","银印","金印"][i],17,INK,true)
		_txt(x+56,365,str(rates[i])+"%",22,INK,true,true)
	_meter(810,424,"连续未获银印或金印",deck.silver,5,Color("6697aa"))
	_meter(810,491,"连续未获金印",deck.gold,20,Color("d9872c"))
	_txt(991,560,"每封消耗 1 枚邮票，至少获得 1 点印泥",17,SOFT,true)
	_button("one",803,586,172,68,"寄一封",Color("e6d0a2"),INK,22,game.story.stamps>=1)
	_button("five",993,586,184,68,"寄五封",TEAL,PAPER,22,game.story.stamps>=5)
	_txt(989,699,"收获作物可得邮票，每天最多一枚。",16,SOFT,true)

func _percent(value):
	return str(int(value))+"%" if int(value)==value else "%.1f%%"%value

func _detail():
	var i=focus_card
	var rank=i/2
	_top("邮片细览","第 %02d 号    ·    %s"%[i+1,CARDS[i][1]])
	var mid=Vector2(320,428)
	var full=371.
	var shown=reverse if flip_t>=.5 else not reverse
	var k=maxf(.018,absf(cos(flip_t*PI)))
	draw_set_transform(mid,0,Vector2(k,1.))
	if shown:
		_page(-185,-277,370,554)
		_txt(0,-201,"风 栖 湾  ·  邮 简",23,SEAL,true,true)
		_postmark(97,-111,46,Color("b95e4291"))
		_line(-146,-33,146,-33,Color("dfce9f"))
		for line in 3:
			_line(-146,43+line*54,146,43+line*54,Color("ded0af"))
			_txt(-135,27+54*line,CARDS[i][3].substr(line*11,11),23,INK)
		_txt(65,211,"第 %02d 号"%(i+1),18,SOFT)
	else:
		_art(i,Vector2.ZERO,full,fmod(clock*.35,1.) if rank==2 and not small_fx else 0.)
	draw_set_transform(Vector2.ZERO)
	zones["flip"]=Rect2(125,139,390,575)
	_txt(320,750,"轻点查看正面" if reverse else "轻点查看背面",18,BUTTER,true)
	_page(576,151,584,552)
	_txt(618,221,CARDS[i][0],35,INK,false,true)
	_postmark(1081,225,46,Color("b9482dbf"))
	_txt(618,270,CARDS[i][1]+"     /     "+("已藏 %d 枚"%int(deck.counts[i]) if deck.counts[i]>0 else "尚未收录"),21,SOFT)
	_line(618,307,1117,307,Color("d7c292"))
	_txt(618,358,"收藏实物",19,SOFT)
	_txt(758,358,CARDS[i][4],23,INK,false,true)
	_txt(618,413,"基础概率",19,SOFT)
	_txt(758,413,CARDS[i][2],22,INK)
	_txt(618,468,"下封概率",19,SOFT)
	_txt(758,468,_percent(_per_card(i)),22,INK)
	if deck.counts[i]==0:
		_txt(618,530,"持有 %d 点印泥     ·     不消耗邮票"%int(deck.ink),19,SEAL)
		if confirm:
			_button("cancel",618,573,124,73,"取消",Color("e8d2a9"),INK)
			_button("trade",755,573,359,73,"确认使用 %d 点印泥"%PRICE[rank],TEAL,PAPER)
		else:
			_button("trade",618,573,496,73,"兑换此张    ·    %d 印泥"%PRICE[rank],TEAL,PAPER,22,deck.ink>=PRICE[rank] and deck.pending.is_empty())
			if not deck.pending.is_empty():_txt(863,676,"先把新邮片放入相册",16,SOFT,true)
	else:
		_box(618,547,495,88,15,Color("e9dfbd"))
		_star(653,591,14,Color("b97a2e"))
		_txt(686,600,"已点亮   "+CARDS[i][4],22,TEAL,false,true)

func _rules():
	_top("收集规则","常驻纪念册    ·    无需付费")
	_page(68,149,1143,573)
	_txt(110,209,"保底与重复",25,INK,false,true)
	_txt(682,209,"指定收藏",25,INK,false,true)
	_line(639,182,639,614,Color("cfb990"))
	var left=[
		"每封使用 1 枚邮票。五封逐张计算。",
		"纸印 70%   ／   银印 25%   ／   金印 5%",
		"连续四封均为纸印，下一封银 95%、金 5%。",
		"连续十九封没有金印，下一封必为金印。",
		"金印保底优先。银重置银计数，金重置两项。",
		"同印级内等概率。若只持有一张金印，",
		"下次获得金印必为另一张。"
	]
	var right=[
		"每封获得 1 点印泥。重复另加印泥。",
		"纸印 +1     银印 +3     金印 +8",
		"点进未收录的邮片可用印泥指定兑换。",
		"纸印 4       银印 8       金印 16",
		"兑换不改保底，已拥有的图案不可再兑换。",
		"集齐六张可点亮独立相框。",
		"邮片不影响剧情、战斗、收入或关系。"
	]
	for j in 7:
		_txt(110,264+j*47,left[j],19,INK if j!=1 else SEAL)
		_txt(682,264+j*47,right[j],19,INK if j not in [1,3] else SEAL)
	_line(109,595,1170,595,Color("cfb990"))
	_txt(110,661,"寄信结果先存档再展示，中途退出后可继续查看。",19,SOFT)
	_button("quiet",916,620,254,60,"低动态    "+("开" if small_fx else "关"),TEAL,PAPER,20)

func _records():
	_top("收件簿","最近 30 封    ·    共寄出 %d 封"%int(deck.draws))
	_page(68,145,1144,591)
	for i in 10:
		var n=i+book_page*10
		if n>=deck.history.size():break
		var entry=deck.history[n]
		var slot=int(entry[0])
		var y=203+i*43
		_txt(126,y,"第 %02d 封"%int(entry[3]),19,SOFT)
		_txt(332,y,CARDS[slot][0],20,INK,false,true)
		_txt(605,y,CARDS[slot][1],19,[Color("77503c"),Color("346580"),Color("ab601d")][slot/2])
		_txt(799,y,"首次" if entry[1] else "重复",19,TEAL if entry[1] else SOFT)
		_txt(1013,y,"印泥 +%d"%int(entry[2]),19,SEAL)
		_line(115,y+12,1160,y+12,Color("dac89a90"))
	if deck.history.is_empty():
		_postmark(640,303,62,Color("b96838aa"))
		_txt(640,437,"还没寄过信，去农场收获你的第一枚邮票吧。",22,SOFT,true)
	_button("newer",398,638,152,60,"上一页",TEAL,PAPER,20,book_page>0)
	_button("older",732,638,152,60,"下一页",TEAL,PAPER,20,deck.history.size()>(book_page+1)*10)
	_txt(640,676,"%d / %d"%[book_page+1,maxi(1,(deck.history.size()+9)/10)],20,INK,true,true)

func _envelope(t):
	var opening=smoothstep(.16,.63,t)
	var p=Vector2(640,407+smoothstep(.93,1.25,t)*590)
	draw_set_transform(p,cos(t*8.)*.025,Vector2.ONE)
	_box(-224,-128,448,256,12,Color("dfc18c"))
	var lid=PackedVector2Array([Vector2(-218,-127),Vector2(218,-127),Vector2(0,35.-315.*opening)])
	if opening>.48:draw_colored_polygon(lid,Color("deb375"))
	var rise=smoothstep(.4,.925,t)
	_box(-114,-104-rise*177,228,220,9,PAPER)
	_box(-104,-94-rise*177,208,198,7,Color.TRANSPARENT,Color("cca969"))
	if t>.54:
		var strike=1.+.75*(1.-smoothstep(.54,.67,t))
		_postmark(0,-19-rise*177,52*strike,Color("a3452b"))
	for side in [-1,1]:
		draw_colored_polygon(PackedVector2Array([Vector2(side*224,-125),Vector2(0,13),Vector2(side*224,119)]),Color("f6e4bf"))
	draw_colored_polygon(PackedVector2Array([Vector2(-222,123),Vector2(0,-11),Vector2(222,123)]),Color("ffeac1"))
	if opening<=.48:
		draw_colored_polygon(lid,PAPER)
		_disc(0,19-307.*opening,43,SEAL)
		_postmark(0,19-307.*opening,34,GOLD)
	for i in 20:_line(-204+i*21,-101,-194+i*21,-101,Color("b17e4a"),2.)
	_box(-217,110,434,15,3,Color("ffeac1"))
	draw_set_transform(Vector2.ZERO)

func _result():
	if deck.pending.is_empty():return
	var t=result_time
	var size_n=deck.pending.size()
	var total=0
	var firsts=0
	var rank=0
	for a in deck.pending:
		total+=int(a[2])
		if a[1]:firsts+=1
		rank=maxi(rank,int(a[0])/2)
	var c:Color=RANK[rank]
	if t<1.8 and not small_fx:
		for j in 32:
			var v=Vector2.UP.rotated(j*TAU/32.)
			var rad=110.+245.*smoothstep(.68,1.68,t)
			draw_line(Vector2(640,408)+v*rad,Vector2(640,408)+v*(rad+103.*sin(PI*t/1.8)),Color(c,.28),1.7,true)
		if t<1.21:_envelope(t)
		if t>=.2:
			zones["skip"]=Rect2(0,0,1280,800)
			_txt(640,731,"轻点跳过",19,BUTTER,true)
	if t<.78:return
	var fade=smoothstep(.74,1.22,t)
	if small_fx:fade=smoothstep(1.48,1.8,t)
	_txt(640,98,"寄来的潮印",35,Color(PAPER,fade),true,true)
	_txt(640,142,"新图案 %d      ·      印泥 +%d"%[firsts,total],21,Color(c,fade),true)
	for j in size_n:
		var card=deck.pending[j]
		var i=int(card[0])
		var tone:Color=RANK[i/2]
		var x=640+(j-(size_n-1)*.5)*229.
		var w=284. if size_n==1 else 196.
		var y=382. if size_n==1 else 378.
		var ft=1. if small_fx else smoothstep(.77+j*.089,1.38+j*.089,t)
		if ft<=0.:continue
		var k=1. if small_fx else maxf(.045,absf(cos(ft*PI)))
		var pos=Vector2(lerpf(640.,x,ft),lerpf(307.,y,ft))
		if t>=1.8:
			if hot=="result"+str(j):pos.y-=7.
			zones["result"+str(j)]=Rect2(pos-Vector2(w*.5,w*.75),Vector2(w,1.5*w+55))
		draw_set_transform(pos,(j-2)*.058*(1.-ft),Vector2(k,1.)*(.67+.33*ft))
		if ft<=.5:
			_box(-w*.5,-w*.75,w,1.5*w,9.,Color("f8dfac"))
			_postmark(0,0,48,SEAL)
		else:
			var shimmer=0. if small_fx else fmod(maxf(0.,t-1.08-.09*j)*.69,1.)
			_art(i,Vector2.ZERO,w,shimmer,Color(1.,1.,1.,fade))
		draw_set_transform(Vector2.ZERO)
		if ft>.93:
			if card[1]:
				_box(x+w*.5-53,y-w*.75+12,61,32,15,SEAL)
				_txt(x+w*.5-22,y-w*.75+35,"新",18,PAPER,true,true)
			_txt(x,y+w*.75+38,CARDS[i][0],23,PAPER,true,true)
			_txt(x,y+w*.75+68,CARDS[i][1]+"    ·    印泥 +%d"%int(card[2]),17,tone,true)
	if t>=1.8:
		if size_n>1:_txt(640,640,"轻点邮片可查看背面",18,SAGE,true)
		_button("collect",485,694,310,62,"放入相册",GOLD,INK,23)

func _draw():
	zones.clear()
	_backdrop()
	match page:
		"shelf":_shelf()
		"detail":_detail()
		"rules":_rules()
		"records":_records()
		"result":_result()
	if toast_time>0.:
		_box(337,118,606,62,31,Color("8c3c26"))
		_txt(640,157,message,21,PAPER,true,true)
