extends RefCounted
const BARK="!7a4329"
const LIME="ecdfb0"
const BRASS="e9aa41"
const SPOTS={"rain":Vector3(-2.10,.847,-3.127),"well":Vector3(2.24,.623,-3.472)}
const FRUIT=[Vector3(-1.014,2.96,1.51),Vector3(1.096,2.80,1.468),Vector3(.091,2.52,1.57),Vector3(.83,1.923,1.55),Vector3(-1.19,2.115,1.523)]
var clusters=[]
var leaves=[]
var patch
var shoots=[]
var colors=[]
var loaded
var pennant
var fruit_parent

func orchard(t):
	var a=t.group(t.fixed,Vector3(SPOTS.well.x,.045,SPOTS.well.z))
	for row in 3:
		for j in 10:
			var h=(j+row*.5)*TAU/10.
			var c=["bdb4a4","c9c3ab","a39e8c","ccc6b3","918d84"][(j*3+row)%5] if row<2 else ("f0deb7" if j%3 else "e2cca4")
			t.box(a,.632*cos(h),.13+row*.229,.632*sin(h),.29 if row!=2 else .354,.222,.396,c).rotation.y=-h
	t.tube(a,0,.515,0,.992,.18,"387d75")
	t.ball(a,-.098,.612,.257,.493,.012,.05,"8fcec0")
	t.ball(a,.211,.614,.19,.163,.011,.034,"b6f0db")
	for s in [-1,1]:
		t.box(a,.61*s,1.1,-.228,.116,1.72,.138,BARK)
		t.box(a,.61*s,1.585,-.229,.149,.157,.155,BRASS)
		t.box(a,0,1.912,-.233,1.712,.142,.212,BARK)
	t.rod(a,Vector3(-.785,1.57,-.227),Vector3(.88,1.57,-.227),.196,"aa673c")
	for j in 7:t.rod(a,Vector3(-.23+j*.071,1.57,-.227),Vector3(-.17+j*.071,1.57,-.227),.242,"eac380")
	t.rod(a,Vector3(.82,1.57,-.23),Vector3(.82,1.282,-.053),.073,BARK)
	t.rod(a,Vector3(.78,1.282,-.053),Vector3(1.031,1.282,-.053),.115,"b3471f")
	t.rod(a,Vector3(.12,1.566,-.113),Vector3(.13,.564,-.12),.028,"e9c18e")
	t.leaf_spray(a,Vector3(.542,.68,.296),.338,"^6f9948",5)
	t.leaf_spray(a,Vector3(-.327,.038,.699),.271,"^719d3a",4)
	var jar=t.group(t.fixed,Vector3(SPOTS.rain.x,.044,SPOTS.rain.z))
	t.tube(jar,0,.125,0,1.218,.225,"#998365")
	for j in 16:
		var h=j*TAU/16.
		t.box(jar,.481*cos(h),.533,.481*sin(h),.123,.786+.02*cos(j),.193,"!ad6027" if j%2 else "!c37837").rotation.y=-h
	for y in [.26,.76]:
		t.tube(jar,0,y,0,1.103,.083,"3b5454")
		for j in 7:t.ball(jar,.55*cos(j),y,.55*sin(j),.061,.059,.061,BRASS)
	t.tube(jar,0,.713,0,.941,.18,"3c9eae")
	for j in 3:t.ball(jar,.18-.16*j,.81,-.04+j*.117,.34,.008,.04,"aaece6")
	t.rod(jar,Vector3(-.26,1.94,-.61),Vector3(-.26,1.23,-.61),.153,"597774")
	t.rod(jar,Vector3(-.26,1.23,-.61),Vector3(-.14,1.151,-.173),.157,"628780")
	t.ball(jar,-.129,.98,-.17,.049,.077,.049,"94edec")
	t.box(jar,0,.539,.538,.385,.295,.066,"27595a")
	t.ball(jar,0,.515,.577,.138,.135,.043,"f7d480")
	t.ball(jar,0,.574,.577,.072,.121,.04,"f7d480")
	t._spot("屋檐雨桶","sample:rain",-2.10,-1.54)
	t._spot("石砌水井","sample:well",2.24,-1.68)
	var trunk=t.group(t.fixed,Vector3(0.,0.,-4.397))
	for k in 8:
		var e=Vector3(.743*cos(k*.78),.013,.661*sin(k*.78))
		t.rod(trunk,Vector3(0,.619,0),e,.292,BARK,.37)
	t.rod(trunk,Vector3.ZERO,Vector3(-.09,1.58,0),.615,BARK,.784)
	t.rod(trunk,Vector3(-.09,1.55,0),Vector3(.13,3.67,-.053),.472,BARK,.35)
	for k in 10:
		var h=k*2.36
		var q=Vector3(cos(h)*(1.19-.047*k),2.446+.149*k,sin(h)*.611-.241)
		t.rod(trunk,Vector3(-.09,1.19+.06*k,0),q,.231,BARK,.52)
		t.shape(trunk,q,Vector3(1.8,1.52,1.62),["^357145","^588a38","^8eb336","^97b932","^739c39"][k/2],-3)
	for k in 24:
		var p=Vector3(1.45*cos(k*.824),2.45+.065*k,.598*sin(k*.824))
		t.leaf_spray(trunk,p,.377,"^639a2b" if k%3 else "^a6c954",3)
	t.tube(trunk,-.05,.934,0,.596,.072,"ba6238")
	t.box(trunk,-.043,.80,.309,.219,.316,.04,"f7da95").rotation.z=-.151
	fruit_parent=t.group(t,Vector3(0.,0.,-4.397))
	for i in FRUIT.size():
		var pos=FRUIT[i]
		t.rod(t.fixed,fruit_parent.position+Vector3(.004,1.473,.064),fruit_parent.position+pos+Vector3(0,.237,-.142),.121,BARK,.58)
		for j in 6:
			var h=j*TAU/6.+i
			var tip=fruit_parent.position+pos+Vector3(.233*cos(h),.325+.127*sin(h),-.11+.211*sin(h))
			var leaf=t.ball(t.fixed,tip.x,tip.y,tip.z,.52,.135,.246,["^4d8e34","^619139","^779d32","^9eb934"][j%4])
			leaf.rotation=Vector3(.124,-h,.35*cos(h))
		var fruit=t.group(fruit_parent,pos)
		t.ball(fruit,0,0,0,.475,.442,.475,"#ffa12c" if i%2 else "#f7860d")
		t.ball(fruit,-.078,.126,.178,.112,.058,.036,"ffd886")
		t.rod(fruit,Vector3(0,.179,0),Vector3(.015,.319,-.077),.035,BARK)
		t.ball(fruit,.059,.223,.045,.241,.055,.105,"668b28").rotation.z=-.23
		t.batch(fruit)
		clusters.append(fruit)
		var bud=t.group(fruit_parent,pos)
		for j in 5:
			var d=j*TAU/5.
			t.ball(bud,.102*cos(d),.112+.096*sin(d),0,.173,.143,.128,"fff2db")
		t.ball(bud,0,.112,.08,.131,.122,.118,"ffc646")
		t.batch(bud)
		leaves.append(bud)
	patch=t.group(t,Vector3(.049,0.,-3.035))
	t.rod(patch,Vector3(-.576,.325,.371),Vector3(.621,.325,.371),.033,"e1bd82")
	for s in [-1,1]:t.tube(patch,.569*s,.218,.371,.071,.436,BARK)
	t.box(patch,.42,.248,.411,.215,.257,.031,"ed7545").rotation.z=.13
	t.batch(patch)
	for k in 3:
		var shoot=t.group(t,patch.position+Vector3((k-1)*.347,.32,.151))
		t.leaf_spray(shoot,Vector3.ZERO,.424,"^9cb538",4)
		t.batch(shoot)
		shoots.append(shoot)
	refresh(t)

