extends "res://player.gd"
var registry
var book
var tea=preload("res://teatime.gd").new()
var bay
var channels
var world_ready=false
const Letters=preload("res://seed_letters.gd")
const WindowSeed=preload("res://window_seed.gd")
var flock=preload("res://yard_flock.gd").new()
var work_queue=[]
var sow_plan={}
var next_step_here=false
var harvest_note=""
var unfinished={}
var working_all=false
var bed_camera=false
var completed_jobs=0
var field_art=preload("res://field_plants.gd").new()
const Orders=preload("res://plot_orders.gd")
var total_work=0
var tour=false
var bonus_text=""
var bonus_time=0.
var bonus_at=Vector3.ZERO
var guide=null
var follow_bed=null
var locked=false:
	set(value):
		locked=value
		frame_field()
		if value:
			if focus:
				focus.clear_view(self)
				focus.reset()
			if furrow:furrow.reset()
			lane_off()
			trace_walker(false)
			if bay:bay.loaves.sound.hush()
var profile={"name":"小满","gender":"女","farm":"风栖农场"}
var story={"m":0,"choices":[],"stamps":0,"deck":{},"wet":false,"last_stamp":0,"sleep_until":0,"delivery":false,"awards":[],"shop":{},"mine":{},"bag":{"bread":1,"bsd":2,"psd":1,"tsd":2},"life":{},"travel":{},"friends":{},"sites":{},"seed":"seed","stats":{},"season_gifts":{}}
var qa=OS.has_feature("editor") and "--storytest" in OS.get_cmdline_user_args()
var showcase=OS.has_feature("editor") and "--showcase" in OS.get_cmdline_user_args()
const CROP={"seed":["胡萝卜","carrot",2,1],"tsd":["番茄","tomato",4,3],"bsd":["草莓","berry",4,3],"psd":["金瓜","pumpkin",6,1]}
# The outdoor camera can show beyond the authored 1280x800 play area.
# Project labels and inverse rays in the same coordinates as the HUD.
class FieldCamera extends Camera3D:
	var margin:=Vector2.ZERO
	func label_at(point:Vector3)->Vector2:
		return unproject_position(point)-margin
	func ray_start(point:Vector2)->Vector3:
		return project_ray_origin(point+margin)
	func ray_direction(point:Vector2)->Vector3:
		return project_ray_normal(point+margin)
	func local_event(e):
		if margin==Vector2.ZERO:return e
		if e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag:
			return e.xformed_by(Transform2D(0.,-margin))
		return e

var cam = FieldCamera.new()
var outdoors=false

func thumb_reach()->Vector2:
	# Leave an inset for rounded corners on landscape phones.
	return Vector2(maxf(0.,cam.margin.x-66.),0.)

var tree_view=false

func frame_field():
	if not world_ready or not is_inside_tree():return
	var expand=(not locked or tree_view) and not (testing or qa or showcase or preview)
	if outdoors==expand:return
	outdoors=expand
	var win=get_window()
	win.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND if expand else Window.CONTENT_SCALE_ASPECT_KEEP
	fit_field()

func fit_field():
	if not world_ready:return
	var view=get_viewport().get_visible_rect().size
	var border=((view-Vector2(1280,800))*.5).max(Vector2.ZERO) if outdoors else Vector2.ZERO
	if border==cam.margin:return
	cam.margin=border
	hud.offset=border
	if tree_view:book.offset=border
	stick.reset()
	stick.edge=thumb_reach()
	stick.center=stick.CENTER-stick.edge
	stick.home=stick.center
	# Preserve the scale at the centre on tablets as well as wide phones.
	cam.fov=rad_to_deg(2.*atan(tan(deg_to_rad(29.5)*.5)*(1.+border.y/400.)))
	journal.queue_redraw()

var sun = DirectionalLight3D.new()
var cursor = Node3D.new()
var plants = Node3D.new()
var day = 1
var gold = 30
var seeds = 6
var cargo = 0
var field = {}
var task = null
var hud = CanvasLayer.new()
var info=""
var journal=preload("res://journal.gd").new()
var mouse_farming=false
var anchor=Vector3.ZERO
var selected=null
var clock = 8.0
var msg_time = 0.0
var save_path = "user://farm1.json"
var keep_backup=false
var testing = OS.has_feature("editor") and "--test" in OS.get_cmdline_user_args()

func tile(v):
	return str((v.z*7+v.x+3) as int)

var plots={}
var sounds=preload("res://sound.gd").new()
var furrow=preload("res://furrow.gd").new()
var focus=preload("res://plot_focus.gd").new()
var stick=preload("res://thumbstick.gd").new()
var touches={}
var pinching=false
var tap_pos=Vector2.ZERO
var tap_water_point=Vector2.INF
var light_mode=RenderingServer.get_current_rendering_method()=="gl_compatibility"
var mobile_ui=OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()

var t=0.
var preview=OS.has_feature("editor") and "--preview" in OS.get_cmdline_user_args()
var overview=false
var bank_out={}
var angling_here=false
var camera_target=Vector3.ZERO
var zoom=17.65
var angle=.246
var elevation=.552
var photo=false
var attributes=CameraAttributesPractical.new()

# Mobile batches span the small field. Keep the transforms per square, so
# replacing one crop only rebuilds the mesh/material pairs it touched.
var bed_parts={}
var bed_draws={}

func refresh_beds(which):
	var dirty={}
	for row in 5:
		for col in 7:
			var v=Vector3(col-3,0,row)
			if which!=null and which!=v:continue
			var tmp=Node3D.new()
			plant_square(tmp,v)
			var parts={}
			collect(tmp,Transform3D(Basis.IDENTITY,v),parts)
			tmp.free()
			for k in bed_parts.get(v,{}):dirty[k]=true
			for k in parts:dirty[k]=true
			bed_parts[v]=parts
	for k in dirty:
		var poses=[]
		for parts in bed_parts.values():
			if parts.has(k):poses.append_array(parts[k])
		var node=bed_draws.get(k)
		if poses.is_empty():
			if is_instance_valid(node):node.free()
			bed_draws.erase(k)
			continue
		if not is_instance_valid(node):
			node=MultiMeshInstance3D.new()
			node.material_override=k[1]
			var m=MultiMesh.new()
			m.mesh=k[0]
			m.transform_format=MultiMesh.TRANSFORM_3D
			node.multimesh=m
			plants.add_child(node)
			bed_draws[k]=node
		var mesh=node.multimesh
		if mesh.instance_count!=poses.size():mesh.instance_count=poses.size()
		for i in poses.size():mesh.set_instance_transform(i,poses[i])

func plant_square(a,v):
	var f=field.get(tile(v),[-2,false])
	field_art.plant(self,a,v,f)
	if WindowSeed.marked(self,tile(v)):WindowSeed.stake(self,a)
	var sender=Letters.marked(self,tile(v))
	if sender>=0:Letters.stake(self,a,sender)

func redraw(which=null):
	if compact:
		refresh_beds(which)
		return
	for x in range(-3,4):
		for z in 5:
			var v=Vector3(x,0,z)
			if which!=null and which!=v:continue
			if plots.has(v):plots[v].free()
			var a=group(plants,v)
			plots[v]=a
			plant_square(a,v)
			batch(a)

func say(t):
	info=t
	msg_time=3

# The title screen and the game must choose the same generation of a save.
func read_farm(path:String)->Array:
	if not FileAccess.file_exists(path):return []
	var parser=JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path))!=OK:return []
	var data=parser.data
	if not (data is Array and data.size() in [6,7] and data[4] is Dictionary):return []
	for i in [0,1,2,3,5]:
		if not _number(data[i]):return []
	if data[0]<1 or floor(data[0])!=data[0]:return []
	for plot in data[4].values():
		if not plot is Array or plot.size()<2 or not _number(plot[0]) or not plot[1] is bool:return []
		if plot.size()>2 and not CROP.has(plot[2]):return []
		if plot.size()>3 and not _number(plot[3]):return []
	if data.size()==7:
		var st=data[6]
		if not st is Dictionary or not _number(st.get("m")):return []
		if st.m<0 or st.m>24 or floor(st.m)!=st.m:return []
		if not st.get("choices") is Array or st.choices.size()!=int(st.m):return []
		for pick_id in st.choices:
			if not _number(pick_id):return []
		for key in ["stamps","last_stamp","sleep_until"]:
			if st.has(key) and not _number(st[key]):return []
		if not CROP.has(st.get("seed","seed")):return []
		for key in ["bag","look","shop","mine","friends","sites","stats"]:
			if st.has(key) and not st[key] is Dictionary:return []
	return data

