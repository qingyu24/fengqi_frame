extends "res://hearth_prop.gd"
const TEAL="1d5552"
const DEEP="141d23"
const IRON="39343a"
const GOLD="eeaa52"
const BRASS="ffd082"
const RUST="8d371c"
const CREAM="f9e2ae"

func _loop(at,across,along,r,tone):
	var old=at+across
	for j in 13:
		var a=TAU*j/12.
		var pt=at+across*cos(a)+along*sin(a)
		if j:tube(old,pt,r,tone,1.,9)
		pod(pt,Vector3.ONE*r,tone,O,7)
		old=pt

func casserole():
	# Copper underside, rolled rim, deep enamel coating, two brass handles.
	slab(-Y*.007,2.42,2.41,.106,.314,"143431")
	slab(Y*.082,2.411,2.411,.119,.31,"297168")
	slab(Y*.196,2.386,2.38,.021,.31,"e9a447")
	slab(Y*.208,2.382,2.367,.046,.31,"233736")
	tube(Y*.237,Y*.278,1.102,"302730",1.,48)
	bead(O,1.09,.262,.029,"655058",48)
	wheel(O,[[.77,.281,"50291f"],[.918,.331,"853623"],[1.101,.456,"ce602a"],[1.158,.598,"e6753c"],[1.161,.74,"ea7833"],[1.153,1.002,"ff984e"],[1.166,1.049,"ffe0aa"],[1.075,1.049,"f4cd91"],[1.074,.927,"d69b5f"],[1.023,.7,"ab542d"],[.001,.41,"ac5933"]],56)
	bead(O,1.132,1.053,.064,"165454",58)
	bead(O,1.132,1.112,.011,"e2ad50",58)
	bead(O,1.153,.968,.019,"a95129",52)
	bead(O,1.156,.753,.012,"ffbc5d",52)
	for j in 32:
		var u=TAU*j/32.
		var off=Vector3(sin(u),0.,cos(u))
		pod(off*1.156+Y*.854,Vector3(.025,.056,.012),"fbc66f",Vector3(0,u,.612 if j%2 else -.612),7)
	for side in [-1,1]:
		for step in [-1,1]:
			var at=Vector3(1.13*side,.8,.172*step)
			tube(at-X*.032*side,at+X*.22*side+Y*.12,.075,"9b4329",.68,11)
			tube(at+X*.16*side+Y*.088,at+X*.231*side+Y*.133,.063,GOLD,.81,11)
			pod(at+X*.217*side+Y*.167,Vector3(.036,.032,.039),BRASS,O,9)
			pod(Vector3(.986*side,.273,.97*step),Vector3(.043,.029,.043),BRASS,O,9)
		var middle=Vector3(side*1.422,.993,0)
		_loop(middle,Vector3(side*.177,.057,0),Z*.312,.066,TEAL)
		pod(middle+Vector3(.169*side,.051,0),Vector3(.086,.083,.241),"2e8270",O,12)
		for k in [-1,1]:
			pod(middle+Vector3(.137*side,.045,k*.184),Vector3(.078,.072,.022),GOLD,Vector3(0,-side*k*.286,0),9)
		tube(Vector3(.91*side,.127,1.174),Vector3(.91*side,.127,1.291),.117,DEEP,.91,18)
		tube(Vector3(.91*side,.127,1.25),Vector3(.91*side,.127,1.32),.089,BRASS,.97,18)

