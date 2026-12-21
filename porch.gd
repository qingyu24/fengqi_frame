extends Node3D

# The old mailbox is the foot of a new curved bracket. All the hardware,
# pendant and envelope share one skinned mesh. No body enters the walking grid.
const RIG=preload("res://rig_mesh.gd")
const BIRD=preload("res://porch_bird.gd")
const PEOPLE=preload("res://town.gd").PEOPLE
const MAIL=Vector3(-1.46,0,-2.072)
const BELL=Vector3(.063,2.324,.40)
const CEDAR="984726"
const GOLD="ffbd45"
const BRASS="c58332"
const INK="453126"
const CREAM="fff1c8"
const LACQUER="11706e"
const RED="e53c24"
const LIGHT="ffda77"
const MINT="a5dec0"
var game
var status=""
var guest=-1
var point={"zone":"A","title":"门前的风铃","pos":Vector3(-1.44,.021,-1.46),"target":"tea","npc":null,"node":null}
var rig:Skeleton3D
var chime:int
var tongue:int
var strip:int
var note:int
var seal:int
var time=0.
var impact=0.
var birds=[]
var _last_day=-1
var _save_mode=false
var _near=false
var _tick=0.
var _chirp=0.
var _sound
var _model
var _g

func create(g):
	game=g
	name="OrchardPorch"
	game.add_child(self)
	_sound=g.get("sounds")
	_chime_model()
	refresh()

func indoor():
	return guest if status in ["invited","visiting"] else -1

func refresh():
	var tea=game.get("tea")
	var state="off" if tea==null else str(tea.status(game))
	var i=-1 if tea==null else int(tea.guest(game))
	if i<0 or i>=PEOPLE.size():
		state="off"
		i=-1
	if status==state and guest==i:return
	guest=i
	status=state
	point.title=("来客 · " if status=="waiting" else "接待 · ")+PEOPLE[i][0] if i>=0 else "门前的风铃"
	rig.set_bone_pose_scale(note,Vector3.ONE*(1. if status=="waiting" else .0001))
	rig.set_bone_pose_scale(seal,Vector3.ONE*(1. if indoor()>=0 else .0001))
	impact=.65 if showing() else .16

func showing():
	return status=="waiting" or indoor()>=0

func ring():
	impact=1.
	if _sound!=null:_sound.play("ding",-20.,1.32)

func _bar(a,b,width,c,r=1.,sides=9):
	var vector=b-a
	var tilt=Basis(Quaternion(Vector3.UP,vector.normalized())).get_euler()
	var h=vector.length()*.5
	var w=width*.5
	_g.turn((a+b)*.5,[[-h,0],[-h,w],[h,w*r],[h,0]],c,Vector3.ONE,tilt,sides)

func _triangle(a,b,c,tint):
	var normal=(c-a).cross(b-a).normalized()
	for p in [a,b,c]:
		_g.indices.append(_g.vertex.size())
		_g.vertex.append(_g.rest[_g.idx]+p)
		_g.normal.append(normal)
		_g.pigment.append(Color(tint))
		_g.joints.append_array(PackedInt32Array([_g.idx,0,0,0]))
		_g.influence.append_array(PackedFloat32Array([1.,0.,0.,0.]))

