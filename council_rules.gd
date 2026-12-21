extends RefCounted
# One tile equals five paid days. The first two columns form a supply
# chain; the reserve is not counted a second time as a payment.
const BASE=[[60,25,15],[50,30,20],[45,35,20]]
const NAMES=["共种果园","潮汐花园","长桌公社"]
const KIND=[["苗床","分拣棚","鸟道"],["潮池","栈桥","育苗台"],["公灶","工坊","屋顶果箱"]]
const UNIT=[["筐果","筐可分拣","处避让点"],["筐水草","筐可上船","箱幼苗"],["碗热汤","只新碗","个老品种"]]
const SPEAKER=["林岫","何满","许婆"]
const FACES=[4,3,6]
const RESERVE=["保留鸟道","多育一批苗","多留老品种"]
const GIFT=["bsd","fiber","tsd"]
const PLEDGE=["有薪轮班","夜间照明"]
const SHARE=["橘子","贝壳","热面包"]
const CROP=["orange","shell","bread"]
static func valid(a,full=true):
	if not a is Array or a.size()!=3:return false
	var n=0
	for x in a:
		if typeof(x) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(x)) or x!=int(x) or x<0 or x>100 or int(x)%5!=0:return false
		n+=int(x)
	return n==100 if full else n<=100
static func units(a):return [int(a[0])/5,int(a[1])/5*2,int(a[2])/5]
static func output(a):
	var n=units(a)
	return mini(n[0],n[1])
static func book(g):return g.story.get("commons",{})
static func pages(g):
	var out=BASE.duplicate(true)
	var source=book(g).get("draft",{}).get("rows",[])
	if source is Array and source.size()==3:
		for j in 3:
			if valid(source[j],false):
				for i in 3:out[j][i]=int(source[j][i])
	return out
static func complete(g):
	var j=int(g.story.choices[22]) if g.story.choices.size()>22 else 0
	var a=book(g).get("posted",{}).get("days",[])
	return a.map(func(x):return int(x)) if valid(a) else BASE[j].duplicate()
static func pledge(g):return int(g.story.choices[19]) if g.story.choices.size()>19 else 0
static func tally(k,a):
	return ["入库 %d 筐橘子","运回 %d 筐水草","开饭 %d 人份"][k]%output(a)
static func shortfall(k,a):
	var n=units(a)
	if n[0]==0:return ["苗床没留人，分拣棚里空空的。","潮池今天没人下水，船就停在岸边。","锅底没起火，碗还是凉的。"][k]
	if n[0]>n[1]:return ["还有 %d 筐来不及分拣。","还有 %d 筐赶不上晚船。","还有 %d 碗汤等不到碗。"][k]%(n[0]-n[1])
	if n[1]>n[0]:return ["棚下还有地方，余下的 %d 只筐空着。","船上还有 %d 个空位。","桌上还剩 %d 只空碗。"][k]%(n[1]-n[0])
	return ["最后一筐也赶上了。","最后一筐正好压着吃水线。","一碗也没剩。"][k]
static func voice(k,a):
	var n=units(a)
	var saved=units(BASE[k])[2]
	if n[2]<saved:return ["浅滩的白鹭得往更远的地方躲了。","明年还得找邻村借苗。","放不下的老枝，我先养在自家院里。"][k]
	if n[2]>saved:return ["多留的这段路，够小白鹭学飞了。","匀两株给后厨，长成了我请你吃面。","去年冻坏的那种酸橘，也有地方接了。"][k]
	return ["浅滩还能留一条安静的路。","船上有苗，明年开春我就安心了。","老树那几根枝，好歹有地方接了。"][k]
static func extra(g):
	# A declared rota and a night watch favour different sides of the
	# workshop. Two low-yield thresholds make room for a wildlife bonus.
	var a=this_week(g)
	var j=int(g.story.choices[22])
	return shares(j,a,pledge(g))
static func shares(j,a,p):
	var paid=p==0
	var required=11 if paid else 9
	var goods=1 if output(a)>=required else 0
	var seeds=1 if int(a[2])>=(15 if paid else 20) else 0
	var result={}
	if goods:result[CROP[j]]=goods
	if seeds:result[GIFT[j]]=seeds
	return result


static func forecast(k,a,p):
	var groups=[]
	var items=shares(k,a,p)
	if items.has(CROP[k]):groups.append(SHARE[k])
	if items.has(GIFT[k]):groups.append(["草莓种","灯芯草","番茄种"][k])
	return "轮值分成    "+("、".join(groups) if not groups.is_empty() else "没有余量，仍有回礼")

