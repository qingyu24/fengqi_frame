extends "res://player.gd"
const Visit=preload("res://cup_visit.gd")
## The player's outdoor rig and outfit are reused inside every building.
signal leave(action)
var game
const Dawn=preload("res://dawn_mail.gd")
var pup_corner
var pup_camera
var dawn_ui
var room_id:String="home"
var bedroom=false
var from_hall=false
var room_transition=0.
var bedtime
const FONT=preload("res://NotoFarm.ttf")
const Stick=preload("res://thumbstick.gd")
const CELL=.125
const WALNUT="70412e"
const TIMBER="a95f35"
const HONEY="d58d49"
const TOAST="efb667"
const TEA="236760"
const DARK="283e41"
const VANILLA="ffefc9"
const RED="bb4426"
const IRON="495b5a"
const COPPER="b46638"
const WHITE="fff6e4"
const SUN="*ffca68"
const JADE="469677"
const GOLD="ffbe40"
const SOIL="533020"
# room name, subheading, wainscot, plaster, weave, feature colour
const THEME={
	"home":["风栖农舍","炉火与棉被","428479","ffdfad","ca5638","f69c45"],
	"mill":["风车磨坊","石磨与谷仓","966037","f5cd82","557c64","de883e"],
	"post":["海湾邮局","寄信与收件","2c665f","f4dfb8","b7422a","ce552c"],
	"oven":["何满面包房","烘焙与试吃","b45639","ffe1af","e59548","7eaa95"],
	"store":["烤炉街杂货铺","百货与种子","337969","ffe098","3f8676","e47636"],
	"bell":["钟岬钟楼","齿轮与钟声","365b70","d9c89d","366077","df9837"],
	"port":["渡口渔具屋","潮汐与鱼群","316d83","c8e5db","368a94","e76841"],
	"kiln":["青瓷陶坊","拉坯与烧窑","545975","edc196","3b8c86","326a97"],
	"dam":["双潮闸管理室","水尺与闸机","3c6464","b6d2bc","386276","ed8c3e"],
	"orchard":["旧园小屋","鲜果与糖渍","82a340","f9dda3","de7336","f39026"],
	"grove":["白鹭护林屋","巡林与草药","386749","d4de96","5d9056","efa93d"],
	"arcade":["星灯游戏屋","街机与唱片","474377","9a80aa","7056a5","ec647d"]
}
const GIFTS={
	"seed":["胡萝卜种",2],"bread":["热面包",1],"fiber":["灯芯草",1],
	"clay":["陶泥",1],"orange":["橘子",1],"herb":["香草",1],"shell":["贝壳",1]
}
const NOTES={
	"home":"门板背面还留着第一年的刻痕。明天也给窗台的花浇点水吧。",
	"mill":"赵伯的便条  ·  雨天要把谷袋垫高两块木板，磨出的粉才不会结团。",
	"post":"叶舟在抽屉里贴了一张纸条，船屋没有门牌，记下风帆的颜色就好。",
	"oven":"何满的配方  ·  两根胡萝卜磨成泥，再加一枚鸡蛋，面包会更松软。",
	"store":"账台下压着收购单。每天有两种农产加价，卖多的部分按平价结算。",
	"bell":"旧钟谱  ·  一声上高处，两声开内闸。最后一行字被潮气洇开了。",
	"port":"江渡的航海记  ·  白鹭溪有金线鲤，外湾的星点鲭会追着灯光游。",
	"kiln":"沈砚的釉色簿  ·  四块陶泥可以拉一只花瓶，烧好后就摆在家门口。",
	"dam":"值班簿  ·  退潮后别急着合闸，先看拍门下面有没有卡住的漂木。",
	"orchard":"许婆的手记  ·  三枚橘子刚好熬一罐酱，最香的一点苦味藏在皮里。",
	"grove":"林岫的巡林簿  ·  地上有两排小脚印。别跟太近，雏鸟在找回巢的路。",
	"arcade":"上周的榜首只留下两颗星星作签名。街机的分数保存在游戏屋里。"
}
var theme_data=[]
var wall=""
var plaster=""
var fabric=""
var accent=""
var points=[]
var blockers=[]
var grid=AStarGrid2D.new()
var path=[]
var pending=-1
var nearest=-1
var margin:=Vector2.ZERO
var room_wide=false
var dusk_material:ShaderMaterial

func room_frame(expand):
	if not is_inside_tree() or not is_instance_valid(overlay):return
	expand=expand and not (game.testing or game.qa or game.showcase or game.preview)
	if room_wide==expand:return
	# Changing the aspect reallocates the GLES render target. Keep the
	# camera and input coordinates live, delay geometry for one draw only.
	arm_camera()
	room_wide=expand
	get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND if expand else Window.CONTENT_SCALE_ASPECT_KEEP
	fit_room()

func fit_room():
	if exiting or not is_visible_in_tree():return
	var view=get_viewport().get_visible_rect().size
	var extra=((view-Vector2(1280,800))*.5).max(Vector2.ZERO) if room_wide else Vector2.ZERO
	if extra==margin:return
	margin=extra
	cam.size=9.42*(1.+margin.y/400.)
	hud.offset=margin
	stick.reset()
	stick.edge=Vector2(maxf(0.,margin.x-66.),0.)
	stick.center=stick.CENTER-stick.edge
	stick.home=stick.center
	press_id=-9
	hover=""
	overlay.queue_redraw()

func label_at(p:Vector3)->Vector2:
	return cam.unproject_position(p)-margin

# A paper landscape behind the miniature, drawn once per pixel outside the room.
func landscape():
	var sheet=MeshInstance3D.new()
	sheet.mesh=QuadMesh.new()
	sheet.mesh.size=Vector2(70,45)
	sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.position.z=-52.
	var shader=Shader.new()
	shader.code="""
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never;
uniform float evening;
float hash_at(vec2 p) {
	return fract(52.982 * fract(dot(p,vec2(0.06711,0.005837))));
}
void fragment(){
	vec2 p=vec2(SCREEN_UV.x,1.0-SCREEN_UV.y);
	float x=p.x*17.0;
	vec3 top=mix(vec3(.025,.102,.128),vec3(.021,.037,.106),evening);
	vec3 horizon=mix(vec3(.23,.37,.33),vec3(.135,.122,.216),evening);
	vec3 sky=mix(horizon,top,smoothstep(.29,1.02,p.y));
	float ridge=.49+.067*sin(x)+.037*cos(x*2.4);
	float ridge2=.34+.065*sin(x*1.3+2.6)+.031*cos(x*2.9);
	sky=mix(sky,top*.91,1.-smoothstep(ridge-.003,ridge+.003,p.y));
	sky=mix(sky,top*.51,1.-smoothstep(ridge2-.003,ridge2+.003,p.y));
	vec2 grid=SCREEN_UV*VIEWPORT_SIZE/54.;
	float seed=hash_at(floor(grid));
	float d=length(fract(grid)-vec2(.18+.64*seed,.5+.29*sin(seed*38.)));
	float fire=(1.-smoothstep(0.,.042,d))+.13*(1.-smoothstep(0.,.23,d));
	sky+=vec3(.94,.77,.38)*fire*step(.7,seed)*(.51+.38*sin(TIME*1.2+seed*32.));
	ALBEDO=OUTPUT_IS_SRGB ? sqrt(sky) : sky;
}
"""
	dusk_material=ShaderMaterial.new()
	dusk_material.shader=shader
	sheet.material_override=dusk_material
	cam.add_child(sheet)

var cam=Camera3D.new()
var hud=CanvasLayer.new()
var overlay
var stick=Stick.new()
var pulse=0.
var moving_parts=[]
var gleams=[]
var anim_time=0.
var next_bell=0.
var bell_count=0
var show_labels=true
var exiting=false
var press_id=-9
var press_pos=Vector2.ZERO
var zones={}
var hover=""
var message=""
var msg_timer=0.
var wait_input=.12
var pointer=Vector3.ZERO
var pointer_active=false
var entrance=Vector2(0,2.38)
var hero_shadow
var scene_light
var lamp_light
var local_state={}
var storage
var home_decor
var decor_ui
var visitor
var leaving_guest
var tea_cup
var cup_saucer
var cup_pattern={}
var family
var stove_ui
var tv_arcade
const Aquarium=preload("res://aquarium.gd")
var aquarium
var glass_fish=[]
var outing_frame
const PrintBook=preload("res://print_book.gd")
var print_slip={}
var print_orders=[]
const ClockBook=preload("res://clockwork_book.gd")
var music_ui
var music_stand

func music_setup():
	if room_id=="home" and not bedroom:return
	var boxes=ClockBook.rows(game,room_id)
	if boxes.is_empty():return
	music_stand=preload("res://clockwork_perch.gd").new()
	add_child(music_stand)
	music_stand.build(self,boxes)

var impression
var print_frame
var to_photos=false
var photo_surface:MeshInstance3D
var panel_active=false:
	set(value):
		panel_active=value
		room_frame(not value)
var chest_lid
var local_day=1
var lit=true
var machine=false
var seated=-1
var standing_spot=Vector3.ZERO
var night=false
var gl_mode=RenderingServer.get_current_rendering_method()=="gl_compatibility"

class PanelUI extends Control:
	var room
	func _draw():
		if room.opening_mask:
			draw_rect(Rect2(-room.margin,Vector2(1280,800)+room.margin*2.),Color("192e37"))
			return
		room._paint(self)
		if room.room_transition>0.:
			draw_rect(Rect2(-room.margin,Vector2(1280,800)+room.margin*2.),Color("193433",smoothstep(0.,.29,room.room_transition)*.8))

# The room is a sibling of the farm, keeping the outdoor camera asleep.
# Stop rendering and playing immediately if the farm is unloaded first.
func _farm_left():
	exiting=true
	process_mode=Node.PROCESS_MODE_DISABLED
	if music_stand:music_stand.stop()
	if is_instance_valid(hud):hud.hide()
	if is_inside_tree() and not is_queued_for_deletion():queue_free()

var counter_slip=""
var counter_point=-1

func _counter_slip():
	var book=game.book
	var id=book.next_forge
	if id=="":return ""
	var market=preload("res://market.gd")
	if id in ["pick","blade"]:
		var level=int(game.stock(id))
		if level>=market.SMITH[id].size():return ""
		var plan=market.SMITH[id][level]
		var tool="矿镐" if id=="pick" else "铃刃"
		var gap=maxi(0,plan[0]-game.gold)
		if gap>0:return "%s升 %d 级  ·  还差 %d 金"%[tool,level+1,gap]
		for key in plan[1]:
			if game.sellable(key)<plan[1][key]:return "%s升 %d 级  ·  核对缺料"%[tool,level+1]
		return "%s升 %d 级  ·  工费 %d 金"%[tool,level+1,plan[0]]
	if book.request_day!=game.day:return ""
	var row=market.jobs_on(game.day).get(id)
	if not row or market.delivered(game,id):return ""
	for item in preload("res://goods.gd").LIST:
		if item[0]!=id:continue
		var left=row[1]-market.Table.sale(game,id)
		var due="还差 %d 份"%left if left>0 else "%d 金"%row[2]
		return "%s  ·  %s ×%d  ·  %s"%[row[3],item[1],row[1],due]
	return ""

func _ready():
	game.tree_exiting.connect(_farm_left,CONNECT_ONE_SHOT)
	if "floating" in stick:stick.floating=game.story.get("floating_stick",false)
	if room_id not in THEME:room_id="home"
	theme_data=THEME[room_id]
	if room_id=="home":
		theme_data=theme_data.duplicate()
		theme_data[1]="卧室  2 / 2" if bedroom else "客厅  1 / 2"
	wall=theme_data[2]
	plaster=theme_data[3]
	fabric=theme_data[4]
	accent=theme_data[5]
	local_day=int(game.day)
	night=game.clock>=18.
	_read_state()
	build_village_meshes()
	if room_id=="home":
		home_decor=preload("res://home_decor.gd").new(self)
		if bedroom and not PrintBook.pages(game).is_empty():
			print_frame=preload("res://print_frame.gd").new()
		home_decor.build()
		music_setup()
		if print_frame:print_frame.mount(self,PrintBook.pages(game)[0])
	else:
		fixed=group(self)
		_shell()
		_layout()
		print_orders=PrintBook.orders(game,room_id)
		if not print_orders.is_empty():
			if print_slip in print_orders:
				print_orders.erase(print_slip)
				print_orders.push_front(print_slip)
			preload("res://print_desk.gd").build(self,print_orders[0].item)
		music_setup()
		batch(fixed)
		_grid()
		if music_stand:music_stand.point.approach=grid.get_point_position(_nearest_cell(music_stand.point.pos+Vector2(1.25,-.27)))
	avatar_gender=game.avatar_gender
	outfit=game.story.get("look",{})
	farmer()
	if int(game.story.get("lapel",-1)) in range(24):preload("res://ribbon_flower.gd").pin(pilot,chest,int(game.story.lapel)%2,-1)
	hero.position=_vec(entrance)
	if from_hall and home_decor:
		hero.position=_vec(home_decor.stops["return_door" if bedroom else "passage"])
		room_transition=.29
	dst=hero.position
	body.rotation.y=-.32
	hero_shadow=ball(self,0,.04,0,.89,.014,.55,"573c2b")
	var shade=material("573c2b")
	shade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.albedo_color=Color("3f291e77")
	_lighting()
	add_child(hud)
	hud.layer=62
	overlay=PanelUI.new()
	overlay.room=self
	overlay.size=Vector2(1280,800)
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.add_child(overlay)
	get_viewport().size_changed.connect(fit_room)
	room_frame(true)
	if room_id=="home" and not bedroom:
		storage=preload("res://keepsake_chest.gd").new()
		storage.game=game
		hud.add_child(storage)
		storage.closed.connect(_close_panel)
		family=preload("res://family_photo.gd").new()
		family.game=game
		family.surface=photo_surface
		hud.add_child(family)
		family.closed.connect(_close_panel)
		if game.bay.pup.bond(game)==3:
			pup_corner=preload("res://pup_corner.gd").new()
			pup_corner.mount(self)
		_refresh_tea(not from_hall)
		if home_decor.reset_on_load:_say("旧布局无法通行，已临时恢复初始摆放。")
	if bedroom:game.bay.outing.frame_on_desk(self)
	_update_nearest()
	hero_shadow.position=Vector3(hero.position.x,.042,hero.position.z)
	if not from_hall:room_transition=.18

