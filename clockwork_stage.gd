extends Node3D
## Three cam-driven carvings for the turntable. Geometry is batched by motion.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const GOLD="e99a32"
const HONEY="ffe398"
const LEMON="ffcc55"
const IVORY="fff0cb"
const TEAL="187577"
const INK="25273b"
const SKY="7cd6cf"
const RED="c43125"
const BERRY="852620"
const OAK="93512c"
const WALNUT="532a22"
const WHITE="fff9e8"
const PEEL="f37818"
const LIME="accf43"
const GREEN="397542"
const CLOTH=["f5af24","1ba994","ee4230"]
const WOOD="""
shader_type spatial;
render_mode diffuse_burley;
varying vec3 p;
varying vec3 paint;
void vertex(){
	p=VERTEX;
	paint=OUTPUT_IS_SRGB?COLOR.rgb:mix(COLOR.rgb/12.92,pow((COLOR.rgb+.055)/1.055,vec3(2.4)),step(vec3(.04045),COLOR.rgb));
}
void fragment(){
	vec3 a=p*vec3(14.,31.,16.);
	float ring=a.y*3.22+a.x+.45*a.z+sin(a.x*.8+a.z)*1.36;
	float grain=.026*sin(ring)+.019*cos(ring*2.94);
	if(COLOR.a<.8){
		grain=.036*sin(p.x*384.)+.032*cos(p.y*367.);
	}
	ALBEDO=paint*(.985+grain);
	ROUGHNESS=.66;
	SPECULAR=.23;
}
"""

class Carver:
	var v=PackedVector3Array()
	var n=PackedVector3Array()
	var c=PackedColorArray()
	var f=PackedInt32Array()
	var lite:bool
	func _init(small:bool):
		lite=small
	func pt(q,normal,dye):
		v.append(q)
		n.append(normal)
		c.append(dye)
	func tri(i,j,k):
		f.append(i)
		f.append(j)
		f.append(k)
	func panel(a,b,q,d,dye):
		var normal=(q-a).cross(b-a).normalized()
		var j=v.size()
		for w in [a,b,q,d]:
			pt(w,normal,dye)
		tri(j,j+1,j+2)
		tri(j,j+2,j+3)
	func box(p,dim,tone,rot=O):
		var mat=Basis.from_euler(rot)
		var x=mat.x*dim.x*.5
		var y=mat.y*dim.y*.5
		var z=mat.z*dim.z*.5
		var hue=Color(tone)
		panel(p-x+y-z,p+x+y-z,p+x+y+z,p-x+y+z,hue.lightened(.089))
		panel(p-x-y+z,p+x-y+z,p+x-y-z,p-x-y-z,hue.darkened(.196))
		panel(p-x-y+z,p-x+y+z,p+x+y+z,p+x-y+z,hue)
		panel(p+x-y-z,p+x+y-z,p-x+y-z,p-x-y-z,hue)
		panel(p+x-y+z,p+x+y+z,p+x+y-z,p+x-y-z,hue.darkened(.054))
		panel(p-x-y-z,p-x+y-z,p-x+y+z,p-x-y+z,hue.darkened(.054))
	func egg(p,r,tone,angle=O,steps=14):
		if lite:steps=maxi(6,int(steps*.72))
		var basis=Basis.from_euler(angle)
		var hue=Color(tone)
		var count=maxi(4,int(steps*.55))
		var start=v.size()
		for row in count+1:
			var b=PI*row/count
			var t=-cos(b)
			var l=sin(b)
			var dye=hue.darkened(.125*pow(1.-float(row)/count,2))
			for j in steps:
				var u=TAU*j/steps
				var d=Vector3(l*sin(u),t,l*cos(u))
				pt(p+basis*(d*r),basis*(d/r).normalized(),dye)
				if row>0:
					var a=start+(row-1)*steps+j
					var h=start+(row-1)*steps+(j+1)%steps
					if row>1:tri(a,a+steps,h)
					if row<count:tri(h,a+steps,h+steps)
	# A turned bead or a tapered spindle with two closed ends.
	func pin(a,b,r,tone,ratio=1.,steps=10):
		if lite:steps=maxi(6,int(steps*.72))
		var dir=(b-a).normalized()
		var x=(Y if absf(dir.y)<.95 else Z).cross(dir).normalized()
		var y=dir.cross(x)
		var dye=Color(tone)
		var start=v.size()
		pt(a,-dir,dye.darkened(.117))
		pt(b,dir,dye.lightened(.057))
		for i in steps:
			var u=TAU*i/steps
			var side=x*cos(u)+y*sin(u)
			var norm=(side+dir*r*(1.-ratio)/a.distance_to(b)).normalized()
			pt(a+side*r,norm,dye.darkened(.103))
			pt(b+side*r*ratio,norm,dye)
		for i in steps:
			var k=start+2+i*2
			var j=start+2+((i+1)%steps)*2
			tri(k,k+1,j)
			if ratio>0.:
				tri(j,k+1,j+1)
				tri(start+1,j+1,k+1)
			tri(start,k,j)
	func curve(path,r,tone,sections=6):
		var from=v.size()
		var count=path.size()
		var dye=Color(tone)
		for j in count:
			var dir=(path[mini(j+1,count-1)]-path[maxi(0,j-1)]).normalized()
			var x=(Z if absf(dir.z)<.89 else Y).cross(dir).normalized()
			var y=dir.cross(x)
			for i in sections:
				var side=x*cos(TAU*i/sections)+y*sin(TAU*i/sections)
				pt(path[j]+side*r,side,dye)
				if j:
					var a=from+(j-1)*sections+i
					var k=from+(j-1)*sections+(i+1)%sections
					tri(a,a+sections,k)
					tri(k,a+sections,k+sections)
	func ring(p,r,w,tone,xy=true,count=22):
		if lite:count=maxi(10,int(count*.7))
		var path=[]
		for i in count+1:
			var a=i*TAU/count
			path.append(p+X*r*cos(a)+(Y if xy else Z)*r*sin(a))
		curve(path,w,tone)
	func leaf(p,tip,r,tone):
		var dir=(tip-p).normalized()
		var side=dir.cross(Y if absf(dir.y)<.89 else Z).normalized()
		var mid=p.lerp(tip,.442)
		var top=mid+side.cross(dir)*r*.476
		for s in [-1,1]:
			var edge=mid+side*r*s
			var hue=Color(tone).lightened(.091 if s>0 else 0.)
			panel(p,top,tip,edge,hue)
			panel(p,edge,tip,top,hue)
	func bake(parent,mat,part):
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=v
		a[Mesh.ARRAY_NORMAL]=n
		a[Mesh.ARRAY_COLOR]=c
		a[Mesh.ARRAY_INDEX]=f
		var shape=ArrayMesh.new()
		shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		shape.surface_set_material(0,mat)
		var model=MeshInstance3D.new()
		model.mesh=shape
		model.name=part
		parent.add_child(model)
		return model

