extends RefCounted
# Every playable prop lives beside the street. The two nursery beds are
# anchored in D, so the graft camera can look at the actual orchard.
const OAK="!81452a"
const DARK="!51362b"
const JADE="!28645a"
const HONEY="efad55"
const PINE="!bf743e"
const MILK="fff0c7"
const RED="c3412a"
const LEAF=["^528832","^609d3b","^87b944","^a3c755"]
const ROOTS=[Vector3(-1.54,.075,5.02),Vector3(1.54,.075,5.02)]
const COLORS=["df5937","228777","e8ad32","965369"]
var desk
var seal
var notice
var shelf
var lights=[]
var stacks=[]
var plots=[]
var bird
var wing
var bridge
var blossoms=[]
var fruit=[]
var spotlight
var seedling
var branch
var bands=[]
var event=false
var last=""
var place=-1
var ripeness=0
var first=0.
var ticket
var sprig
var street

func make(t):
	match t.zone:
		"B":_counter(t)
		"G":_shelf(t)
		"D":_nursery(t)
		"E":_poles(t)
		"I","F":_beacon(t)
	update(t)

func _counter(t):
	var a=t.group(t.fixed,Vector3(2.205,.041,-2.95))
	for x in [-.916,.916]:
		t.box(a,x,1.19,0,.101,2.373,.112,OAK)
		t.box(a,x,.137,0,.152,.295,.153,JADE)
	t.box(a,0,2.368,.025,2.265,.152,.94,JADE)
	for i in 9:
		var x=(i-4)*.239
		t.box(a,x,2.251,.47,.237,.153,.086,JADE if i%2 else "396f65")
		t.ball(a,x,2.163,.471,.248,.183,.08,JADE if i%2 else "396f65")
	t.box(a,0,1.151,0,1.718,1.258,.17,PINE)
	for j in 9:t.box(a,(j-4)*.18,.482,0,.169,.96,.694,OAK)
	t.box(a,0,.922,.077,2.046,.126,1.034,HONEY)
	for row in 3:
		for col in 4:
			var x=(col-1.5)*.369
			var y=1.094+row*.249
			t.box(a,x,y,.131,.354,.224,.208,JADE if row%2 else DARK)
			t.box(a,x,y+.037,.244,.178,.068,.024,MILK)
			t.ball(a,x,y-.047,.273,.082,.059,.078,HONEY)
	for j in 4:
		t.box(a,-.347,1.+.025*j,.38,.589,.02,.301,MILK).rotation.y=.04*j
	seal=t.group(t,a.position+Vector3(.45,1.032,.393))
	t.box(seal,0,.003,0,.251,.08,.246,RED)
	t.tube(seal,0,.112,0,.072,.212,DARK)
	t.ball(seal,0,.204,0,.23,.126,.201,RED)
	t.batch(seal)
	t._spot("镇公所办事台","drawer",2.19,-1.865,2.64)
	# The noticeboard is on the other side of the bakery, away from both entrances.
	a=t.group(t.fixed,Vector3(-2.891,.048,4.89))
	for x in [-.859,.859]:
		t.box(a,x,.976,0,.108,1.966,.128,DARK)
		t.ball(a,x,1.98,0,.207,.201,.206,HONEY)
	for j in 5:t.box(a,0,.933+j*.203,0,1.705,.194,.116,OAK)
	t.box(a,0,1.97,0,1.821,.124,.413,JADE)
	for s in [-1,1]:
		for j in 3:
			t.box(a,-.56+j*.563,1.349,.075*s,.423,.729,.024,"f3dfae").rotation.z=.057*(1-j)
			t.ball(a,-.58+j*.563,1.649,.105*s,.067,.065,.043,RED)
			for k in 4:t.box(a,-.546+j*.563,1.492-.112*k,.099*s,.274 if k%2 else .333,.028,.02,"a68a59")
	notice=t.group(t,a.position+Vector3(0,1.389,0))
	for j in 5:
		var x=(j-2)*.321
		t.box(notice,x,0,0,.279,.888,.26,"ffdda2")
		t.box(notice,x,.398,0,.207,.054,.272,RED)
		for s in [-1,1]:
			t.ball(notice,x,-.279,s*.138,.162,.164,.04,RED)
			for y in 4:t.box(notice,x,.249-y*.099,s*.142,.142,.037,.026,JADE)
	t.batch(notice)
	t._spot("公示栏","board",-2.84,3.906)
	_beacon(t)

