extends Control
signal closed()
signal fish(spot:int)
var game
const Life=preload("res://life.gd")
const WATER=Life.WATER
const FISH=Life.FISH
const GIFTS=["溪草","灯船","珊瑚"]
const Art=preload("res://life_art.gd")
const FONT=preload("res://NotoFarm.ttf")
const PAPER=Color("fff4d9")
const PALE=Color("fffaec")
const HAZE=Color("f1e1bf")
const RULE=Color("dbc39a")
const BAY=Color("124c45")
const TEAL=Color("176c5f")
const INK=Color("293c34")
const MUTE=Color("79634c")
const COIN=Color("ffd66d")
const RED=Color("aa4627")
const SKY=Color("c5ede8")
var zones={}
var hot=""
var pressed=""
var selected=0
var night=false
var wide=false
var elapsed=0.
var tick=0.
var records=[]
var count=0
var progress=[0,0,0]
var school=[]
var pellets=[]
var hearts=[]
var done=false
var pool=Rect2(52,112,786,450)

static func catalog(story):
	var source=story.get("life",{})
	var book=source.get("records",{}) if source is Dictionary else {}
	var result=[]
	for i in 9:
		var row=book.get(str(i),[0,0]) if book is Dictionary else []
		if row is Array and row.size()==2 and str(row[0]).is_valid_float() and str(row[1]).is_valid_float():
			result.append([maxi(int(row[0]),0),maxi(int(row[1]),0)])
		else:result.append([0,0])
	return result

static func awards(story):
	var book=catalog(story)
	var flags=[]
	for i in 3:
		if book[i*3][0] and book[i*3+1][0] and book[i*3+2][0]:flags.append(i)
	return flags

func _ready():
	size=Vector2(1280,800)
	mouse_filter=MOUSE_FILTER_STOP
	records=catalog(game.story)
	for i in 9:
		if records[i][0]:
			progress[int(i/3)]+=1
			count+=1
			_add_fish(i)
	if count==9:_add_fish(9)
	if count>0:selected=school[0].id
	var source=game.story.get("life",{})
	var last=source.get("last_catch",{}) if source is Dictionary else {}
	if last is Dictionary:
		var id=int(last.get("id",-1))
		if id>=0 and id<9 and records[id][0]:selected=id
	if game.get("clock")!=null:night=game.clock>=18 or game.clock<6

func _add_fish(id):
	var lane=[0,4,8,2,6,3,1,7,5,9][id]
	var p=Vector2(132+(lane%3)*254,85+int(lane/3)*123)
	if id==9:p=Vector2(262,213)
	school.append({"p":p,"id":id,"level":p.y,"dir":1. if id%2==0 else -1.})

func _process(delta):
	tick+=delta
	if tick<.032 or done:return
	var dt=minf(tick,.075)
	elapsed+=dt
	tick=0.
	for i in range(hearts.size()-1,-1,-1):
		var h=hearts[i]
		h.p.y-=dt*50.
		h.life-=dt
		if h.life<=0 or h.p.y<38:hearts.remove_at(i)
	for i in range(pellets.size()-1,-1,-1):
		pellets[i].y+=dt*37.
		if pellets[i].y>396.:pellets.remove_at(i)
	for f in school:
		var target=Vector2(f.p.x+f.dir*135.,f.level+sin(elapsed*1.24+f.id*2.)*30.)
		var nearest=999999.
		var food=-1
		for i in pellets.size():
			var d=f.p.distance_squared_to(pellets[i])
			if d<nearest:
				nearest=d
				food=i
				target=pellets[i]
		if food>=0 and nearest<970:
			hearts.append({"p":f.p,"life":1.})
			pellets.remove_at(food)
			continue
		if food>=0 and absf(target.x-f.p.x)>5:f.dir=signf(target.x-f.p.x)
		var velocity=(target-f.p).normalized()*(175. if food>=0 else 34.+(f.id*7)%26)
		if food<0:velocity.y=(target.y-f.p.y)*1.45
		for other in school:
			if f==other:continue
			var d=f.p-other.p
			if absf(d.y)<64 and absf(d.x)<97:
				velocity.y+=signf(d.y+.01)*83.
				if food<0 and absf(d.y)<53:velocity.x+=signf(d.x+.01)*49.
		f.p=(f.p+velocity*dt).clamp(Vector2(76,82),Vector2(708,369))
		if f.p.x<=76:f.dir=1.
		if f.p.x>=708:f.dir=-1.
	queue_redraw()

func _feed(x=392.):
	if count==0:return
	pellets.clear()
	if game.get("sounds")!=null:game.sounds.play("water",-20.,1.24)
	for i in 13:pellets.append(Vector2(clampf(x+sin(i*28.5)*99,70,714),15+i*4))
	queue_redraw()

