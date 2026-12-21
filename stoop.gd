extends RefCounted
const Food=preload("res://hearth_table.gd")
const Names=preload("res://shared_notes.gd")
const Music=preload("res://rain_score.gd")
const IDS=["carrot","berry","tomato","orange","pumpkin","bread","fish","herb","jam","soup"]
const GOODS=["胡萝卜","草莓","番茄","甜橘","金瓜","热面包","鲜鱼","香草","橘子酱","鱼汤"]
const PRICE=[14,19,17,18,78,13,15,6,75,39]
const LEVEL=["邻里价","平价","精选价"]
const FABRIC=["杏红","海蓝","青柠"]
const PORT=Vector2(2.78,-1.47)
const FAV=[
	[5,3,1],[6,2,9],[4,7,0],[0,1,4],[6,5,3],[7,2,9],
	[1,7,0],[8,4,2],[2,3,5],[3,1,8],[5,6,8],[0,6,7]]
const LINES=[
	"邮袋里还有个空角，正好装一份。","等天凉了，炉边慢慢吃。","篮子我带了，别费纸包。",
	"今天最后一炉，想留给自己。","再跑一班船。回来得晚，先备着。","巡完小鸡的窝，才顾上自己。",
	"林边有块平石，正好当饭桌。","今天开窑。新盘子得有东西装。","写了半天小票，自己也来买一份。",
	"我有两只口袋，能分哥哥一半。","听完这一小节，再去钟楼。","水尺的影子都到桥那头了，该歇歇了。"]
const SOUND=[
	"每走到这儿，邮袋上的铜扣都要跟着碰两下。","这小节要是再多一拍，正好够我锯完一根榫。","果园从前也挂过一串。风大的夜里，听着它守霜。",
	"手指又在揉面了。听到这里，总想多按一下。","船离岸时，岸上就剩下这么一点声音。","听，鸡舍那头突然安静了。它们也在听。",
	"那节裂了口的竹子，竟然跟着你到家了。","窑里刚出炉的盘子，凉下来也会轻轻响。","我一直数到七就走神。今天总算听到了第八拍。",
	"这声我认得。上回我敲茶杯，陆笙还嫌我慢。","中间那一下没敲。留得好，让风进来。","雨停了还听得见。我都想再去读一回水尺。"]
const THANKS=[
	"这份%s放里层。零钱我压在盒盖下了。","这份%s我拿了。明儿带把锉，修修盒盖。","这份%s刚好。钱数过了，你也点点。",
	"这份%s归我。回去还赶得上那一炉。","船要开了，我先拎走%s，零钱搁这儿。","买份%s犒劳自己，免得又忙到忘记吃饭。",
	"%s我带走了。筐底的叶子给你垫回去。","就挑%s。把新盘子摆出来给你看看。","这份%s的钱搁这儿。今天我没带账本。",
	"这份%s我来付。今天轮到我请哥哥了。","我把%s带回钟楼。有人敲门时给他分点。","这份%s带去桥边，正赶上退潮。"]
const KEEP=[
	"昨天买的%s，我绕到邮局后面才舍得拆。","那份%s带回去，徒弟也分到一半。","你卖的%s，我把价钱写在篮底了。下回别找错钱。",
	"那份%s放在炉边，麦芽站了好一会儿。","昨天的%s在船上颠了一路，还好我扶着。","刚放下%s，小鸡就跟着我走。它们认得你的篮子。",
	"昨天把%s带进林子，白鹭一路跟到溪边。","昨天买的%s配上新烧的青盘子，挺好看。","昨天那笔%s的钱，你可记上了？我留着小票呢。",
	"那份%s，哥哥问我是不是在你窗下买的。","昨天带回去的%s旁边，一直搁着我的笛子。","把%s搁在图纸上，纸角总算不翘了。"]
const EMPTY=["","",""]
const MID=[1,1,1]
static func enabled(g):
	return int(g.story.m)>=3
static func at(g):
	return enabled(g) and g.bay.active=="A" and g.bay.xz(g.hero.position).distance_to(PORT)<1.41
static func state(g):
	var s=g.story.get("stoop",{})
	return s if s is Dictionary else {}
static func slots(g):
	var r=state(g).get("slots",EMPTY)
	if not r is Array or r.size()!=3:return EMPTY.duplicate()
	var clean=[]
	for id in r:clean.append(id if id in IDS else "")
	return clean
static func levels(g):
	var r=state(g).get("levels",MID)
	if not r is Array or r.size()!=3:return MID.duplicate()
	return r.map(func(v):return clampi(int(v),0,2))
static func style(g):
	return clampi(int(state(g).get("style",0)),0,2)
static func till(g):return maxi(int(state(g).get("till",0)),0)
static func visits(g):
	var d=state(g)
	return (d.get("guests",[]) as Array).map(func(n):return int(n)) if int(d.get("day",-1))==g.day else []
static func history(g):return state(g).get("receipts",[])
static func name(id):
	return GOODS[IDS.find(id)] if id in IDS else "空盘"
static func price(id,level):
	if id not in IDS or level not in range(3):return 0
	return roundi(float(PRICE[IDS.find(id)])*[.82,1.14,1.42][level])
static func spare(g,id):
	return Food.sale(g,id) if id in IDS else 0