func _shelf(t):
	var a=t.group(t.fixed,Vector3(-2.411,.017,-2.963))
	for s in [-1,1]:
		t.box(a,s*.776,.837,0,.133,1.675,.593,DARK)
		t.ball(a,s*.776,1.702,0,.186,.172,.196,HONEY)
	for j in 3:t.box(a,0,.461+j*.557,0,1.69,.09,.684,OAK)
	t.box(a,0,1.641,0,1.873,.081,.728,JADE)
	shelf=t.group(t,a.position)
	for i in 5:
		var x=(i-1)*.458 if i<3 else (i-3.5)*.586
		var y=.54 if i<3 else 1.096
		var color=["bcd7c0","c0e4e0","eee1be","a9d7d0","e2ceb3"][i]
		t.tube(shelf,x,y,.018,.201,.084,"609183")
		t.tube(shelf,x,y+.113,.018,.204,.182,color,1.97)
		t.tube(shelf,x,y+.205,.018,.415,.028,"366f72")
		t.tube(shelf,x,y+.221,.018,.366,.018,color)
		t.ball(shelf,x,y+.146,.202,.067,.063,.031,"33657a")
	t.batch(shelf)
	t._spot("五碗架","bowls",-2.421,-1.895,1.842)

func _beacon(t):
	var base={"B":Vector3(-3.375,.035,-3.037),"I":Vector3(-2.224,.028,4.979),"F":Vector3(5.608,.055,-3.117)}[t.zone]
	var a=t.group(t.fixed,base)
	t.tube(a,0,.979,0,.121,1.958,DARK)
	t.tube(a,0,.27,0,.239,.562,JADE)
	t.box(a,0,2.225,0,.642,.119,.631,JADE)
	t.ball(a,0,2.328,0,.144,.137,.147,HONEY)
	t.tube(a,0,1.595,0,.51,.084,OAK)
	_lamp(t,base+Vector3(0,1.897,0),{"B":2,"F":1,"I":3}[t.zone])

func _poles(t):
	var base=Vector3(-3.9,0,-2.94)
	var a=t.group(t.fixed,base)
	for s in [-1,1]:
		t.tube(a,1.346*s,1.189,0,.124,2.378,OAK)
		t.tube(a,1.346*s,.482,0,.198,.433,JADE)
		t.ball(a,1.346*s,2.432,0,.204,.209,.213,HONEY)
	t.box(a,0,2.232,0,3.165,.138,.23,JADE)
	for i in 4:
		var x=(i-1.5)*.644
		var y=1.72-.21*sin(i*PI/3.)
		t.rod(a,Vector3(x,2.21,0),Vector3(x,y,.017),.034,MILK)
		_lamp(t,base+Vector3(x,y,.041),i)
	t._spot("灯语架","lamps",-3.926,-1.846,2.403)

func _lamp(t,p,i):
	var a=t.group(t,p)
	t.ball(a,0,0,0,.51,.587,.493,"*ffd489")
	for s in [-1,1]:t.tube(a,0,s*.268,0,.283,.06,COLORS[i])
	t.rod(a,Vector3(0,-.291,0),Vector3(0,-.522,0),.051,RED)
	var outline=[[[-.154,-.088],[0,.127],[.154,-.088],[-.154,-.088]],[[-.158,.002],[-.081,.084],[.048,-.013],[.152,.058]],[],[[-.109,.116],[.109,.116],[.109,-.106],[-.109,-.106],[-.109,.116]]][i].duplicate()
	if i==2:
		for j in 13:outline.append([cos(j*TAU/12.)*.127,sin(j*TAU/12.)*.127])
	for k in range(1,outline.size()):
		var f=outline[k-1]
		var q=outline[k]
		t.rod(a,Vector3(f[0],f[1],.242),Vector3(q[0],q[1],.242),.036,DARK)
	t.batch(a)
	lights.append(a)