var _mat:ShaderMaterial
var _cloth:int
var _tint:String
var _lite:bool
var _who:int
var _body
var _accent
var _wing=[]
var _other
var _hinge

func build(who:int,cloth:int,compact:bool):
	_lite=compact
	_who=who
	_cloth=clampi(cloth,0,2)
	_tint=CLOTH[_cloth]
	_mat=ShaderMaterial.new()
	_mat.shader=Shader.new()
	_mat.shader.code=WOOD
	if who==0:_postboat()
	elif who==1:_rocker()
	else:_orchard()
	pose(0.,1.)

# Solid enamel motif echoed on the flag, saddle blanket and silk kerchief.
func _patch(m,p,k):
	if _cloth==0:
		m.pin(p-Y*.042*k,p+Y*.043*k,.004*k,IVORY,1.,7)
		for i in 3:
			for side in [-1,1]:
				m.egg(p+Vector3(.012*side,.022*i-.018,0)*k,Vector3(.009,.016,.005)*k,IVORY,Z*-side*.634,8)
	elif _cloth==1:
		for row in [-1,1]:
			var path=[]
			for i in 7:
				path.append(p+Vector3((i-3)*.016,row*.013+sin(i*1.047)*.012,0)*k)
			m.curve(path,.005*k,WHITE)
	else:
		m.pin(p,p+Z*.006*k,.025*k,LEMON,1.,12)
		for j in 8:
			var dir=Vector3(cos(TAU*j/8),sin(TAU*j/8),0)
			m.pin(p+dir*.033*k,p+dir*.045*k,.004*k,LEMON,1.,6)

func _sea():
	var m=Carver.new(_lite)
	m.pin(Y*.014,Y*.091,.967,"125a72",1.,52)
	m.pin(Y*.06,Y*.08,.972,"3fbee0",1.,52)
	m.pin(Y*.088,Y*.095,.948,"379db8",1.,52)
	for j in 4:
		var path=[]
		var rad=.452+j*.15
		for i in 49:
			var a=TAU*i/48.
			path.append(Vector3(rad*sin(a),.106+.016*sin(a*6+j),rad*cos(a)))
		m.curve(path,.017,["69cbcf","257daa","a6eee3","2584ae"][j])
	for side in [-1,1]:
		for j in 3:
			var p=Vector3(-.43+.419*j,.103,side*(.54 if j%2==0 else .694))
			var crest=[]
			for i in 19:
				var u=i/18.
				var a=u*PI*1.83
				var radius=(.108-j*.005)*(1.-.54*u)
				crest.append(p+Vector3((-.18*pow(1.-u,4.)+radius*sin(a))*side,.058-radius*cos(a),0))
			m.curve(crest,.033,"127494")
			m.curve(crest.slice(4,15),.038,"e0ffff")
			for k in 4:
				m.egg(p+Vector3((.134-.081*k)*side,.023,.051*side),Vector3(.054,.052,.055),"55acc4",O,9)
			for k in 3:
				m.egg(p+Vector3(.134*side+.058*side*k,.022,.124*side),Vector3.ONE*(.034-.006*k),"d2faf3",O,8)
	m.bake(self,_mat,"Tide")

