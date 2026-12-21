extends "res://player.gd"
const THEMES=["橘树下","晚霞渡口","萤火夜"]
const POSES=["看镜头","打招呼","碰鼻尖"]
var dog
var company
var guest_id=-1
var platform
var shade
func invite(g,id):
	if company:
		company.visible=not company.visible
		return
	guest_id=id
	company=preload("res://residents_actor.gd").new()
	add_child(company)
	company.build(id,compact)
	company.scale*=.91
	company.position=Vector3(1.12,0.,-.09)
	preload("res://ribbon_flower.gd").dress(g,{"id":id,"actor":company})

func companion():
	return guest_id if company and company.visible else -1

var set_piece
var camera
var time=0.
var pose_id=0
var theme_id=0

func prepare(g):
	compact=g.compact
	avatar_gender=g.avatar_gender
	outfit=g.story.get("look",{}).duplicate(true)
	build_village_meshes()
	farmer()
	hero.position=Vector3(-.55,0,.028)
	body.rotation.y=.2
	var lapel=int(g.story.get("lapel",-1))
	if lapel in range(24):preload("res://ribbon_flower.gd").pin(pilot,chest,lapel%2,-1)
	dog=preload("res://harbour_pup.gd").new()
	add_child(dog)
	dog.build(compact)
	dog.scale=Vector3.ONE*1.13
	camera=Camera3D.new()
	add_child(camera)
	camera.fov=34.
	camera.position=Vector3(0,1.55,4.34)
	camera.look_at(Vector3(0,1.05,0))
	camera.environment=Environment.new()
	camera.environment.background_mode=Environment.BG_COLOR
	camera.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color=Color("fff2db")
	camera.environment.ambient_light_energy=.82
	var sun=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-41,-26,0)
	sun.light_energy=1.06
	dress_set(0)
	animate(0.)

