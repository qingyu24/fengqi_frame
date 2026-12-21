extends "res://conversation_page.gd"

const GREEN=Color("18534a")
const RUST=Color("9d4427")
const SAND=Color("fdf3d9")
const AQUA=Color("3e9392")
const SUN=Color("ffbc44")
const POINTS=[Vector2(592,289),Vector2(819,409),Vector2(1046,269)]
const CHANNEL=[Vector2(527,456),Vector2(820,325),Vector2(1066,431)]
const TREE_NAMES=["上湾 · 二寸","下湾 · 二寸","下湾 · 三寸"]
const WET_NAMES=["石闸","旧沟","浅滩"]
var path=0
var image
var evidence={}
var seen=0
var selected=-1
var focus=0
var seconds=0.
var ready_to_send=false
var sentence=""
var detail=""
var arrival=-1.

static func open(book,side):
	var game=book.game
	if game.story.m!=3 or not game.story.sites.has("C") or game.story.sleep_until>game.day:return
	book.wipe()
	book.game.journal.hide()
	var panel=load("res://ditch_notes.gd").new()
	book.root.add_child(panel)
	panel.start(book,side)

func start(book,side):
	b=book
	g=book.game
	size=Vector2(1280,800)
	path=side
	evidence=g.story.get("reed_watch",{})
	image=preload("res://heron_album.gd").image_of(evidence)
	zones={"back":Rect2(1016,72,177,61),"assist":Rect2(864,636,312,76)}
	for i in 3:
		var center=(CHANNEL if path else POINTS)[i]
		zones[str(i)]=Rect2(center-Vector2(93,83),Vector2(186,166))
	if path==0:
		sentence="枝牌背面刻着「下湾」，钉孔离底两寸。"
		detail="点树旁的木牌，把第一天留下的拓印和旧园记录对一对。"
	else:
		sentence="林岫把照片放在图旁。「这条沟要从哪里填起？」"
		detail="点石闸和浅滩，看看水从哪里来，白鹭又在哪里吃饭。"

func back():
	if live:
		dispose()
		b.open_page(0)

func act(key):
	if not live or not zones.has(key):return
	if key=="back":
		back()
		return
	if key=="send":
		if ready_to_send and seconds-arrival>.32 and g.story.m==3 and g.story.sites.has("C"):
			dispose()
			b.choose(path)
		return
	if key=="assist":
		if path:seen=7
		inspect(2 if path else 1)
		return
	inspect(int(key))

func inspect(i):
	focus=i
	selected=i
	seen|=1<<i
	if path==0:
		sentence=["钉孔是两寸，背面刻的却是「上湾」。","两寸。背面的「湾」字，也少了最后一钩。","刻的是「下湾」，可钉孔比拓印高了一寸。"][i]
		detail=["许婆说，上湾的橘子皮厚，适合熬酱。再看看沟边。","许婆把七号的芽接在这两枝上。枝牌记的是接穗，树已经换了。","林岫翻过木牌。三寸高的孔，是后来为了避开裂口才打的。"][i]
		ready_to_send=i==1
	else:
		sentence=["闸底缺了一小块，合上时还会漏一线水。","看水尺旁那道暗线。水浅的时候，鱼从这里游过来。","白鹭的脚边有一层细沙。银鱼在这里躲水草。"][i]
		detail=["沿着蓝线，找找漏过去的水最后到了哪里。","再看两头的石闸和浅滩。","这片水是从哪里流来的？沿旧沟往回找。"][i]
		ready_to_send=(seen&5)==5
		if ready_to_send:
			sentence="闸底漏出的那线水，沿着旧沟流到了白鹭脚边。"
			detail="「镇上想给橘树多留一排地。我想带她来看看，这片浅滩里还有鱼。」"
	if ready_to_send:
		if arrival<0.:arrival=seconds
		zones.erase("assist")
		zones.send=Rect2(864,636,312,76)
		g.sounds.play("ding",-17.,1.14)
	else:
		arrival=-1.
		zones.erase("send")
		zones.assist=Rect2(864,636,312,76)
		g.sounds.play("plucked",-17.,.84+.1*i)
	queue_redraw()

func _input(event):
	if live and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_TAB,KEY_ENTER,KEY_SPACE,KEY_E]:
			get_viewport().set_input_as_handled()
			if event.keycode in [KEY_ENTER,KEY_SPACE,KEY_E]:act("send" if ready_to_send else str(focus))
			else:focus=posmod(focus+(-1 if event.keycode in [KEY_LEFT,KEY_UP] else 1),3)
			queue_redraw()
			return
	super._input(event)

func _process(dt):
	seconds+=dt
	if path==1 and ready_to_send and seconds-arrival<3.:queue_redraw()

func tree(x,y,k):
	draw_set_transform(Vector2(x,y),0.,Vector2.ONE*k)
	_stroke(-23,9,24,9,15,Color("6e9458"))
	_stroke(0,3,0,-41,13,Color("81462a"))
	for j in [-1,1]:_stroke(0,-9,j*23,-38,7,Color("804629"))
	for j in 8:
		var p=Vector2.from_angle(j*2.398)*sqrt(float(j))*14.
		_dot(p.x,p.y-57,28,Color("315f48") if p.y>5 else Color("479060"))
	for j in 10:
		var p=Vector2.from_angle(j*2.398)*sqrt(float(j))*15.
		_leaf(p.x,p.y-52,j*1.7,24,Color("89b344"))
		if j%2==1:
			_dot(p.x,p.y-46,10,Color("eb7a19"))
			_dot(p.x-2,p.y-50,6,SUN)
	draw_set_transform(Vector2.ZERO)

