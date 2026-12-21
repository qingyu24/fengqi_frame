extends RefCounted
# The sky is a single distant plane behind the transparent 3D view. All
# attainable stars are projected from the same river coordinates as the boat.
var glow=GradientTexture2D.new()
var night=GradientTexture2D.new()
var dusk=GradientTexture2D.new()
var fade=GradientTexture2D.new()
var star_tex
var wish_tex
var sky_stars=[]
var flashes=MultiMesh.new()
var trails=0
var lanterns=[]
const LIGHT=Color("fff7cd")
const SPARKS=["ff9f46","7beefe","ffc59c","f5788d","ffe178"]
const FIRE=[
	[.73,Vector2(630,197),166.,1],[1.256,Vector2(203,240),142.,3],
	[1.771,Vector2(1043,167),143.,4],[2.283,Vector2(747,128),117.,3],
	[2.828,Vector2(289,211),173.,4],[3.338,Vector2(942,279),142.,1],
	[3.813,Vector2(585,133),139.,0],[4.476,Vector2(96,125),92.,1],
	[4.877,Vector2(1166,192),125.,3],[5.28,Vector2(324,126),113.,0]]

func _ramp(texture,colors,offsets):
	var g=Gradient.new()
	g.colors=PackedColorArray(colors)
	g.offsets=PackedFloat32Array(offsets)
	texture.width=16
	texture.height=384
	texture.fill_to=Vector2.DOWN
	texture.gradient=g

# Lamplight is a reusable sprite atlas in the distance. Consecutive texture
# draws are batched, avoiding hundreds of individual polygons on phones.
func _sprite(paper):
	var img=Image.create(96,96,false,Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var u=(x-47.5)/47.5
			var v=(y-47.5)/47.5
			var mag=sqrt(u*u+v*v)
			var col=Color(1.,1.,1.,pow(maxf(0.,1.-mag),3.1)*.74)
			if paper:
				var edge=.176-.077*v
				var top=-.273+maxf(0.,absf(u)-.103)*.841
				if absf(u)<edge and v>top and v<.231:
					var k=.84 if absf(u)>.124 else .935 if absf(u)>.061 else 1.
					col=Color(k,k,k,.982)
				if absf(u)<.154 and v>.233 and v<.266:col=Color(.687,.551,.601,.941)
				if absf(u)<.129 and v>.263 and v<.28:col=Color(1.,1.,1.,.766)
			else:
				var glare=maxf(0.,1.-absf(u*v)*91.-mag)
				col.a=minf(1.,col.a+glare+.94*maxf(0.,1.-mag*5.))
			img.set_pixel(x,y,col)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func setup(hue):
	star_tex=_sprite(false)
	wish_tex=_sprite(true)
	flashes.transform_format=MultiMesh.TRANSFORM_2D
	flashes.use_colors=true
	flashes.instance_count=256
	flashes.mesh=QuadMesh.new()
	var g=Gradient.new()
	g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.41),Color(1,1,1,.124),Color(1,1,1,0)])
	g.offsets=PackedFloat32Array([0.,.186,.492,1.])
	glow.width=96
	glow.height=96
	glow.fill=GradientTexture2D.FILL_RADIAL
	glow.fill_from=Vector2(.5,.5)
	glow.fill_to=Vector2(1.,.5)
	glow.gradient=g
	_ramp(night,[Color("050a27"),Color("1e2966"),Color(["a44c7a","0282b3","aa3660"][hue]),Color("ffac75")],[0.,.44,.801,1.])
	_ramp(dusk,[Color("172264"),Color("573779"),Color(["f68765","579eca","f07585"][hue]),Color("ffd68b")],[0.,.32,.78,1.])
	_ramp(fade,[Color("07102900"),Color("081332a4"),Color("050e22f2")],[0.,.456,1.])
	var rng=RandomNumberGenerator.new()
	rng.seed=781
	for i in 231:sky_stars.append(Vector3(rng.randf()*1280.,rng.randf()*641.,rng.randf()*5.97+3.78))
	for i in 121:
		lanterns.append([rng.randf()*1280.,rng.randf()*766.,pow(rng.randf(),2.)*9.97+2.3,rng.randf()*TAU])

func aura(panel,p,r,c,a):
	panel.draw_texture_rect(glow,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2.),false,Color(c,a))

func diamond(panel,p,r,c):
	var pts=PackedVector2Array()
	for i in 8:pts.append(p+Vector2.UP.rotated(i*PI*.25)*(r if i%2==0 else .294*r))
	panel.draw_colored_polygon(pts,c)

func star(panel,p,r,c):
	var pts=PackedVector2Array()
	for i in 10:pts.append(p+Vector2.UP.rotated(i*PI*.2)*(r if i%2==0 else .477*r))
	panel.draw_colored_polygon(pts,c)

