extends Control
## Cartography uses x/z world coordinates. The little cave chart is an inset.
var book
var chosen="A"
const PIER=preload("res://fishing_pier.gd")
const ANGLING={"C":0,"F":1,"I":2,"A":3}
var fishing=false
var shore={}
var return_to_pier=false
var labels={}
var recent=[]
var spot_cursor=-1
var shore_tip=""
var touch_id=-1
const D=preload("res://town.gd")
const FONT=preload("res://NotoFarm.ttf")
const Earth=preload("res://bay_bridges.gd")
static var map_texture
const SEA=Color("6dc3c4")
const WAVE=Color("a7e1d1")
const BLUE=Color("317c85")
const TEAL=Color("19685e")
const INK=Color("193e3b")
const CREAM=Color("fff7dc")
const IVORY=Color("fffdf1")
const SAND=Color("f7d894")
const BROWN=Color("88522c")
const RED=Color("ad3d28")
const CORAL=Color("ea5835")
const GOLD=Color("ffd362")
const PINE=Color("34745c")
const LEAF=Color("6fa643")
const LAWN=Color("afd46b")
const LIGHT=Color("d5e68d")
const WOOD=Color("b7733d")
const BRICK=Color("bd562d")
const TILE=Color("e6793c")
const LAND={
	"A":Vector2(0,0),"B":Vector2(24,-1.25),"C":Vector2(0,-24),
	"D":Vector2(0,24),"E":Vector2(24,-24),"F":Vector2(24,24),
	"G":Vector2(48,-1.25),"I":Vector2(48,24)
}
const PORTS=[Vector2(-5.5,-26.3),Vector2(53.8,-3.6)]
const ROAD=[
	[Vector2(-4.32,-1.25),Vector2(0,-1.25),Vector2(14.2,-1.25),Vector2(24,-1.25),Vector2(33.8,-1.25),Vector2(38.2,-1.25),Vector2(48,-1.25)],
	[Vector2(0,-24),Vector2(24,-24),Vector2(33.8,-24)],
	[Vector2(-9.8,24),Vector2(0,24),Vector2(14.2,24),Vector2(24,24),Vector2(38.2,24),Vector2(48,24)],
	[Vector2(-4.32,-1.25),Vector2(-4.32,5.3),Vector2(-4.32,12),Vector2(-9.8,12),Vector2(-9.8,24)],
	[Vector2(0,-7.25),Vector2(0,-1.25),Vector2(0,0)],
	[PORTS[0],Vector2(0,-24)],[Vector2(48,-1.25),PORTS[1]]
]
const BRIDGES=[
	[Vector2(14.2,-1.25),Vector2(14.2,24)],
	[Vector2(38.2,-1.25),Vector2(38.2,24)],
	[Vector2(33.8,-1.25),Vector2(33.8,-24)],
	[Vector2(0,-7.25),Vector2(0,-24)]
]
const RADII={"A":[130,77],"B":[112,74],"C":[118,71],"D":[141,66],"E":[135,66],"F":[111,66],"G":[111,77],"I":[108,68]}
const COLORS={"A":"b9d669","B":"c0d16d","C":"92c26d","D":"b8d35f","E":"b3ca6a","F":"caD578","G":"d9c075","I":"9abc79"}
const INSET=Vector2(812,192)
const KEYS=["A","B","C","D","E","F","G","H","I"]
var zones={}
var hot=""
var down=""
var start=Vector2.ZERO
var player=Vector2.ZERO
var path=PackedVector2Array()
var portal=0
var metres=0.
var quest=""
var errand={}
var step=0
var ended=false
var pulse
var time=0.
var refresh=0.

class Beacon extends Control:
	var atlas
	func _draw():
		if atlas:atlas._beacon(self)

func _ready():
	size=Vector2(1280,800)
	position=Vector2.ZERO
	mouse_filter=Control.MOUSE_FILTER_STOP
	process_mode=Node.PROCESS_MODE_ALWAYS
	step=clampi(int(book.game.story.m),0,D.MAIN.size())
	quest=book.story_zone() if step<D.MAIN.size() else ""
	if step==2 and book.parcel_person()>=0:
		var i=book.parcel_person()
		errand=book.game.bay.residents.all[i].p
		if i==book.game.bay.residents.housed:errand=book.game.bay.doors[0]
	elif step==2 and quest=="B":errand=book.game.bay.doors[3]
	elif step==6 and not book.game.story.sites.has("D"):
		errand=book.BAY_LIFE.point(book.game,book.BAY_LIFE.source(book.game))
	elif step in range(19,24):
		errand=book.COUNCIL.point(book.game,step-19)
	elif step in range(14,19):
		var g=book.game
		if not book.GARDEN.ready(g) and not (step==17 and book.GARDEN.task(g)=="correction" and book.GARDEN.data(g).has("correction")):
			errand=book.GARDEN.point(g,book.GARDEN.task(g))
	elif step in [10,11,12,13]:
		var key=book.TIDES.KEYS[step-10]
		if not book.TIDES.data(book.game).has(key):errand=book.TIDES.point(book.game,key)
	elif step in [3,4,5,7,8] and quest in book.SITES and not book.game.story.sites.has(quest):
		errand=book.game.bay._link(quest,"site")
	player=_pos()
	var history=book.game.story.get("life",{}).get("banks",[])
	if history is Array:
		for row in history:
			if row is Dictionary and typeof(row.get("x")) in [TYPE_FLOAT,TYPE_INT] and typeof(row.get("y")) in [TYPE_FLOAT,TYPE_INT]:
				recent.append(row)
	if chosen not in KEYS:chosen="A"
	_route()
	pulse=Beacon.new()
	pulse.atlas=self
	pulse.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pulse.size=size
	add_child(pulse)

func _pos():
	var p=book.game.hero.position
	return Vector2(p.x,p.z)

func _process(dt):
	if ended:return
	time+=dt
	refresh+=dt
	if refresh<.05:return
	refresh=0.
	if player.distance_to(_pos())>.08:
		player=_pos()
		_route()
		queue_redraw()
	pulse.queue_redraw()

func _xy(p):
	return Vector2(216.+p.x*12.32,384.+p.y*8.10)

