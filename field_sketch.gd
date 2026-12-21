extends RefCounted
const O=preload("res://plot_orders.gd")
const Table=preload("res://hearth_table.gd")
const Art=preload("res://life_art.gd")
const COLORS=[Color("ffdfac"),Color("f7c3a3"),Color("f5c4cf"),Color("f8da88")]
var mode=0
var choice=0
var plan={}
var erasing=false
var drag=false
var tip=""
var previous=Vector2.ZERO
var before_drag={}
var undoing=false
var opened=false

func open(c,next):
	var g=c.game
	var i=O.current(g)
	choice=i if i>=0 else (O.last(g) if O.done(g) else (O.last(g)+1)%4)
	if next==1 and i<0:choice=(O.last(g)+1)%4 if O.done(g) else O.SEEDS.find(g.story.seed)
	mode=next
	undoing=false
	tip=""
	if mode==1 and not opened:
		opened=true
		for k in g.unfinished:
			var seed_id=g.unfinished[k]
			if g.field.get(k,[-2])[0]<0 and left(g,O.SEEDS.find(seed_id))>0:plan[k]=seed_id
		if not plan.is_empty():tip="接着上次的草图，留下了 %d 块空地"%plan.size()
	c.zones.clear()
	c.hot=null
	c.focus_cell=-1
	c.queue_redraw()

func clear_drag(c,rollback):
	if drag and rollback:plan=before_drag
	before_drag={}
	drag=false
	c.queue_redraw()

func left(g,i):
	return g.stock(O.SEEDS[i])-plan.values().count(O.SEEDS[i])

func cell_at(p):
	if not Rect2(101,207,602,373).has_point(p):return -1
	return clampi(floori((p.x-105)/84.),0,6)+7*clampi(floori((p.y-210)/73.),0,4)

func paint(c,at):
	var i=cell_at(at)
	if i<0:return
	var k=str(i)
	if erasing:
		plan.erase(k)
		return
	var g=c.game
	var seed_id=O.SEEDS[choice]
	if g.field.get(k,[-2])[0]>=0:
		tip="这格已经有苗，换块空地吧"
	elif plan.get(k,"")!=seed_id:
		if left(g,choice)>0:
			plan[k]=seed_id
			tip=""
		else:tip=O.title(g,choice)+"种不够了，换种或再点一次擦掉"

func stroke(c,at):
	var n=clampi(ceili(at.distance_to(previous)/22.),1,80)
	for j in n:paint(c,previous.lerp(at,(j+1.)/n))
	previous=at
	c.queue_redraw()

func start_drag(c,at):
	var index=cell_at(at)
	if mode!=1 or index<0:return false
	drag=true
	previous=at
	tip=""
	before_drag=plan.duplicate()
	erasing=plan.get(str(index),"")==O.SEEDS[choice]
	stroke(c,at)
	return true

func handle(c,n):
	var g=c.game
	if n in [40,41]:n-=20
	if n in [20,21]:
		open(c,n-19)
		return true
	if mode==0:return false
	if n in [-1,22,28]:
		open(c,0)
	elif n in range(30,34):
		choice=n-30
		tip=""
		undoing=false
	elif n==23:
		plan.clear()
		g.unfinished.clear()
		tip=""
	elif n==24:
		if O.sign(g,choice):tip="" if O.ready(g) else "约好了，采收后集市和船单都会留份。"
		else:tip="没有记下这份约定，请检查存档"
	elif n==25:
		if undoing:
			tip="撤下了，菜还在背包里。" if O.drop(g) else "没能保存，请稍后再试"
			undoing=false
		else:
			undoing=true
			tip="确定撤下吗？所有收成都会留在背包里。"
	elif n==26:
		open(c,1)
	elif n==27:
		undoing=false
		tip=""
	else:return false
	c.queue_redraw()
	return true

