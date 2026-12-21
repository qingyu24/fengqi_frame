extends Node3D
## Orchard coop seen from the feeding patch. All fixed props share one mesh.
const Form=preload("res://hearth_prop.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const NEST=Vector3(.52,0.,.25)
const EGG=NEST+Y*.31
const CREAM="ffebc1"
const GOLD="ffbd39"
const DARK="503127"
const WARM="cf8745"
const WOOD="94502c"
const GRASS=["6f9a42","78ab45","92b541","b8c943","bfd858"]
const STRAW=["d78322","ef9b32","efb336","ffd365","ffe095","ffecad"]
var dye=StandardMaterial3D.new()
var lite=false
var rand=RandomNumberGenerator.new()
var clutch=[]
var sprigs=[]
var shade
var bell

func build(_g,compact:bool):
	lite=compact
	rand.seed=724034
	dye.vertex_color_use_as_albedo=true
	dye.vertex_color_is_srgb=true
	dye.roughness=.89
	dye.metallic_specular=.21
	shade=Form.new(lite)
	_ground()
	var f=Form.new(lite)
	_hutch(f)
	_orchard(f)
	_straw(f)
	_garden(f)
	# Feet stay over this patch even as the hen bobs to peck.
	shade.penumbra(Vector3(-1.55,.006,.34),.56,.46,.47 if lite else .32)
	shade.penumbra(Vector3(-1.52,.009,.39),.32,.29,.35)
	f.bake(self,dye)
	var wash=StandardMaterial3D.new()
	wash.cull_mode=BaseMaterial3D.CULL_DISABLED
	wash.vertex_color_use_as_albedo=true
	wash.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	wash.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.bake(self,wash,false)
	shade=null
	eggs(0)
	step(0.)

func eggs(count:int):
	var total=clampi(count,0,3)
	for j in clutch.size():
		var obj=clutch[j]
		obj.visible=j<total
		var p=O
		if total==2:p=X*(j*2-1)*.136+Z*(.053-j*.104)
		elif total>=3:p=[Vector3(-.016,.045,-.142),Vector3(-.149,-.002,.106),Vector3(.131,.003,.093)][j]
		obj.position=EGG+p
		obj.rotation=Vector3(-.12+j*.075,.25*j,[.22,-.19,-.34][j])

func step(t:float):
	if bell:bell.rotation.z=.047*sin(t*2.32)+.018*cos(t*4.64)
	for i in sprigs.size():
		sprigs[i].rotation.z=.073*sin(t*1.83+i*2.94)+.018*cos(4.03*t+i)

func _ground():
	var f=Form.new(lite)
	var n=FastNoiseLite.new()
	n.seed=60739
	n.frequency=1.
	# Interpolate sunlit sandy soil and painted, dappled grass at vertex level.
	var cols=44 if lite else 69
	var rows=52 if lite else 84
	for j in range(rows+1):
		var z=-7.+11.4*j/rows
		for i in range(cols+1):
			var x=-3.85+7.7*i/cols
			var a=n.get_noise_2d(x*.92,z*.92)
			var b=n.get_noise_2d(x*3.18,z*3.18)
			var r=Vector2((x+.58)*.43,(z-.49)*.555).length()+.31*a+.13*b
			var sand=Color("cc9354").lerp(Color("f5d49a"),clampf(a+.6,0.,1.))
			var green=Color("508a41").lerp(Color("beda5a"),clampf(.56+a,0.,1.))
			var hue=sand.lerp(green,smoothstep(.54,1.09,r))
			var rim=smoothstep(2.21,3.78,absf(x))+.55*smoothstep(2.83,4.16,z)
			var light=smoothstep(-.13,.19,n.get_noise_2d(x*1.68,z*1.95))
			var leaf_shadow=clampf(rim+.72*smoothstep(-.73,-2.7,z),0.,1.)*(.56-.34*light)
			leaf_shadow+=smoothstep(2.62,4.,z)*.27
			leaf_shadow+=smoothstep(1.7,3.7,-x+z*.27)*.12
			leaf_shadow+=smoothstep(.39,.03,absf(z+1.74))*.13
			var shadow=exp(-pow((z+1.49)*2.8,2))*smoothstep(-1.22,-.52,x)*.38
			hue=hue.lerp(Color("2b644d"),clampf(leaf_shadow+shadow,0.,.8)).lightened(.053*b)
			f._point(Vector3(x,-.002,z),Y,hue)
			if i and j:
				var k=j*(cols+1)+i
				f._tri(k-cols-2,k-cols-1,k)
				f._tri(k-cols-2,k,k-1)
	f.bake(self,dye,false)

func _straw(f):
	shade.penumbra(NEST+Y*.006,.731,.698,.48)
	shade.penumbra(NEST+Y*.007,.596,.562,.49)
	f.wheel(NEST,[[0.,.01,"855126"],[.419,.018,"a85820"],[.522,.068,"bd6725"],[.536,.155,"dfa035"],[.48,.206,"e5a041"],[.392,.203,"df9a27"],[.315,.108,"b66c1b"],[0.,.12,"965020"]],32)
	# Uneven swathes of straw pass over and under the bundled rim.
	for row in 7:
		var n=19 if lite else 26
		var r=[.512,.543,.534,.472,.406,.362,.498][row]
		var h=[.065,.11,.169,.214,.194,.135,.202][row]
		for i in n:
			var a=TAU*(i+row*.37)/n
			var dir=Vector3(sin(a),0.,cos(a))
			var tangent=Vector3(cos(a),0.,-sin(a))
			var mid=NEST+dir*(r+rand.randf_range(-.022,.018))+Y*(h+rand.randf_range(-.016,.015))
			var axis=tangent*rand.randf_range(.073,.173)+Y*rand.randf_range(-.068,.071)+dir*rand.randf_range(-.036,.04)
			var col=STRAW[rand.randi_range(0 if row<3 else 1,4 if row<3 else 5)]
			f.tube(mid-axis,mid+axis,.012 if row==6 else rand.randf_range(.016,.029),col,.52,5)
			if i%3==0:
				f.tube(mid,mid+axis*1.41+dir*.067,.009,CREAM,.54,4)
	for j in 16:
		var a=TAU*j/16.
		var dir=Vector3(sin(a),0.,cos(a))
		f.pod(NEST+dir*.284+Y*.142,Vector3(.109,.035,.062),"de9636",Vector3(.14,a,.22),7)
	for j in 3:
		var m=Form.new(lite)
		var rows=[]
		var tones=["fffbde","ffe0ba","fff5da"]
		for k in 15:
			var a=PI*k/14.
			var y=-cos(a)
			var hue=Color(tones[j]).lerp(Color("be732e"),.63*pow((1.-y)*.5,2))
			rows.append([.125*(1.-.145*y)*sin(a),.175*y,hue])
		m.wheel(O,rows,24)
		for k in 14:
			var a=rand.randf_range(.8,1.65)
			var u=rand.randf_range(-1.2,1.3)
			var y=-cos(a)
			var q=Y*(.175*y)+Vector3(sin(u),0,cos(u))*.124*(1.-.145*y)*sin(a)
			var r=rand.randf_range(.003,.008)
			var h=Vector3(cos(u),0.,-sin(u))*r
			var normal=(q/Vector3(.125,.175,.125)).normalized()
			var v=normal.cross(h)
			q+=normal*.002
			m.plane(q-h,q+v,q+h,q-v,Color("eab98b"))
		clutch.append(m.bake(self,dye))
	_feather(f,NEST+Vector3(-.528,.151,.224),-.45,.41)
	_feather(f,NEST+Vector3(.287,.17,.419),.47,.342)
	_feather(f,Vector3(-.15,.015,1.05),2.66,.325)
	for j in 57:
		var a=rand.randf()*TAU
		var dir=Vector3(sin(a),0,cos(a))
		var p=NEST+dir*rand.randf_range(.46,.76)
		f.tube(p+Y*.01,p+X*rand.randf_range(-.148,.165)+Z*rand.randf_range(-.123,.134)+Y*.011,.009,STRAW[j%5],.27,4)

func _feather(f,p,a,s):
	var axis=X*cos(a)+Z*sin(a)
	var cross=-X*sin(a)+Z*cos(a)
	var prev=p
	for k in range(1,9):
		var t=k/8.
		var q=p+s*(axis*t+cross*t*t*.164+Y*(t*.28-.09*sin(t*PI)))
		f.tube(prev,q,.011*s,"dcaa75",.88,4)
		if k>1:
			for sign in [-1.,1.]:
				var end=q+axis*s*.183+cross*sign*s*sin(t*PI)*.189
				f.leaf(prev,end,s*.085,"fff9d9" if sign>0 else "ffe9bf")
		prev=q

func _hutch(f):
	# Raised painted boards, copper tacks and a sun-faded cedar roof.
	var front=Vector3(.345,0.,-1.67)
	f.block(front+Y*.856-Z*.492,Vector3(2.535,1.188,.984),"254950")
	for side in [-1.,1.]:
		var foot=front+X*(side*1.144)
		f.block(foot+Y*.245,Vector3(.173,.49,.26),WOOD)
		f.block(foot+Y*.1,Vector3(.231,.15,.292),"663528")
		shade.penumbra(foot+Y*.007,.324,.293,.33)
	for i in 15:
		var p=front+X*(i-7)*.168
		f.block(p+Y*.88+Z*.027,Vector3(.16,1.085,.083),["268587","419e99","378e91","429794","37898b"][i%5])
		for k in 2:
			var a=p+Vector3(rand.randf_range(-.065,.065),rand.randf_range(.38,1.24),.071)
			f.block(a,Vector3(.006,rand.randf_range(.035,.146),.003),"66ac9a")
		for h in [.39,1.334]:f.pod(p+Y*h+Z*.069,Vector3(.013,.013,.009),"324c43",O,6)
	for side in [-1.,1.]:
		f.block(front+X*side*1.22+Y*.875+Z*.073,Vector3(.118,1.177,.126),CREAM)
	for h in [.294,1.398]:
		f.block(front+Y*h+Z*.094,Vector3(2.695,.116,.189),WARM if h<1. else CREAM)
		f.block(front+Y*(h+.046)+Z*.112,Vector3(2.73,.039,.208),CREAM)
	# Sloped overlapping shingles, with a scalloped first row.
	for row in 5:
		for j in 13:
			var p=front+Vector3((j-6)*.236+.016*(row%2),1.479+.095*row,-.285*row+.28)
			var hue=["b0442f","ce5233","e5703e","c53e2b","db5b2a"][(j*3+row)%5]
			f.block(p,Vector3(.237,.091,.412),hue,Basis(X,.259))
			var c=Color(hue)
			for idx in range(f.points.size()-24,f.points.size()):
				var local=f.points[idx]-p
				f.colors[idx]=c.lerp(Color("692829"),.35 if local.z<0. else .06)
			if (j+row)%3!=0:
				var u=sin(j*1.35+row*2.21)
				var stain=p+Vector3(.084*cos(j*4.25),.034+.018*u,.062-.064*u)
				f.block(stain,Vector3(.007,.004,.113+.049*u),c.lightened(.113),Basis(X,.259))
			if row==0:f.pod(p+Vector3(0,-.044,.185),Vector3(.116,.058,.098),hue,Vector3(.264,0,0),9)
	f.block(front+Y*1.405+Z*.31,Vector3(3.046,.081,.2),WOOD)
	_badge(f,front+Vector3(-.448,1.646,.56))
	# A round-top doorway keeps the bottom of the ladder away from the hens.
	var door=front-X*.448+Z*.123
	f.block(door+Y*.614,Vector3(.673,.602,.051),"392929")
	f.tube(door+Y*.915-Z*.02,door+Y*.915+Z*.024,.337,"301c22",1.,26)
	for i in range(f.points.size()-54,f.points.size()):
		var v=f.points[i]
		f.colors[i]=Color("382423").lerp(Color("211c25"),smoothstep(.923,1.152,v.y))
	for s in [-1.,1.]:
		f.block(door+Y*.639+X*s*.368+Z*.04,Vector3(.091,.563,.109),"ed9c3e")
	for i in 14:
		var a=PI*i/14.
		var b=PI*(i+1)/14.
		var d=door+Y*.916+Z*.036
		f.beam(d+Vector3(.371*cos(a),.371*sin(a),0),d+Vector3(.371*cos(b),.371*sin(b),0),.101,.115,"ffb947" if i%2 else "ffcb64")
	for j in 27:
		var a=TAU*j/27.
		var p=door+Y*(.47+.027*sin(a*4.))+X*sin(a)*.264+Z*.039
		f.tube(p,p+Vector3(.066*cos(a*5.),.038*cos(a*3.),.048),.018,STRAW[j%5],.68,5)
	# Two folds of cloth caught up beside the dark threshold.
	for s in [-1.,1.]:
		var root=door+Vector3(.288*s,.731,.067)
		for j in 3:
			var q=door+Vector3(s*(.309-.078*j),1.02+.062*j,.076)
			var hue=["b1412c","ffc380","c54832"][j]
			f.tube(q,root-X*s*.016*j,.056,hue,.424,7)
			f.tube(root-X*s*.016*j,root+Vector3(-s*.043*j,-.16+j*.013,.037),.027,hue,1.52,7)
		f.pod(root,Vector3(.069,.032,.069),GOLD,O,8)

	var top=door+Y*.411+Z*.15
	f.block(top,Vector3(.937,.087,.364),"da8d3d")
	f.block(top+Y*.035,Vector3(.945,.026,.376),"ffdb8a")
	var desc=Vector3(-.287,-.358,.697)
	for j in 4:
		var p=top+X*(j-1.5)*.178
		var axis=Vector3(0.,desc.y,desc.z).normalized()
		f.block(p+desc*.5,Vector3(.174,.057,desc.length()),["bc6d2f","d38837","cd8240","ab612f"][j],Basis(X,axis.cross(X),desc.normalized()))
	for i in 5:
		var p=top+desc*(i+.73)/5.+Y*.05
		f.block(p,Vector3(.819,.042,.065),"ffce81",Basis(X,.352))
		for s in [-1.,1.]:f.pod(p+X*s*.33+Y*.024,Vector3(.019,.012,.015),"835132",O,6)
	shade.penumbra(top*Vector3(1.,0.,1.)+Vector3(-.13,.008,.31),.649,.734,.31)
	# The flower box hangs under four panes of honey-coloured glass.
	var win=front+X*.681+Y*.913+Z*.11
	f.block(win,Vector3(.746,.725,.105),"974827")
	for i in [-1.,1.]:
		for j in [-1.,1.]:
			f.block(win+X*i*.148+Y*j*.134+Z*.062,Vector3(.278,.237,.048),"ffd275" if j>0 else "fcaf38")
			f.block(win+X*i*.131+Y*j*.135+Z*.09,Vector3(.025,.208,.011),"ffe9a2",Basis(Z,-.5))
		f.block(win+X*i*.333+Z*.086,Vector3(.066,.668,.061),CREAM)
		f.block(win+Y*i*.299+Z*.086,Vector3(.706,.061,.064),CREAM)
	f.block(win+Z*.091,Vector3(.044,.6,.032),CREAM)
	f.block(win+Z*.091,Vector3(.67,.044,.032),CREAM)
	f.block(win+Y*.351+Z*.075,Vector3(.803,.062,.178),"ffb43b")
	var trough=win-Y*.399+Z*.16
	f.block(trough,Vector3(.953,.19,.277),WOOD)
	for i in 8:f.block(trough+X*(i-3.5)*.118+Z*.132,Vector3(.112,.188,.034),"d88342" if i%2 else "e8964b")
	f.block(trough+Y*.081,Vector3(.992,.037,.343),"ffcd79")
	f.block(trough+Y*.103,Vector3(.895,.027,.248),DARK)
	for i in 12:
		var s=trough+Vector3((i-5.5)*.073,.12,.014)
		f.leaf(s,s+Vector3(rand.randf_range(-.21,.2),.115,.185),.082,GRASS[i%5])
		if i%2==0:_bloom(f,s+Vector3(.013,.111 if i%4 else .165,.151),.52,"ffe3c1" if i%4 else "f35946")
	# Brass clapper, hung under the roof corner.
	bell=Node3D.new()
	add_child(bell)
	bell.position=front+Vector3(-1.119,1.37,.439)
	var piece=Form.new(lite)
	piece.tube(O,-Y*.158,.009,DARK)
	piece.wheel(-Y*.264,[[.092,.0,"bd6922"],[.103,.021,"fec447"],[.082,.049,"ef9521"],[.057,.117,"ffc94a"],[0.,.138,"ffdd74"]],14)
	piece.pod(-Y*.28,Vector3.ONE*.033,WOOD,O,8)
	piece.bake(bell,dye)

func _bloom(f,p,s,tint):
	for i in 6:
		var a=i*PI/3.
		var dir=X*sin(a)+Y*cos(a)
		_petal(f,p+dir*.089*s,a,s,tint)
	f.pod(p+Z*.033*s,Vector3(.065,.066,.05)*s,GOLD,O,7)

func _orchard(f):
	for h in [.23,.574]:f.block(Vector3(0,h,-2.351),Vector3(8.,.108,.076),"e2c289")
	for i in 25:
		var x=(i-12)*.341
		var p=Vector3(x,0.,-2.27)
		var h=.72+.043*sin(i*1.12)
		f.block(p+Y*h*.5,Vector3(.248,h,.078),CREAM)
		for j in range(f.points.size()-24,f.points.size()):
			if f.points[j].y<.02:f.colors[j]=Color("b9ac78")
		f.block(p+Y*h,Vector3(.173,.173,.077),CREAM,Basis(Z,.7854))
		for j in [.235,.565]:f.pod(p+Y*j+Z*.043,Vector3(.02,.02,.012),"be824b",O,6)
	shade.penumbra(Vector3(-2.285,.007,-2.26),2.31,.524,.284)
	for i in 33:
		var p=Vector3(rand.randf_range(-4.,4.),rand.randf_range(.26,.95),rand.randf_range(-4.7,-3.13))
		if lite and i%2:continue
		f.pod(p,Vector3(.712,.578,.704),GRASS[i%4],O,8)
	# Low orange tree, framing the left side of the opening.
	var trunk=Vector3(-3.328,0.,-1.485)
	f.tube(trunk,trunk+Vector3(.18,1.64,-.14),.225,WOOD,.52,11)
	f.tube(trunk+Vector3(.072,.65,-.046),trunk+Vector3(.69,1.53,-.17),.139,WOOD,.57,9)
	for i in 6:
		var a=i*PI/3.
		f.tube(trunk+Y*.362,trunk+Vector3(sin(a)*.42,.026,cos(a)*.41),.116,WOOD,.22,7)
	for i in 11:
		var p=trunk+Vector3(rand.randf_range(-.534,1.13),rand.randf_range(1.64,2.135),rand.randf_range(-.653,.379))
		f.pod(p,Vector3(.639,.518,.566),GRASS[i%4],Vector3(.14,i,.39),9)
		for j in 6:
			var a=TAU*j/6.+.33*i
			var stem=p+Vector3(.352*cos(a),.26*sin(a),.36)
			var tip=stem+Vector3(.336*cos(a),.31*sin(a),.21)
			f.leaf(stem,tip,.117,["438339","6a9a2e","829f30"][j%3])
	for i in 90:
		var p=Vector3(rand.randf_range(-3.72,3.59),.009,rand.randf_range(-1.94,3.81))
		if p.x> -2.8 and p.x<1.24 and p.z>-.6 and p.z<2.65:continue
		if p.x>-.96 and p.x<1.75 and p.z<-.58:continue
		var s=rand.randf_range(.119,.494)
		for j in 6:
			var a=j*TAU/6.+i
			f.leaf(p,p+Vector3(.58*sin(a),rand.randf_range(.415,.965),.58*cos(a))*s,s*.17,GRASS[(j+i)%5])
		if i%3==0:
			f.tube(p,p+Y*s,.011,"5c922e",1.,4)
			_bloom(f,p+Y*s,s*1.91,["ffeab3","fff6df","ff9c27","ff724d"][i%4])
	for i in 162:
		var p=Vector3(rand.randf_range(-3.5,3.5),.004,rand.randf_range(-2.,3.72))
		if p.distance_to(NEST)<.68:continue
		if absf(p.x+.62)<1.96 and p.z>-.7 and p.z<2.14:
			if i%4:continue
			f.pod(p,Vector3(.041,.009,.028),"ca9656",O,6)
		else:
			for j in 3:
				f.leaf(p,p+Vector3(rand.randf_range(-.084,.084),rand.randf_range(.042,.128),rand.randf_range(-.067,.071)),.022,GRASS[(j+i)%5])

func _garden(f):
	# Orange-bearing bough and a few sprays spilling over the white fence.
	for i in 4:
		var stem=Vector3([-3.422,-3.06,-2.78,-2.11][i],[1.769,1.986,1.594,1.839][i],-.693)
		var q=stem+Vector3(.164,-.35-.09*sin(i*3.),.21)
		f.tube(stem+Vector3(-.186,.203,-.784),stem,.042,WOOD,.73,6)
		f.tube(stem,q,.028,DARK,.42,6)
		for j in 4:
			var a=j*1.57+i
			var b=stem.lerp(q,.54)
			f.leaf(b,b+Vector3(.335*cos(a),.172*sin(a),.205),.101,["428a38","86ad34","557d3d","7fa840"][j])
		f.pod(q,Vector3(.137,.145,.138)*[1.,.84,1.13,.87][i],"f98912",O,12)
		f.leaf(q+Y*.12,q+Vector3(-.215,.177,.125),.075,"438531")
		f.pod(q+Vector3(-.056,.083,.1)*[1.,.84,1.13,.87][i],Vector3(.018,.019,.015),"ffe18a",O,7)
	for i in 22:
		var s=Vector3(-3.6+i*.132,.005,-2.+.163*sin(i*.33))
		if i>16:s+=X*1.95
		_cluster(f,s,.2+.23*absf(sin(i*1.49)),i)
	for i in 12:
		var s=Vector3(-3.61+.28*cos(i*.933),.004,-1.47+i*.403)
		_cluster(f,s,.352+.23*absf(sin(i*.74)),i)
	for i in 21:
		var p=Vector3(-3.79+i*.318,.007,3.38+.38*cos(.97*i)+.086*sin(3.*i))
		_cluster(f,p,.39+rand.randf_range(.036,.313),i)
	for j in [0,1,2]:
		var clump=Form.new(lite)
		for i in 6:
			var x=(i-2.5)*.136
			var p=Vector3(x*.77,.007,.12*sin(i*2.4))
			var top=p+Vector3(.36*x,.424+.218*sin(i*1.76),.061)
			clump.tube(p,top,.013,"4d8632",.6,5)
			clump.leaf(p.lerp(top,.19),top-Y*.04+X*.156,.071,"82aa37")
			clump.leaf(p.lerp(top,.28),top-Y*.147-X*.152,.052,"528836")
			_bloom(clump,top,[.59,.47,.73][i%3],["ffe590","ff8356","ffefdf"][(i+j)%3])
		var obj=clump.bake(self,dye)
		obj.position=[Vector3(-3.23,0,2.58),Vector3(-2.59,0,-1.39),Vector3(.49,0,3.37)][j]
		sprigs.append(obj)

func _cluster(f,p,s,j):
	var n=6 if lite else 9
	var tones=["327044","549139","8cb237","558638","92b541","689a39"]
	for k in n:
		var a=TAU*k/n+1.72*j
		var dir=Vector3(sin(a),0,cos(a))
		var end=p+(dir*(.64+.21*sin(3.*a))+Y*(.58+.34*cos(a*2.)))*s
		_blade(f,p,end,.186*s,tones[(k+j)%6])
	if not lite or j%4==0:shade.penumbra(p+Y*.007,s*.82,s*.819,.23,9)

# Petals face the viewer and only need their front surface.
func _petal(f,p,a,s,tint):
	var across=Vector3(cos(a),-sin(a),0)
	var up=Vector3(sin(a),cos(a),0)
	var k=f.points.size()
	f._point(p+Z*.042*s,Z,Color(tint).lightened(.07))
	for i in 7:
		var angle=i*TAU/7.
		var side=across*sin(angle)
		var top=up*cos(angle)
		var n=(side*.7+top*.53+Z*.68).normalized()
		f._point(p+(side*.058+top*.083)*s,n,Color(tint))
		f._tri(k,k+i+1,k+1+(i+1)%7)

func _blade(f,a,b,w,color):
	var axis=b-a
	var tangent=axis.cross(Y).normalized()
	var lift=tangent.cross(axis).normalized()
	var k=f.points.size()
	var hue=Color(color)
	f._point(a+axis*.5+lift*w*.57,lift,hue)
	for i in 8:
		var u=TAU*i/8.
		var s=.5+.5*cos(u)
		var off=tangent*sin(u)
		var normal=(lift+off*.72+axis.normalized()*(s-.5)).normalized()
		f._point(a+axis*s+off*w+lift*w*.23*sin(s*PI),normal,hue.darkened(.32*(1.-s)))
		f._tri(k,k+i+1,k+(i+1)%8+1)

func _badge(f,at):
	# Brass-framed enamel hen with an oak back and two inlaid ears of wheat.
	f.pod(at-Z*.026,Vector3(.461,.155,.059),"763729",O,18)
	f.pod(at,Vector3(.445,.145,.055),"ffb541",O,18)
	f.pod(at+Z*.02,Vector3(.41,.127,.047),"26666c",O,18)
	var bird=at+Z*.068
	f.pod(bird-X*.009-Y*.017,Vector3(.109,.065,.02),CREAM,Z*.14,10)
	f.pod(bird+Vector3(.074,.027,0.),Vector3(.055,.056,.019),"fff7da",O,10)
	for i in 2:
		f.pod(bird+Vector3(-.105-.012*i,.008+.02*i,0.),Vector3(.035,.063,.014),CREAM,Z*(.691+.51*i),8)
		f.pod(bird+Vector3(.045+.033*i,.072+.012*i,0.),Vector3(.022,.026,.012),"ee522e",O,7)
	f.pod(bird+Vector3(.092,.041,.018),Vector3.ONE*.011,DARK,O,7)
	f.pod(bird+Vector3(.135,.018,.004),Vector3(.026,.014,.012),GOLD,O,7)
	f.pod(bird+Vector3(-.025,-.017,.018),Vector3(.056,.031,.01),"efa234",Z*-.25,8)
	for side in [-1.,1.]:
		var p=at+X*.193*side+Z*.066
		f.tube(p-Y*.048,p+X*.155*side+Y*.025,.006,CREAM,.72,5)
		for j in 3:
			for s in [-1.,1.]:
				f.pod(p+Vector3(side*(.032+.047*j),-.031+.023*j+s*.019,0),Vector3(.012,.027,.008),GOLD,Z*(-.99*side+.79*s),6)