func arm_camera():
	if opening_mask or not gl_mode or DisplayServer.get_name()=="headless":return
	opening_mask=cam.cull_mask
	cam.cull_mask=0
	RenderingServer.frame_post_draw.connect(_reveal_room,CONNECT_ONE_SHOT)

var opening_mask=0

func _reveal_room():
	if not is_instance_valid(cam) or not opening_mask:return
	cam.cull_mask=opening_mask
	opening_mask=0
	if room_wide:room_transition=maxf(room_transition,.23)
	overlay.queue_redraw()

func refresh_tea():
	_refresh_tea(false)

func _refresh_tea(entering):
	if room_id!="home" or not home_decor or exiting or bedroom:return
	var tea=game.get("tea")
	var id=-1
	if tea!=null and tea.is_hosting(game):
		id=int(tea.guest(game))
	if is_instance_valid(visitor):visitor.stop_chat()
	if is_instance_valid(visitor) and visitor.index!=id:
		if id<0 and not is_instance_valid(decor_ui) and visitor.visible:
			leaving_guest=visitor
			leaving_guest.go_home()
		else:
			visitor.hide()
			visitor.queue_free()
		visitor=null
	if id>=0 and id<12 and not is_instance_valid(visitor):
		_finish_farewell()
		visitor=preload("res://guest_room.gd").new()
		visitor.name="VisitingFriend"
		add_child(visitor)
		visitor.meet(self,id,entering)
		if is_instance_valid(decor_ui):visitor.hide()
	var tea_state=game.story.get("teatime",{})
	var pattern=tea_state.get("display",{}) if tea_state is Dictionary else {}
	_display_cup(pattern if pattern is Dictionary else {})
	if is_instance_valid(tea_cup):
		var entry=tea_state.get("cups",{}).get(str(int(pattern.get("guest",-1))),{})
		tea_cup.rotation.y=Visit.angle(entry)
	if not entering:
		stick.reset()
		press_id=-9
		wait_input=.18
		overlay.queue_redraw()

func _display_cup(pattern):
	if pattern==cup_pattern:return
	if is_instance_valid(tea_cup):tea_cup.free()
	if is_instance_valid(cup_saucer):cup_saucer.free()
	tea_cup=null
	cup_saucer=null
	cup_pattern={}
	if pattern.is_empty() or not ResourceLoader.exists("res://teacup_model.gd"):return
	var model=load("res://teacup_model.gd")
	if not model:return
	var desk=home_decor.models.table
	# Leave the kettle on the left side of the low table free.
	cup_saucer=group(desk,Vector3(.681,.834,.23))
	tube(cup_saucer,0,.007,0,.421,.014,TEA,1.06)
	tube(cup_saucer,0,.018,0,.446,.008,GOLD)
	tube(cup_saucer,0,.023,0,.391,.006,VANILLA)
	tea_cup=model.make(pattern)
	desk.add_child(tea_cup)
	tea_cup.position=cup_saucer.position+Vector3.UP*.026
	tea_cup.scale=Vector3.ONE*.338
	tea_cup.rotation.y=-.087
	cup_pattern=pattern.duplicate(true)

func visit_spot():
	return visitor.spot() if is_instance_valid(visitor) else "door"

func _owns_cups():
	if room_id!="home" or bedroom:return false
	var state=game.story.get("teatime",{})
	return state is Dictionary and state.get("cups") is Dictionary and not state.cups.is_empty() and game.get("tea")!=null

func open_shelf():
	if exiting or _panel_open() or not _owns_cups():return
	_reset_route()
	stick.reset()
	press_id=-9
	hover=""
	msg_timer=0.
	game.tea.open_shelf(self)

func open_story():
	_reset_route()
	stick.reset()
	press_id=-9
	panel_active=true
	overlay.hide()
	game.book.layer=83
	game.book.wipe()
	game.book.story_page()

func talk_guest(tea_only=false):
	if exiting or _panel_open() or not is_instance_valid(visitor):return
	var tea=game.get("tea")
	if not tea or not tea.is_hosting(game):
		refresh_tea()
		return
	_reset_route()
	stick.reset()
	press_id=-9
	hover=""
	msg_timer=0.
	visitor.greet()
	if not tea_only and game.book.parcel_person()==visitor.index:
		open_story()
		visitor.begin_chat()
		return
	var spot=visit_spot()
	# Tea owns its own input, visibility and close callback.
	tea.speak(self,spot)
	if panel_active and is_instance_valid(visitor):visitor.begin_chat()

func _finish_farewell():
	if is_instance_valid(leaving_guest):
		leaving_guest.hide()
		leaving_guest.queue_free()
	leaving_guest=null

func _panel_open():
	return panel_active or is_instance_valid(tv_arcade) or (storage!=null and storage.visible) or (family!=null and family.visible)

func open_decor():
	if room_id!="home" or exiting or _panel_open():return
	_stand()
	_reset_route()
	stick.reset()
	press_id=-9
	hover=""
	msg_timer=0.
	panel_active=true
	overlay.hide()
	_finish_farewell()
	if is_instance_valid(visitor):
		visitor.stop_chat()
		visitor.hide()
	if pup_corner:pup_corner.hide()
	decor_ui=preload("res://home_decor_ui.gd").new()
	decor_ui.plan=home_decor
	decor_ui.finished.connect(_finish_decor,CONNECT_DEFERRED)
	hud.add_child(decor_ui)
	_sound("seed")

func _finish_decor(saved):
	if is_instance_valid(decor_ui):
		decor_ui.hide()
		decor_ui.queue_free()
	decor_ui=null
	home_decor.finish()
	if pup_corner:pup_corner.adapt()
	if is_instance_valid(visitor):visitor.adapt()
	_close_panel()
	if saved:_say("家园布置已保存。")

func open_tv():
	if exiting or _panel_open() or room_id not in ["home","arcade"]:return
	_open_panel("tv")

func _open_panel(which):
	_reset_route()
	stick.reset()
	press_id=-9
	hover=""
	msg_timer=0.
	panel_active=true
	overlay.hide()
	_sound("seed",.78)
	if which=="pup":
		pup_camera=preload("res://pup_camera.gd").new()
		hud.add_child(pup_camera)
		pup_camera.open(self)
	elif which=="dawn":
		dawn_ui=preload("res://dawn_table.gd").new()
		hud.add_child(dawn_ui)
		dawn_ui.open(self)
	elif which=="music_box":
		music_ui=load("res://clockwork_view.gd").new()
		hud.add_child(music_ui)
		music_ui.open(self)
	elif which=="skillet":
		skillet_ui=preload("res://skillet_view.gd").new()
		hud.add_child(skillet_ui)
		skillet_ui.open(self)
	elif which=="imprint":
		impression=preload("res://print_view.gd").new()
		hud.add_child(impression)
		impression.open(self)
	elif which=="sleep":
		bedtime=preload("res://fieldbook.gd").new()
		bedtime.game=game
		bedtime.basket.at_bed=true
		bedtime.sleep_mode=true
		bedtime.decided.connect(_bedtime_result,CONNECT_DEFERRED)
		hud.add_child(bedtime)
	elif which=="cook":
		stove_ui=load("res://hearth.gd").new()
		stove_ui.game=game
		stove_ui.place="house"
		if room_id!="home":stove_ui.initial=0 if room_id=="oven" else 1
		stove_ui.closed.connect(_kitchen_finished,CONNECT_DEFERRED)
		hud.add_child(stove_ui)
	elif which=="tv":
		tv_arcade=preload("res://arcade.gd").new()
		if game.get("qa") or game.get("showcase"):
			tv_arcade.save_path="user://qa_arcade.json"
		tv_arcade.closed.connect(_tv_finished,CONNECT_DEFERRED)
		hud.add_child(tv_arcade)
	elif which=="aquarium":
		aquarium=Aquarium.new()
		aquarium.game=game
		aquarium.closed.connect(_aquarium_finished,CONNECT_DEFERRED)
		aquarium.fish.connect(_aquarium_travel,CONNECT_DEFERRED)
		hud.add_child(aquarium)
	elif which=="photo":
		family.show_panel()
	else:
		chest_lid.rotation.x=-.86
		storage.show_panel()

func _bedtime_result(n):
	if not is_instance_valid(bedtime) or exiting:return
	var offer=bedtime.basket.draft
	bedtime.queue_free()
	bedtime=null
	_close_panel()
	if n==3:
		var before=game.day
		game.command(2,offer)
		if game.day==before:
			_say("没有保存成功，仍然是今天。")
			return
		local_day=game.day
		night=false
		room_transition=.52
		wait_input=.47
		_illumination()
		var slip=game.story.get("ferry",{}).get("last")
		var morning_note="早安，窗外已经亮了。"
		if game.story.m in [3,23]:
			morning_note="" if _letter_step()>=0 else "书桌上有一封回信，去看看吧。"
		if slip is Dictionary and int(slip.day)==before:
			morning_note="江渡送来 %d 金。手账里的船单夹了一封信。"%int(slip.gold)
		elif game.story.get("canal",{}).get("auto",false):
			morning_note=preload("res://duck_round.gd").report(game)
		elif int(game.story.get("canal",{}).get("flow",0))>0:
			morning_note="田边的水槽已经浇了 %d 格。"%int(game.story.canal.flow)
		var hint=game.bay.outing.alarm(game)
		if hint!="":morning_note=hint
		if morning_note.begins_with("早安"):
			var tune_note=ClockBook.morning(game)
			if tune_note!="":morning_note=tune_note
		if local_day%56==15 and game.story.m not in [3,23] and morning_note.begins_with("早安"):
			morning_note="入夏了。篱边的向日葵还没我起得早。"
		var pickup=preload("res://porch_basket.gd").morning(game)
		if pickup!="":
			if morning_note.begins_with("早安"):morning_note=pickup
			else:morning_note+="  菜筐 +%d 金，收条在田务里。"%int(game.story.porch_sales.last.gold)
		if morning_note!="":
			_say("第 %d 天  ·  "%local_day+morning_note)
	elif n>=0:_exit({"field_job":n})

func _kitchen_finished(dest,recipe):
	if is_instance_valid(stove_ui):stove_ui.queue_free()
	stove_ui=null
	if dest=="":_close_panel()
	else:_exit({"dest":dest,"recipe":recipe})

func _aquarium_travel(spot:int):
	_exit("fishing_"+str(spot))

func _aquarium_finished():
	if is_instance_valid(aquarium):
		aquarium.hide()
		aquarium.queue_free()
	aquarium=null
	_close_panel()

func _tv_finished():
	if is_instance_valid(tv_arcade):
		tv_arcade.hide()
		tv_arcade.process_mode=Node.PROCESS_MODE_DISABLED
		tv_arcade.queue_free()
	tv_arcade=null
	_close_panel()

func _close_panel():
	if exiting:return
	if is_instance_valid(visitor):visitor.stop_chat()
	panel_active=false
	press_id=-9
	wait_input=.16
	stick.reset()
	overlay.show()
	overlay.queue_redraw()
	if chest_lid and chest_lid.rotation.x<-.02:
		create_tween().tween_property(chest_lid,"rotation:x",0.,.29).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_sound("seed",1.16)

func _read_state():
	var states=game.story.get("house_state",{})
	var key="bedroom" if bedroom else room_id
	local_state=states.get(key,{}).duplicate(true) if states is Dictionary and states.get(key) is Dictionary else {}
	lit=bool(local_state.get("lit",true))
	machine=bool(local_state.get("on",false))

func _save_change(key,value,reward=""):
	var before=game.market_snapshot()
	if not game.story.get("house_state") is Dictionary:game.story.house_state={}
	local_state[key]=value
	game.story.house_state["bedroom" if bedroom else room_id]=local_state.duplicate(true)
	if reward!="":game.change_item(reward,GIFTS[reward][1])
	if not game.save_game():
		game.market_restore(before)
		_read_state()
		_say("存档写入失败，这次操作已撤销。")
		return false
	_read_state()
	return true

func _lighting():
	add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=9.42
	cam.near=.2
	cam.far=65.
	var look=Vector3(0,1.19,-.18)
	cam.position=look+Vector3(1.85,14.2,17.7)
	cam.look_at(look)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("192e37") if room_id!="arcade" else Color("281f40")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fff1e2") if room_id!="arcade" else Color("ddceff")
	env.ambient_light_energy=.48
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=.87 if gl_mode else 1.19
	env.tonemap_white=3.7
	cam.environment=env
	cam.make_current()
	landscape()
	scene_light=DirectionalLight3D.new()
	add_child(scene_light)
	scene_light.rotation_degrees=Vector3(-56,-27,0)
	scene_light.light_color=Color("fff1da")
	scene_light.shadow_enabled=true
	scene_light.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	scene_light.directional_shadow_max_distance=39.
	scene_light.shadow_bias=.045
	scene_light.shadow_normal_bias=.82
	scene_light.shadow_blur=1.4
	lamp_light=_point(Vector3(1.1,3.05,.45),"ffcc82",1.55,7.)
	_point(Vector3(-3.35,2.4,-2.88),"98bcf5" if night else "d6f6ff",.74,4.8)
	_illumination()