func _hit(p):
	for key in zones:
		if zones[key].has_point(p):return key
	return "water" if pool.has_point(p) else ""

func _gui_input(e):
	if done:return
	if e is InputEventMouseMotion:
		hot=_hit(e.position)
		mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hot!="" else Control.CURSOR_ARROW
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		var k=_hit(e.position)
		if e.pressed:pressed=k
		else:
			if k==pressed:_act(k,e.position)
			pressed=""

func _cycle(direction):
	var total=10 if count==9 else 9
	for i in total:
		selected=posmod(selected+direction,total)
		if not wide or count==0 or selected==9 or records[selected][0]>0:return

func _input(e):
	if done or not (e is InputEventKey and e.pressed and not e.echo):return
	match e.keycode:
		KEY_ESCAPE,KEY_BACK:_act("wide" if wide else "close")
		KEY_SPACE:_feed()
		KEY_ENTER,KEY_KP_ENTER:_act("go")
		KEY_LEFT,KEY_UP:_cycle(-1)
		KEY_RIGHT,KEY_DOWN:_cycle(1)
		KEY_F:_act("wide")
		_:return
	get_viewport().set_input_as_handled()
	queue_redraw()

func _act(k,p=Vector2.ZERO):
	if done:return
	match k:
		"close":
			done=true
			closed.emit()
		"go":
			done=true
			fish.emit(int(mini(selected,8)/3))
		"feed":_feed()
		"night":night=not night
		"wide":
			wide=not wide
			if wide and count>0 and selected!=9 and records[selected][0]==0:selected=school[0].id
			pool=Rect2(52,112,1176,634) if wide else Rect2(52,112,786,450)
		"water":
			var q=(p-pool.position)*Vector2(784,450)/pool.size
			var closest=54.
			var found=-1
			for f in school:
				var distance=((f.p-q)*Vector2(.85,1.16)).length()
				if distance<closest:
					closest=distance
					found=f.id
			if found!=-1:selected=found
			else:_feed(q.x)
		_:
			if k.begins_with("slot"):selected=int(k.substr(4))
	queue_redraw()

func _card(x,y,w,h,fill,rounding=16,outline=Color.TRANSPARENT,edge=1):
	var s=StyleBoxFlat.new()
	s.bg_color=fill
	s.set_corner_radius_all(rounding)
	if outline.a>0:
		s.set_border_width_all(edge)
		s.border_color=outline
	draw_style_box(s,Rect2(x,y,w,h))

func _text(x,y,w,string,px,col=INK,center=false,heavy=false):
	var fs=int(px)
	var s=str(string)
	while fs>13 and FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>w:fs-=1
	var anchor=Vector2(x,y+fs*.353)
	var align=HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	if heavy:draw_string_outline(FONT,anchor,s,align,w,fs,1,col)
	draw_string(FONT,anchor,s,align,w,fs,col)

func _pill(key,x,y,w,h,title,main=false,px=20,enabled=true):
	var active=key in [hot,pressed] and enabled
	var bg=(TEAL if not active else BAY) if main else (Color("ffe8ac") if active else PALE)
	if enabled:zones[key]=Rect2(x,y,w,h)
	_card(x,y,w,h,bg if enabled else HAZE,int(h*.45),BAY if main and enabled else RULE,1)
	_text(x,y+h*.5,w,title,px,(PAPER if main else BAY) if enabled else MUTE,true,main and enabled)

func _dot(x,y,r,col):
	draw_circle(Vector2(x,y),r,col,true,-1,true)

func _stroke(x,y,z,w,thick,col):
	draw_line(Vector2(x,y),Vector2(z,w),col,thick,true)
	_dot(x,y,thick*.5,col)
	_dot(z,w,thick*.5,col)

func _shape(points,col):
	var pts=PackedVector2Array()
	for i in range(0,points.size(),2):pts.append(Vector2(points[i],points[i+1]))
	draw_colored_polygon(pts,col)

func _spark(x,y):
	_shape([x,y-6,x+1.55,y-1.45,x+6,y,x+1.55,y+1.45,x,y+6,x-1.55,y+1.45,x-6,y,x-1.55,y-1.45],Color.WHITE)

