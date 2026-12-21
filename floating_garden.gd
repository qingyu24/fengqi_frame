extends RefCounted
# The grower's book keeps the order of the crates. Only its last row can be
# outstanding. Days come from the farm save, never from the device clock.
const KINDS=["tsd","bsd","psd"]
const TONES=["d64e30","c53050","ea9421"]
const LETTER=[
	"娘说番茄酸，一颗也没尝。\n等我收完绳子，案板上只剩下蒂。\n她把最大的一颗藏进了你的纸袋。",
	"草莓贴着船舷开花。\n早上有只蜂落在我袖子上，一直跟到桥下。\n最红的这两颗，一颗给你，一颗我吃了。",
	"瓜藤攀上了晾衣绳。娘把两件衬衫往旁边挪，\n还用旧围裙给瓜缝了个吊床。\n这个瓜，连围裙一起送你。"]
var raft
var envelope
var garden_key=""
var time=0.
var flight=-1.
var origin=Vector3.ZERO
var retry=0.
var recent=0.
var wait_at=0.
var last_date=-1


static func rows(r):
	var list=r.get("crates",[])
	if not list is Array or list.size()>3:return []
	var used=[]
	for entry in list:
		if not entry is Dictionary or not entry.get("seed","") in KINDS or entry.seed in used:return []
		if not typeof(entry.get("day")) in [TYPE_INT,TYPE_FLOAT] or entry.day<2:return []
		if not entry.get("sent") is bool or not entry.get("picked") is bool:return []
		if entry.picked and not entry.sent:return []
		if not entry.picked and used.size()!=list.size()-1:return []
		used.append(entry.seed)
	return list

static func waiting(r):
	var list=rows(r)
	return not list.is_empty() and list.back().get("picked",false)!=true

static func left(g,r):
	var list=rows(r)
	if list.is_empty():return 0
	var row=list.back()
	return maxi(0,int(row.day)+int(g.CROP[row.seed][2])-g.day)

static func due(g,r):
	if int(r.get("copy",0)) not in [1,2] or g.story.m==22:return false
	var placed=r.get("placed",r.get("day",g.day))
	if typeof(placed) not in [TYPE_INT,TYPE_FLOAT] or g.day<=placed:return false
	if not r.get("invited",false):return true
	return waiting(r) and not rows(r).back().get("sent",false) and left(g,r)==0

static func landing(r):
	return Vector2(.26,-1.25) if r.copy==1 else Vector2(4.92,-1.03)

static func mail(g,r):
	if not due(g,r):return false
	var next=r.duplicate(true)
	if next.get("invited",false):next.crates.back().sent=true
	else:next.invited=true
	return store(g,r,next)

static func store(g,old,next):
	g.story.river_post=next
	if g.save_game():return true
	g.story.river_post=old
	return false

static func send(g,seed):
	var r=g.bay.water_post.record(g)
	if not r.get("invited",false) or not seed in KINDS or g.stock(seed)<=0:return false
	var list=rows(r)
	if not r.get("crates",[]) is Array or waiting(r) or list.size()>=3 or list.size()!=r.get("crates",[]).size():return false
	for e in list:
		if e.seed==seed:return false
	var next=r.duplicate(true)
	next.crates=list.duplicate(true)
	next.crates.append({"seed":seed,"day":g.day,"sent":false,"picked":false})
	g.change_item(seed,-1)
	if store(g,r,next):return true
	g.change_item(seed,1)
	return false

static func collect(g):
	var r=g.bay.water_post.record(g)
	if not waiting(r) or not r.crates.back().get("sent",false) or left(g,r)>0:return false
	var next=r.duplicate(true)
	next.crates.back().picked=true
	var id=next.crates.back().seed
	var food=g.CROP[id][1]
	var had=g.story.bag.has(food)
	g.change_item(id,1)
	var amount=2 if next.crates.back().get("bee",false)==true else 1
	g.change_item(food,amount)
	if store(g,r,next):return true
	g.change_item(id,-1)
	g.change_item(food,-amount)
	if not had:g.story.bag.erase(food)
	return false