func dress_set(which):
	theme_id=which
	camera.environment.background_color=Color(["78cdd0","f69572","163956"][which])
	if set_piece:
		set_piece.hide()
		set_piece.queue_free()
	set_piece=group(self)
	var a=set_piece
	var dock=which==1
	var night=which==2
	var grass="217270" if night else "70aa57"
	box(a,0,-.068,0,6.,.113,4.,grass if not dock else "97553b")
	box(a,0,-.18,-3.,10.,.27,4.,"244f66" if night else "53adb0")
	ball(a,1.73,2.115,-2.55,.804,.804,.19,"fff3c1" if night else "ffe6a1")
	for j in 9:
		var x=-4.+j*1.08
		ball(a,x,.094,-3.52,2.29,1.06+.65*sin(4*j),1.14,"23536b" if night else ("c57463" if dock else "438678"))
		if not night:ball(a,x,2.19+.28*sin(j*5),-3.83,.93,.112,.132,"ffe7c1" if dock else "fff5dc")
	for j in 25:
		var x=sin(32.7*j)*2.86
		if night:
			ball(a,x,1.36+cos(j*7.3)*1.37,-1.89,.049,.054,.049,"ffdc78")
		else:ball(a,x,.019,-2.02-.065*j,.224,.017,.032,"ffe2ac")
	if dock:
		for j in 17:box(a,0,-.026,1.75-j*.225,6.,.048,.215,"c9824f" if j%2 else "d4915c")
		for j in 5:
			var x=-2.48+1.24*j
			tube(a,x,.408,-1.78,.165,.925,"7b472f")
			for k in 3:tube(a,x,.587+.05*k,-1.78,.193,.047,"f9d297")
			if j<4:rod(a,Vector3(x,.58,-1.78),Vector3(x+1.24,.58,-1.78),.052,"ffe1ad")
		rod(a,Vector3(-1.77,0,-1.4),Vector3(-1.77,3.2,-1.4),.061,"885133")
		rod(a,Vector3(-2.3,2.61,-1.4),Vector3(2.41,2.13,-1.4),.016,"723f35")
		for j in 12:
			box(a,-2.3+.427*j,2.467-.043*j,-1.4,.252,.264,.036,["e1402e","ffe6a3","298c93"][j%3]).rotation.z=-.11
	else:
		for side in [-1,1]:
			for j in 5:
				ball(a,side*(1.65+.177*j),.18,-1.08,.876,.82,.76,grass)
			rod(a,Vector3(2.12*side,-.14,-1.25),Vector3(2.24*side,2.15,-1.25),.246,"764639")
			for j in 9:
				var x=side*(2.2+.54*cos(j*.78))
				var y=2.25+.54*sin(j*.78)
				ball(a,x,y,-1.27,1.16,.965,.93,("305f62" if j%2 else "247077") if night else ("80b84e" if j%2 else "47945d"))
				if not night:ball(a,x,y-.17,-.828,.173,.178,.173,"ff9336")
		for j in 10:
			var x=sin(j*58.1)*1.94
			var z=-.65 if abs(x)<1.29 else .42
			var y=.197+.116*cos(7.*j)
			rod(a,Vector3(x,0,z),Vector3(x,y,z),.024,"438454")
			for k in 5:
				ball(a,x+.071*cos(k*TAU/5),y+.071*sin(k*TAU/5),z,.106,.105,.044,"ffcb73" if night else "fff6ce")
			ball(a,x,y,z+.03,.085,.085,.05,"ed8528")
		for j in 22:
			var x=1.36+.097*(j%10)
			if j%2==0:x=-x
			var z=.51+sin(j*5.)*.19
			ball(a,x,.097,z,.057,.28+sin(j)*.09,.053,"3f8443" if not night else "275660").rotation.z=cos(j)*.74
	if platform:
		platform.hide()
		platform.queue_free()
		shade.queue_free()
	platform=group(self)
	shade=ball(self,1.12,.011,.03,1.03,.02,.70,"935333" if dock else ("184856" if night else "588441"))
	shade.hide()
	ball(platform,.652,.011,.048,1.13,.02,.734,"935333" if dock else ("184856" if night else "588441"))
	ball(platform,-.49,.011,.048,1.13,.02,.734,"935333" if dock else ("184856" if night else "588441"))
	for j in 3:tube(platform,.652,.062+j*.154,.039,.978-.066*j,.156,["bc632e","f2be62","d8813b"][j])
	tube(platform,.652,.456,.039,.879,.062,"fce0a2")
	batch(a)

func animate(dt):
	time+=dt
	motion(dt,time,false)
	dog.position=Vector3(.64,.486,.039)
	dog.rotation.y=-.24
	dog.pose(dt,0.)
	dog.tail.rotation.y=.99 if pose_id==2 and companion()>=0 else 0.
	var trio=companion()>=0
	platform.position.x=(-.74 if pose_id==2 else -.651) if trio else 0.
	shade.visible=trio
	hero.position.x=(-1.21 if pose_id==2 else -1.055) if trio else -.55
	dog.position.x=-.012 if trio else .64
	camera.fov=39. if trio else 34.
	if trio:
		var watching=pose_id==2
		company.talk_pose(dt,-.78 if watching else -.19,Vector3(-1.,-.42,.26) if watching else Vector3(0.,.14,3.),"happy",0.,.86 if pose_id==1 else .13)
	body.rotation.y=.18
	if pose_id==1:
		_pose(arms[0][0],-.33,.16,-1.69)
		_pose(arms[0][1],-.36,0.,-1.01+sin(7.*time)*.29)
		_pose(head,.04,-.2,.12)
		dog.head.rotation.z=.32
		dog.head.rotation.x=-.17
	elif pose_id==2:
		body.rotation.y=1.06
		_pose(chest,.19,0.,-.04)
		_pose(head,.09,.08,-.04)
		dog.rotation.y=-1.25
		dog.position.x=.014 if trio else .79
		if trio:dog.rotation.y=-1.04
		dog.head.rotation.x=-.155
		for eye in dog.eyes:eye.scale.y=.08
	else:_pose(head,.06,-.21,-.07)
