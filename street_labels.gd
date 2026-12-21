extends RefCounted

# Place names after collecting the entire street. A name can yield its
# space to another sign without losing the real object's tap target.
var offers=[]
var occupied:Array[Rect2]=[]
var people=[]
var props=[]
var held=null
const STAGE=Rect2(21,108,1238,578)
# Keep a cancelled sign press consumed until release. A negative down
# would let the same touch go through to the ground on mobile.
const CANCELLED=99999

func begin(b,u):
	offers.clear()
	people.clear()
	props.clear()
	occupied.clear()
	held=null
	var i=u.down-100
	if i>=0:
		if i<b.signs.size():held=b.signs[i]
		else:u.down=CANCELLED

# A clue's interaction point sits on the walkable path. Reserve the
# visible model too so a villager's name can't cover the boots or crab.
func _prop(b,action,point,size):
	var cam=b.game.cam
	if cam.is_position_behind(point):return
	var pos=cam.label_at(point)
	var r=Rect2(pos-size*.5,size).intersection(STAGE)
	if r.has_area():
		occupied.append(r)
		props.append([r,action])

func offer(b,where,title,action,color):
	var route=action is String
	var d=2.5 if route else b.world_point(action).distance_to(b.xz(b.game.hero.position))
	var pin=b.guiding() and not route and action==b.trail.focus
	var clue=not route and action.target in ["boots","shells","loaves"] and d<=2.6
	if not route and action.target=="boots":
		var base=b.shells.T.BOOTS
		_prop(b,action,base+Vector3.UP*.35,Vector2(94,74))
		where=b.game.cam.label_at(base+Vector3.UP*.8)-Vector2(0,40)
	elif not route and action.target=="shells":
		if b.shells.shell and b.shells.shell.is_visible_in_tree():
			_prop(b,action,b.shells.shell.global_position+Vector3.UP*.16,Vector2(63,62))
		for crab in b.shells.on_bank:
			if crab.is_visible_in_tree():_prop(b,action,crab.global_position+Vector3.UP*.18,Vector2(63,62))
	if pin and b.trail.arrived and not action.has("resident"):return
	if b.guiding() and not (pin or clue or route) and d>2.2 and action.target not in ["wild","tea"]:return
	if not Rect2(-20,33,1320,694).has_point(where) and not (pin or clue):return
	offers.append({"where":where.round(),"title":title,"action":action,"color":color,
		"pin":pin,"clue":clue,"distance":d,"priority":(30 if pin else 20 if clue else 8 if not route and action.target=="trace" else 0)-d})

func resident(b,n):
	var cam=b.game.cam
	var p=n.actor.position
	if not n.actor.visible or cam.is_position_behind(p):return
	var feet=cam.label_at(p)
	var scale=n.actor.scale.x
	var face=cam.label_at(p+Vector3.UP*1.39*scale)
	var top=cam.label_at(p+Vector3.UP*2.24*scale)
	if top.y>=feet.y:return
	var w=clampf((feet.y-top.y)*.305,33.,68.)
	var rect=Rect2(feet.x-w,top.y,w*2.,feet.y-top.y+6.).intersection(STAGE)
	if rect.has_area():
		people.append([feet.y,Rect2(face-Vector2(44,36),Vector2(88,72)).intersection(STAGE),rect,n.p])

func reserve(signs):
	# Speech balloons and the duck family's own controls are already painted.
	for entry in signs:occupied.append(entry[0].grow(4))