func _postboat():
	_sea()
	var m=Carver.new(_lite)
	# Curved planks overlap around the elliptical hull.
	var count=28 if _lite else 40
	var rows=[[.39,.11,-.085,"7f251f"],[.563,.208,-.012,BERRY],[.625,.243,.028,RED],[.635,.248,.042,IVORY],[.652,.254,.079,IVORY],[.655,.26,.084,"175684"],[.715,.296,.196,"144575"],[.734,.315,.212,GOLD],[.733,.315,.24,LEMON],[.664,.267,.24,"cc7944"],[.002,.001,.232,"e5a559"]]
	var start=m.v.size()
	for j in rows.size():
		var row=rows[j]
		for i in count:
			var a=TAU*i/count
			var bend=.106*pow(absf(sin(a)),5.)
			var p=Vector3(row[0]*sin(a),row[2]+bend,row[1]*cos(a))
			var norm=Y if j>=8 else Vector3(sin(a)*.426,-.274,cos(a)).normalized()
			m.pt(p,norm,Color(row[3]))
			if j:
				var k=start+(j-1)*count+i
				var l=start+(j-1)*count+(i+1)%count
				m.tri(k,k+count,l)
				m.tri(l,k+count,l+count)
	for side in [-1,1]:
		for j in range(-2,3):
			var at=Vector3(j*.19,.143,side*(.289-.012*j*j))
			m.pin(at-Z*.037*side,at+Z*.016*side,.037,GOLD,1.,12)
			m.pin(at+Z*.016*side,at+Z*.024*side,.026,"1c2435",1.,10)
			m.egg(at+Z*.026*side+Vector3(-.009,.01,0),Vector3(.01,.012,.006),SKY,O,7)
	m.pin(Vector3(-.07,.202,0),Vector3(-.07,1.218,0),.033,OAK,.697,12)
	m.egg(Vector3(-.07,1.226,0),Vector3.ONE*.048,GOLD,O,11)
	m.pin(Vector3(-.142,.408,0),Vector3(.618,.408,0),.021,OAK,1.,9)
	for s in [-1,1]:
		m.pin(Vector3(-.064,1.092,-.009),Vector3(s*.637,.354,0),.0058,HONEY,1.,6)
		m.pin(Vector3(.522,.274,.076*s),Vector3(.522,.423,.076*s),.018,WALNUT,1.,8)
	for side in [false,true]:
		_canvas(m,side)
	# A wax-sealed letter rides in a shallow mail rack at the stern.
	m.box(Vector3(-.349,.286,-.059),Vector3(.314,.12,.204),OAK)
	m.box(Vector3(-.36,.381,-.109),Vector3(.253,.198,.036),HONEY,Z*.183)
	m.box(Vector3(-.334,.37,-.052),Vector3(.238,.194,.033),IVORY,Z*-.214)
	var at=Vector3(-.345,.394,.047)
	m.box(at,Vector3(.271,.173,.031),WHITE)
	for side in [-1,1]:
		m.pin(at+Vector3(.131*side,.079,.016),at+Vector3(0,-.011,.016),.007,GOLD,1.,6)
	m.pin(at+Z*.016,at+Z*.035,.027,RED,1.,11)
	for s in [-1,1]:
		var q=Vector3(-.505,.216,.236*s)
		m.ring(q,.087,.024,WHITE,true,22)
		for i in 4:
			var a=i*PI*.5
			m.egg(q+Vector3(cos(a)*.087,sin(a)*.087,0),Vector3(.027,.035,.026),RED,Z*a,9)
	_body=m.bake(self,_mat,"LetterBoat")
	m=Carver.new(_lite)
	for i in 6:
		var a=Vector3(-.048*i,0,-.021*sin(i*.849))
		var b=Vector3(-.048*(i+1),0,-.021*sin((i+1)*.849))
		var dy=.084 if i<5 else .116
		var y=.084 if i<4 else .072
		m.panel(a-Y*y,a+Y*y,b+Y*dy,b-Y*dy,Color(_tint))
		m.panel(b-Y*dy,b+Y*dy,a+Y*y,a-Y*y,Color(_tint))
	_patch(m,Vector3(-.145,0,.005),1.6)
	_accent=m.bake(_body,_mat,"Silk")
	_accent.position=Vector3(-.066,1.122,.024)
	_gull()

