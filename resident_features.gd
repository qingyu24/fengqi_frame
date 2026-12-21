extends "res://rig_mesh.gd"
# Small facial parts and swept locks are skinned into the same surface as
# the coat. The lip weights blend between states on the curved cheek.
const EYE_COLOR=["975128","835831","894222","8f4221","3f714f","a05629","8c4724","486570","8c4a2d","9b4121","8d5a28","536145"]
const CHEEK=["ee7156","be5940","ef7659","f16b46","cc5436","f47052","f77951","f38453","dc6b4d","ff7258","c64e38","f07357"]
const PROFILE=[[-.449,0],[-.424,.178],[-.372,.304],[-.291,.403],[-.194,.466],[-.14,.49],[-.078,.507],[.029,.507],[.182,.47],[.298,.388],[.393,.213],[.43,0]]
var shape_width=1.

func _point(p:Vector3,n:Vector3,c:Color,second:int=0,t:float=0.,third:int=0,w:float=0.):
	vertex.append(rest[idx]+p)
	normal.append(n)
	pigment.append(c)
	joints.append(idx)
	joints.append(second)
	joints.append(third)
	joints.append(0)
	influence.append(maxf(0.,1.-t-w))
	influence.append(t)
	influence.append(w)
	influence.append(0.)

# One-taper oval sweep. The outer ridge catches a band of warmer colour.
func lock(a:Vector3,b:Vector3,c:Vector3,width:float,depth:float,tint:String,out:Vector3=Vector3.BACK,steps:int=7):
	var col=Color(tint)
	var cuts=steps if not lite else maxi(3,steps-2)
	var count=8 if not lite else 6
	for j in cuts+1:
		var f=float(j)/cuts
		var p=a.lerp(b,f).lerp(b.lerp(c,f),f)
		var u=(b-a).lerp(c-b,f).normalized()
		var x=u.cross(out).normalized()
		var z=x.cross(u).normalized()
		var radius=pow(maxf(sin(f*PI),0.),.51)*lerpf(1.13,.74,f)
		var first=vertex.size()
		for k in count:
			var angle=k*TAU/count
			var radial=sin(angle)*width*x+cos(angle)*depth*z
			var n=(x*sin(angle)*depth+z*cos(angle)*width).normalized()
			n=(n-u*cos(f*PI)*(.33 if j>0 and j<cuts else 5.)).normalized()
			var sheen=clampf(.32*n.y+.08*n.z,.0,.5)
			var rgb=col.darkened(.18*f).lerp(col.lightened(.28),sheen)
			_point(p+radial*radius,n,rgb)
			if not j:continue
			var q=first+k-count
			var t=first+(k+1)%count-count
			if j>1:indices.append_array(PackedInt32Array([q,q+count,t]))
			if j<cuts:indices.append_array(PackedInt32Array([t,q+count,t+count]))

func _z(x,y):
	var r=.507
	for i in range(1,PROFILE.size()):
		if y<=PROFILE[i][0]:
			var a=PROFILE[i-1]
			var b=PROFILE[i]
			r=lerpf(a[1],b[1],inverse_lerp(a[0],b[0],y))
			break
	return .031+.94*sqrt(maxf(.0,r*r-x*x/(shape_width*shape_width)))

func _mouth(head,id):
	var jaw=joint("Speaking",head,Vector3.ZERO)
	var corners=joint("Smile",head,Vector3.ZERO)
	idx=head
	var bands=[0.,.165,.46,.71,.82,1.]
	var colors=["722820","511e20","622124","b23c39","f47966","d64941"]
	var segments=14 if not lite else 10
	var start=vertex.size()
	var half=.073 if id in [1,10] else .098 if id in [3,9] else .087
	for j in bands.size():
		for k in segments+1:
			var u=k*2./segments-1.
			var v=maxf(.0,1.-u*u)
			var x=half*u
			var y=(-.199 if id in [1,10] else -.18)+u*u*.022-bands[j]*(.023*v+.004)
			var lip=.013 if not lite else .008
			var z=_z(x,y)+lip
			var amount=bands[j]*v
			var tint=Color(colors[j]).darkened(u*u*.48)
			# Lip centre follows the jaw. Corners smile or straighten
			# independently without opening the mouth.
			_point(Vector3(x,y,z),Vector3(1.88*x,-.41,.91).normalized(),tint,jaw,amount,corners,u*u)
			if j>0 and k>0:
				var i=start+(j-1)*(segments+1)+k-1
				indices.append_array(PackedInt32Array([i,i+1,i+segments+1,i+1,i+segments+2,i+segments+1]))
	return [jaw,corners]