func _point(pos,col,energy,r):
	var l=OmniLight3D.new()
	add_child(l)
	l.position=pos
	l.light_color=Color(col)
	l.omni_range=r
	l.light_energy=energy
	l.omni_attenuation=1.
	return l

func _illumination():
	dusk_material.set_shader_parameter("evening",1. if night or not lit else 0.)
	lamp_light.light_energy=(.81 if gl_mode else 1.17) if lit else 0.
	scene_light.light_energy=(.7 if lit else .36)*(.7 if gl_mode else 1.02)*(.76 if night else 1.)
	cam.environment.ambient_light_energy=(.46 if lit else .257)*(.71 if gl_mode else 1.)
	if keeper and keeper.late:
		scene_light.light_energy*=.62
		cam.environment.ambient_light_color=Color("b1c1ef")
		lamp_light.light_energy*=.65
	for p in gleams:p.visible=lit

func _brick(p,x,y,z,w,h,d,col):
	return shape(p,Vector3(x,y,z),Vector3(w,h,d),col,0)

func _shell():
	var tile=room_id in ["dam","kiln","oven","arcade"]
	var dark=room_id=="arcade"
	box(fixed,0,-.36,0,11.38,.45,7.91,"422d2a")
	box(fixed,0,-.17,0,11.31,.29,7.84,WALNUT)
	_brick(fixed,0,-.102,0,11.18,.105,7.78,"6d432d")
	if tile:
		var colors=["4d466e","5d5176"] if dark else (["b1b798","ddd6b4"] if room_id=="dam" else ["bf805b","dea074"])
		for i in 14:
			for j in 10:_brick(fixed,(i-6.5)*.78,-.04,(j-4.5)*.753,.768,.08,.741,colors[(i+j)%2])
	else:
		var shades=["c88d52","d7a165","d2995d","e2a767","d5985c"]
		if room_id in ["post","grove","bell"]:shades=["ac7148","b8814b","bf8450","b77944","c99052"]
		for j in 17:
			var z=(j-8)*.442
			var x=-5.45
			for i in 6:
				var w=minf(5.45-x,2.4+sin(i*5.56+j*2.3)*.57)
				if i==0:w=1.15+(.61*(j%3))
				if 5.45-x-w<.44:w=5.45-x
				if w<=0.:break
				_brick(fixed,x+w*.5,-.043,z,w-.012,.086,.428,"!"+shades[(j*3+i)%5])
				if (i+j)%3==1:
					for side in [-1,1]:tube(fixed,x+.104,.003,z+side*.097,.025,.006,WALNUT)
				x+=w
	# Layered timber base, plaster stripes and cupboard-height panelling.
	_brick(fixed,0,1.56,-3.83,11.13,3.23,.24,plaster)
	for i in 31:
		var x=(i-15)*.355
		_brick(fixed,x,.48,-3.66,.341,.98,.13,wall)
		if i%2==0:
			_brick(fixed,x,2.,-3.70,.046,2.04,.033,Color(plaster).darkened(.069).to_html(false))
		else:
			for j in 3:box(fixed,x,1.43+j*.603,-3.69,.089,.089,.032,Color(plaster).darkened(.124).to_html(false)).rotation.z=.785
	for row in [[.08,.19,WALNUT],[.97,.106,HONEY],[1.06,.07,TOAST],[3.08,.23,TIMBER],[3.21,.086,TOAST]]:
		_brick(fixed,0,row[0],-3.61,11.33,row[1],.32,row[2])
	for side in [-1,1]:
		for j in 6:
			var h=[3.15,2.36,1.58,.87,.54,.39][j]
			var z=-3.18+j*1.257
			_brick(fixed,side*5.51,h*.5,z,.24,h,1.27,plaster if j<2 else wall)
			_brick(fixed,side*5.51,h,z,.32,.11,1.31,TIMBER)
			_brick(fixed,side*5.51,h+.065,z,.34,.048,1.31,HONEY)
			box(fixed,side*5.48,h*.5,z-.6,.34,h+.19,.24,WALNUT)
		for x in [2.1,5.29]:
			_brick(fixed,side*x,1.58,-3.53,.19,3.3,.31,TIMBER)
			for y in [.24,1.01,2.96]:_brick(fixed,side*x,y,-3.53,.25,.145,.36,HONEY)
		_brick(fixed,side*3.22,.035,3.74,4.64,.17,.23,TIMBER)
		_brick(fixed,side*3.22,.137,3.74,4.64,.048,.25,HONEY)
		box(fixed,side*.99,.145,3.72,.21,.35,.24,WALNUT)
		tube(fixed,side*.99,.34,3.72,.218,.09,TOAST)
		if not (print_frame and side==1):_window(side*3.48,side)
		for i in 3:
			var x=side*(1.76+.72*i)
			_brick(fixed,x,-.263,3.94,.3,.11,.024,TOAST)
	_brick(fixed,0,-.06,3.84,1.82,.16,.6,HONEY)
	_brick(fixed,0,-.16,4.14,2.02,.13,.36,TOAST)
	for i in 2:box(fixed,0,.035,3.48+i*.135,.52,.03,.069,VANILLA)
	_rug(0,3.13,1.86,.72,wall,false)
	_picture()
	# Sculpted hanging pendants; only the lamp inserts move on the switch.
	if room_id=="home":return
	var gap=1.63
	for x in [-gap,gap]:
		tube(fixed,x,2.88,-3.1,.031,.67,WALNUT)
		rod(fixed,Vector3(x,3.09,-3.66),Vector3(x,3.09,-3.1),.072,WALNUT)
		tube(fixed,x,2.58,-3.1,.46,.24,accent,.36)
		tube(fixed,x,2.46,-3.1,.48,.045,TOAST)
		ball(fixed,x,2.425,-3.1,.25,.21,.25,HONEY)
		gleams.append(ball(self,x,2.417,-3.1,.27,.23,.27,SUN))

func _window(x,side):
	var y=2.03
	_brick(fixed,x,y,-3.61,1.99,1.85,.17,WALNUT)
	_brick(fixed,x,y,-3.50,1.81,1.66,.045,"365279" if night else "*a1d6ed")
	ball(fixed,x+.4,2.43,-3.435,.35,.35,.05,"*ffeaaf")
	for i in 4:
		var w=.54+i*.049
		ball(fixed,x-.567+i*.38,1.36,-3.436,w,.83+sin(i*2.)*.27,.06,"497564" if night else ["8cbf75","6aaa77"][i%2])
	for i in [-1,0,1]:
		_brick(fixed,x+i*.891,y,-3.38,.066,1.72,.09,VANILLA)
		_brick(fixed,x,y+i*.819,-3.38,1.84,.061,.09,VANILLA)
	box(fixed,x,1.135,-3.34,2.19,.124,.42,HONEY)
	rod(fixed,Vector3(x-1.19,2.98,-3.26),Vector3(x+1.19,2.98,-3.26),.064,WALNUT)
	for s in [-1,1]:
		ball(fixed,x+s*1.179,2.98,-3.26,.117,.117,.117,GOLD)
		for i in 4:
			var xx=x+s*(.68+i*.108)
			var c=accent if i%2==0 else fabric
			rod(fixed,Vector3(x+s*.91,1.7,-3.22),Vector3(xx,2.96,-3.22),.146,c,1.32)
			rod(fixed,Vector3(xx,1.25,-3.22),Vector3(x+s*.91,1.7,-3.22),.157,c,.86)
		tube(fixed,x+s*.91,1.7,-3.22,.28,.083,TOAST)
	if side>0:flower_pot(fixed,x+.38,1.2,-3.265,.64,false,"e65c44")

func _picture():
	if room_id in ["bell","home"]:return
	var a=group(fixed,Vector3(0,2.2,-3.52))
	box(a,0,0,0,2.14,1.33,.14,WALNUT)
	_brick(a,0,0,.086,1.97,1.19,.056,TOAST)
	_brick(a,0,0,.133,1.88,1.1,.049,WHITE)
	_brick(a,0,0,.164,1.76,.976,.024,"88c7ca" if not night else "4b5b81")
	ball(a,.37,.19,.19,.32,.32,.041,"ffd06a")
	for i in 3:
		var x=-.53+i*.44
		ball(a,x,-.15,.208+i*.018,.69,.38+(.21 if i==1 else 0.),.05,[TEA,JADE,"8eba68"][i])
	_brick(a,0,-.32,.261,1.77,.34,.027,"3d939e")
	for i in 4:_brick(a,-.65+i*.37,-.31+.042*sin(i*2.),.284,.246,.026,.017,VANILLA)
	_brick(a,-.29,-.23,.304,.21,.054,.035,TIMBER)
	_brick(a,-.295,-.082,.298,.031,.269,.021,VANILLA)
	ball(a,-.23,-.098,.308,.107,.175,.024,WHITE)

func _rug(x,z,w,d,c,ornament=true):
	_brick(fixed,x,.009,z,w,.016,d,c)
	var border=Color(c).lightened(.38).to_html(false)
	for s in [-1,1]:
		_brick(fixed,x,.021,z+s*(d*.5-.095),w-.11,.008,.043,border)
		_brick(fixed,x+s*(w*.5-.094),.021,z,.035,.008,d-.1,border)
		for j in int(d*6.):
			_brick(fixed,x+s*(w*.5+.043),.013,z-d*.5+.08+j/6.,.105,.018,.043,VANILLA)
	if not ornament:return
	for i in range(-2,3):
		var xx=x+i*w*.153
		var a=minf(d*.3,w*.086)
		_brick(fixed,xx,.022,z,a,.01,a,border).rotation.y=.7854
		_brick(fixed,xx,.028,z,a*.62,.01,a*.62,c).rotation.y=.7854
		for s in [-1,1]:_brick(fixed,xx,.022,z+s*d*.315,.074,.011,.074,TOAST).rotation.y=.7854

# All furniture occupies a measurable footprint. Every interactive prop has
# an approach point, screen anchor and an explicit action.
const SIZES={
	"tv":[2.55,1.08,2.33],
	"photo":[3.39,.28,3.02],"chest":[1.79,1.07,1.06],
	"bed":[2.15,3.13,1.06],"closet":[1.66,.82,2.24],"shelf":[1.78,.73,2.04],
	"desk":[2.06,1.,1.1],"stove":[1.84,1.12,1.45],"kiln":[1.85,1.58,2.49],
	"oven":[2.05,1.5,2.26],"bake":[2.63,1.1,1.31],"stall":[2.65,1.04,1.69],
	"pottery":[2.03,1.,1.33],"spin":[1.63,1.55,1.27],"wheel":[2.33,1.55,2.39],
	"barrel":[.82,.82,1.05],"bag":[1.71,1.09,.97],"orange":[1.86,1.05,1.1],
	"till":[2.02,1.11,1.38],"pigeon":[2.5,.79,2.14],"box":[1.4,.95,1.13],
	"paper":[1.74,.98,1.27],"clock":[2.31,.9,2.67],"chime":[1.79,1.24,2.19],
	"mini":[1.44,.79,1.38],"reel":[1.72,1.03,1.78],"tank":[2.06,1.05,1.43],"control":[2.48,1.15,1.75],
	"valve":[1.4,1.08,1.51],"game":[1.21,1.12,1.97],"prize":[1.58,1.22,1.98],
	"bench":[2.04,1.,1.13],"tea":[1.44,1.31,.87],"plant":[.86,.86,1.21],
	"herbs":[1.83,.98,1.36],"wood":[1.56,1.03,.82],"tree":[1.25,1.25,1.68]
}