func _sea():
	var t=elapsed
	var top=Color("195d8b" if night else "54ded4")
	var base=Color("101d46" if night else "06446a")
	for i in 60:draw_rect(Rect2(0,i*7.5,784,8),top.lerp(base,pow(i/60.,.74)))
	for i in 9:
		var x=164+i*68+sin(t*.37+i)*12
		var w=18+(i*37)%54
		_shape([x,0,x+w,0,x+w-121,360,x-150,360],Color("ccffff13"))
	for i in 25:
		var x=28+i*30+cos(t+i)*5.
		_stroke(x,10+i%5*4,x+24,9+i%5*4,2,Color("caffff74"))
	for i in 14:
		var x=35+i*54
		_card(x-33,293+sin(i*1.4)*28,62,119,base.lightened(.06),30)
	# Broken stone arch, strands of kelp and red coral.
	draw_arc(Vector2(602,393),94,PI,TAU,38,Color("17536b"),39,true)
	for i in 9:
		var a=PI+.18+i*.345
		_dot(602+cos(a)*94,393+sin(a)*94,16,Color("25758a"))
	for i in 25:
		var x=20+i*31
		var h=42+pow(absf(x-384)/390.,3.)*145+sin(i*5.)*31
		var col=Color(["1c8184","248d8c","1ca99f","82d798"][i%4]).darkened(.42 if night else 0.)
		var p=Vector2(x,422)
		for j in 8:
			var next=Vector2(x+sin(t+i+j*.61)*10,422-h*(j+1)/8.)
			draw_line(p,next,col,13.-j,true)
			p=next
	for x in [85,136,645,712]:
		var co=Color("ed8375" if x%2 else "ffb378").darkened(.25 if night else 0.)
		for j in 4:
			var end=x+j*14-21
			var h=375-(j*29+x)%56
			_stroke(x,414,end,372,9,co)
			_stroke(end,372,end+2,h,6,co)
			_stroke(end,367,end+10,h+6,5,co)
	_card(0,407,784,43,Color("286578" if night else "abbd8e"),2)
	for i in 31:
		var x=19+i*24.8
		var y=419+sin(i*.67)*8
		_dot(x,y,18,Color("286578" if night else "abbd8e"))
		_card(x-7,y-3,18,10,Color(["bd8562","76cbad","ead695","50838a"][i%4]),5)
	# A shell, a sea star, and the last traces of moving light on the sand.
	for i in 5:
		var x=227+sin(i*.61-1.22)*16
		var y=408-cos(i*.61-1.22)*17
		_stroke(227,412,x,y,9,Color("f7b786") if i%2 else Color("ffdeb5"))
	for i in 5:
		var a=TAU*i/5.+t*.013
		_stroke(520,411,520+cos(a)*19,411+sin(a)*19,10,Color("e97453"))
		_dot(520+cos(a)*11,411+sin(a)*11,2,Color("ffd792"))
	_dot(520,411,4,Color("ffbf84"))
	for i in 28:
		var x=23+i*27
		var y=434+sin(t*1.5+i*.6)*4.
		_stroke(x,y,x+15,y+sin(i)*3,2,Color("ffffde4c"))
	for i in 44:
		var x=22+(i*53)%742+sin(t+i)*9.
		var y=392-fmod(t*(15+i%23)+i*29,371.)
		draw_arc(Vector2(x,y),2+(i%6),0,TAU,14,Color("c7ffff68"),1.25,true)
		_dot(x-1,y-2,1.25,Color("d8fffcbb"))
	for p in pellets:_dot(p.x,p.y,4,COIN)
	for h in hearts:
		var x=h.p.x
		var y=h.p.y-27
		_dot(x-4,y,6,Color("ff8679"))
		_dot(x+4,y,6,Color("ff8679"))
		_shape([x-9,y+3,x,y+13,x+9,y+3],Color("ff8679"))

func _crown(x,y,s):
	draw_set_transform(Vector2(x,y),0,Vector2.ONE*s)
	_shape([-13,-10,-6,-5,0,-15,6,-5,13,-10,10,1,-10,1],COIN)
	_dot(0,-5,2.4,RED)
	_spark(0,-16)
	draw_set_transform(Vector2.ZERO)

func _tank():
	_card(pool.position.x-5,107,pool.size.x+10,pool.size.y+10,Color("e5bf79"),8)
	var factor=pool.size/Vector2(784,450)
	draw_set_transform(pool.position,0,factor)
	_sea()
	draw_set_transform(Vector2.ZERO)
	for f in school:
		var p=pool.position+f.p*factor
		var s=(1.38+f.id%3*.22+sin(elapsed*6+f.id)*.035)*factor.y
		if f.id==9:s=2.*factor.y
		if night or f.id==9:
			var tint=Color("fed67812") if f.id==9 else Color("6efffe0d")
			for r in [22,28,34]:_dot(p.x,p.y,s*r,tint)
		if selected==f.id:
			draw_arc(p,36*s,0,TAU,52,Color("fff1ae8a"),2,true)
			_spark(p.x,p.y-34*s)
		Art.fish(self,p.x,p.y,2 if f.id==9 else f.id,s,true,f.dir)
		if f.id==9:_crown(p.x+f.dir*s*15,p.y-17*s,s)
	if count==0:
		var x=pool.get_center().x-211
		var y=pool.get_center().y-60
		_card(x,y,422,120,Color("072f47c8"),23,Color("b7eee995"))
		_text(x,y+38,422,"等待第一位小住客",27,PALE,true,true)
		_text(x,y+82,422,"钓到新鱼就会入住，放流也能收藏",20,SKY,true)
		if wide:_pill("go",x+59,y+144,304,55,"去"+WATER[int(selected/3)]+"钓鱼",true,21)
	elif wide:
		_card(68,128,185,43,Color("12343ed4"),22)
		_text(68,149,185,"星冠金鱼" if selected==9 else FISH[selected][0],22,PALE,true)