func _chime_model():
	rig=Skeleton3D.new()
	rig.name="WindChime"
	rig.position=MAIL
	rig.rotation.y=.156
	add_child(rig)
	_g=RIG.new(rig,false)
	var g=_g
	var base=g.joint("Arch",-1,Vector3.ZERO)
	# Bamboo crook, wrapped in waxed twine where it meets the box.
	_bar(Vector3(-.382,.17,-.24),Vector3(-.382,2.627,-.24),.121,CEDAR,.805)
	for y in [.33,.41,.957,1.796,1.898,2.497]:
		_bar(Vector3(-.382,y,-.24),Vector3(-.382,y+.059,-.24),.129,BRASS)
	var start=Vector3(-.382,2.592,-.24)
	for j in 9:
		var f=(j+1)/9.
		var pos=start.bezier_interpolate(Vector3(-.38,3.064,-.237),Vector3(.133,3.005,.473),Vector3(.063,2.788,.398),f)
		var last=start.bezier_interpolate(Vector3(-.38,3.064,-.237),Vector3(.133,3.005,.473),Vector3(.063,2.788,.398),j/9.)
		_bar(last,pos,.091,CEDAR,.941)
		g.oval(pos.x,pos.y,pos.z,.099,.095,.101,BRASS if j%4==0 else CEDAR)
	for k in 3:
		g.oval(-.226-.087*k,2.768+.097*k,.043,.157,.349,.085,["317354","5f9d47","92b441"][k],1.12-.79*k)
	for j in 5:
		var t=j*TAU/5.
		g.oval(-.244+.093*cos(t),2.823+.093*sin(t),.116,.136,.154,.077,CREAM,t)
	g.oval(-.244,2.823,.157,.116,.116,.091,GOLD)
	chime=g.joint("Porcelain",base,BELL+Vector3.UP*.442)
	_bar(Vector3.ZERO,Vector3(0,-.217,0),.031,INK)
	g.oval(0,-.14,0,.146,.094,.148,RED)
	g.turn(Vector3.ZERO,[[-.637,0],[-.638,.248],[-.617,.265],[-.578,.216],[-.486,.213],[-.374,.208],[-.29,.168],[-.245,.116],[-.221,.059],[-.218,0]],LACQUER,Vector3.ONE,Vector3.ZERO,22)
	g.turn(Vector3.ZERO,[[-.642,.218],[-.642,.261],[-.625,.272],[-.604,.263],[-.595,.243]],LIGHT,Vector3.ONE,Vector3.ZERO,22)
	g.turn(Vector3.ZERO,[[-.348,.201],[-.318,.19],[-.308,.183]],GOLD,Vector3.ONE,Vector3.ZERO,22)
	g.oval(0,-.241,0,.205,.098,.21,GOLD)
	for j in 12:
		var f=j*TAU/12.
		g.oval(.211*sin(f),-.514+.027*cos(f*3.),.211*cos(f),.119,.044,.024,MINT,.438*sin(f*3.),0,f,7)
	for j in 5:
		var f=j*TAU/5.
		g.oval(.049*sin(f),-.421+.043*cos(f),.215,.051,.078,.019,CREAM,-f,0,0,6)
	g.oval(0,-.42,.23,.052,.049,.026,GOLD)
	tongue=g.joint("Clapper",chime,Vector3(0,-.524,0))
	_bar(Vector3.ZERO,Vector3(0,-.337,0),.02,BRASS)
	g.oval(0,-.167,0,.151,.137,.148,GOLD,0,0,0,11)
	g.oval(0,-.278,0,.084,.082,.089,RED)
	strip=g.joint("Silk",tongue,Vector3(0,-.283,.031))
	var a=Vector3(-.064,0,.008)
	var b=Vector3(.064,0,.008)
	var c=Vector3(.073,-.355,.021)
	var d=Vector3(-.067,-.388,.021)
	_triangle(a,b,c,RED)
	_triangle(c,d,a,RED)
	for y in [-.063,-.169,-.279]:g.oval(0,y,.027,.067,.068,.019,CREAM,.77,0,0,6)
	# A folded cream invitation tied to the mailbox, clear of the field.
	note=g.joint("Invitation",base,Vector3(-.034,1.138,.546))
	a=Vector3(-.365,.227,0)
	b=Vector3(.365,.227,0)
	c=Vector3(.365,-.227,0)
	d=Vector3(-.365,-.227,0)
	_triangle(a,b,c,"f0b767")
	_triangle(c,d,a,"e7ab58")
	var p=Vector3(0,.063,.029)
	_triangle(a+Vector3.BACK*.01,p,d+Vector3.BACK*.01,"ffe2a3")
	_triangle(b+Vector3.BACK*.01,c+Vector3.BACK*.01,p,"ffda90")
	_triangle(d+Vector3.BACK*.018,p,c+Vector3.BACK*.018,"ffedbb")
	_triangle(a+Vector3.BACK*.034,b+Vector3.BACK*.034,Vector3(0,-.062,.044),"fffbdb")
	for j in [-1,1]:
		_bar(Vector3(j*.359,.218,.04),Vector3(0,-.059,.051),.019,"db923e")
		g.oval(.051*j,-.117,.057,.069,.159,.025,RED,j*.359)
	g.oval(0,-.026,.07,.177,.17,.061,"a52e21",0,0,0,10)
	g.oval(0,-.021,.081,.147,.142,.062,RED,0,0,0,11)
	g.oval(.004,-.023,.115,.045,.094,.027,LIGHT,-.677)
	# A double sailor's knot replaces the unopened letter after acceptance.
	seal=g.joint("WelcomeKnot",base,Vector3(-.036,1.059,.549))
	for s in [-1,1]:
		g.oval(.116*s,.034,0,.147,.263,.081,RED,s*.969)
		g.oval(.11*s,.031,.026,.084,.157,.064,GOLD,s*.969)
		g.oval(.068*s,-.104,0,.068,.282,.059,RED,s*.402)
	g.oval(0,0,.021,.144,.153,.129,LIGHT)
	_model=g.finish()
	_model.name="JadeBell"
	_model.custom_aabb=AABB(Vector3(-.72,-.09,-.45),Vector3(1.58,3.41,1.47))
	var paint=_model.mesh.surface_get_material(0)
	paint.roughness=.55
	paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	_g=null