const Duty=preload("res://duty_board.gd")
var return_carrot
var parcel_model
var keeper
var baker
var range_table
var skillet_ui
const Meal=preload("res://skillet_rules.gd")
func _layout():
	match room_id:
		"mill":
			_rug(-1.34,.87,3.42,1.86,fabric)
			_put("wheel",-3.25,-2.36,"machine","启动石磨")
			_put("shelf",.65,-2.93)
			_put("bag",3.63,-2.47,"gift:seed","领种子")
			_put("desk",3.43,.44,"note","磨坊日志")
			_put("barrel",-4.64,.05)
			_put("bag",-3.57,1.63)
			_put("barrel",4.48,2.62)
		"post":
			_rug(.1,.22,3.16,4.04,wall)
			_put("pigeon",-3.44,-2.98,"album","潮印邮局")
			_put("desk",-.28,-2.63,"story","读回信")
			_put("shelf",3.54,-2.95)
			_put("paper",3.49,-.11,"note","邮差便条")
			_put("till",-3.17,.38,"market","寄售货物")
			_put("box",-4.04,2.19)
			_put("plant",4.52,2.33)
		"oven":
			_rug(2.11,.34,3.53,3.16,fabric)
			_put("oven",-3.66,-2.46,"cook","烤面包")
			var hot=Meal.meeting(game)
			if hot:_put("shelf",-.72,-2.97,"market","面包柜台")
			else:_put("shelf",-.72,-2.97)
			_put("bake",3.15,-2.63,"gift:bread","今日试吃")
			if game.story.m==2 and game.book.parcel_person()<0:
				_put("bake",-2.52,.36,"baker","何满  ·  第一炉" if Duty.baking(game) else "第一炉  ·  留给你的纸包")
				if not Duty.baking(game):
					parcel_model=Duty.parcel(self)
					return_carrot=Duty.exchange(self)
				else:
					baker=preload("res://residents_actor.gd").new()
					add_child(baker)
					baker.build(3,game.compact)
					baker.position=Vector3(-2.42,.05,-.53)
					baker.pose(.01,0.,0.,Vector3.FORWARD * -1.,false)
			elif hot:
				range_table=preload("res://skillet_stage.gd").new()
				add_child(range_table)
				range_table.build(self)
			else:_put("bake",-2.52,.36,"market","面包柜台")
			_put("tea",2.86,.67,"note","查看配方")
			_put("barrel",-4.51,2.15)
			_put("plant",4.27,2.62)
		"store":
			_rug(-.55,1.28,3.4,1.88,wall)
			_put("shelf",-3.59,-2.95)
			counter_slip=_counter_slip()
			if counter_slip!="":counter_point=points.size()
			_put("stall",-.55,-1.98,"shop","去柜台" if counter_slip!="" else "买卖货物")
			points.back().head=Vector3(-1.67,1.29,-1.82)
			keeper=preload("res://counter_keeper.gd").new()
			keeper.mount(self)
			if keeper.late and counter_slip=="":points[keeper.point-1].title="自助买卖"
			_put("shelf",3.48,-2.97)
			_put("till",-3.64,.04,"note","查看账本")
			_put("orange",3.51,.05,"market","今日市集")
			_put("plant",-4.54,2.42)
			_put("box",3.52,2.31,"tickets","看货签")
			keeper.rack=points.back()
			keeper.pack_orders()
		"bell":
			_rug(0,.51,2.71,3.87,fabric)
			_put("clock",0,-2.95,"note","看钟谱")
			_put("chime",-3.5,-2.58,"ring","敲响铜钟")
			_put("wheel",3.49,-2.38,"machine","转动齿轮")
			_put("bench",-3.28,.53,"rest","听风")
			_put("desk",3.43,.76,"story","读回信")
			_put("plant",-4.45,2.37)
		"port":
			_rug(.16,.44,4.36,2.26,fabric)
			_put("reel",-3.39,-2.69,"fishing_1","标出钓点")
			_put("tank",-.49,-2.62,"aquarium","海洋馆")
			_put("shelf",3.76,-2.99)
			_put("till",3.33,.19,"shop","渔具柜台")
			_put("box",-3.31,.51,"gift:shell","海边来礼")
			_put("barrel",4.48,2.5)
			_put("barrel",-4.56,2.31)
		"kiln":
			_rug(-1.,.67,3.65,2.52,fabric)
			_put("shelf",-3.84,-2.95)
			_put("pottery",-.91,-2.57,"note","看釉色簿")
			_put("kiln",3.46,-2.4,"gift:clay","取陶泥")
			_put("spin",-2.61,.23,"craft","拉坯手作")
			_put("pottery",3.54,.47,"market","陶器展台")
			_put("plant",-4.6,2.11)
		"dam":
			_rug(-2.66,.43,2.69,2.19,fabric,false)
			_put("desk",-3.65,-2.6,"note","值班簿")
			_put("control",-.15,-2.63,"story","调度记录")
			_put("valve",3.88,-2.68,"machine","转动阀门")
			_put("tank",3.23,.32,"fish","观测鱼群")
			_put("bench",-3.64,.35,"rest","值夜休息")
			_put("wood",4.05,2.58)
		"orchard":
			_rug(1.51,.24,4.03,2.42,fabric)
			_put("tree",-4.04,-2.48)
			_put("stove",-.31,-2.56,"cook","熬果酱")
			_put("shelf",3.49,-2.96)
			_put("orange",-3.24,.18,"gift:orange","取鲜橘")
			_put("tea",2.82,.26,"note","许婆手记")
			_put("tree",4.31,2.25)
			_put("barrel",-4.47,2.38)
		"grove":
			_rug(-.19,.14,3.15,3.72,fabric)
			_put("herbs",-3.84,-2.6,"gift:herb","收香草")
			_put("desk",-.64,-2.6,"note","巡林日志")
			_put("shelf",3.44,-2.95)
			_put("tree",-4.34,.22)
			_put("box",-2.78,.55,"coop","照顾鸡鸭")
			_put("bench",3.66,.28,"rest","听鸟鸣")
			_put("wood",3.84,2.57)
		"arcade":
			_rug(0,.15,4.21,3.56,fabric)
			_put("game",-4.,-2.67,"tv","开始游戏")
			_put("game",-2.21,-2.67,"tv","街机挑战")
			_put("prize",.44,-2.63,"album","潮印收藏")
			_put("game",3.64,-2.67,"tv","选游戏")
			_put("bench",-3.75,.53,"rest","休息区")
			_put("desk",3.71,.42,"note","排行榜")
			_put("plant",4.54,2.62)

func _put(kind,x,z,action="",title=""):
	var s=SIZES[kind]
	var a=group(fixed,Vector3(x,.03,z))
	var rect=Rect2(x-s[0]*.5,z-s[1]*.5,s[0],s[1])
	blockers.append(rect.grow(.29))
	if action!="":
		points.append({"kind":kind,"pos":Vector2(x,z),"title":title,"action":action,"rect":rect,
			"bounds":AABB(Vector3(rect.position.x,0,rect.position.y),Vector3(s[0],s[2],s[1])),
			"head":Vector3(x,s[2]+.29,z)})
	_model(a,kind,x,z)
	if action=="note":Dawn.decorate(self,a,kind)

func _plant(a,x,y,z,sz):
	flower_pot(a,x,y,z,sz,room_id in ["kiln","port","home"],"ff8867" if room_id!="grove" else "ffde54")

func _jar(a,x,y,z,s,c):
	var pot=group(a,Vector3(x,y,z))
	pot.scale*=s
	village_part(pot,"jar",Vector3.ZERO,c)
	tube(pot,0,.318,0,.514,.047,VANILLA)
	tube(pot,0,.502,0,.346,.04,wall)
	tube(pot,0,.51,0,.261,.066,DARK)
	for i in 8:
		var t=TAU*i/8.
		ball(pot,sin(t)*.251,.22,cos(t)*.251,.064,.085,.064,accent)

func _legs(a,w,d,h,c=WALNUT):
	for u in [-1,1]:
		for s in [-1,1]:
			var x=(w*.5-.114)*u
			var z=(d*.5-.105)*s
			tube(a,x,h*.48,z,.113,h*.96,c,1.32)
			tube(a,x,.104,z,.136,.064,TOAST)

func _table(a,w,d,h=.8):
	_legs(a,w,d,h)
	box(a,0,h-.144,0,w-.12,.19,d-.09,TIMBER)
	box(a,0,h-.038,0,w,.112,d,HONEY)
	box(a,0,h+.015,0,w-.042,.036,d-.028,TOAST)
	for s in [-1,1]:
		box(a,s*w*.224,h-.154,d*.5,w*.391,.151,.04,HONEY)
		ball(a,s*w*.224,h-.156,d*.5+.041,.074,.078,.064,GOLD)

func _papers(a,x,y,z):
	var p=group(a,Vector3(x,y,z))
	p.rotation.y=-.19
	for i in 4:
		_brick(p,.023*sin(i),.029*i,0,.524,.028,.347,WHITE if i%2 else VANILLA).rotation.y=.06*i
	box(p,.02,.124,0,.054,.041,.37,RED)
	tube(p,0,.15,.03,.11,.021,RED)

func _bread(a,x,y,z,s=1.):
	var p=group(a,Vector3(x,y,z))
	p.rotation.y=-.3
	p.scale*=s
	ball(p,0,0,0,.53,.28,.282,"cb6526")
	ball(p,0,.047,0,.52,.231,.267,"ee9a32")
	for i in range(-1,2):
		ball(p,.119*i,.152-abs(i)*.019,.01,.057,.029,.192,"ffda89").rotation.y=-.375

func _shelf(a,mail=false):
	var w=2.48 if mail else 1.82
	_brick(a,0,1.,-.31,w,2.,.073,SOIL)
	for s in [-1,1]:box(a,s*(w*.5-.065),1.,0,.126,1.99,.68,TIMBER)
	for i in 5:
		var y=.085+.47*i
		box(a,0,y,0,w,.072,.674,HONEY)
		if i==4:break
		if mail:
			for m in 5:
				var x=(m-2)*.449
				if m<4:_brick(a,x+.224,y+.235,0,.053,.429,.64,TIMBER)
				var c=[VANILLA,"96c8b1","f8da8c","ef8962"][(m+i*5)%4]
				box(a,x,y+.215,.162,.35,.263,.09,c).rotation.x=-.19
				ball(a,x,y+.2,.215,.067,.07,.021,RED)
		elif room_id=="kiln":
			for j in 3:_jar(a,(j-1)*.487,y+.036,.03,.712,[WHITE,JADE,"74b1e7"][(i+j)%3])
		elif room_id=="oven":
			for j in 3:_bread(a,(j-1)*.486,y+.157,.135,.85)
		elif room_id in ["dam","grove","post"] or i==1:
			for j in 8:
				var x=(j-3.5)*.179
				var h=.27+.064*cos(i+j)
				box(a,x,y+h*.5+.043,.098,.154,h,.334,[TEA,RED,TOAST,wall,VANILLA][(j+i)%5])
				_brick(a,x,y+.146,.267,.143,.031,.012,HONEY)
		else:
			for j in 4:
				var x=(j-1.5)*.356
				tube(a,x,y+.205,.112,.231,.321,[accent,VANILLA,RED,wall][j])
				tube(a,x,y+.213,.112,.251,.106,WHITE)
				tube(a,x,y+.39,.112,.243,.052,GOLD)
	box(a,0,2.055,0,w+.13,.139,.78,WALNUT)
	_plant(a,.51,2.12,0,.62)

func _basket(a,x,y,z,color,fruit=true):
	var p=group(a,Vector3(x,y,z))
	tube(p,0,.173,0,.568,.31,TIMBER,1.21)
	for i in 3:tube(p,0,.076+i*.1,0,.649+i*.035,.043,TOAST)
	for j in 8:
		var t=j*2.4
		var d=.197 if j<6 else .064
		ball(p,cos(t)*d,.334+int(j/6)*.115,sin(t)*d,.216,.22,.21,color)
	if fruit:leaf_spray(p,Vector3(0,.52,0),.198,"^548d32",4)

func _crate(a):
	box(a,0,.26,0,1.32,.49,.83,WALNUT)
	for i in 4:
		for side in [-1,1]:
			_brick(a,0,.15+i*.151,side*.414,1.35,.119,.084,HONEY)
			_brick(a,side*.628,.15+i*.151,0,.084,.119,.84,TIMBER)
	for i in [-1,1]:
		for s in [-1,1]:
			box(a,i*.643,.33,s*.394,.11,.678,.133,TOAST)
	for i in 4:
		var x=(i-1.5)*.284
		var c=[wall,accent,RED,HONEY][i]
		box(a,x,.694,.01,.259,.404,.531,c)
		_brick(a,x,.703,.017,.056,.426,.562,VANILLA)

func _hot(a,x,z,kind):
	var kiln=kind=="kiln"
	var r=.87 if kiln else .94
	for j in 6:
		var y=.112+j*.229
		var rr=r*(1.-pow(float(j)/7.,2)*.21)
		for i in 14:
			var t=(i+.5*(j%2))*TAU/14.
			var dx=sin(t)*rr
			var dz=cos(t)*rr*.83
			var c=["a95333","ba5b35","d1744b","d48a58"][(i*3+j)%4]
			if kiln:c=["6b6173","938082","b5856a","6c6574"][(i*3+j)%4]
			box(a,dx,y,dz,.43,.228,.242,c).rotation.y=t
	ball(a,0,1.285,0,r*1.68,.783,r*1.47,wall if kiln else RED)
	tube(a,0,1.859,-.222,.679,.954,DARK,.69)
	tube(a,0,2.257,-.222,.623,.154,TIMBER)
	box(a,0,.588,.854,1.21,1.026,.235,WALNUT)
	ball(a,0,.821,.855,1.24,.908,.24,WALNUT)
	box(a,0,.558,.974,.995,.752,.082,DARK)
	ball(a,0,.783,.982,1.,.676,.091,DARK)
	box(a,0,.236,1.019,1.277,.136,.451,HONEY)
	for i in 5:
		var dx=(i-2)*.157
		ball(a,dx,.421+.052*sin(i),1.047,.233,.423+.137*sin(i*7.),.11,"*ff6831")
		ball(a,dx,.375,1.101,.158,.231,.072,SUN)
	_point(Vector3(x,1.,z+1.462),"ff9140",1.14,2.42)

func _spinner(a,pos,kind):
	var obj=group(self,a.position+pos)
	moving_parts.append([obj,kind])
	return obj

func _wheel(a,x,z,valve):
	var y=1.023 if valve else 1.26
	var r=.525 if valve else 1.027
	var c=RED if valve else TIMBER
	box(a,0,.129,0,r*2.15,.222,.97,WALNUT)
	for s in [-1,1]:
		rod(a,Vector3(s*r*.69,.12,0),Vector3(0,y,-.1),.215,DARK)
	rod(a,Vector3(0,y,-.3),Vector3(0,y,.35),.25,IRON)
	var part=_spinner(a,Vector3(0,y,.34),"wheel")
	for j in 18:
		var t=TAU*j/18.
		var pt=Vector3(sin(t)*r,cos(t)*r,0)
		var next=Vector3(sin(t+TAU/18.)*r,cos(t+TAU/18.)*r,0)
		rod(part,pt,next,.142,c)
		if j%3==0:rod(part,Vector3.ZERO,pt,.114,c)
		if not valve:box(part,pt.x,pt.y,0,.238,.227,.358,HONEY).rotation.z=-t
	tube(part,0,0,.038,.48,.35,IRON).rotation.x=PI/2
	tube(part,0,0,.236,.278,.05,GOLD).rotation.x=PI/2
	ball(part,r*.64,0,.174,.131,.141,.316,TOAST)
	if room_id=="mill":
		tube(a,0,.392,.473,1.746,.438,"96877a")
		tube(a,0,.696,.473,1.575,.165,"b4a59a")