func _number(value)->bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(value)

func _save_failed(msg:String)->bool:
	for suffix in [".tmp",".bak.tmp"]:
		var temp=save_path+suffix
		if FileAccess.file_exists(temp):DirAccess.remove_absolute(temp)
	say(msg)
	return false

func save_game(waking=false)->bool:
	var temp=save_path+".tmp"
	var file=FileAccess.open(temp,FileAccess.WRITE)
	if not file:return _save_failed("无法写入存档，请检查可用空间和权限")
	var to_write=story.duplicate()
	if bay and world_ready:to_write["footsteps"]=[-4.,-1.25] if waking else [hero.position.x,hero.position.z]
	var value=JSON.stringify([day,gold,seeds,cargo,field,clock,to_write])
	file.store_string(value)
	file.flush()
	var written=file.get_error()==OK
	file.close()
	if not written or FileAccess.get_file_as_string(temp)!=value:
		return _save_failed("写入未完成，请检查可用空间后重试")
	if read_farm(temp).is_empty():
		return _save_failed("存档内容异常，原进度已保留")
	if not keep_backup and FileAccess.file_exists(save_path):
		# A partial copy must never replace the last readable backup.
		var spare=save_path+".bak.tmp"
		if DirAccess.dir_exists_absolute(spare) or DirAccess.copy_absolute(save_path,spare)!=OK:
			return _save_failed("备份失败，请检查可用空间后重试")
		if FileAccess.get_file_as_bytes(save_path)!=FileAccess.get_file_as_bytes(spare) or read_farm(spare).is_empty():
			return _save_failed("备份校验失败，原文件已保留")
		if DirAccess.rename_absolute(spare,save_path+".bak")!=OK:
			return _save_failed("无法更新备份，原文件已保留")
	if DirAccess.rename_absolute(temp,save_path)!=OK:
		return _save_failed("无法更新存档，原进度已保留")
	keep_backup=false
	return true

func restore():
	field={"0":[2,false],"1":[1,false],"5":[2,false],"6":[2,false],"7":[2,false],"8":[1,false],"12":[2,false],"13":[2,false],"14":[1,false],"15":[0,true],"19":[1,false],"20":[1,false],"21":[0,true],"26":[0,true],"27":[0,true]}
	for path in [save_path,save_path+".bak"]:
		var data=read_farm(path)
		if data.is_empty():continue
		keep_backup=path!=save_path
		if data.size()==6 and not FileAccess.file_exists(save_path+".v03"):
			DirAccess.copy_absolute(path,save_path+".v03")
		day=int(data[0])
		gold=int(data[1])
		seeds=int(data[2])
		cargo=int(data[3])
		field=data[4]
		clock=data[5]
		if data.size()==7 and data[6] is Dictionary:
			story.merge(data[6],true)
			for key in ["m","stamps","last_stamp","sleep_until"]:story[key]=int(story[key])
			for i in story.choices.size():story.choices[i]=int(story.choices[i])
		return

func action(v):
	var k=tile(v)
	var f=field.get(k,[-2,false])
	var seed_id=f[2] if f.size()>2 else "seed"
	if f[0]>=CROP[seed_id][2]:return "收获"+CROP[seed_id][0]
	if f[0]==-2:return "锄地"
	if f[0]==-1:return "播种"+CROP[story.seed][0]
	if f[1]:return "已浇水，明天再来"
	return "浇水  ·  "+CROP[seed_id][0]+"  %d / %d"%[int(f[0]),int(CROP[seed_id][2])]

func act(v):
	if furrow.running and not furrow.can_work(self,v):
		cancel_tour()
		say("田格或种子有变化，先停一下")
		return
	follow_bed=null
	var need_water=story.m==1 and not story.wet
	var need_carrot=story.m==1 and cargo==0
	var planting=sow_plan.get(tile(v),story.seed)
	var k=tile(v)
	var before=market_snapshot()
	var old_plot=field.get(k,[]).duplicate()
	var extra=""
	var recipe_for_tour=""
	var collected=false
	var f=field.get(k,[-2,false])
	var seed_id=f[2] if f.size()>2 else "seed"
	var crops=CROP[seed_id]
	var motion_id=-2
	if f[0]==-2:
		field[k]=[-1,false]
		say("翻土   ·   "+CROP[planting][0] if tour else "再点这里种"+CROP[planting][0]+"，划过几格可以连种")
	elif f[0]==-1:
		if stock(planting)<=0:
			cancel_tour()
			say("种子用完了，点右上方的种子切换或去商店")
			return
		var tagged=WindowSeed.plant(self,k,planting)
		change_item(planting,-1)
		field[k]=[0,false,planting,0]
		motion_id=-1
		say("播下"+CROP[planting][0]+"种   ·   准备浇水" if tour else "种好了，划过几株幼苗可以一起浇水")
		var sender=Letters.attach(self,k,planting)
		if sender!="":say("插上信封旗，记住"+sender+"送的这一株。")
		if tagged:say("插上小鸡牌，记住何满送的这一株。")
	elif f[0]>=crops[2]:
		if story.m>=6 and day>story.last_stamp:
			story.stamps+=1
			story.last_stamp=day
		change_item(crops[1],1)
		extra="+1  "+crops[0]
		collected=true
		Orders.note(self,crops[1])
		story.stats[crops[1]]=int(story.stats.get(crops[1],0))+1
		var count=1+int(f[3]) if f.size()>3 else 1
		field[k]=[2,false,seed_id,count] if count<crops[3] else [-1,false]
		motion_id=2
		say(crops[0]+" +1"+("，两次浇水后可再摘" if count<crops[3] else "，可回收或继续种植"))
		var recipe=Letters.harvest(self,k,seed_id)
		recipe_for_tour=recipe
		if recipe!="":say("第一次摘到"+crops[0]+"，在田务的种子来信里看看"+recipe+"。")
		if WindowSeed.reap(self,k,seed_id):say("小鸡牌下的胡萝卜熟了，带面团去告诉何满吧。")
	else:
		if f[1] and story.wet:
			say("今天浇过水了，明早再来")
			return
		story.wet=true
		f[1]=true
		motion_id=0
		say("已浇水，本次生长还需 %d 晚"%[crops[2]-int(f[0])])
	if collected:story.today_pick=int(story.get("today_pick",0))+1
	if not save_game():
		market_restore(before)
		if old_plot.is_empty():field.erase(k)
		else:field[k]=old_plot
		cancel_tour()
		return
	if collected and recipe_for_tour!="" and tour:harvest_note="首摘完成，在田务的种子来信里看"+recipe_for_tour
	if extra:
		bonus_text=extra
		bonus_time=1.15
		bonus_at=v
	update_tip()
	sounds.play(["hoe","seed","water","water","ding"][motion_id+2])
	work_fx(v,motion_id,crops[1] if collected else planting)
	if tour:
		var more=sow_plan.has(k) and motion_id<0
		if collected and field[k][0]>=0 and working_all:more=true
		next_step_here=more
		if more:work_queue.push_front(v)
		else:completed_jobs+=1
	if collected and Orders.keep(self,crops[1])>0:
		var i=Orders.current(self)
		say("%s的菜篮   ·   自家采收 %d / %d"%[Orders.NAMES[i],Orders.fresh(self,i),Orders.NEED[i]])
	redraw(v)
	# Only a newly completed, saved errand can offer the next action.
	if (need_water and story.wet) or (need_carrot and cargo>0):
		if not tour and uses_stick() and nearby()==v:follow_bed=v
		if story.wet and cargo>0:say("水渗进土里了   ·   拆开许婆的信")
		elif guide!=null:
			if cargo>0:say("胡萝卜留好了   ·   再点「浇水」照料幼苗")
			else:say("幼苗浇好了   ·   再点「收获」留一根胡萝卜")