func _canvas(m,small):
	var tip=Vector3(-.021,1.091,0) if not small else Vector3(-.13,1.047,-.063)
	var foot=Vector3(-.021,.432,0) if not small else Vector3(-.471,.532,-.031)
	var clew=Vector3(.56,.432,.004) if not small else Vector3(-.13,.532,-.04)
	var steps=8 if _lite else 13
	var edge=[]
	for i in steps+1:
		var u=float(i)/steps
		var left=tip.lerp(foot,u)
		var right=tip.lerp(clew,u)
		var push=Vector3(.015,.0,.133 if not small else .053)*sin(PI*u)
		for j in steps+1:
			var v=float(j)/steps
			var q=left.lerp(right,v)+push*(.41+.59*sin(v*PI))
			var dir=Vector3(-cos(PI*v)*.341,cos(PI*u)*.375,1.).normalized()
			var col=Color(IVORY if not small else "fae2a1")
			if i==steps-1:col=Color(RED if not small else TEAL)
			col.a=.5
			var k=m.v.size()
			m.pt(q,dir,col)
			if i and j:
				var a=k-steps-2
				m.tri(a,k-1,k)
				m.tri(a,k,k-steps-1)
				m.tri(a,k,k-1)
				m.tri(a,k-steps-1,k)
			if j==steps:edge.append(q)
	m.curve(edge,.009,GOLD,6)
	if not small:
		var q=Vector3(.188,.664,.13)
		m.box(q-Z*.011,Vector3(.179,.119,.036),TEAL)
		m.box(q+Z*.01,Vector3(.158,.098,.011),WHITE)
		for s in [-1,1]:
			m.pin(q+Vector3(.079*s,.047,.018),q+Vector3(0,-.015,.018),.0063,TEAL,1.,6)
		m.pin(q+Z*.02,q+Z*.036,.019,RED,1.,9)

func _gull():
	var m=Carver.new(_lite)
	m.egg(O,Vector3(.093,.072,.15),WHITE,O,14)
	m.egg(Vector3(.0,.053,.109),Vector3(.081,.079,.086),WHITE,O,15)
	for s in [-1,1]:
		m.egg(Vector3(.052*s,.071,.167),Vector3.ONE*.012,INK,O,8)
	m.pin(Vector3(0,.036,.174),Vector3(0,.024,.24),.028,GOLD,0.1,9)
	m.egg(-Z*.135,Vector3(.076,.024,.113),"99a9b7",X*.224,9)
	_other=m.bake(self,_mat,"Gull")
	for s in [-1,1]:
		m=Carver.new(_lite)
		m.egg(Vector3(.105*s,.02,0),Vector3(.151,.032,.068),WHITE,Z*.183*s,12)
		for k in range(3):
			m.egg(Vector3((.23-.035*k)*s,.028,-.037-.039*k),Vector3(.093,.018,.029),INK if k==0 else "a5b6c4",Vector3(.0,.313*s,.047*s),9)
		_wing.append(m.bake(_other,_mat,"Wing"))

