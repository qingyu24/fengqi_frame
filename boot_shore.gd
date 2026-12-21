extends RefCounted

const T=preload("res://tide_exchange.gd")
const Crab=preload("res://hermit_actor.gd")
const HOOK=Vector3(-2.58,2.41,-1.83)
var point={"zone":"","title":"换壳湾","target":"shells","pos":Vector3(T.END.x,.06,T.END.y),"height":1.,"node":null,"npc":null}
var boots
var little
var soup
var basket
var island
var reef
var bank
var reef_id=-1
var chime
var notes=[]
var gems=[]
var tune=[]
var bell={"title":"贝壳风铃","target":"wind","zone":"A","pos":Vector3(-2.57,.02,-1.36),"node":null,"npc":null}
var ringing=false
var ring=0.
var on_bank=[]
var shell
var shade
var old_kind=-1
var demo=T.new()
var seen=""

func available(g):return T.ready(g) or T.rescued(g)
func discover(g):return T.ready(g) and not T.rescued(g)
func caption(g):return "炉边的湿靴" if discover(g) else ("竹篮里的蟹" if T.carry(g) else "换壳湾")
func near(b):return T.rescued(b.game) and b.xz(b.game.hero.position).distance_to(T.END)<3.08
func pin(b):return b.mark_point(b._link("B","boots") if discover(b.game) else point)
func paint(b,u):
	if b.active=="A" and T.visits(b.game)>0 and b.at_point(bell) and not b.guiding():
		var point_on_window=b.game.cam.label_at(HOOK-Vector3.UP*.29)
		b.label(u,Vector2(point_on_window.x+24.,maxf(point_on_window.y-86.,141.)),"听风铃",bell,b.MINT)
		if point_on_window.y>144.:b.signs.append([Rect2(point_on_window-Vector2(55,20),Vector2(116,85)),bell])
	if not near(b):return
	var where=b.game.cam.label_at(point.pos+Vector3(.51,1.,-.39))
	b.label(u,where,"看潮" if T.today(b.game) else point.title,point,b.GOLD)

func open(b,what):
	var g=b.game
	if g.locked or not available(g):return
	var street=what=="boots"
	if what=="wind":
		if T.visits(g)<1 or not b.at_point(bell):return
	elif street!=discover(g) or not b.at_point(b._link("B","boots") if street else point):return
	step(b,0.,b.xz(g.hero.position))
	b.unmark()
	b.clear()
	var book=g.book
	book.wipe()
	book.root.get_child(0).hide()
	book.page=32
	book.active=load("res://window_bells.gd" if what=="wind" else "res://exchange_view.gd").new()
	book.root.add_child(book.active)
	book.active.start(g,street)

func step(b,dt,here):
	var g=b.game
	if not available(g):return
	var visit=T.visits(g)
	var carried=T.carry(g)
	var by_oven=here.distance_squared_to(T.START)<160. and visit==0
	if by_oven and not boots:_oven(g)
	if boots:
		boots.visible=by_oven
		soup.visible=bool(int(g.story.basket.flags)&2)
		little.visible=not carried
		if by_oven and not carried:peek(dt,g.t)
	if not T.rescued(g):return
	if carried and not basket:_basket(g)
	if basket:
		basket.visible=carried
		if carried:basket.rotation.z=-.12+.063*sin(g.stride)
	var by_sea=here.distance_squared_to(T.END)<205.
	if by_sea:
		if not island:_beach(g)
		var key=str(g.day)+":"+str(visit)+":"+str(T.data(g).get("stage",0))
		if key!=seen:
			seen=key
			demo.setup(g)
			arrange(g,demo)
		idle(dt,g.t,demo)
		bank.set_shader_parameter("daylight",1.-smoothstep(16.5,20.5,g.clock))
	if island:island.visible=by_sea
	if visit>0:_wind(g,dt,here,mini(visit,3))