func command(n,offer={}):
	follow_bed=null
	if bay:bay.clear()
	cancel_tour()
	selected=null
	task=null
	dst=hero.position
	match n:
		0:
			if gold<5:
				say("金币不足，先卖掉收成吧")
				return
			gold-=5
			seeds+=1
			say("胡萝卜种子 +1")
		1:
			var sold=sellable("carrot") if story.m in [1,2] else cargo
			say("卖出 %d 根，收入 %d 金币"%[sold,sold*14]+("，为任务留 1 根" if sold<cargo else ""))
			gold+=sold*14
			cargo-=sold
		2:
			var backup=[day,clock,field.duplicate(true),story.duplicate(true),gold,cargo]
			if not preload("res://porch_basket.gd").settle(self,offer):
				say("菜筐里的食材有变化，重新装一下吧")
				return
			story.erase("overnight_bed")
			for key in field:
				var f=field[key]
				if f[1]:
					note_growth(key,f)
					f[0]+=1
					f[1]=false
			mouse_farming=false
			day+=1
			var paid=preload("res://packet_service.gd").settle(self)
			story.today_pick=0
			story.start_gold=gold
			flock.D.settle(self)
			if (day-1)%5==3:
				for f in field.values():
					if f[0]>=0 and f[0]<CROP[f[2] if f.size()>2 else "seed"][2]:f[1]=true
			if book:book.FLOW.irrigate(self)
			clock=8
			if bay:bay.outing.arrive(self)
			if not save_game(true):
				day=backup[0]
				clock=backup[1]
				field=backup[2]
				story=backup[3]
				gold=backup[4]
				cargo=backup[5]
				say("保存失败，仍停留在今天")
				return
			unfinished.clear()
			hero.position=Vector3(-4,.02,-1.25)
			body.rotation.y=.33
			dst=hero.position
			if bay:bay.new_day()
			if channels:channels.refresh()
			redraw()
			update_tip()
			if story.m==3 or story.m==23:say("书桌上有新的回信")
			elif not tea.mail(self).is_empty():say("早安！风铃下有茶后信，点手账里的风铃看看。")
			elif story.get("canal",{}).get("auto",false):say(preload("res://duck_round.gd").report(self))
			else:say("早安！浇过水的作物长大了")
			if book and story.m>=3:book.place_gift()
			if book:
				season_palette()
				book.morning()
			if paid>0:say("江渡捎来 %d 金。到手账的船单看回信。"%paid)
			var tides=story.get("tides",{})
			if int(tides.get("postmark",{}).get("day",-5))+1==day and story.m>11:
				say(("船款 %d 金。"%paid if paid else "")+"船上寄来五封信，打开手账看「五户回邮」。")
			elif int(tides.get("pool",{}).get("due",-1))==day:
				say(("船款 %d 金。"%paid if paid else "")+"潮池里有珠光了。手账的沿途旧物能标出潮池。")
			elif story.m>=17 and book:
				var graft=book.GARDEN.tree(self)
				if int(graft.get("birds",graft.get("due",-1)))==day:
					say(("船款 %d 金。"%paid if paid else "")+("白鹭来了。去七号树下看一眼吧。" if graft.has("birds") else "七号树的橘子熟了。手账可以标出苗圃。"))
		3:say("进度已保存")
	sounds.play(["coin","coin","ding","seed"][n],-15.,[.75,1.,.667,1.1][n])
	if n!=2:save_game()

func _ready():
	if testing or preview or qa or showcase:
		if "--boy" in OS.get_cmdline_user_args():profile.gender="男"
		_begin(profile)
		return
	registry=preload("res://enroll.gd").new()
	registry.entered.connect(_begin,CONNECT_DEFERRED)
	add_child(registry)

func _begin(p):
	profile=p
	if registry:
		registry.queue_free()
		registry=null
	save_path="user://farm%d.json"%int(p.get("slot",1))
	avatar_gender=p.gender
	add_child(sounds)
	sounds.enabled=not (testing or preview)
	if testing or preview or qa or showcase:
		save_path="user://test.json" if testing else "user://test_bay.json"
		if not testing:
			field={"0":[2,false],"1":[1,false],"5":[2,false],"6":[2,false],"7":[2,false],"8":[1,false],"12":[2,false],"13":[2,false],"14":[1,false],"15":[0,true],"19":[1,false],"20":[1,false],"21":[0,true],"26":[0,true],"27":[0,true]}
	else:
		var fresh=not FileAccess.file_exists(save_path) and not FileAccess.file_exists(save_path+".bak")
		restore()
		if fresh:story.minimal=true
	world()
	flock.ready(self)
	if not story.has("start_gold"):story.start_gold=gold
	outfit=story.get("look",{})
	farmer()
	add_child(plants)
	redraw()
	add_child(cursor)
	for i in 4:
		var a=group(cursor)
		a.rotation.y=i*PI/2
		box(a,.48,.16,.346,.048,.047,.305,"*fff297")
		box(a,.346,.16,.48,.305,.047,.048,"*fff297")
	add_child(cam)
	cam.fov=29.5
	cam.size=12.8
	cam.attributes=attributes
	attributes.dof_blur_far_enabled=not light_mode
	attributes.dof_blur_near_enabled=not light_mode
	attributes.dof_blur_amount=.14
	attributes.dof_blur_near_transition=3.5
	attributes.dof_blur_far_transition=6.1
	update_camera(1.)
	add_child(sun)
	sun.rotation_degrees=Vector3(-52,-34,0)
	sun.shadow_enabled=true
	if compact:
		sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
		get_viewport().scaling_3d_scale=.82
		Engine.max_fps=40
	sun.light_color=Color("fff1d6")
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fff5ed")
	env.ambient_light_energy=.52
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=.68 if light_mode else .8
	env.ssao_enabled=not light_mode
	env.ssao_radius=.75
	env.ssao_intensity=3.1
	env.glow_enabled=not light_mode
	env.glow_intensity=.186
	env.fog_enabled=true
	env.fog_density=.00178
	env.fog_light_color=Color("ffe7bd")
	env.fog_sky_affect=0
	sun.shadow_normal_bias=.21
	sun.shadow_bias=.036
	sun.shadow_blur=1.64
	sun.shadow_opacity=.88
	sun.directional_shadow_max_distance=34 if compact else 43
	cam.environment=env
	add_child(hud)
	hud.add_child(journal)
	world_ready=true
	get_viewport().size_changed.connect(fit_field)
	frame_field()
	if not testing:
		book=preload("res://correspondence.gd").new()
		book.game=self
		add_child(book)
		book.apply_options()
		bay=preload("res://bay.gd").new(self)
		bay.rain.setup(self)
		channels=load("res://drip_world.gd").new()
		add_child(channels)
		channels.setup(self)
		var seventh=preload("res://seventh_tree.gd").new()
		add_child(seventh)
		seventh.setup(self)
		update_tip()
		var climate=load("res://farm_atmosphere.gd").new()
		climate.game=self
		climate.name="GardenWeather"
		add_child(climate)
		var summer=preload("res://summer_garden.gd").new()
		add_child(summer)
		summer.setup(self)
		season_palette()
		refresh_decor()
		if story.m>=3:book.place_gift()
		if not (preview or qa or showcase):
			var pos=story.get("footsteps",[])
			if pos is Array and pos.size()==2 and typeof(pos[0]) in [TYPE_FLOAT,TYPE_INT] and typeof(pos[1]) in [TYPE_FLOAT,TYPE_INT]:
				var at=Vector2(pos[0],pos[1])
				if at.is_finite() and at.length()<80 and bay.can_walk(at):
					hero.position=bay.flat(at)
					dst=hero.position
					bay.sync(0.)
					update_camera(1.)
			if book.parcel_person()>=0:book.story_mark()
		if qa or showcase:book.call_deferred("test_path",showcase)
	if story.m==0:msg_time=0
	if testing:
		var v=Vector3.ZERO
		for i in 3:act(v)
		command(2)
		restore()
		assert(field["3"][0]==1)
		act(v)
		command(2)
		act(v)
		command(1)
		command(0)
		restore()
		assert(gold==39 and seeds==6 and cargo==0 and day==3)
		var old_path=save_path
		save_path="user://qa_v03_backup.json"
		var legacy=FileAccess.open(save_path,FileAccess.WRITE)
		legacy.store_string(JSON.stringify([day,gold,seeds,cargo,field,clock]))
		legacy.close()
		restore()
		assert(FileAccess.file_exists(save_path+".v03"))
		assert(save_game())
		assert(save_game())
		var broken=FileAccess.open(save_path,FileAccess.WRITE)
		broken.store_string("bad")
		broken.close()
		gold=0
		restore()
		assert(gold==39 and keep_backup)
		assert(save_game())
		assert(JSON.parse_string(FileAccess.get_file_as_string(save_path+".bak"))[1]==39)
		save_path=old_path
		print("LEGACY_BACKUP_OK")
		for x in range(-3,4):
			for z in 5:
				var q=Vector3(x,0,z)
				assert(pick(cam.label_at(q+Vector3.UP*.1))==q)
		var press=InputEventScreenTouch.new()
		press.position=journal.points[0]
		press.pressed=true
		_input(press)
		press.pressed=false
		_input(press)
		assert(gold==34 and seeds==7)
		press.position=cam.label_at(Vector3(1,.1,2))
		press.pressed=true
		_input(press)
		press.pressed=false
		_input(press)
		assert(task==Vector3(1,0,2))
		var touch2=InputEventScreenTouch.new()
		touch2.index=1
		touch2.position=Vector2(300,300)
		touch2.pressed=true
		press.pressed=true
		_input(press)
		_input(touch2)
		var drag=InputEventScreenDrag.new()
		drag.index=1
		drag.position=Vector2(175,250)
		_input(drag)
		assert(zoom<17.65)
		print("TOUCH_AND_35_TILES_OK")
		print("FARM_TEST_OK")
		get_tree().quit()

