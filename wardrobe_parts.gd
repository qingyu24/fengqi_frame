extends RefCounted
# Save stable palette indexes, never GPU resources or scene node references.
const CHOICES={
	"body":["女","男"],
	"hat":["花边草帽","果园帽","莓果贝雷","春日花环","不戴帽子"],
	"cloth":["晴空蓝","苔藓绿","柿子橙","浆果红","暮光紫","烟灰蓝"],
	"top":["燕麦白","杏子黄","薄荷绿","海盐蓝","樱花粉","葡萄紫"],
	"skin":["暖杏","牛奶","蜜桃","蜂蜜","栗子","可可"],
	"hair":["栗棕","墨黑","枫红","麦金","雾蓝","藕粉"],
	"eyes":["琥珀","翠绿","海蓝","黑茶","丁香","橄榄"],
	"specs":["不戴眼镜","深茶圆框","金丝圆框","蓝莓方框"],
	"bag":["焦糖","松绿","珊瑚","靛蓝","燕麦","缃黄"]
}
const NAMES={"body":"形象","hat":"帽子","cloth":"背带裤","top":"上衣","skin":"肤色","hair":"发色","eyes":"瞳色","specs":"眼镜","bag":"背包"}
const COLOR={
	"cloth":["407da3","40816b","d88134","b24854","8062a6","3a5063"],
	"top":["fff0cd","ffc952","95dbb7","9fd9f2","faaca8","c7a8ea"],
	"skin":["ffbd89","ffe2c8","ffceac","e39a66","b46a49","80422f"],
	"hair":["61301e","241b1c","a74327","eaa648","4e6586","c16c74"],
	"eyes":["b15a29","239574","3c8dcc","493023","9869c2","91a432"],
	"specs":["fff4d3","62361e","e2ac3d","354268"],
	"bag":["b86630","35786a","d7513c","445f95","eed5a1","f0a72f"]
}
const ACCESSORIES=["e44026","edaf48","2a987b","527faf","dc647a","9570b7"]

static func normalize(config,gender):
	var d={}
	if not config is Dictionary:config={}
	for key in CHOICES:
		var src=config.get(key)
		var fallback=1 if gender=="男" and key in ["body","hat"] else 0
		var valid=(src is int or src is float) and is_finite(src) and src>=0 and src<CHOICES[key].size() and src==int(src)
		d[key]=int(src) if valid else fallback
	return d

static func shade(hex,amount):
	var c=Color(hex)
	return (c.lightened(amount) if amount>0 else c.darkened(-amount)).to_html(false)

static func palette(d):
	var paint={}
	var base=COLOR.skin[d.skin]
	paint["ffbd89"]=base
	paint["ee8d62"]=Color(base).lerp(Color("a13c24"),.38).to_html(false)
	paint["ed8c55"]=Color(base).lerp(Color("bd4427"),.37).to_html(false)
	paint["ac5433"]=shade(base,-.44)
	base=COLOR.hair[d.hair]
	if d.hair!=0:
		paint["61301e"]=base
		paint["49241a"]=base
		paint["784129"]=shade(base,.15)
	if d.cloth!=0:
		base=COLOR.cloth[d.cloth]
		for entry in [["356581",-.11],["416985",-.07],["31576c",-.17],["5587a1",.11],["81b1bf",.34],["3a7497",-.01],["528bb0",.13],["99c0ce",.48],["397090",-.08]]:
			paint[entry[0]]=shade(base,entry[1])
	if d.top!=0:
		base=COLOR.top[d.top]
		for entry in [["fff0cd",0.],["efc687",-.19],["fff7dc",.38],["fff8dc",.34],["fdf4de",.45]]:
			paint[entry[0]]=shade(base,entry[1])
		var trim=ACCESSORIES[d.top]
		for entry in [["d93523",-.18],["c33822",-.1],["f05a28",.16],["d73d23",-.045],["c43e1d",-.19],["f46d27",.04],["cf3d17",-.12],["ea531d",.04],["d34520",-.08],["ff8532",.19]]:
			paint[entry[0]]=shade(trim,entry[1])
	if d.eyes!=0:
		base=COLOR.eyes[d.eyes]
		paint["502416"]=shade(base,-.34)
		paint["b15a29"]=shade(base,.18)
	if d.bag!=0:
		base=COLOR.bag[d.bag]
		paint["693925"]=shade(base,-.33)
		paint["8a432c"]=shade(base,-.22)
		paint["b86630"]=base
	return paint