func _rocker():
	var m=Carver.new(_lite)
	# Both runners have the same center of curvature as the rotating root.
	for side in [-1,1]:
		var trail=[]
		for j in 25:
			var a=lerpf(-.94,.94,j/24.)
			var p=Vector3(.945*sin(a),-.945*cos(a),.26*side)
			trail.append(p)
			if j:
				var prev=trail[j-1]
				var angle=a-.94/24.
				m.box((p+prev)*.5,Vector3(.082,.116,.084),RED if j%2 else "cb4025",Z*angle)
			if j%2==0:
				var dot=p+Z*.046*side
				m.pin(dot,dot+Z*.009*side,.016 if j%4 else .021,GOLD,1.,8)
		for line in [-1,1]:
			var band=[]
			for q in trail:band.append(Vector3(q.x,q.y,0)*(1.+.053*line)+Z*side*.296)
			m.curve(band,.014,HONEY)
		for point in [trail.front(),trail.back()]:
			m.egg(point,Vector3(.065,.071,.057),OAK,O,11)
			m.egg(point+Z*.039*side,Vector3(.052,.052,.023),GOLD,O,11)
			m.pin(point+Z*.073*side,point+Z*.086*side,.02,RED,1.,10)
		for j in [-1,1]:
			var ankle=Vector3(.422*j,-.837,.232*side)
			var knee=Vector3(.324*j,-.624,.167*side)
			var hip=Vector3(.274*j-.057,-.419,.112*side)
			m.pin(hip,knee,.105,"ce7b36",.77,13)
			m.egg(knee,Vector3(.087,.085,.077),OAK,O,12)
			m.pin(knee,ankle,.073,"de944a",.874,12)
			m.pin(ankle.lerp(knee,.42),ankle,.073,IVORY,1.02,12)
			m.pin(ankle.lerp(knee,.24),ankle-.026*Y,.08,WALNUT,1.21,12)
			m.pin(ankle.lerp(knee,.273),ankle.lerp(knee,.173),.085,GOLD,1.,12)
		# Embroidered saddle blanket over the horse's back.
		var blanket=Vector3(-.087,-.294,.204*side)
		m.egg(blanket,Vector3(.177,.176,.035),BERRY,O,16)
		m.egg(blanket+Z*.015*side,Vector3(.172,.168,.034),GOLD,O,16)
		m.egg(blanket+Z*.031*side,Vector3(.152,.154,.028),_tint,O,16)
		_patch(m,blanket+Z*.056*side-Y*.062,1.881)
		for j in 7:
			var a=(.151+j*.116)*PI
			m.egg(blanket+Vector3(.151*cos(a),-.148*sin(a),.049*side),Vector3(.009,.012,.009),HONEY,O,7)
	for side in [-1,1]:
		m.pin(Vector3(side*.428,-.837,-.273),Vector3(side*.428,-.837,.273),.038,OAK,1.,10)
	m.egg(Vector3(-.069,-.391,0),Vector3(.461,.245,.218),"dd8c45",Z*-.024,23)
	m.egg(Vector3(-.328,-.392,0),Vector3(.226,.223,.216),"dc8940",O,18)
	m.egg(Vector3(.227,-.29,0),Vector3(.173,.31,.176),"ec9944",Z*-.248,20)
	m.pin(Vector3(.183,-.372,0),Vector3(.343,.127,0),.194,"edaa55",.697,17)
	m.egg(Vector3(-.089,-.163,0),Vector3(.209,.062,.231),WALNUT,O,16)
	m.egg(Vector3(-.082,-.132,0),Vector3(.168,.046,.205),"874233",O,14)
	for side in [-1,1]:
		m.egg(Vector3(-.087+.185*side,-.121,0),Vector3(.057,.073,.198),OAK,Z*.27*side,14)
		m.egg(Vector3(-.068+.185*side,-.083,0),Vector3(.049,.056,.176),WALNUT,Z*.27*side,12)
	# Glazed carved mane. Layer the locks in reverse to keep their arcs.
	for i in range(7):
		var k=i/6.
		var p=Vector3(.201-.17*k,.184-.363*k,.006)
		m.egg(p,Vector3(.12-.043*k,.103,.128-.021*k),"76301c" if i%2 else "91391b",Z*.354,14)
		for side in [-1,1]:
			m.egg(p+Vector3(.023,-.022,.088*side),Vector3(.069,.067,.026),"a6441c",Z*-.402,10)
	var head=Vector3(.39,.109,0)
	m.egg(head,Vector3(.234,.208,.192),"f2a455",Z*-.204,22)
	m.egg(head+Vector3(.169,-.078,0),Vector3(.213,.163,.167),"fbb866",Z*-.425,19)
	m.egg(head+Vector3(.245,-.119,0),Vector3(.143,.13,.158),"ffe3ab",Z*-.32,18)
	m.egg(head+Vector3(.178,.051,0),Vector3(.06,.189,.068),"ffe9bd",Z*.51,13)
	for side in [-1,1]:
		var eye=head+Vector3(.074,.015,.177*side)
		m.egg(eye,Vector3(.055,.068,.029),WALNUT,O,14)
		m.egg(eye+Z*.012*side,Vector3(.046,.058,.03),INK,O,14)
		m.egg(eye+Vector3(.014,.024,.039*side),Vector3.ONE*.014,WHITE,O,9)
		m.egg(eye+Vector3(-.045,-.085,.001*side),Vector3(.049,.023,.016),"ed8260",O,11)
		m.egg(head+Vector3(.312,-.105,.136*side),Vector3(.02,.025,.013),BEAM_HOOF,Z*.238,10)
		m.egg(head+Vector3(-.039,.199,.087*side),Vector3(.061,.126,.066),"ec974a",Vector3(.314*side,0,-.159),13)
		m.egg(head+Vector3(.006,.221,.105*side),Vector3(.023,.073,.037),"d97648",Vector3(.314*side,0,-.159),11)
		var strap=head+Vector3(.181,-.062,.157*side)
		var ring=head+Vector3(-.034,-.106,.188*side)
		m.pin(strap,ring,.02,BERRY,1.,9)
		m.pin(ring,ring+Vector3(-.087,.181,-.015*side),.024,BERRY,1.,10)
		m.pin(ring-Z*.023*side,ring+Z*.037*side,.046,GOLD,1.,14)
		m.pin(ring+Z*.039*side,ring+Z*.053*side,.028,LEMON,1.,13)
		m.curve([ring+Z*.018*side,ring+Vector3(-.084,-.137,.02*side),ring+Vector3(-.187,-.197,.028*side),Vector3(.1,-.086,.162*side)],.0135,BERRY)
		for k in range(4):
			var p=Vector3(.252-.045*k,-.033-.048*k,.164*side)
			m.egg(p,Vector3(.04,.049,.032),RED if k%2==0 else GOLD,Z*-.17,10)
	# Snaffle noseband and little gilded handle.
	var band=[]
	for k in 15:
		var a=PI*k/14.
		band.append(head+Vector3(.185+.082*sin(a),-.055+.126*sin(a),.174*cos(a)))
	m.curve(band,.021,RED,8)
	m.pin(head+Vector3(-.124,.053,-.312),head+Vector3(-.124,.053,.312),.023,WALNUT,1.,10)
	for side in [-1,1]:
		m.egg(head+Vector3(-.124,.053,.313*side),Vector3.ONE*.044,GOLD,O,13)
	m.egg(head+Vector3(.078,.152,0),Vector3(.126,.077,.086),"8d381d",Z*-.334,13)
	for side in [-1,1]:
		m.pin(Vector3(.106,-.045,.086*side),Vector3(.431,-.212,.007*side),.021,BERRY,1.,7)
		m.egg(Vector3(.441,-.212,.007*side),Vector3.ONE*.028,GOLD,O,8)
	m.egg(head+Vector3(.12,.122,.056),Vector3(.119,.054,.059),OAK,Z*-.515,13)
	_body=m.bake(self,_mat,"RockingHorse")
	m=Carver.new(_lite)
	for j in range(4):
		var hue=["813521","9c421e","ab511d","742a19"][j]
		var p=Vector3(-.046*j,-.026*j,.007)
		m.egg(p,Vector3(.106,.075,.096-j*.011),hue,Z*.369,11)
		m.egg(p+Vector3(-.072,-.081,0),Vector3(.061,.155,.086-.014*j),hue,Z*-.651,11)
	m.egg(Vector3(-.225,-.225,0),Vector3(.123,.045,.061),"8c411b",Z*.31,11)
	_accent=m.bake(_body,_mat,"CarvedTail")
	_accent.position=Vector3(-.501,-.321,0)
	m=Carver.new(_lite)
	m.pin(-Y*.014,Y*.017,.087,WALNUT,1.4,10)
	m.pin(Y*.012,Y*.029,.122,GOLD,.924,11)
	m.egg(Y*.062,Vector3(.095,.089,.095),GOLD,O,14)
	m.egg(Y*.147,Vector3(.024,.022,.024),WALNUT,O,9)
	_other=m.bake(_body,_mat,"BrassBell")
	_other.position=Vector3(.434,-.211,.006)
	_other.scale=Vector3.ONE*.551
