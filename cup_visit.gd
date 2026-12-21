extends RefCounted
const PAINT=preload("res://teacup_paint.gd")
const WORDS=[
	"以前我把寄不出的信压在杯底。现在能找到人了，这只杯子总算可以用来喝茶。",
	"木工铺里，我给每件家具背后都留一道浅痕。过十年摸到，还能认出自己的手。",
	"我每年都挑一颗最甜的橘子留种。今天看见这杯子，倒想起第一棵树了。",
	"面团醒发那阵子，我常在门槛上喝茶。要是你也在，刚好赶得上第一炉。",
	"上次从你家回去，我给船上那架杯托加了道沿。风再大，两只杯子都稳得住。",
	"诊室窗台上也有一只这样的杯子。孩子们每来一次，就往里面放一颗小石头。",
	"看鸟的时候我总忘了喝茶。有回低头一看，杯里浮着一根白绒毛。",
	"那天开窑，我先听见你笑，才敢睁眼看颜色。我也有怕烧坏的时候。",
	"开会时，谁的茶凉了还没喝，谁就还有话没说。下回我要记得多等一会儿。",
	"上次我偷偷量过了。这只杯子刚好能装下我攒的弹珠，还能再放一颗。",
	"杯口轻轻一碰，尾音比钟声短。要是你也拿一只，我们就能试试二重奏。",
	"小时候下雨，我拿杯子接水，父亲拿尺量。我们家第一张雨量表就这么来的。"]

static func old(g,id):
	var entry=g.tea.data(g).get("cups",{}).get(str(id),{})
	return entry if entry is Dictionary and int(entry.get("day",0))>0 and int(entry.day)<g.day and entry.get("pattern") is Dictionary else {}

static func on_table(g,id):
	return int(g.tea.data(g).get("display",{}).get("guest",-1))==id

static func angle(entry):
	return wrapf(float(entry.get("yaw",-.087)),-PI,PI)

# Read the marks actually left on the fired mesh. A freehand line has
# packed points instead of a numeric stamp height.
static func details(pattern):
	var items=[]
	for m in PAINT.clean(pattern).marks:
		if m[2] is String:continue
		var label=PAINT.PERSONAL[int(m[0])-8] if m[0]>=8 else (PAINT.PERSONAL[int(pattern.guest)] if m[0]==0 else PAINT.LABELS[int(m[0])])
		items.append([label,TAU*(.5-m[1]/65535.)])
	return items

static func place(g,id,yaw):
	if not g.tea.is_hosting(g) or g.tea.guest(g)!=id or old(g,id).is_empty():return false
	var cups=g.tea.data(g).cups.duplicate(true)
	var item=cups[str(id)]
	item.yaw=wrapf(yaw,-PI,PI)
	return g.tea.commit(g,{"display":item.pattern.duplicate(true),"cups":cups})

static func facing(items,yaw):
	var nearest=.36
	var label=""
	for item in items:
		var gap=absf(wrapf(yaw-item[1],-PI,PI))
		if gap<nearest:
			label=item[0]
			nearest=gap
	return label