func port(t,boat):
	pennant=t.group(boat,Vector3(-.127,4.052,0))
	for j in 2:
		var a=t.group(pennant)
		var c="e89528" if j==0 else "296c87"
		t.box(a,.466,0,0,.926,.419,.046,c)
		t.ball(a,.46,0,.027,.26,.26,.036,"fff3ce")
		if j==1:t.ball(a,.516,.039,.038,.21,.211,.038,c)
		for p in [-1,1]:t.box(a,.97,.114*p,0,.256,.146,.034,c).rotation.z=p*.294
		t.batch(a)
		colors.append(a)
	loaded=t.group(t,Vector3(-1.669,.148,-3.848))
	for i in 2:
		var parcel=t.group(loaded,Vector3(.342*i,.264*i,-.037*i))
		parcel.rotation.y=.123+.35*i
		t.box(parcel,0,.135,0,.781,.295,.521,"cd8147" if i==0 else "f7d28a")
		for s in [-1,1]:t.box(parcel,s*.26,.144,0,.043,.304,.542,"fff1be")
		t.box(parcel,0,.148,.269,.231,.153,.027,"307673")
	t.batch(loaded)
	refresh(t)

func refresh(t):
	var s=t.game.story
	if t.zone=="D":
		var d=s.get("orchard",{})
		var growth=int(d.get("care",0))
		patch.visible=s.sites.has("D")
		for j in shoots.size():shoots[j].visible=j<growth
		var ripe=s.sites.has("D") and int(s.sites.D)<t.game.day
		for i in clusters.size():
			clusters[i].visible=ripe
			leaves[i].visible=not ripe
	if t.zone=="F":
		loaded.visible=s.get("ferry",{}).get("crate") is Dictionary
		pennant.visible=s.choices.size()>7
		if pennant.visible:
			for i in 2:colors[i].visible=i==s.choices[7]
