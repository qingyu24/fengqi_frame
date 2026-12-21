extends RefCounted

const FACES=[0,1,6,3,5,11,4,7,8,9,10,2]
const ATLAS=[preload("res://people1.png"),preload("res://people2.png")]
const Notes=preload("res://shared_notes.gd")
const INK=Color("133e36")
const CREAM=Color("fff2cf")
const FIRST=60
const Duty=preload("res://duty_board.gd")
var rows=[]
var lift=0.
var swing=0.

const TOGGLE=65
const NEXT=66
var toggle=Rect2()
var next=Rect2()
var expanded=false
var page=0
var nearby=[]
var anchor=Vector2.ZERO
var district=""
var order=[]
var per_page=3

func _fold():
	expanded=false
	page=0
	order.clear()

func _key(b,p):
	if p.target=="contact":return "find/"+p.door.room+"/"+str(p.resident)
	return b.hand_token(p,false)

func _over(b,r):
	return r.intersects(b.clear_sight) or r.intersects(b.partner_sight) or r.intersects(b.rain.tab(b)) or r.intersects(b.pup.hot)

func _layout(b,list):
	var here=b.xz(b.game.hero.position)
	if district!=b.active or here.distance_to(anchor)>.66:_fold()
	district=b.active
	var pos=Vector2(948,578)+b.game.thumb_reach()
	var box=Rect2(pos,Vector2(301,84))
	if _over(b,box) or list.is_empty():
		_fold()
		return
	# Preserve the order in which people appeared while the menu is open.
	# Releases are also checked against the original target by the journal.
	if list.size()==1:
		_fold()
		rows.append([box,list[0][1]])
		b.street.occupied.append(box.grow(8))
		return
	if not expanded:
		for pair in list:nearby.append(pair[1])
	else:
		var entries={}
		for pair in list:
			var p=pair[1]
			entries[_key(b,p)]=p
		for k in order:
			if entries.has(k):
				nearby.append(entries[k])
				entries.erase(k)
		for k in entries:nearby.append(entries[k])
	if nearby.size()<2:
		_fold()
		if nearby.size()==1:
			rows.append([box,nearby[0]])
			b.street.occupied.append(box.grow(8))
		return
	per_page=0
	for j in 3:
		var r=Rect2(pos-Vector2(0,95*(j+1)),box.size)
		if _over(b,r):break
		per_page+=1
	if per_page==0:
		_fold()
		rows.append([box,nearby[0]])
		b.street.occupied.append(box.grow(8))
		return
	toggle=box
	b.street.occupied.append(box.grow(8))
	if not expanded:
		anchor=here
		return
	order.clear()
	for p in nearby:order.append(_key(b,p))
	if page*per_page>=nearby.size():page=0
	if nearby.size()>per_page:
		toggle.size.x=179
		next=Rect2(pos+Vector2(187,0),Vector2(114,84))
	for j in per_page:
		var index=page*per_page+j
		if index>=nearby.size():break
		var r=Rect2(pos-Vector2(0,95*(j+1)),box.size)
		rows.append([r,nearby[index]])
		b.street.occupied.append(r.grow(8))

func _bar(b,u):
	var x=toggle.position.x
	var y=toggle.position.y+(3 if u.down==TOGGLE else 0)
	var w=toggle.size.x
	u.pill(x,y+4,w,84,Color("16312970"),30)
	u.pill(x,y,w,84,Color("236454") if expanded else Color("143e36f7"),30,CREAM)
	if not expanded:
		# Keep a face or a place in view, even while the list is folded.
		var people=[]
		for p in nearby:
			if p.has("resident"):people.append(p.resident)
		if not people.is_empty():
			portrait(u,people[0],Vector2(x+43,y+42))
			var first=nearby[0]
			if first.has("resident") and first.target!="contact" and Notes.verb(b.game,first.resident)!="交谈":
				u.dot(x+81,y+42,21,b.GOLD)
				u.text(x+81,y+51,"!",26,INK,true)
			elif people.size()>1:portrait(u,people[1],Vector2(x+78,y+42))
		else:
			for dx in [-1,1]:
				for dy in [-1,1]:u.pill(x+35+dx*10,y+34+dy*10,16,16,b.GOLD,5)
		u.text(x+161,y+50,"附近",25,CREAM,true)
		u.pill(x+199,y+17,50,50,b.GOLD,20)
		u.text(x+224,y+50,str(nearby.size()),22,INK,true)
	else:
		u.text(x+w*.42,y+50,"收起",24,CREAM,true)
	var d=-1 if expanded else 1
	var cx=x+w-31
	u.stroke(cx-10,y+42+5*d,cx,y+42-5*d,4,CREAM)
	u.stroke(cx,y+42-5*d,cx+10,y+42+5*d,4,CREAM)
	if next.has_area():
		u.pill(x+187,y,114,84,b.GOLD,28,CREAM)
		u.text(x+244,y+36,"翻页",21,INK,true)
		u.text(x+244,y+62,"%d / %d"%[page+1,ceili(float(nearby.size())/per_page)],18,INK,true)