func face(head,id,skin,hair):
	shape_width=1.038 if id in [1,3] else (.958 if id in [7,10,11] else 1.)
	var start=vertex.size()
	turn(Vector3(0.,0.,.031),PROFILE,skin,Vector3(shape_width,1.,.94),Vector3.ZERO,44 if lite else 40)
	rouge=Color(CHEEK[id]).lerp(Color(skin),.28 if id in [1,4,10] else .09)
	face_tint(start)
	var chin=Color("d56538").lerp(Color(skin),.34)
	var nose=.112 if id in [1,3,10] else .076 if id in [2,5,9] else .094
	oval(0.,-.101,.501,nose,.063,.067,chin.to_html(false),0.,.0,0.,12)
	oval(-.013,-.085,.531,nose*.272,.016,.01,Color(skin).lightened(.2).to_html(false),0.,0.,0.,6)
	for s in [-1,1]:
		oval(.489*s*shape_width,-.064,.033,.169,.197,.16,skin)
		oval(.507*s*shape_width,-.071,.091,.091,.129,.05,Color(skin).lerp(rouge,.58).to_html(false))
		if id in [0,2,5,8,11]:
			var metal="ffd16d" if id in [0,2] else "ffe9c6"
			oval(.512*s*shape_width,-.137,.113,.052,.054,.055,metal)
		if id in [0,3,6,9,11]:
			for i in 3:
				var fx=(.297+.033*i)*s
				var fy=-.145+(.023 if i==1 else .0)
				oval(fx,fy,_z(fx,fy)+.002,.018,.016,.014,Color("bd5332").lerp(Color(skin),.29).to_html(false),0.,.0,.0,6)
		if id in [1,2,8]:
			for k in 2:
				var fx=.309
				var fy=-.066
				var a=Vector3(s*fx,fy-.014*k,_z(fx,fy)+.005)
				var b=Vector3(s*(fx+.025),fy-.024*k,_z(fx+.025,fy)+.008)
				var c=Vector3(s*(fx+.052),fy+.017-.041*k,_z(fx+.052,fy)+.006)
				lock(a,b,c,.006,.005,Color(skin).darkened(.27).to_html(false),Vector3.BACK,4)
	if id in [1,10]:
		var moustache="a68b70" if id==1 else hair
		for s in [-1,1]:
			lock(Vector3(.0,-.125,.511),Vector3(.093*s,-.117,.55),Vector3(.214*s,-.158,.437),.042,.047,moustache)
	var mouth=_mouth(head,id)
	var eyes=[]
	var lids=[]
	var pupils=[]
	var brows=[]
	for k in 2:
		var s=k*2-1
		var x=(.183 if id==9 else .194)*s
		var y=-.03 if id==9 else -.017
		var high=1.065 if id in [5,9] else (.853 if id in [1,2,8,10] else 1.)
		var w=.94 if id in [4,7,10] else 1.
		var brown="684234" if id in [1,2] else hair
		var z=_z(x,y)
		var brow_y=.139 if id in [2,7,11] else .131
		brows.append(joint("Brow"+str(k),head,Vector3(x,brow_y,_z(x,brow_y)+.012)))
		var thick=.028 if id in [1,3,4,7] else .019
		lock(Vector3(-s*.083,-.006,.02),Vector3(s*.01,.023,.015),Vector3(s*.083,.002,-.039),thick,.018,brown,Vector3.BACK,6)
		lids.append(joint("Lash"+str(k),head,Vector3(x,y,z-.061)))
		lock(Vector3(-.091*s,-.014,.019),Vector3(.0,.052,.01),Vector3(.101*s,-.021,-.054),.017,.012,"452320",Vector3.BACK,6)
		var eye=joint("Blink"+str(k),head,Vector3(x,y,z+.005))
		eyes.append(eye)
		var a=.391*s
		oval(0.,.006,.0,.184*w,.211*high,.05,"492521",0.,.0,a,17)
		oval(0.,-.002,.008,.173*w,.191*high,.055,"fff5d9",0.,.0,a,17)
		if id in [0,2,5,6,8,9,11]:
			for j in 2:
				oval((.075-.012*j)*s,.057+.021*j,-.032,.018,.056,.018,"4a2720",-.99*s,.0,a,7)
		pupils.append(joint("Iris"+str(k),eye,Vector3(0.,.0,.01)))
		var col=Color(EYE_COLOR[id])
		oval(-.006*s,.004,.02,.145*w,.174*high,.048,"482721",.0,.0,a,17)
		oval(-.004*s,-.005,.031,.127*w,.148*high,.044,col.to_html(false),.0,.0,a,17)
		oval(-.003*s,.013,.04,.122*w,.134*high,.041,"28181b",.0,.0,a,17)
		oval(-.027,.047*high,.059+.009*s,.051,.051,.017,"fffdf0",0.,0.,a,11)
		oval(.021,-.045*high,.058-.01*s,.021,.019,.015,"fff5de",0.,0.,a,8)
		oval(-.013,-.064*high,.046,.047*w,.014,.014,col.lightened(.43).to_html(false),-.23*s,.0,a,7)
	idx=head
	return [eyes,pupils,brows,mouth[0],mouth[1],lids]