const BEAM_HOOF="72362d"

func _orange(m,p,r):
	m.egg(p,Vector3(1.,.942,1.)*r,"ff8311",O,16)
	m.egg(p+Y*r*.92,Vector3(.211,.063,.202)*r,GREEN,O,9)
	m.pin(p+Y*r*.896,p+Vector3(.085,1.21,0)*r,.073*r,OAK,.81,7)
	m.leaf(p+Y*r,p+Vector3(.879,1.212,.136)*r,r*.248,"45853e")
	for j in 3:
		var u=Vector2(.34+j*.092,.529-j*.118)
		m.egg(p+r*Vector3(u.x,u.y,sqrt(1.-u.length_squared())),Vector3(.049,.046,.031)*r,HONEY,O,7)

func _orchard():
	var m=Carver.new(_lite)
	# A bank of turned, enamelled green wood, with a warmer exposed edge.
	m.pin(Y*.012,Y*.057,.966,OAK,.984,48)
	m.pin(Y*.047,Y*.109,.97,"5e942d",.937,48)
	m.pin(Y*.109,Y*.112,.911,"a9c342",1.,48)
	m.ring(Y*.056,.946,.024,HONEY,false,44)
	for j in 18:
		var a=j*TAU/18.
		var p=Vector3(.825*cos(a),.112,.824*sin(a))
		for k in range(-1,2):
			m.leaf(p,p+Vector3(.103*sin(a+k),.047+.064*sin(j*2.45+k)*sin(j*2.45+k),.102*cos(a+k)),.056,GREEN if k==0 else LIME)
		if j%3==0:
			for k in range(5):
				var u=k*TAU/5
				m.egg(p+Vector3(sin(u)*.048,.035,cos(u)*.048),Vector3(.031,.021,.035),WHITE,Y*u,8)
			m.egg(p+Y*.056,Vector3.ONE*.03,GOLD,O,8)
	# Forked trunk, exposed cut ends, and three knots on the main stem.
	var trunk=Vector3(.009,.098,-.208)
	for j in 6:
		var u=j*TAU/6.
		m.pin(trunk+Y*.201,trunk+Vector3(.282*cos(u),.033,.242*sin(u)),.099,OAK,.38,9)
	var a=trunk+Vector3(.041,.359,.019)
	var b=trunk+Vector3(-.056,.663,-.04)
	m.pin(trunk,a,.145,OAK,.731,14)
	m.pin(a,b,.112,OAK,.792,14)
	m.egg(a,Vector3(.108,.113,.102),OAK,O,12)
	m.pin(b,b+Vector3(.103,.385,-.008),.094,OAK,.497,13)
	var bud=a+Vector3(.018,.036,.104)
	m.pin(a,bud,.068,OAK,.77,12)
	m.pin(bud,bud+Z*.013,.053,"e49358",.921,11)
	m.pin(bud+Z*.014,bud+Z*.02,.02,WALNUT,1.,10)
	for s in [-1,1]:
		var elbow=a+Vector3(.276*s,.133+.082*maxf(0.,-s),.048*s)
		var tip=elbow+Vector3(.124*s,.284,.013)
		m.pin(a,elbow,.076,OAK,.816,11)
		m.pin(elbow,tip,.071,"ad6031",.573,10)
		m.pin(elbow,elbow+Vector3(s*.219,.124,-.122),.051,OAK,.726,9)
		m.pin(b,tip+Y*.189,.062,"995227",.731,11)
		var t=elbow+Vector3(s*.175,.126,-.103)
		for k in range(5):
			var u=TAU*k/5.
			m.leaf(t,t+Vector3(.169*cos(u),.103+.057*sin(u),.17*sin(u)),.071,"589333")
	for k in 3:
		var point=trunk+Vector3(.011*k,.133,.105)
		m.pin(point+X*(k-.5)*.031,point+Y*.144+X*.055,.007,"79401e",.66,6)
	# Hand-cut clusters orbit the main crown. Keep the fruit hanging clear.
	var crown=[
		[.009,1.219,-.208,.311],[.378,1.128,-.26,.287],[-.38,1.061,-.297,.301],
		[-.206,1.225,-.088,.247],[.181,.978,-.134,.31],[-.163,.952,-.253,.314],
		[.557,.943,-.166,.227],[-.563,.943,-.08,.224],[.216,1.244,-.417,.232],
		[.006,1.131,-.498,.217],[.052,1.164,.026,.238]]
	for j in crown.size():
		var q=crown[j]
		var p=Vector3(q[0],q[1],q[2])
		var r=q[3]
		m.egg(p,Vector3(1.,.893,.948)*r,["548c31","75a735","29693a","6fa739","4a912f"][j%5],Z*sin(j*2.476)*.321,16)
		for k in (5 if _lite else 9):
			var u=TAU*k/8.+j*.523
			var lift=.44*sin(u*3.2+j*4.78)
			var edge=Vector3(cos(u),lift,sin(u)).normalized()
			var start=p+edge*r*.78
			var dir=Vector3(-sin(u),.698,cos(u))
			var tip=p+edge*r*.994+dir*r*.479
			m.leaf(start,tip,.058,["badd54","568e32","82b338","7bb942","acc739"][(j+k)%5])
	for row in [[.068,1.239,.247,.106],[-.486,.886,.172,.117],[.312,.908,.124,.123],[-.18,.787,.095,.128],[.664,.843,-.024,.113],[-.622,1.16,-.198,.096],[.433,1.241,-.028,.105],[-.305,1.318,.118,.087],[.316,1.015,-.601,.118],[-.213,1.049,-.63,.119],[-.286,.812,-.432,.123]]:
		_orange(m,Vector3(row[0],row[1],row[2]),row[3])
	var tub=Vector3(.481,.125,.39)
	m.pin(tub,tub+Y*.221,.176,"985327",1.357,20)
	for j in range(18):
		var u=j*TAU/18
		var dir=Vector3(cos(u),0,sin(u))
		m.pin(tub+dir*.174,tub+dir*.243+Y*.218,.009,HONEY,1.,6)
	for j in 6:
		var path=[]
		for i in 37:
			var u=i*TAU/36
			var r=.183+.0115*j+.008*sin(u*9.+PI*.5*(j*2+1))
			path.append(tub+Vector3(r*cos(u),.026+.034*j,r*sin(u)))
		m.curve(path,.016,"e3a047" if j%2 else "cf7930")
	m.ring(tub+Y*.213,.244,.022,LEMON,false,23)
	var handle=[]
	for j in 19:
		var u=j*PI/18.
		handle.append(tub+Vector3(cos(u)*.237,.208+.238*sin(u),-.113*sin(u)))
	m.curve(handle,.017,"ae5b25",8)
	for side in [-1,1]:
		_orange(m,tub+Vector3(side*.108,.214,-.066),.102)
		m.pin(tub+Vector3(.232*side,.209,.016),tub+Vector3(.248*side,.209,.034),.023,WALNUT,1.,10)
	_orange(m,tub+Vector3(-.054,.223,.112),.104)
	_orange(m,Vector3(-.618,.194,-.336),.093)
	var wedge=Vector3(-.155,.159,.465)
	for k in 6:
		var u=PI*k/5
		m.egg(wedge+Vector3(.088*cos(u),.014,.068*sin(u)),Vector3(.044,.042,.091),PEEL,Z*u,9)
	m.pin(wedge+Y*.036,wedge+Y*.056,.125,IVORY,.952,14)
	for k in 8:
		var u=k*TAU/8
		m.egg(wedge+Vector3(cos(u)*.063,.061,sin(u)*.063),Vector3(.024,.013,.053),"ffac29",Y*(PI*.5-u),7)
	m.bake(self,_mat,"OrangeGrove")
	m=Carver.new(_lite)
	_orange(m,O,.113)
	_other=m.bake(self,_mat,"Ripe")
	_bird()

