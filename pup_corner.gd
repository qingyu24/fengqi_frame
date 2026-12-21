extends Node3D
const Album=preload("res://heron_album.gd")
var dog
var frame
var anchor
var point
var room

static func pages(g):
	var value=g.story.get("pup_snaps",{})
	return value if value is Dictionary else {}

# Each slot alternates two files so a failed save cannot replace the displayed print.
static func filename(g,index,version):
	return g.save_path.get_basename()+"_pup_%d_%d.jpg"%[index,version]

static func picture(g,index):
	if index not in range(3):return null
	var row=pages(g).get(str(index))
	if not row is Dictionary:return null
	var version=int(row.get("v",-1))
	if version not in [0,1]:return null
	var path=filename(g,index,version)
	if not FileAccess.file_exists(path):return null
	var bytes=FileAccess.get_file_as_bytes(path)
	if bytes.size()<1 or bytes.size()>240000:return null
	var img=Image.new()
	if img.load_jpg_from_buffer(bytes)!=OK:return null
	return ImageTexture.create_from_image(img)

static func commit(g,index,data={}):
	if index not in range(3) or g.bay.pup.bond(g)!=3:return false
	var key=str(index)
	var next=pages(g).duplicate()
	if not data.is_empty():
		if not Album.image_of(data):return false
		var prev=next.get(key,{})
		var version=1 if prev is Dictionary and int(prev.get("v",-1))==0 else 0
		var path=filename(g,index,version)
		var bytes=Marshalls.base64_to_raw(data.frame)
		var file=FileAccess.open(path,FileAccess.WRITE)
		if not file:return false
		file.store_buffer(bytes)
		file.close()
		if FileAccess.get_file_as_bytes(path)!=bytes:return false
		next[key]={"day":g.day,"theme":data.theme,"pose":data.pose,"guest":data.get("guest",-1),"v":version}
	elif not picture(g,index):return false
	var before=g.market_snapshot()
	g.story.pup_snaps=next
	g.story.pup_display=key
	if g.save_game():return true
	g.market_restore(before)
	return false

func mount(r):
	room=r
	r.add_child(self)
	var rug=r.group(self)
	r.ball(rug,0,.039,0,1.61,.089,1.235,"176254")
	r.ball(rug,0,.078,0,1.53,.093,1.158,"59b79a")
	r.ball(rug,0,.1,0,1.32,.104,.99,"fff0b4")
	for j in 14:
		var a=j*TAU/14.
		r.ball(rug,.686*cos(a),.103,.497*sin(a),.085,.031,.061,"ffde91")
	r.ball(rug,.03,.157,.03,.98,.024,.58,"c79656")
	r.batch(rug)
	dog=preload("res://harbour_pup.gd").new()
	add_child(dog)
	dog.build(r.compact)
	dog.position=Vector3(.065,.154,.04)
	dog.rotation.y=-.31
	anchor=r.group(self,Vector3(.583,.58,-.335))
	anchor.rotation=Vector3(-.32,-.18,0)
	var wood=r.group(anchor)
	r.box(wood,0,0,0,.714,.549,.079,"854130")
	r.box(wood,0,0,.034,.684,.523,.045,"f7ba69")
	r.box(wood,0,0,.054,.61,.452,.027,"fff2dc")
	r.box(wood,0,-.25,-.062,.17,.48,.111,"905334")
	r.batch(wood)
	frame=MeshInstance3D.new()
	frame.mesh=QuadMesh.new()
	frame.mesh.size=Vector2(.566,.397)
	frame.position.z=.072
	anchor.add_child(frame)
	point={"kind":"pup","action":"pup","title":"小麦的小窝"}
	r.points.append(point)
	refresh()
	adapt()

func refresh():
	var st=room.game.story
	var shown=picture(room.game,int(st.get("pup_display","-1")))
	anchor.visible=shown!=null
	if shown:
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_texture=shown
		frame.material_override=mat

func adapt():
	var best=INF
	var dest=Vector2.ZERO
	var approach=room.entrance
	var grid=room.grid
	var origin=room._nearest_cell(room.entrance)
	var candidates=[]
	for ix in range(-17,18):
		for iz in range(-9,12):
			var xy=Vector2(ix,iz)*.25
			if not room._free(xy):continue
			var box=Rect2(xy-Vector2(.85,.64),Vector2(1.7,1.28))
			if room.home_decor.DOOR.intersects(box):continue
			var rank=xy.distance_squared_to(Vector2(1.69,.24))
			var occupied=false
			for key in room.home_decor.boxes:
				var other=room.home_decor.boxes[key]
				if box.intersects(other):
					occupied=true
					break
				# At this camera angle, tall furniture toward the door can hide the bed.
				if other.position.y>xy.y:
					var height=room.home_decor.SIZES[key][2]
					var depth=other.position.y-xy.y
					var sight=xy.x+.105*depth
					if depth<height*1.27 and sight>other.position.x-.45 and sight<other.end.x+.43:rank+=8.
			if not occupied:candidates.append([rank,Vector2i(ix*2,iz*2),xy])
	candidates.sort_custom(func(a,b):return a[0]<b[0])
	for option in candidates:
		var cell=option[1]
		if grid.get_point_path(origin,cell).is_empty():continue
		for delta in [Vector2i(-8,2),Vector2i(8,2),Vector2i(0,8),Vector2i(0,-8)]:
			var stop=cell+delta
			if not grid.is_in_boundsv(stop) or grid.is_point_solid(stop):continue
			if grid.get_point_path(origin,stop).is_empty():continue
			approach=grid.get_point_position(stop)
			best=option[0]
			dest=option[2]
			break
		if best!=INF:break
	if best==INF:
		dest=room.entrance+Vector2(0,-.65)
	position=room._vec(dest)
	point.pos=dest
	point.approach=approach
	point.rect=Rect2(dest-Vector2(.53,.37),Vector2(1.06,.74))
	point.bounds=AABB(position-Vector3(.64,0,.48),Vector3(1.28,1.37,.96))
	point.head=position+Vector3.UP*1.6
	show()

func tick(dt):
	var dir=room.hero.position-position
	var visitor=room.visitor
	if is_instance_valid(visitor) and visitor.goal=="pup" and visitor.phase=="look" and visitor.rest>.97:
		dir=visitor.position-position
	var close=dir.length()<2.37
	dog.rotation.y=lerp_angle(dog.rotation.y,atan2(dir.x,dir.z) if close else -.31,minf(1.,dt*4.))
	dog.pose(dt,0.)
	if not close:
		dog.head.rotation.x=.17
		for eye in dog.eyes:eye.scale.y=.075
		dog.tail.rotation.z*=.11