func _model(a,k,x,z):
	match k:
		"tv":_television(a)
		"photo":
			# Keep the portrait independent of the room's static MultiMesh batch.
			var cy=1.852
			_brick(a,0,cy,-.112,3.366,2.394,.155,WALNUT)
			_brick(a,0,cy,-.012,3.287,2.327,.073,HONEY)
			_brick(a,0,cy,.043,3.151,2.196,.048,GOLD)
			_brick(a,0,cy,.073,3.096,2.143,.025,SOIL)
			_brick(a,0,cy,.091,3.055,2.104,.022,WHITE)
			for s in [-1,1]:
				_brick(a,s*1.601,cy,.046,.061,2.265,.058,TIMBER)
				_brick(a,0,cy+s*1.127,.046,3.282,.063,.058,TIMBER)
				for sy in [-1,1]:
					_brick(a,s*1.601,cy+sy*1.127,.087,.116,.116,.047,TOAST).rotation.z=.7854
					ball(a,s*1.601,cy+sy*1.127,.122,.057,.057,.032,GOLD)
			var quad=QuadMesh.new()
			quad.size=Vector2(2.94,1.96)
			quad.orientation=PlaneMesh.FACE_Z
			photo_surface=MeshInstance3D.new()
			photo_surface.name="FamilyPortrait"
			photo_surface.mesh=quad
			photo_surface.position=Vector3(0,cy,.118)
			photo_surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			a.get_parent().add_child(photo_surface)
		"chest":
			for s in [-1,1]:
				for f in [-1,1]:box(a,s*.69,.096,f*.37,.193,.191,.192,WALNUT)
			box(a,0,.425,0,1.72,.641,1.001,WALNUT)
			for i in 3:
				box(a,0,.232+i*.174,0,1.747,.151,1.025,TIMBER if i==1 else HONEY)
			box(a,0,.143,0,1.784,.087,1.06,WALNUT)
			box(a,0,.744,0,1.78,.077,1.058,SOIL)
			box(a,0,.793,0,1.532,.025,.832,DARK)
			chest_lid=group(a.get_parent(),Vector3(0,.785,-.519))
			box(chest_lid,0,.124,.521,1.791,.227,1.076,HONEY)
			box(chest_lid,0,.222,.521,1.722,.084,1.008,TOAST)
			box(chest_lid,0,.241,.521,1.052,.092,.726,TIMBER)
			for s in [-1,1]:
				box(a,s*.624,.447,0,.128,.629,1.063,TEA)
				box(chest_lid,s*.624,.146,.521,.134,.281,1.122,TEA)
				for h in [.242,.644]:ball(a,s*.624,h,.541,.063,.062,.042,GOLD)
				for d in [.133,.917]:ball(chest_lid,s*.624,.287,d,.062,.044,.062,GOLD)
			box(chest_lid,0,-.029,1.079,.301,.33,.074,GOLD)
			ball(chest_lid,0,-.037,1.131,.108,.108,.022,SOIL)
			_brick(chest_lid,0,-.082,1.135,.049,.101,.019,SOIL)
			_brick(chest_lid,0,.293,.529,.343,.037,.343,GOLD).rotation.y=.785
			_brick(chest_lid,0,.322,.529,.231,.035,.231,TEA).rotation.y=.785
			batch(chest_lid)
		"bed":
			_legs(a,2.08,3.09,.43)
			box(a,0,.382,0,2.16,.21,3.165,TIMBER)
			box(a,0,.559,0,2.09,.284,3.,WHITE)
			box(a,0,.775,-1.391,2.06,1.03,.208,HONEY)
			box(a,0,.977,-1.26,1.83,.45,.106,TOAST)
			for s in [-1,1]:
				box(a,.97*s,.716,-1.391,.194,1.481,.21,WALNUT)
				ball(a,.97*s,1.48,-1.391,.235,.236,.232,HONEY)
				box(a,.488*s,.773,-.866,.903,.248,.625,VANILLA).rotation.x=.153
			box(a,0,.741,.508,2.172,.208,2.11,fabric)
			box(a,0,.821,-.37,2.185,.172,.389,wall)
			for s in [-1,1]:
				box(a,s*.862,.852,.583,.061,.027,1.838,TOAST)
				box(a,0,.852,.555+s*.789,1.881,.027,.063,TOAST)
			for i in 3:
				for j in 2:
					var xx=(i-1)*.547
					var zz=.228+j*.591
					_brick(a,xx,.855,zz,.272,.021,.272,accent).rotation.y=.785
					_brick(a,xx,.867,zz,.141,.026,.141,VANILLA).rotation.y=.785
		"closet":
			box(a,0,1.,0,1.626,2.039,.815,WALNUT)
			for s in [-1,1]:
				box(a,s*.386,1.137,.407,.759,1.732,.114,HONEY)
				box(a,s*.377,1.276,.471,.595,1.17,.065,TIMBER)
				box(a,s*.377,1.276,.51,.469,1.021,.039,TOAST)
				ball(a,s*.113,1.01,.579,.126,.136,.134,GOLD)
			box(a,0,2.086,0,1.775,.175,.927,TIMBER)
			box(a,0,.173,.058,1.709,.247,.847,HONEY)
			_plant(a,.375,2.177,0,.56)
		"desk","paper":
			_table(a,1.76 if k=="paper" else 2.,.954)
			_papers(a,-.329,.856,.07)
			tube(a,.285,.961,.174,.199,.213,wall)
			rod(a,Vector3(.285,.958,.17),Vector3(.48,1.419,-.02),.029,SOIL)
			ball(a,.443,1.329,0,.117,.321,.064,WHITE).rotation.z=-.389
			if k=="desk":
				tube(a,.729,.88,-.19,.299,.107,DARK)
				tube(a,.729,1.123,-.19,.05,.511,GOLD)
				tube(a,.729,1.428,-.19,.44,.337,wall,.62)
				ball(a,.729,1.269,-.19,.239,.108,.239,SUN)
			else:_papers(a,.449,.853,-.19)
		"stove":
			box(a,0,.431,0,1.78,.838,1.039,wall)
			box(a,0,.929,0,1.843,.155,1.075,DARK)
			box(a,0,.474,.529,1.445,.444,.103,IRON)
			box(a,0,.483,.592,1.21,.29,.027,SOIL)
			for j in 5:ball(a,(j-2)*.195,.45,.616,.152,.221,.032,"*ef8936")
			for i in [-1,1]:
				tube(a,i*.475,1.035,.011,.682,.073,WALNUT)
				ball(a,i*.622,.803,.573,.127,.105,.12,GOLD)
			tube(a,-.45,1.229,0,.541,.342,RED,1.18)
			tube(a,-.45,1.416,0,.672,.068,WHITE)
			ball(a,-.45,1.465,0,.182,.144,.182,DARK)
			box(a,-.45,1.286,0,.894,.091,.113,DARK)
			tube(a,.443,1.201,0,.42,.316,DARK)
			ball(a,.443,1.363,0,.131,.072,.141,GOLD)
			tube(a,.703,1.991,-.289,.17,2.008,IRON)
		"bench":
			_legs(a,2.,.97,.384)
			box(a,0,.566,-.33,2.012,.999,.416,wall)
			box(a,0,.363,0,1.928,.444,.953,fabric)
			for s in [-1,1]:
				box(a,s*.91,.512,0,.254,.489,1.04,wall)
				box(a,s*.39,.633,.135,.761,.207,.728,accent)
				var cushion=box(a,s*.529,.87,-.086,.465,.444,.155,VANILLA)
				cushion.rotation=Vector3(-.318,.174*s,.073*s)
				ball(a,s*.527,.869,.012,.068,.068,.03,fabric)
		"tea":
			tube(a,0,.294,0,.296,.588,TIMBER)
			tube(a,0,.111,0,.735,.146,HONEY)
			tube(a,0,.6,0,1.416,.129,HONEY)
			tube(a,0,.668,0,1.207,.028,VANILLA)
			tube(a,0,.684,0,1.097,.031,TOAST)
			_plant(a,.155,.709,-.197,.534)
			for s in [-1,1]:
				tube(a,s*.372,.729,.193,.295,.032,WHITE)
				tube(a,s*.372,.817,.193,.166,.159,wall,1.3)
				tube(a,s*.372,.901,.193,.187,.01,WALNUT)
		"plant":_plant(a,0,.007,0,1.58)
		"tree":
			tube(a,0,.261,0,.675,.522,TIMBER,1.21)
			tube(a,0,.526,0,.875,.126,TOAST)
			tube(a,0,.591,0,.765,.052,SOIL)
			tube(a,0,1.03,0,.161,.932,WALNUT)
			for j in 5:
				var t=j*2.4
				var h=1.3+j*.109
				ball(a,.276*sin(t),h,.276*cos(t),.835,.777,.847,["5a9a42","4c7736","85b146"][j%3])
				if room_id=="orchard":
					for n in 2:ball(a,.591*sin(t+n*.437),h,.591*cos(t+n*.437),.216,.229,.232,"f29929")
		"wood":
			for i in 3:
				for j in 3-i:rod(a,Vector3(-.7,.178+.265*i,-.298+.316*j+i*.157),Vector3(.7,.178+.265*i,-.298+.316*j+i*.157),.309,TIMBER)
			for s in [-1,1]:box(a,s*.48,.399,0,.074,.808,.892,WALNUT)
		"barrel":
			tube(a,0,.487,0,.833,1.,HONEY)
			for y in [.121,.791,.985]:tube(a,0,y,0,.861,.063,IRON)
			tube(a,0,1.,0,.745,.05,TOAST)
			tube(a,.172,1.026,-.128,.131,.051,TIMBER)
		"bag":
			for j in 3:
				var px=(j-1)*.554
				var h=1. if j==1 else .816
				var p=group(a,Vector3(px,0,.236 if j==1 else -.112))
				ball(p,0,h*.465,0,.749,h,.749,"efcc8c")
				tube(p,0,h,0,.324,.224,"f4d796",1.47)
				tube(p,0,h-.049,0,.383,.076,fabric)
				ball(p,0,h*.492,.369,.304,.304,.048,HONEY)
				ball(p,0,h*.524,.397,.116,.219,.036,VANILLA).rotation.z=.47
		"box":_crate(a)
		"shelf","pigeon":_shelf(a,k=="pigeon")
		"orange","herbs","pottery":
			_table(a,2.04 if k=="pottery" else 1.938,.96,.6)
			if k=="orange":
				_basket(a,-.475,.635,0,"f79521")
				_basket(a,.446,.635,0,"f7ad29")
			elif k=="herbs":
				for i in 3:_plant(a,(i-1)*.593,.634,0,.887)
			else:
				for i in 3:_jar(a,(i-1)*.65,.638,0,1.38 if i==1 else .974,[JADE,VANILLA,"92cbd0"][i])
		"till","bake","stall":
			var w=2.53 if k!="till" else 2.024
			box(a,0,.43,0,w,.872,.942,TIMBER)
			for j in 8:_brick(a,(j-3.5)*w*.119,.427,.476,w*.111,.686,.066,wall)
			box(a,0,.899,0,w+.119,.118,1.059,TOAST)
			box(a,0,.136,0,w+.105,.121,1.,HONEY)
			if k=="till":
				box(a,.328,1.061,0,.816,.216,.704,DARK)
				box(a,.328,1.268,-.126,.692,.383,.331,wall)
				box(a,.328,1.338,.053,.485,.154,.042,"*affabb")
				for j in 5:tube(a,j*.119+.088,1.196,.159,.074,.085,VANILLA)
				_papers(a,-.556,.98,.103)
			elif k=="bake":
				for i in [-1,0,1]:
					if x<0. and i>=0 and game.story.m==2 and game.book.parcel_person()<0 and not Duty.baking(game):continue
					box(a,i*.798,.974,0,.729,.077,.905,WALNUT)
					for j in 3:_bread(a,i*.798,1.103,(j-1)*.268,.864)
			else:
				_basket(a,-.89,.954,0,RED)
				if game.clock>=preload("res://counter_keeper.gd").CLOSE:return
				_papers(a,-.12,.975,.08)
				tube(a,.838,1.01,.07,.451,.077,WALNUT)
				tube(a,.838,1.13,.07,.319,.212,GOLD,.48)
				ball(a,.838,1.279,.07,.104,.119,.104,GOLD)
				for i in 9:
					var xx=(i-4)*.3
					var c=accent if i%2==0 else VANILLA
					box(a,xx,2.912,-1.367,.305,.105,.68,c).rotation.x=.34
					ball(a,xx,2.79,-1.04,.296,.225,.106,c)
		"wheel","valve":_wheel(a,x,z,k=="valve")
		"kiln","oven":_hot(a,x,z,k)
		"spin":
			tube(a,0,.335,0,1.025,.639,TIMBER,.729)
			tube(a,0,.667,0,1.545,.113,TOAST)
			var wheel=_spinner(a,Vector3(0,.763,0),"spin")
			tube(wheel,0,0,0,1.012,.108,IRON)
			_jar(wheel,0,.058,0,1.37,"579494")
		"clock":
			box(a,0,1.151,0,1.79,2.344,.74,WALNUT)
			box(a,0,1.334,.35,1.68,2.372,.159,TIMBER)
			for s in [-1,1]:
				tube(a,.869*s,1.146,.294,.18,2.23,HONEY)
				tube(a,.869*s,.162,.294,.283,.191,WALNUT)
			tube(a,0,1.829,.438,1.719,.279,GOLD).rotation.x=PI/2
			tube(a,0,1.829,.589,1.568,.058,WHITE).rotation.x=PI/2
			for i in 12:
				var t=TAU*i/12.
				box(a,sin(t)*.641,1.829+cos(t)*.641,.633,.054,.124,.052,TIMBER).rotation.z=-t
			var hand=float(game.clock)*TAU/12.
			for h in [hand,hand*12.]:
				var length=.365 if h==hand else .564
				rod(a,Vector3(0,1.829,.684),Vector3(sin(h)*length,1.829+cos(h)*length,.684),.072,DARK)
			ball(a,0,1.829,.739,.147,.147,.082,RED)
			var swing=_spinner(a,Vector3(0,1.24,.573),"swing")
			tube(swing,0,-.351,0,.052,.763,GOLD)
			ball(swing,0,-.764,0,.398,.422,.114,GOLD)
		"chime":
			for s in [-1,1]:
				box(a,s*.744,1.05,0,.174,2.14,.226,WALNUT)
				box(a,s*.744,.116,0,.279,.198,1.132,TIMBER)
			box(a,0,2.106,0,1.87,.228,.324,HONEY)
			var bell=_spinner(a,Vector3(0,2.043,.042),"bell")
			tube(bell,0,-.56,0,1.04,.903,"d79532",.56)
			tube(bell,0,-.984,0,1.236,.189,GOLD)
			for h in [-.318,-.826]:tube(bell,0,h,0,.771 if h>-.5 else 1.018,.075,GOLD)
			ball(bell,0,-1.181,0,.325,.412,.324,DARK)
		"reel":
			_table(a,1.799,.8,.513)
			for i in 5:
				var xx=(i-2)*.224
				rod(a,Vector3(xx,.587,0),Vector3(xx*1.66,2.289-.093*(i%2),-.149),.052,HONEY,.6)
				ball(a,xx*1.16,.937,.03,.193,.19,.099,IRON)
			for i in 12:
				var t=TAU*i/12.
				rod(a,Vector3(.39*sin(t),.795+.39*cos(t),.311),Vector3(.39*sin(t+PI/6.),.795+.39*cos(t+PI/6.),.311),.165,RED if (i/3)%2 else VANILLA)
		"mini":_living_tank(a,true)
		"tank":
			if room_id=="port":
				_living_tank(a,false)
				return
			box(a,0,.287,0,1.958,.513,.965,TIMBER)
			box(a,0,.968,0,1.883,.843,.916,"258998")
			for y in [.554,1.411]:box(a,0,y,0,2.08,.127,1.059,DARK)
			for i in 4:
				var fishbody=_spinner(a,Vector3((i-1.5)*.438,.814+(i%2)*.296,.473),"fish")
				var col=[GOLD,WHITE,RED,accent][i]
				ball(fishbody,0,0,0,.299,.139,.079,col)
				box(fishbody,-.172,0,0,.094,.1,.046,col).rotation.z=.785
				ball(fishbody,.082,.013,.039,.049,.045,.029,DARK)
		"control":
			box(a,0,.609,0,2.39,1.256,.984,wall)
			box(a,0,1.438,-.279,2.479,.784,.471,DARK)
			for i in 3:
				var xx=(i-1)*.709
				tube(a,xx,1.518,.016,.538,.144,TOAST).rotation.x=PI/2
				tube(a,xx,1.518,.088,.483,.041,VANILLA).rotation.x=PI/2
				var needle=_spinner(a,Vector3(xx,1.518,.135),"needle")
				rod(needle,Vector3.ZERO,Vector3(.05*sin(i*4.),.177,0.),.037,RED)
				tube(a,xx,1.276,.269,.139,.075,["*59e3a9",SUN,"*ff6056"][i])
		"game","prize":
			var c=[accent,"319fb6","6e64c4"][int(abs(x)*8)%3]
			var w=1.45 if k=="prize" else 1.114
			box(a,0,.49,0,w,.964,.964,DARK)
			box(a,0,1.519,-.233,w,.895,.664,c)
			var screen=group(a,Vector3(0,1.473,.322))
			screen.rotation.x=-.42
			box(screen,0,0,0,w,.823,.247,c)
			_brick(screen,0,0,.146,w-.111,.713,.048,"142245")
			box(a,0,1.931,-.132,w+.086,.224,.816,c)
			box(a,0,1.931,.285,w-.152,.126,.048,"*ed83d7")
			for s in [-1,1]:box(a,s*w*.407,.507,.488,.033,.83,.026,"*41e2ec")
			box(a,0,.989,.278,w+.074,.168,.659,c)
			tube(a,.169,1.107,.414,.11,.062,SUN)
			tube(a,.336,1.107,.414,.11,.062,RED)
			tube(a,-.19,1.161,.412,.054,.191,DARK)
			ball(a,-.19,1.274,.411,.158,.161,.161,RED)
			var side=11 if k=="prize" else 8
			for j in side:
				var xx=(j-(side-1)*.5)*.102
				var height=1+int(fposmod(7.+4.*sin(j*4.+x),4.))
				for t in height:
					_brick(screen,xx,.206-t*.096,.19,.086,.073,.037,["*69e8ff","*ffd650","*ec6398"][t%3])
			_brick(screen,.137,-.235,.182,.391,.05,.034,"*89eec8")
			ball(screen,-.107,-.13,.186,.086,.086,.062,"*fbf0b0")
			if k=="prize":_point(Vector3(x,2.2,z+1.2),"c672fb",2.2,4.4)

