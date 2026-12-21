extends Node3D

# A grafted citrus on the narrow strip beside the entrance to the north lane.
# The branches, ties, tag and three ages of foliage share one skinned mesh.
const RIG=preload("res://rig_mesh.gd")
const BARK="7f533e"
const BRASS="ffc35b"
const RED="e43c25"
var rig:=Skeleton3D.new()
var game
var mesh_builder
var knot:int
var tag:int
var shoots=[]
var flowers=[]
var time:=0.
var last_state:=-1
var tying:=0.
var hanging:=0.

func setup(g):
	game=g
	name="SeventhTree"
	position=Vector3(1.696,.003,-2.42)
	scale=Vector3(.93,1.245,.94)
	add_child(rig)
	mesh_builder=RIG.new(rig,g.compact)
	var m=mesh_builder
	var root=m.joint("Rootstock",-1,Vector3.ZERO)
	# Splayed roots, ridges of bark and a low mossing at the old trunk.
	m.turn(Vector3.ZERO,[[-.10,.28],[0.,.32],[.21,.202],[.52,.14],[.59,0.]],BARK)
	for i in 8:
		var dir=Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		_stem(dir*.099+Vector3.UP*(.22+.057*(i%4)),dir*(.34+.044*(i%3)),.084,.041,"94603c" if i%2 else "704d39")
		m.oval(dir.x*.329,.055,dir.z*.329,.215,.12,.21,["789038","acbb48","819738"][i%3],0.,0.,i,6)
	var fork=Vector3(-.12,.88,0)
	var crook=Vector3(.034,1.28,.013)
	var top=Vector3(-.159,1.65,.032)
	_arm([Vector3(0,.34,0),fork,crook,top,Vector3(-.036,2.05,.138)],[.159,.128,.11,.083,.055])
	var left=Vector3(-.359,1.58,.093)
	var right=Vector3(.435,1.458,.019)
	_arm([fork,Vector3(-.193,1.303,.047),left,Vector3(-.477,1.844,.167)],[.091,.071,.046,.024])
	_arm([left,Vector3(-.607,1.789,.168),Vector3(-.761,1.884,.172)],[.035,.028,.012])
	_arm([crook,right,Vector3(.593,1.796,.172),Vector3(.753,1.921,.201)],[.081,.065,.037,.019])
	_arm([right,Vector3(.373,1.81,.114),Vector3(.258,1.957,.142)],[.051,.029,.015])
	_arm([top,Vector3(-.344,1.945,.077),Vector3(-.397,2.197,.104)],[.048,.032,.017])
	_arm([Vector3(-.093,1.853,.089),Vector3(.081,2.111,.104),Vector3(.298,2.22,.18)],[.047,.031,.014])
	# An old saw cut with two growth rings and a sliver of green cambium.
	var scar=Vector3(-.036,1.061,.166)
	_stem(fork,scar,.117,.086,"905339")
	for i in 3:
		var p=scar+Vector3(0,.011*i,.017*i)
		_stem(p,p+Vector3(0,.015,.019),.078-.023*i,.077-.023*i,["e6ac65","9b6332","f4cf75"][i])
	m.oval(-.171,.64,.075,.062,.194,.036,"a1b65a",.33)
	knot=m.joint("MooringCord",root,Vector3(-.063,.71,0))
	for y in [-.034,.028]:
		m.turn(Vector3(0,y,0),[[-.039,.138],[-.026,.171],[.017,.170],[.036,.136]],RED,Vector3.ONE,Vector3(.06,0,-.19*y*7.))
	m.oval(.044,0,.177,.152,.144,.096,"fc5633")
	for side in [-1.,1.]:
		var loop=[Vector3(.044,0,.176),Vector3(.04+side*.156,.09,.193),Vector3(.04+side*.214,.062,.207),Vector3(.04+side*.20,-.01,.21),Vector3(.044,-.021,.192)]
		for k in 4:_stem(loop[k],loop[k+1],.027,.027,"fa4523" if k<2 else "cf2f22")
		var bend=Vector3(side*.16,-.114,.185)
		var end=Vector3(side*.21,-.235-side*.035,.263)
		_stem(Vector3(.044,0,.176),bend,.036,.033,RED)
		_stem(bend,end,.033,.027,RED)
		_stem(end,end+Vector3.DOWN*.06,.033,.032,BRASS)
	tag=m.joint("BranchTag",root,Vector3(.373,1.438,.026))
	_stem(Vector3.ZERO,Vector3(0,-.221,.052),.021,.019,"5e3926")
	# A punched copper disk with a raised rim and a hand-cut 七.
	m.turn(Vector3(0,-.354,.063),[[-.032,0],[-.03,.194],[-.014,.221],[.012,.223],[.027,.205],[.03,.175],[.03,0]],"b45b29",Vector3.ONE,Vector3(1.31,0,0),20)
	m.turn(Vector3(0,-.342,.093),[[0.,.208],[.012,.206],[.016,.183],[.012,0.]],BRASS,Vector3.ONE,Vector3(1.31,0,0),20)
	m.oval(0,-.184,.074,.061,.056,.038,"603620")
	var ink="69341c"
	_stem(Vector3(-.133,-.349,.115),Vector3(.128,-.294,.101),.024,.023,ink)
	_stem(Vector3(-.036,-.231,.089),Vector3(-.032,-.409,.138),.023,.02,ink)
	_stem(Vector3(-.032,-.409,.138),Vector3(.071,-.425,.14),.021,.02,ink)
	_stem(Vector3(.071,-.425,.14),Vector3(.107,-.377,.127),.022,.017,ink)
	# Unlock foliage in three waves, growing from the tips in local coordinates.
	var tips=[Vector3(-.036,2.05,.138),Vector3(-.477,1.844,.167),Vector3(.593,1.796,.172),Vector3(.258,1.957,.142),Vector3(-.397,2.197,.104),Vector3(.298,2.22,.18),Vector3(-.761,1.884,.172)]
	for i in tips.size():
		shoots.append(m.joint("Shoot"+str(i),root,tips[i]))
		for j in 4:
			var turn=i*2.39+j*1.61
			var length=.29+.04*((i+j)%4)
			var axis=Vector3(sin(turn),j*.47-.12,cos(turn)*.43).normalized()
			var angles=Basis(Quaternion(Vector3.UP,axis)).get_euler()
			m.turn(Vector3.ZERO,[[0.,0.],[.23,.126],[.55,.232],[.81,.163],[1.,0.]],["68a534","b9d648","4c942f","a2d43d"][j],Vector3(1.,1.,.47)*length,angles,7)
		if i%2==0:
			flowers.append(m.joint("Flower"+str(i),shoots[-1],Vector3.ZERO))
			for j in 5:
				m.oval(.057*cos(j*TAU/5.),.068+.051*sin(j*TAU/5.),.078,.091,.086,.059,"fff4dc",0.,0.,0.,6)
			m.oval(0,.067,.119,.079,.08,.076,"ffbe34",0.,0.,0.,6)
	var model=m.finish()
	model.name="Seven"
	model.custom_aabb=AABB(Vector3(-1.3,-.24,-.6),Vector3(2.6,3.15,1.38))
	mesh_builder=null
	_process(0.)

