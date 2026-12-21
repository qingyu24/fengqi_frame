extends RefCounted
const NAMES=["金麦穗","橘子花","薄荷结","潮贝夹"]
const ASK=["收下小鸡面包，何满会送面团一枚金麦穗。","许婆说，凑三枚橘子熬一罐橘子酱，再带桂圆来。","林岫想知道青豆吃不吃香草。喂它一份，下回告诉她。","钓到鱼，选一次放流。下回带小舟来听船工的故事。"]
const AGAIN=["","桂圆闻到了橘皮香。带它回果园小屋看看。","青豆嘴边还沾着薄荷，带它回护林屋见林岫。","小舟还在找那条放走的鱼。陪它去渔具屋听汽笛。"]
const STORY=["面团认了半天，也没认出自己。何满把金麦穗别在它耳边。","「我头回熬酱，把锅底都烧穿了。」许婆笑着给桂圆别上橘子花。","「原来冲着薄荷来的，早说呀。」林岫给青豆系了个薄荷结。","「我放的那条，隔了三年才又见到。」船工的潮贝夹，给小舟戴刚好。"]
const LATER=["","许婆把火拨小了一点。「上回你那罐酱，留了几瓣皮？」","薄荷沿着水沟，已经长到门槛了。林岫说，给青豆留的那丛别拔。","那条鱼还没回来。船工却多备了一张凳子，陪你等潮。"]

static func record(g,i):
	var d=g.story.get("life")
	if not d is Dictionary or not d.get("birds") is Array or i not in range(d.birds.size()):return {}
	var row=d.birds[i]
	return row if row is Dictionary else {}

# Included in the caller's inventory transaction, so a failed cook, meal or
# release never advances the story. Only memories after meeting the shop count.
static func remember(g,i):
	var r=record(g,i)
	if r.get("owned")==true and r.get("visits",0)>0 and r.get("keepsake")!=true:
		r.recall=true

static func unlock(g,i,loaf):
	var r=record(g,i)
	if r.get("keepsake")==true or not (loaf if i==0 else r.get("recall")==true):return
	r.keepsake=true
	r.wearing=true
	r.erase("recall")

static func worn(r):
	return r.get("keepsake")==true and r.get("wearing",true)==true

static func hint(r,i):
	if r.visits<1 or r.get("keepsake")==true:return ""
	return AGAIN[i] if i>0 and r.get("recall")==true else ASK[i]

# A small joint on the skull follows head turns and pecking. The ornament
# shares the feather mesh and material, including on the low detail rig.
static func model(r,i):
	match i:
		0:
			r.oval(0,.025,0,.022,.248,.023,"9a5826",0.,0.,0.,7)
			for j in 3:
				for side in [-1,1]:
					r.oval(.033*side,.007+.048*j,.012,.047,.092,.043,"e49b21" if j==0 else "ffc44b",-.62*side,0.,0.,8)
			r.oval(0,.166,0,.05,.084,.036,"ffcf5e")
			for side in [-1,1]:
				r.oval(side*.045,-.039,.025,.111,.065,.052,"318f86",.38*side)
			r.oval(0,-.044,.047,.05,.05,.036,"175d5c")
		1:
			for side in [-1,1]:
				r.oval(.082*side,.062,0,.076,.158,.042,"39724a",-.86*side)
			for j in 5:
				var a=j*TAU/5.
				r.oval(.067*sin(a),.067*cos(a),.024,.09,.126,.053,"fff5d9",-a)
			r.oval(0,0,.066,.108,.107,.078,"ff970d")
			r.oval(-.017,.017,.104,.025,.024,.012,"fff2a0")
		2:
			for side in [-1,1]:
				r.oval(.046*side,-.06,0,.055,.141,.029,"167764",.46*side)
				r.oval(.074*side,.048,.016,.126,.174,.056,"238d70",-.88*side)
				r.oval(.075*side,.05,.045,.021,.119,.014,"8cd981",-.88*side)
			r.oval(0,0,.055,.082,.082,.058,"f25959")
			r.oval(-.013,.014,.083,.023,.023,.013,"fffadc")
		3:
			for j in range(-3,4):
				r.oval(j*.033,.021-abs(j)*.01,.012,.056,.19,.047,"fb9a8f" if j%2 else "ffe0b0",-.236*j)
			r.oval(0,-.064,.044,.119,.062,.037,"c9545c")
			r.oval(0,-.067,.072,.067,.067,.054,"fffaf0")