func _near():
	var key="A"
	var dist=INF
	for k in LAND:
		var gap=player.distance_to(LAND[k])
		if gap<dist:
			dist=gap
			key=k
	return key

func _route():
	metres=0.
	var bay=book.game.get("bay")
	if bay!=null and bay.has_method("nearest_cell") and _live_route(bay):return
	var net=AStar2D.new()
	var nodes={}
	var nearest=INF
	var origin=Vector2.ZERO
	var ends=[]
	for row in ROAD+BRIDGES:
		var prev=null
		for p in row:
			if not nodes.has(p):
				nodes[p]=nodes.size()
				net.add_point(nodes[p],p)
			if prev!=null:
				net.connect_points(nodes[prev],nodes[p])
				var b=Geometry2D.get_closest_point_to_segment(player,prev,p)
				var gap=b.distance_to(player)
				if gap<nearest:
					nearest=gap
					origin=b
					ends=[prev,p]
			prev=p
	if not nodes.has(origin):
		nodes[origin]=nodes.size()
		net.add_point(nodes[origin],origin)
		for p in ends:net.connect_points(nodes[origin],nodes[p])
	portal=0 if player.distance_squared_to(PORTS[0])<=player.distance_squared_to(PORTS[1]) else 1
	var target=PORTS[portal] if chosen=="H" else LAND[chosen]
	path=PackedVector2Array([_xy(player)])
	if player.distance_to(target)>4.:
		for p in net.get_point_path(nodes[origin],nodes[target]):
			if path[-1].distance_to(_xy(p))>.5:path.append(_xy(p))
	elif path[-1].distance_to(_xy(target))>.5:path.append(_xy(target))

# Preview the connected world's walkable cells without starting a walk or
# changing its current target. Keep the paper-road graph for standalone use.
func _show_errand():
	return not errand.is_empty() and chosen==quest and shore.is_empty() and not fishing

func _live_route(bay):
	var start_cell=bay.nearest_cell(player)
	var goals=[Vector2(-5.532,-26.33),Vector2(53.873,-3.637)]
	if chosen!="H":
		goals=[bay.world_point(bay.doors[0]) if chosen=="A" else LAND[chosen]+Vector2(0,2.52)]
	if not shore.is_empty():goals=[shore.origin]
	elif fishing:goals=[_seat(chosen)]
	elif _show_errand():goals=[bay.world_point(errand)]
	var best=PackedVector2Array()
	for i in goals.size():
		var route=bay.grid.get_point_path(start_cell,bay.nearest_cell(goals[i]))
		if route.size()>0 and (best.is_empty() or best.size()>route.size()):
			best=route
			portal=i
	if best.is_empty():return false
	path=PackedVector2Array([_xy(player)])
	var dir=Vector2.ZERO
	for i in range(1,best.size()):
		var d=best[i]-best[i-1]
		metres+=d.length()
		var point=_xy(best[i-1])
		if dir!=d and path[-1].distance_to(point)>2.:path.append(point)
		dir=d
	var dest=_xy(best[-1])
	if path[-1].distance_to(dest)>1.:path.append(dest)
	return true

func _seat(k):
	var i=ANGLING[k]
	return LAND.get(PIER.ZONES[i],Vector2.ZERO)+PIER.SEATS[i]

func _choose(k,angling=false):
	if not k in KEYS:return
	shore={}
	shore_tip=""
	chosen=k
	fishing=angling and ANGLING.has(k)
	_route()
	queue_redraw()
	pulse.queue_redraw()

func _go(key):
	if ended or key=="":return
	if key=="bank":
		_select_water(_world(start))
		return
	if key in ["history","history_more"] and not recent.is_empty():
		spot_cursor=(spot_cursor+1)%recent.size()
		var row=recent[spot_cursor]
		_select_water(Vector2(row.x,row.y))
		return
	if not shore.is_empty():
		if key=="walk" or key=="fish":
			ended=true
			var bay=book.game.bay
			var target=shore.water
			book.close()
			bay.mark_water(target)
			return
		if key=="quick":
			# Choosing water temporarily overlays the previous destination.
			_choose(chosen,return_to_pier)
			return
	if key in KEYS:_choose(key);return
	if key.begins_with("pier:"):_choose(key.right(1),true);return
	if key=="fish" or (key=="walk" and fishing):
		if not ANGLING.has(chosen):return
		ended=true
		var bay=book.game.bay
		book.close()
		bay.mark_fishing(ANGLING[chosen])
		return
	if key in ["current","recenter"]:_choose(_near());return
	if key=="quest":_choose(quest);return
	if key=="farm":_choose("A");return
	if key.begins_with("cave"):_choose("H");return
	ended=true
	match key:
		"field":book.open_page(18)
		"night":book.open_page(19)
		"guide":book.story_mark()
		"walk":
			if _show_errand():book.story_mark()
			else:
				book.close()
				book.game.bay.mark_region(chosen)
		"quick":
			book.game.bay.unmark()
			book.close()
		"mail","read","ending":book.open_page(0)
		"people":book.open_page(3)
		"rooms":book.entrances.page(book)
		"close","close_footer":book.close()
		_:ended=false
	# A destination may remain unavailable until the related letter arrives.
	if is_inside_tree() and is_visible_in_tree():ended=false

func _world(p):
	return (p-Vector2(216,384))/Vector2(12.32,8.10)

var looking_for_fish=false

# The kitchen suggests a starting point and lets the player pick any water.
# Probe around the actual player, ignoring roofs, bridge decks and full creels.
func for_supper():
	looking_for_fish=true
	var g=book.game
	var coast=g.bay.coast
	var available=[]
	for i in 3:available.append(book.port_log.capacity(g,i)>0)
	var near=g.bay.near_water()
	if not near.is_empty() and (available[near.spot] or not true in available):
		_select_water(near.water)
		return
	for radius in [2.3,3.6,5.,7.,9.,12.,16.,21.,27.,34.,42.,52.,64.,76.]:
		for j in 32:
			var p=player+Vector2.from_angle((j+g.day)*TAU/32.)*radius
			if not Rect2(58,126,861,525).has_point(_xy(p)) or not coast.wet(p):continue
			if true in available and not available[coast.local_name(p)[0]]:continue
			_select_water(p)
			if not shore.is_empty():return
	shore_tip="点想去的水面，选好位置后再出发。"
	queue_redraw()

