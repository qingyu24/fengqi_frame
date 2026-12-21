extends "res://hearth_prop.gd"
const DARK="743821"
const BROWN="995328"
const GOLD="e3a34e"
const TEAL="227774"
const BRASS="ffb744"
const MILK="fff1cd"

func _jugs(at,tone,accent,sc,neck):
	var f=Color(tone)
	wheel(at,[[.13*sc,.01,f.darkened(.4)],[.17*sc,.056*sc,f],[.181*sc,.256*sc,f],[.142*sc,.327*sc,f.lightened(.12)],[.104*sc,.34*sc,accent],[.104*sc,neck*sc,accent],[.061*sc,neck*sc,DARK],[.061*sc,(neck-.088)*sc,DARK]],18)
	bead(at,.096*sc,neck*sc,.017*sc,tone,18)
	bead(at,.18*sc,.11*sc,.007*sc,accent,18)
	bead(at,.18*sc,.132*sc,.005*sc,accent,18)
	for i in 12:
		var phi=TAU*i/12
		var dir=Vector3(sin(phi),0.,cos(phi))
		pod(at+dir*.179*sc+Y*.195*sc,Vector3(.023,.021,.01)*sc,accent,Vector3(0.,phi,0.),6)

func window():
	var rng=RandomNumberGenerator.new()
	rng.seed=180897
	# Pastel garden seen through the mullions.
	block(Vector3(0.,1.56,-5.47),Vector3(14.,3.95,.09),"a5dfdb")
	for j in 28:
		var v=Vector3(rng.randf_range(-5.5,5.5),rng.randf_range(-.51,.74),rng.randf_range(-4.9,-3.48))
		var r=rng.randf_range(.33,.81)
		pod(v,Vector3(r,r*.93,r),["a7c94c","83b451","63b282","d2d85d"][j%4],O,8)
	for j in 42:
		var v=Vector3(rng.randf_range(-4.8,4.8),rng.randf_range(.16,.96),rng.randf_range(-3.71,-3.07))
		pod(v,Vector3(.104,.109,.116),["ffde71","fff4b9","ef9271","cbe86f"][j%4],O,6)
	block(Vector3(0,.087,-2.487),Vector3(11.,.721,.085),"356e59")
	block(Vector3(0.,.246,-2.396),Vector3(9.,.14,.32),"8c4223")
	block(Vector3(0.,.317,-2.372),Vector3(9.,.046,.344),"e5a657")
	for i in [-1,0,1,2]:
		var x=-1.233+i*1.414
		block(Vector3(x,1.62,-2.435),Vector3(.113,2.637,.179),"196556")
		block(Vector3(x,1.62,-2.337),Vector3(.067,2.637,.033),"4c9572")
		block(Vector3(x-.049,1.59,-2.373),Vector3(.019,2.56,.098),"a3b971")
	block(Vector3(0.,1.431,-2.474),Vector3(8.,.071,.157),"44784d")
	# Apron and brass hooks by the stove.
	for side in [-1,1]:
		var at=Vector3(3.07*side,1.17,-2.308)
		block(at,Vector3(1.076,2.442,.21),"f4cd8b")
		for i in 6:
			var p=at+X*side*(i*.095-.533)
			if i<3:block(p+Z*.087,Vector3(.096,2.37,.077),"44846a")
			else:tube(p-Y*1.166+Z*.128,p+Y*1.165+Z*.128,.08,"fff0c1" if i%2 else "73a495",1.,12)
	block(Vector3(0.,.07,-2.984),Vector3(10,.4,.12),"a46638")

func garden(at,scale_factor):
	_jugs(at,"429a87","fcdf93",scale_factor,.526)
	var seed=at+Y*.478*scale_factor
	for j in (5 if lite else 8):
		var phi=j*2.41
		var v=Vector3(sin(phi),0,cos(phi))
		var tip=seed+(v*(.076+j*.043)+Y*(.548+.124*cos(4.2*phi)))*scale_factor
		tube(seed,tip,.009*scale_factor,"558537",1.,5)
		var mid=seed.lerp(tip,.47)
		for k in 3:
			var a=phi+k*2.13
			leaf(mid,mid+(Vector3(sin(a),.612,cos(a))*.252+v*.065)*scale_factor,.078*scale_factor,["428250","94ad30","75a634"][k])
		if j<5:
			flower(tip,.744*scale_factor,["fff8d7","ffb033","ffdbc6","faca3e","fffaec"][j])
		else:leaf(mid,tip+Y*.027,.082,"639238")

