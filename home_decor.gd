extends RefCounted
## The layout is plain JSON. A candidate only replaces the room's navigation
## grid after every interaction has a route from the front door.
const Art=preload("res://home_decor_art.gd")
const STEP=.25
const CELL=.125
const DOOR=Rect2(-1.01,1.99,2.02,1.69)
const FLOOR=Rect2(-5.37,-3.325,10.74,6.876)
const GRID=Rect2i(-40,-26,81,53)
const DIR=[Vector2.DOWN,Vector2.LEFT,Vector2.UP,Vector2.RIGHT]
# Each floor has its own navigation grid and can be redecorated separately.
var MOVABLE=["bench","table","chest","tv","mini","plant"]
var DEFAULTS={
	"bench":[3.30,2.38,2],"table":[-2.75,1.76,0],
	"chest":[-4.18,-2.54,0],"tv":[3.36,-.31,0],"mini":[-4.40,-.61,0],"plant":[2.17,-2.66,0]
}
var FIXED={"passage":[-2.26,-2.87,0],"photo":[.18,-3.37,0],"stove":[3.73,-2.58,0]}
var save_key="home_decor"
var left_kitchen=false
const BED_LAYOUT={"bed":[-4.24,-1.63,0],"desk":[3.65,-2.49,0],"bench":[3.59,1.98,0],"plant":[1.89,-2.38,0]}
const SIZES={"table":[2.06,1.0,1.04],"passage":[1.716,.98,2.60],"return_door":[1.716,.28,2.60],"bed":[2.19,3.17,1.53],"desk":[2.06,1.0,1.65],"bench":[2.04,1.06,1.16],
	"chest":[1.792,1.13,1.11],"tv":[2.61,1.19,2.34],"mini":[1.44,.79,1.43],
	"plant":[.83,.83,1.52],"closet":[1.716,.98,2.37],"photo":[3.39,.28,3.02],"stove":[1.85,1.22,1.54]}
const TITLES={"table":"茶几","passage":"卧室门","return_door":"客厅门","bed":"双人床","desk":"书桌","bench":"软垫沙发","chest":"收纳箱","tv":"电视柜","mini":"小鱼缸","plant":"陈列架","closet":"壁柜","photo":"客厅相框","stove":"炉灶"}
const OPTIONS={
	"rug":["暖橘织毯","青浪花毯","莓果花园","星河织毯","原木地板"],
	"wall":["蜂蜜奶油","海盐薄荷","紫藤暮色","雨夜深蓝"],
	"lamp":["黄铜吊灯","白瓷花灯","绯红宫灯","水母风铃"],
	"display":["木架盆花","风车模型","星帆夜灯","珊瑚宝珠"]
}
const TINT={"rug":["cf6539","3b938f","af5271","375488","cf8953"],"wall":["ffdda4","a4e6d7","d4bbdf","48729b"],"lamp":["ffb14c","fcf6de","ee5946","5ad6db"],"display":["59af70","e6a253","f6ba4e","dd7381"]}
var room
var art
var initial={}
var models={}
var stops={}
var boxes={}
var blocks=[]
var nav
var aquarium=false
var sail=false
var catches=0
var reset_on_load=false
var current_colors=[]
var tinted=[]
var last_display=-1
var last_rug=-1

func _init(owner):
	room=owner
	art=Art.new(room)
	var story=room.game.story
	var voyages=story.get("lantern",{})
	sail=voyages is Dictionary and int(voyages.get("sailings",0))>0
	for row in room.Aquarium.catalog(story):
		if row[0]>0:catches+=1
	aquarium=not room.Aquarium.awards(story).is_empty()
	if room.bedroom:
		MOVABLE=["bed","desk","bench","plant"]
		DEFAULTS=BED_LAYOUT.duplicate(true)
		FIXED={"closet":[-2.26,-2.87,0],"return_door":[.18,-3.37,0]}
		save_key="bedroom_decor"
	var old=story.get("home_decor",{})
	if not old is Dictionary:old={}
	var legacy=old.get("v",1)==1 and old.get("layout") is Dictionary and old.layout.has("bed")
	if not room.bedroom:
		left_kitchen=not legacy and (old.get("v",1)!=2 or old.get("left_kitchen",false))
		if left_kitchen:
			FIXED.stove=[-4.18,-2.58,0]
			DEFAULTS.chest=[-4.25,-.48,0]
			DEFAULTS.mini=[-4.38,1.67,0]
			DEFAULTS.table=[-2.38,2.05,0]
			DEFAULTS.tv=[3.78,-2.32,0]
			DEFAULTS.bench=[3.56,1.68,2]
			DEFAULTS.plant=[2.0,-2.63,0]
	var raw=story.get(save_key,{})
	if legacy and room.bedroom and not story.has(save_key):raw=old
	initial=read(raw)
	if legacy and not room.bedroom and old.layout.has("desk"):
		# The tea table has the old desk footprint. The door inherits the
		# wardrobe footprint, so existing paths and custom rotations survive.
		initial.layout.table=read({"layout":{"table":old.layout.desk}}).layout.table
	if validate(initial)!="":
		reset_on_load=true
		initial.layout=DEFAULTS.duplicate(true)
		var result=validate(initial)
		assert(result=="","Invalid starter layout "+result)