func _select_water(point):
	var bay=book.game.bay
	if not bay.coast.wet(point):return
	var result=bay.coast.approach(bay,player,point)
	shore_tip=""
	if result.is_empty():
		if not shore.is_empty():_choose(chosen,return_to_pier)
		shore_tip="这片水离岸太远，换一处靠近岸边的水面试试。"
	else:
		if shore.is_empty():return_to_pier=fishing
		shore=result
		fishing=false
		_route()
	queue_redraw()
	pulse.queue_redraw()

func _hit(p):
	for k in ANGLING:
		var key="pier:"+k
		if zones.has(key) and zones[key].has_point(p):return key
	for k in ["H","cave0","cave1"]:
		if zones.has(k) and zones[k].has_point(p):return k
	for k in labels:
		if labels[k].has_point(p):return k
	if Rect2(53,118,876,546).has_point(p) and book.game.bay.coast.wet(_world(p)):return "bank"
	for key in zones:
		if zones[key].has_point(p):return key
	return ""

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		touch_id=-1
		down=""
		hot=""
		queue_redraw()

func _gui_input(e):
	if ended or e.device==InputEvent.DEVICE_ID_EMULATION:return
	if touch_id>=0:return
	if e is InputEventMouseMotion:
		if down!="" and e.position.distance_to(start)>=65:down=""
		var key=_hit(e.position)
		if hot!=key:
			hot=key
			mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hot else Control.CURSOR_ARROW
			queue_redraw()
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		var key=_hit(e.position)
		if e.pressed:
			down=key
			start=e.position
		else:
			var valid=key==down and e.position.distance_to(start)<65
			down=""
			if valid:_go(key)
		if not ended:queue_redraw()

func _input(e):
	if ended or not is_visible_in_tree():return
	if e is InputEventScreenDrag and e.index==touch_id:
		get_viewport().set_input_as_handled()
		if down!="" and e.position.distance_to(start)>=48:
			down=""
			queue_redraw()
		return
	if e is InputEventScreenTouch:
		get_viewport().set_input_as_handled()
		if e.pressed and touch_id<0:
			touch_id=e.index
			hot=""
			start=e.position
			down=_hit(start)
		elif not e.pressed and e.index==touch_id:
			touch_id=-1
			var key=down
			down=""
			if not e.canceled and e.position.distance_to(start)<48 and (key=="bank" or _hit(e.position)==key):_go(key)
		if not ended:queue_redraw()
		return
	if not e is InputEventKey or not e.pressed or e.echo:return
	get_viewport().set_input_as_handled()
	var k=e.keycode
	match k:
		KEY_ESCAPE:_go("close" if shore.is_empty() else "quick")
		KEY_ENTER,KEY_KP_ENTER:_go("walk")
		KEY_SPACE:_go("walk")
		KEY_Q:_go("quest")
		KEY_HOME:_go("current")
		KEY_TAB:_choose(KEYS[(KEYS.find(chosen)+(8 if e.shift_pressed else 1))%9])
		KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN:
			var grid=["C","E","H","A","B","G","D","F","I"]
			var delta={KEY_UP:-3,KEY_DOWN:3,KEY_LEFT:-1,KEY_RIGHT:1}
			_choose(grid[(grid.find(chosen)+delta[k]+9)%9])

func _box(x,y,w,h,c,r=14,edge=Color.TRANSPARENT,line=1):
	var box=StyleBoxFlat.new()
	box.bg_color=c
	box.set_corner_radius_all(r)
	if edge.a>0:
		box.set_border_width_all(line)
		box.border_color=edge
	draw_style_box(box,Rect2(x,y,w,h))

func _txt(x,y,w,t,px,c=INK,middle=false,bold=false):
	var size_px=px
	while size_px>13 and FONT.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x>w:size_px-=1
	var a=HORIZONTAL_ALIGNMENT_CENTER if middle else HORIZONTAL_ALIGNMENT_LEFT
	var p=Vector2(x,y+size_px*.348)
	if bold:draw_string_outline(FONT,p,t,a,w,size_px,1,c)
	draw_string(FONT,p,t,a,w,size_px,c)