static func unlocked(g,i):
	var b=g.bay
	if i not in range(12) or i==b.residents.housed or i==b.outing.partner or i in b.lunch.group:return false
	if g.story.m in [19,20,21,22] and i==[11,4,10,0][int(g.story.m)-19]:return false
	if g.story.m in [14,17] and i==8:return false
	if g.book.parcel_person()==i:return false
	return true
static func plays(g):
	return Music.data(g).get("chime",false) and not Music.stored(g).is_empty()
static func hears(g,i):
	if not plays(g):return false
	if i==9 and Music.duet(g):return true
	var t=Music.ACTORS.find(i)
	return t>=0 and Music.stored(g).slice(t*8,t*8+8).count(-1)!=8
static func lineup(g):
	var busy=visits(g)
	var result=[]
	var m=[3,6,10,9]
	var saved=Music.response(g)
	if not saved.is_empty():m.push_front(int(saved.id))
	for i in m:
		if hears(g,i) and unlocked(g,i):
			if i not in busy:result.append(i)
			break
	for j in 12:
		if result.size()+busy.size()>=3:break
		var i=posmod(g.day*7+1+5*j,12)
		if i not in result and i not in busy and unlocked(g,i):result.append(i)
	return result.slice(0,maxi(0,3-busy.size()))
static func wish(g,i):
	var primary=FAV[i][posmod(g.day+i,3)]
	var other=([9,5,7,4] if Music.wet(g) else [3,2,1,6,0])[posmod(i+g.day,4 if Music.wet(g) else 5)]
	if other==primary:other=FAV[i][posmod(g.day+i+1,3)]
	return [IDS[primary],IDS[other]]
static func regular(g,i):
	return int(state(g).get("regular",{}).get(str(i),0))
static func cap(g,i):
	return 2 if hears(g,i) or regular(g,i)>=2 else 1
static func choose(g,i,ids,tags):
	var needs=wish(g,i)
	var best=-1
	var high=-1
	for j in 3:
		if ids[j]=="":continue
		var rank=needs.find(ids[j])
		var tier=int(tags[j])
		if tier>cap(g,i) or (rank<0 and tier>0):continue
		var score=(3-rank if rank>=0 else 0)*10-tier
		if score>high:
			high=score
			best=j
	return best
static func commit(g,old):
	if g.save_game():return true
	g.market_restore(old)
	return false
static func stock(g,ids,tags,cloth):
	if not at(g) or not ids is Array or not tags is Array or ids.size()!=3 or tags.size()!=3 or not cloth is int or cloth not in range(3):return false
	for j in 3:
		if ids[j]!="" and ids[j] not in IDS:return false
		if not tags[j] is int or tags[j] not in range(3):return false
	var previous=slots(g)
	for id in IDS:
		if ids.count(id)-previous.count(id)>spare(g,id):return false
	var old=g.market_snapshot()
	for id in IDS:
		var diff=previous.count(id)-ids.count(id)
		if diff!=0:g.change_item(id,diff)
	var d=state(g)
	d.slots=ids.duplicate()
	d.levels=tags.duplicate()
	d.style=cloth
	g.story.stoop=d
	return commit(g,old)
static func pay(b,n):
	var g=b.game
	var i=n.id
	var lane=b.stoop
	if not enabled(g) or not unlocked(g,i) or i!=lane.who or lane.phase!="look" or n.at.distance_to(lane.buy)>.18:return {}
	var list=visits(g)
	if i in list or list.size()>=3:return {}
	var ids=slots(g)
	if ids==EMPTY:return {}
	var old=g.market_snapshot()
	var tags=levels(g)
	var j=choose(g,i,ids,tags)
	var id=ids[j] if j>=0 else ""
	var gold=price(id,tags[j]) if j>=0 else 0
	var d=state(g)
	var song=hears(g,i)
	var reason=""
	if j<0:
		var fav=wish(g,i)
		reason="没带够零钱" if fav[0] in ids or fav[1] in ids else "今天想买"+name(fav[0])
	elif id not in wish(g,i):reason="邻里价，顺手捎一份"
	elif song:reason="听见熟悉的曲子"
	elif regular(g,i)>=2:reason="常客又来了"
	else:reason="正好是想买的"
	var rec={"day":g.day,"time":int(g.clock*60.),"who":i,"item":id,"slot":j,"gold":gold,"note":reason,"heard":song,"level":tags[j] if j>=0 else -1}
	list.append(i)
	d.day=g.day
	d.guests=list
	d.till=till(g)+gold
	if j>=0:
		if not d.has("regular"):d.regular={}
		d.regular[str(i)]=regular(g,i)+1
		ids[j]=""
		d.slots=ids
		d.total=int(d.get("total",0))+gold
	if not d.has("receipts"):d.receipts=[]
	d.receipts.push_front(rec)
	if d.receipts.size()>18:d.receipts.pop_back()
	g.story.stoop=d
	return rec if commit(g,old) else {}
static func collect(g):
	if not at(g) or till(g)==0:return 0
	var old=g.market_snapshot()
	var value=till(g)
	state(g).till=0
	g.gold+=value
	if not commit(g,old):return 0
	return value
static func memory(g,i):
	for entry in history(g):
		if int(entry.day)<g.day-1:break
		if i!=int(entry.who) or entry.item=="":continue
		if int(entry.day)==g.day-1:return KEEP[i]%name(entry.item)
		return "我把买"+name(entry.item)+"的钱放进木盒了。"+("那段曲子，走到桥上还在跟着哼。" if entry.heard else LINES[i])
	return ""