func _bird():
	var m=Carver.new(_lite)
	for s in [-1,1]:
		var foot=Vector3(.021,.013,s*.067)
		m.pin(foot,Y*.129+Z*.062*s,.011,OAK,1.,7)
		for j in [-1,1]:m.pin(foot,foot+Vector3(.072,.001,.039*j),.014,WALNUT,.384,7)
	m.egg(Vector3(-.038,.231,0),Vector3(.21,.176,.157),"9ebb31",Z*.413,17)
	m.egg(Vector3(.015,.172,.032),Vector3(.15,.122,.127),"ffeeba",Z*.148,17)
	m.egg(Vector3(-.229,.26,0),Vector3(.18,.044,.072),"406635",Z*-.351,12)
	m.egg(Vector3(-.233,.282,0),Vector3(.176,.025,.058),"70a431",Z*-.39,11)
	for side in [-1,1]:
		var at=Vector3(-.114,.251,side*.121)
		m.egg(at,Vector3(.15,.084,.062),GREEN,Z*-.249,13)
		for k in 3:
			m.egg(at+Vector3(-.033,-.025+.029*k,.029*side),Vector3(.109,.024,.035),["689634","a8c842","c2dc64"][k],Z*-.244,10)
	_body=m.bake(self,_mat,"WhiteEye")
	m=Carver.new(_lite)
	m.egg(O,Vector3(.177,.166,.167),"b1cd2b",O,20)
	m.egg(Vector3(.081,-.066,0),Vector3(.09,.084,.118),"ffe957",O,15)
	for side in [-1,1]:
		var eye=Vector3(.069,.019,.145*side)
		m.egg(eye,Vector3(.067,.073,.026),WHITE,O,15)
		m.egg(eye+Z*.016*side,Vector3(.052,.054,.031),INK,O,15)
		m.egg(eye+Vector3(.017,.018,.044*side),Vector3.ONE*.014,WHITE,O,9)
		m.egg(eye+Vector3(-.045,-.064,.012*side),Vector3(.03,.014,.011),"fbb471",O,8)
	m.pin(Vector3(.154,-.035,0),Vector3(.24,-.041,0),.039,WALNUT,.141,12)
	m.pin(Vector3(.154,-.056,0),Vector3(.225,-.048,0),.026,INK,.114,11)
	_accent=m.bake(_body,_mat,"Peek")
	_accent.position=Vector3(.045,.43,.004)
	m=Carver.new(_lite)
	m.egg(O,Vector3(.177,.057,.173),_tint,O,17)
	m.ring(-Y*.031,.143,.011,IVORY,false,20)
	m.egg(Vector3(-.117,.012,.11),Vector3(.05,.046,.056),_tint,O,10)
	m.egg(Vector3(-.204,.014,.106),Vector3(.09,.036,.051),_tint,Z*.121,10)
	m.egg(Vector3(-.167,.014,.114),Vector3(.065,.032,.056),_tint,Z*-.901,10)
	_patch(m,Z*.173,.933)
	_hinge=m.bake(_body,_mat,"Neckerchief")
	_hinge.position=Vector3(.013,.302,.006)

