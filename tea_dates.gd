extends RefCounted

const LABEL=["喝茶","画杯"]
const PEOPLE=preload("res://town.gd").PEOPLE
# The invitation and the recollection are paired, so a return visit can
# reveal something new without changing the original story or rewards.
const LINES=[
	[["聊聊寄不出的信", "有封信退了三次，最后寄到一条船上。收信人说，船就是他的家。"], ["画一封飞信", "我一直想给信封添双翅膀。现在它停在你家了。"]],
	[["听听木头的年纪", "早上刨开一截旧木料，里面还藏着我年轻时钉进去的铜钉。"], ["描一圈年轮", "最窄的那一圈是旱年。树没长高，可根扎得很深。"]],
	[["说起第一筐橘子", "头一年卖橘子，秤砣忘在家里。我就和人家一颗一颗地换鸡蛋。"], ["画一颗蜜橘", "闻到橘子味了吗？我刚才剥了一个，手指上还有香气。"]],
	[["聊聊清晨的炉火", "第一次独自守炉，我天没亮就烧上了火。全街的鸡都跟着早起。"], ["描一穗麦子", "铺子的第一块招牌也是麦穗。那年我还得踩着凳子才够得着。"]],
	[["听船靠岸的声音", "雾里看不清栈桥，我靠岸边那家人的捣蒜声找到了码头。"], ["给白帆找阵风", "我第一次撑船，帆半天不动。后来才知道，得斜着接风。"]],
	[["问问药箱里的糖", "这颗糖原本留给小病人。第一次给白鹭包扎时，我自己先吃了。"], ["给雏鸡画像", "我给一只雏鸡绑过夹板。拆掉那天，它追了我半个院子。"]],
	[["找一只迟归的鹭", "我等到天黑，它却从我背后的树上飞了下来。原来我们一起等了半天。"], ["画一只白鹭", "让我再看一眼。记住它收起翅膀的样子，比记住它飞起来难多了。"]],
	[["说说窑里的一声响", "夜里窑门一响，我还以为全碎了。开窑才知道，是釉面开了细纹。"], ["试一笔海青釉", "第一只杯子烧成了灰色。后来才发现，阴天的海正是那个颜色。"]],
	[["听码头的旧规矩", "从前开会，最后一班船总赶不上。后来干脆把凳子搬到栈桥上。"], ["刻一枚印章", "开会那天漏带公章，大家轮流按手印。那张纸我一直收着。"]],
	[["交换一个藏身处", "哥哥一直以为我躲在面粉袋后头。其实从楼梯底下能看见整间铺子。"], ["放一只纸鸢", "我的风筝飞过屋顶，才发现屋脊上还挂着哥哥去年的那只。"]],
	[["听听钟声里的空拍", "两声钟之间留那么久，是给山那头的回声留个位置。"], ["画一口晨钟", "早班船听见第一声就走。等我敲完，船已经小得像颗豆子。"]],
	[["说说水尺上的刻痕", "有道刻痕比历年的水位都高。父亲说，那是他给我量的身高。"], ["留一颗潮珠", "退潮以后，石缝里总剩几颗亮晶晶的小水珠，像海忘了带走的东西。"]]
]

static func booked(g):
	var t=g.tea.data(g)
	if int(t.get("tomorrow",0))!=g.day+1:return -1
	var id=int(t.get("booked",-1))
	return id if id in range(12) else -1

static func today(g):
	var t=g.tea.data(g)
	if int(t.get("plan_day",-1))==g.day and int(t.get("plan_guest",-1))==g.tea.guest(g):
		var plan=int(t.get("plan_kind",-1))
		if plan in [0,1]:return plan
	return -1

static func schedule(g,id,kind):
	if id not in range(12) or kind not in [-1,0,1]:return false
	var patch={"booked":id,"tomorrow":g.day+1,"day":g.day,"guest":g.tea.guest(g),"state":g.tea.status(g),"next_kind":kind}
	var plan=current(g)
	if plan>=0:patch.merge({"plan_day":g.day,"plan_guest":patch.guest,"plan_kind":plan})
	return g.tea.commit(g,patch)

static func cancel(g,id):
	if id<0 or booked(g)!=id:return false
	return g.tea.commit(g,{"booked":-1,"tomorrow":-1,"next_kind":-1})

static func current(g):
	var t=g.tea.data(g)
	var plan=today(g)
	if plan>=0:return plan
	if int(t.get("tomorrow",-1))==g.day and int(t.get("booked",-1))==g.tea.guest(g):
		var k=int(t.get("next_kind",-1))
		if k in [0,1]:return k
	return -1

static func mask(t,id):
	var bits=t.get("moments",{})
	return int(bits.get(str(id),0))&3 if bits is Dictionary else 0

static func mark(t,id,kind,day):
	var bits=t.get("moments",{})
	if not bits is Dictionary:bits={}
	bits=bits.duplicate()
	bits[str(id)]=mask(t,id)|(1<<kind)
	t.moments=bits
	t["shared_"+str(kind)]=day

static func done(g,k):
	return k in [0,1] and int(g.tea.data(g).get("shared_"+str(k),-1))==g.day

static func reply(g,id,k):
	if current(g)==k and done(g,k):return LINES[id][k][1]
	return ""