func draw(c):
	var g=c.game
	var order=mode==2
	var who=O.current(g)
	var signed=who>=0
	var paid=O.done(g)
	c._card(60,56,1160,698,Color("35211578"),40)
	c._card(60,43,1160,698,c.PAPER,40,c.PALE,5)
	c._card(64,47,1152,96,c.BAY,34)
	c.draw_rect(Rect2(64,108,1152,37),c.BAY)
	c.draw_rect(Rect2(64,144,1152,5),c.COIN)
	Art.icon(c,O.item(g,choice),127,94,1.04)
	c._text(177,93,215,"留一畦" if order else "沿垄播种",34,c.PAPER,false,true)
	var heading="收过的回信    %d / 4"%O.flags(g) if order else "在空格上划一划，可换种接着画"
	c._text(396,94,384,heading,21,c.PALE)
	if g.story.m>=3:c._pill(20 if order else 21,803,63,171,63,"画田" if order else "街坊订菜",false,21)
	c._pill(22,990,63,189,63,"回到田务",false,21)
	if order:letters(c,signed,paid)
	else:sowing(c)

func sowing(c):
	var g=c.game
	c._card(88,174,622,485,c.PALE,26,c.RULE,1)
	c._text(110,193,552,"绿色描边是准备种的菜，已种的苗会保留",18,c.MUTE)
	for i in 35:
		var k=str(i)
		var f=g.field.get(k,[-2,false])
		var x=109+(i%7)*84
		var y=214+(i/7)*73
		var s=O.SEEDS.find(plan.get(k,""))
		var grown=f[0]>=0
		var col=COLORS[s] if s>=0 else (Color("dce3d3") if grown else Color("eedcbd"))
		c._card(x,y,76,66,col,14,c.TEAL if s>=0 else c.PALE,3 if s>=0 else 1)
		if s>=0:
			Art.icon(c,O.item(g,s),x+38,y+32,.91)
			c._mark(x+61,y+13,2)
		elif grown:
			var crop=c._crop(f)
			Art.icon(c,crop[1],x+37,y+30,.61)
			c._text(x+4,y+54,68,"可摘" if f[0]>=crop[2] else "已种",14,c.MUTE,true)
		else:
			for dx in [23,38,53]:
				c._stroke(x+dx-2,y+26,x+dx+2,y+40,4,c.RULE)
	c._card(105,585,587,58,Color("e4f1e4"),17)
	var dates=[]
	for i in 4:
		if not plan.values().has(O.SEEDS[i]):continue
		var date=str(g.day+g.CROP[O.SEEDS[i]][2])+"日"
		if not dates.has(date):dates.append(date)
	var note="每天浇水，首摘在第 "+"、".join(dates) if dates else "点或划过空格选地，再划一次可以擦掉"
	c._text(115,614,567,tip if tip else note,21,c.RED if tip else c.TEAL,true,true)
	c._pill(23,105,670,191,53,"清空草图",false,19,not plan.is_empty())
	c._text(318,696,379,"只画草图不扣种子，动手时逐格保存",18,c.MUTE)
	for i in 4:
		var y=174+i*91
		var key=30+i
		var seed_id=O.SEEDS[i]
		var specs=g.CROP[seed_id]
		c.zones[key]=Rect2(741,y,443,81)
		c._card(741,y,443,81,COLORS[i] if i==choice else c.PALE,19,c.TEAL if i==choice else c.RULE,3 if i==choice else 1)
		Art.icon(c,specs[1],792,y+39,1.03)
		c._text(848,y+25,152,specs[0],22,c.BAY,false,true)
		c._text(848,y+57,220,"%d 晚首摘   ·   可摘 %d 次"%[specs[2],specs[3]],17,c.MUTE)
		c._text(1049,y+39,121,"余 %d 粒"%left(g,i),21,c.TEAL if left(g,i)>0 else c.RED,true,true)
	c._text(744,560,439,"选了 %d 格    ·    翻土、播种、浇水"%plan.size(),22,c.INK,true)
	if g.bay.active=="A" and g.book.active==c:
		c._pill(11,741,600,443,76,"动手种下  %d 格"%plan.size() if plan else "先划出一块地",true,24,not plan.is_empty())
	else:c._pill(9,741,600,443,76,"先标出农舍，回田再画",true,22)
	c._text(744,702,438,"推摇杆或点暂停，未播下的种子会留下",18,c.MUTE,true)