func pose(seconds:float,power:float):
	var t=seconds
	var effort=clampf(power,.0,1.)
	if _who==0:
		_body.position=Vector3(.018*cos(t*2.71),.248+.031*sin(t*2.72),.021*sin(t*1.35))
		_body.rotation=Vector3(.052*cos(t*2.7),.078*sin(t*1.43),.078*sin(t*2.73-.27))
		_accent.rotation.y=.405*sin(t*5.45+.55)
		_accent.rotation.z=.063*cos(t*5.45)
		var a=t*1.064+.843
		_other.position=Vector3(.642*cos(a),1.198+.06*sin(t*3.65+.251),.497*sin(a))
		_other.rotation=Vector3(.056*sin(t*3.633),-a,-.128)
		for i in 2:_wing[i].rotation.z=(1 if i else -1)*(.416+.366*sin(t*7.1))
	elif _who==1:
		var angle=.149*sin(t*2.85+.457)
		_body.position=Vector3(-angle*.875,1.024,0.)
		_body.rotation=Vector3(0.,-.083,angle)
		_accent.rotation.z=-.092+.117*sin(t*2.85-.65)
		_other.rotation.z=PI+.265*cos(t*2.85+.24)
	else:
		var hop=pow(maxf(0.,sin(t*2.16+.111)),4.)
		var dip=pow(maxf(0.,-sin(t*2.16+.099)),2.)
		var peck=dip*(.74+.26*cos(t*12.96))
		_body.position=Vector3(-.511+.031*hop,.131+.084*hop,.354-.019*hop)
		_body.rotation=Vector3(.036*sin(4.321*t),-.36+.103*sin(t*1.08),.042*sin(t*6.48)-.464*peck)
		_accent.position=Vector3(.045,.43,.004)+Vector3(.046,-.052,.065)*peck
		_accent.rotation=Vector3(.064*cos(t*4.269),-.097-.161*sin(t*2.164),-.091-.721*peck+.038*effort)
		_hinge.rotation.z=-.109*peck-.031*cos(t*4.32)
		var u=fposmod(t*.325+.227,1.)
		var lift=smoothstep(.735,.987,u)
		var drop=1.-smoothstep(.132,.393,u)
		var bounce=.118*pow(1.-smoothstep(.393,.647,u),1.7)*absf(sin((u-.393)*PI*6.72))
		var height=drop+lift
		_other.position=Vector3(.552-.038*height,.536+.43*height+bounce,.473-.187*height)
		_other.rotation=Vector3(0.,3.812*height,.317*height)