func _xz():
	return Vector2(hero.position.x,hero.position.z)

func _vec(v):
	return Vector3(v.x,.046,v.y)

func _free(v):
	if abs(v.x)>5.04 or abs(v.y)>3.32:return false
	for rect in blockers:
		if rect.has_point(v):return false
	return true

func _grid():
	grid.region=Rect2i(-40,-26,81,53)
	grid.cell_size=Vector2.ONE*CELL
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for x in range(-40,41):
		for z in range(-26,27):
			var q=Vector2i(x,z)
			if not _free(grid.get_point_position(q)):grid.set_point_solid(q)
	for point in points:
		var loc=point.pos+Vector2(0,point.rect.size.y*.5+.633)
		if room_id=="home" and point.kind=="bench":loc=point.pos-Vector2(0,1.17)
		point.approach=grid.get_point_position(_nearest_cell(loc))

func _nearest_cell(loc):
	var q=Vector2i((loc/CELL).round()).clamp(Vector2i(-40,-26),Vector2i(40,26))
	if not grid.is_point_solid(q):return q
	var best=q
	var dist=INF
	for x in range(maxi(q.x-20,-40),mini(q.x+21,41)):
		for y in range(maxi(q.y-20,-26),mini(q.y+21,27)):
			var p=Vector2i(x,y)
			if grid.is_point_solid(p):continue
			var d=grid.get_point_position(p).distance_squared_to(loc)
			if d<dist:
				dist=d
				best=p
	return best

func _distance(i):
	var v=_xz()
	var r=points[i].rect
	return v.distance_to(v.clamp(r.position,r.end))

func _update_nearest():
	nearest=-1
	var best=1.17
	for i in points.size():
		var d=_distance(i)
		if d<best:
			best=d
			nearest=i

func _route(loc,id=-1):
	_stand()
	path.clear()
	pending=id
	var cells=grid.get_point_path(_nearest_cell(_xz()),_nearest_cell(loc))
	if cells.is_empty():
		pending=-1
		_say("前面是柜子，试试旁边的空地。")
		return
	for c in cells:path.append(c)
	pointer=_vec(cells[-1])
	pointer_active=true
	msg_timer=0.

func _target(i,photos=false):
	to_photos=photos
	if exiting or _panel_open() or i<0 or i>=points.size():return
	if seated>=0:
		var same=i==seated
		_stand()
		if same:return
	stick.reset()
	if _distance(i)<1.19:_interact(i)
	else:_route(points[i].approach,i)

func _interact(i):
	if exiting or _panel_open() or i<0 or i>=points.size():return
	_reset_route()
	var p=points[i]
	var f=p.pos-_xz()
	body.rotation.y=atan2(f.x,f.y)
	var a=p.action
	if a=="keeper":keeper.begin();return
	if a=="tickets":
		_sound("seed")
		keeper.read_tags()
		return
	if a=="pup":_open_panel("pup");return
	if a=="music_box":
		if music_stand.rows.is_empty():_say("回卧室，去书桌上听听这首曲子。");return
		_open_panel("music_box")
		return
	if a=="skillet":
		if not Meal.meeting(game):_say(Meal.hint(game));return
		_open_panel("skillet")
		return
	if a=="imprint" or (a=="story" and bedroom and to_photos is String and print_frame):
		to_photos=false
		_open_panel("imprint")
		return
	if a=="story" and bedroom and to_photos:
		to_photos=false
		stick.reset()
		press_id=-9
		panel_active=true
		overlay.hide()
		game.book.layer=83
		game.bay.outing.album(game.book)
		return
	if a=="baker":
		if game.book.parcel_person()>=0 or game.story.m!=2:
			_say("纸包已经系好。路上留意镇民的行程。")
			return
		open_story()
		return
	if a=="story" and room_id=="home" and bedroom and game.story.m==23 and game.story.sleep_until<=game.day:
		open_story()
		return
	if a=="story" and room_id=="home" and bedroom and game.story.m==3 and game.story.sleep_until<=game.day and not game.story.sites.has("C"):
		open_story()
		return
	if a=="swap":
		_swap()
		return
	if a=="tea":
		if is_instance_valid(visitor):talk_guest()
		else:_exit("tea")
		return
	if a=="tv":
		open_tv()
		return
	if a in ["photo","chest","aquarium","cook"] or (bedroom and a=="sleep"):
		_open_panel(a)
		return
	if a in ["fishing_1","sleep","wardrobe","story","market","shop","cook","craft","fish","arcade","coop","album"]:
		_exit(a)
		return
	busy=.45
	if a.begins_with("gift:"):
		var id=a.substr(5)
		if int(local_state.get("gift",0))>=int(game.day):
			_say("今天已经领取过了，明早再来吧。")
		elif _save_change("gift",int(game.day),id):
			_sound("ding")
			_say("收到 %s × %d，已经放进背包。"%GIFTS[id])
		return
	match a:
		"note":
			if Dawn.ready_at(game,room_id):
				_open_panel("dawn")
				return
			_sound("seed")
			_say(NOTES[room_id])
		"ring":
			bell_count=3 if game.story.m>=22 else 2
			next_bell=0.
			_say("两岸都应过了。第三声，报平安。" if bell_count==3 else ("绳子收住了。两岸的人点齐了，才有第三声。" if game.story.m>=6 else "一声上高处，两声开内闸。绳子收住了。"))
		"machine":
			if _save_change("on",not machine):
				_sound("hoe")
				if room_id=="dam":_say("旁通闸开启，水位正在下降。" if machine else "旁通闸关闭，水位恢复平稳。")
				else:_say("听，齿轮转起来了。" if machine else "齿轮慢慢停了下来。")
		"rest":
			seated=i
			standing_spot=hero.position
			busy=0.
			body.rotation.y=0.
			_sit_pose()
			_sound("bird" if room_id=="grove" else "seed")
			_say({"grove":"林子里传来两声短哨，是白鹭回巢了。","arcade":"把刚才的节奏悄悄记在掌心。","dam":"夜班壶里还有一杯姜茶。","bell":"海风穿过钟楼，带着黄铜的余音。"}.get(room_id,"靠着软垫发一会儿呆，炉火噼啪作响。"))

func _sit_pose():
	var p=points[seated].pos
	if room_id=="home":
		var q=points[seated].turn
		var at=p+home_decor.DIR[q]*.457
		hero.position=Vector3(at.x,.373,at.y)
		body.rotation.y=-q*PI*.5
	else:
		hero.position=Vector3(p.x,.373,p.y+.457)
	hero_shadow.visible=false
	for leg in legs:
		_pose(leg[0],-1.45)
		_pose(leg[1],1.49+sin(anim_time*2.2)*.085)
		_pose(leg[2],-.04)
	_pose(chest,-.05)
	_pose(head,-.19+.038*sin(anim_time*1.7))

func _stand():
	if seated<0:return
	hero.position=standing_spot
	hero_shadow.visible=true
	seated=-1
	msg_timer=0.

func _sound(k,pitch=1.):
	if game.get("sounds")!=null:game.sounds.play(k,-17.,pitch)

func _say(s):
	message=s
	msg_timer=5.4

func _reset_route():
	path.clear()
	pending=-1
	pointer_active=false

func _swap():
	if room_id!="home" or exiting or _panel_open():return
	_sound("seed",.8)
	_exit("living" if bedroom else "bedroom")

func resume_store():
	exiting=false
	process_mode=Node.PROCESS_MODE_INHERIT
	show()
	hud.show()
	cam.make_current()
	room_frame(true)
	stick.reset()
	press_id=-9
	wait_input=.18
	hover=""
	zones.clear()
	if counter_point>=0:
		points[counter_point].title="自助买卖" if keeper.late else "买卖货物"
		counter_point=-1
		counter_slip=""
	keeper.pack_orders()
	_update_nearest()
	overlay.queue_redraw()

func _exit(a=""):
	if exiting:return
	room_frame(false)
	exiting=true
	stick.reset()
	_reset_route()
	leave.emit("living" if bedroom and a=="" else a)

func _title(i):
	if seated==i:return "起身"
	var p=points[i]
	if p.action=="baker" and game.book.parcel_person()>=0:return "第一炉  ·  已取"
	if p.action=="note" and Dawn.ready_at(game,room_id):
		return "贝壳邮袋" if room_id=="post" else "早饭单与配方"
	if p.action=="skillet" and range_table.scene=="done":return "吃过早饭" if game.clock<12. else "收好餐具"
	if p.action=="machine" and machine:return "关闭阀门" if room_id=="dam" else "停止转动"
	if p.action.begins_with("gift:") and int(local_state.get("gift",0))>=int(game.day):return "今日已领"
	return p.title