func paint(panel):
	var t=panel.t
	var end=panel.rise
	var start=panel.depart
	var top=321.-start*79.+end*400.
	panel.draw_texture_rect(night,Rect2(0,-16,1280,top+21),false)
	panel.draw_rect(Rect2(0,top+3,1280,800-top),Color("e18e7c"))
	var late=1.-smoothstep(.051,43.,panel.distance)
	if late>.001:panel.draw_texture_rect(dusk,Rect2(0,-16,1280,top+21),false,Color(1,1,1,late*.781))
	for seed in sky_stars:
		var p=Vector2(seed.x,fposmod(seed.y+end*226.-start*73.,632.))
		if p.y>top:continue
		var c=Color(LIGHT,.645+.346*sin(t*2.+seed.y))
		panel.draw_texture_rect(star_tex,Rect2(p-Vector2.ONE*seed.z,Vector2.ONE*seed.z*2.),false,c)
	for i in 9:
		var p=Vector2(fposmod(i*258.97+t*(3.+i*.134),1576.)-192.,top*.394+sin(i*8.841)*top*.215)
		panel.draw_set_transform(p,-.047,Vector2(1.,.089))
		aura(panel,Vector2.ZERO,246.,Color("df94d1"),.127)
	panel.draw_set_transform(Vector2.ZERO)
	var moon=Vector2(1051.-start*16.-end*132.,top*.447-end*91.)
	var r=34.+end*15.
	aura(panel,moon,5.*r,panel.tint,.59)
	aura(panel,moon,2.57*r,Color("fff5bc"),.61)
	panel.draw_circle(moon,r,Color("fff6bb"),true,-1,true)
	panel.draw_circle(moon+Vector2(-r*.17,-r*.19),r*.721,Color("fffad4"),true,-1,true)
	for i in 4:
		var p=moon+Vector2(-24.+i*21.+15.*sin(t*.13),11.+i*5.)
		panel.draw_line(p-Vector2(62-i*8,0),p+Vector2(44-i*3,0),Color("ffcaad54"),2.51,true)
	for i in 3:
		var pts=PackedVector2Array([Vector2(0,top+8.)])
		for j in 81:
			var x=j*16.
			pts.append(Vector2(x,top-86.+i*24+sin(j*.214+3.83*i)*28.+cos(j*.63+i*11.)*11.))
		pts.append(Vector2(1280,top+8.))
		panel.draw_colored_polygon(pts,Color(["9c609e","604379","392d6a"][i]))
	var since=panel.voyage-panel.TRAVEL
	if since>0.:
		trails=0
		for spec in FIRE:
			var u=(fposmod(since-.355,6.26)+.355-spec[0])/1.387
			if u>-.4 and u<=1.:_burst(panel,u,spec[1],spec[2],Color(SPARKS[spec[3]]))
		if trails>0:
			flashes.visible_instance_count=trails
			panel.draw_multimesh(flashes,null)
	for i in (121 if since>0. else 46):
		var item=lanterns[i]
		var speed=item[2]*3.05+5.
		var y=fposmod(item[1]-t*speed*.43,top+96.)-24.
		if i>=46:
			if since*.26<item[1]/766.:continue
			y=fposmod(802.-(since-item[1]*.005)*(94.+speed),892.)-65.
		var p=Vector2(item[0]+16.*sin(t*.44+item[3]),y)
		var size=item[2]*(.49+end*.762)
		_paper(panel,p,size,panel.tint if i%4==0 else Color(SPARKS[i%5]),t+item[3])

func _paper(panel,p,r,c,t):
	var s=Vector2(4.05+.182*sin(t*3.2),4.)*r
	panel.draw_texture_rect(wish_tex,Rect2(p-s,s*2.),false,Color(c.lightened(.184),.952+.048*sin(t*2.11)))


func _burst(panel,u,p,r,c):
	if u<0.:
		var q=p+Vector2(11.*sin(u*7.),-663.*u)
		aura(panel,q,21.,c,.77)
		panel.draw_line(q,q+Vector2(0,22.),LIGHT,2.6,true)
		return
	aura(panel,p,r*1.46,c,.29*(1.-u))
	var trail=1.-pow(1.-u,3.)
	for i in (26 if panel.compact else 44):
		var a=i*2.3999
		var v=Vector2(cos(a),sin(a))*r*(1.-(i%5)*.079)
		var tone=LIGHT if i%3==0 else c
		var q=p+v*trail+Vector2(0,u*u*90.)
		var past=maxf(0.,u-.109)
		var pre=p+v*(1.-pow(1.-past,3.))+Vector2(0,past*past*90.)
		var v2=q-pre
		if trails<flashes.instance_count:
			flashes.set_instance_transform_2d(trails,Transform2D(v2,v2.orthogonal().normalized()*2.31,(q+pre)*.5))
			flashes.set_instance_color(trails,Color(tone,.984*(1.-u)))
			trails+=1
		panel.draw_texture_rect(star_tex,Rect2(q-Vector2.ONE*10.6,Vector2.ONE*21.2),false,Color(c,.982*(1.-u)))