func _oven(g):
	boots=g.group(g,T.BOOTS)
	var decor=g.group(boots)
	for i in 2:
		var b=g.group(decor,Vector3(-.28+i*.56,0.,-.21+.132*i))
		b.rotation.y=-.47 if not i else .31
		g.ball(b,0,.041,.16,.467,.096,.755,"423d40")
		g.box(b,0,.079,.16,.411,.103,.662,"493a3d")
		for j in 6:g.box(b,0,.042,-.12+.12*j,.422,.062,.057,"342d34")
		g.ball(b,.0,.175,.165,.43,.285,.719,"f4a22d")
		g.ball(b,0,.148,.398,.434,.243,.293,"ffbe39")
		g.tube(b,0,.433,0,.376,.565,"f4a22d",1.19)
		g.tube(b,0,.365,0,.408,.047,"e6892e")
		g.tube(b,0,.709,0,.461,.132,"234858",1.04)
		g.tube(b,0,.741,0,.475,.025,"ffce5a")
		g.tube(b,0,.775,0,.392,.006,"482f2f")
		g.box(b,0,.715,-.228,.082,.289,.048,"ffbe39")
		g.ball(b,0,.556,.201,.155,.15,.036,"ffdf81")
		for j in 3:g.box(b,0,.52+.027*j,.219,.087,.012,.01,"ad5929")
	for j in 11:
		g.ball(decor,sin(j*29.)*.53,.012,.3+.06*j,.19-.011*j,.018,.114-.006*j,"86b6ac")
	g.batch(decor)
	soup=g.group(boots,Vector3(.838,0.,.346))
	g.tube(soup,0,.108,0,.27,.157,"ba5342",1.66)
	g.tube(soup,0,.185,0,.463,.042,"fff2c7")
	g.tube(soup,0,.209,0,.394,.015,"d5532c")
	g.rod(soup,Vector3(.06,.2,.03),Vector3(.247,.33,-.129),.04,"754631")
	for j in 4:g.ball(soup,.089*cos(j*1.5),.219,.09*sin(j*1.5),.067,.023,.036,"8faf4b")
	little=Crab.new()
	boots.add_child(little)
	little.build(g.compact,0)
	little.scale=Vector3.ONE*.58

func peek(dt,t):
	var wave=sin(t*2.4)
	little.position=Vector3(.111+.062*wave,.061,.622)
	little.rotation.y=-.24+sin(t*1.82)*.25
	little.pose(dt,.32,smoothstep(.45,1.,sin(t*1.37))*.85,.52+.44*wave)

func _basket(g):
	basket=g.group(g.body,Vector3(.46,.71,.063))
	g.tube(basket,0,0,0,.337,.235,"b37243",1.32)
	for j in 5:g.tube(basket,0,-.094+.048*j,0,.364+.022*j,.024,"eab466")
	g.tube(basket,0,.12,0,.455,.05,"f6ce82")
	g.ball(basket,0,.127,0,.383,.112,.396,"7ec8c9")
	for j in 7:
		var a=Vector3(.207*cos(j*PI/7.),.125+.212*sin(j*PI/7.),0.)
		var d=Vector3(.207*cos((j+1)*PI/7.),.125+.212*sin((j+1)*PI/7.),0.)
		g.rod(basket,a,d,.026,"eab466")
	g.batch(basket)
	var cone=Crab.shell(0,true)
	basket.add_child(cone)
	cone.scale=Vector3.ONE*.395
	cone.position=Vector3(.045,.128,.07)
	cone.rotation.y=.74

