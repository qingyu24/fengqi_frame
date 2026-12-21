extends Node
# One small model stays in the room. Music can finish after leaving the close-up.
const Book=preload("res://clockwork_book.gd")
const Model=preload("res://clockwork_model.gd")
var h
var model
var perch
var tunes
var home=false
var rows=[]
var point
var selected=-1
var active=-1
var seconds=0.
var left=0.
var turn=0.
var power=0.
var frozen=false
var mounted=false
var started=false

func build(room,boxes):
	h=room
	home=h.room_id=="home"
	rows=boxes
	if home:
		perch=h.group(h.home_decor.models.desk,Vector3(-.531,1.064,.176))
		perch.scale=Vector3.ONE*.238
		for item in h.points:
			if item.kind=="desk":
				point=item.duplicate(true)
				break
		point.action="music_box"
		point.title="八音盒"
	else:
		var x=-2.08
		var z=2.58
		var a=h.group(h.fixed,Vector3(x,0,z))
		h.tube(a,0,.104,0,.91,.144,"793e2d",.84)
		h.tube(a,0,.17,0,.69,.118,"ba7036",.75)
		h.tube(a,0,.486,0,.33,.54,"985129",.79)
		h.ball(a,0,.408,0,.43,.36,.43,"d38a3f")
		h.tube(a,0,.558,0,.373,.072,"ffcc77")
		h.tube(a,0,.702,0,.32,.126,"803924",2.4)
		h.tube(a,0,.82,0,1.28,.17,"874027",1.03)
		h.tube(a,0,.896,0,1.32,.043,"f7ae55")
		h.tube(a,0,.932,0,1.305,.045,"7c3721")
		h.tube(a,0,.957,0,1.20,.032,"f8cb87")
		h.tube(a,0,.978,0,1.115,.019,"146761")
		perch=h.group(h,Vector3(x,1.29,z))
		perch.scale=Vector3.ONE*.467
		var rect=Rect2(x-.644,z-.637,1.288,1.274)
		h.blockers.append(rect.grow(.29))
		point={"kind":"clockwork","action":"music_box","title":Book.name_of(rows[0].who)+"的回礼",
		"pos":rect.get_center(),"rect":rect,"bounds":AABB(Vector3(x-.657,0,z-.65),Vector3(1.314,2.07,1.30)),
		"head":Vector3(x,2.17,z)}
	h.points.append(point)
	reload()

func face():
	if home:point.head=h.to_local(perch.global_position)+Vector3(-.11,.27,.31)

func reload():
	rows=Book.rows(h.game,h.room_id)
	if is_instance_valid(model):model.free()
	model=null
	if rows.is_empty():
		point.title="已带回卧室"
		var r=h.group(perch)
		h.box(r,0,-.61,0,1.199,.062,.74,"ffecd3")
		h.ball(r,.34,-.568,0,.24,.081,.24,"b74532")
		return
	selected=rows[0].who
	model=Model.new()
	perch.add_child(model)
	model.build(rows[0],true)
	if not home:point.title=Book.name_of(selected)+"的回礼"
	face()

func select(p):
	if active==p.who and is_instance_valid(tunes):return
	if not tunes:
		tunes=preload("res://clockwork_tunes.gd").new()
		tunes.setup(self)
	tunes.begin(p.who,p.cloth)
	active=p.who
	seconds=0.
	left=0.
	power=0.
	turn=0.
	tunes.tick(0.,0.,audible())

func audible():
	return is_instance_valid(h) and is_instance_valid(h.game) and h.game.sounds.enabled and not h.game.sounds.muted and h.game.sounds.music and not frozen

func wind(amount):
	if frozen or not tunes:return
	if left<=0.:seconds=0.
	left=minf(14.,left+amount*14.)
	turn=fposmod(turn+amount*TAU,TAU)
	tunes.click()
	started=true

func stop():
	left=0.
	power=0.
	if tunes:tunes.hush()
	active=-1
	started=false

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		frozen=true
		if tunes:tunes.tick(0.,power,false)
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:
		frozen=false

func _process(dt):
	if frozen or not is_instance_valid(h) or not is_instance_valid(h.game) or not is_instance_valid(tunes):return
	if h.exiting or not h.visible:
		if active!=-1:stop()
		return
	var in_view=is_instance_valid(h.music_ui)
	if not in_view and (h._panel_open() or not home or active!=selected):
		if active!=-1:stop()
		return
	dt=minf(.1,dt)
	left=maxf(0.,left-dt)
	power=smoothstep(0.,2.,left)
	tunes.tick(dt,power,audible())
	if not started:return
	seconds+=dt*(.25+.75*power)
	if not in_view and model:model.pose(seconds,power,turn)
	if left<=0.:started=false

func _exit_tree():stop()