func drop_letter(b,r,n):
	if not mail(b.game,r):
		retry=8.
		return
	n.rest=8.
	n.out=false
	n.heading=atan2(b.water_post.porch.position.x-n.at.x,b.water_post.porch.position.z-n.at.y)
	origin=n.actor.position+Vector3(0.,1.27,.08)
	flight=0.
	recent=6.
	if origin.distance_to(b.game.hero.position)<8.:
		b.game.sounds.play("ding",-14.,1.06)

func parcel(g):
	envelope=g.group(g)
	g.box(envelope,0,0,0,.58,.38,.08,"fff6cf")
	for s in [-1,1]:
		g.rod(envelope,Vector3(.26*s,.15,.055),Vector3(0.,-.028,.055),.023,"ac6d4d")
	g.ball(envelope,0.,-.016,.071,.127,.13,.042,"c8442a")
	g.batch(envelope)

func crate(g,a,index,seed,days):
	var k=KINDS.find(seed)
	var p=g.group(a,Vector3((index-1)*.56,.18,0))
	g.box(p,0,0,0,.52,.24,.64,"835034")
	for y in [-.06,.058]:
		g.box(p,0,y,.33,.53,.092,.037,"c78041" if y<0 else "f4bf73")
	g.box(p,0,.125,0,.486,.045,.59,"55382d")
	for x in [-.196,.196]:g.ball(p,x,.063,.36,.039,.039,.03,"593729")
	# Raised rim, small stones and pegged corner joints.
	for side in [-1,1]:
		g.box(p,side*.24,.141,0,.045,.055,.66,"d89a56")
		g.box(p,0,.141,side*.308,.46,.055,.044,"ffbf73")
		g.box(p,side*.21,.012,.35,.037,.233,.026,"a36038")
	for j in 10:
		var x=sin(j*2.7)*.179
		var z=cos(j*4.5)*.232
		g.ball(p,x,.147,z,.04+.016*(j%3),.026,.048,"80503a" if j%2 else "694532")
	var full=days>=int(g.CROP[seed][2])
	var height=.14+.37*clampf(float(days)/g.CROP[seed][2],0.,1.)
	g.tube(p,0,.14+height*.5,0,.036,height,"427039")
	for j in (7 if full else 4):
		var yaw=j*2.4
		var leaf=g.group(p,Vector3(0,.152+height*(.42+.06*j),0))
		leaf.rotation.y=yaw
		var sz=.16 if days==0 else .306
		g.ball(leaf,.34*sz,.04,0,sz,.086,sz*.54,"90c54a" if j%2 else "448542").rotation.z=.47
		g.rod(leaf,Vector3(0,-.01,0),Vector3(.66*sz,.089,0),.012,"bbd570",.27)
	if full:
		for j in (1 if k==2 else 3):
			var x=0. if k==2 else .156*(j-1)
			var y=.31 if k==2 else .393+(j%2)*.135
			var size=[.195,.142,.36][k]
			var z=.23 if j!=1 else .13
			if k==2:
				for rib in 6:
					g.ball(p,.086*cos(rib*PI/3),y,.11+.086*sin(rib*PI/3),.228,.273,.23,TONES[k])
				z=.11
			else:
				g.ball(p,x,y,z,size,size,size,TONES[k])
				g.rod(p,Vector3(0,.64,0),Vector3(x,y+size*.44,z),.022,"5c923c")
				if k==1:
					for m in 5:
						var theta=m*1.257
						g.ball(p,x+.043*cos(theta),y+.043*sin(theta),z+.055,.012,.016,.012,"ffe4a3")
			for m in 5:
				var cap=g.group(p,Vector3(x,y+size*.442,z))
				cap.rotation.y=m*1.257
				g.ball(cap,size*.248,0,0,size*.436,.026,size*.166,"5f9d34").rotation.z=-.37
			g.ball(p,x,y+size*.46,z,size*.73,.052,size*.64,"347846")
			g.ball(p,x-.03,y+.03,z+size*.45,.024,.025,.018,"ffdc98")
	elif days>=2:
		g.rod(p,Vector3(0,.14+height,0),Vector3(.098,.245+height,.11),.022,"548c3a")
		for j in 5:g.ball(p,.098+.064*sin(j*1.257),.245+height+.065*cos(j*1.257),.11,.089,.091,.052,"fff5ce")
		g.ball(p,.098,.245+height,.149,.069,.068,.042,"ffba3f")