func _wind(g,dt,here,n):
	var dist=here.distance_to(Vector2(HOOK.x,HOOK.z))
	if dist>14.:
		if chime:chime.hide()
		ringing=false
		return
	var tones=T.data(g).get("tones",[0,0,0])
	if tune!=tones:
		tune=tones.duplicate()
		if chime:
			chime.free()
			chime=null
			notes.clear()
	if not chime:
		chime=g.group(g,HOOK)
		g.rod(chime,Vector3(0,.2,-.67),Vector3.ZERO,.067,"754631")
		g.rod(chime,Vector3(-.45,0.,.02),Vector3(.45,0.,.02),.065,"d29354")
		g.tube(chime,0,.04,0,.147,.121,"ffce5a",.69)
		for side in [-1,1]:
			g.rod(chime,Vector3(0,.125,-.07),Vector3(side*.32,.0,.021),.019,"7e4332")
			g.ball(chime,side*.461,0.,.02,.086,.093,.091,"ffce5a")
			for k in 3:
				g.tube(chime,side*(.362+k*.024),0.,.02,.079,.017,"725037").rotation.z=1.571
	chime.show()
	while notes.size()<n:
		var j=notes.size()
		var knot=g.group(chime,Vector3((j-1)*.355,0.,.02))
		var h=[.5,.64,.407][j]
		g.tube(knot,0,-.5*h,0,.023,h,"6a483a")
		var color=T.COLORS[int(tune[j])]
		g.shape(knot,Vector3(0,.122-h,0),Vector3(.121,.173,.119),color,-3)
		for y in [.03,.214]:g.ball(knot,0,y-h,0,.07,.056,.07,"ffce5a")
		var s=Crab.shell(1+j,true)
		knot.add_child(s)
		s.scale=Vector3.ONE*.405
		s.position.y=-h-.232
		s.rotation.z=.23
		s.rotation.y=.63 if j==0 else -.56
		notes.append(knot)
	if not ringing and dist<2.98:
		ring=0.
		ringing=true
	elif dist>4.26:ringing=false
	for i in notes.size():
		notes[i].rotation.z=sin(g.t*3.+i)*(.092+.155*exp(-ring*1.7))
		if ringing and ring<=.175*i and ring+dt>.175*i:play(g,i)
	ring+=dt

func play(g,i):
	var mode=int(tune[i])
	g.sounds.play(["plucked","glass_sea","glass_sun"][mode],-13.,[1.,1.26,1.498][i])

func _beach(g):
	island=g.group(g,T.ISLET)
	var waterline=MeshInstance3D.new()
	island.add_child(waterline)
	waterline.mesh=PlaneMesh.new()
	waterline.mesh.size=Vector2(8.46,5.17)
	waterline.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bank=ShaderMaterial.new()
	bank.shader=preload("res://ebb_foam.gdshader")
	waterline.material_override=bank
	var beach=g.group(island)
	var rng=RandomNumberGenerator.new()
	rng.seed=320148
	for i in 63:
		var a=i*.997
		var p=Vector3(cos(a)*rng.randf_range(3.08,3.57),0.,sin(a)*rng.randf_range(1.72,2.11))
		if absf(p.z)<1.48 and absf(p.x)<2.94:continue
		var r=rng.randf_range(.047,.163)
		g.ball(beach,p.x,-.008,p.z,r*1.62,r*.89,r,["537b77","8fc4a7","fcf3cf","e99e72"][i%4]).rotation.y=a
	for pos in [Vector3(-3.12,0,-1.23),Vector3(3.36,0,.7),Vector3(-2.76,0,1.54),Vector3(2.46,0,-1.64),Vector3(-.89,0,-1.95),Vector3(1.82,0,1.9)]:
		_rock(g,beach,pos,.22)
		for i in 8:
			var angle=i*.89
			var size=rng.randf_range(.11,.395)
			var d=Vector3(cos(angle),0.,sin(angle))
			var leaf=pos+d*(.176+size*.31)+Vector3.UP*size*.396
			var plant=g.ball(beach,leaf.x,leaf.y,leaf.z,.088,size,.047,["3c9679","81ba76","30a88c"][i%3])
			plant.quaternion=Quaternion(Vector3.UP,(d*.48+Vector3.UP).normalized())
	for pos in [Vector3(-2.98,.032,.33),Vector3(2.9,.032,-1.012),Vector3(.91,.032,1.604)]:
		for j in 5:
			var d=Vector3(cos(1.257*j+.41),0.,sin(1.257*j+.41))
			g.rod(beach,pos,pos+d*.183,.094,"ed774b",.08)
			g.ball(beach,pos.x+.081*d.x,.07,pos.z+.081*d.z,.021,.022,.021,"fcf3cf")
	g.batch(beach)
	for i in 3:
		var crab=Crab.new()
		island.add_child(crab)
		crab.build(g.compact,2-i)
		crab.scale=Vector3.ONE*T.BODY[i]
		on_bank.append(crab)
	for pick in 2:
		var tag=g.group(island)
		g.shape(tag,Vector3(0.,.059,0.),Vector3(.29,.126,.24),T.COLORS[pick+1],-3)
		g.ball(tag,-.051,.117,.002,.074,.019,.039,"*fff5d3")
		gems.append(tag)
	shade=g.ball(island,0,.009,0,.562,.017,.389,"ce9b63")