# Each silhouette uses a back cap, two temples and a few curved, tapered
# locks. Hair pins and combs sit in their own character's parting.
func style(id,hair,trim):
	var ally=Color(hair)
	var light=ally.lightened(.136 if id in [1,2] else .088).to_html(false)
	var shade=ally.darkened(.16).to_html(false)
	var crown=.065 if id in [0,3,4,5,6] else .118
	var volume=.984 if id in [0,3,4,5,6] else 1.113
	oval(0,crown,-.123,1.108*shape_width,volume,1.053,hair,0.,0.,0.,22)
	# Bridge fringe and back without an abrupt band of skin at the temples.
	oval(0,.242,.089,1.036*shape_width,.575,.714,hair,.032,0.,0.,21)
	for s in [-1,1]:
		var drop=[-.21,-.078,-.109,-.115,-.135,-.24,-.23,-.119,-.176,-.127,-.146,-.169][id]
		var end=.466 if id not in [1,7,10] else .508
		lock(Vector3(.245*s,.412,.123),Vector3(.558*s*shape_width,.273,.214),Vector3(end*s*shape_width,drop,.161),.109,.099,hair,Vector3(.82*s,0.,.612))
		lock(Vector3(.311*s,.328,.063),Vector3(.567*s,.207,.068),Vector3(.529*s,.021,-.106),.117,.088,shade,Vector3.RIGHT*s)
		if id in [0,2,5,6,8,11]:
			# A tuck behind the ear catches the rim light.
			lock(Vector3(.389*s,.194,.011),Vector3(.563*s,.03,-.101),Vector3(.396*s,-.265,-.181),.119,.081,hair,Vector3.RIGHT*s)
	if id==0:
		# A clipped bob under the mail cap, buttoned twice at the temple.
		_bob(hair,-.342)
		_part(-1.,.302,hair,light)
		for k in 2:oval(.424+k*.021,.163-.052*k,.305-k*.023,.162,.027,.032,"ffc252",-.397,.0,.91,8)
	elif id==1:
		# A receding hairline and combed silver crest, with a pencil.
		for s in [-1,1]:
			lock(Vector3(.072*s,.405,.23),Vector3(.339*s,.389,.417),Vector3(.493*s,.027,.136),.088,.114,shade,Vector3(.36*s,.0,1.))
		lock(Vector3(.33,.288,.267),Vector3(.21,.54,.383),Vector3(-.379,.186,.37),.149,.095,hair)
		lock(Vector3(.289,.289,.223),Vector3(.148,.471,.498),Vector3(-.274,.224,.398),.087,.063,light)
		oval(.544,.115,-.081,.051,.585,.046,"eaae4b",.005,.751,.0,9)
		oval(.543,.298,.091,.052,.073,.051,"ad4d37",.0,.751,.0,8)
	elif id==2:
		# High bun. Three combed bands meet the orchard flower.
		oval(.06,.555,-.397,.603,.573,.539,hair,0.,0.,0.,16)
		oval(.06,.431,-.35,.624,.123,.51,"8a392b",.041,.07,0.,15)
		for j in 3:
			lock(Vector3(.131,.43+j*.028,.186-j*.061),Vector3(.065,.34+j*.089,.479-j*.03),Vector3(-.481,.152+j*.029,.177-j*.056),.106,.088,[hair,light,hair][j])
		lock(Vector3(.061,.429,.199),Vector3(.356,.354,.422),Vector3(.477,.06,.189),.089,.096,hair)
		oval(.346,.467,-.16,.087,.41,.099,"8b552e",-.965,.29)
		oval(.512,.568,-.124,.119,.102,.086,"e8b14a")
	elif id==3:
		# Warm uneven curls and a dusting of flour by the right ear.
		for j in 6:
			var a=-.984+j*.374
			var y=.297+.032*cos(j*2.57)
			oval(.463*sin(a),y,.445*cos(a),.278,.232,.192,hair,.4-a*.731,.0,a,13)
		lock(Vector3(.164,.391,.327),Vector3(.063,.246,.509),Vector3(-.136,.147,.453),.081,.081,hair)
		oval(.383,-.144,.33,.091,.033,.018,"ffe9be",-.36,.0,.94,9)
		oval(.425,-.103,.304,.03,.028,.019,"ffe9be",-.36,.0,.94,8)
	elif id==4:
		# Tight coils along the bottom of the fisherman's watch cap.
		for j in 11:
			var a=-1.28+j*.255
			oval(.436*sin(a),.287+.014*sin(2.91*j),.414*cos(a),.182,.17,.168,hair,.47,.0,a,11)
		for j in 4:
			var a=-.27+j*.351
			oval(.478*sin(a),.313+.017*sin(j),.401*cos(a),.134,.135,.106,shade,0.,0.,a,10)
	elif id==5:
		# Her broad side braid is held by two bands in the clinic colours.
		_part(1.,.311,hair,light)
		_braid(-1.,hair,"de492d",1.14)
		lock(Vector3(.422,.294,.101),Vector3(.626,-.023,-.081),Vector3(.455,-.352,-.167),.13,.122,hair,Vector3.RIGHT)
	elif id==6:
		# Loose hair below a straw brim, one side held back by a leaf.
		_bob(hair,-.477)
		_part(-1.,.289,hair,light)
		oval(.443,.144,.288,.083,.176,.066,"82ac48",-.663,-.11,.66,10)
		oval(.438,.092,.292,.045,.049,.044,"ece190")
	elif id==7:
		# Irregular part, ragged ends under the potter's rolled headband.
		oval(0,.391,-.064,1.051,.27,.975,"324b64",.021,-.017,0.,21)
		for j in 6:
			var x=-.347+.123*j
			var knee=Vector3(x-.031,.221+.09*sin(j*1.72),.56-.91*x*x)
			var tip=Vector3(x+.124,.171+.057*cos(j*2.32),.461-.992*(x+.124)*(x+.124))
			lock(Vector3(x-.083,.46,.286-x*x),knee,tip,.092,.079,hair)
		for j in 3:
			lock(Vector3(-.206+j*.075,.393,.001),Vector3(-.126+j*.082,.689,.073),Vector3(.107+j*.118,.66-.03*j,.123),.154,.117,hair)
		for j in 3:oval(.502+.047*j,.35-.111*j,-.218,.096,.217,.086,hair,-.54,.21)
	elif id==8:
		# Brushed side fringe, silver forelock and a bob cut to the jaw.
		_bob(hair,-.276)
		_part(1.,.473,hair,hair)
		lock(Vector3(-.177,.459,.251),Vector3(.121,.292,.554),Vector3(.423,.21,.214),.027,.026,"afa29d")
		for k in 2:lock(Vector3(-.241,.391,.324-k*.041),Vector3(-.493,.217,.264-k*.037),Vector3(-.468,-.058,.171-k*.03),.018,.024,light)
	elif id==9:
		# Small offset bangs deliberately echo her brother's curls.
		for j in 6:
			var a=(j-2.5)*.363
			oval(.46*sin(a),.32+.029*cos(1.9*j),.428*cos(a),.245,.226,.195,hair,.29-a,0.,a,12)
		lock(Vector3(-.058,.47,.229),Vector3(-.076,.24,.539),Vector3(.124,.173,.478),.114,.084,hair)
		for s in [-1,1]:_braid(s,hair,"eb5837",1.)
	elif id==10:
		# Asymmetrical knot tied above the crown. One loose wave falls back.
		oval(-.085,.532,-.331,.547,.514,.544,hair,.24,.0,0.,15)
		oval(-.064,.418,-.31,.507,.104,.464,"e9af48",.21,0.,0.,13)
		_part(-1.,.45,hair,light)
		lock(Vector3(.381,.436,.113),Vector3(.556,.211,.269),Vector3(.44,-.028,.263),.066,.074,hair)
		oval(.493,-.149,.149,.029,.123,.028,"e8af53")
		oval(.494,-.234,.147,.042,.059,.045,"ffd684")
	else:
		# Swept forehead and a high ponytail tied clear of the water gauge.
		oval(.177,.439,-.409,.359,.319,.353,"c65b32",.054,-.85,.0,13)
		for j in 4:
			var x=(j-1.5)*.12
			lock(Vector3(.148+x*.32,.422,-.377),Vector3(.411+x,.782,-.671),Vector3(.452+x,-.263-.061*sin(j),-.321),.123,.148,hair,Vector3.FORWARD,9)
		_part(1.,.462,hair,light)
		for j in 2:oval(-.403-.036*j,.227-.066*j,.377-.031*j,.148,.038,.036,"d34d22",.46,.14,-.668)
		oval(-.395,.184,.419,.068,.073,.064,"fff1bb")

