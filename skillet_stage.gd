extends Node3D
const Stove=preload("res://skillet_stove.gd")
const Crew=preload("res://skillet_siblings.gd")
const Cake=preload("res://skillet_cake.gd")
const Food=preload("res://stoop_food.gd")
const Meal=preload("res://skillet_rules.gd")
const ANCHOR=Vector3(-2.48,.012,.48)
var h
var rules=Meal.new()
var crew
var stove
var cakes=[]
var age=0.
var time=0.
var scene="idle"
var voice=-1
var flip=-1
var claim=0.
var saved_view
var original=0.
var end_view
var active=false
var click=0.
var side=-1
var plates=[]
var last=[0,0,0]
var tools=[]
func build(room):
	h=room
	position=ANCHOR
	rules.prepare(h.game)
	var rect=Rect2(ANCHOR.x-1.5,ANCHOR.z-.76,3.,1.52)
	h.blockers.append(rect.grow(.29))
	h.blockers.append(Rect2(ANCHOR.x-1.45,ANCHOR.z-1.64,2.90,.95))
	h.points.append({"kind":"skillet","pos":rect.get_center(),"action":"skillet","title":"一起烙饼",
		"rect":rect,"bounds":AABB(ANCHOR-Vector3(1.5,0.,1.49),Vector3(3.,2.04,2.25)),
		"head":ANCHOR+Vector3(.11,.65,.73)})
	stove=Stove.new()
	add_child(stove)
	stove.build(h,h.game.compact)
	crew=Crew.new()
	add_child(crew)
	crew.build(h.game.compact)
	var trim=h.group(self)
	for j in 2:
		var x=1.223*(j*2-1)
		h.tube(trim,x,.801,-.46,.438,.056,h.WALNUT,1.07)
		h.tube(trim,x,.841,-.46,.458,.05,"f6c562",1.065)
		h.tube(trim,x,.87,-.46,.467,.027,h.WALNUT,1.03)
		var food=Food.new()
		add_child(food)
		food.position=Vector3(x,.857,-.46)
		food.build(rules.source[j],h.game.compact)
		food.scale=Vector3.ONE*.80
	h.batch(trim)
	for i in 3:
		var cake=Cake.new()
		add_child(cake)
		cake.build(rules.source[i],h.game.compact)
		cake.position=pan(i)
		cakes.append(cake)
		var saucer=h.group(self)
		h.tube(saucer,0,-.077,0,.565,.043,"236568",1.11)
		h.tube(saucer,0,-.049,0,.659,.019,"ffdfa2")
		h.tube(saucer,0,-.038,0,.632,.014,"fff4dd")
		h.batch(saucer)
		plates.append(saucer)
		# The handle reaches the lower edge of the close-up, toward the player.
		var turner=h.group(self)
		h.box(turner,0.,0,.051,.303,.026,.33,"c78646")
		h.box(turner,0.,.006,-.126,.288,.014,.032,"f4c478")
		for dx in [-.112,-.065,.065,.112]:
			h.box(turner,dx,.014,.044,.009,.004,.285,"e7a75a")
		h.rod(turner,Vector3(0,.0,.18),Vector3(.04,.145,.59),.062,"96603a")
		h.rod(turner,Vector3(.04,.145,.55),Vector3(.177,.208,1.55),.11,"593631")
		h.rod(turner,Vector3(.04,.145,.56),Vector3(.044,.15,.62),.127,"f4b546")
		h.batch(turner)
		tools.append(turner)
	step(0.)
func pan(j):
	return Vector3(.8*(j-1),1.063,.16)
func xy(j):
	return h.cam.unproject_position(to_global(pan(j)))
func start():
	if active:return
	saved_view=h.cam.transform
	original=h.cam.size
	h.hero.hide()
	h.hero_shadow.hide()
	active=true
	focus()
	step(.01)
func focus():
	var look=ANCHOR+Vector3(0,1.34,-.34)
	end_view=Transform3D(Basis.looking_at(Vector3(0,-6.05,-8.65)),look+Vector3(0,6.05,8.65))
func finish():
	if not active:return
	h.cam.transform=saved_view
	h.cam.size=original
	h.hero.show()
	h.hero_shadow.show()
	voice=-1
	active=false
	last=[0,0,0]
	flip=-1
	if scene!="done":
		rules.prepare(h.game)
		change("idle")
		for cake in cakes:cake.bite(0.)
	step(0.)
func change(next):
	scene=next
	time=0.