func title(k):
	if k=="mini" and not aquarium:return "藤编矮柜"
	return TITLES[k]

func requirement(key,i):
	if key=="display" and i==2 and not sail:return "完成一次归灯夜航"
	if key=="display" and i==3 and not aquarium:return "钓齐任意一片水域的三种鱼"
	if key=="lamp" and i==3 and catches<3:return "收集三种鱼，已收集 %d 种"%catches
	if key=="rug" and i==3 and not sail:return "完成一次归灯夜航"
	return ""

func defaults():
	return {"v":2,"left_kitchen":left_kitchen,"layout":DEFAULTS.duplicate(true),"rug":1 if room.bedroom else 0,"wall":1 if room.bedroom else 0,"lamp":1 if room.bedroom else 0,"display":0}

func read(raw):
	var state=defaults()
	if not raw is Dictionary:return state
	for key in OPTIONS:
		var n=raw.get(key,state[key])
		if typeof(n) not in [TYPE_INT,TYPE_FLOAT]:continue
		var j=int(n)
		if j>=0 and j<OPTIONS[key].size() and requirement(key,j)=="":state[key]=j
	var rows=raw.get("layout",{})
	if not rows is Dictionary:return state
	for k in MOVABLE:
		var row=rows.get(k,[])
		if not row is Array or row.size()!=3:continue
		var ok=true
		for v in row:
			if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(v)) or absf(float(v))>20.:ok=false
		if ok:state.layout[k]=[float(row[0]),float(row[1]),posmod(int(row[2]),4)]
	return state

func pose(state,k):
	return FIXED[k] if FIXED.has(k) else state.layout[k]

func footprint(k,row):
	var size=Vector2(SIZES[k][0],SIZES[k][1])
	if row[2]%2:size=Vector2(size.y,size.x)
	return Rect2(Vector2(row[0],row[1])-size*.5,size)

func bounds(k,rect):
	return AABB(Vector3(rect.position.x,0,rect.position.y),Vector3(rect.size.x,SIZES[k][2],rect.size.y))

func validate(state):
	var occupied={}
	var obstacles=[]
	for k in FIXED.keys()+MOVABLE:
		var row=pose(state,k)
		var r=footprint(k,row)
		if k in MOVABLE:
			if not FLOOR.encloses(r):return title(k)+"超出了墙边"
			if DOOR.intersects(r):return "门口要留出走道"
			for other in occupied:
				if r.grow(.011).intersects(occupied[other]):return title(k)+"与"+title(other)+"重叠"
		occupied[k]=r
		obstacles.append(r.grow(.29))
	var g=AStarGrid2D.new()
	g.region=GRID
	g.cell_size=Vector2.ONE*CELL
	g.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	g.update()
	for r in obstacles:
		var corner=Vector2i((r.position/CELL).ceil())
		var end=Vector2i((r.end/CELL).ceil())
		var cut=Rect2i(corner,end-corner).intersection(GRID)
		if cut.has_area():g.fill_solid_region(cut,true)
	var start=Vector2i((room.entrance/CELL).round())
	if g.is_point_solid(start):return "入户位置被挡住了"
	var approaches={}
	for k in occupied:
		if k=="plant":continue
		var row=pose(state,k)
		var dirs=[row[2]]
		if k=="bed":dirs.append_array([(row[2]+1)%4,(row[2]+3)%4])
		var stop=null
		for q in dirs:
			stop=_approach(g,start,occupied[k],q)
			if stop!=null:break
		if stop==null:return title(k)+"前方没有通路"
		approaches[k]=stop
	nav=g
	blocks=obstacles
	stops=approaches
	boxes=occupied
	return ""

func _approach(g,start,r,q):
	var normal=DIR[q]
	var side=normal.orthogonal()
	var half=absf(normal.dot(r.size))*.5
	var available=absf(side.dot(r.size))*.38
	for dz in [.625,.5,.375,.75]:
		for offset in [0.,-.5,.5,-1.,1.]:
			var loc=r.get_center()+normal*(half+dz)+side*available*offset
			var gridpoint=Vector2i((loc/CELL).round())
			if not GRID.has_point(gridpoint) or g.is_point_solid(gridpoint):continue
			if not g.get_id_path(start,gridpoint).is_empty():return g.get_point_position(gridpoint)
	return null