func _protect(b,shore):
	occupied.append(b.clear_sight.grow(8))
	if b.partner_sight.has_area():occupied.append(b.partner_sight)
	if b.game.uses_stick():occupied.append(Rect2(0,473,261,327))
	occupied.append(b.HAND.grow(8))
	if b.cast_rect.has_area():
		occupied.append(b.cast_rect.grow(8))
		if shore.get("spot",-1)==0 and b.game.book.BAY_LIFE.wants_river(b.game):
			occupied.append(Rect2(b.cast_rect.end.x-224.,b.cast_rect.position.y-77.,224.,66.))
	var cam=b.game.cam
	for n in b.residents.near:
		if not n.actor.visible or cam.is_position_behind(n.actor.position):continue
		var center=cam.label_at(n.actor.position+Vector3.UP*1.39*n.actor.scale.x)
		occupied.append(Rect2(center-Vector2(55,61),Vector2(110,112)))
	# Keep the actual bend arrow and the destination ring legible.
	if b.guiding() and b.route.is_empty():
		var here=b.xz(b.game.hero.position)
		var goal=b.world_point(b.trail.focus)
		var point=cam.label_at(b.flat(goal)+Vector3.UP*.08)
		occupied.append(Rect2(point-Vector2(38,25),Vector2(76,50)))
		if here.distance_to(goal)>1.75:
			var dir=(cam.label_at(b.flat(b.trail.node))-cam.label_at(b.game.hero.position)).normalized()
			var reach=lerpf(1.68,3.48,maxf(-dir.y,0.))
			var next=here.move_toward(b.trail.node,reach)
			var tip=cam.label_at(b.flat(next)+Vector3.UP*.09)+dir*9.
			occupied.append(Rect2(tip-Vector2(39,39),Vector2(78,78)))

func _space(anchor,w,essential,beside=false):
	var base=Vector2(clampf(anchor.x,29+w*.5,1251-w*.5),clampf(anchor.y,138.,647.)).round()
	var dx=w*.5+32.
	var offsets=[Vector2.ZERO,Vector2(0,-41)]
	if essential:
		var side=1 if base.x>=640. else -1
		for d in [33.,dx,dx+56.]:
			for x in [side*d,-side*d]:
				for y in [0.,-56.,39.]:offsets.append(Vector2(x,y))
		if beside:
			for d in [dx+32.,dx+52.,dx+81.]:
				for x in [side*d,-side*d]:
					for y in [78.,108.,137.]:offsets.append(Vector2(x,y))
		offsets.append_array([Vector2(0,-109),Vector2(0,74),Vector2(0,-157)])
	for offset in offsets:
		var r=Rect2((base+offset-Vector2(w*.5,22)).round(),Vector2(w,44))
		var touch=r.grow(5)
		if not STAGE.encloses(touch):continue
		var free=true
		for block in occupied:
			if touch.intersects(block):
				free=false
				break
		if free:return r
	return Rect2()


var seen_at={}
var started={}
var greetings={}
var street_day=-1

func forget(i):
	seen_at.erase(i)
	started.erase(i)
	greetings.erase(i)

const N=preload("res://shared_notes.gd")
func comment(b,i):
	if b.stoop.who==i:return b.stoop.activity()
	var now=b.game.t
	if street_day!=b.game.day:
		street_day=b.game.day
		seen_at.clear()
		started.clear()
		greetings.clear()
	var last=seen_at.get(i,-10.)
	if now-last>2. or now<last or not seen_at.has(i):
		started[i]=now
		greetings[i]=N.passing(b.game,i)
	seen_at[i]=now
	return greetings[i] if now-started[i]<3.65 and greetings[i]!="" else b.resident_action(i)

func _badge(b,u,item,primary):
	var action=item.action
	var person=action is Dictionary and action.has("resident")
	var title=item.title
	var work=action is Dictionary and action.target=="trace"
	var important=work or primary or item.clue or action is String
	if primary and person and item.distance<3. and action.resident!=b.outing.partner:
		title+="   "+comment(b,action.resident)
	var px=21 if primary else 19
	var width=u.font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+34
	var r=_space(item.where,width,important,person and title==item.title)
	if not r.has_area() and title!=item.title:
		title=item.title
		width=u.font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+34
		r=_space(item.where,width,true,true)
	var below=false
	if not r.has_area() and primary and person:
		# A child can stand in the narrow gap between adult silhouettes.
		# Put their short name at their feet instead of covering a face.
		var foot=b.game.cam.label_at(action.npc.position).round()
		r=_space(Vector2(foot.x,maxf(foot.y+68,b.clear_sight.end.y+37)),width,false)
		if r.position.y<foot.y+5:return false
		below=true
	if not r.has_area():return false
	var center=r.get_center()
	var left=r.position.x
	var top=r.position.y
	var light=work or primary or item.clue
	var ink=Color("133e36")
	var paper=b.MINT if work else b.GOLD if item.clue else u.OAT
	var bg=paper if light else Color("123b34d9")
	var fg=ink if light else item.color
	u.pill(left,top+3,width,44,Color("41270f38"),22)
	if person or item.clue or light:
		var tip=Vector2(clampf(item.where.x,left+18,r.end.x-18),r.end.y-3)
		var tail=Vector2(clampf(item.where.x-tip.x,-7,7),11)
		if below:
			tip=Vector2(center.x,top+3)
			tail=Vector2(0,-11)
		elif absf(item.where.x-center.x)>width*.5:
			var side=signf(item.where.x-center.x)
			tip=center+Vector2((width*.5-3)*side,0)
			tail=Vector2(12*side,clampf(item.where.y-center.y+21,-6,6))
		var edge=Vector2(0,8) if absf(tail.x)>10. else Vector2(8,0)
		u.draw_colored_polygon(PackedVector2Array([tip-edge,tip+edge,tip+tail]),bg)
	u.pill(left,top,width,44,bg,22)
	u.text(center.x,center.y+7,title,px,fg,true,0)
	occupied.append(r.grow(8))
	b.signs.append([r.grow(5),action])
	return true