func map_art():
	_card(431,150,747,422,Color("c5d899"),22)
	for i in 107:
		var x=449+(i*57)%703
		var y=169+(i*83)%381
		_stroke(x,y,x+6,y-3,3,Color("a7c282"))
	var stream=PackedVector2Array()
	for j in 109:
		var f=j/108.
		stream.append(Vector2(433+742*f,393+66*cos(f*TAU-.19)+14*sin(f*TAU*2.)))
	for row in [[98,Color("a0bd77")],[85,Color("fff0ba")],[70,AQUA],[58,Color("68b8b1")]]:
		draw_polyline(stream,row[1],row[0],true)
	for j in 26:
		var p=stream[j*4+1]
		_stroke(p.x,p.y+cos(j*4.)*17,p.x+13,p.y+cos(j*4.)*17,2,Color("cff0d5"))
	for i in 9:
		var p=stream[39+i]
		_stroke(p.x,p.y-27,p.x,p.y+27,6,Color("ac6c35") if i%2 else Color("c38255"))
	for x in [694,748]:_stroke(x,333,x+4,68+333,4,Color("784727"))
	for y in [416,426,436]:
		_stroke(490,y,561,y-6,8,Color("69675a"))
	for x in [489,557]:_stroke(x,392,x+3,467,10,Color("564b3d"))
	for j in 12:
		var x=979+j*15
		_stroke(x,501+sin(j)*11,x+6,467+sin(j*7.)*12,4,Color("587739"))
		_stroke(x+6,467+sin(j*7.)*12,x+8,455+sin(j*7.)*12,6,Color("92582a"))
	for row in [[529,278,.78],[626,262,.92],[778,413,.81],[866,412,.98],[1014,254,.83],[1102,243,.71]]:
		tree(row[0],row[1],row[2])
	_stroke(938,328,938,408,12,Color("765533"))
	_stroke(938,334,938,401,8,Color("fff6cd"))
	for j in 7:_stroke(934,340+9*j,938+4*(j%3),340+9*j,2,RUST)
	# The same gauge and feeding ground as the live finder.
	for x in [1064,1075]:_stroke(x,398,x+2,433,3,Color("8a512c"))
	_stroke(1045,396,1077,396,23,Color.WHITE)
	_stroke(1079,394,1082,368,10,Color.WHITE)
	_dot(1086,365,11,Color.WHITE)
	_dot(1089,363,3,GREEN)
	_shape([1096,364,1123,368,1096,369],RUST)
	if path==1 and ready_to_send:
		var t=clampf((seconds-arrival)*.46,0.,1.)
		for j in 3:
			var p=stream[14+int(77*clampf(t-.09*j,0.,1.))]
			_stroke(p.x-9,p.y+6,p.x,p.y+6,7,Color("144f60"))
			_shape([p.x-9,p.y+6,p.x-18,p.y,p.x-18,p.y+12],Color("144f60"))
	for i in 3:
		var p=(CHANNEL if path else POINTS)[i]
		var color=GREEN if ((path==1 and seen&(1<<i)) or (path==0 and selected==i and i==1)) else Color("fff4cf")
		if (focus==i and (selected>=0 or not g.mobile_ui)) or pressed==str(i):_card(p.x-90,p.y+14,180,61,RUST,23)
		_card(p.x-86,p.y+18,172,53,color,19)
		_text(p.x-83,p.y+44,166,(WET_NAMES if path else TREE_NAMES)[i],22,SAND if color==GREEN else GREEN,true,true)
		_dot(p.x,p.y,12,SAND)
		_dot(p.x,p.y,8,RUST if selected==i else GREEN)

func _draw():
	_card(60,47,1160,713,Color("0f231e66"),34)
	_card(60,39,1160,713,SAND,34,Color("e9c183"),3)
	_text(102,102,687,"林岫的旧园图    /    "+("找一找七号" if path==0 else "沿着水走"),32,GREEN,false,true)
	_card(1016,72,177,61,Color("ecd9b5"),24)
	_text(1016,103,177,"返回对话",23,GREEN,true,true)
	_card(101,151,304,246,Color("fffdf1"),8)
	if image:draw_texture_rect(image,Rect2(111,161,284,193),false)
	else:_text(111,250,284,"白鹭林   ·   旧沟",22,GREEN,true)
	_text(108,373,290,"第 %d 天  ·  "%int(evidence.get("day",g.day))+str(evidence.get("moment","溪边照片")),20,GREEN,true)
	_card(100,415,304,157,Color("f5dfad"),14)
	for r in [61,56,51]:draw_arc(Vector2(177,492),r,0.,TAU,54,GREEN,2.,true)
	_dot(177,455,6,GREEN)
	_text(138,499,78,"七",50,GREEN,true,true)
	_text(250,457,140,"枝牌拓印",24,GREEN,false,true)
	_text(250,498,140,"背刻   下湾",20,RUST)
	_text(250,536,140,"钉孔高两寸",20,GREEN)
	map_art()
	_stroke(101,597,1177,597,2,Color("deca9e"))
	_text(107,644,723,sentence,25,GREEN,false,true)
	_text(107,691,729,detail,21,RUST)
	_card(864,636,312,76,GREEN if ready_to_send else Color("edd7a8"),25)
	_text(864,674,312,"带着线索去问赵伯" if ready_to_send else "请林岫指给我看",24,SAND if ready_to_send else GREEN,true,true)
