extends RefCounted
# Meadow stops are optional. Each comes back a little farther down its own
# stretch of path on a new day, even when the old save has no trail data.
const STARTS=[Vector2(14.2,14.5),Vector2(34.8,-1.25),Vector2(-8.3,12.),Vector2(38.2,5.8),Vector2(11.3,-24.),Vector2(33.8,-12.),Vector2(12.,24.)]
const ITEMS=["berry","herb","fiber"]
const CAPTIONS=["野草莓","香草","灯芯草"]
const BLEND=preload("res://cave_shapes.gd")
const ROOMS=preload("res://cave_room.gd")
var patches=[]
var world
var palette
var rest=0.
var watching=-1
var anchor=Vector2.INF
var bird
var feet
var duck
var head
var elapsed=0.

func populate(b):
	var g=b.game
	if is_instance_valid(world):
		world.hide()
		world.queue_free()
	patches.clear()
	watching=-1
	rest=0.
	elapsed=0.
	bird=null
	world=g.group(g)
	world.name="Roadside"
	if not palette:palette=ROOMS.new(g.compact)
	var season=int((g.day-1)/14)%4
	for i in STARTS.size():
		var t=(g.day*11+i*37)%17
		var side=1 if (t+i)%2==0 else -1
		var delta=Vector2(1.19*side,(t-8)*.213) if i in [0,3,5] else Vector2((t-8)*.218,1.24*side)
		var center=STARTS[i]+delta
		for n in 38:
			var pt=center+Vector2.from_angle(n*2.4)*sqrt(n)*.245
			if b.area_at(pt)!="" or not b.can_walk(pt) or b.COUNTRY._shore(pt)<1.25:continue
			if b.nearest_cell(pt)!=Vector2i((pt/b.STEP).round()):continue
			var kind=(g.day+i*2+season)%3
			var pos=b.flat(pt)
			var p={"target":"bloom","title":CAPTIONS[kind],"zone":"","pos":pos,"plant":i,"day":g.day}
			var node=g.group(world,pos-Vector3.UP*.066)
			var patch={"point":p,"id":ITEMS[kind],"model":node,"petals":[]}
			_leafy(g,patch,kind,i)
			node.visible=fresh(b,p)
			patches.append(patch)
			break
	if g.story.mine.has("duck"):_adopt(g)
	
func fresh(b,p):
	var d=b.game.story.get("meadow",{})
	return int(p.day)==b.game.day and (int(d.get("day",-1))!=b.game.day or not d.get("picked",{}).has(str(p.plant)))

func _leafy(g,r,k,index):
	var stem=BLEND.new(g.compact)
	var fruit=BLEND.new(g.compact)
	var base=r.model
	for i in 10:
		var a=i*2.4+index
		var out=Vector3(sin(a),0,cos(a))
		var foot=out*(.12+.08*(i%4))
		var leaf=foot+Vector3.UP*.136
		stem.pod(leaf,Vector3(.118,.034,.242),["408852","8abd43","68ae31"][i%3],Vector3(-.45,a,.22),7)
		if i%2==0:continue
		var tip=foot+Vector3.UP*(.33+.046*(i%4))
		stem.tube(foot,tip,.017,"6c902a",.6,5)
		if k==0:
			fruit.pod(tip,Vector3(.118,.142,.12),"ee4032",Vector3(.25,a,0),9)
			for l in 5:
				var angle=l*1.257
				fruit.pod(tip+Vector3(.055*sin(angle),.109,.055*cos(angle)),Vector3(.038,.019,.068),"669929",Vector3(.32,angle,0),6)
				fruit.pod(tip+Vector3(.111*sin(angle),-.014,.111*cos(angle)),Vector3(.011,.019,.011),"fff3bf",Vector3.ZERO,6)
		elif k==1:
			for j in 5:
				var u=j*1.257
				fruit.pod(tip+Vector3(sin(u)*.082,0,cos(u)*.082),Vector3(.059,.039,.101),"fff9dc" if i%3 else "ffad47",Vector3(-.27,u,0),7)
			fruit.pod(tip+Vector3.UP*.025,Vector3(.061,.054,.061),"ffb219")
		else:
			stem.tube(tip,tip+Vector3.UP*.29,.019,"8b9c49",.68,6)
			fruit.pod(tip+Vector3.UP*.32,Vector3(.061,.187,.061),"ffdb79",Vector3(.31,a,.06),7)
	stem.bake(base,palette.matte)
	r.berries=fruit.bake(base,palette.matte)
	r.fly=g.group(base)
	for s in [-1,1]:
		var wing=BLEND.new(g.compact)
		var ink=["ffcd3f","78dbff","ff9e80"][k]
		wing.pod(Vector3(.115*s,0,.058),Vector3(.135,.024,.106),"563727")
		wing.pod(Vector3(.088*s,.012,.061),Vector3(.107,.018,.092),ink)
		wing.pod(Vector3(.109*s,0,-.078),Vector3(.08,.02,.083),ink)
		wing.pod(Vector3(.19*s,.017,.087),Vector3(.025,.016,.023),"fffdf0")
		r.petals.append(wing.bake(r.fly,palette.neon,false))