func soil_point(m):
	return Plane(Vector3.UP,.1).intersects_ray(cam.ray_start(m),cam.ray_direction(m))

func pick(m=get_viewport().get_mouse_position()-cam.margin):
	var p=soil_point(m)
	if p==null:return Vector3(-50,0,-50)
	return Vector3(round(p.x),0,round(p.z))

func valid(v):
	return abs(v.x)<=3 and v.z>=0 and v.z<5

func uses_stick():
	var mode=story.get("controls","auto")
	return mode=="stick" or (mode=="auto" and mobile_ui)

func release_controls():
	focus.clear_view(self)
	focus.reset()
	raft_view.pointer=-9
	furrow.reset()
	if furrow.running:cancel_tour()
	if bay and not bay.route.is_empty():
		bay.clear()
		dst=hero.position
	stick.reset()
	touches.clear()
	pinching=false
	journal.down=-1
	journal.hot=-1

func nearby():
	# Select the square underfoot, allowing a little leeway along the field edge.
	var p=hero.position
	# Tap-to-walk stops just behind the requested bed. Keep the same
	# target for the next hand action until the farmer starts to move.
	if selected!=null and valid(selected) and absf(p.x-selected.x)<.02 and absf(p.z-selected.z+.556)<.02:return selected
	var v=Vector3(clampf(round(p.x),-3,3),0,clampf(round(p.z),0,4))
	return v if maxf(absf(p.x-v.x),absf(p.z-v.z))<=.81 else null

func at_intake():
	return bay and book.FLOW.at_spout(self) and (nearby()==null or hero.position.x>3.49)

# One decision for both the illustrated button and its release event.
func hand_target():
	if at_intake():return ["调水","intake"]
	var v=nearby()
	if bay and bay.stoop.D.at(self) and v==null:return ["小摊","stall"]
	if bay:
		var door=bay.nearby_door()
		if not door.is_empty():return ["进屋","door",door]
	var bird=flock.near(self)
	if bird>=0:return ["照料","bird",bird]
	if v!=null:
		if follow_bed==v and uses_stick() and story.m==1 and bay.active=="A" and journal.guiding() and task==null:
			if story.wet and cargo>0:return ["读信","letter"]
			if guide!=null:return [action(guide).left(2),"lesson",guide]
		return [action(v).left(2),"plot",v]
	if bay and bay.active=="A":
		var person=bay.residents.closest(bay,1.55)
		if not person.is_empty() and bay.at_point(person):return ["交谈","point",person]
		if story.m==0:return ["读信","letter"]
		if story.m==1 and guide!=null and journal.guiding() and hero.position.distance_to(bay.porch.point.pos)>=1.:
			return [action(guide).left(2),"lesson",guide]
		if bay.porch.status=="waiting" and bay.at_point(bay.porch.point):return ["迎客","point",bay.porch.point]
	if bay:
		var close=bay.nearest()
		if not close.is_empty() and bay.at_point(close):return ["互动","point",close]
	return ["互动","none"]

func hand_action():
	return hand_target()[0]

func hand_identity():
	var item=hand_target()
	match item[1]:
		"door","point":return bay.hand_token(item[2],false)
		"plot","lesson":return tile(item[2])+"/"+action(item[2])+"/"+str(story.seed)
		"bird":return "bird/"+str(item[2])
	return item[1]

func tend_here():
	if busy>0.:return
	var item=hand_target()
	match item[1]:
		"intake":book.FLOW.water(book)
		"stall":bay.stoop.open(bay)
		"door","point":bay.interact(item[2])
		"bird":flock.show_panel(bay,item[2])
		"letter":
			follow_bed=null
			book.open_page(0)
		"lesson":
			if task==null:walk_to(item[2])
		_:
			if bay:bay.clear()
			cancel_tour()
			task=null
			mouse_farming=false
			dst=hero.position
			if item[1]=="plot":
				selected=item[2]
				act(selected)
			else:
				stick.reset()
				say("走近作物、街坊或门口，再按互动")

func first_bed(water):
	if story.m!=1 or (story.wet if water else cargo>0):return null
	if water:
		var jobs=todo()[1]
		return jobs.front() if not jobs.is_empty() else null
	return guide if guide!=null and action(guide).begins_with("收获") else null

func morning_bed():
	if clock>=12. or story.m<2:return null
	var r=story.get("overnight_bed",{})
	if not r is Dictionary or int(r.get("day",-1))!=day:return null
	var key=str(r.get("key",""))
	if not field.has(key):return null
	var f=field[key]
	if f[0]!=r.stage or f[1] or (f[2] if f.size()>2 else "seed")!=r.crop:return null
	var idx=int(key)
	return Vector3(idx%7-3,0,idx/7)

func note_growth(key,f):
	var crop=f[2] if f.size()>2 else "seed"
	if f[0]<0 or f[0]>=CROP[crop][2]:return
	var mature=f[0]+1>=CROP[crop][2]
	var previous=story.get("overnight_bed",{})
	if not previous.is_empty() and (previous.ripe or not mature):return
	story.overnight_bed={"day":day+1,"key":key,"stage":int(f[0])+1,"crop":crop,"ripe":mature}

func trigger(n):
	if n in [55,56,57]:
		if busy>0. or task!=null or bay.active!="A" or not journal.guiding():return
		var target=morning_bed() if n==57 else first_bed(n==56)
		if target!=null:walk_to(target)
		elif n==55:say("胡萝卜已经留好了" if cargo>0 else "还没有成熟的胡萝卜，先种一根吧")
		elif n==56:say("今天浇过水了" if story.wet else "先播种，等有幼苗再浇水")
		return
	if n>=30 and bay:
		bay.trigger(n)
		return
	if n==23 and book:
		book.open_page(15)
		return
	if n==22 and book:
		if story.m==1 and guide!=null:
			if bay.active=="A":say("点田里的收获或浇水标记，也可以走近再互动")
			else:book.back_home()
		elif story.m==2 and (cargo>0 or book.parcel_person()>=0):
			book.story_mark()
		elif story.m in [1,2] and cargo==0:
			book.open_page(18)
		elif preload("res://south_print.gd").pending(self):
			if preload("res://launch_lights.gd").reach(bay):
				if clock<18.:preload("res://south_print.gd").show_card(self,false)
				else:book.back_home()
			else:preload("res://pocket_routes.gd").open(bay)
		elif story.sleep_until>day:
			book.back_home()
		else:book.open_page(0)
		return
	if n==21 and book:
		var old=story.get("minimal",false)
		story.minimal=not old
		if not save_game():story.minimal=old
		journal.queue_redraw()
		return
	if n==20 and book:
		book.lights.show(book)
		return
	if n==19 and book:
		if bay and bay.fish_here():return
		book.port_log.show_log(book)
		return
	if n==18:
		tend_here()
		return
	if n==17:
		if guide!=null:walk_to(guide)
		return
	if book and n==15:
		book.open_page(17)
		return
	if book and n==16:
		if tour:
			cancel_tour()
			say("已暂停，回「画田播种」可接着画" if not unfinished.is_empty() else "已暂停，已完成的田务会保留")
		else:book.open_page(18)
		return
	if n==2 and book:
		book.open_page(19)
		return
	if book and n in [0,1,10]:
		book.open_page(6 if n==10 else 4+n)
		return
	if n>=11 and book:
		book.open_page(n-4)
		return
	if n>=7 and book:
		book.open_page(n-7)
		return
	if n in [0,1,2,3]:command(n)
	if n==4:
		mouse_farming=false
		overview=not overview
	if n==5:
		release_controls()
		photo=not photo
		if not photo:angle=.246
	if n==6:
		sounds.muted=not sounds.muted
		story["mute"]=sounds.muted
		save_game()
		say("静音" if sounds.muted else "声音开启")