func scene_fx(panel):
	var t=panel.t
	var at=panel._screen(panel.bay.boat.position+Vector3.UP*.883)
	var lamp=panel._screen(panel.bay.heart.position+Vector3.UP*.883*panel.bay.heart.scale.y)
	var r=119.+8.*sin(t*3.)
	aura(panel,lamp,r,panel.tint,.491)
	for i in 37:
		var p=Vector2(fposmod(i*419.+t*17.+16.*sin(t*.935+i),1304.)-12.,fposmod(i*137.36-t*(12.+i*.373),794.))
		var a=.43+.37*sin(t*1.436+i)
		var r2=Vector2.ONE*(10.+i%6)
		panel.draw_texture_rect(star_tex,Rect2(p-r2,r2*2.),false,Color(panel.tint.lightened(.673),a))
	if panel.phase=="sail":
		for i in range(mini(panel.index+3,panel.TOTAL)-1,panel.index-1,-1):
			var p=panel._mark(i)
			var delta=-p.z-panel.distance
			if delta>16.:continue
			var loc=panel._screen(p)
			var at_sea=panel._screen(p-Vector3.UP*p.y)
			var rr=clampf(38.-delta*1.81,14.,41.)
			var hot=i==panel.index
			var color=panel.MINT if hot else Color("86dbff")
			var a=1. if hot else .761
			aura(panel,loc,rr*2.71,color,.68*a)
			panel.draw_set_transform(at_sea,0.,Vector2(1.,.311))
			panel.draw_arc(Vector2.ZERO,rr*1.484,0.,TAU,30,Color(color,a*.81),2.9,true)
			panel.draw_set_transform(Vector2.ZERO)
			if hot:
				panel.draw_arc(loc,rr*1.18,-PI*.686,PI*.277,27,color,2.,true)
				panel.draw_arc(loc,rr*1.18,PI*.314,PI*1.277,27,color,2.,true)
			star(panel,loc,rr,Color("064462"))
			star(panel,loc,rr*.884,color)
			star(panel,loc,rr*.656,Color("ffffdb"))
			if i==panel.index and delta>2.:
				var dest=panel._screen(Vector3(panel.Bay.river(panel.distance)+panel.route[i],.075,-panel.distance))
				var start=panel._screen(panel.bay.boat.position)
				for j in 8:
					var f=(j+fposmod(t*1.24,1.))/8.
					if dest.distance_to(start)>89.:
						panel.draw_circle(start.lerp(dest,f),2.85,Color(color,.74))
				panel.draw_set_transform(dest,0.,Vector2(1.,.386))
				panel.draw_arc(Vector2.ZERO,34.,0.,TAU,32,Color(color,.89),3.,true)
				panel.draw_set_transform(Vector2.ZERO)
	var captured=t-panel.sparkle
	if captured<.813:
		var u=captured/.813
		for j in 16:
			var a=j*2.3999
			var q=at+Vector2(cos(a),sin(a))*(47.+u*(68.+j*3.1))-Vector2(0,61*u)
			diamond(panel,q,(1.-u)*8.+1.,Color(panel.MINT if j%2==0 else LIGHT,1.-u))
		panel._text(at+Vector2(115.,-47.-u*44.),"+1" if panel.streak<2 else str(panel.streak)+" 连星",31,Color(LIGHT,1.-u))
	if panel.rise>0.:
		var beacon=panel._screen(Vector3(-6.25,12.42,-132.))
		aura(panel,beacon,99.,LIGHT,.65*panel.rise)
		var tip=beacon+Vector2(620.*sin(t*.925),-45.)
		panel.draw_colored_polygon(PackedVector2Array([beacon,tip-Vector2(0,42),tip+Vector2(0,42)]),Color(1.,.956,.747,panel.rise*.108))
		if panel.phase=="rise":
			for i in 25:
				var u=fposmod(i*.367+t*.68,1.)
				var w=sin(i*1.98+t*1.963+u)*(15.+u*83.)
				var q=lamp+Vector2(w,77.+189.*u)
				if q.y<757.:
					panel.draw_texture_rect(star_tex,Rect2(q-Vector2.ONE*19.,Vector2.ONE*38.),false,Color(LIGHT,(1.-u)*panel.rise))
		for i in panel.score:
			var u=fposmod(panel.voyage-panel.TRAVEL-i*.108,6.4)
			if u>3.72:continue
			var loc=at.lerp(Vector2(640.+548.*sin(i*2.4),-83.),u/3.72)
			_paper(panel,loc,19.-3.89*u,panel.tint,t+i)