func _stem(a:Vector3,b:Vector3,r:float,t:float,c:String):
	var tilt=Basis(Quaternion(Vector3.UP,(b-a).normalized())).get_euler()
	var h=a.distance_to(b)
	mesh_builder.turn(a,[[0.,0.],[0.,r],[h,t],[h,0.]],c,Vector3.ONE,tilt,8)

func _arm(points:Array,widths:Array):
	for j in range(points.size()-1):
		var p=points[j+1]
		var r=widths[j+1]
		_stem(points[j],p,widths[j],r,BARK if j%2 else "90614a")
		mesh_builder.oval(p.x,p.y,p.z,2.*r,2.*r,2.*r,"92674c",0.,0.,0.,7)

func _process(dt):
	if not game.visible or game.hero.position.distance_squared_to(position)>256.:return
	var chapter=int(game.story.m)
	# The first growth appears after a night away, alongside the reply.
	if chapter==3 and game.day<game.story.sleep_until:chapter=2
	if chapter!=last_state:
		var tied=chapter>0 and not game.story.choices.is_empty() and game.story.choices[0]==1
		tying=.42 if tied and framing and last_state==0 else 0.
		hanging=.68 if chapter==2 and framing and last_state==1 else 0.
		rig.set_bone_pose_rotation(knot,Quaternion(Vector3.UP,.99))
		rig.set_bone_pose_scale(knot,Vector3.ONE if tied else Vector3.ONE*.0001)
		rig.set_bone_pose_scale(tag,Vector3.ONE if chapter>=2 else Vector3.ONE*.0001)
		for i in shoots.size():
			var growth=1. if chapter>=17 else (.82 if chapter>=4 and i<4 else (.55 if chapter>=3 and i<2 else .0001))
			rig.set_bone_pose_scale(shoots[i],Vector3.ONE*growth)
		for i in flowers:
			rig.set_bone_pose_scale(i,Vector3.ONE if chapter>=17 else Vector3.ONE*.0001)
		last_state=chapter
	if tying>0.:
		tying=maxf(0.,tying-dt)
		var u=1.-tying/.42
		rig.set_bone_pose_scale(knot,Vector3(1.+.32*(1.-u),maxf(.001,smoothstep(0.,.83,u))+.095*sin(PI*u),1.+.32*(1.-u)))
	if framing:frame(dt)
	if chapter<2:
		if is_instance_valid(note):note.hide()
		return
	wind_note()
	time+=dt
	hanging=maxf(0.,hanging-dt)
	var swing=.12*sin(time*2.3)+.05*cos(time*3.5)+.63*hanging*cos(hanging*12.)
	rig.set_bone_pose_rotation(tag,Quaternion(Vector3.UP,1.03)*Quaternion(Vector3.BACK,swing))