static func glasses(g,id):
	if id==0:return
	var c=COLOR.specs[id]
	var r=.162 if id!=3 else .153
	var ratio=1. if id!=3 else .84
	var thick=.011 if id==2 else .017
	for side in [-1,1]:
		var pos=Vector3(side*.201,-.016,.554)
		var rot=Vector3(PI*.5,.345*side,0.)
		var band=[[-.012,r-thick],[-.012,r+thick*.6],[0.,r+thick],[.012,r+thick*.6],[.012,r-thick],[0.,r-thick*1.25],[-.012,r-thick]]
		var first=g.vertex.size()
		g.turn(pos,band,c,Vector3(1,1,ratio),rot,28)
		if id==3:
			# Flatten the middle of each side, leaving rounded corners.
			var m=Basis.from_euler(rot)
			var cm=g.rest[g.idx]+pos
			for i in range(first,g.vertex.size()):
				var u=m.transposed()*(g.vertex[i]-cm)
				u.x*=1.22-.18*pow(u.x/r,2.)
				u.z*=1.22-.18*pow(u.z/(r*ratio),2.)
				g.vertex[i]=cm+m*u
		g.oval(side*.442,-.014,.322,.034,.041,.428,c,0,0,-side*.437,10)
		g.oval(side*.363,-.009,.505,.06,.038,.04,c)
		g.oval(side*.36,-.009,.527,.021,.022,.015,"ffdc88")
	g.oval(0,.011,.612,.129,.029,.036,c)

static func beret(g):
	var p=Vector3(-.031,.323,-.052)
	var angle=Vector3(-.108,.035,-.167)
	g.turn(p,[[-.101,0],[-.073,.45],[-.012,.546],[.025,.57],[.091,.636],[.144,.635],[.207,.579],[.279,.46],[.339,.257],[.37,0]],"be3443",Vector3.ONE,angle,32)
	g.turn(p,[[-.018,.521],[-.024,.564],[.006,.578],[.033,.574],[.047,.548]],"7a2536",Vector3.ONE,angle,32)
	g.oval(.017,.712,-.097,.105,.125,.11,"812531",-.2,0,0,11)
	for side in [-1,1]:
		g.oval(.296+side*.047,.419,.49-side*.028,.127,.135,.083,"ff8d45",side*.26)
		g.oval(.268+side*.043,.442,.523-side*.028,.023,.025,.021,"fff3ce")
	g.oval(.365,.522,.437,.09,.17,.068,"5a9d4c",-.8)
	g.oval(.267,.525,.492,.09,.166,.069,"99bc42",.67)
	g.oval(.314,.495,.485,.035,.11,.046,"6d652d")

static func garland(g):
	var p=Vector3(0,.328,-.054)
	var angle=Vector3(-.085,0,.021)
	g.turn(p,[[-.035,.446],[-.027,.525],[.006,.568],[.043,.546],[.052,.50],[.059,.431]],"5f8b36",Vector3.ONE,angle,28)
	for i in 14:
		var a=i*TAU/14.
		var fwd=Vector3(sin(a),0,cos(a))
		var side=Vector3(cos(a),0,-sin(a))
		var c=p+fwd*.553+Vector3.UP*(.033+.04*cos(a)+.023*sin(i*2.))
		var n=c+side*.105
		g.oval(n.x,n.y+.05,n.z,.103,.215,.089,"90ab35",-.86,0,a,9)
		for j in 6:
			var b=TAU*j/6.
			var v=c+side*.058*cos(b)+Vector3.UP*.057*sin(b)
			g.oval(v.x,v.y,v.z,.122,.075,.067,["fff7d9","ff9866","ffd563","fcf1df"][i%4],b,0,a,8)
		c+=fwd*.047
		g.oval(c.x,c.y,c.z,.087,.091,.061,"ed8c22",0,0,a,9)