func bottle(at,s,tone):
	wheel(at,[[.17*s,0.,"382824"],[.224*s,.073*s,tone],[.222*s,.44*s,tone],[.21*s,.478*s,tone],[.094*s,.579*s,tone],[.094*s,.788*s,tone],[.119*s,.789*s,"e8d49c"],[.116*s,.824*s,tone],[.002,.826*s,"623421"]],18)
	tube(at+Y*.819*s,at+Y*.94*s,.086*s,"ac7341",1.15,11)
	tube(at+Y*.214*s,at+Y*.386*s,.227*s,"ffe8ba",1.,24)
	bead(at,.226*s,.222*s,.008*s,"dcb16b",16)
	pod(at+Vector3(0,.305,.23)*s,Vector3(.067,.061,.006)*s,"ba492b",O,12)
	for i in [-1,1]:
		var x=i*.021
		leaf(at+Vector3(x,.28,.241)*s,at+Vector3(0,.343,.245)*s,.014*s,"ffe29b")
	# Highlight the shoulder with tiny reflected windowpanes.
	for i in 2:
		pod(at+Vector3(-.082+i*.031,.425,.209+i*.009)*s,Vector3(.011,.032,.005)*s,"fff0b8",Vector3(.014,-.31,.14),7)

func fruit(at,s,tone):
	pod(at,Vector3(.202,.177,.202)*s,tone,O,13)
	pod(at+Vector3(-.056,.108,.139)*s,Vector3(.038,.019,.019)*s,"ffd582",Vector3(.57,.02,-.24),8)
	for i in [-1,1]:
		var a=at+Y*.166*s
		tube(a,a+Y*.049*s,.012*s,BROWN,1.,6)
		leaf(a,a+Vector3(i*.126,.074,.11*i)*s,.048*s,"5e9738")

func bowl(at):
	wheel(at,[[.19,.005,"a06933"],[.3,.09,"188087"],[.378,.194,"349787"],[.392,.249,MILK],[.344,.243,"e8c173"],[.18,.055,"dab778"]],24)
	bead(at,.304,.097,.015,"ffde89",22)
	for j in 3:
		var phi=j*TAU/3.+.69
		fruit(at+Y*.283+Vector3(.18*sin(phi),0.,.183*cos(phi)),.837,["e95919","fda711","d94814"][j])
	fruit(at+Y*.492,.823,"ffa819")

func grinder(at,s,skin):
	var d=Color(skin).darkened(.22)
	wheel(at,[[.143*s,0.,d],[.144*s,.053*s,skin],[.113*s,.1*s,skin],[.166*s,.294*s,skin],[.096*s,.546*s,d],[.139*s,.572*s,d],[.139*s,.621*s,skin],[.111*s,.644*s,d],[.168*s,.74*s,skin],[.167*s,.823*s,skin],[.096*s,.912*s,skin],[.002,.92*s,skin]],16)
	for y in [.069,.628]:bead(at,.132*s,y*s,.011*s,BRASS,18)
	tube(at+.918*s*Y,at+.948*s*Y,.046*s,BRASS,1.07,9)

func napkin():
	# Stitched cloth folded under the fork and knife.
	var p=Vector3(1.963,.013,.414)
	for i in 2:
		block(p-Y*i*.009,Vector3(.644,.017,1.749),"8d3621" if i else "bb5235")
	for side in [-1,1]:
		for j in 2:
			block(p+X*(.276-j*.038)*side+Y*.011,Vector3(.01,.003,1.722),"fbd28d")
			block(p+Z*(.805-j*.029)*side+Y*.011,Vector3(.621,.003,.01),"fce9ca")
	for i in [-1,1]:
		var base=p+X*i*.143+Y*.044+Z*.602
		var mid=base-Z*.711
		tube(base,mid,.043,"b77940",.74,10)
		tube(base,base-Z*.085,.047,"e6ad54",.95,10)
		tube(mid+Z*.047,mid-Z*.161,.039,"efc678",.87,10)
		tube(mid-Z*.11,mid-Z*.23,.031,"f8e4bf",1.,10)
		pod(base,Vector3(.043,.041,.036),GOLD,O,7)
		if i<0:
			pod(mid-Z*.331,Vector3(.132,.04,.193),"99a994",Vector3(-.12,.04,0),14)
			pod(mid-Z*.335+Y*.011,Vector3(.125,.038,.172),"e8edce",Vector3(-.122,.04,0),14)
		else:
			pod(mid-Z*.286,Vector3(.1,.023,.111),"d9ddc7",O,10)
			for k in 4:
				tube(mid+X*(k-1.5)*.054-Z*.316,mid+X*(k-1.5)*.054-Z*.568+Y*.022,.021,"f2efda",.58,8)