func _rock(g,set_,p,r):
	g.shape(set_,p+Vector3.UP*.04,Vector3(r*2.,r*1.36,r*1.86),"517176",-3).rotation.y=p.x
	g.shape(set_,p+Vector3(-r*.13,r*.35,-r*.094),Vector3(r*1.61,r*.923,r*1.44),"89a29a",-3).rotation.y=p.x
	for i in 5:
		var spot=p+Vector3(sin(i*.65)*.8,.52,cos(i*.65)*.75)*r
		g.tube(set_,spot.x,spot.y,spot.z,.05,.046,"fff4d3",.71)
		g.tube(set_,spot.x,spot.y+.023,spot.z,.024,.004,"936558")

func arrange(g,m):
	if reef_id!=m.layout:
		reef_id=m.layout
		bank.set_shader_parameter("drift",T.FLOWS[m.layout].normalized())
		if reef:reef.free()
		reef=g.group(island)
		for r in T.REEFS[m.layout]:_rock(g,reef,Vector3(r.x,0.,r.y),r.z)
		g.batch(reef)
	for i in 2:
		var pt=T.GLASS[m.layout][i]
		gems[i].position=Vector3(pt.x,.0,pt.y)
		gems[i].rotation.y=i*1.77-.57
	for j in 3:
		var p=T.HOMES[m.layout][j]
		on_bank[j].position=Vector3(p.x,.015,p.y)
		on_bank[j].wear(2-j+int(j<m.stage))
	if old_kind!=3-m.stage:
		if shell:shell.free()
		old_kind=3-m.stage
		shell=Crab.shell(old_kind,g.compact)
		island.add_child(shell)
	place(m,1.,0.,0.)

func place(m,size,lift,tilt):
	for gem in gems:gem.visible=m.stage<3 and m.tint==0
	var s=size*T.FREE[m.stage]
	shell.visible=m.stage<3 and size>.008
	shade.visible=shell.visible
	if not shell.visible:return
	shell.scale=Vector3.ONE*s
	shell.position=Vector3(m.at.x,.019+lift,m.at.y)
	shell.rotation=Vector3(.09,tilt-.21,-tilt*.43)
	shade.position=Vector3(m.at.x,.012,m.at.y)
	shade.scale=Vector3(s*.57,.017,s*.407)

func idle(dt,t,m,change=-1.,shy=-1,changed=false):
	for j in 3:
		var actor=on_bank[j]
		var selected=m.stage-int(changed)==j
		var hide=smoothstep(0.,.28,change)*(1.-smoothstep(.41,1.,change)) if selected else 0.
		actor.rotation.y=sin(t*1.32+j*1.5)*.112+clampf((m.at.x-actor.position.x)*.31,-.64,.64)*(1. if selected else .36)
		actor.pose(dt,0.,shy.y if shy is Vector2 and j==int(shy.x) else hide,(.56+.41*sin(3.5*t)) if selected else (.4 if j<m.stage else .0))
