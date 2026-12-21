extends "res://conversation_page.gd"
# One story occupies a pair of saved replies. This page only reads the
# recorded words, never tomorrow's dialogue or an unchosen alternative.
const Meals=preload("res://lunch.gd")
const Notes=preload("res://shared_notes.gd")
const FACES=[0,1,6,3,5,11,4,7,8,9,10,2]
const ATLAS=[preload("res://people1.png"),preload("res://people2.png")]
const GREEN=Color("185f53")
const PINE=Color("14483f")
const CORAL=Color("b04e31")
const OCHRE=Color("e79738")
const BROWN=Color("805f40")
const LINE=Color("d7bc8e")
const CREAM=Color("fff6df")
const MINT=Color("dcebd7")
const SAND=Color("f6e5c0")
const SHADE=Color("78412230")
const HEAD_X=[.5,.51,.5,.50,.49,.52,.45,.52,.5,.42,.46,.52]

var who=0
var topic=0
var choice=0
var target=0
var pending=[]
var page={}
var count=0

func start(book,i=-1,exact=-1):
	b=book
	g=b.game
	size=Vector2(1280,800)
	pending=Notes.pending(g)
	count=Notes.total(g)
	if exact!=null and not Notes.row(g,exact).is_empty():_select(int(exact))
	elif i<0 and not pending.is_empty():_select(int(pending[0]))
	else:_latest(i)

func _id():
	return who*6+topic*2+choice

func _latest(i):
	# Revisiting an old answer leaves the date of the first telling intact.
	if i>=0 and not Notes.recent(g,i).is_empty():
		_select(int(Notes.friend(g,i).said))
		return
	var index=maxi(i,0)*6
	var day=-1
	for key in Notes.pages(g):
		var row=Notes.row(g,key)
		if i>=0 and i!=int(row.who):continue
		var latest=maxi(int(row.day),int(row.heard))
		if latest>day or (latest==day and int(key)>index):
			index=int(key)
			day=latest
	_select(index)

func _select(index):
	who=index/6
	topic=(index/2)%3
	choice=index%2
	page=Notes.row(g,index)
	target=int(page.peer) if not page.is_empty() and int(page.heard)==0 else who
	zones={"close":Rect2(1104,48,110,63),"go":Rect2(944,655,256,74)}
	if index in [54,55] and page.get("heard",0)>0:
		zones["duet"]=Rect2(802,46,287,68)
	if Meals.allowed(g,index):
		zones["lunch"]=Rect2(348,52,164,66) if zones.has("duet") else Rect2(802,46,287,68)
	for i in 12:zones["who:"+str(i)]=Rect2(70+(i%3)*149,135+(i/3)*132,137,122)
	for j in 3:zones["topic:"+str(j)]=Rect2(607+201*j,126,190,55)
	if not page.is_empty() or not Notes.row(g,index^1).is_empty():
		for k in 2:zones["choice:"+str(k)]=Rect2(607+302*k,313,290,60)
	if pending.size()>1 or (pending.size()==1 and str(_id())!=str(pending[0])):
		zones["next"]=Rect2(71,668,434,62)
	queue_redraw()

func act(key):
	if not live or not zones.has(key):return
	match key:
		"close":b.close()
		"lunch":g.bay.lunch.pin(b,_id())
		"go","duet":
			var id=10 if key=="duet" else target
			if g.bay.resident_near(id):b.meet(id)
			else:b.walk_resident(id)
		"next":
			var pos=pending.find(str(_id()))
			_select(int(pending[(pos+1)%pending.size()]))
		_:
			var k=int(key.get_slice(":",1))
			match key.get_slice(":",0):
				"who":_latest(k)
				"topic":
					var first=who*6+k*2
					var later=Notes.row(g,first+1).get("day",0)>Notes.row(g,first).get("day",0)
					_select(first+int(later))
				"choice":_select(who*6+topic*2+k)