func _part(s,y,hair,light):
	lock(Vector3(-.202*s,y,.301),Vector3(.073*s,.18+y*.28,.588),Vector3(.448*s,.129,.234),.134,.101,hair)
	lock(Vector3(-.21*s,y,.289),Vector3(.053*s,.128+y*.34,.598),Vector3(.291*s,.208,.393),.054,.068,light)
	lock(Vector3(-.17*s,y,.294),Vector3(-.297*s,.2+y*.28,.465),Vector3(-.468*s,.058,.203),.102,.095,hair)

func _bob(hair,bottom):
	for j in 11:
		var a=PI+(j-5)*.241
		var x=sin(a)
		var z=cos(a)
		var drop=bottom+.028*cos(1.68*j)
		lock(Vector3(x*.437,.267,-.103+z*.457),Vector3(x*.587,.0,-.104+z*.563),Vector3(x*.432,drop,-.105+z*.45),.163,.139,hair,Vector3(x,0.,z))

func _braid(s,hair,tint,size):
	oval(.47*s,.195,-.233,.32*size,.383*size,.33*size,hair,.391*s,.0,.0,13)
	oval(.515*s,.095,-.217,.201,.099,.275,tint,.437*s)
	for j in 5:
		oval((.555+j*.014)*s,.046-.111*j*size,-.213+.019*j,.176*size,.229*size,.199*size,hair,(.52 if j%2==0 else -.53)*s,.035,.0,10)
	oval(.613*s,.04-.543*size,-.121,.178,.091,.18,tint,.145*s)
	oval(.618*s,.047-.638*size,-.087,.161,.212,.189,hair,.121*s)