func reset():
	rows.clear()
	nearby.clear()
	toggle=Rect2()
	next=Rect2()

func enabled(b):
	return not b.game.locked and not b.game.photo and not b.on_way() and not b.guiding() and not b.game.tour and b.game.task==null and not b.ducks.focused() and not b.ducks.immersed()

func angle(b,dt):
	# Ease sideways once stopped, only when a nearby person
	# would cover the farmer along the line of sight.
	var g=b.game
	var amount=0.
	var side=0.
	if enabled(b) and not g.overview and not g.mouse_farming and b.active!="A" and g.touches.is_empty():
		var right=Vector2(cos(g.angle),-sin(g.angle))
		var here=b.xz(g.hero.position)
		for n in b.residents.near:
			if n.id==b.residents.housed or not n.actor.visible:continue
			var d=n.at-here
			var reach=1.-smoothstep(1.35,2.05,d.length())
			var projection=right.dot(d)
			var weight=reach*(1.-smoothstep(.24,1.05,absf(projection)))
			if weight>amount:
				amount=weight
				var depth=d.dot(Vector2(-right.y,right.x))
				if absf(projection)<.28 and absf(swing)>.05:side=signf(swing)
				else:side=1. if projection*depth<=0. else -1.
	elif not g.touches.is_empty():return lift
	swing=lerpf(swing,side*amount,1.-exp(-dt*4.5))
	lift=lerpf(lift,amount,1.-exp(-dt*5.))
	return lift

func valid(b,p):
	if not enabled(b) or p.is_empty():return false
	if p.has("resident"):
		var n=b.residents.all[p.resident]
		return n.actor.visible and b.resident_near(p.resident) and is_same(n.p,p)
	return p.zone==b.active and b.at_point(p) and not b.hidden_sample(p)

func _door(b):
	if b.active=="A" or b.game.locked or b.game.photo or b.game.overview or b.on_way() or b.game.tour or b.cast_rect.has_area() or b.ducks.focused() or b.ducks.immersed():return {}
	if b.guiding():
		if not b.trail.arrived:return {}
		return b.trail.focus if b.trail.focus.target=="door" else {}
	# Match the reach of the actual door action, including the last few
	# centimetres where the adjacent mailbox can have priority.
	for p in b.doors:
		if p.zone==b.active and b.at_point(p):return p
	return {}

func _offer_contact(b,door):
	if door==null or door.is_empty() or not b.at_point(door) or rows.size()>=3:return
	var i=Duty.contact(b,door)
	if i<0:return
	var rect=Rect2(Vector2(948,578-95*rows.size())+b.game.thumb_reach(),Vector2(301,84))
	if rect.intersects(b.clear_sight) or rect.intersects(b.partner_sight) or rect.intersects(b.rain.tab(b)) or rect.intersects(b.pup.hot):return
	for row in rows:
		if rect.intersects(row[0]):return
	rows.append([rect,{"target":"contact","resident":i,"title":b.game.book.D.PEOPLE[i][0],"door":door}])
	b.street.occupied.append(rect.grow(8))

func prepare(b,u,main):
	if b.guiding():
		_fold()
		_offer_contact(b,_door(b))
		return
	if not enabled(b) or main.is_empty() or b.cast_rect.has_area():
		_fold()
		return
	var home=b.active=="A"
	var list=[]
	var here=b.xz(b.game.hero.position)
	for n in b.residents.near:
		if n.id==main.get("resident",-1) or not valid(b,n.p):continue
		var rank=n.at.distance_squared_to(here)
		if not home:
			match Notes.verb(b.game,n.id):
				"送面包":rank-=8.
				"交菜":rank-=4.
		list.append([rank,n.p])
	if not home:
		for door in b.doors:
			if not is_same(door,main) and valid(b,door):list.append([4.,door])
		if b.parts.has(b.active):
			for p in b.parts[b.active].points:
				if is_same(p,main) or p.has("resident") or p.target not in ["site","shop","story","drawer","board"]:continue
				if not p.has("zone"):p.zone=b.active
				if valid(b,p):list.append([5.+here.distance_squared_to(b.world_point(p)),p])
	list.sort_custom(func(a,c):return a[0]<c[0])
	if not home:
		var door=_door(b)
		if not door.is_empty():
			var i=Duty.contact(b,door)
			if i>=0:list.append([9.,{"target":"contact","resident":i,"title":b.game.book.D.PEOPLE[i][0],"door":door}])
		_layout(b,list)
		return
	_fold()
	var x=948 if u.simple() else 906
	for item in list:
		if rows.size()>=3:break
		var rect=Rect2(x,535-95*rows.size(),301,84)
		if _over(b,rect):break
		rows.append([rect,item[1]])
		b.street.occupied.append(rect.grow(8))