func hint(id):
	var spot=int(id/3)
	var life=game.story.get("life",{})
	if not life is Dictionary:life={}
	var counts=life.get("counts",[])
	var n=int(counts[spot]) if counts is Array and counts.size()==3 and int(life.get("catch_day",0))==game.day else 0
	var nth=posmod(id%3-(n+game.day-1+spot),3)+1
	if nth>3+int(life.get("rod",0))-n:return "明天第 %d 尾可遇到它"%(posmod(id%3-game.day-spot,3)+1)
	return "下一尾就是它" if nth==1 else "从现在起，第 %d 尾会遇到它"%nth

func _info():
	var id=selected
	var spot=int(mini(id,8)/3)
	var royal=id==9
	var known=royal or records[id][0]>0
	_card(858,108,371,458,PAPER,25,RULE,2)
	_text(882,147,320,"九种集齐  ·  传说访客" if royal else WATER[spot]+"  /  鱼谱  0"+str(id+1),18,TEAL)
	_text(882,209,177,"星冠金鱼" if royal else FISH[id][0],33,INK,false,true)
	Art.fish(self,1138,213,2 if royal else id,1.92,known)
	if royal:_crown(1168,180,1.9)
	_card(879,268,328,67,Color("ede1bf"),16)
	var line="纪念访客  ·  常驻家中鱼缸" if royal else ("已钓 %d 尾    最长 %d 厘米"%records[id] if known else "尚未钓获   ·   "+hint(id))
	_text(887,301,311,line,21,BAY,true,true)
	_text(881,369,326,"它只在九种鱼都到齐时出现。" if royal else FISH[id][2],19,INK,true)
	_text(881,414,326,"点鱼查看，点空处免费投喂" if known else "看鱼影抛竿，等漂沉下再提竿",18,TEAL,true)
	_text(881,447,326,("九种集齐，家中已迎来星冠金鱼" if count==9 else "集齐任一水域，家里就有鱼缸") if known else "放流也能登记图鉴",17,MUTE,true)
	_pill("go",879,484,328,60,"去"+WATER[spot]+"钓鱼",true,23)

func _draw():
	zones.clear()
	draw_rect(Rect2(0,0,1280,800),Color("082b36f9"))
	_card(23,17,1234,765,Color("104756"),34,Color("cbb881"),2)
	_text(51,64,214,"风栖海洋馆",33,PAPER,false,true)
	_text(266,64,280,"%d / 9    "%count+("星冠金鱼已入住" if count==9 else "集齐可迎来星冠金鱼"),19,COIN)
	_pill("feed",576,38,144,50,"投喂鱼群",false,20,count>0)
	_pill("night",733,38,144,50,"晨光" if night else "夜色")
	_pill("wide",890,38,166,50,"返回图鉴" if wide else "全景观赏")
	_pill("close",1070,38,157,50,"离开")
	_tank()
	if wide:return
	_info()
	for j in 3:
		var x=49+j*398
		_card(x,585,384,173,Color("073742"),20,Color("51908e"))
		_text(x+17,612,183,WATER[j]+"   %d / 3"%progress[j],20,PAPER)
		_text(x+190,612,179,("已得  ·  " if progress[j]==3 else "集齐赠  ·  ")+GIFTS[j],18,COIN,true)
		for n in 3:
			var id=j*3+n
			var left=x+11+122*n
			var known=records[id][0]>0
			var key="slot"+str(id)
			zones[key]=Rect2(left-3,635,122,116)
			var bg=Color("ffebb1") if selected==id else Color("2b7277" if known or key==hot else "1c515c")
			_card(left,639,116,108,bg,14,COIN if selected==id else Color.TRANSPARENT,3)
			Art.fish(self,left+59,679,id,1.38,known)
			_text(left,724,116,FISH[id][0],18,INK if selected==id else (PALE if known else SKY),true)
