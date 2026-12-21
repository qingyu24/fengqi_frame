extends RefCounted
## The outdoor flock and the close-up share the original four bird records.
const Pin=preload("res://yard_keepsake.gd")
const Packet=preload("res://window_seed.gd")
const NAMES=["面团","桂圆","青豆","小舟"]
const DOORS=[3,6,5,9]
const STOPS=["面包房","果园小屋","护林屋","渔具屋"]
const ITEMS=["seed","orange","herb","shell"]
const COUNT=[2,1,2,1]
const FIND=["胡萝卜种 × 2","橘子 × 1","香草 × 2","贝壳 × 1"]
const INVITE=[
	"面团总在东桥边等。何满开炉的时候，风会把香味吹过来。",
	"桂圆喜欢在树下翻落叶。去旧园看看，昨夜起了风。",
	"青豆一听见水声就竖起脖子。林岫门前的小沟又满了。",
	"小舟会学渡口的汽笛声。带它去听听今天的第一班船。"]
const MEMORY=[
	"何满推开窗，面团就蹲在窗底。窗台上晒着一包菜籽，写着你家的名字。",
	"桂圆扒出一枚滚到篱下的橘子。许婆说，这种皮薄，拿它做酱好。",
	"青豆从水边绕了一圈，脚上沾着薄荷。林岫剪了两枝，给你带回去。",
	"汽笛一响，小舟抢着应了一声。渔具屋的老船工笑着递来一枚海螺。"]
const SECOND=[
	"这回窗子还没开，面团就先去敲了敲门。何满隔着玻璃举起一包菜籽。",
	"昨夜落了几片叶子，桂圆却只挑那枚带着梗的橘子。许婆说那是最甜的。",
	"林岫已经把薄荷分好两枝。青豆偏要在门口那条沟里再走个来回。",
	"今天风大，船晚了一刻钟。小舟陪你蹲在台阶上，发现一截露出沙面的贝壳。"]

static func tomorrow(r,i):
	return (2 if i>=2 else 1)+int(r.pet==r.fed and r.love>0 and r.love%3==0)

static func settle(g):
	if not g.story.get("life") is Dictionary:g.story.life={}
	var d=g.story.life
	if not d.get("birds") is Array:d.birds=[]
	d.birds.resize(4)
	for i in 4:
		if not d.birds[i] is Dictionary:d.birds[i]={}
		var r=d.birds[i]
		if not r.get("owned") is bool:r.owned=i==0
		for k in ["fed","pet","love","eggs","visits"]:
			var n=r.get(k,0)
			r[k]=maxi(0,int(n)) if typeof(n) in [TYPE_INT,TYPE_FLOAT] else 0
		if r.owned and r.fed>0 and r.fed<g.day:
			r.eggs+=tomorrow(r,i)
			r.fed=0
	# 1.34 already recorded the choice. Do not make returning players grow it twice.
	if d.birds[0].owned and Packet.state(g).get("baked")==true:Pin.unlock(g,0,true)
	if leader(g)<0:d.erase("outing_bird")
	return d.birds

static func leader(g):
	var d=g.story.get("life",{})
	if not d is Dictionary:return -1
	var trip=d.get("outing_bird")
	if not trip is Dictionary or trip.get("day")!=g.day or not d.get("birds") is Array:return -1
	var i=trip.get("bird")
	if typeof(i) not in [TYPE_INT,TYPE_FLOAT] or i!=int(i) or int(i) not in range(mini(4,d.birds.size())):return -1
	var r=d.birds[int(i)]
	return int(i) if r is Dictionary and r.get("owned")==true else -1

static func found(g):
	return g.story.life.get("walk_gift",0)==g.day

static func go(g,i):
	var d=g.story.life
	if i not in range(4) or not d.birds[i].owned:return false
	if leader(g)==i:return true
	if not g.bay or g.bay.active!="A":return false
	if d.birds[i].pet!=g.day and d.birds[i].fed!=g.day:return false
	var old=g.market_snapshot()
	d.outing_bird={"day":g.day,"bird":i}
	if g.save_game():return true
	g.market_restore(old)
	return false

static func stop(g):
	if leader(g)<0 or g.bay.active!="A":return false
	var old=g.market_snapshot()
	g.story.life.erase("outing_bird")
	if not g.save_game():
		g.market_restore(old)
		return false
	if g.bay.trail.focus.get("target")=="bird_walk":g.bay.unmark()
	return true

static func place(b,i):
	var q=b.doors[DOORS[i]]
	return {"target":"bird_walk","bird":i,"zone":q.zone,"title":STOPS[i]+"门前","pos":q.pos+Vector3(0,0,.62)}

static func collect(g,i,loaf=false):
	if loaf and (i!=0 or not Packet.ready(g)):return false
	if i not in range(4) or leader(g)!=i or found(g) or not g.bay.at_point(place(g.bay,i)):return false
	var old=g.market_snapshot()
	var d=g.story.life
	d.walk_gift=g.day
	d.birds[i].visits+=1
	Pin.unlock(g,i,loaf)
	if i==0:Packet.receive(g,loaf)
	if loaf:g.change_item("bread",1)
	else:g.change_item(ITEMS[i],COUNT[i])
	if g.save_game():return true
	g.market_restore(old)
	return false