func hit(point):
	if toggle.has_point(point):return TOGGLE
	if next.has_point(point):return NEXT
	for j in rows.size():
		if rows[j][0].has_point(point):return FIRST+j
	return -1

func token(b,id):
	if id==TOGGLE or id==NEXT:
		if not toggle.has_area() or not enabled(b) or b.active!=district:return ""
		if id==NEXT and not next.has_area():return ""
		return district+"/"+str(id)+"/"+str(expanded)+"/"+str(page)
	var j=id-FIRST
	if j<0 or j>=rows.size():return ""
	var p=rows[j][1]
	if p.target=="contact":
		var door=_door(b)
		if door==null or not is_same(p.door,door) or not b.at_point(door) or Duty.contact(b,door)!=p.resident:return ""
		return "contact/"+p.door.room+"/"+str(p.resident)
	return b.hand_token(p,false) if valid(b,p) else ""

func use(b,id):
	var key=token(b,id)
	if key=="" or key!=b.game.journal.held_target:return
	if id==TOGGLE:
		if expanded:_fold()
		else:
			expanded=true
			anchor=b.xz(b.game.hero.position)
			for p in nearby:order.append(_key(b,p))
		return
	if id==NEXT:
		page=(page+1)%ceili(float(nearby.size())/per_page)
		return
	var p=rows[id-FIRST][1]
	_fold()
	reset()
	if p.target=="contact":b.mark_resident(p.resident)
	else:b._touch_point(p)

func portrait(u,i,at):
	var slot=FACES[i]
	var sheet=ATLAS[int(slot/6)]
	var size=sheet.get_size()/Vector2(3,2)
	var mid=(Vector2(slot%3,int(slot/3)%2)+Vector2(.5,.35))*size
	var points=PackedVector2Array()
	var uv=PackedVector2Array()
	for k in 32:
		var dir=Vector2.from_angle(k*TAU/32.)
		points.append(at+31.*dir)
		uv.append((mid+dir*size*.318)/sheet.get_size())
	u.dot(at.x,at.y,34,CREAM)
	u.draw_polygon(points,PackedColorArray([Color.WHITE]),uv,sheet)

func paint(b,u):
	if toggle.has_area():_bar(b,u)
	for j in rows.size():
		var p=rows[j][1]
		var r=rows[j][0]
		var hot=u.down==FIRST+j and u.held_target==token(b,FIRST+j)
		var x=r.position.x
		var y=r.position.y+(3 if hot else 0)
		var resident=p.has("resident")
		var verb="进屋" if p.target=="door" else ("买卖" if p.target=="shop" else "查看")
		var title=p.title.get_slice(" · ",0)
		var detail=""
		u.pill(x,y+4,301,84,Color("16312970"),31)
		u.pill(x,y,301,84,Color("236454") if hot else Color("143e36f7"),31,CREAM)
		if resident:
			var i=p.resident
			verb=Notes.verb(b.game,i)
			portrait(u,i,Vector2(x+43,y+42))
			detail=b.resident_action(i)
			if verb=="送面包":detail="何满的纸包"
			elif verb=="交菜":detail="菜篮已备好"
			if p.target=="contact":
				verb="找人"
				detail=Duty.place(b,i)
		else:
			u.dot(x+43,y+42,31,CREAM)
			if p.target=="door":
				detail=Duty.status(b,p.room)
				for sign in [-1,1]:u.stroke(x+43,y+25,x+43+sign*18,y+40,5,INK)
				u.pill(x+30,y+39,26,20,INK,4)
				u.pill(x+39,y+45,8,14,CREAM,2)
			elif p.target=="site" and b.active=="B":
				u.dot(x+43,y+42,21,Color("bb5a31"))
				u.pill(x+21,y+40,44,21,Color("bb5a31"),5)
				u.dot(x+43,y+44,14,INK)
				u.pill(x+29,y+42,28,14,INK,2)
				for i in 3:
					u.dot(x+34+i*9,y+49-5*(i%2),5,Color("ffb929"))
					u.dot(x+34+i*9,y+51-4*(i%2),3,Color("fff27b"))
			else:
				u.pill(x+26,y+27,34,29,INK,5)
				for i in 3:u.stroke(x+33,y+34+i*7,x+53-i*3,y+34+i*7,2,CREAM)
		var px=23
		while px>14 and u.font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>127:px-=1
		u.text(x+86,y+(36 if detail else 50),title,px,CREAM,false)
		if detail:
			if detail.length()>7:detail=detail.left(6)+"…"
			u.text(x+86,y+63,detail,19,Color("b4e7cd"),false,0)
		u.pill(x+218,y+15,72,54,b.GOLD,22)
		u.text(x+254,y+49,verb,20 if verb.length()==2 else 17,INK)