func rebuild(g,r):
	if is_instance_valid(raft):
		raft.hide()
		raft.queue_free()
	raft=null
	var list=rows(r)
	if list.is_empty():return
	raft=g.group(g)
	raft.name="FloatingGarden"
	for z in [-.31,0.,.31]:g.box(raft,0,-.03,z,1.93,.16,.29,"96643c")
	for x in [-.87,.87]:
		g.box(raft,x,.018,0,.069,.091,1.01,"edbe79")
		g.tube(raft,x,.112,.39,.085,.34,"815433")
		g.tube(raft,x,.281,.39,.073,.012,"d69453")
		for i in 3:g.tube(raft,x,.126+i*.03,.39,.106,.024,"ffd495")
	for j in list.size():crate(g,raft,j,list[j].seed,g.day-int(list[j].day))
	g.batch(raft)

func bob(dt):
	time+=dt
	raft.position=Vector3(9.51+.037*sin(time*1.42),-.214+.032*sin(time*2.1),2.42+.045*cos(time*1.6))
	raft.rotation=Vector3(.048*cos(time*1.83),-.115+.04*sin(time*.97),.039*sin(time*2.23))

func tick(b,r,dt):
	var g=b.game
	if int(r.get("copy",0)) not in [1,2]:
		if is_instance_valid(raft):raft.hide()
		if is_instance_valid(envelope):envelope.hide()
		garden_key=""
		if b.coast.raft_present:
			b.coast.raft_present=false
			b.coast.last=Vector2.INF
		return
	time+=dt
	recent=maxf(0.,recent-dt)
	var stamp=str(g.day)+"/"+str(rows(r).size())
	if garden_key!=stamp:
		rebuild(g,r)
		b.coast.raft_present=is_instance_valid(raft)
		b.coast.last=Vector2.INF
		garden_key=stamp
	if is_instance_valid(raft):
		raft.visible=g.hero.position.distance_to(Vector3(9.56,0,2.19))<15.
		bob(0.)
	if last_date!=g.day:
		last_date=g.day
		wait_at=0.
		flight=-1.
		retry=0.
	retry=maxf(0.,retry-dt)
	var n=b.residents.all[0]
	var available=n.slot==1 and b.residents.housed!=0 and b.outing.partner!=0 and not 0 in b.lunch.group and b.stoop.who!=0 and b.loaves.who!=0
	if available and retry<=0. and due(g,r) and n.at.distance_to(landing(r))<.82:
		wait_at+=dt
		if wait_at>=.69:
			drop_letter(b,r,n)
			r=g.story.river_post
			wait_at=0.
	else:wait_at=0.
	var ready=r.get("invited",false) and (not r.has("crates") or (waiting(r) and r.crates.back().get("sent",false)))
	if not ready:
		if is_instance_valid(envelope):envelope.hide()
		return
	if not is_instance_valid(envelope):parcel(g)
	var goal=b.water_post.porch.position+Vector3(.165,-.305,.157)
	envelope.visible=g.hero.position.distance_to(goal)<15.
	if flight>=0.:
		flight+=dt
		if flight>.76:flight=-1.
	var pct=1. if flight<0. else smoothstep(0.,.76,flight)
	envelope.position=origin.lerp(goal,pct)+Vector3.UP*(.45*sin(pct*PI)+.03*sin(time*3.))
	envelope.rotation=Vector3(-.35,.22,.18+.082*sin(time*2.)-sin(pct*PI)*.46)
