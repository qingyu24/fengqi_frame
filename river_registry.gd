extends RefCounted

const SHIPS=["青帆","银鱼","芦花","弦月","归雁"]
const NAMES=["程阿满","","柳青","","顾叔"]
const STOPS=["石阶","水尺","芦荡","灯亭","木桥"]
const VOICES=[
	"我家老二就在石阶顶上学会系鞋带。",
	"水尺那道红线，量的是我闺女的身高。",
	"我们睡觉的那扇窗，一推开就是芦荡。",
	"从舱里看月牙才是正的。灯亭就在窗外。",
	"桥边那两只木雁，我爹用铜丝补过翅膀。"]
const MASK=21 # Only households 0, 2 and 4 opted in to displaying a name.
static func labels(saved,legacy=1):
	var fallback=MASK if int(saved.get("choice",legacy))==0 else 0
	return int(saved.get("labels",fallback)) & MASK

static func count_bits(mask):
	var n=0
	for i in 5:
		if mask & (1<<i):n+=1
	return n

static func summary(mask):
	var n=count_bits(mask)
	if n==0:return "五只碗都留船纹"
	return ["","一户署名，四户留船纹","两户署名，三户留船纹","三户署名，两户留船纹"][n]

static func sequence(record,fallback):
	var order=record.get("order",[])
	if not order is Array or order.size()!=5:return fallback.duplicate()
	var ids=[]
	for i in order:
		if typeof(i) not in [TYPE_INT,TYPE_FLOAT] or i!=int(i) or int(i) not in range(5) or int(i) in ids:return fallback.duplicate()
		ids.append(int(i))
	return ids

static func seen(game,i):
	return (int(game.story.get("ferry",{}).get("met",0)) & (1<<i))!=0

static func memory(game,i):
	var r=game.story.get("ferry",{}).get("replies",{}).get(SHIPS[i],{})
	if not r.is_empty():
		var source=preload("res://creek_plan.gd")
		return source.MEAL[i] if r.get("meal",false) else source.PERSONAL[i]
	if seen(game,i):return "你靠过这家的船。"+VOICES[i]
	return VOICES[i]

static func survey(game):
	var path=game.story.get("tides",{}).get("photo",{}).get("channel",[])
	var shore=preload("res://creek_plan.gd").bank(path)
	return ("旧泊位图" if shore=="" else shore+"引水图")