func _wrap(x,y,w,t,px,c,max_lines=3):
	var line=""
	var no=0
	for ch in t:
		if FONT.get_string_size(line+ch,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w and not ch in "，。、；":
			if no==max_lines-1:
				_txt(x,y,w,line.left(-1)+"…",px,c)
				return
			_txt(x,y,w,line,px,c)
			y+=px+8
			no+=1
			line=""
		line+=ch
	_txt(x,y,w,line,px,c)

func _dot(x,y,r,c):
	draw_circle(Vector2(x,y),r,c,true,-1.,true)

func _oval(x,y,rx,ry,c):
	var pts=PackedVector2Array()
	for j in 28:
		var a=TAU*j/28.
		pts.append(Vector2(x+cos(a)*rx,y+sin(a)*ry))
	draw_colored_polygon(pts,c)

func _line(x,y,xx,yy,width,c):
	draw_line(Vector2(x,y),Vector2(xx,yy),c,width,true)
	_dot(x,y,width*.48,c)
	_dot(xx,yy,width*.48,c)

func _poly(pts,c):
	var path_points=PackedVector2Array()
	for i in range(0,pts.size(),2):path_points.append(Vector2(pts[i],pts[i+1]))
	draw_colored_polygon(path_points,c)

func _btn(key,x,y,w,h,title,main=false,px=20):
	var focus=key==hot or key==down
	zones[key]=Rect2(x,y,w,h)
	var bg=TEAL if main else CREAM
	if focus:bg=INK if main else GOLD
	_box(x,y+3,w,h,Color("86571e36"),17)
	_box(x,y,w,h,bg,17,TEAL if main else Color("d9b877"),1)
	_txt(x+5,y+h*.48,w-10,title,px,CREAM if main else INK,true,true)

func _draw():
	zones.clear()
	_box(28,28,1224,756,Color("123c3b99"),32)
	_box(28,19,1224,755,Color("ffedc4"),32,IVORY,5)
	_box(33,24,1214,82,INK,28)
	draw_rect(Rect2(33,72,1214,34),INK)
	_box(48,113,889,558,SEA,24,Color("fff6dd"),3)
	_sea()
	_coasts()
	_connections()
	for key in LAND:_decorate(key)
	_route_ink()
	_names()
	_piers()
	_cave_inset()
	if not shore.is_empty():_bank_details()
	else:_details()
	_header()
	_footer()

func _sea():
	for i in 179:
		var x=74+(i*109+int(sin(i*8.4)*31)+50)%834
		var y=133+(i*183+int(cos(i*3.7)*40)+50)%512
		var col=Color("9cdbcf") if i%3 else Color("5cb1b6")
		if i%4:
			_line(x-6,y,x+6,y,2.8,col)
			if i%3==2:_line(x+9,y+4,x+14,y+4,2,col)
		else:
			for j in 3:draw_arc(Vector2(x+j*9-10,y),5,.45,2.7,8,col,2.3,true)
	for item in [[342,145],[490,640],[694,638],[784,128]]:
		_boat(item[0],item[1],.65)
	_gulls(403,129)
	_gulls(870,647)

func _compass(x,y):
	draw_arc(Vector2(x,y),28,0.,TAU,40,CREAM,2.,true)
	for i in 8:
		var v=Vector2.from_angle(TAU*i/8.)
		draw_line(Vector2(x,y)+v*21,Vector2(x,y)+v*31,IVORY,2.,true)
	_poly([x,y-36,x-9,y+10,x,y+5],RED)
	_poly([x,y-36,x+9,y+10,x,y+5],CREAM)
	_dot(x,y+2,5,TEAL)
	_txt(x-18,y-48,36,"北",17,INK,true,true)

func _gulls(x,y):
	for i in 3:
		var dx=x+i*16
		var dy=y+sin(i*2.)*6
		_line(dx-6,dy-3,dx,dy,2.2,IVORY)
		_line(dx,dy,dx+6,dy-3,2.2,IVORY)

func _boat(x,y,s):
	draw_set_transform(Vector2(x,y),0,Vector2.ONE*s)
	_oval(0,9,33,6,Color("408f91"))
	_poly([-32,0,30,0,17,12,-19,12],BROWN)
	_line(-32,0,31,0,4,TILE)
	_line(-4,-43,-4,0,3,BROWN)
	_poly([-6,-42,-6,-5,-27,-5],IVORY)
	_poly([-1,-35,21,-5,-1,-5],GOLD)
	_line(-29,13,19,13,3,IVORY)
	draw_set_transform(Vector2.ZERO)

# Bake an illustrated contour map from the same shoreline used by the outdoor world.
func _coasts():
	if map_texture==null:
		var img=Image.create(438,273,false,Image.FORMAT_RGBA8)
		var meadow=Color("bdd972")
		var forest=Color("88bf68")
		var farmland=Color("d4df86")
		for j in 273:
			for i in 438:
				var p=Vector2((58+i*2-216)/12.32,(120+j*2-384)/8.10)
				var shore=Earth._shore(p)
				var patch=.53+.22*cos(p.x*.346+p.y*.231)+.17*sin(p.y*.88)+.09*sin(p.x*1.05)
				var color=meadow.lerp(forest,clampf(patch+.15,0.,1.)) if p.y< -6 else farmland.lerp(meadow,patch)
				if shore<.52:color=SAND
				if shore<.17:color=Color("fff2bb")
				if shore<-.23:color=Color("b1e2c7")
				if shore<-.74:continue
				img.set_pixel(i,j,color)
		map_texture=ImageTexture.create_from_image(img)
	draw_texture_rect(map_texture,Rect2(58,120,876,546),false)
	for i in 210:
		var p=Vector2(-11.+fposmod(i*6.29,68.),-25.+fposmod(i*14.79,53.))
		if Earth._shore(p)<.85:continue
		var a=_xy(p)
		_line(a.x,a.y,a.x+4,a.y-1,2.3,Color("79a44e78") if i%3 else Color("fff2aeac"))
	for a in Earth.GROVES:
		var c=_xy(a)
		if c.x<85 or c.x>902 or c.y<156 or c.y>617:continue
		for j in 3:
			var x=c.x-11+j*11
			var y=c.y-.2+sin(j*4.6+a.x)*4.8
			if c.y<316:_fir(x,y,.53+j*.058)
			else:_tree(x,y,.51+j*.056,false)
	_compass(96,290)
	_gulls(526,275)
	_gulls(540,521)
	_txt(300,282,188,"白 鹭 山 道",17,Color("316447"),true,true)
	_txt(363,475,181,"蒲 公 英 原 野",17,Color("46783f"),true,true)
	_txt(260,639,145,"风  栖  湾",21,Color("296e77"),true,true)

func _connections():
	for row in ROAD+BRIDGES:
		for j in range(1,row.size()):
			var a=_xy(row[j-1])
			var b=_xy(row[j])
			_line(a.x,a.y,b.x,b.y,12,Color("c39959"))
			_line(a.x,a.y,b.x,b.y,9,Color("ffe8a8"))
	# Single timber crossing at the farm brook.
	_box(290,363,66,24,BROWN,4)
	for n in 8:_box(293+n*7.6,366,6,18,SAND if n%3 else Color("e9ae5d"),2)
	for x in [291,355]:
		for y in [364,385]:
			_dot(x,y,4.5,BROWN)
			_dot(x,y-1,2.6,GOLD)
	for i in range(5):
		_line(207,333+i*7,225,333+i*7,6,Color("7b7667"))
		_line(208,332+i*7,224,332+i*7,4,Color("e3d8b3"))

func _tree(x,y,s=1.,fruit=false):
	_oval(x+2,y+1,14*s,5*s,Color("55854788"))
	_line(x,y,x,y-12*s,4*s,BROWN)
	_dot(x,y-16*s,13*s,PINE)
	_dot(x+6*s,y-15*s,8*s,LEAF)
	_dot(x-1*s,y-21*s,10*s,LEAF)
	_dot(x-6*s,y-24*s,6*s,Color("96bf46"))
	if fruit:
		for z in [[-7,-19],[3,-25],[6,-14]]:
			_dot(x+s*z[0],y+s*z[1],3.7*s,BRICK)
			_dot(x+s*z[0],y+s*z[1]-1,3.3*s,Color("ffad21"))

func _fir(x,y,s):
	_oval(x,y,13*s,5*s,Color("4880568a"))
	_line(x,y,x,y-15*s,4*s,BROWN)
	for i in 3:
		var w=(16.-i*3)*s
		var h=y-(i*9+5)*s
		_poly([x-w,h,x,h-23*s,x+w,h],PINE.lightened(.09*i))
		_poly([x-w,h,x,h-23*s,x,h-3*s],Color("68a549").lightened(.07*i))

func _house(x,y,s,roof,shop=false):
	_oval(x+3,y,28*s,7*s,Color("7e813978"))
	_box(x-22*s,y-27*s,44*s,28*s,BROWN,3)
	_box(x-20*s,y-26*s,40*s,24*s,CREAM,2)
	_box(x+8*s,y-43*s,8*s,16*s,BROWN,1)
	_box(x+6*s,y-45*s,12*s,5*s,CREAM,2)
	_poly([x-30*s,y-22*s,x-13*s,y-41*s,x+13*s,y-41*s,x+30*s,y-22*s],roof.darkened(.27))
	_poly([x-30*s,y-25*s,x-13*s,y-44*s,x+13*s,y-44*s,x+30*s,y-25*s],roof)
	_line(x-12*s,y-44*s,x+13*s,y-44*s,3*s,roof.lightened(.43))
	_box(x-5*s,y-17*s,11*s,17*s,BROWN,4)
	for k in [-1,1]:
		_box(x+13*s*k-4*s,y-16*s,8*s,10*s,TEAL,1)
		_line(x+13*s*k,y-15*s,x+13*s*k,y-10*s,3*s,GOLD)
	if shop:
		for i in 7:_box(x-24*s+7*s*i,y-24*s,7.6*s,11*s,RED if i%2 else CREAM,3)
	else:
		_poly([x-10*s,y-26*s,x,y-39*s,x+10*s,y-26*s],CREAM)
		_dot(x,y-30*s,3*s,TEAL)

func _decorate(k):
	var p=_xy(LAND[k])
	var x=p.x
	var y=p.y
	match k:
		"A":
			_house(x+43,y-18,.95,BRICK)
			_tree(x+79,y-14,.94,true)
			for i in 3:
				_box(x-86,y-45+i*10,62,9,BROWN,4)
				for j in 5:
					_dot(x-80+j*12,y-42+i*10,3.6,LEAF)
					_dot(x-81+j*12,y-44+i*10,2.3,LIGHT)
			_tree(x-92,y+20,.91)
			_tree(x+83,y+28,.85)
		"B":
			_house(x-51,y-6,.76,TEAL)
			_house(x+45,y-8,.91,BRICK)
			_house(x-5,y-7,1.16,TILE,true)
			_tree(x-82,y+16,.81)
			_tree(x+81,y+19,.95)
		"C":
			for j in [[-22,-14,1.06],[8,-13,.86],[32,-11,1.16],[53,-6,.86],[72,-7,.67],[-90,17,.64],[72,19,.86]]:
				_fir(x+j[0],y+j[1],j[2])
			_tree(x+9,y-7,.87)
			_oval(x-43,y-4,12,5,CREAM)
			_line(x-37,y-7,x-39,y-14,4,CREAM)
			_dot(x-39,y-15,4,CREAM)
			_line(x-36,y-15,x-30,y-15,2,WOOD)
		"D":
			for j in 6:_tree(x-84+j*31,y-8-(j%2)*9,.93+(j%2)*.19,true)
			_house(x+84,y-6,.67,TEAL)
			_tree(x-80,y+27,.96,true)
			_tree(x+85,y+24,.91,true)
		"E":
			_tree(x-49,y-8,.93)
			_tree(x-69,y-5,.72)
			_house(x+45,y-6,.71,BRICK)
			_poly([x-18,y-4,x-10,y-48,x+10,y-48,x+18,y-4],CREAM)
			_poly([x-14,y-18,x-12,y-31,x+12,y-31,x+14,y-18],BRICK)
			_box(x-15,y-54,30,15,TEAL,3)
			_box(x-9,y-51,18,12,GOLD,3)
			_poly([x-21,y-54,x,y-67,x+21,y-54],RED)
			_line(x-18,y-38,x+18,y-38,4,TEAL)
			_box(x-5,y-16,10,13,BROWN,3)
			_tree(x+80,y+19,.86)
		"F":
			_house(x-42,y-6,.85,TEAL)
			_tree(x-71,y-9,.68)
			_box(x+12,y-27,63,18,BLUE,6)
			for i in 6:draw_rect(Rect2(x+9+i*10,y-30,5,22),WOOD)
			_boat(x+39,y-21,.81)
			for i in 2:
				var a=x-9+i*83
				_line(a,y-6,a,y-32,3.6,BROWN)
				_dot(a,y-27,7,RED)
				_dot(a,y-28,4.8,GOLD)
		"G":
			_house(x-52,y-8,.82,TEAL)
			for j in 2:
				var sx=x-8+j*34
				_box(sx-8,y-49+j*12,16,34,TILE,4)
				_box(sx-11,y-51+j*12,22,8,BROWN,3)
				_box(sx-20,y-34+j*4,40,29-j*4,BRICK,16)
				_box(sx-10,y-24,20,19,INK,8)
				_dot(sx,y-13,6,TILE)
				_dot(sx,y-11,3,GOLD)
				_dot(sx+2,y-57+j*12,4,Color("ffffffb0"))
			_tree(x-78,y+20,.84)
		"I":
			_tree(x+67,y-4,.73)
			_tree(x-69,y-5,.76)
			for j in 2:
				var sx=x-33+j*36
				_box(sx,y-35,31,34,TEAL,3)
				for m in 3:_line(sx+6+m*9,y-20,sx+6+m*9,y-4,6,Color("83d3cc"))
			_line(x-46,y-34,x+46,y-34,6,BROWN)
			for j in [-1,0,1]:
				var sx=x+j*38
				_box(sx-7,y-36,14,34,Color("8e8c79"),2)
				_box(sx-9,y-42,18,13,CREAM,3)
				_poly([sx-13,y-42,sx,y-53,sx+13,y-42],TEAL)

func _route_ink():
	if path.size()<2:return
	draw_polyline(path,Color("a83c20"),10.,true)
	draw_polyline(path,Color("ffb538"),6.,true)
	for j in range(1,path.size()):
		var p=path[j-1]
		var q=path[j]
		var d=p.distance_to(q)
		var dir=p.direction_to(q)
		for n in range(15,int(d)-8,32):
			var c=p+dir*n
			draw_polyline(PackedVector2Array([c-dir*4+dir.orthogonal()*4,c+dir*2,c-dir*4-dir.orthogonal()*4]),IVORY,2.7,true)

func _entrance(p,active):
	_dot(p.x,p.y,19,GOLD if active else CREAM)
	_poly([p.x-19,p.y+11,p.x-13,p.y-7,p.x-7,p.y-15,p.x+5,p.y-18,p.x+15,p.y-6,p.x+20,p.y+11],Color("544b5b"))
	_box(p.x-9,p.y-7,19,19,Color("162d38"),7)
	_poly([p.x+2,p.y+8,p.x+5,p.y-6,p.x+11,p.y+2,p.x+8,p.y+8],Color("85e1e6"))
	_line(p.x-17,p.y+11,p.x+18,p.y+11,3,SAND)

func _names():
	for i in 2:
		var pt=_xy(PORTS[i])
		_entrance(pt,chosen=="H" and i==portal)
		zones["cave"+str(i)]=Rect2(pt-Vector2(26,26),Vector2(52,52))
	for k in LAND:
		var a=_xy(LAND[k])
		var select=chosen==k and shore.is_empty()
		var hover=hot==k or down==k
		var val=book.area(k)[1]
		var width=maxi(104,val.length()*21+39)
		var x=a.x-width*.5
		var y=a.y+9.
		var hero=_xy(player)
		if abs(hero.x-a.x)<width*.5+10 and hero.y>a.y-9 and hero.y<a.y+68:
			y=hero.y+18 if hero.y<=a.y+17 else maxf(a.y-40,hero.y-60.)
		var col=INK if select else (GOLD if hover else CREAM)
		_box(x,y+4,width,41,Color("50421f66"),16)
		_box(x,y,width,41,col,16,GOLD if select else TEAL,3 if select else 1)
		_txt(x+4,y+20,width-8,val,20,IVORY if select else INK,true,true)
		if k==quest:_flag(x+width-4,y+1)
		if select:
			_dot(x+5,y+19,6,GOLD)
			_dot(x+5,y+19,2.7,RED)
		labels[k]=Rect2(x,y,width,41)
		zones[k]=Rect2(x-6,a.y-56,width+12,maxf(114,y-a.y+101))
	for n in 2:
		var p=_xy(PORTS[n])
		if abs(p.y-_xy(player).y)<14 and abs(p.x-_xy(player).x)<30:continue
		_box(p.x-21,p.y+13,42,20,CREAM,8)
		_txt(p.x-21,p.y+23,42,"洞口",14,INK,true,true)

func _fish_icon(x,y,s,lit):
	draw_set_transform(Vector2(x,y),0.,Vector2.ONE*s)
	_dot(0,3,22,Color("26575b66"))
	_dot(0,0,22,GOLD if lit else IVORY)
	_dot(0,0,19,INK if lit else Color("137486"))
	_poly([-3,0,-13,-7,-13,7],GOLD)
	_oval(3,0,10,6.2,IVORY)
	_poly([-2,-4,1,-10,7,-4],IVORY)
	_dot(8,-1,1.8,INK)
	_dot(11,-9,1.85,Color("8af7ef"))
	_line(-6,10,6,10,2,Color("8af7ef"))
	draw_set_transform(Vector2.ZERO)

func _piers():
	var shift={"C":Vector2(38,-6),"F":Vector2(39,-8),"I":Vector2(61,4),"A":Vector2(0,41)}
	for k in ANGLING:
		var src=_xy(_seat(k))
		var at=src+shift[k]
		var key="pier:"+k
		var lit=key in [hot,down] or (fishing and chosen==k)
		_line(src.x,src.y,at.x,at.y,3,BLUE)
		_dot(src.x,src.y,5,IVORY)
		_dot(src.x,src.y,3,TEAL)
		_fish_icon(at.x,at.y,1.08 if lit else 1.,lit)
		zones[key]=Rect2(at-Vector2(26,26),Vector2(52,52))

func _flag(x,y):
	_dot(x,y,14,CREAM)
	_dot(x,y,12,RED)
	_box(x-8,y-6,16,12,CREAM,2)
	_line(x-7,y-5,x,y+1,1.8,RED)
	_line(x+7,y-5,x,y+1,1.8,RED)

func _cave_inset():
	var col=chosen=="H" or hot=="H" or hot.begins_with("cave")
	_box(691,135,224,128,Color("27586388"),21)
	_box(691,130,224,128,Color("315560") if not col else INK,21,GOLD if col else CREAM,3)
	_entrance(Vector2(725,163),col)
	_txt(749,161,153,book.area("H")[1],22,GOLD if col else IVORY,true,true)
	_txt(701,200,204,"独立矿道   ·   两处入口",16,Color("bee8d6"),true)
	_txt(701,231,204,"白鹭林   /   青瓷坡",17,IVORY,true)
	if quest=="H":_flag(899,136)
	zones["H"]=Rect2(691,130,224,128)

func _header():
	_dot(90,64,26,TEAL)
	_dot(90,64,20,CREAM)
	_poly([76,76,85,59,105,50,95,69],TILE)
	_poly([76,76,85,59,95,69],BLUE)
	_dot(90,64,4,IVORY)
	_txt(131,63,236,"风栖湾全域图",33,CREAM,false,true)
	var day=int(book.game.day)
	var hour=float(book.game.clock)
	var season=["春","夏","秋","冬"][int((day-1)/14)%4]
	if recent.is_empty():
		_txt(361,63,166,"%s  %d 日    %02d:%02d"%[season,(day-1)%14+1,int(hour),int(fposmod(hour,1.)*60.)],20,Color("bfe2cb"))
	else:
		_txt(336,63,85,"%s %d 日"%[season,(day-1)%14+1],18,Color("bfe2cb"))
		_btn("history",428,38,103,52,"老钓位",false,18)
	_btn("rooms",539,38,119,52,"串门手记",false,18)
	_btn("current",669,38,119,52,"我的位置",false,18)
	_btn("people",800,38,131,52,"镇民册",false,19)
	_btn("mail",945,38,130,52,"读回信",false,19)
	_btn("close",1089,38,133,52,"收起地图",false,19)

func _details():
	var area=book.area(chosen)
	_box(952,117,273,551,CREAM,23,Color("d8af71"),2)
	_box(968,135,241,44,Color("f2dda9"),14)
	var away=book.here!="A" and (chosen!="A" or fishing)
	_txt(973,157,116 if away else 230,"已选钓点" if fishing else "已选目的地",18,BROWN,true,true)
	if away:_btn("farm",1092,131,117,51,"回家路线",false,18)
	_txt(966,206 if chosen in ANGLING else 218,246,PIER.NAMES[ANGLING[chosen]] if fishing else area[1],28,TEAL,true,true)
	var hint={"A":"农舍、风车磨坊、菜地东边的水口。","B":"邮局、镇公所办事台、公共烤炉。","C":"护林屋、白鹭栖地、钓鱼点、西矿洞。","D":"果园小屋、老橘树、果摊。","E":"钟楼、游戏屋、海边草坡。","F":"渔具屋、浮灯船、鱼摊与钓鱼点。","G":"陶坊、修瓷台、青瓷窑、东矿洞。","I":"闸门值房、双潮闸、钓鱼点。"}.get(chosen,area[5])
	if chosen=="H":hint="从白鹭林或青瓷坡的洞口进入，可采铜矿、蓝晶。"
	if chosen in ANGLING:
		var i=ANGLING[chosen]
		if fishing:
			hint=["白鹭林北岸，莲叶边的木台。","浮灯船东边，灯笼下的钓台。","双潮闸南岸，石堤朝外海的一侧。","农场东边的木桥，与白鹭溪相通。"][i]
		_wrap(977,243,223,hint,17,INK,2)
		_btn("fish",970,284,236,46,"标记钓台   ·   "+PIER.NAMES[i],true,19)
	else:_wrap(977,268,223,hint,19,INK,3)
	draw_dashed_line(Vector2(975,339),Vector2(1201,339),Color("d6b881"),2.,6.)
	var complete=quest==""
	var q=D.MAIN[mini(step,D.MAIN.size()-1)]
	var parcel=book.parcel_person() if step==2 and book.has_method("parcel_person") else -1
	_flag(993,373)
	_txt(1016,373,184,"回信已寄出" if complete else "第 %d 封来信"%(step+1),18,RED,false,true)
	_txt(977,417,224,"明年见" if complete else q[2],23,INK,false,true)
	_txt(977,455,223,"继续经营农场" if complete else book.area(quest)[1]+"   ·   "+(D.PEOPLE[parcel][0] if parcel>=0 else q[5]),17,TEAL,false,true)
	if complete:
		_wrap(977,498,223,"湾里的每一条路都还开着，欢迎去看望老朋友。",17,BROWN,4)
		_btn("ending",970,594,236,54,"重读结局",false,19)
		return
	# Mirror the letter's prerequisites. Only the letter awards story progress.
	var game=book.game
	var story=game.story
	var text=q[6].trim_prefix("开 "+q[4]+"，")
	var has_progress=false
	var action="read"
	var caption="打开这封信"
	if story.sleep_until>game.day:
		text="明早才能拆信。今晚回农场休息，睡前还可以看看今天的收成。"
		action="night" if book.here=="A" else "guide"
		caption="查看睡前小结" if action=="night" else "标记家门"
	elif step==2 and parcel>=0:
		text="面包已经包好。"+D.PEOPLE[parcel][0]+"在"+book.area(quest)[1]+"一带，走到身边再交谈。"
		action="guide"
		caption="标记"+D.PEOPLE[parcel][0]+"的位置"
	elif (step in [1,2] and game.cargo==0) or (step==1 and not story.wet):
		has_progress=true
		var needs_water=step==1 and not story.wet
		var progress="胡萝卜 %d / 1"%mini(game.cargo,1)
		if step==1:progress+="   ·   "+("待浇水" if needs_water else "已浇水")
		_txt(977,495,223,progress,18,RED,false,true)
		text="去菜地收一根胡萝卜。"
		if needs_water:text="收一根胡萝卜，再给幼苗浇一次水。" if not game.cargo else "给一格缺水的幼苗浇水，就能回信了。"
		action="field" if book.here=="A" else "guide"
		caption="打开今日田务" if action=="field" else "标记家门"
	elif step in range(19,24):
		text=book.COUNCIL.HINT[step-19]
	elif step in range(14,19):
		if errand.is_empty():text=book.GARDEN.prompt(game)[0]+"。翻开信，听听下文。"
		elif step==17 and book.GARDEN.task(game)!="correction":text="带着更正信，去"+errand.title+"找吴芹。"
	elif step in [10,11,12,13]:
		if errand.is_empty():text=book.TIDES.prompt(game)[0]+"。翻开信，听听下文。"
	elif step in [3,4,5,6,7,8] and not story.sites.has(quest):
		var site=book.SITES[quest][0]
		text="去「"+site+"」帮忙，办完再打开回信。"
		if step==4:text="回公共烤炉，帮赵伯拓下木头上的字。" if book.FORGE.pending(game) else "去公共烤炉掌火。自己做过面包，也可以让何满抄方子。"
		if step==5:text="在钟亭听一遍旧谱，试试三口钟。"
		if step==6:text="去"+book.BAY_LIFE.LABELS[book.BAY_LIFE.source(game)]+"。三瓶齐了，回老橘树下晒水。"
		if step==7:text="船票掉在网下，和送餐簿对一对。" if book.BAY_LIFE.data(game,"F").has("mend") else "浮灯船尾有张破网，去帮江渡穿两针。"
		action="guide"
		caption="标记"+site
	elif step==4:text="赵伯有话想和你说，看看他的回信。"
	elif step==5:text="三口钟都能响。陆笙捎来一封信。"
	elif step==2:
		text="带着胡萝卜过东桥，到烤炉街的面包房见何满。"
		action="guide"
		caption="标记面包房"
	elif step==1:text="地里暂时忙完了，看看许婆写了些什么。"
	_wrap(977,529 if has_progress else 496,223,text,18,Color("70573b"),2 if has_progress else 4)
	if quest!=chosen or fishing:_btn("quest",970,594,236,54,"定位当前任务",false,19)
	elif _show_errand():
		_btn("read",970,594,236,54,"重读这封信",false,19)
	else:_btn(action,970,594,236,54,caption,false,19)

func _footer():
	_box(49,681,1175,74,CREAM,21)
	_legend()
	var origin=book.area(book.here)[1] if book.here in LAND else book.area(_near())[1]+"附近"
	var dest=book.area(chosen)[1]
	if chosen=="H":dest=("白鹭林" if portal==0 else "青瓷坡")+"洞口"
	if fishing:dest=PIER.NAMES[ANGLING[chosen]]
	if not shore.is_empty():dest=shore.name
	elif _show_errand():dest=errand.title
	elif not fishing and chosen=="A":dest="农舍"
	var msg="你在"+origin+"。点地名看路线，点水面选钓位。"
	if metres>2.:
		var vec=_world(path[-1])-player
		var facing=["东","东南","南","西南","西","西北","北","东北"][wrapi(roundi(vec.angle()*4./PI),0,8)]
		msg="%s  →  %s     %s方  ·  约 %d 米"%[origin,dest,facing,roundi(metres)]
		if chosen=="H" and shore.is_empty():msg+="，进洞后切换地图"
	elif not shore.is_empty():msg="已在钓位附近。点另一片水换钓位。"
	elif fishing:msg="已在"+dest+"附近，走到钓台就能抛竿。"
	_txt(75,737,586,shore_tip if shore_tip!="" else msg,18,RED if shore_tip!="" else INK)
	if not shore.is_empty():
		_btn("walk",680,689,252,57,"标记钓位",true,22)
		_btn("quick",947,689,264,57,"取消选位",false,22)
		return
	var walk="标记钓台" if fishing else ("标记矿洞入口" if chosen=="H" else "标记"+dest)
	_btn("walk",680,689,252,57,walk,true,22)
	if book.game.bay.guiding():_btn("quick",947,689,264,57,"清除路标",false,22)
	else:_btn("close_footer",947,689,264,57,"继续走走",false,22)

func _legend():
	_dot(84,708,12,TEAL)
	_dot(84,708,6,IVORY)
	_txt(104,708,110,"我的位置",17,INK)
	_flag(222,708)
	_txt(244,708,105,"当前任务",17,INK)
	_line(345,708,370,708,9,RED)
	_line(345,708,370,708,5,GOLD)
	_txt(384,708,103,"路线示意",17,INK)
	_entrance(Vector2(501,709),false)
	_txt(527,708,73,"矿洞",17,INK)
	_fish_icon(599,707,.78,false)
	_txt(624,708,48,"钓点",17,INK)

func _beacon(c):
	var p=_xy(player)
	p.x=clampf(p.x,68.,913.)
	p.y=clampf(p.y,132.,647.)
	var f=fmod(time*.73,1.)
	c.draw_circle(p,14+f*12,Color(1.,1.,.95,1.-f),false,3.,true)
	c.draw_circle(p+Vector2(0,2),14,Color("103a3899"),true,-1.,true)
	c.draw_circle(p,14,IVORY,true,-1.,true)
	c.draw_circle(p,11,Color("116463"),true,-1.,true)
	c.draw_string(FONT,p+Vector2(-11,5), "我",HORIZONTAL_ALIGNMENT_CENTER,22,15,IVORY)


func _bank_details():
	var mark=_xy(shore.landing).clamp(Vector2(74,145),Vector2(906,639))
	var origin=_xy(shore.origin)
	draw_dashed_line(origin,mark,TEAL,4.,5.)
	_dot(origin.x,origin.y,8,CREAM)
	_dot(origin.x,origin.y,5,BROWN)
	_fish_icon(mark.x,mark.y,.94,true)
	_box(952,117,273,551,CREAM,23,Color("d8af71"),2)
	_box(969,135,240,44,Color("c9e8cd"),14)
	var left=book.port_log.capacity(book.game,shore.spot)
	_txt(973,157,230,"今天还能留 %d 尾"%left if left else "今天只能放流",18,TEAL if left else BROWN,true,true)
	_txt(966,213,245,shore.name,29,TEAL,true,true)
	var id=shore.spot
	var seen=book.port_log.species(book.game,id)
	_txt(969,260,239,book.port_log.WATERS[id]+"    ·    %d / 3 种"%seen,19,INK,true)
	draw_dashed_line(Vector2(975,292),Vector2(1201,292),Color("d6b881"),2.,6.)
	var tip="到岸后点水面瞄准。草籽引浅水小鱼，亮片适合深水。"
	if shore.far or shore.get("shifted",false):tip="选的地方够不到，会从附近能抛到的位置下竿。"
	if looking_for_fish:tip="点别处的水也能换钓位。收进鱼篓后，点「做鱼汤」回小灶。"
	if not left:
		tip="这个水域的鱼篓满了。可点其他水域，或在这里放流。"
		if not book.port_log.capacity(book.game,(id+1)%3) and not book.port_log.capacity(book.game,(id+2)%3):
			tip="今天三片水域的鱼篓都满了。可以继续钓鱼放流，明天再留鱼。"
	_wrap(976,328,226,tip,19,INK,4)
	_box(969,444,240,124,Color("f6e4bc"),16)
	_txt(977,477,224,"这里的渔获",19,BROWN,true,true)
	var record="钓过一次就会记住这里"
	for row in recent:
		if row.get("name","")==shore.name:
			record=str(row.get("fish",""))+"   "+str(int(row.get("length",0)))+" 厘米"
			break
	_txt(976,524,224,record,18,TEAL,true,true)
	_btn("history_more" if not recent.is_empty() else ("quest" if quest!="" else "recenter"),970,587,236,58,"换个老钓位" if not recent.is_empty() else ("定位当前任务" if quest!="" else "我的位置"),false,19)