func _swing():
	var wind=.11*sin(2.03*time)+.08*sin(.913*time)
	var pulse=impact*sin(8.27*time)
	rig.set_bone_pose_rotation(chime,Quaternion.from_euler(Vector3(.032*sin(3.2*time),wind*.423,wind*.46+.25*pulse)))
	rig.set_bone_pose_rotation(tongue,Quaternion.from_euler(Vector3(-.111,.061,.172*sin(3.82*time)-.53*pulse)))
	rig.set_bone_pose_rotation(strip,Quaternion.from_euler(Vector3(-.176+.121*sin(4.81*time),.31*cos(2.14*time),.13*sin(5.89*time))))
	rig.set_bone_pose_rotation(note,Quaternion.from_euler(Vector3(-.211,.071,-.139+wind*.277)))
	rig.set_bone_pose_position(note,Vector3(-.034,1.138+.021*sin(time*2.9),.546))

func _flock():
	_last_day=int(game.day)
	_save_mode=int(game.story.get("render",0))==1
	var season=int((_last_day-1)/14)%4
	var count=1 if _save_mode else 2 if game.compact else 3
	for bird in birds:bird.free()
	birds.clear()
	for i in count:
		var bird=BIRD.new()
		bird.name="Visitor"+str(i)
		add_child(bird)
		bird.create(i,season,_last_day,bool(game.compact) or _save_mode)
		birds.append(bird)

func advance(delta):
	var here=game.hero.position
	var on_farm=absf(here.x)<18. and absf(here.z)<18.
	if visible!=on_farm:visible=on_farm
	if not on_farm or game.locked:return
	var dirty=_last_day!=int(game.day) or _save_mode!=(int(game.story.get("render",0))==1)
	if dirty:_flock()
	_tick+=minf(delta,.1)
	if _tick<(1./22. if _save_mode else 1./35. if game.compact else 1./60.) and not dirty:return
	var dt=minf(_tick,.1)
	_tick=0.
	time+=dt
	impact=move_toward(impact,0.,dt*.51)
	_chirp=maxf(0.,_chirp-dt)
	var near=Vector2(here.x-MAIL.x,here.z-MAIL.z).length()<1.04
	if near and not _near and impact<.05 and showing():
		impact=.57
		if _sound!=null:_sound.play("ding",-29.,1.159)
	_near=near
	_swing()
	for bird in birds:
		if bird.advance(dt,here,float(game.clock)) and _chirp<=0.:
			_chirp=2.83
			if _sound!=null:_sound.play("bird",-21.,.897+.074*bird.number)