# Keep the same action through redraws so a held touch survives reordering.
var work_points={}
func _works(b):
	if not b.parts.has(b.active) or b.guiding() or b.on_way() or b.ducks.focused():return
	var town=b.parts[b.active]
	var cam=b.game.cam
	for id in town.traces:
		var model=town.traces[id]
		if not model.is_visible_in_tree():continue
		if not work_points.has(id):work_points[id]=town.work_pin(id)
		var p=work_points[id]
		if b.world_point(p).distance_to(b.xz(b.game.hero.position))>3.1:continue
		var center=model.to_global(Vector3.UP*town.KEEPS[id][3])
		if cam.is_position_behind(center):continue
		var screen=cam.label_at(center)
		if not STAGE.has_point(screen):continue
		_prop(b,p,center,Vector2(66,60))
		var near=b.at_point(p)
		offer(b,screen-Vector2(0,72),("细看  " if near else "标记  ")+p.title,p,b.MINT)

func paint(b,u,quick,shore):
	_works(b)
	_protect(b,shore)
	var objects=b.signs.duplicate()
	b.signs.clear()
	for item in offers:
		if is_same(item.action,quick) and not b.guiding():item.priority+=10
	offers.sort_custom(func(a,c):return a.priority>c.priority)
	var maximum=2 if b.guiding() or b.ducks.focused() else 3 if u.simple() else 6
	for item in offers:
		if b.signs.size()>=maximum:break
		if u.simple() and not item.pin and item.distance>3.25 and item.action is Dictionary and item.action.target=="boots":continue
		_badge(b,u,item,item.pin or (not b.guiding() and is_same(item.action,quick)))
	# A head is a more precise target than the silhouette behind it.
	people.sort_custom(func(a,c):return a[0]>c[0])
	for p in people:
		if p[1].has_area():b.signs.append([p[1],p[3]])
	b.signs.append_array(props)
	for p in people:b.signs.append([p[2],p[3]])
	b.signs.append_array(objects)
	# A moving neighbour can change label order during a press.
	if held!=null:
		var best=INF
		u.down=CANCELLED
		for i in b.signs.size():
			if not is_same(b.signs[i][1],held[1]):continue
			var dist=b.signs[i][0].get_center().distance_squared_to(held[0].get_center())
			if dist<best:
				best=dist
				u.down=100+i