# A story cutaway uses the actual graft, including the saved cord and brass tag.
var framing=false
var from_camera
var blur
var was_visible
var age=0.
var note
var hot=Rect2()

func look():
	if framing or game.bay.active!="A" or game.hero.position.distance_to(position)>6.8 or game.overview or game.photo:return
	framing=true
	game.tree_view=true
	game.frame_field()
	age=0.
	from_camera=game.cam.transform
	blur=game.attributes.dof_blur_amount
	was_visible=game.hero.visible
	game.hero.hide()

func release_view():
	if not framing:return
	framing=false
	game.tree_view=false
	game.book.offset=Vector2.ZERO
	game.frame_field()
	game.cam.transform=from_camera
	game.attributes.dof_blur_amount=blur
	game.hero.visible=was_visible

func frame(dt):
	age+=dt
	var f=smoothstep(0.,.54,age)
	var center=position+Vector3(-.015,.614,.364)
	var eye=center+Vector3(3.47,1.71,1.64-.15*smoothstep(0.,4.,age))
	var start=from_camera.origin-from_camera.basis.z*from_camera.origin.distance_to(center)
	var target=start.lerp(center,f)
	var boom=(from_camera.origin-start).slerp(eye-center,f)
	game.cam.transform=Transform3D(Basis.IDENTITY,target+boom).looking_at(target)
	game.attributes.dof_blur_amount=lerpf(blur,.021,f)

func letter_waiting():
	return game.day>=2 and game.story.m>=2 and game.bay.water_post.stage(game) in [0,2]

func wind_note():
	if not letter_waiting():
		if is_instance_valid(note):note.hide()
		return
	if not is_instance_valid(note):
		note=game.group(self,Vector3(-.435,1.42,.173))
		game.rod(note,Vector3(.048,.187,-.043),Vector3.ZERO,.015,"ba6727")
		game.box(note,0,-.105,0,.419,.218,.04,"fff1be")
		for i in [-1,1]:game.rod(note,Vector3(.196*i,-.012,.026),Vector3(0,-.113,.026),.013,"b3703d")
		game.ball(note,0,-.113,.035,.079,.062,.027,"bf462a")
		game.batch(note)
	note.show()
	note.rotation.z=.17+.09*sin(time*2.7)

func show_hint(u):
	hot=Rect2()
	var b=game.bay
	if not is_instance_valid(note) or not note.visible or not letter_waiting():return
	if b.active!="A" or b.guiding() or b.on_way() or game.tour or game.overview or game.photo or game.furrow.running or b.ducks.focused() or game.hero.position.distance_to(position)>6.6:return
	if game.cam.is_position_behind(note.global_position):return
	var p=game.cam.label_at(note.global_position)
	if not Rect2(305,159,891,345).has_point(p):return
	var x=p.x-121.
	var y=p.y-25.
	hot=Rect2(x,y,150,57)
	u.pill(x,y,124,52,Color("fff2cd"),25,Color("aa672f"))
	u.text(x+62,y+34,"枝上信",22,Color("284a41"))
	u.dot(p.x,p.y+3,6,Color("ffe19a"))

func read_hint():
	if not letter_waiting() or game.bay.guiding():return
	var b=game.book
	b.wipe()
	b.page=151
	look()
	var waiting=game.bay.water_post.stage(game)==2
	var msg="桥柱上多了一道新刻痕。阿禾趁退潮来过，给你留了回信。\n纸船还系在老地方，你走到东桥就能听见铃响。" if waiting else "我给住在船上的阿禾送信，送了三趟都没赶上。\n我把信折成船，系在东桥下面了。你帮我想个好认的记号？"
	b.WALK.panel(b,0,"七号树下   /   叶舟的字条",msg,"从农场向东走，到桥上听两声铃。")
	b.button("标出东桥",823,655,335,68,mark_bridge)

func mark_bridge():
	game.book.close()
	if not letter_waiting():return
	game.bay.mark_point({"target":"river_letter","zone":"","title":"东桥的纸船","pos":Vector3(9.45,0,-.74),"node":null,"npc":null})