# A weekly swap borrows a single tile. Always start from the posted
# allocation so a new preview cannot accumulate previous moves.
const MOVES=[[0,1],[0,2],[1,0],[1,2],[2,0],[2,1]]
static func shift(days,move):
	var a=days.duplicate()
	if move==-1:return a
	if move not in range(MOVES.size()):return []
	var pair=MOVES[move]
	if a[pair[0]]<5:return []
	a[pair[0]]-=5
	a[pair[1]]+=5
	return a

static func current_move(g):
	var w=int((g.day-1)/7)
	if int(g.story.get("public_week",-1))!=w:return -1
	var rec=book(g).get("rota",{})
	if not rec is Dictionary or int(rec.get("week",-1))!=w or int(rec.get("plan",-1))!=int(g.story.choices[22]):return -1
	var move=int(rec.get("move",-1))
	return move if not shift(complete(g),move).is_empty() else -1

static func this_week(g):
	return shift(complete(g),current_move(g))

static func transfer(j,move):
	if move==-1:return "照原案"
	var pair=MOVES[move]
	return KIND[j][pair[0]]+" → "+KIND[j][pair[1]]

static func letter(g,k):
	var a=complete(g)
	var d=g.story
	var memory=["七号枝接在背风坡，我去看过了。","水边的七号枝，叶子已经挨在一起了。"][int(d.choices[16])]
	if k==1:
		memory="你拍的白鹭，林岫洗了一张送给我。" if d.get("reed_watch",{}).has("frame") else "芦荡那扇窗，今天推开得特别早。"
	elif k==2:
		var supper=int(d.get("pier_supper",{}).get("dish",-1))
		memory=["江渡把栈桥上那对茶杯也带来了。","船工说，再来一只那晚的面包吧。","锅耳铆好了，江渡还想喝那晚的汤。"][supper] if supper in range(3) else "何满把长桌上的第六只凳子擦亮了。"
	var n=units(a)
	var line=["收了 %d 筐橘子，我挨个贴的签。","船卸了 %d 筐水草，满院子都是海味。","头一锅汤，盛给了 %d 个人。"][k]%output(a)
	if output(a)==0:line=["仓里的秤，一整天都没动。","我在岸上等到黑，没等到一筐水草。","我带去的那把汤勺，原样带了回来。"][k]
	var detail=["最后那只筐也没落下。","最后一筐上船，船边刚好齐着红线。","最后那碗，何满坐下来慢慢喝了。"][k]
	if n[0]>n[1]:detail=["还剩 %d 筐没分完，我拿布盖好了。","岸上那 %d 筐，我托江渡明早再来。","锅里还够 %d 人喝，得找沈砚借碗了。"][k]%(n[0]-n[1])
	elif n[0]<n[1]:detail=["空下的 %d 只筐，我把它们摞在门边了。","空了 %d 个筐位，船走得比往常轻。","余下 %d 只干净碗，我搁在窗边了。"][k]%(n[1]-n[0])
	elif n[0]==0:detail=["明早我带剪子去找林岫。","明天退潮，我跟何满下去看看。","明天，咱们先把灶生起来。"][k]
	var note=["沿岸的木桩，白鹭已经认得了。","第一箱幼苗，我给它搭了块遮阳布。","屋顶那箱老枝，冒了两片新叶。"][k]
	if n[2]==0:note=["鸟道没留成，走过浅滩时轻一点。","育苗台空着，开春还得去借苗。","屋顶没位置，老枝先养在我家。"][k]
	return [memory,line,detail,note]

const CREW=[6,3,4]
static func feedback(j,base,a):
	var delta=output(a)-output(base)
	var reserve=units(a)[2]-units(base)[2]
	if reserve<0:return ["白鹭歇脚的地方少了一处。","这周少育一箱苗。","有一种老枝得先移到屋里。"][j]
	if reserve>0:return ["多留了一处白鹭歇脚的浅滩。","苗台上能再摆一箱。","屋顶多保住了一种老枝。"][j]
	if delta>0:return ["装车的橘子多了 %d 筐。","这班船能多带 %d 筐水草。","多端出 %d 份热汤。"][j]%delta
	if delta<0:return ["入库的橘子少了 %d 筐。","少带回 %d 筐水草。","少开 %d 人的饭。"][j]%(-delta)
	return voice(j,a)

static func gossip(g,i):
	if g.story.m!=24 or g.story.choices.size()!=24:return ""
	var j=int(g.story.choices[22])
	if i!=CREW[j] or current_move(g)<0:return ""
	var a=this_week(g)
	var note=feedback(j,complete(g),a)
	var extra=["我把分拣的筐挪到了门口，明早少走两趟。","我把后厨的木箱腾出来了，给育苗的人送去。","我最后一个收碗，知道谁还没吃上饭。"][j]
	return note+extra
