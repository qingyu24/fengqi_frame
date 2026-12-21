extends RefCounted

# Each grower signs one packet. Matching seeds are planted oldest first.
const DATA=[
	["何满",3,"tsd",3,"烤炉边太热，替我把它种在风里。","我试着把番茄烤过再下锅。汤里有一点烟火味，像第一次开炉。"],
	["吴芹",8,"bsd",4,"草莓朝着小路种吧，放学的孩子会来看。","那群孩子没摘草莓。今天放学，他们带来了一小罐糖。"],
	["麦芽",9,"psd",5,"记得给藤留个转弯的地方。","藤绕过了我的矮凳。现在坐在那儿，正好能闻见面包香。"],
	["许婆",2,"bsd",4,"这一小包，是去年压在信纸里的。","把面包掰开，还是去年那股甜香。我把今年的籽也收好了。"],
	["唐杏",5,"tsd",3,"红透再摘。青的时候，连雀儿都嫌酸。","今天我给汤里添了一点葱花。窗边那只猫，照样来得最早。"],
	["江渡",4,"bsd",4,"船上种不活。想看看岸上的第一颗。","今天船上有了新规矩，靠岸的第一件事是分一块草莓面包。"]
]
const FACES=[3,4,7,6,11,5]
const SHEETS=[preload("res://people1.png"),preload("res://people2.png")]
const INDEX={"tsd":1,"bsd":2,"psd":3}
const DISH=["","","","番茄鱼汤","莓果餐包","金瓜面包"]
const COLORS=["df6749","698e69","d79733","9e6da2","389595","456ca5"]
const Art=preload("res://life_art.gd")
var selected=-1
var back=0

static func entries(g):
	var records=g.story.get("seed_letters",[])
	if not records.is_empty():return records
	# Older saves only retain the last receipt. Never issue another seed.
	var slip=g.story.get("porch_sales",{}).get("last",{})
	if slip.get("gift","")!="" and int(slip.get("day",0))>0:
		var id=[0,4,1,5,2,3][(int(slip.day)-1)%6]
		if DATA[id][2]==slip.gift:return [{"id":id,"day":int(slip.day)+1}]
	return []

static func receive(g,i):
	var records=entries(g)
	for r in records:
		if int(r.id)==i:return
	records.append({"id":i,"day":g.day+1})
	g.story.seed_letters=records

static func attach(g,k,seed):
	if seed not in INDEX:return ""
	var records=entries(g)
	for r in records:
		var d=DATA[int(r.id)]
		if d[2]!=seed or r.has("plot"):continue
		r.plot=k
		r.sown=g.day
		g.story.seed_letters=records
		return d[0]
	return ""

static func marked(g,k):
	for r in g.story.get("seed_letters",[]):
		if r.get("plot")==k and not r.has("picked"):return int(r.id)
	return -1

static func harvest(g,k,seed):
	for r in g.story.get("seed_letters",[]):
		if r.get("plot")==k and not r.has("picked") and DATA[int(r.id)][2]==seed:
			r.picked=g.day
			return DISH[DATA[int(r.id)][3]]
	return ""

static func cook(g,recipe):
	for r in g.story.get("seed_letters",[]):
		if r.has("picked") and not r.has("meal") and DATA[int(r.id)][3]==recipe:
			r.meal=g.day
			return DATA[int(r.id)][0]
	return ""

static func memory(g,i):
	for r in g.story.get("seed_letters",[]):
		var d=DATA[int(r.id)]
		if d[1]==i and g.day-int(r.get("meal",-10)) in [0,1]:return d[5]
	return ""

static func stake(g,a,i):
	var p=g.group(a,Vector3(.32,0,.28))
	p.rotation.y=.25
	g.box(p,0,.37,0,.042,.74,.042,"92552d")
	g.ball(p,0,.736,0,.085,.09,.085,"facc69")
	g.box(p,-.137,.58,0,.31,.225,.045,COLORS[i])
	g.box(p,-.137,.58,.03,.213,.131,.024,"fff3ce")
	for j in [-1,1]:g.box(p,-.137+j*.051,.594,.048,.128,.015,.01,"b17746").rotation.z=.53*j
	g.ball(p,-.137,.563,.055,.052,.052,.02,COLORS[i])

func enter(b):
	back=b.basket.mode
	b.basket.mode=3
	selected=entries(b.game).size()-1

func handle(b,n):
	var g=b.game
	if n in [-1,79]:
		b.basket.mode=back
	elif n>=72 and n<=77 and n-72<entries(g).size():
		selected=n-72
	elif n==78 and not b.basket.at_bed:
		var r=entries(g)[selected]
		var d=DATA[int(r.id)]
		if r.has("picked"):
			b.dismissed=true
			b.decided.emit(80+d[3])
		elif g.bay.active!="A":
			b.dismissed=true
			b.decided.emit(9)
		else:
			b.basket.mode=0
			b.sleep_mode=false
			if r.has("plot"):b.focus_cell=int(r.plot)
			else:
				b.sketch.open(b,1)
				b.sketch.choice=INDEX[d[2]]
				var first=next_sender(g,d[2])
				b.sketch.tip="下一粒来自"+first+"，点空地试种。"
				if b.sketch.left(g,b.sketch.choice)<=0:b.sketch.tip="没有余种，看看草图里是否已经选好了。"

static func next_sender(g,seed):
	for r in entries(g):
		if DATA[int(r.id)][2]==seed and not r.has("plot"):return DATA[int(r.id)][0]
	return ""