func build():
	_rebuild_shell(initial)
	for k in FIXED.keys()+MOVABLE:
		var root=room.group(room)
		root.name="Furniture_"+k
		models[k]=root
		var row=pose(initial,k)
		place(k,row)
		if k=="plant":continue
		var a=room.group(root)
		if k in ["passage","return_door"]:art.door(a,k=="return_door")
		elif k=="table":art.tea_table(a)
		elif k=="mini" and not aquarium:art.cabinet(a)
		else:room._model(a,k,row[0],row[1])
		room.batch(a)
		if k in ["bed","desk","stove","bench","tv"]:
			for part in a.get_children():
				if part.material_override==room.material(room.theme_data[2]):tinted.append([part,0])
				elif part.material_override==room.material(room.theme_data[4]):tinted.append([part,1])
				elif part.material_override==room.material(room.theme_data[5]):tinted.append([part,2])
	var entries=[["bed","sleep","睡一晚"],["closet","wardrobe","换装"],["desk","story","读回信"],["stove","cook","做饭"],["bench","rest","歇一歇"],["chest","chest","收纳箱"],["photo","photo","客厅相框"],["tv","tv","电视游戏厅"]]
	if aquarium:entries.append(["mini","aquarium","小鱼缸"])
	for item in entries:
		if models.has(item[0]):room.points.append({"kind":item[0],"action":item[1],"title":item[2]})
	if room.bedroom:room.points.append({"kind":"return_door","action":"swap","title":"去客厅"})
	else:
		room.points.append({"kind":"passage","action":"swap","title":"进卧室"})
		room.points.append({"kind":"table","action":"tea","title":"泡茶待客"})
	show_state(initial)
	apply_routes(initial)

func apply_routes(state):
	room.grid=nav
	room.blockers=blocks
	for point in room.points:
		var k=point.kind
		if k=="pup":continue
		var r=boxes[k]
		var p=r.get_center()
		point.pos=p
		point.rect=r
		point.bounds=bounds(k,r)
		point.head=Vector3(p.x,SIZES[k][2]+.29,p.y)
		point.approach=stops[k]
		point.turn=pose(state,k)[2]

func place(k,row,raise=0.):
	var root=models[k]
	root.position=Vector3(row[0],.03+raise,row[1])
	root.rotation.y=-PI*.5*row[2]

func _rebuild_shell(state):
	current_colors=[state.wall,state.lamp]
	if room.fixed!=null:room.fixed.free()
	for item in room.gleams:
		if is_instance_valid(item):item.free()
	room.gleams.clear()
	room.fixed=room.group(room)
	var colors=[["428479","ffdfad"],["38818c","b8e9d6"],["754d7f","e2c7df"],["244d68","6989a8"]][state.wall]
	room.wall=colors[0]
	room.plaster=colors[1]
	room.fabric=["ca5638","34938e","af5271","385285"][state.wall]
	room.accent=["f69c45","76c6b6","ec977e","dea750"][state.wall]
	room._shell()
	room.wall=room.theme_data[2]
	room.plaster=room.theme_data[3]
	room.fabric=room.theme_data[4]
	room.accent=room.theme_data[5]
	art.lamps(room.fixed,state.lamp)
	room.batch(room.fixed)
	if room.is_inside_tree() and room.lamp_light!=null:room._illumination()

func show_state(state):
	for k in MOVABLE:place(k,state.layout[k])
	var change=current_colors!=[state.wall,state.lamp]
	if change:_rebuild_shell(state)
	if change or last_rug!=state.rug:
		var trim=[["428479","38818c","754d7f","244d68"][state.wall],
			["ca5638","248285","ad4568","334f89","b78251"][state.rug],
			["f69c45","91cca6","f7ac91","eeb453","f6cc84"][state.rug]]
		for item in tinted:item[0].material_override=room.material(trim[item[1]])
	if last_rug!=state.rug:
		art.carpet(state.rug)
		last_rug=state.rug
	if last_display!=state.display:
		art.display(models.plant,state.display)
		last_display=state.display

func persist(state):
	var reason=validate(state)
	if reason!="":return reason
	var game=room.game
	var old=game.market_snapshot()
	# Preserve any v1 bedroom arrangement before saving the living room first.
	if not room.bedroom and not game.story.has("bedroom_decor"):
		var old_plan=game.story.get("home_decor",{})
		if old_plan is Dictionary and old_plan.get("v",1)==1 and old_plan.get("layout") is Dictionary and old_plan.layout.has("bed"):
			game.story.bedroom_decor=old_plan.duplicate(true)
	game.story[save_key]=state.duplicate(true)
	if not game.save_game():
		game.market_restore(old)
		return "未能写入存档，草稿保留，可重试"
	initial=state.duplicate(true)
	return ""

func finish():
	validate(initial)
	show_state(initial)
	apply_routes(initial)
	var pos=room._xz()
	var from_cell=Vector2i((room.entrance/CELL).round())
	var to_cell=Vector2i((pos/CELL).round())
	if not room._free(pos) or not GRID.has_point(to_cell) or nav.is_point_solid(to_cell) or nav.get_id_path(from_cell,to_cell).is_empty():
		room.hero.position=room._vec(room.entrance)
	room.hero_shadow.position=room.hero.position
	room.dst=room.hero.position
	room._update_nearest()
