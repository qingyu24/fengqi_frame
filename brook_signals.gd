extends RefCounted
const LOW=Rect2(693,652,237,99)
const HIGH=Rect2(950,652,237,99)
const REPLAY=Rect2(316,658,228,87)
const LEAVE=Rect2(1057,30,190,68)
const START=Rect2(705,674,219,88)
const INK=Color("143d37f5")
const EGG=Color("fff6d7")
const BUTTER=Color("ffd064")
const MINT=Color("94ecd2")
const DIM=Color("467369")

static func chip(u,r,s,tint,bg,px=24):
	u.pill(r.position.x,r.position.y+5,r.size.x,r.size.y,Color("102e2c58"),27)
	u.pill(r.position.x,r.position.y,r.size.x,r.size.y,bg,27,EGG if bg!=INK else Color.TRANSPARENT)
	u.text(r.get_center().x,r.get_center().y+px*.35,s,px,tint)

static func feather(u,x,y,k,color):
	u.dot(x,y,8*k,color)
	u.stroke(x+6*k,y,x+6*k,y-23*k,k*3.6,color)
	u.stroke(x+6*k,y-23*k,x+15*k,y-17*k,k*4.4,color)
	u.stroke(x+15*k,y-17*k,x+16*k,y-11*k,k*3.2,color)

static func music(a,u):
	# Use vertical position, silhouettes and words as well as two colours.
	var n=a.score.size()
	var w=290.+n*85.
	var x=640.-w*.5
	u.pill(x,27,w,137,INK,30)
	u.text(x+117,82,"听它的调子" if a.heard<n else "照着吹一遍",25,EGG)
	u.text(x+117,123,"要回它 %d 声"%n if a.heard<n else "从左边开始",19,MINT,true,0)
	u.stroke(x+235,56,x+235,137,1.3,Color("ffffff6a"))
	for j in n:
		var p=x+296+j*85.
		var high=a.score[j]>0
		var y=76. if high else 119.
		var active=j==a.heard-1 and a.delay>.245
		var accent=BUTTER if high else MINT
		if j>=a.heard:
			u.dot(p,101,6,DIM)
			continue
		if active:u.dot(p,y,33,Color(accent,.27))
		u.dot(p,y,23,accent if a.echo<=j else EGG)
		if j>=a.echo:
			u.text(p,y+7,"高" if high else "低",19,INK)
		else:
			u.stroke(p-8,y,p-2,y+7,4,DIM)
			u.stroke(p-2,y+7,p+10,y-7,4,DIM)
		if j==a.echo and a.heard==n:u.stroke(p-13,151,p+13,151,3.5,EGG)
	chip(u,REPLAY,"再听一次",EGG,INK,23)
	for k in 2:
		var r=LOW if k==0 else HIGH
		var ready=a.heard==n
		var color=MINT if k==0 else BUTTER
		var shade=INK if ready else EGG
		chip(u,r,"    低哨" if k==0 else "    高哨",shade,color if ready else INK,27)
		feather(u,r.position.x+53,r.position.y+(70 if k==0 else 49),1.2,shade if ready else color)

static func paint(a,b,u):
	var g=b.game
	a.hot=Rect2()
	var s=a.hint(b)
	if a.immersed():
		chip(u,LEAVE,"继续走",EGG,INK,22)
		if a.playing:
			music(a,u)
			s=a.note if a.span>0 else ""
		if a.state=="swim":return
		if s!="":
			var y=555 if a.playing else 670
			var w=23*s.length()+55.
			u.pill(640-w*.5,y,w,65,INK,26)
			u.text(640,y+40,s,22,EGG)
		return
	var act=a.primary(b)
	if a.passing_by(b):s=""
	elif act!="":
		var r=START
		chip(u,r,("F   " if not g.mobile_ui else "")+act,INK,BUTTER,23)
		b.signs.append([r.grow(4),{}])
	if s!="":
		var mid=468. if act!="" else 620.
		var w=minf(610.,19*s.length()+42.)
		var x=maxf(252.,mid-w*.5)
		var y=605. if x+w>697 and act!="" else 698.
		u.pill(x,y,w,58,INK,23)
		u.text(x+w*.5,y+36,s,19,EGG,true,0)
		b.signs.append([Rect2(x,y,w,58),{}])
	var p=a.team[0].position
	if a.state=="lead" and not a.wait_for_me:p=b.flat(a.BANK)
	if g.cam.is_position_behind(p):return
	var base=g.cam.label_at(p)
	if a.state=="lead" and (not a.wait_for_me or act==""):
		if not a.wait_for_me and b.xz(g.hero.position).distance_to(a.BANK)<1.25:return
		var dest=base.clamp(Vector2(289,174),Vector2(940,610))
		var dir=(base-g.cam.label_at(g.hero.position)).normalized()
		var flank=dir.orthogonal()
		var wave=sin(a.time*4.)*3.
		u.dot(dest.x,dest.y,24,INK)
		for sign_at in [-1.,1.]:
			var start=dest+flank*9.*sign_at+dir*(wave-4.)
			var end=dest+dir*(wave+5.)
			u.stroke(start.x,start.y,end.x,end.y,5,MINT)
		return
	if not Rect2(45,164,1180,478).has_point(base):return
	var face=g.cam.label_at(p+Vector3.UP*.75)
	var at=Vector2(face.x,face.y-29.+sin(a.time*4.)*3.)
	var tag=Rect2(at-Vector2(25,25),Vector2(50,50))
	if not b.clear_sight.intersects(tag) and not b.partner_sight.intersects(tag):
		u.dot(at.x,at.y,22,INK)
		feather(u,at.x-3,at.y+7,.8,BUTTER)
		b.signs.append([tag,{}])
	var body=Rect2(face.x-44,face.y-51,88,maxf(95,base.y-face.y+62.))
	if act!="":a.hot=body