func draw(b):
	var g=b.game
	var records=entries(g)
	var r=records[selected]
	var d=DATA[int(r.id)]
	var spec=g.CROP[d[2]]
	var ink=Color(COLORS[int(r.id)])
	b._card(60,55,1160,698,Color("35211578"),40)
	b._card(60,43,1160,698,b.PAPER,40,b.PALE,4)
	b._card(64,47,1152,96,b.BAY,34)
	b.draw_rect(Rect2(64,98,1152,46),b.BAY)
	b._text(108,94,265,"种子来信",34,b.PAPER,false,true)
	b._text(355,94,567,"随菜筐捎来的种子   ·   已收到 %d / 6 封"%records.size(),21,b.PALE)
	b._pill(79,1003,63,174,63,"返回")
	for j in 6:
		var y=172+89*j
		if j>=records.size():
			b._card(92,y,320,78,Color("ecdfc5"),16)
			b._card(117,y+21,49,36,Color("dfceaa"),6)
			for side in [-1,1]:b._stroke(141,y+43,141+side*21,y+26,3,b.PAPER)
			b._text(182,y+39,200,"等下一封来信" if j==records.size() else "·   ·   ·",18,b.MUTE)
			continue
		var row=records[j]
		var friend=DATA[int(row.id)]
		var label="已回信" if row.has("meal") else ("已首摘" if row.has("picked") else ("生长中" if row.has("plot") else "待播种"))
		if label=="生长中" and g.field.get(row.plot,[-1])[0]>=g.CROP[friend[2]][2]:label="可采收"
		b.zones[72+j]=Rect2(92,y,320,78)
		b._card(92,y,320,78,b.PALE if selected!=j else Color("ffe5aa"),16,b.TEAL if selected==j else b.RULE,3 if selected==j else 1)
		var slot=FACES[int(row.id)]
		var sheet=SHEETS[int(slot/6)]
		var unit=sheet.get_size()/Vector2(3,2)
		b.draw_texture_rect_region(sheet,Rect2(100,y+3,72,72),Rect2(Vector2(slot%3,int(slot/3)%2)*unit+Vector2.ONE*4,unit-Vector2.ONE*8))
		b._text(182,y+39,102,friend[0],23,b.INK,false,true)
		b._text(277,y+39,117,label,19,b.TEAL,true)
	b._card(438,178,746,530,Color("e7c998"),24)
	b._card(438,169,746,529,b.PALE,24)
	for j in 24:b._stroke(463+29*j,186,478+29*j,186,5,ink if j%2 else b.RULE)
	b._text(485,241,473,d[0]+"寄来的"+spec[0]+"种子",30,b.BAY,false,true)
	b._text(485,293,500,"「"+d[4]+"」",22,b.MUTE)
	b._card(1008,209,126,114,Color("f6e4bf"),8,ink,3)
	Art.icon(b,spec[1],1071,251,1.09)
	b._text(1013,301,116,"第 %d 天"%int(r.day),17,b.INK,true)
	b._stroke(532,379,1082,379,5,b.RULE)
	for j in 4:
		var key=["day","sown","picked","meal"][j]
		var x=532+j*183
		b._dot(x,379,18,b.TEAL if r.has(key) else b.HAZE)
		b._dot(x,379,8,b.PALE)
		b._text(x-80,420,160,["收信","播种","首摘","上桌"][j],20,b.INK,true,true)
		b._text(x-80,452,160,"第 %d 天"%int(r[key]) if r.has(key) else "—",17,b.MUTE,true)
	var action="选地种"+spec[0]
	var status="每天浇水，%d 晚后首摘。能做%s。"%[spec[2],DISH[d[3]]]
	var hint="同种回礼按收信顺序播种，下一粒来自"+next_sender(g,d[2])+"。"
	if r.has("picked"):
		action="打开小灶  ·  "+DISH[d[3]]
		var other=["","","","fish","egg","egg"][d[3]]
		var count=2 if d[3]==5 else 1
		status="%s  %d / 1      %s  %d / %d"%[spec[0],g.stock(spec[1]),"鲜鱼" if other=="fish" else "鸡蛋",g.stock(other),count]
		hint="首摘后做一次"+DISH[d[3]]+"，看看"+d[0]+"的回信。"
		for prior in records:
			if not prior.has("picked") or prior.has("meal") or DATA[int(prior.id)][3]!=d[3]:continue
			if int(prior.id)!=int(r.id):hint="同一道菜按收信顺序回信，下一封来自"+DATA[int(prior.id)][0]+"。"
			break
		if r.has("meal"):
			status=d[0]+"的回信"
			hint=d[5]
	elif r.has("plot"):
		action="在田务里找这一株"
		var cell=g.field.get(r.plot,[-1,false])
		var remain=spec[2]-int(cell[0])
		status="第 %d 格   ·   "%(int(r.plot)+1)+("成熟了，可以收获" if remain<=0 else ("已浇水" if cell[1] else "尚未浇水")+"，还需 %d 晚"%remain)
		hint="找田里插着信封旗的小苗，首摘后试做"+DISH[d[3]]+"。"
	if g.bay.active!="A" and not r.has("picked"):action="标出农舍，回田照看"
	b._card(473,488,677,99,Color("f5ead0"),16)
	b._text(489,518,645,status,22,b.BAY,true,true)
	b._text(486,558,650,hint,19,b.INK,true)
	if b.basket.at_bed:b._text(470,637,685,"出门后打开「田务 → 种子来信」，就能接着照料。",20,b.MUTE,true)
	else:b._pill(78,606,608,418,63,action,true,22)