func _use():
	if nearest>=0:_target(nearest)
	elif pending>=0:_target(pending)
	else:
		var best=INF
		var id=0
		for i in points.size():
			if _distance(i)<best:
				best=_distance(i)
				id=i
		_target(id)

func _letter_step():
	if room_id!="home" or game.story.m!=3 or is_instance_valid(visitor):return -1
	var tonight=game.story.sleep_until>game.day
	if not tonight:
		if game.story.sites.has("C"):return -1
		var pin=game.bay.trail.focus
		if pin.get("target")=="site" and pin.get("zone")=="C":return -1
	var action=("sleep" if tonight else "story") if bedroom else "swap"
	for i in points.size():
		if points[i].action==action:return i
	return -1

func _tap(at):
	if _panel_open():return
	for key in zones:
		if zones[key].has_point(at):
			match key:
				"close":_exit("outdoors" if bedroom else "")
				"duty":Duty.show(self)
				"ledger":_target(keeper.point)
				"decor":open_decor()
				"swap":_swap()
				"counter_slip":_target(counter_point)
				"letter_step":
					var goal=_letter_step()
					if goal>=0:_target(goal)
				"shelf":open_shelf()
				"photos","prints":
					for i in points.size():
						if points[i].kind=="desk":
							_target(i,"prints" if key=="prints" else true)
							break
				"guest","visitor":talk_guest()
				"light":
					if _save_change("lit",not lit):
						_illumination()
						_sound("seed")
						_say("吊灯亮起来了。" if lit else "吊灯熄了，房间里安静下来。")
				"names":show_labels=not show_labels
				"use":_use()
				_:
					if key is int:_target(key)
			return
	var origin=cam.project_ray_origin(at+margin)
	var direction=cam.project_ray_normal(at+margin)
	var pick=-1
	var closest=INF
	for i in points.size():
		var hit=points[i].bounds.intersects_ray(origin,direction)
		if hit!=null:
			var distance=origin.distance_squared_to(hit)
			if distance<closest:
				closest=distance
				pick=i
	if is_instance_valid(visitor) and visitor.hit_distance(origin,direction)<closest:
		talk_guest()
		return
	if pick>=0:
		_target(pick)
		return
	var pos=Plane(Vector3.UP,0.).intersects_ray(origin,direction)
	if pos==null:return
	if abs(pos.x)<1.02 and pos.z>3.35 and pos.z<4.52:_exit()
	elif abs(pos.x)<5.49 and abs(pos.z)<3.66:_route(Vector2(pos.x,pos.z))

func _input(e):
	if opening_mask or exiting or _panel_open():return
	if keeper and keeper.speaking:
		get_viewport().set_input_as_handled()
		if e is InputEventKey and e.pressed and not e.echo:
			if e.keycode==KEY_ESCAPE:keeper.back()
			elif e.keycode in [KEY_SPACE,KEY_ENTER,KEY_E]:keeper.choose("next")
		elif (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.device!=InputEvent.DEVICE_ID_EMULATION)) and e.pressed:
			for k in zones:
				if zones[k].has_point(e.position-margin):
					keeper.choose(k)
					break
		return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if not e.pressed or e.echo:return
		match e.keycode:
			KEY_ESCAPE:_exit()
			KEY_SPACE,KEY_E,KEY_ENTER,KEY_KP_ENTER:_use()
			KEY_L:
				if zones.has("light"):_tap(zones.light.get_center())
			KEY_N:show_labels=not show_labels
			KEY_M:
				if music_stand:_target(points.find(music_stand.point))
			KEY_B:open_decor()
			KEY_TAB:_swap()
			KEY_G:talk_guest()
		return
	if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION:return
	if margin!=Vector2.ZERO and (e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag):
		e=e.xformed_by(Transform2D(0.,-margin))
	if stick.consume(e):
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseMotion:
		hover=""
		for k in zones:
			if zones[k].has_point(e.position):hover=k;break
		return
	var touch=e is InputEventScreenTouch
	if not touch and not (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT):return
	get_viewport().set_input_as_handled()
	var id=e.index if touch else -1
	if e.pressed:
		press_id=id
		press_pos=e.position
	elif press_id==id:
		press_id=-9
		if wait_input<=0. and press_pos.distance_to(e.position)<43. and not e.canceled:_tap(e.position)

func _notification(what):
	# The farm translates the Android back request into a single Escape key.
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		if stick:stick.reset()
		press_id=-9

func _animate(dt):
	if pup_corner:pup_corner.tick(dt)
	if range_table:range_table.step(dt)
	if baker:baker.pose(dt,0.,0.,hero.position-baker.position,false)
	if home_decor:home_decor.art.animate(anim_time)
	for row in glass_fish:
		var obj=row[0]
		var phase=anim_time*.91+row[2]
		obj.position=row[1]+Vector3(.215*sin(phase),.025*sin(phase*2.8),0)
		obj.rotation.y=PI*.5-1.54*clampf(cos(phase)*5.,-1.,1.)
		obj.rotation.z=.09*sin(phase*4.)
	for row in moving_parts:
		var obj=row[0]
		match row[1]:
			"wheel":
				if machine:obj.rotation.z-=dt*.786
			"needle":obj.rotation.z=lerp_angle(obj.rotation.z,(-.74 if machine else .67)+.052*sin(anim_time*4.),minf(dt*2.,1.))
			"spin":obj.rotation.y+=dt*.894
			"swing":obj.rotation.z=.339*sin(anim_time*2.64)
			"fish":obj.rotation.z=.194*sin(anim_time*3.57+obj.position.x*4.)
			"bell":obj.rotation.z=.377*sin(anim_time*10.)*clampf(bell_count+next_bell,0.,1.)
	if bell_count>0 or next_bell>0.:
		next_bell-=dt
		if next_bell<=0. and bell_count>0:
			_sound("plucked",[.998,1.186,.792][bell_count-1])
			bell_count-=1
			next_bell=.519

func _process(dt):
	if exiting:return
	if room_transition>0.:
		room_transition=maxf(0.,room_transition-dt)
		overlay.queue_redraw()
	if _panel_open():
		if baker:baker.pose(dt,0.,0.,hero.position-baker.position,true)
		if is_instance_valid(visitor) and visitor.framing and visible:visitor.chat(dt)
		return
	if is_instance_valid(visitor) and visitor.framing:visitor.stop_chat()
	if is_instance_valid(leaving_guest) and leaving_guest.depart_step(dt):_finish_farewell()
	anim_time+=dt
	wait_input-=dt
	msg_timer-=dt
	_animate(dt)
	if keeper:
		keeper.tick(dt)
		if keeper.speaking:return
	var v=stick.axis
	if v.length()<.02:
		v=Vector2(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))).limit_length(1.)
	if seated>=0:
		if v.length()>.01:_stand()
		else:
			motion(dt,anim_time,false)
			_sit_pose()
			if is_instance_valid(visitor):visitor.advance(dt)
			nearest=seated
			if pulse>.04:
				pulse=0.
				overlay.queue_redraw()
			pulse+=dt
			return
	var prev=_xz()
	var pos=prev
	var distance=minf(dt,.1)*3.58
	if v.length()>.01:
		_reset_route()
		v=v.rotated(-.104)
		var step=v*distance
		if _free(pos+Vector2(step.x,0)):pos.x+=step.x
		if _free(pos+Vector2(0,step.y)):pos.y+=step.y
	elif path.size()>0:
		while distance>0. and path.size()>0:
			var next=path.front()
			var gap=pos.distance_to(next)
			pos=pos.move_toward(next,distance)
			distance-=gap
			if gap<.0001 or pos.distance_squared_to(next)<.00001:path.pop_front()
	hero.position=_vec(pos)
	hero_shadow.position=Vector3(pos.x,.039,pos.y)
	var delta=pos-prev
	var moving=delta.length_squared()>.00001
	if moving:
		body.rotation.y=lerp_angle(body.rotation.y,atan2(delta.x,delta.y),minf(1.,dt*16.))
	motion(dt,anim_time,moving,delta.length())
	if boot_contact and game.get("sounds")!=null:
		game.sounds.play("foot",lerpf(-30.,-24.,_gait),.94+.1*_gait)
	if is_instance_valid(visitor):visitor.advance(dt)
	_update_nearest()
	if path.is_empty():
		pointer_active=false
		if pending>=0:
			var id=pending
			pending=-1
			if _distance(id)<=1.27:_interact(id)
			else:_say("再靠近一点就可以使用了。")
	if exiting:return
	pulse+=dt
	if pulse>.032:
		pulse=0.
		overlay.queue_redraw()

func _card(c,x,y,w,h,color,r,edge=Color.TRANSPARENT,line=1):
	var b=StyleBoxFlat.new()
	b.bg_color=Color(color)
	b.set_corner_radius_all(r)
	if edge.a>0:
		b.border_color=edge
		b.set_border_width_all(line)
	c.draw_style_box(b,Rect2(x,y,w,h))

func _text(c,x,y,w,text,fs,color,bold=false):
	while fs>13 and FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>w:fs-=1
	var pos=Vector2(x,y+fs*.35)
	if bold:c.draw_string_outline(FONT,pos,text,HORIZONTAL_ALIGNMENT_CENTER,w,fs,1,Color(color))
	c.draw_string(FONT,pos,text,HORIZONTAL_ALIGNMENT_CENTER,w,fs,Color(color))

func _button(c,key,title,x,y,w,h,important=false,px=20):
	zones[key]=Rect2(x,y,w,h)
	var bg="1f6a5a" if important else "fff5d8"
	if hover is String and key==hover:bg="145146" if important else "ffdd91"
	_card(c,x,y+4,w,h,"14263077",21)
	_card(c,x,y,w,h,bg,21,Color("fff1c9"),2)
	_text(c,x+5,y+h*.49,w-10,title,px,"fff3d6" if important else "194441",true)

func _label_position(x,y,w,p,actor):
	# Protect both the tap targets and the portrait button as furnishings move.
	var fallback=Vector2(x,y)
	var best=INF
	for dy in [0.,-56.,56.,-112.,112.,168.]:
		for dx in [0.,-111.,111.,-222.,222.]:
			var v=Vector2(clampf(x+dx,44.,1195.-w),clampf(y+dy,113.,639.))
			if p.kind in ["bench","mini"] and p.pos.y>=2.:
				v.y=clampf(615.+dy,117.,645.)
			var area=Rect2(v-Vector2(5,9),Vector2(w+10,56))
			if area.intersects(Rect2(605,43,156,64)):continue
			if area.intersects(Rect2(8,493,282,248)):continue
			var allowed=true
			for key in zones:
				if zones[key].intersects(area):
					allowed=false
					break
			if not allowed:continue
			var score=absf(dx)+absf(dy)
			if area.grow(14.).has_point(actor):score+=154.
			if is_instance_valid(visitor):
				var head_at=visitor.head_point()
				if area.grow(32.).has_point(head_at):score+=215.
				if area.grow(19.).has_point(head_at+Vector2(0,55)):score+=129.
			if score<best:
				best=score
				fallback=v
			if score==0:return v
	return fallback