# A shallow leather or cloth strap follows a path laid onto the garment.
# The two side rows bevel into the fabric, and catch a separate edge tint.
func _strap(path:Array,half:float,tint:String):
	var col=Color(tint)
	var cross_section=[-1.,-.84,.84,1.] if lite else [-1.,-.86,-.72,.72,.86,1.]
	var count=cross_section.size()
	for i in path.size():
		var p:Vector3=path[i]
		var a:Vector3=path[maxi(0,i-1)]
		var b:Vector3=path[mini(path.size()-1,i+1)]
		var tangent=(b-a).normalized()
		var radial=Vector3(p.x,maxf(0.,p.y-.26)*2.,p.z).normalized()
		var side=tangent.cross(radial).normalized()
		var norm=side.cross(tangent)
		for j in count:
			var u=cross_section[j]
			var edge=absf(u)
			var v=vertex.size()
			var normal_dir=(norm+side*u*(1.41 if edge>.95 else .18)).normalized()
			var shade=col.lightened(.25 if edge>.76 and edge<.95 else .0)
			_point(p+side*(half*u)+norm*(.009-.016*pow(edge,9)),normal_dir,shade)
			if j and i:indices.append_array(PackedInt32Array([v-count-1,v-1,v-count,v-1,v,v-count]))