func _photograph(i,x,y,w,h):
	var n=FACES[i]
	var tex=ATLAS[n/6]
	var cell=tex.get_size()/Vector2(3,2)
	var offset=Vector2(n%3,(n%6)/3)
	var crop=Vector2(.58,.58*h/w)
	var pos=offset+Vector2(HEAD_X[n]-crop.x*.5,.012)
	draw_texture_rect_region(tex,Rect2(x,y,w,h),Rect2(pos*cell,crop*cell))

func _envelope(x,y,s,c):
	_card(x-s*.64,y-s*.42,s*1.28,s*.84,CREAM,3,c,2)
	for side in [-1,1]:
		_stroke(x+side*s*.57,y-s*.34,x,y+s*.08,2,c)
		_stroke(x+side*s*.57,y+s*.33,x+side*s*.216,y-s*.045,2,c)

func _tick(x,y,s,c):
	_stroke(x-s*.52,y,x-s*.14,y+s*.34,s*.22,c)
	_stroke(x-s*.14,y+s*.34,x+s*.56,y-s*.39,s*.22,c)

func _binding():
	draw_rect(Rect2(0,0,1280,800),Color("0d2627ae"))
	_card(27,36,1226,744,Color("1a190f62"),42)
	_card(24,24,1232,744,PINE,39)
	_card(33,33,1214,725,GREEN,31,Color("87a382"),2)
	_card(42,46,1196,706,Color("b18958"),25)
	_card(43,43,1194,704,Color("e4c89e"),23,LINE,2)
	_card(44,38,514,703,CREAM,21)
	_card(548,38,686,703,Color("fff9ea"),21)
	for i in 10:
		for side in [-1,1]:
			draw_rect(Rect2(555+side*3*i,39,3,701),Color("6b421d")*(Color(1,1,1,.018*(10-i))))
	for y in [106,155,338,387,570,619,690]:
		for x in [533,575]:
			_dot(x,y,9,LINE)
			_dot(x,y,7,Color("654727"))
		_stroke(533,y+2,575,y+2,10,Color("835b37"))
		_stroke(533,y-1,575,y-1,8,Color("d99546"))
		_stroke(533,y-3,574,y-3,3,Color("ffe8a9"))

func _progress(i,j):
	var a=Notes.row(g,i*6+j*2)
	var z=Notes.row(g,i*6+j*2+1)
	if int(a.get("heard",0))+int(z.get("heard",0))>0:return 2
	return 0 if a.is_empty() and z.is_empty() else 1

func _stamp(i):
	var key="who:"+str(i)
	var rect=zones[key]
	var selected=who==i
	var c=GREEN if selected else LINE
	var angle=0. if selected else .027*sin(2.27*i+.67)
	draw_set_transform(rect.get_center()+Vector2(0,2 if pressed==key else 0),angle)
	_card(-66,-56,134,119,SHADE,9)
	_card(-66,-59,132,118,PALE,8,c,4 if selected else 2)
	if selected:_card(-64,23,128,34,c,5)
	_photograph(i,-55,-49,110,73)
	for k in 9:
		for side in [-1,1]:_dot(-52+13*k,59*side,2.6,CREAM)
	_text(-55,39,68,Notes.name_of(i),22,PALE if selected else INK,true,selected)
	for j in 3:
		var status=_progress(i,j)
		var tint=[Color("bdd5be") if selected else Color("dfcaaa"),OCHRE,COIN if selected else GREEN][status]
		var x=19+j*15
		_dot(x,40,5.5,tint)
		if status==0:_dot(x,40,3.6,GREEN if selected else PALE)
		elif status==2:_tick(x,40,6.,GREEN if selected else PALE)
	draw_set_transform(Vector2.ZERO)