func _paint(c):
	if exiting or not is_instance_valid(game):return
	zones.clear()
	if keeper and keeper.speaking:
		keeper.paint(c)
		return
	_card(c,25,22,338,70,"123c38ee",22,Color("ffe4a4"),2)
	_text(c,36,57,170,theme_data[0],25,"fff5dc",true)
	_text(c,211,57,137,theme_data[1],17,"fbcc7f")
	if _owns_cups():
		_button(c,"decor","布置",377,25,108,59,true,21)
		_button(c,"shelf","杯架",496,25,109,59,false,21)
	elif room_id=="home":_button(c,"decor","布置",402,25,123,59,true,22)
	if bedroom and not game.bay.outing.record(game).get("photos",{}).is_empty():_button(c,"photos","相册",700,25,90,59,false,21)
	if room_id=="home":_button(c,"swap","去客厅" if bedroom else "进卧室",636 if _owns_cups() else 548,25,140,59,true,21)
	if counter_point>=0:
		var slip=Rect2(379,23,406,66)
		zones["counter_slip"]=slip
		_card(c,379,27,406,66,"192e3766",17)
		_card(c,379,23,406,66,"ffebba",17,Color("fffcdf"),2)
		_card(c,385,29,91,54,"20584a",13)
		_text(c,385,56,91,"去柜台",20,"fff4cb",true)
		_text(c,478,56,302,counter_slip,18,"593617",true)
	elif keeper:
		_button(c,"ledger","夜间自助   ·   翻开灯下账本" if keeper.late else "桂姨在店   ·   19:00 后自助",393,25,374,59,false,20)
	elif Duty.PEOPLE.has(room_id):
		var who=game.book.D.PEOPLE[Duty.PEOPLE[room_id]][0]
		_button(c,"duty",who+"的便条   ·   今日去向",391,25,362,59,false,20)
	_button(c,"names","隐藏名称" if show_labels else "显示名称",802,25,143,59)
	_button(c,"light","关灯" if lit else "开灯",958,25,110,59)
	_button(c,"close","出门" if room_id=="home" else "离开房间",1081,25,171,59,true)
	if print_frame:
		var a=label_at(print_frame.mesh.position)
		_button(c,"prints","木刻集",a.x-68,maxf(93,a.y-84),136,51,false,20)
		zones.prints=Rect2(a.x-83,maxf(93,a.y-84),166,127)
	if is_instance_valid(visitor) and visitor.passes_stick() and stick.owner==stick.FREE:
		c.draw_arc(stick.center,94.,0,TAU,64,Color("fff2ce56"),2.,true)
		c.draw_circle(stick.center,27.,Color("27685e26"),true,-1.,true)
		c.draw_arc(stick.center,27.,0,TAU,40,Color("fff2ce71"),2.,true)
	else:stick.paint(c)
	if is_instance_valid(visitor):visitor.paint_button(c)
	_button(c,"use",_title(nearest) if nearest>=0 else ("前往中" if pending>=0 else "靠近互动"),1039+stick.edge.x,620,206,82,true,25)
	if pointer_active:
		var mark=label_at(pointer)
		c.draw_arc(mark,13.+sin(anim_time*5.)*2.,0.,TAU,24,Color("fff2ba"),3.,true)
	if show_labels:
		if music_stand:music_stand.face()
		var actor=label_at(hero.position+Vector3.UP*1.23)
		for i in points.size():
			var p=points[i]
			var at=label_at(p.head)
			var title=_title(i)
			var w=maxf(83.,title.length()*17.+33.)
			var x=clampf(at.x-w*.5,11.,1269.-w)
			var y=maxf(99.,at.y-34.)
			if absf(actor.x-at.x)<w*.5+27 and absf(actor.y-y)<68:y=maxf(101.,actor.y-83.)
			if p.action=="photo":y=label_at(Vector3(p.pos.x,.46,p.pos.y)).y-8.
			if (room_id=="home" and p.kind!="photo") or range_table or p.action=="music_box":
				var anchor=_label_position(x,y,w,p,actor)
				if anchor.distance_to(Vector2(x,y))>48.:
					var from=anchor+Vector2(w*.5,18.)
					var to=label_at(p.head-Vector3.UP*.413)
					if not is_instance_valid(visitor) or not visitor.obscures(from,to):
						c.draw_line(from,to,Color("fff0c2cb"),2.,true)
				x=anchor.x
				y=anchor.y
			var active=i==nearest or i==pending or i==counter_point
			var tint="ffd26a" if active else ("ffe8ae" if hover is int and hover==i else "fff5ddf3")
			_card(c,x,y+2,w,36,"412a2566",15)
			_card(c,x,y,w,36,tint,15,Color("fcf5d2"),1)
			c.draw_circle(Vector2(x+14,y+18),4.2,Color("a34421") if active else Color("278477"),true,-1,true)
			_text(c,x+16,y+18,w-20,title,17,"193f38",active)
			zones[i]=Rect2(x-4,y-8,w+8,54)
		if is_instance_valid(visitor):visitor.paint_label(c)
	if msg_timer>0.:
		_card(c,222,692,835,81,"143b39f5",22,Color("ffdd92"),2)
		if message.length()>31:
			_text(c,243,716,793,message.left(28),20,"ffedbd",true)
			_text(c,243,748,793,message.substr(28),20,"fff3d8")
		else:_text(c,241,732,797,message,21,"fff3d8",true)
	else:
		var hint="点地面或用左摇杆移动   ·   轻点家具互动" if game.get("mobile_ui") else "点地面或用 WASD 移动   ·   空格互动   ·   Esc 离开"
		if is_instance_valid(visitor):hint="轻点来访的朋友或右侧茶杯，聊聊身边的摆设" if game.get("mobile_ui") else "点访客或按 G 聊天   ·   按 B 布置房间   ·   Esc 离开"
		if pending>=0:hint="正在走向  "+_title(pending)
		var goal=_letter_step()
		if pending<0 and goal>=0 and not _panel_open():
			var tonight=game.story.sleep_until>game.day
			var note="明早再看回信" if tonight else "第 %d 天  ·  书桌来信"%game.day
			if game.story.choices.size()>2:
				var from_xu=int(game.story.choices[2])==0
				if tonight:note="明早许婆留地址" if from_xu else "明早程汐送旧图"
				else:note="许婆的字条" if from_xu else "程汐的旧图"
			var verb=("走到床边" if tonight else "去读信") if bedroom else "走进卧室"
			_card(c,409,710,462,66,"153d39ef",23,Color("ffdf91"),2)
			_text(c,418,743,250,note,21,"fff4d5",true)
			_button(c,"letter_step",verb+"  ›",669,714,198,57,false,22)
			zones.letter_step=Rect2(409,710,462,66)
			return
		_card(c,334,727,612,49,"163e40dd",19)
		_text(c,343,751,594,hint,18,"fff7db")

# A live 3D entertainment cabinet, with an original pixel-art coastal scene.
func _television(a):
	_legs(a,2.48,.984,.254)
	box(a,0,.366,0,2.492,.454,.943,WALNUT)
	box(a,0,.159,0,2.532,.093,.977,TIMBER)
	for s in [-1,1]:
		box(a,s*.846,.372,.469,.755,.343,.055,HONEY)
		box(a,s*.846,.372,.51,.624,.235,.037,TIMBER)
		ball(a,s*.846,.372,.553,.108,.109,.085,GOLD)
		box(a,s*1.167,.36,0,.084,.379,1.,TIMBER)
	_brick(a,0,.363,.482,.852,.344,.04,SOIL)
	for i in 5:
		_brick(a,.036+i*.075,.375,.505,.062,.258,.051,[wall,accent,RED,VANILLA,JADE][i])
	box(a,-.217,.31,.516,.374,.141,.198,IRON)
	ball(a,-.164,.324,.618,.04,.04,.022,"*65fbbb")
	box(a,0,.633,0,2.609,.14,1.094,HONEY)
	box(a,0,.699,0,2.536,.053,1.043,TOAST)
	for s in [-1,1]:
		rod(a,Vector3(.769*s,.875,-.174),Vector3(.936*s,.742,.094),.064,DARK)
		rod(a,Vector3(.769*s,.875,-.174),Vector3(.797*s,.74,-.368),.059,DARK)
		box(a,.913*s,.755,.11,.287,.045,.142,IRON)
	# The screen tilts up to face the room camera.
	var tv=group(a,Vector3(0,1.547,-.133))
	tv.rotation.x=-.222
	box(tv,0,0,0,2.408,1.454,.237,DARK)
	box(tv,0,0,.111,2.339,1.393,.07,"19252b")
	box(tv,0,-.654,.158,.087,.022,.019,VANILLA)
	ball(tv,1.034,-.649,.163,.049,.042,.021,"*5dffca")
	var panel=QuadMesh.new()
	panel.size=Vector2(2.188,1.231)
	panel.orientation=PlaneMesh.FACE_Z
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture=_title_screen()
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var display=MeshInstance3D.new()
	display.mesh=panel
	display.material_override=mat
	tv.add_child(display)
	display.position=Vector3(0,.024,.162)
	# Two palm-sized gamepads sit on the cabinet ledge.
	for s in [-1,1]:
		var pad=group(a,Vector3(.37*s,.826,.313))
		pad.rotation=Vector3(-.195,s*.245,0)
		var col=TEA if s>0 else RED
		box(pad,0,0,0,.495,.132,.218,VANILLA)
		for f in [-1,1]:
			ball(pad,f*.221,.004,.052,.183,.174,.345,col).rotation.y=f*.271
		box(pad,-.117,.082,-.005,.142,.046,.042,DARK)
		box(pad,-.117,.082,-.005,.043,.045,.137,DARK)
		tube(pad,.079,.087,.031,.058,.035,TEA)
		tube(pad,.145,.088,-.033,.063,.037,RED)

func _title_screen():
	var img=Image.create(144,81,false,Image.FORMAT_RGB8)
	for y in 81:
		var col=Color("1f5296").lerp(Color("51dce7"),y/54.) if y<54 else Color("228db4").lerp(Color("13549e"),(y-54)/27.)
		img.fill_rect(Rect2i(0,y,144,1),col)
	for i in 3:
		var x=[6,45,99][i]
		var y=[18,34,12][i]
		img.fill_rect(Rect2i(x,y,26,4),Color("dbfcec"))
		img.fill_rect(Rect2i(x+6,y-4,12,4),Color("fffed5"))
	for i in 23:
		var x=2+(i*71)%132
		var y=56+(i*17)%23
		img.fill_rect(Rect2i(x,y,8,1),Color("75e3d8"))
	for j in 144:
		var h=roundi(10.+6.*sin(j*.14)+4.*sin(j*.179))
		img.fill_rect(Rect2i(j,55-h,1,h),Color("29999b"))
	img.fill_rect(Rect2i(17,65,111,4),Color("ffbf53"))
	img.fill_rect(Rect2i(22,69,102,3),Color("d47635"))
	img.fill_rect(Rect2i(16,61,113,5),Color("b7eb59"))
	img.fill_rect(Rect2i(19,60,107,3),Color("81c846"))
	for i in [0,1]:
		var x=[27,104][i]
		img.fill_rect(Rect2i(x+4,47,4,14),Color("754130"))
		img.fill_rect(Rect2i(x-1,37,14,15),Color("2a7352"))
		img.fill_rect(Rect2i(x-4,40,19,9),Color("3eaa56"))
		img.fill_rect(Rect2i(x+1,35,9,9),Color("79db59"))
		img.fill_rect(Rect2i(x+5,39,4,4),Color("ffa434"))
	for i in [0,1,2]:
		var x=10+i*10
		for j in 4:
			var y=6+j
			var w=6-2*maxi(j-1,0)
			img.fill_rect(Rect2i(x+int((6-w)/2),y,w,1),Color("ff5853"))
		img.fill_rect(Rect2i(x+2,6,2,1),Color("327bb3"))
	var art=["....oo..oo....","....oo..oo....","....oo..oo....","...owwoowwo...","...owwwwwwo...","..owwwwwwwwo..","..owobwwobwo..","..owwwppwwwo..","..opwwwwwwpo..","...oyyyyyyo...","..owycyycywo..","..ooccccccoo..","...obboobbo..."]
	var colors={"o":"442d52","w":"fff8df","p":"ff8881","c":"22bcbe","y":"ffd14d","b":"372455"}
	for y in art.size():
		for x in art[y].length():
			var token=art[y][x]
			if token in colors:img.fill_rect(Rect2i(51+x*3,23+y*3,3,3),Color(colors[token]))
	for p in [Vector2i(42,33),Vector2i(96,19),Vector2i(122,28)]:
		img.fill_rect(Rect2i(p.x-1,p.y-4,3,9),Color("ffe574"))
		img.fill_rect(Rect2i(p.x-4,p.y-1,9,3),Color("fff686"))
	return ImageTexture.create_from_image(img)

# A tabletop diorama mirrors the journal. No items are removed for display.
func _living_tank(a,mini):
	var w=1.397 if mini else 2.052
	var depth=.763 if mini else 1.03
	var z=depth*.5
	var gifts=Aquarium.awards(game.story)
	var entries=Aquarium.catalog(game.story)
	for dx in [-1,1]:
		box(a,dx*(w*.5-.129),.221,0,.146,.46,depth*.8,WALNUT)
		box(a,dx*(w*.5-.129),.087,0,.164,.066,depth*.825,GOLD)
	box(a,0,.351,0,w-.055,.337,depth-.09,TIMBER)
	box(a,0,.351,z-.023,w-.22,.218,.078,HONEY)
	ball(a,0,.351,z+.026,.107,.087,.054,GOLD)
	for y in [.539,1.361]:
		box(a,0,y,0,w,.124,depth,WALNUT)
		box(a,0,y+.01,z,.026+w,.034,.019,GOLD)
	box(a,0,.952,-.05,w-.105,.785,depth-.18,"116786")
	box(a,0,1.222,-.045,w-.099,.212,depth-.177,"35bbbd")
	box(a,0,1.289,z-.075,w-.076,.029,.064,"*99ffed")
	box(a,0,.623,z-.072,w-.087,.092,.15,"ebc082")
	for side in [-1,1]:
		box(a,side*(w*.5-.049),.94,z-.069,.061,.758,.079,TEA)
		box(a,side*(w*.5-.082),.978,z-.069,.019,.736,.062,"*adfffa")
	for i in 10:
		var x=(i/9.-.5)*(w-.371)
		ball(a,x,.672,z-.061,.114,.074,.074,[TOAST,WHITE,"6cab9a"][i%3])
	for i in gifts:
		if i==1:
			box(a,0,.711,z-.015,.27,.072,.089,WALNUT)
			box(a,0,.806,z-.012,.14,.121,.073,SUN)
			box(a,0,.894,z-.012,.188,.049,.105,RED)
		else:
			var x=(w*.5-.246)*(-1 if i==0 else 1)
			for j in [-1,0,1]:
				var c=["88ee74","58c87b"] if i==0 else ["ff7356","ffc177"]
				ball(a,x+j*.067,.777,z-.012,.067,.246 if j else .389,.059,c[abs(j)]).rotation.z=-j*.32
	var ids=[]
	for i in 9:
		if entries[i][0]>0:ids.append(i)
	if gifts.size()==3:
		ids.push_front(9)
		for j in 5:
			var angle=TAU*j/5.
			ball(a,sin(angle)*.073,1.464+cos(angle)*.073,0,.079,.18,.08,SUN).rotation.z=-angle
		ball(a,0,1.462,.026,.189,.18,.107,GOLD)
	for j in mini(3,ids.size()):
		var i=ids[j]
		var co=["86dbed","ff9454",GOLD,"68edbd","80ccff","ea97cd",WHITE,"ff9380","bec6ff",SUN][i]
		var p=a.position+Vector3([0.,-.213,.215][j],[1.031,1.197,.866][j],z+.033)
		var swim=group(a.get_parent() if mini else self,p)
		glass_fish.append([swim,p,j*2.06])
		ball(swim,0,0,0,.233,.126,.078,co)
		box(swim,-.137,0,0,.082,.079,.046,co).rotation.z=.785
		for side in [-1,1]:ball(swim,.071,.012,.034*side,.036,.037,.019,DARK)
		if i==9:
			for dx in [-1,0,1]:box(swim,.05+.036*dx,.083,0,.026,.076 if dx==0 else .058,.036,GOLD)