func set_table():
	window()
	garden(Vector3(-2.077,-.015,-1.71),1.279)
	bowl(Vector3(1.814,-.009,-1.602))
	bottle(Vector3(2.127,-.015,-1.01),1.209,"5d7c32")
	grinder(Vector3(2.594,-.014,-1.312),1.23,"995126")
	grinder(Vector3(2.622,-.014,-.85),1.013,"ffecc2")
	_jugs(Vector3(-1.523,-.01,-1.927),"fdf2cf","e69b24",1.,.534)
	bottle(Vector3(-2.445,-.01,-.894),1.14,"3b9484")
	for i in 2:
		var p=Vector3(-2.25+i*.39,.336,-2.358)
		fruit(p+Y*.149,.808,"da4121")

func accents():
	# A stoneware pinch bowl and a sprig of rosemary and salt crystals.
	var c=Vector3(-2.042,-.006,.237)
	wheel(c,[[.166,.001,"432821"],[.22,.057,"277871"],[.284,.139,"348a7c"],[.287,.167,"fff2bd"],[.273,.182,"ffd16c"],[.232,.144,"fae8bb"],[.08,.054,"b78244"]],22)
	pod(c+Y*.107,Vector3(.227,.064,.227),"fff3dd",O,12)
	for i in 19:
		var ang=i*2.41
		var r=.056+i*.007
		var p=c+Vector3(sin(ang)*r,.162-.033*r,cos(ang)*r)
		shard(p,.018,.021,["ebdcce","fff9dd","e8c4a4"][i%3],Vector2.ZERO,4)
	for i in 3:
		var tip=Vector3(-1.956-i*.192,.013,.787+i*.136)
		var dir=Vector3(-.349,.013,-.237+i*.13)
		tube(tip,tip+dir,.009,"559031",.72,5)
		for k in 5:
			var stem=tip+dir*(.251+k*.144)
			leaf(stem,stem+dir*.231+Vector3(.025,.045,.094)*(-1 if k%2 else 1),.035,["357434","7ea23b"][k%2])
	for k in 3:
		var root=Vector3(2.079+k*.149,.013,1.581+.122*sin(k*2.16))
		var direction=Vector3(.357,.014,-.32+k*.191)
		tube(root,root+direction,.013,"559031",.72,6)
		for j in 4:
			var side=1 if j%2 else -1
			var middle=root+direction*(.221+j*.161)
			leaf(middle,middle+direction*.191+Vector3(-.015,.077,.111*side),.061,"80ab40" if j%2 else "4c9138")
		if k==0:flower(root+Y*.063,.637,"fffbe0")
	# A handful of fruit still attached to a branch just outside.
	for j in 41:
		var v=Vector3((j-20)*.194,.481+.14*sin(j*.639),-2.937+.08*sin(j*.341))
		var top=v+Vector3(0,.129+.111*sin(j*1.262),0)
		tube(v-Y*.551,top,.013,"71a342",1.,4)
		for k in 4:
			var dir=Vector3(sin(j*1.42+k*2.4),.5,cos(j*1.42+k*2.4))
			leaf(v-Y*.071*k,top+dir*.198,.093,["8cc943","63a736","9dcc36"][posmod(j+k,3)])

func meal_accents():
	# A blue napkin, freshly folded and waiting for the cook.
	var at=Vector3(1.978,.0,.893)
	block(at,Vector3(.734,.024,1.28),"719d8f")
	for side in [-1,1]:
		block(at+X*side*.297+Y*.017,Vector3(.019,.007,1.251),"fcebaf")
		block(at+Z*side*.573+Y*.017,Vector3(.71,.008,.019),"fcebaf")
	for k in 12:
		var u=k*.069
		var p=Vector3(1.643+u*.81,.016,1.534)
		tube(p,p+Vector3(.006,0,.063+.021*sin(k*2.89)),.011,"e2dbc1",.811,4)
	for j in 2:
		var side=-1.+2.*j
		var a=at+X*.106*side+Z*.321+Y*.051
		var b=at+X*.153*side-Z*.221+Y*.052
		tube(a,b,.038,"bb642c",.734,9)
		tube(a,a.lerp(b,.122),.044,BRASS,.94,9)
		tube(b,b-Z*.117,.031,GOLD,.92,9)
		pod(b-Z*.193,Vector3(.078,.026,.136),"e8c994",Vector3(-.116,.04,.212),11)

func table_shadows():
	for sample in [[-2.077,-1.71,.479,.37],[1.814,-1.602,.492,.411],[2.127,-1.01,.424,.396],[2.594,-1.312,.342,.31],[2.622,-.85,.293,.277],[-1.523,-1.927,.321,.303],[-2.445,-.894,.441,.401],[-2.042,.237,.332,.298]]:
		var p=Vector3(sample[0],-.001,sample[1])
		penumbra(p,sample[2],sample[3],.613)
		penumbra(p+Vector3(.19,0.,.094),sample[2]*1.422,sample[3]*.965,.243)