func near(b):
	if b.active!="":return {}
	for patch in patches:
		if b.at_point(patch.point):return patch.point
	return {}

func advance(b,dt):
	var g=b.game
	var at=b.xz(g.hero.position)
	var next=-1
	elapsed+=dt
	for patch in patches:
		var p=patch.point
		var d=at.distance_squared_to(b.xz(p.pos))
		if d>220.:
			patch.model.visible=false
			continue
		var live=fresh(b,p)
		patch.model.visible=true
		patch.berries.visible=live
		patch.fly.visible=live
		if not live:continue
		if d<2.62 and b.active=="":next=p.plant
		var still=smoothstep(.04,.97,rest) if p.plant==watching else 0.
		var a=elapsed*2.1+p.plant*1.6
		var radius=lerpf(.51,.042,still)
		patch.fly.position=Vector3(sin(a)*radius,lerpf(1.18+.18*sin(a*1.6),.69,still),cos(a)*radius)
		patch.fly.rotation.y=a*.8
		var angle=.44+sin(a*9.)*.83*(1.-.66*still)
		patch.petals[0].rotation.z=-angle
		patch.petals[1].rotation.z=angle
	if next!=watching or anchor.distance_to(at)>.13:
		anchor=at
		rest=0.
		watching=next
	elif next!=-1:
		if rest<.97 and rest+dt>=.97:g.sounds.play("seed",-19.,1.36)
		rest+=dt
	if g.story.mine.has("duck"):
		if not bird:_adopt(g)
		_flock(g,dt)

func paint(b,u):
	for r in patches:
		var p=r.point
		if not r.model.visible or not fresh(b,p) or p.pos.distance_to(b.game.hero.position)>4.:continue
		var a=b.game.cam.label_at(p.pos+Vector3.UP*.37)
		if not Rect2(185,167,930,403).has_point(a):continue
		if b.at_point(p):
			var title=p.title+"  × 2" if rest>=.97 else "停步等蝶落   ·   "+p.title
			b.label(u,a+Vector2(0,-93),title,p,b.GOLD if rest>=.97 else b.PAPER)
		b.signs.append([Rect2(a-Vector2(41,46),Vector2(82,91)),p])

func gather(b,p):
	if not b.at_point(p):return
	var g=b.game
	for r in patches:
		if r.point!=p:continue
		var before=g.market_snapshot()
		var record=g.story.get("meadow",{})
		if int(record.get("day",-1))!=g.day:record={"day":g.day,"picked":{}}
		var amount=2 if watching==p.plant and rest>=.97 else 1
		record.picked[str(p.plant)]=amount
		g.story.meadow=record
		g.change_item(r.id,amount)
		if not g.save_game():
			g.market_restore(before)
			g.say("没能存下，花还在原地。")
			return
		r.berries.hide()
		r.fly.hide()
		g.sounds.play("seed")
		g.say(p.title+" × "+str(amount)+("    蝶翅下还藏着一份。" if amount==2 else "    下次等蝴蝶落下再采。"))
		return

func _adopt(g):
	bird=g.group(world,Vector3(4.35,.025,2.4))
	bird.name="Apricot"
	feet=g.group(bird)
	duck=load("res://echo_duck_mesh.gd").new()
	duck._bird(feet,{"lite":g.compact,"room":palette})
	head=duck.neck
	feet.scale=Vector3.ONE*.54

func _flock(g,dt,watch=-1):
	bird.visible=g.hero.position.distance_squared_to(bird.position)<195.
	if not bird.visible:return
	var rows=g.story.get("canal",{}).get("rows",[])
	var lap=int(elapsed/6.)
	var z=float(rows[lap%rows.size()]) if not rows.is_empty() else (.67 if lap%2 else 3.67)
	if watch>=0:z=float(watch)
	var goal=Vector3(4.37,.029,.37) if z==0. else Vector3(4.24,.029,z)
	var gap=goal-bird.position
	var walk=gap.length()>.07
	var gaze=gap if walk else (Vector3(-1,0,-.19 if z==0. else .42) if not rows.is_empty() else g.hero.position-bird.position)
	bird.rotation.y=lerp_angle(bird.rotation.y,atan2(gaze.x,gaze.z),minf(1.,dt*5.3))
	bird.position=bird.position.move_toward(goal,dt*(1.65 if watch>=0 else .96))
	feet.rotation.z=sin(elapsed*14.)*(.105 if walk else .015)
	feet.position.y=absf(sin(elapsed*13.))*(.056 if walk else .009)
	var drink=0. if walk else pow(maxf(0.,sin(elapsed*3.37)),3.)
	head.rotation.x=-.289+drink*.66
	head.rotation.y=.33*sin(elapsed*2.2)
	duck.eyes.scale.y=maxf(.07,1.-smoothstep(.92,1.,cos(elapsed*2.36)))
	duck.beak.rotation.x=.15*drink
	for i in 2:
		duck.foot[i].rotation.x=(1.-2*i)*.59*sin(elapsed*14.) if walk else 0.
		duck.wing[i].rotation.z=(1.-2*i)*(.08+.17*drink+.048*sin(elapsed*4.))
	head.position=Vector3(0,.916-drink*.38,.145+drink*.175)
