extends RefCounted

const LABEL=["柿红","湖蓝"]
const DYE=["df492f","137ea5"]
const LIGHT=["ff8960","60dbde"]
const LATER=[
	"你看，贝壳就留在邮袋扣上了。昨晚摸黑找钥匙，手一碰，就听见它响。包贝壳的布，我裁了两朵花。",
	"新刨把还没上漆。今早顺手一推，木花卷了这么长。瞧，我照着它的样子卷了两朵布花。",
	"昨晚手又僵了，好在那橘子一掀就开。我把皮摊在窗台上，照着它裂开的样子剪了两朵花。",
	"你那枚蛋刷了六只面包。最后一只颜色浅，我留着自己吃了。包蛋的布还够做两朵花。",
	"船一靠岸，我才想起还有半块面包。坐在缆桩上，慢慢嚼完了。包面包的布也没扔，你看。",
	"茶泡好了，居然一趟出诊也没有。我坐到杯底凉透，正好把这两朵花的边都缝完。",
	"坐垫还差一圈。试坐了一会儿，有只小鹭竟然踩到我鞋上。没敢动，手里这块布都捻成了花。",
	"杯沿那粒云母留下来了。得把杯子转到一个角度才看得见。花心这颗扣子也一样，你侧过来看。",
	"手上的墨洗净了，账簿上又多了滴番茄汁。我拿包番茄的布剪了两朵花，试过了，挡不住。",
	"我吃了最大的那颗。哥哥以为我没给他留，翻了半天篮子。喏，包莓子的布让我先抢到了。",
	"铜矿压在谱子上，昨晚风大，一页也没翻。我腾出一只手来，跟着拍子折了两朵花。",
	"那块石头压得住图纸了。收工才发现，布上印了一小段河道。我沿着弯儿剪，刚好一人一朵。"
]

static func active(r,day):
	var sent=int(r.get("gave",0))
	if sent<1 or sent>day:return -1
	var k=r.get("flower_cloth" if day>sent else "flower_old",-1)
	return int(k) if typeof(k) in [TYPE_FLOAT,TYPE_INT] and (k==0 or k==1) else -1

static func pin(rig,bone,k,side):
	var old=rig.get_node_or_null("ClothFlower")
	if old:
		if old.get_meta("color")==k:return
		rig.remove_child(old)
		old.queue_free()
	if k<0:return
	var socket=BoneAttachment3D.new()
	socket.name="ClothFlower"
	socket.set_meta("color",k)
	rig.add_child(socket)
	socket.bone_idx=bone
	var m=preload("res://hearth_prop.gd").new(true)
	for a in [-.59,.59]:
		m.pod(Vector3(.059*sign(a),-.068,0),Vector3(.029,.078,.016),"387863",Vector3(0,0,a))
	for j in 6:
		var a=j*PI/3
		var v=Vector3(-sin(a),cos(a),0)
		m.pod(v*.056,Vector3(.045,.059,.03),DYE[k],Vector3(0,0,a))
		m.pod(v*.049+Vector3.BACK*.019,Vector3(.022,.042,.016),LIGHT[k],Vector3(0,0,a))
	m.pod(Vector3.BACK*.04,Vector3(.041,.041,.029),"ffcd58")
	m.pod(Vector3(-.009,.012,.066),Vector3.ONE*.012,"fff5d9")
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=.86
	var flower=m.bake(socket,mat,false)
	flower.position=Vector3(side*.133,.302,.242)
	flower.rotation.y=side*.37

static func dress(g,n):
	var who=preload("res://town.gd").PEOPLE[n.id][0]
	pin(n.actor.rig,n.actor.chest,active(g.story.friends.get(who,{}),g.day),1)

static func wear(g):
	var id=int(g.story.get("lapel",-1))
	pin(g.pilot,g.chest,id%2 if id in range(24) else -1,-1)

static func toggle(g,i,r,remove=false):
	var k=active(r,g.day)
	if k<0 or not g.bay.resident_near(i):return false
	var old=g.market_snapshot()
	var id=i*2+k
	g.story.lapel=-1 if remove or int(g.story.get("lapel",-1))==id else id
	if not g.save_game():
		g.market_restore(old)
		return false
	wear(g)
	return true

static func parcel(g,p,k):
	g.ball(p,0,0,0,.45,.32,.37,DYE[k])
	for s in [-1.,1.]:
		g.ball(p,s*.085,.015,0,.234,.306,.353,LIGHT[k]).rotation.z=-s*.35
		g.ball(p,s*.081,.169,0,.206,.084,.088,"ffdfa0").rotation.z=s*.49
		g.ball(p,s*.093,.057,.143,.048,.235,.046,"fff2c7").rotation.z=s*.68
	g.ball(p,0,.148,.021,.122,.103,.111,"ffb638")
	for j in 5:
		var a=j*TAU/5
		g.ball(p,.044*sin(a),.044*cos(a),.187,.057,.057,.026,"fff8df")
	g.ball(p,0,0,.202,.054,.054,.024,"ffab32")