func badge(b,u):
	if not showing():return
	var center=rig.to_global(BELL)
	if game.cam.is_position_behind(center):return
	var screen=game.cam.label_at(center)
	var bottom=game.cam.label_at(MAIL+Vector3.UP)
	if screen.x<85 or screen.x>1190 or bottom.y<108 or screen.y>652:return
	var label=point.title
	var w=u.font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+61.
	# The first toolbar ends at x=503. The space under the walking
	# progress bar is intentionally free, including in the touch layout.
	var top=Vector2(clampf(screen.x,518.+w*.5,1116.-w*.5),132.)
	var at=Vector2(clampf(screen.x,175.+w*.5,1113.-w*.5),clampf(screen.y-66.,129.,620.)).round()
	var hero_top=game.cam.label_at(game.hero.position+Vector3.UP*2.47)
	var hero_bottom=game.cam.label_at(game.hero.position)
	var hero_width=clampf(absf(hero_bottom.y-hero_top.y)*.451,48.,128.)
	var protect=Rect2(hero_top.x-hero_width,hero_top.y-5.,2.*hero_width,absf(hero_bottom.y-hero_top.y)+22.)
	var r=Rect2()
	var ok=false
	var candidates=[at,top,at+Vector2(0,-54),at+Vector2(w*.74,0),at-Vector2(w*.74,0),at+Vector2(-w*.81,64),at+Vector2(w*.81,64)]
	if screen.y>348:candidates=[at,at+Vector2(0,-54),at+Vector2(w*.74,0),at-Vector2(w*.74,0),at+Vector2(-w*.81,64),at+Vector2(w*.81,64),top]
	for v in candidates:
		if v.y<126 or v.y>636 or v.x<151+w*.5 or v.x>1128-w*.5:continue
		if v.y<203 and v.x-w*.5<514:continue
		if game.uses_stick() and v.y>457 and v.x<282+w*.5:continue
		r=Rect2(v.x-w*.5,v.y-23,w,46)
		if protect.intersects(r):continue
		ok=true
		for entry in b.signs:
			if entry[0].intersects(r.grow(4)):
				ok=false
				break
		if ok:
			at=v
			break
	if not ok:return
	b.signs.append([r.grow(3),point])
	var cream=Color("fff6d7")
	var gold=Color("ffce64")
	var dark=Color("15534ef5")
	u.pill(r.position.x,r.position.y+3,w,46,Color("7136225a"),22)
	u.pill(r.position.x,r.position.y,w,46,dark,22,gold)
	u.text(at.x+14,at.y+7,label,19,cream,true,0)
	var icon=Vector2(r.position.x+24,at.y)
	u.draw_circle(icon,14.3,Color("d75a31"))
	u.draw_circle(icon+Vector2(0,-1),6.,gold)
	u.draw_rect(Rect2(icon.x-6,icon.y-1,12,5),gold)
	u.draw_circle(icon+Vector2(0,6),2.6,cream)
	u.draw_circle(icon+Vector2(0,-8),1.8,cream)
	u.draw_line(icon+Vector2(-8,4),icon+Vector2(8,4),cream,2.6,true)
	u.draw_colored_polygon(PackedVector2Array([at+Vector2(-8,22),at+Vector2(8,22),at+Vector2(0,29)]),gold)

func hit_model(b):
	if not showing():return
	for local in [BELL,Vector3(-.034,1.138,.546)]:
		var at=rig.to_global(local)
		if game.cam.is_position_behind(at):continue
		var p=game.cam.label_at(at)
		if not Rect2(155,134,955,495).has_point(p):continue
		if p.x<554 and p.y<211:continue
		if game.uses_stick() and p.y>438 and p.x<290:continue
		b.signs.append([Rect2(p-Vector2(34,33),Vector2(68,66)),point])