func _people():
	_leaf(93,107,-2.06,29,Color("579154"))
	_leaf(93,107,-1.24,37,Color("84a24a"))
	_leaf(93,107,-.40,25,Color("afbd5d"))
	_text(124,88,226,"街坊剪贴簿",36,GREEN,false,true)
	if zones.has("lunch") and zones.has("duet"):
		_card(350,57,160,57,LINE if pressed=="lunch" else GREEN,22)
		_text(350,84,160,Meals.button(g,_id()),22,PALE,true,true)
	else:
		_card(352,65,152,47,SAND,23)
		_text(355,88,146,"听全  %d / 36"%count,21,BROWN,true,true)
	for i in 12:_stamp(i)
	if not zones.has("next"):
		_dot(112,699,7,OCHRE)
		_text(128,697,135,"等另一面",21,BROWN)
		_dot(306,699,8,GREEN)
		_tick(306,699,10.,PALE)
		_text(323,697,129,"已听全",21,GREEN)
	else:
		var msg="还有 %d 句，等你去听"%pending.size()
		_card(70,671,435,54,Color("f8d89b") if pressed=="next" else SAND,16)
		_envelope(106,698,23,CORAL)
		_text(137,696,315,msg,22,CORAL,false,true)
		_stroke(471,690,480,698,3,CORAL)
		_stroke(471,706,480,698,3,CORAL)

func _tabs():
	_text(609,81,133,Notes.name_of(who),38,PINE,false,true)
	var job=Notes.Town.PEOPLE[who][1].get_slice("，",1)
	_text(625+38*Notes.name_of(who).length(),86,300,job,23,BROWN)
	_card(1104,52,101,55,LINE if pressed=="close" else SAND,22)
	_text(1104,78,101,"合上",23,BROWN,true,true)
	if zones.has("duet"):
		var played=int(g.story.get("duet",{}).get("branch",-1))==choice
		var color=GREEN if played else CORAL
		var action="找陆笙" if g.bay.resident_near(10) else "标出陆笙"
		_card(803,51,284,57,LINE if pressed=="duet" else (MINT if played else SAND),17)
		_dot(825,87,6,color)
		_dot(842,83,6,color)
		_stroke(830,86,830,67,3,color)
		_stroke(847,82,847,63,3,color)
		_stroke(830,68,847,64,5,color)
		_text(856,78,218,("再奏半拍" if played else "合奏半拍")+"  ·  "+action,21,color,true,true)
	for j in 3:
		var key="topic:"+str(j)
		var x=zones[key].position.x
		var on=j==topic
		var status=_progress(who,j)
		var fg=PALE if on else BROWN
		_card(x,126,190,54,PINE if pressed==key else (GREEN if on else SAND),17)
		_text(x,151,190,["第一则","第二则","第三则"][j],23,fg,true,on)
		if status==2:_tick(x+155,153,16.,COIN if on else GREEN)
		elif status==1:_dot(x+155,153,6,OCHRE)

# Keep short words together and never start a line with a closing mark.
func _quote(x,y,w,words):
	var fs=25
	var split=0
	for px in range(25,16,-1):
		fs=px
		if FONT.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x<=w:
			_text(x,y,w,words,px)
			return
		var width=int(w/px)
		if width*2<words.length():continue
		var target_break=words.length()*.54
		var score=INF
		for k in range(maxi(1,words.length()-width),mini(width+1,words.length())):
			if words[k] in "，。！？、…：」”）" or words[k-1] in "「“（":continue
			var cost=absf(k-target_break)
			if words[k-1] in "，。！？、…：」”":cost-=7.
			if cost<score:
				split=k
				score=cost
		if split!=0:break
	if split==0:split=words.length()/2
	_text(x,y-16,w,words.left(split),fs)
	_text(x,y+16,w,words.substr(split),fs)

func _choices():
	for k in 2:
		var key="choice:"+str(k)
		var x=zones[key].position.x
		var row=Notes.row(g,who*6+topic*2+k)
		var label=row.get("words","还没说过的回答")
		var on=k==choice
		var ink=PALE if on else (BROWN if row.is_empty() else GREEN)
		var bg=GREEN if on else (CREAM if row.is_empty() else MINT)
		_card(x,313,290,60,bg.darkened(.10 if pressed==key else 0.),15,GREEN if on else LINE,2)
		_text(x+9,342,272,label,22,ink,true,on)
		if on:_shape([x+134,372,x+156,372,x+145,382],GREEN)