func toolbar(b,u):
	if u.simple():
		u.compact_bar()
		return
	var g=b.game
	var weather="雨" if g.day%5==4 else "晴"
	var season=["春","夏","秋","冬"][int((g.day-1)/14)%4]
	u.pill(24,27,263,66,u.SMOKE if u.down!=11 else Color("226b5d"),23)
	u.text(96,68,b.name_of(b.active),23,u.OAT,true,0)
	u.stroke(165,46,165,74,1.5,Color("faf0be55"))
	u.draw_set_transform(Vector2(195,60),0.)
	u.book()
	u.draw_set_transform(Vector2.ZERO)
	u.text(243,68,"手账",21,u.OAT,true,0)
	u.pill(299,27,161,66,u.SMOKE,23)
	u.draw_set_transform(Vector2(331,48),0.,Vector2.ONE*.63)
	if weather=="雨":
		u.dot(-10,-3,10,Color("bddeed"))
		u.dot(3,-9,13,Color("bddeed"))
		u.dot(13,-3,9,Color("bddeed"))
		for j in range(-1,2):u.stroke(j*10+2,12,j*10-1,18,3,Color("a2ddeb"))
	elif g.clock>=18.:
		u.dot(0,0,18,u.BRASS)
		u.dot(7,-6,14,Color("22433d"))
		u.dot(14,-12,2.6,u.OAT)
	else:u.sun_icon()
	u.draw_set_transform(Vector2.ZERO)
	u.text(393,58,"%02d:%02d"%[int(g.clock),int(g.clock*60)%60],27,u.OAT,true,0)
	u.text(379,82,"%s  第 %d 天  ·  %s"%[season,g.day,weather],17 if g.day<100 else 15,Color("e1e8d1"),true,0)
	u.pill(b.MAP.position.x,b.MAP.position.y,338,66,u.SMOKE,23)
	if u.down in [8,31]:
		var r=b.MAP if u.down==8 else b.HOME
		u.pill(r.position.x+5,31,r.size.x-10,56,Color("fff9e926"),19)
	u.stroke(1071,44,1071,72,1.6,Color("faf0be55"))
	u.draw_set_transform(Vector2(945,59),0.)
	u.quick_icon(8)
	u.draw_set_transform(Vector2.ZERO)
	u.text(1010,67,"全域地图",21,u.OAT,true,0)
	u.stroke(1100,57,1113,46,2.7,u.BRASS)
	u.stroke(1113,46,1126,57,2.7,u.BRASS)
	u.draw_polyline(PackedVector2Array([Vector2(1103,55),Vector2(1103,70),Vector2(1110,70),Vector2(1110,61),Vector2(1116,61),Vector2(1116,70),Vector2(1123,70),Vector2(1123,55)]),u.BRASS,2.4,true)
	u.text(1186,67,"标记家门",21,u.OAT,true,0)

# Keep the hand verb separate from the object name. The same thumb target
# changes from a pin to a conversation or an action when within reach.
func hand(b,u,quick):
	var arrived=b.guiding() and b.trail.arrived
	var p=b.trail.focus if arrived else quick
	var ready=arrived or b.at_point(p)
	var verb="标记"
	if arrived:verb=b.trail.action(b.game)
	elif ready:
		if p.has("resident"):verb=N.verb(b.game,p.resident)
		elif p.target.begins_with("get:"):verb="采集"
		else:verb={"rain":"听雨","lunch":"坐下","door":"进屋","loaves":"看看","bloom":"采集","boots":"看看","shells":"看潮","fish":"抛竿","wild":"读信","shop":"买卖","nightboat":"登船"}.get(p.target,"互动")
	var title=b.trail.caption() if arrived else p.title.get_slice(" · ",0)
	var y=674+(4 if u.down==32 else 0)
	var fill=b.GOLD if ready else b.PAPER
	var ink=Color("163d37")
	u.pill(948,679,301,89,Color("18343166"),32)
	u.pill(948,y,301,89,fill,32,u.OAT)
	if ready and p.has("resident"):
		b.choice.portrait(u,p.resident,Vector2(993,y+44))
		var task=b.resident_action(p.resident)
		if verb=="送面包":task="何满托你捎的"
		elif verb=="交菜":task="菜篮已备好"
		if task.length()>7:task=task.left(6)+"…"
		u.text(1035,y+39,title,23,ink,false)
		u.text(1035,y+66,task,17,ink,false,0)
		u.pill(1166,y+17,73,55,ink,22)
		u.text(1202,y+51,verb,19 if verb.length()<=2 else 17,fill,true,0)
		return
	u.pill(963,y+14,93,61,ink,23)
	u.text(1009,y+53,verb,22 if verb.length()<4 else 18,fill,true,0)
	if p.target=="door":
		var note=preload("res://duty_board.gd").status(b,p.room)
		if note!="":
			u.text(1148,y+38,title,23,ink,true,0)
			u.text(1148,y+65,note.left(8),17,ink,true,0)
			return
	var px=25
	while px>15 and u.font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>165:px-=1
	u.text(1148,y+44+px*.36,title,px,ink)