var raft_view=preload("res://raft_view.gd").new()
func _input(e):
	e=cam.local_event(e)
	if raft_view.active:
		raft_view.input(self,e)
		get_viewport().set_input_as_handled()
		return
	if not world_ready or locked:return
	if furrow.owner!=furrow.IDLE:
		if e is InputEventKey and e.pressed and not e.echo:
			release_controls()
			if e.keycode==KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				return
		elif e is InputEventScreenTouch and e.pressed and e.index!=furrow.owner:
			furrow.reset()
			pinching=true
			journal.down=-1
		elif furrow.owner==furrow.MOUSE and e is InputEventMouse and e.device!=InputEvent.DEVICE_ID_EMULATION:
			if e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT:
				furrow.drag(self,e.position)
			elif e is InputEventMouseButton and not e.pressed and not e.canceled and e.button_index==MOUSE_BUTTON_LEFT:
				furrow.release(self,e.position)
			else:furrow.reset()
			get_viewport().set_input_as_handled()
			return
	if e is InputEventScreenTouch:mobile_ui=true
	if not photo and uses_stick() and stick.consume(e):
		if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:
			if bay:bay.clear()
			cancel_tour()
			task=null
			selected=null
			mouse_farming=false
			dst=hero.position
		get_viewport().set_input_as_handled()
		return
	if e is InputEventScreenTouch:
		if e.pressed and not e.canceled:
			touches[e.index]=e.position
			if touches.size()==1:
				tap_pos=e.position
				journal.down=journal.hit(tap_pos)
				journal.hot=journal.down
				if journal.down==18:focus.begin(self,e)
				tap_water_point=Vector2.INF
				if journal.down<0 and not pinching:
					# The camera is still easing after the thumb leaves the stick.
					# Remember the visible water, but only cast on a confirmed tap.
					if not furrow.begin(self,e.index,tap_pos) and not photo and bay and not (bay.active=="A" and valid(pick(tap_pos))):
						tap_water_point=bay.coast.water_under(bay,tap_pos)
			else:
				pinching=true
				journal.down=-1
		else:
			if not touches.has(e.index):return
			touches.erase(e.index)
			if focus.release(self,e):pass
			elif furrow.owner==e.index:
				if pinching or e.canceled:furrow.reset()
				else:furrow.release(self,e.position)
			elif not pinching and not e.canceled and tap_pos.distance_to(e.position)<39:
				var n=journal.hit(e.position)
				if n>=0 and journal.matches_press(n):trigger(n)
				elif n<0 and journal.down<0:
					if photo:trigger(5)
					elif bay and tap_water_point.is_finite():bay.coast.tap_at(bay,tap_water_point)
					else:tap_world(e.position,false)
			if touches.is_empty():
				pinching=false
				journal.down=-1
				journal.hot=-1
	if e is InputEventScreenDrag and touches.has(e.index):
		if tap_water_point.is_finite() and tap_pos.distance_to(e.position)>=39:
			journal.down=bay.street.CANCELLED
		focus.drag(self,e)
		if e.index==furrow.owner:furrow.drag(self,e.position)
		var old=touches[e.index]
		touches[e.index]=e.position
		if touches.size()==2:
			var other=touches.values()[1] if touches.keys()[0]==e.index else touches.values()[0]
			bed_camera=false
			zoom=clampf(zoom*maxf(10.,old.distance_to(other))/maxf(10.,e.position.distance_to(other)),8.5,24.)
			overview=false
			mouse_farming=false
		elif photo:angle=clampf(angle-e.relative.x*.004,-.75,.8)

func _unhandled_input(e):
	e=cam.local_event(e)
	if not world_ready or locked:return
	if e is InputEventKey and e.pressed and not e.echo:
		if bay and not photo and bay.ducks.key(bay,e.keycode):return
		if bay and bay.ducks.immersed() and e.keycode not in [KEY_M,KEY_P]:return
		if bay and not photo and bay.guiding() and bay.trail.arrived and e.keycode in [KEY_E,KEY_SPACE,KEY_ENTER]:
			bay.trigger(34)
			return
		if bay and not photo and story.m>=2 and e.keycode==KEY_Z:
			bay.trigger(53)
			return
		if book and not photo and e.keycode==KEY_Q:
			trigger(19)
			return
		if book and not photo and e.keycode==KEY_Y:
			book.tea_page()
			return
		if book and not photo and e.keycode==KEY_U:
			trigger(20)
			return
		if bay and not photo and e.keycode in [KEY_M,KEY_TAB]:
			book.open_page(1)
			return
		if bay and bay.active!="A" and not photo:
			match e.keycode:
				KEY_E,KEY_SPACE,KEY_ENTER:
					bay.trigger(32)
					return
				KEY_ESCAPE:
					if bay.route.is_empty():book.back_home()
					else:bay.trigger(30)
					return
		var keymap={KEY_K:20,KEY_B:18,KEY_F:17,KEY_I:7,KEY_G:8,KEY_T:1,KEY_C:10,KEY_H:3,KEY_R:11,KEY_L:12,KEY_ESCAPE:7}
		if keymap.has(e.keycode) and book and not photo:
			book.open_page(keymap[e.keycode])
			return
	if e is InputEventMouseButton and e.device==InputEvent.DEVICE_ID_EMULATION:return
	if e is InputEventKey and e.pressed and e.keycode==KEY_J and book:
		book.open_page(0)
		return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index!=MOUSE_BUTTON_LEFT:
			mouse_farming=false
			bed_camera=false
		if e.button_index==MOUSE_BUTTON_WHEEL_UP:
			zoom=max(8.5,zoom-1.15)
			overview=false
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom=min(24.,zoom+1.15)
		if e.button_index==MOUSE_BUTTON_RIGHT:overview=not overview
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_M:trigger(6)
			KEY_N:trigger(2)
			KEY_V:
				mouse_farming=false
				overview=not overview
			KEY_P:trigger(5)
			KEY_E:
				if bay and bay.active=="A":
					if journal.at_pin():bay.trail.use(bay)
					elif hand_target()[1]!="none" or not bay.fish_here():tend_here()
					return
				if at_intake() or flock.near(self)>=0:
					tend_here()
					return
				if bay and bay.nearby_door().is_empty() and bay.fish_here():return
				if bay and not bay.nearby_door().is_empty():
					tend_here()
					return
				if bay:bay.clear()
				cancel_tour()
				var v=selected if selected!=null else Vector3(round(hero.position.x),0,round(hero.position.z))
				if valid(v):act(v)
			KEY_ESCAPE:
				photo=false
				mouse_farming=false
				overview=false
				zoom=17.65
				angle=.246
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		if photo:trigger(5)
		elif not furrow.begin(self,furrow.MOUSE,e.position):tap_world(e.position)

func tap_world(m,check_water=true):
	var v=pick(m)
	if not valid(v):bed_camera=false
	if not bay or (valid(v) and bay.active=="A"):
		walk_to(v)
		return
	if check_water and bay.tap_water(m):return
	var ray=cam.ray_start(m)
	var dir=cam.ray_direction(m)
	var p=Plane(Vector3.UP,.05).intersects_ray(ray,dir)
	if p==null:return
	var surface=bay.flat(bay.xz(p))
	if surface.y>.15:p=Plane(Vector3.UP,surface.y).intersects_ray(ray,dir)
	if p!=null:bay.navigate(bay.xz(p))

func walk_to(v,from_queue=false):
	follow_bed=null
	bed_camera=from_queue or (bed_camera and valid(v))
	if bay:
		if bay.active!="A":
			cancel_tour()
			book.back_home()
			return
		bay.clear()
	if not from_queue:
		stick.reset()
		cancel_tour()
	if not overview and not mouse_farming:
		anchor=camera_target
	mouse_farming=zoom>=16. and valid(v) and not overview
	selected=null
	task=v if valid(v) else null
	dst=Vector3(clamp(v.x,-5.37,5.31),0.,clamp(v.z,-1.49,5.1))
	if task!=null:
		dst.z-=.556
	dst.y=.021 if dst.z<-.5 or dst.z>4.5 or abs(dst.x)>3.5 else .121