func jump(j):
	flip=j
	claim=.58
func step(dt):
	time+=dt
	age+=dt
	claim=maxf(0.,claim-dt)
	if claim<=0.:flip=-1
	if active:
		var start_t=smoothstep(0.,.53,time) if scene=="intro" else 1.
		var lean=0.
		if scene=="share":lean=smoothstep(0.,1.2,time)
		if scene in ["eat","done"]:lean=1.
		var shot=end_view
		var closer=Vector3(0.,3.92,9.28)
		var aim=ANCHOR+Vector3(0,1.40,-.45)
		var face_view=Transform3D(Basis.looking_at(-closer),aim+closer)
		shot=shot.interpolate_with(face_view,lean)
		h.cam.transform=saved_view.interpolate_with(shot,start_t)
		h.cam.size=lerpf(original,3.33-.29*lean,start_t)
	var role="flip" if flip>=0 else "watch"
	if scene in ["eat","done","share"]:role=scene
	elif scene in ["idle","intro"]:role="idle"
	var target=pan(flip if flip>=0 else (int(age/2.45)%3))
	crew.play(dt,role,voice,target,time)
	var cooking=scene=="fire"
	if cooking:rules.tick(dt)
	if scene=="sort":
		for p in rules.pans:p.glide=maxf(0.,p.glide-dt)
	for j in 3:
		var p=rules.pans[rules.order[j]]
		var obj=cakes[p.id]
		var saucer=plates[p.id]
		var flame=rules.heat[j] if cooking and not p.lift else (.27 if scene in ["intro","idle"] else .04)
		stove.heat(j,flame,minf(1.,p.face.max()*1.36) if cooking and not p.lift else .0,age)
		obj.visible=scene!="done"
		obj.toast(p.face[0],p.face[1])
		var turn=smoothstep(0.,1.,1.-p.spin/.42)
		var peak=sin(PI*turn)
		var tool=tools[p.id]
		tool.visible=p.spin>0.
		if tool.visible:
			var t=1.-p.spin/.42
			tool.position=pan(j)+Vector3(0.,-.049+.115*sin(PI*t),.83*(1.-smoothstep(.0,.17,t)+smoothstep(.48,.98,t)))
			tool.rotation.x=-.13+.40*sin(PI*t)
			tool.rotation.y=.10*(j-1)

		var yaw=PI*(float(p.flips)-1.+turn)
		obj.rotation=Vector3(yaw,0.,-.08*peak)
		var at=pan(j)+Vector3(0,.402*peak-.012*(1.-smoothstep(0.,1.,p.face.max())),.006)
		if p.lift:at.y+=.133
		if p.glide>0.:
			var s=smoothstep(0.,1.,1.-p.glide/.38)
			at+=Vector3((p.from-j)*.8*(1.-s),.29*sin(PI*s),(.39 if j>p.from else -.39)*sin(PI*s))
		saucer.visible=p.lift
		saucer.position=at-Vector3.UP*.019
		if active and j==side:at.y+=.065
		var amount=0.
		var shrink=1.
		if scene in ["share","eat","done"] and j!=1:
			var v=smoothstep(.13,.93,time) if scene=="share" else 1.
			var he=j==0
			var mouth=crew.palm(3 if he else 9)
			at=at.lerp(mouth,v)+Vector3.UP*.26*sin(PI*v)
			shrink=lerp(1.,.55,v)
			obj.rotation=Vector3(PI*p.down+PI,(PI if p.down==1 else 0.)*v,0.)
			if scene=="eat":
				var stamp=time-(.30 if he else 0.)
				amount=smoothstep(1.,1.24,stamp)
				shrink*=1.-smoothstep(2.98,3.22,stamp)
			if scene=="done":shrink=0.
		elif j==1 and scene in ["share","eat","done"]:
			at.y-=.01
		obj.position=at
		obj.scale=Vector3.ONE*maxf(.001,shrink)
		obj.visible=obj.visible and shrink>.001
		obj.bite(amount)
		if cooking:
			var state=2 if Meal.cooked_enough(p) else int(p.face[p.down]>=Meal.READY)
			if last[p.id]!=state and state>0 and not p.lift:
				h.game.sounds.play("plucked",-23.,[.88,1.11,1.32][j]*(1.27 if state==2 else 1.))
			last[p.id]=state
	if cooking:
		click-=dt
		if click<=0.:
			click=.20+.11*sin(8.7*age)
			h.game.sounds.play("crackle",-30.,1.04+.20*cos(age*6.25))