func letters(c,signed,paid):
	var g=c.game
	var i=choice
	var need=O.NEED[i]
	var id=O.item(g,i)
	var available=Table.surplus(g,id)
	var picked=O.fresh(g,i)
	var ready=picked>=need and available>=need
	for j in 4:
		var y=174+j*122
		var yes=j==choice
		c._card(91,y,417,111,COLORS[j] if yes else c.PALE,19,c.TEAL if yes else c.RULE,3 if yes else 1)
		O.face(c,j,104,y+12,87)
		c._text(211,y+34,146,O.NAMES[j],24,c.BAY,false,true)
		if int(O.data(g).get("flags",0))&(1<<j):c._mark(284,y+32,2)
		c._text(213,y+78,177,"%s × %d"%[O.title(g,j),O.NEED[j]],21,c.INK)
		Art.icon(c,O.item(g,j),443,y+36,.87)
		c._text(385,y+79,110,"%d 金"%O.GOLD[j],19,c.MUTE,true,true)
		if not (signed or paid):c.zones[30+j]=Rect2(91,y,417,111)
	c._text(88,694,418,"明天可以再约一份" if paid else ("一次只约一户，随时可以撤下" if signed else "挑一封来信，每天能交一篮菜"),19,c.MUTE,true)
	c._card(534,174,651,363,c.PALE,23,c.RULE,1)
	c._text(571,218,478,O.NAMES[i]+("的回信" if paid else "的菜篮"),28,c.TEAL,false,true)
	c._text(938,217,215,"已经签收" if paid else ("第 %d 天约好"%int(O.data(g).from_day) if signed else "等你回信"),20,c.RED,true)
	c.draw_dashed_line(Vector2(569,251),Vector2(1148,251),c.RULE,2.,7.)
	var lines=O.lines(g,i,paid)
	for j in 2:c._text(570,288+41*j,581,lines[j],23,c.INK)
	c._card(566,363,585,69,COLORS[i],14)
	Art.icon(c,id,603,396,.84)
	c._text(649,398,495,"%s ×%d     换 %d 金和%s"%[O.title(g,i),need,O.GOLD[i],O.prize(g,i)],21,c.BAY,false,true)
	if paid:c._text(568,481,580,"新种子装进了背包，回田看看篱笆上的小旗吧。",21,c.TEAL,true)
	else:
		c._text(558,467,300,("自家采收" if signed else "今天已摘")+"  %d / %d"%[picked,need],21,c.TEAL if picked>=need else c.RED,true,true)
		c._text(853,467,300,"随身可交  %d / %d"%[available,need],21,c.TEAL if available>=need else c.RED,true,true)
		c._text(570,507,580,"从接单当天算起，随身余量已扣除小灶留料",18,c.MUTE,true)
	var hint="只认自家采收。慢慢种，不限天数。"
	if signed:hint="当面交给本人多一份交情，也能在杂货铺交付。" if ready else "接着采收吧。背包里要给街坊留够菜。"
	if paid:hint="集齐四面小旗，每一家都有自己的颜色。"
	c._text(536,574,647,tip if tip else hint,21,c.TEAL,true)
	if paid:c._pill(26,555,615,613,74,"看看下一茬种什么",true,23)
	elif undoing:
		c._pill(25,554,615,284,74,"确定撤下",false,21)
		c._pill(27,853,615,307,74,"留着约定",true,22)
	elif signed:
		c._pill(25,549,615,179,74,"撤下约定",false,20)
		if ready and g.bay.residents.housed!=O.buyer(g):
			c._pill(13,740,615,167,74,"找"+O.NAMES[i],true,21)
		else:c._pill(26,740,615,167,74,"画田",false,20)
		c._pill(12 if ready else 28,920,615,255,74,"标出杂货铺" if ready else "回田务采收",true,22)
	else:c._pill(24,555,615,613,74,"给"+O.NAMES[i]+"留一畦",true,23)