func _nursery(t):
	spotlight=t._spot("七号苗圃","graft",0,3.82,1.89)
	# The living tree, fruit, ties and visiting bird are independent batches.
	for j in 2:
		var a=t.group(t.fixed,ROOTS[j])
		t.ball(a,0,.028,0,2.166,.376,1.52,"#915330")
		for i in 16:
			var r=TAU*i/16.
			var c=OAK if j==0 else "#a1957c"
			t.shape(a,Vector3(cos(r)*1.033,.085,sin(r)*.741),Vector3(.334,.269,.294),c,-3)
			if i%3==0:t.leaf_spray(a,Vector3(cos(r)*1.076,.148,sin(r)*.716),.309,LEAF[(i+2)%4],6)
		t.tube(a,0,.522,0,.329,.836,OAK,.79)
		t.tube(a,0,.951,0,.264,.036,"ecaf6c")
		for i in 9:
			var r=TAU*i/9.
			t.rod(a,Vector3(.158*cos(r),.187,.158*sin(r)),Vector3(.132*cos(r),.894,.132*sin(r)),.031,DARK,.626)
		for s in [-1,1]:
			t.rod(a,Vector3(0,.259,0),Vector3(.379*s,.151,.12),.162,OAK,.31)
		if j==0:
			for k in 9:t.box(a,(k-4)*.239,.484,-.648,.226,.957+.219*cos(k),.093,PINE).rotation.x=-.083
			for y in [.24,.656]:t.box(a,0,y,-.55,2.26,.082,.154,DARK)
		else:
			t.ball(a,.012,.039,-.496,2.073,.166,.744,"~62c3c0")
			for k in 4:
				var root=Vector3(.658+k*.091,.083,-.222)
				t.rod(a,root,root+Vector3(.099*k,.739+.2*sin(k),0),.054,"^7a9736")
				t.ball(a,root.x+.099*k,.824+.2*sin(k),root.z,.08,.28,.081,"7a482a")
	branch=t.group(t)
	sprig=t.group(branch)
	t.rod(sprig,Vector3.ZERO,Vector3(0,.564,0),.141,OAK,.73)
	for j in 3:
		var x=[-.363,.11,.377][j]
		var pos=Vector3(x,[.821,1.076,.838][j],.061)
		t.rod(sprig,Vector3(0,.344+j*.067,0),pos,.096,LEAF[0],.513)
		for h in [-1,1]:
			var leaf=t.ball(sprig,pos.x+h*.127,pos.y+.077,pos.z,.367,.133,.241,LEAF[(j+int(h==1))%4])
			leaf.rotation.z=h*.641
		t.ball(sprig,pos.x,pos.y+.147,pos.z,.116,.129,.137,"ffd583")
	t.rod(sprig,Vector3(.021,.35,.025),Vector3(.224,.209,.094),.035,MILK)
	t.box(sprig,.218,.113,.096,.185,.247,.059,"ffdd89")
	t.box(sprig,.22,.157,.132,.098,.027,.01,RED)
	t.box(sprig,.234,.103,.132,.031,.119,.011,RED).rotation.z=-.45
	t.batch(sprig)
	for j in 2:
		var wrap=t.group(branch,Vector3(0,-.124+.186*j,0))
		for i in 3:
			var band=t.tube(wrap,0,i*.038,0,.304 if j==0 else .238,.046,MILK if i!=1 else RED)
			band.rotation.z=.136*(j*2-1)
		t.ball(wrap,.092,.04,.124,.091,.079,.07,"e98043")
		for h in [-1,1]:t.box(wrap,.121+h*.054,-.017,.147,.048,.168,.024,MILK).rotation.z=h*.566
		t.batch(wrap)
		bands.append(wrap)
	seedling=t.group(branch,Vector3(0,.427,0))
	for i in 5:
		var ang=i*TAU/5.
		var pos=Vector3(cos(ang)*.606,.714+.231*sin(i*8.21),sin(ang)*.415)
		t.rod(seedling,Vector3(0,.022,0),pos,.122,OAK,.418)
		t.shape(seedling,pos,Vector3(.846,.748,.736),LEAF[i%4],-3)
		for j in 5:
			var r=TAU*j/5.
			var leaf=t.ball(seedling,pos.x+.408*cos(r),pos.y+.29*sin(r),pos.z+.202,.361,.168,.196,LEAF[(j+i)%4])
			leaf.rotation.z=r*.76
		for j in 2:
			var q=pos+Vector3(.316*cos(j*PI),-.221,.349)
			for k in 5:t.ball(seedling,q.x+.068*cos(k*1.257),q.y+.068*sin(k*1.257),q.z,.099,.099,.086,"fff7d9")
			t.ball(seedling,q.x,q.y,q.z+.028,.087,.087,.051,HONEY)
	t.batch(seedling)
	for i in 3:
		var p=Vector3((i-1)*.616,.841+(i%2)*.356,.775)
		var o=t.group(branch,p)
		t.ball(o,0,0,0,.446,.45,.447,"#ff8815")
		t.ball(o,-.067,.105,.168,.109,.071,.06,"ffce6e")
		t.rod(o,Vector3(0,.186,0),Vector3(0,.315,0),.04,OAK)
		t.ball(o,.083,.303,0,.233,.084,.145,LEAF[0]).rotation.z=.19
		t.batch(o)
		fruit.append(o)
	bird=t.group(t)
	for s in [-1,1]:
		t.rod(bird,Vector3(.081*s,0,0),Vector3(.078*s,.446,0),.039,DARK)
		t.ball(bird,.136*s,.518,-.036,.217,.288,.541,"e2e0d2")
	t.ball(bird,0,.526,0,.427,.342,.629,"fff7dc")
	t.rod(bird,Vector3(0,.542,.142),Vector3(0,.848,.119),.133,MILK)
	t.rod(bird,Vector3(0,.848,.119),Vector3(0,.957,.216),.124,MILK)
	t.ball(bird,0,.951,.224,.235,.201,.313,"fff9e5")
	t.rod(bird,Vector3(0,.94,.329),Vector3(0,.904,.689),.111,"ed8627",.09)
	for s in [-1,1]:t.ball(bird,.108*s,.964,.273,.052,.052,.049,"282021")
	t.batch(bird)