# Look over foreground crowns when approaching a bank. Keep the same
# horizontal bearing so a held stick still points in the direction of travel.
var last_eye=Vector4.INF
var last_friend=Vector2.INF
var bank_pitch=0.
var crown_focus=0.
func shore_pitch(pitch,yaw):
	var eye=Vector4(hero.position.x,hero.position.z,pitch,yaw)
	var guest=Vector2.INF
	if bay.outing.partner>=0:guest=bay.residents.all[bay.outing.partner].at
	if eye==last_eye and guest==last_friend:return bank_pitch
	last_friend=guest
	last_eye=eye
	var at=Vector2(hero.position.x,hero.position.z)
	var axis=Vector2(sin(yaw),cos(yaw))
	var result=pitch
	var centres=[at]
	if guest.is_finite() and guest.distance_to(at)<2.85:centres.append(guest)
	for spot in centres:
		for trees in [tree_centres,bay.COUNTRY._trees,bay.village_canopies]:
			for tree in trees:
				var d=Vector2(tree.x,tree.y)-spot
				if d.length_squared()>105.:continue
				var front=d.dot(axis)
				if front<=.15:continue
				var k=tree.z
				var cross=1.-smoothstep(1.*k,2.27*k,absf(d.cross(axis)))
				if cross<.01:continue
				var roof=atan2(4.46*k-.19,maxf(.5,front-.91*k))
				var desired=clampf(roof,pitch,1.04)
				result=maxf(result,lerpf(pitch,desired,cross*smoothstep(.15,1.4,front)))
	bank_pitch=result
	return result

var lane_active=false
func lane_off():
	if lane_active:
		RenderingServer.global_shader_parameter_set("lane_eye",Vector4.ZERO)
		lane_active=false

func lane_mark(view:Transform3D,p:Vector3,r:float)->Vector4:
	var v=view*p
	return Vector4(v.x,v.y,-v.z,r)

func lane_view():
	if locked or overview or photo or mouse_farming or bed_camera or not bay or bay.ducks.lens>0. or preview:
		lane_off()
		return
	var view=cam.global_transform.affine_inverse()
	var eye=cam.global_position
	var friend=Vector4.ZERO
	var turn=Vector4.ZERO
	var i=flock.D.leader(self)
	if i>=0 and is_instance_valid(flock.actors[i]) and flock.actors[i].visible:
		friend=lane_mark(view,flock.actors[i].global_position+Vector3.UP*.45,1.03)
	if bay.guiding() and not bay.trail.arrived:
		var here=bay.xz(hero.position)
		var ahead=bay.trail.arrow_at(bay,here,bay.trail.bearing(bay))
		turn=lane_mark(view,ahead+Vector3.UP*.15,1.14)
	RenderingServer.global_shader_parameter_set("lane_walker",lane_mark(view,hero.position+Vector3.UP,1.55))
	RenderingServer.global_shader_parameter_set("lane_friend",friend)
	RenderingServer.global_shader_parameter_set("lane_turn",turn)
	RenderingServer.global_shader_parameter_set("lane_eye",Vector4(eye.x,eye.y,eye.z,1.))
	lane_active=true

func update_camera(dt):
	# Keep projected plot boundaries still while the finger is down.
	if furrow.owner!=furrow.IDLE:return
	var target=hero.position+Vector3(0,.443,.426+smoothstep(12.,18.,zoom)*.617)
	if mouse_farming:
		target=anchor
		var screen=cam.label_at(hero.position+Vector3.UP*.87) if cam.position.length()>1. else Vector2(640,400)
		if not Rect2(111,93,990,600).has_point(screen):
			mouse_farming=false
			target=hero.position+Vector3(0,.41,.55)
	var dist=zoom
	var yaw=angle
	var pitch=.4+.219*clampf((zoom-8.5)/11.,0.,1.)
	# The distance from the beds is continuous even at a district boundary.
	# Keep authored views independent of the walking camera.
	var stroll=bay!=null and not (overview or photo or mouse_farming or bed_camera) and bay.ducks.lens<=0. and bank_out.is_empty()
	var q=hero.position
	var spread=maxf(absf(q.x)-3.5,absf(q.z-1.78)-2.)
	var away=smoothstep(-.25,4.9,spread) if stroll else (1. if bay and bay.active!="A" else 0.)
	target.z-=.63*away
	dist*=1.+.095*away
	pitch+=.074*away
	if bay and not overview and not photo and not mouse_farming:
		var east=smoothstep(1.8,4.55,q.x)*(1.-smoothstep(5.,9.4,q.x))*(1.-smoothstep(3.6,7.,absf(q.z-1.78)))
		var near=maxf(smoothstep(.35,2.1,spread),east)
		if near>0.:pitch=lerpf(pitch,shore_pitch(pitch,yaw),near)
		pitch=lerpf(pitch,maxf(.98,pitch),east)
	if bay and not overview and not photo:
		var face_lift=bay.choice.angle(bay,dt)
		pitch=lerpf(pitch,maxf(pitch,.88),face_lift)
		yaw+=.62*bay.choice.swing
	if overview:
		target=Vector3(0,.26,.52) if not bay or bay.active=="A" else hero.position+Vector3(0,.4,.26)
		dist=24.4
		yaw=.217
		pitch=.767
	if bay and bay.ducks.lens>0. and not overview and not photo and not mouse_farming:
		var frame=bay.ducks.frame(self)
		var f=bay.ducks.lens
		target=target.lerp(frame[0],f)
		dist=lerpf(dist,frame[1],f)
		pitch=lerpf(pitch,frame[2],f)
		yaw=lerp_angle(yaw,frame[3],f)
	if bay and bay.ducks.state=="lead" and bay.ducks.focused() and not overview and not photo:
		var duck=bay.ducks.team[0]
		var stretch=clampf(duck.position.distance_to(hero.position)-1.,0.,1.)
		target=target.lerp(duck.position+Vector3.UP*.65,(.2+.12*stretch)*(1.-smoothstep(2.93,4.1,duck.position.distance_to(hero.position))))
		pitch=maxf(pitch,.83)
		dist+=.52*stretch
	if not bed_camera and not mouse_farming and not overview and not photo and bay and zoom>14.:
		var reach=(1.-smoothstep(-.85,1.92,spread))*smoothstep(14.,15.,zoom)
		target=target.lerp(Vector3(0.,.34,1.91),reach*.38)
		pitch=lerpf(pitch,.81,reach)
	if bed_camera and (not bay or bay.active!="A" or bay.guiding() or not bay.route.is_empty() or nearby()==null and not tour):bed_camera=false
	if bed_camera and not overview and not photo:
		# Keep all 35 beds on screen, even while working at the near edge.
		target=Vector3(0.,.34,1.91)
		dist=clampf(zoom*.877,15.3,20.)
		pitch=.916
	if focus.held() and not overview and not photo and bank_out.is_empty():
		var lift=smoothstep(.22,.56,focus.elapsed)
		pitch=lerpf(pitch,1.04,lift)
		target=target.lerp(focus.base+Vector3.UP*.18,lift)
		dist=lerpf(dist,clampf(dist,10.,14.5),lift)
	if stroll and bay.active=="F" and not focus.held():
		var shore=hero.position.z-24.
		var view=smoothstep(1.6,4.1,shore)*(1.-smoothstep(3.3,6.8,absf(hero.position.x-20.53)))*smoothstep(17.58,17.98,clock)*(1.-smoothstep(19.02,19.38,clock))
		target.z+=view*2.19
		pitch=lerpf(pitch,.84,view)
		dist=lerpf(dist,maxf(11.4,dist),view)
	var weight=1.-exp(-dt*8)
	if not bank_out.is_empty():
		bank_out.time+=dt
		var k=smoothstep(0.,.41,bank_out.time)
		target=bank_out.at.lerp(target,k)
		dist=lerpf(bank_out.dist,dist,k)
		yaw=lerp_angle(bank_out.yaw,yaw,k)
		pitch=lerpf(bank_out.pitch,pitch,k)+sin(PI*k)*.141
		weight=1.
		if k>=1.:bank_out.clear()
	# Follow horizontal travel promptly without speeding up orbit and zoom.
	var follow=1.-exp(-dt*15.) if stroll else weight
	var pivot=camera_target.lerp(target,follow)
	var correction=pivot-camera_target.lerp(target,weight)
	camera_target=pivot
	elevation=lerpf(elevation,pitch,weight)
	var off=Vector3(sin(yaw)*cos(elevation),sin(elevation),cos(yaw)*cos(elevation))
	cam.position=cam.position.lerp(target+off*dist,weight)+correction
	cam.look_at(camera_target)
	focus.reveal(self)
	# Trees and some tall shop fronts can still cover a moving hat at the
	# maximum camera elevation. Request the depth pass only along these paths.
	var covered=elevation>.76 or (hero.position.z< -4. and hero.position.z> -11.8 and absf(hero.position.x)<7.)
	lane_view()
	trace_walker(covered and not (photo or overview or bed_camera or locked))
	attributes.dof_blur_far_distance=dist+2.6
	crown_focus=lerpf(crown_focus,1. if covered and not (photo or overview) else 0.,weight)
	attributes.dof_blur_near_distance=maxf(1.,dist-3.25-4.92*crown_focus)
	attributes.dof_blur_amount=.035 if overview else .165