func satchel():
	_strap([Vector3(-.322,.001,.108),Vector3(-.285,.024,.165),
		Vector3(-.201,.071,.219),Vector3(-.087,.138,.247),
		Vector3(-.019,.174,.25),Vector3(.103,.247,.245),
		Vector3(.182,.312,.21),Vector3(.217,.368,.154),
		Vector3(.216,.408,.067),Vector3(.213,.412,-.057),
		Vector3(.189,.356,-.171),Vector3(.131,.285,-.239),
		Vector3(.011,.197,-.26),Vector3(-.099,.128,-.25),
		Vector3(-.221,.071,-.211),Vector3(-.327,.008,-.106)],.035,"773a24")
	oval(-.103,.125,.266,.078,.056,.021,"d58b37",.57,.0,-.28,9)
	turn(Vector3(-.331,-.04,.021),[[-.168,0],[-.154,.103],[-.115,.153],[.025,.165],[.079,.149],[.105,0]],"974623",Vector3(.91,1.,1.14),Vector3.ZERO,12)
	oval(-.344,.017,.109,.292,.193,.215,"c46d31",0.,0.,-.22,11)
	oval(-.389,-.028,.197,.062,.062,.032,"ffc15b",0.,0.,-.51,9)

# Apron panel and open patch pocket follow the same waist curve. Rows store
# the height, radius of the coat, cloth half-width, and outward offset.
func _panel(rows:Array,width:float,tint:String):
	var col=Color(tint)
	var count=6 if lite else 10
	for i in rows.size():
		var row=rows[i]
		var shade=col.lightened(.19 if i in [1,rows.size()-2] else .0)
		for j in count+1:
			var x=row[2]*(2.*j/count-1.)
			var z=.859*sqrt(row[1]*row[1]-x*x)
			var v=vertex.size()
			_point(Vector3(x*width,row[0],z+row[3]),Vector3(x,.032,z).normalized(),shade)
			if j and i:indices.append_array(PackedInt32Array([v-count-2,v-1,v-count-1,v-1,v,v-count-1]))

func apron(width:float,tint:String,pocket:String):
	_panel([[-.148,.329,.193,.012],[-.131,.333,.217,.014],[-.116,.335,.224,.015],
		[-.1,.336,.224,.015],[.013,.327,.221,.014],[.168,.28,.193,.017],
		[.27,.292,.18,.014],[.286,.293,.176,.014],[.302,.294,.169,.013]],width,tint)
	_panel([[-.054,.33,.082,.02],[-.04,.33,.108,.029],[-.009,.329,.122,.034],
		[.024,.326,.122,.035],[.07,.31,.122,.035],[.084,.307,.124,.029]],width,pocket)
	for s in [-1,1]:
		var x=width*s
		_strap([Vector3(.133*x,.245,.236),Vector3(.142*x,.31,.243),
			Vector3(.158*x,.363,.194),Vector3(.162*x,.405,.137),
			Vector3(.166*x,.429,.051),Vector3(.171*x,.426,-.061),
			Vector3(.168*x,.396,-.13),Vector3(.152*x,.331,-.214),
			Vector3(.108*x,.204,-.237)],.032,tint)
		oval(.137*x,.269,.264,.055,.055,.029,"ffbd46",0.,0.,s*.35,9)