func paddle():
	# Sculpted cherrywood ladle, tapered grip, brass pins and leather tie.
	var centre=Z*.073
	pod(centre,Vector3(.164,.062,.246),"984a25",Vector3(.23,0.,0.),16)
	pod(centre+Y*.039,Vector3(.139,.036,.228),"702d19",Vector3(.23,0.,0.),16)
	pod(centre+Y*.058-Z*.013,Vector3(.101,.019,.176),"7b3118",Vector3(.23,0.,0.),12)
	var shaft=Vector3(0,.637,1.)
	var base=Z*.216-Y*.018
	tube(base,base+shaft*.781,.079,"9a4822",.627,12)
	tube(base+shaft*.168,base+shaft*.78,.056,"aa5a29",.934,12)
	tube(base+shaft*.53,base+shaft*.574,.065,GOLD,.99,11)
	tube(base+shaft*.572,base+shaft*.982,.087,"914120",1.211,12)
	var tip=base+shaft*.996
	pod(tip,Vector3(.106,.101,.126),"ad5723",Vector3(-.586,0.,0.),12)
	tube(base+shaft*.621,base+shaft*.642,.093,"ffc368",1.,12)
	tube(base+shaft*.883,base+shaft*.905,.109,"d8904d",1.,12)
	for j in 2:
		var off=Y*.081+shaft*(.715+j*.095)
		pod(base+off,Vector3(.023,.043,.027),BRASS,O,7)
	_loop(tip+shaft*.131,X*.069,shaft*.083,.012,"6e2819")

func _arch(radius,width,offy,offz,col,reverse=false):
	var n=26
	for j in n:
		var u=PI*(j+.5)/n
		var v=Vector3(cos(u),sin(u),0.)
		var size=Vector3(PI*radius/n+.012,width,.134)
		var base=Vector3(v.x*radius,v.y*radius*.487+offy,offz)
		var axis=Vector3(sin(u),-.487*cos(u),0.).normalized()
		size.x*=Vector2(sin(u),.487*cos(u)).length()
		if reverse:size.x-=.019
		block(base,size,col,Basis(axis,Z.cross(axis),Z))

func kiln():
	# Open-front arched firebox backed by a staggered kiln floor.
	slab(-Y*.004,3.805,2.445,.11,.182,"183b3c")
	slab(Y*.074,3.839,2.432,.211,.17,"24736a")
	slab(Y*.23,3.846,2.429,.035,.17,GOLD)
	slab(Y*.276,3.769,2.388,.061,.17,TEAL)
	block(Vector3(0.,.312,0.),Vector3(3.11,.012,2.157),"382b2c")
	for k in 13:
		var x=(k-6)*.229
		tube(Vector3(x,.329,-1.026),Vector3(x,.329,1.023),.012,"8b6455",1.,6)
	block(Vector3(0.,1.286,-1.347),Vector3(3.819,2.088,.341),"1b4244")
	for k in 9:
		var at=Vector3((k-4)*.371,.147,1.223)
		block(at,Vector3(.241,.087,.041),IRON)
	for i in 5:
		for j in 12:
			var x=(j-5.5+(i%2)*.43)*.307
			var y=.423+i*.197
			if (x*x*.29+pow(maxf(0.,y-.424),2.)*1.2)>.886:continue
			block(Vector3(x,y,-1.162),Vector3(.301,.19,.048),["5d241b","8b301e","6c291a"][posmod(i+j,3)])
	_arch(1.743,.343,.527,-1.106,"5f281e")
	_arch(1.624,.167,.529,-1.026,"b7502a",true)
	_arch(1.786,.159,.527,-1.033,TEAL)
	_arch(1.762,.02,.527,-.989,GOLD)
	_arch(1.535,.029,.527,-1.014,BRASS)
	for side in [-1,1]:
		block(Vector3(side*1.733,.646,-.107),Vector3(.283,.699,2.215),"125453")
		block(Vector3(side*1.731,.97,-.107),Vector3(.223,.062,2.196),"32857a")
		for k in [-1,1]:
			block(Vector3(side*1.731+k*.106,.99,-.107),Vector3(.018,.024,2.146),GOLD)
		for j in 6:
			block(Vector3(side*1.731,1.011,-.168+j*.155),Vector3(.14,.028,.052),"224145")
		var pos=Vector3(side*1.727,1.008,-.639)
		tube(pos,pos+Y*.043,.093,RUST,1.,12)
		tube(pos+Y*.032,pos+Y*.068,.081,BRASS,.972,12)
		tube(pos+Y*.045,pos+Y*.095,.064,CREAM,1.,12)
		pos=Vector3(side*1.724,.652,1.015)
		tube(pos,pos+Z*.047,.147,BRASS,1.,18)
		tube(pos+Z*.033,pos+Z*.052,.12,IRON,1.,17)
		tube(pos+Z*.051,pos+Z*.188,.086,"9c4d2c",1.14,18)
		tube(pos+Z*.179,pos+Z*.205,.105,GOLD,.98,16)
		tube(pos+Z*.197,pos+Z*.229,.074,"c6612f",1.,16)
		block(pos+Z*.232+Y*.034,Vector3(.016,.057,.014),CREAM)
		for j in [-1,1]:
			var stud=Vector3(side*1.697,.392,1.029)+X*j*.065
			pod(stud,Vector3(.029,.029,.024),BRASS,O,8)
	for j in [-1,1]:
		for k in range(1,8):
			var center=Vector3(j*(.332+.18*k),1.806-k*.024,-1.125)
			var rot=Basis(Z,.231*j)
			block(center,Vector3(.142,.027,.018),"eabb75",rot)
	for k in 6:
		var a=k*TAU/6.
		pod(Vector3(.099*sin(a),1.767+.099*cos(a),-1.127),Vector3(.027,.061,.025),BRASS,Vector3(0,0,-a),7)
	pod(Vector3(0.,1.767,-1.122),Vector3(.061,.061,.034),GOLD,O,8)