func _story():
	if page.is_empty() and Notes.row(g,_id()^1).is_empty():
		_blank_page()
		return
	var lead=page if not page.is_empty() else Notes.row(g,_id()^1)
	_text(610,207,572,"第 %d 天   ·   %s   ·   %s问我"%[int(lead.day),lead.place,Notes.name_of(who)],20,BROWN)
	_quote(610,260,580,lead.question)
	_choices()
	if page.is_empty():
		_envelope(903,470,60,OCHRE)
		_text(617,542,569,"下次聊起这件事，换个回答试试。",25,GREEN,true,true)
		_text(617,590,569,"两次说过的话，都会留在这一页。",22,BROWN,true)
		return
	_text(610,408,580,Notes.name_of(who)+"接着说",21,GREEN,false,true)
	_quote(610,460,578,page.answer)
	var peer=int(page.peer)
	var heard=int(page.heard)>0
	_card(607,518,592,116,MINT if heard else SAND,19)
	_card(619,529,91,93,PALE,8,LINE,1)
	_photograph(peer,626,536,77,60)
	_text(620,607,89,Notes.name_of(peer),18,GREEN if heard else CORAL,true,true)
	if heard:
		var caption="第 %d 天   ·   另一面"%int(page.heard)
		if zones.has("duet"):caption+="    和陆笙聊「更多」"
		_text(729,542,455,caption,19,GREEN,false,true)
		_quote(729,589,455,page.other)
	else:
		_text(729,552,450,"另一面还空着",23,CORAL,false,true)
		_text(729,596,451,"去听听"+Notes.name_of(peer)+"怎么说。",23,INK)

func _blank_page():
	var idle=Notes.friend(g,who)
	var turn=int(idle.get("discussions",0))%3
	var name_tag=Notes.name_of(who)
	draw_set_transform(Vector2(903,373),-.076)
	_card(-132,-37,266,133,SHADE,13)
	_shape([-131,-45,0,-141,131,-45,131,89,-131,89],Color("d79245"))
	_card(-94,-119,188,168,PALE,7,LINE,2)
	_photograph(who,-83,-110,166,114)
	_shape([-131,-45,0,16,131,-45,131,89,-131,89],Color("edbb66"))
	_shape([-131,89,0,1,131,89],Color("ffda8a"))
	_dot(0,18,22,CORAL)
	_leaf(-5,26,-1.08,21,COIN)
	_spark(92,48)
	draw_set_transform(Vector2.ZERO)
	_leaf(767,435,-2.57,58,Color("729444"))
	_leaf(761,430,-1.83,45,Color("92b55d"))
	_leaf(1032,414,-.59,57,Color("9ab961"))
	_leaf(1032,415,.47,41,Color("708f43"))
	_text(616,524,575,"这页留给"+name_tag,30,GREEN,true,true)
	var msg="路上遇见，停下来聊聊吧。"
	if turn!=topic:msg="和"+name_tag+"多聊几天，话就慢慢多了。"
	elif Notes.chatted(g,who):msg="今天已经聊过了，明天再碰个面吧。"
	_text(612,575,583,msg,23,BROWN,true)

func _destination():
	var label=Notes.name_of(target)
	var near=g.bay.resident_near(target)
	var loc=g.bay.name_of(g.bay.resident_zone(target))
	_stroke(608,644,1197,644,1.7,LINE)
	_text(610,677,320,label+"  ·  "+loc,23,GREEN,false,true)
	_text(610,710,318,g.bay.resident_action(target),20,BROWN)
	_card(944,660,256,66,PINE,20)
	_card(944,655,256,66,PINE if pressed=="go" else GREEN,20)
	_text(944,686,256,("和"+label+"聊聊") if near else ("标出"+label+"的位置"),24,PALE,true,true)

func _draw():
	if not live or not g:return
	_binding()
	_people()
	_tabs()
	_story()
	_destination()
	if zones.has("lunch") and not zones.has("duet"):
		var detail=Meals.report(g,_id())
		var label=Meals.button(g,_id())
		if detail.get("grade",-1)==2:label+="   ·   合口味"
		_card(803,51,284,57,LINE if pressed=="lunch" else GREEN,22)
		_text(817,78,255,label,22,PALE,true,true)
