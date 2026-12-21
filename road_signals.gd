extends RefCounted
const Dates=preload("res://tea_dates.gd")
const Visit=preload("res://cup_visit.gd")
const LABEL=["挥两下手","点两下头","握拳打气"]
const TEA=[
	"有封信终于上了船。","那棵老树又长了一圈。","今年第一筐橘子甜了。","今天没吵醒那群鸡。","听，是岸上的铃声。","那只小鹭能飞了。",
	"今天我先看见它了。","窑里又响了一声。","末班船赶上了！","我的秘密还在吧？","听到山那头的回声没？","水尺上又添了一笔。"]
const CUP=[
	"信封也想出去走走。","年轮又多一圈了。","风里有橘子味。","麦穗低头啦。","顺风，老朋友。","小家伙跑得真快。",
	"白鹭又落下来了。","今天的海像釉色。","那枚章我带着呢。","风筝飞过屋脊啦！","钟声刚好响两下。","潮水留下了珠子。"]

static func record(g,i):
	var data=g.tea.data(g).get("signals",{})
	return data.get(str(i),{}) if data is Dictionary else {}

static func style(g,i):
	var p=record(g,i)
	var kind=int(p.get("style",-1)) if p is Dictionary else -1
	return kind if kind in [0,1,2] else -1

static func available(g,i):
	if i not in range(12):return false
	var t=g.tea.data(g)
	return Dates.mask(t,i)!=0 or t.get("cups",{}).has(str(i))

static func motif(g,i):
	var item=g.tea.data(g).get("cups",{}).get(str(i),{})
	if not item is Dictionary or not item.has("yaw") or not item.get("pattern") is Dictionary:return ""
	return Visit.facing(Visit.details(item.pattern),Visit.angle(item))

static func line(g,i):
	var t=g.tea.data(g)
	var label=motif(g,i)
	if label!="":return "还记得那枚"+label+"吗？"
	if Dates.mask(t,i)&1:return TEA[i]
	return CUP[i]

static func recall(g,i):
	var label=motif(g,i)
	if label!="":return "今天路上又想起那只杯子了。你把"+label+"转到外面，一进门就能看见。以后隔着人群，咱们怎么打招呼？"
	if Dates.mask(g.tea.data(g),i)&1:return "还记得在你家喝茶那天吗？"+TEA[i]+"要是隔着街听不清，咱们约个手势吧。"
	return "还记得咱们一起烧的杯子吗？"+CUP[i]+"下回远远遇上，用什么手势打招呼好？"

static func change(g,i,k):
	if i not in range(12) or k not in [-1,0,1,2] or not available(g,i) or not g.bay.resident_near(i):return false
	var saved=g.tea.data(g).get("signals",{}).duplicate(true)
	if k<0:saved.erase(str(i))
	else:saved[str(i)]={"style":k}
	if not g.tea.commit(g,{"signals":saved}):return false
	g.bay.street.forget(i)
	return true

# Add the gesture after the normal pose so the feet, the occupied hand,
# eye contact and locomotion all stay under their original controllers.
static func blend(a,bone,target,weight):
	var q=a.rig.get_bone_pose_rotation(bone)
	a.rig.set_bone_pose_rotation(bone,q.slerp(Quaternion.from_euler(target),weight))

static func pose(a,k,t):
	if k<0 or t<0. or t>1.72:return
	var w=smoothstep(0.,.29,t)*(1.-smoothstep(1.31,1.72,t))
	var pulse=sin(clampf((t-.22)/1.11,0.,1.)*TAU*2.)
	var arm=a.arms[0]
	match k:
		0:
			blend(a,arm[0],Vector3(-.39,-.14,-1.86),w)
			blend(a,arm[1],Vector3(-.47,.04,-.65-.49*pulse),w)
			blend(a,arm[2],Vector3(-.15,0.,-.09+.33*pulse),w)
			blend(a,a.head,Vector3(-.12,.03,-.09),w)
		1:
			var nod=.5-.5*cos(TAU*2.*clampf((t-.19)/1.2,0.,1.))
			blend(a,a.head,Vector3(.37*nod-.135,0.,.035),w)
			blend(a,a.chest,Vector3(.13*nod,0.,.015),w)
			blend(a,arm[0],Vector3(-.23,0.,-.46),w)
			blend(a,arm[1],Vector3(-.46,0.,0.),w)
			blend(a,arm[2],Vector3.ZERO,w)
		2:
			blend(a,a.head,Vector3(-.21+.08*pulse,.03,.09),w)
			blend(a,arm[0],Vector3(-.79,.04,-.72),w)
			blend(a,arm[1],Vector3(-1.91-.25*pulse,.08,-.38),w)
			blend(a,arm[2],Vector3(.45,-.18,.45),w)