func slide():
	# Thin rim and parchment around the dough.
	slab(Y*.343,3.177,2.283,.08,.129,IRON)
	slab(Y*.417,3.058,2.184,.011,.079,"d49d60")
	for i in 3:
		var y=.418+i*.029
		for side in [-1,1]:
			block(Vector3(0,y,side*1.116),Vector3(3.0,.029,.057),"733d2c" if i<2 else "e7a455")
			block(Vector3(side*1.53,y,0),Vector3(.057,.028,2.13),"63352d" if i<2 else GOLD)
	for side in [-1,1]:
		for i in 13:
			var p=Vector3((i-6)*.211,.429,side*.972)
			block(p,Vector3(.111,.004,.019),"a86432")
			if i%3==1:crumb(p-Z*side*.053,7,.082,"b37334")

func fire(baking):
	if baking:
		for i in 17:
			var x=(i-8)*.165
			var p=Vector3(x,.452,-.972)
			var h=.21+.16*(1.-absf(x)*.59)+.168*sin(i*4.17)
			pod(p+Y*.059,Vector3(.123,.081,.064),"de4d17",O,7)
			wheel(p,[[.078,0.,"fc5012"],[.109,h*.21,"ff7f0f"],[.078,h*.44,"ff9618"],[.028,h*.733,"f75816"],[.003,h,"e73612"]],9)
			wheel(p+Z*.075,[[.061,0.,"feb435"],[.071,h*.125,"ffed51"],[.045,h*.265,"fff9ab"],[.006,h*.528,"feaf1b"]],8)
		for k in 9:
			block(Vector3((k-4)*.371,.147,1.244),Vector3(.207,.051,.009),"ff9b29")
	else:
		for i in 41:
			var u=TAU*i/41.
			var p=Vector3(sin(u),0,cos(u))*.954+Y*.28
			shard(p,.052,.113+.062*sin(i*5.313),"ffc147",Vector2.ZERO,5)
			if sin(u)<.51 and absf(cos(u))<.35:continue
			pod(p+Y*.036,Vector3(.082,.044,.078),"f3742b",O,6)
		for k in 6:
			block(Vector3((k-2.5)*.168,.135,1.21),Vector3(.122,.033,.012),"ffbd4b")