var parcel_bag=preload("res://skillet_bag.gd").new()

func move_angle():
	var facing=.217 if overview else angle
	if bay and absf(bay.choice.swing)>.01 and not overview:
		var axis=cam.global_basis.x
		facing=atan2(-axis.z,axis.x)
	return facing

func _process(dt):
	if raft_view.active:
		raft_view.step(self,dt)
		return
	if world_ready and bay and locked:bay.rain.tick(self,dt)
	if not world_ready or locked:return
	if preview:
		var frame=Engine.get_process_frames()
		if frame in [15,30,45,60] and not OS.get_environment("FARM_PREVIEW_DIR").is_empty():
			var path=OS.get_environment("FARM_PREVIEW_DIR")+"/view"+str(frame)+".png"
			get_viewport().get_texture().get_image().save_png(path)
			if frame==15:
				zoom=9.1
				photo=true
			if frame==30:
				overview=true
				photo=false
			if frame==45:
				overview=false
				clock=20.4
				zoom=15.
				photo=true
			update_camera(1.)
		if frame>=61:get_tree().quit()
	bonus_time=maxf(0.,bonus_time-dt)
	if tour and task==null and busy<=0.:advance_tour()
	t+=dt
	clock=min(21.0,clock+dt*.02167)
	var night=smoothstep(16.5,20.5,clock)
	breathe(t,dt,night)
	var amber=smoothstep(15.35,17.6,clock)*(1.-smoothstep(18.,19.9,clock))
	if int(day)%5==4:amber*=.25
	sun.light_energy=lerpf(.775 if light_mode else .935,.096,night)*(1.-.09*amber)
	sun.light_color=Color("ffedcf").lerp(Color("ff914f"),smoothstep(15.,18.5,clock))
	sun.rotation_degrees=Vector3(-44.-sin((clock-8)*.314)*15.,clock*7-110,0)+Vector3(16.,-29.,0.)*amber
	cam.environment.ambient_light_color=Color("e9f2ff").lerp(Color("7796d1"),night).lerp(Color("afbde7"),.67*amber)
	cam.environment.ambient_light_energy=lerpf(.54,.39,night)
	cam.environment.fog_light_color=Color("fff0cd").lerp(Color("688dcc"),night).lerp(Color("ffa572"),amber*.73)
	focus.tick(self,dt)
	msg_time-=dt
	var v=pick()
	if tour and busy>0. and selected!=null:v=selected
	elif mobile_ui or uses_stick():
		v=task if task!=null else (nearby() if uses_stick() else null)
		if v==null:v=Vector3(-50,0,0)
	cursor.visible=valid(v) and not (furrow.drawing or furrow.running) and not photo and journal.hot in [-1,18]
	cursor.position=v
	if uses_stick() and (focus.held() or (cursor.visible and focus.target(self)!=null)):cursor.visible=false
	if msg_time<=0:
		info="点击  ·  "+action(v) if valid(v) else "V   切换全景      P   拍照模式      滚轮缩放"
		if uses_stick() and valid(v):info=action(v)
	if photo:
		angle=clampf(angle+(int(Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_LEFT)))*dt,-.75,.8)
	var dir=Vector3(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),0,int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	if not photo:
		dir.x+=int(Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_LEFT))
		dir.z+=int(Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_UP))
	dir=dir.limit_length()
	if dir.is_zero_approx() and not photo:
		dir=Vector3(stick.axis.x,0.,stick.axis.y)
	if dir.length()>0:
		bed_camera=false
		cancel_tour()
		task=null
		selected=null
		mouse_farming=false
		var facing=move_angle()
		var stride_delta=dir.rotated(Vector3.UP,facing)*minf(dt,.1)*4.65
		if bay:dst=bay.manual(stride_delta)
		else:dst=hero.position+stride_delta
	elif bay and not bay.route.is_empty():
		bay.step(minf(.1,dt))
		if locked:return
	var delta=dst-hero.position
	var running=delta.length()>.001
	if bay:bay.pace(running,dt)
	var direct_step=dir.length()>0 or (bay and not bay.route.is_empty())
	var next_pos=dst if direct_step else hero.position.move_toward(dst,dt*4)
	var ground_move=next_pos-hero.position
	motion(dt,t,running,Vector2(ground_move.x,ground_move.z).length())
	if story.has("skillet") or parcel_bag.shown:
		if bay and bay.ducks.lens>0.:parcel_bag.hide()
		else:parcel_bag.follow(self,dt,t,_gait)
	sounds.tick(dt,boot_contact,clock,_gait)
	if running:
		follow_bed=null
		if abs(delta.x)+abs(delta.z)>.001:
			body.rotation.y=lerp_angle(body.rotation.y,atan2(delta.x,delta.z),1.-exp(-dt*18.))
		hero.position=next_pos
	elif task!=null and busy<=0.:
		selected=task
		act(task)
		task=null
	if bay:
		bay.sync(dt)
		bay.rain.tick(self,dt)
		if bay.ducks.lens>0. and not running and busy==0.:listen_by_brook(bay.ducks.lens)
	update_camera(dt)

func stock(id)->int:
	if id=="seed":return seeds
	if id=="carrot":return cargo
	return int(story.bag.get(id,0))

func change_item(id,delta):
	var n=maxi(0,stock(id)+int(delta))
	if id=="seed":
		WindowSeed.adjust(self,n)
		seeds=n
	elif id=="carrot":cargo=n
	else:story.bag[id]=n

func sellable(id)->int:
	if id=="carrot" and story.m<=2 and preload("res://first_walk.gd").recipient(self)<0:return maxi(0,cargo-1)
	if id in ["pick","blade","bench","lamp","vase"]:return 0
	return stock(id)

func market_snapshot():
	return [gold,seeds,cargo,story.duplicate(true)]

func market_restore(old):
	gold=old[0]
	seeds=old[1]
	cargo=old[2]
	story=old[3]