func socket(i):
	return ROOTS[i]+Vector3(0,.962,0)

func update(t):
	var g=t.game
	var m=int(g.story.m)
	if notice:notice.visible=m>17;seal.visible=m<15 or m==17
	if shelf:shelf.visible=m>15
	for i in lights.size():
		lights[i].visible=m>18
		lights[i].rotation.x=.118*sin(t.time*1.74+i*2.)
	if not branch or event:return
	var d=g.book.GARDEN.tree(g)
	if d.is_empty():
		branch.hide()
		bird.hide()
		return
	var j=int(d.choice)
	branch.position=socket(j)
	branch.show()
	for band in bands:band.show()
	sprig.show()
	var ripe=g.day>=int(d.due)
	var fed=d.has("birds")
	var n=2+j if ripe else 0
	seedling.scale=Vector3.ONE*(1. if ripe else (.69 if int(d.day)<g.day else .36))
	for i in 3:
		if j==0:fruit[i].position=Vector3((i-.5)*.976,.841-(i%2)*.089,.775)
		else:fruit[i].position=Vector3((i-1)*.616,.841+(i%2)*.356,.775)
		fruit[i].visible=i<n and (not fed or (g.day<int(d.birds) and i==int(d.get("last_fruit",-1))))
	bird.position=ROOTS[j]+Vector3([.655,-.669][j],.268,.211)
	bird.rotation.y=(-1 if j==0 else 1)*(.859+.198*sin(t.time*2.17))
	bird.visible=fed and g.day>=int(d.get("birds",0))
	if bird.visible and not d.has("last_fruit"):fruit[0 if j==0 else 2].show()
	spotlight.title="七号树"+(" · 有客人" if bird.visible else (" · 橘子熟了" if ripe and not fed else ""))