var decorations
func refresh_decor():
	if decorations:decorations.free()
	decorations=group(self)
	var d=decorations
	Orders.bunting(self,d)
	if stock("vase"):
		var a=group(d,Vector3(-3.023,0,-1.8))
		ball(a,0,.32,0,.433,.599,.433,"e3f5f1")
		tube(a,0,.612,0,.182,.209,"4671a4",1.2)
		tube(a,0,.379,0,.441,.045,"3a67ae")
		for j in 5:
			var top=Vector3(.189*cos(j*2.44),.94+.15*sin(j*4),.145*sin(j*2.44))
			rod(a,Vector3(0,.6,0),top,.021,"436e38")
			shape(a,top,Vector3.ONE*.176,"f09676" if j%2 else "fff0ce",-3)
	if stock("bench"):
		var b=group(d,Vector3(-5.6,0,3.65))
		b.rotation.y=1.04
		for i in [-1,1]:
			box(b,i*.511,.222,0,.245,.477,.438,"#898c79")
		box(b,0,.49,0,1.75,.157,.56,"#d7c5a4")
		box(b,0,.819,-.23,1.59,.446,.132,"!a97036")
	if stock("lamp"):
		var b=group(d,Vector3(-4.95,0,-.345))
		tube(b,0,.76,0,.115,1.52,"!386153")
		tube(b,0,.141,0,.346,.26,"#738987",.64)
		ball(b,0,1.45,0,.431,.666,.431,"*58e2fc")
		tube(b,0,1.81,0,.622,.236,"2a5e5d",.144)
		tube(b,0,1.208,0,.471,.086,"bd8345")
		var li=OmniLight3D.new()
		b.add_child(li)
		li.position.y=1.5
		li.light_color=Color("88fbff")
		li.omni_range=2.6
		li.light_energy=.665
	var cards=story.deck.get("counts",[0,0,0,0,0,0])
	if cards[0]>0:
		box(d,2.807,.74,-2.57,2.688,.25,.086,"f4c561")
		for i in 11:
			ball(d,1.6+i*.241,.701,-2.497,.135,.115,.094,"fff1db")
	if cards[1]>0:lamp_decor(Vector3(5.24,0,4.772))
	if cards[2]>0:
		var bird=group(d,Vector3(-5.795,1.81,-.27))
		ball(bird,0,.164,0,.233,.316,.229,"057da0")
		ball(bird,.078,.31,.041,.213,.228,.198,"1196a7")
		ball(bird,.114,.313,.13,.049,.048,.032,"152a29")
		ball(bird,.221,.276,.061,.191,.064,.074,"ef951e")
	if cards[3]>0:
		rod(d,Vector3(-3.943,2.28,-2.11),Vector3(-3.943,2.074,-2.11),.018,"63361c")
		tube(d,-3.943,2.06,-2.11,.247,.21,"ffc14d",.482)
		ball(d,-3.943,1.952,-2.11,.091,.084,.091,"eb9643")
	if cards[4]>0:
		var p=group(d,Vector3(4.62,0,-2.21))
		tube(p,0,.22,0,.543,.46,"#9b3f23",1.24)
		tube(p,0,.815,0,.141,1.02,"!8c4824")
		for i in 17:
			var q=Vector3(sin(2.4*i)*.382,1.371+.37*sin(i),cos(2.4*i)*.377)
			shape(p,q,Vector3.ONE*.586,"^89ac34",-3)
			shape(p,Vector3(q.x*1.7,q.y,q.z*1.7),Vector3.ONE*.178,"*ffb536",-3)
	if cards[5]>0:
		for i in [-1,1]:
			for j in 3:
				ball(d,-1.46+i*(.37+.076*j),1.218+j*.061,-1.988,.32,.123,.143,"ffc846").rotation.z=i*.36
	if story.deck.get("frame",false):
		var b=group(d,Vector3(-2.013,1.33,-1.932))
		box(b,0,0,0,.46,.641,.072,"ffb242")
		var art=Sprite3D.new()
		b.add_child(art)
		art.texture=load("res://tide.png")
		art.hframes=3
		art.vframes=2
		art.frame=5
		art.pixel_size=.000923
		art.position.z=.041

func lamp_decor(v):
	var b=group(decorations,v)
	tube(b,0,.54,0,.13,1.09,"!735236")
	tube(b,0,1.29,0,.255,.389,"*ffaf46")
	tube(b,0,1.547,0,.38,.159,"7b472b",.4)

func season_palette():
	if not book:return
	for key in mats:
		if mats[key] is ShaderMaterial:mats[key].set_shader_parameter("season",float(book.season()))

func todo():
	var ripe=[]
	var thirsty=[]
	var next=0
	for row in 5:
		for col in 7:
			var v=Vector3((col if row%2==0 else 6-col)-3,0,row)
			var f=field.get(tile(v),[-2,false])
			if f[0]<0:continue
			var days=CROP[f[2] if f.size()>2 else "seed"][2]
			if f[0]>=days:ripe.append(v)
			elif not f[1]:thirsty.append(v)
			elif f[0]+1>=days:next+=1
	return [ripe,thirsty,next]

func update_tip():
	guide=null
	if story.m!=1 or (cargo and story.wet):return
	var jobs=todo()
	for v in jobs[0]:
		var f=field[tile(v)]
		if not cargo and (f.size()<3 or f[2]=="seed"):
			guide=v
			return
	if not story.wet and not jobs[1].is_empty():guide=jobs[1][0]

func begin_sowing(plan):
	if bay and bay.active!="A":
		book.back_home()
		return
	cancel_tour()
	unfinished.clear()
	var stock_used={}
	for k in plan:
		if not k is String or not k.is_valid_int() or int(k) not in range(35):continue
		if field.get(k,[-2,false])[0]>=0 or not CROP.has(plan[k]):continue
		var seed_id=plan[k]
		var n=stock_used.get(seed_id,0)+1
		if n>stock(seed_id):continue
		stock_used[seed_id]=n
		sow_plan[k]=seed_id
		work_queue.append(Vector3(int(k)%7-3,0,int(k)/7))
	if work_queue.is_empty():
		say("种子或田格有变化，请再看看田务")
		return
	if bay:bay.unmark()
	_start_jobs()

func _start_jobs():
	total_work=work_queue.size()
	completed_jobs=0
	tour=total_work>0
	if tour:
		stick.reset()
		task=null
		dst=hero.position
		advance_tour()
	else:say("这部分田务已经完成，休息一下吧")

func tend_one(index):
	if index not in range(35) or bay.active!="A":return
	var v=Vector3(index%7-3,0,int(index/7))
	var jobs=todo()
	if v not in jobs[0] and v not in jobs[1]:return
	cancel_tour()
	bay.unmark()
	work_queue.append(v)
	_start_jobs()

func begin_tour(which):
	if bay:
		if bay.active!="A":
			book.back_home()
			return
		bay.unmark()
	cancel_tour()
	var jobs=todo()
	if which!=1:work_queue.append_array(jobs[0])
	if which!=0:work_queue.append_array(jobs[1])
	working_all=which==2
	_start_jobs()

func advance_tour():
	if work_queue.is_empty():
		if furrow.running:furrow.done(self)
		tour=false
		var planted=not sow_plan.is_empty()
		sow_plan.clear()
		working_all=false
		var who=Orders.current(self)
		if harvest_note!="":
			say(harvest_note)
			harvest_note=""
		elif story.m==1 and story.wet and cargo>0:say("田务完成，读一读许婆的便条")
		elif story.m==2 and cargo>0:say("带上胡萝卜，往东去面包房找何满")
		elif planted:say("种好并浇过 %d 格   ·   田务里可看明早的收成"%total_work)
		elif who>=0 and Orders.fresh(self,who)>=Orders.NEED[who]:say("给%s的菜摘齐了，点田务查看菜篮"%Orders.NAMES[who])
		elif story.m>=3 and who<0 and not Orders.done(self):say("照料了 %d 格   ·   看看田务里谁在订菜"%total_work)
		else:say("田务已完成   ·   共照料 %d 格"%total_work)
		return
	if furrow.running or next_step_here:
		next_step_here=false
		walk_to(work_queue.pop_front(),true)
		return
	var best=0
	for i in work_queue.size():
		if hero.position.distance_squared_to(work_queue[i])<hero.position.distance_squared_to(work_queue[best]):best=i
	walk_to(work_queue.pop_at(best),true)

func cancel_tour():
	harvest_note=""
	furrow.stop()
	if not sow_plan.is_empty():
		unfinished=sow_plan.duplicate()
	next_step_here=false
	sow_plan.clear()
	working_all=false
	if tour:
		tour=false
		work_queue.clear()
		task=null
		dst=hero.position

func _exit_tree():
	lane_off()
	# The title can close before the farm nodes have joined the scene tree.
	if world_ready:return
	for node in [hero,body,pilot,_tool_socket,cam,sun,cursor,plants,hud,journal,sounds]:
		if is_instance_valid(node) and node.get_parent()==null:node.free()

func _notification(what):
	if world_ready and what==NOTIFICATION_WM_CLOSE_REQUEST and not (testing or preview or qa or showcase):save_game()
	if world_ready and what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		release_controls()
		if what==NOTIFICATION_APPLICATION_PAUSED and not (testing or preview or qa or showcase):save_game()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():
		call_deferred("go_back")

func go_back():
	if raft_view.active:
		raft_view.leave()
		return
	if furrow.owner!=furrow.IDLE:
		release_controls()
		return
	if is_instance_valid(registry) and registry.page=="title":
		get_tree().quit()
		return
	if world_ready and not locked and not photo and bay and not bay.route.is_empty():
		bay.trigger(30)
		return
	if world_ready and not locked and not photo and tour:
		cancel_tour()
		say("田务已暂停")
		return
	var ev=InputEventKey.new()
	ev.keycode=KEY_ESCAPE
	ev.pressed=true
	get_viewport().push_input(ev,true)
	var released=ev.duplicate()
	released.pressed=false
	get_viewport().push_input(released,true)
