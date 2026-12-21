extends "res://conversation_page.gd"

const POST=preload("res://packet_service.gd")
const PAINT=["298984","4d80a3","b99641","865779","bd5238"]
const NAMES=["青帆","银鱼","芦花","弦月","归雁"]
const VOICE=["门牌被浪卷走了。你认得这片帆，以后就找得到我。","小的那个在吃饭团，非要把鱼尾留到最后。","以前号码写在芦席上。入冬一收席，邮差就找不着了。","那晚我拿锅盖敲了好久，风太大，岸上听不见。","五份饭，何满自己那份呢？明天我给他留一碗。"]
const HOME=Rect2(1056,25,191,68)
const LAND=Rect2(948,646,277,105)
const PAD=Vector2(149,653)
const TEAL=Color("113f40")
const RIM=Color("ffe4a0")
const WAVE=Color("c0fff4")
const ROCKS=[Vector2(403,443),Vector2(881,443)]
var viewport3
var paint
var oars=[]
var rowing=0.
var seals=preload("res://boat_stub_art.gd").new()
const WATER="""
shader_type canvas_item;
render_mode unshaded;
uniform bool dawn;
uniform float wave;
float hash(vec2 x){
 vec3 f=fract(x.xyx*vec3(.113,.122,.177));
 f+=dot(f,f.yzx+27.12);
 return fract((f.x+f.y)*f.z);
}
float noise(vec2 p){
 vec2 a=floor(p),f=fract(p); f=f*f*(3.-2.*f);
 return mix(mix(hash(a),hash(a+vec2(1.,0.)),f.x),mix(hash(a+vec2(0.,1.)),hash(a+1.),f.x),f.y);
}
void fragment(){
 vec2 p=UV;
 float u=wave*.31;
 float h=noise(p*vec2(7.,12.)+vec2(u,-u));
 float v=noise(p*vec2(21.,61.)+vec2(h*2.+u,h-u));
 float r=noise(p*vec2(60.,190.)+vec2(h+v*2.,u*.5));
 float fog=clamp(1.-p.y+.3*(h-.5)+.2*(v-.5),0.,1.);
 vec3 c=dawn?mix(vec3(.04,.33,.4),vec3(.36,.84,.76),fog):mix(vec3(.03,.18,.27),vec3(.55,.33,.51),fog);
 vec3 sun=dawn?vec3(1.,.89,.57):vec3(1.,.50,.24);
 float beam=1.-smoothstep(.0,.24,abs(p.x-.63+.14*p.y+.1*(h-.5)));
 c=mix(c,sun,(.34*beam+.58*pow(fog,5.)));
 c+=.065*(v-.5)+.048*(r-.5);
 float light=smoothstep(.61,.8,.4*v+.6*r);
 c+=light*mix(vec3(.14,.22,.23),sun*.82,beam);
 COLOR=vec4(c,1.);
}
"""
var morning=true
var passenger=0
var manifest={}
var day=0
var seats=[]
var hosts=[]
var launch
var parcel
var boat=Vector2(640,553)
var speed=Vector2.ZERO
var goal=Vector2.INF
var course=[]
var stick=Vector2.ZERO
var keys={}
var t=0.
var drift=0.
var paused=false
var dialog=-1
var warning=""
var trace=[]
var pulse=0.
var elapsed=0.
var cargo=false
var seen=0
var camera_light

var guest_id=-1

func start(book,guest=-1):
	b=book
	g=b.game
	size=Vector2(1280,800)
	mouse_filter=MOUSE_FILTER_STOP
	var d=g.story.ferry
	day=g.day
	morning=POST.route(g)==0
	seen=int(d.get("met",0)) & 31
	manifest=d.get("crate",{}).duplicate(true)
	cargo=not manifest.is_empty() and not manifest.get("hand",false)
	passenger=NAMES.find(manifest.ship) if cargo else -1
	var first=NAMES.find(str(d.get("stub",{}).get("first","")).trim_suffix("号"))
	if not cargo:
		guest_id=guest
		passenger=guest if guest in range(5) else next_guest(maxi(0,first))
	for i in 5:seats.append(Vector2(144+248*posmod(i+day-2,5),253+9*cos(i*2.7)))
	_build()

func next_guest(start_index):
	for j in 5:
		var i=posmod(j+start_index,5)
		if (seen & (1<<i))==0:return i
	return posmod(start_index,5)

func world(p):
	return Vector3((p.x-640.)/80.,0.,(p.y-400.)/64.)

func _build():
	var surface=ColorRect.new()
	surface.size=size
	surface.show_behind_parent=true
	surface.mouse_filter=MOUSE_FILTER_IGNORE
	paint=ShaderMaterial.new()
	paint.shader=Shader.new()
	paint.shader.code=WATER
	paint.set_shader_parameter("dawn",morning)
	surface.material=paint
	add_child(surface)
	viewport3=SubViewport.new()
	viewport3.own_world_3d=true
	viewport3.size=Vector2i(960,600) if g.compact else Vector2i(1280,800)
	viewport3.transparent_bg=true
	viewport3.gui_disable_input=true
	viewport3.msaa_3d=Viewport.MSAA_DISABLED if g.compact else Viewport.MSAA_2X
	add_child(viewport3)
	var cam=Camera3D.new()
	viewport3.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect=Camera3D.KEEP_WIDTH
	cam.size=16.
	cam.position=Vector3(0,16,12)
	cam.look_at(Vector3.ZERO)
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fff1d8" if morning else "c9c3ff")
	env.ambient_light_energy=.74 if morning else .56
	cam.environment=env
	camera_light=DirectionalLight3D.new()
	viewport3.add_child(camera_light)
	camera_light.rotation_degrees=Vector3(-51,-37,0)
	camera_light.light_energy=1.23 if morning else 1.05
	camera_light.light_color=Color("fff2cf" if morning else "ffbd88")
	for i in 5:hosts.append(_house(i))
	var shore=g.group(viewport3)
	for pos in ROCKS:
		var island=g.group(shore,world(pos))
		for j in 9:
			var x=.53*cos(2.4*j)
			var z=.32*sin(2.4*j)
			g.ball(island,x,.035,z,.63,.33+j%3*.19,.52,["526567","75867d","a6a387"][j%3])
			g.ball(island,x,.24+.09*(j%3),z,.54,.15,.43,"799346")
		for k in 16:
			var x=cos(k*3.21)*.49
			var z=sin(k*2.5)*.3
			g.rod(island,Vector3(x,.15,z),Vector3(x+.12,.49+(k%5)*.112,z),.041,"adc65c")
			if k%3==0:g.ball(island,x+.12,.52+(k%5)*.112,z,.075,.21,.08,"d28c42")
	for side in [-1,1]:
		for j in 9:g.box(shore,side*(7.92-.44*j),.06,4.98,.425,.17,2.3,"b87341" if j%2 else "cd9052")
		for j in 3:
			var x=side*(7.8-1.65*j)
			g.tube(shore,x,.15,3.92,.23,.61,"694532")
			g.tube(shore,x,.39,3.92,.245,.11,"e2bd7c")
			g.ball(shore,x,.59,3.92,.2,.25,.2,"*ffb44c")
	g.batch(shore)
	launch=g.group(viewport3)
	var hull=g.group(launch)
	g.ball(hull,0,.11,0,.84,.42,1.64,"6f402d")
	g.ball(hull,0,.21,0,.85,.31,1.61,"ecac55")
	g.ball(hull,0,.29,0,.69,.18,1.36,"8b4232")
	for s in [-1,1]:
		var oar=g.group(launch,Vector3(.19*s,.52,0))
		g.rod(oar,Vector3.ZERO,Vector3(.54*s,-.49,.22),.05,"f0bf70")
		g.ball(oar,.58*s,-.53,.24,.12,.055,.27,"eeb765")
		oars.append(oar)
	g.ball(hull,0,.48,.17,.41,.48,.33,"27777a")
	g.ball(hull,0,.77,.17,.4,.42,.39,"522f28")
	g.tube(hull,0,.92,.17,.74,.085,"e2b265")
	g.tube(hull,0,1.,.17,.42,.18,"f3c978",.76)
	g.tube(hull,0,.96,.17,.44,.075,"a5472f")
	g.batch(hull)
	parcel=g.box(launch,0,.49,-.33,.39,.27,.35,"fff2c6" if cargo else "ed6841")
	launch.position=world(boat)

func _house(i):
	var p=g.group(viewport3,world(seats[i]))
	var col=PAINT[i]
	g.ball(p,0,.09,0,2.62,.52,1.34,"64372b")
	g.ball(p,0,.19,0,2.59,.44,1.34,col)
	g.box(p,0,.32,0,2.16,.15,1.1,"e7af65")
	g.box(p,-.14,.68,-.14,1.35,.75,.86,"ffe6b2")
	for k in 3:
		var x=-.59+k*.445
		g.box(p,x,.7,.302,.354,.51,.055,"693f31")
		g.box(p,x,.72,.343,.29,.39,.044,"*ffac46" if not morning else "31787a")
		g.box(p,x,.72,.38,.034,.42,.034,"a35e37")
		g.box(p,x,.74,.38,.31,.04,.034,"a35e37")
	for side in [-1,1]:
		g.box(p,-.14,1.14,-.14+side*.31,1.66,.11,.78,col).rotation.x=side*.45
		for k in 9:g.box(p,-.91+.19*k,1.2,-.14+side*.31,.04,.046,.78,col).rotation.x=side*.45
	g.box(p,-.14,1.37,-.14,1.77,.105,.13,"653325")
	g.tube(p,.88,.96,-.08,.059,1.57,"7c482e")
	g.box(p,1.063,1.55,-.08,.41,.3,.068,col)
	g.box(p,1.035,1.54,-.04,.085,.25,.026,"fff0cb")
	g.ball(p,-.76,.78,.53,.208,.304,.21,"*ffc65c")
	g.tube(p,-.76,.99,.53,.043,.174,"6e4934")
	for k in 3:
		g.tube(p,.65+.145*k,.47,.31,.139,.22,"ad5233")
		g.ball(p,.65+.145*k,.63,.31,.21,.28+.07*sin(i+k),.21,"71a445")
		g.ball(p,.65+.145*k,.77,.34,.09,.102,.11,"ffd145")
	if i%2==1:g.tube(p,-.64,1.35,-.29,.16,.56,"734640")
	else:g.box(p,-.15,.83,.48,.82,.12,.39,col).rotation.x=.18
	if i==0:
		for j in 5:g.box(p,-.78+j*.31,.87,.51,.15,.06,.46,"ffedb8").rotation.x=.20
	elif i==1:
		for j in 3:
			g.ball(p,-.61+.36*j,.62,.576,.24,.125,.09,"a0e2ed")
			g.ball(p,-.77+.36*j,.63,.571,.10,.147,.06,"58a2b6")
	elif i==2:
		for j in 6:
			g.rod(p,Vector3(-.89,.38,.23),Vector3(-1.12+.07*j,1.14+.19*sin(j),.23),.04,"90a24c")
			g.ball(p,-1.12+.07*j,1.16+.19*sin(j),.23,.09,.23,.10,"fff4b0")
	elif i==3:
		for j in 5:g.ball(p,-.67+j*.25,.85-.13*sin(.77*j),.49,.128,.156,.124,"*ff9327")
	else:
		for j in 5:
			g.box(p,-.75+j*.36,1.18,.246,.14,.05,.69,"f0a04c").rotation.x=.45
		g.ball(p,.74,.8,.35,.42,.40,.39,"61932e")
		g.ball(p,.74,.92,.45,.14,.16,.14,"ff8334")
	g.batch(p)
	return p

func dock(i):return seats[i]+Vector2(0,101)
func nearby():
	for i in 5:
		if boat.distance_to(dock(i))<80.:return i
	return -1

func steer(p):
	course.clear()
	if p.y<305:
		for i in 5:
			if absf(p.x-seats[i].x)<124:
				if guest_id<0 and not cargo and seen==31:passenger=i
				p=dock(i)
				break
	p=p.clamp(Vector2(65,311),Vector2(1215,584))
	# Choose a channel between shoals when crossing the tide line.
	if p.y<385. and boat.y<385. and absf(p.x-boat.x)>140.:
		course.append(Vector2(boat.x,308))
		course.append(Vector2(p.x,308))
	elif (boat.y-443.)*(p.y-443.)<0.:
		var lane=640.
		var dist=INF
		for x in [174.,640.,1106.]:
			var d=absf(x-boat.x)+absf(x-p.x)
			if d<dist:dist=d;lane=x
		if boat.y>546 or boat.y<337:course.append(Vector2(lane,boat.y))
		else:
			lane=[174.,640.,1106.][0 if boat.x<403 else (1 if boat.x<881 else 2)]
		course.append(Vector2(lane,307 if p.y<443. else 562))
	course.append(p)
	goal=course.pop_front()

func stop():
	keys.clear()
	stick=Vector2.ZERO
	finger=-2
	pressed=""
	goal=Vector2.INF
	course.clear()
	speed=Vector2.ZERO

func back():
	if not live:return
	dispose()
	b.active=null
	if guest_id>=0:b.TIDES.inbox(b,guest_id)
	else:POST.open(b)

func deliver():
	if dialog!=-1:
		if guest_id>=0 or cargo or seen==31:back();return
		passenger=next_guest(passenger+1)
		dialog=-1
		warning=""
		return
	if nearby()!=passenger:
		steer(dock(passenger))
		return
	stop()
	if day!=g.day or not g.bay.at_site("F") or not POST.available(g) or b.active!=self:
		back()
		return
	var d=g.story.ferry
	if d.get("crate",{})!=manifest:
		back()
		return
	var before=g.market_snapshot()
	d.met=int(d.get("met",0)) | (1<<passenger)
	if cargo:
		d.crate.hand=true
		d.crate.greeting=VOICE[passenger]
	if not g.save_game():
		g.market_restore(before)
		warning="没能写下回执。船单没变，靠稳后可重试。"
		return
	if warning!="":g.say("回执已保存")
	warning=""
	seen=int(d.met)&31
	dialog=passenger
	if cargo:parcel.hide()
	g.sounds.play("ding")
	pulse=1.

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		stop()
		paused=true
		queue_redraw()

func _input(e):
	if not live or not is_visible_in_tree():return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if e.echo:return
		var k=e.keycode
		if not e.pressed:keys.erase(k);return
		if paused:paused=false;return
		if k==KEY_ESCAPE:back()
		elif k in [KEY_SPACE,KEY_ENTER,KEY_E]:deliver()
		elif k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_W,KEY_A,KEY_S,KEY_D]:
			keys[k]=true
			course.clear()
			goal=Vector2.INF
		return
	if not (e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag):return
	get_viewport().set_input_as_handled()
	if e.device==InputEvent.DEVICE_ID_EMULATION:return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
	var p=get_global_transform_with_canvas().affine_inverse()*e.position
	var id=-1 if e is InputEventMouse else e.index
	if e is InputEventMouseMotion or e is InputEventScreenDrag:
		if id==finger and pressed=="pad":stick=((p-PAD)/61.).limit_length()
		return
	if e.pressed:
		if paused:paused=false;return
		if finger!=-2:return
		finger=id
		if HOME.has_point(p):pressed="back"
		elif LAND.has_point(p):pressed="land"
		elif dialog<0 and PAD.distance_to(p)<117.:
			pressed="pad"
			goal=Vector2.INF
			course.clear()
			stick=((p-PAD)/61.).limit_length()
		elif dialog<0 and p.y<600:pressed="sail"
	elif id==finger:
		var job=pressed
		finger=-2
		pressed=""
		stick=Vector2.ZERO
		if e.canceled:return
		if job=="back" and HOME.has_point(p):back()
		elif job=="land" and LAND.has_point(p):deliver()
		elif job=="sail":steer(p)

func _process(delta):
	if not live or paused:return
	var dt=minf(.075,delta)
	t+=dt
	paint.set_shader_parameter("wave",t)
	var pace=clampf(speed.length()/240.,0.,1.)
	rowing+=dt*(2.+pace*5.)
	for i in 2:
		oars[i].rotation.y=(i*2.-1.)*.65*sin(rowing)*pace
		oars[i].rotation.x=.28*(cos(rowing)*pace-.5)
	pulse=maxf(0.,pulse-dt)
	for i in 5:
		hosts[i].position.y=.033*sin(t*1.9+2*i)
		hosts[i].rotation.z=.026*sin(t*2.+i)
	var force=stick
	if keys.size():
		force=Vector2(int(keys.has(KEY_D) or keys.has(KEY_RIGHT))-int(keys.has(KEY_A) or keys.has(KEY_LEFT)),int(keys.has(KEY_S) or keys.has(KEY_DOWN))-int(keys.has(KEY_W) or keys.has(KEY_UP))).limit_length()
	if goal.is_finite():
		if goal.distance_to(boat)<16.:
			goal=Vector2.INF if course.is_empty() else course.pop_front()
		if goal.is_finite():force=(goal-boat).limit_length(58.)/58.
	if dialog>=0:force=Vector2.ZERO
	drift=sin(t*.95)*88.*maxf(0.,1.-absf(boat.y-443.)/112.)
	speed=speed.lerp(force*272.+Vector2(drift,0.),1.-exp(-dt*10.))
	boat=(boat+speed*dt).clamp(Vector2(62,300),Vector2(1218,593))
	for rock in ROCKS:
		if boat.distance_to(rock)<102.:
			var dir=(boat-rock).normalized()
			boat=rock+dir*102.
			speed=speed.slide(dir)
			if goal.is_finite() and goal.distance_to(rock)<105.:goal=Vector2.INF
	if speed.length()>12.:
		launch.rotation.y=lerp_angle(launch.rotation.y,atan2(-speed.x,-speed.y),1.-exp(-dt*9.))
		warning=""
	launch.position=world(boat)+Vector3.UP*(.02*sin(3*t))
	launch.rotation.z=sin(t*3.1)*.056
	launch.rotation.x=.045*sin(t*4.)
	elapsed+=dt
	if elapsed>=.042:
		elapsed=0.
		trace.push_front(boat)
		if trace.size()>17:trace.pop_back()
	queue_redraw()

func _pond(p,r,c):
	draw_set_transform(p,0.,Vector2(1.,.43))
	_dot(0,0,r,c)
	draw_set_transform(Vector2.ZERO)

func _draw():
	if not viewport3:return
	seals.c=self
	for i in 204:
		var p=Vector2(fposmod(173*i+30*sin(t*.72+i),1280.),fposmod(71*i+3*sin(t+i),800.))
		var gold=absf(p.x-780+sin(i)*120)<114
		_stroke(p.x,p.y,p.x+7+(i*13)%39,p.y-2,1.6+i%3,Color(RIM if gold else WAVE,.1+.18*absf(sin(i+t))))
	for i in 5:
		var p=seats[i]
		_pond(p+Vector2(0,8),112,Color("12353e6d"))
		for j in 9:
			var x=p.x-64+12*sin(j+t*2.)
			_stroke(x,p.y+50+j*6,x+20,p.y+50+j*6,3,Color(COIN,.45-j*.043))
		_pond(dock(i),60+5*sin(t*3.),Color("ffde7180" if i==passenger else "baffff2e"))
	for p in ROCKS:_pond(p,88,Color("0c454a9f"))
	for j in 3:
		var x=160+478*j
		var sign_x=signf(sin(t*.95))
		for k in 3:
			var px=x+sign_x*(k*22-22+12*sin(t*2.))
			for s in [-1,1]:_stroke(px,443+s*7,px+sign_x*8,443,3,Color("ffecc29c"))
	if goal.is_finite():
		var d=goal-boat
		for i in range(1,int(d.length()/21.)):
			var p=boat+d.normalized()*(21*i)
			_dot(p.x,p.y,3.,RIM)
	for j in trace.size():
		var pt=trace[j]
		if boat.distance_to(pt)>21.:draw_arc(pt,17+j*1.25,0.,TAU,21,Color(WAVE,.53-j*.03),2.5,true)
	_pond(boat+Vector2(0,7),51,Color("15334275"))
	draw_texture_rect(viewport3.get_texture(),Rect2(0,0,1280,800),false)
	for i in 5:
		var p=seats[i]
		var on=i==passenger
		_card(p.x-76,p.y-151,152,44,COIN if on else TEAL,20,RIM,2)
		_text(p.x-76,p.y-130,152,NAMES[i]+("  ✓" if seen & (1<<i) else ""),22,TEAL if on else PALE,true,true)
		var seal=p+Vector2(-13,-53)
		_dot(seal.x,seal.y,24,Color("50322285"))
		_dot(seal.x,seal.y-3,22,PALE)
		draw_set_transform(seal+Vector2(0,6))
		seals.seal(i,.44,true,TEAL)
		draw_set_transform(Vector2.ZERO)
		if on and dialog<0:
			var y=p.y+66+sin(t*4.)*5
			_shape([p.x-13,y,p.x+13,y,p.x,y+15],COIN)
	seals.c=null
	var n=0
	for i in 5:
		if seen & (1<<i):n+=1
	_card(32,25,987,68,TEAL,27,RIM,2)
	var title=("清晨菜市船" if morning else "傍晚送饭船")+"    /    "
	title+=("送"+str(manifest.title)+"给「"+NAMES[passenger]+"」") if cargo else "试航认门    ·    找「"+NAMES[passenger]+"」"
	_text(62,59,680,title,26,PALE,false,true)
	_text(756,59,238,"已拜访    %d / 5"%n,23,COIN,true)
	_card(1056,25,191,68,TEAL,27,RIM,2)
	_text(1056,59,191,"回信笺" if guest_id>=0 else "回船单",24,PALE,true)
	_card(267,612,974,161,TEAL,36,RIM,2)
	_card(948,646,277,105,COIN,27)
	var action="引航"
	var line="摇杆掌舵，也可以点船屋。"
	var hint="穿过石滩之间的水道，留意横流。"
	if nearby()==passenger:
		line=NAMES[passenger]+"在船边等你。"
		action="亲手交货" if cargo else "打声招呼"
		hint="次日按船单结算。" if cargo else "试航不消耗货物。"
	elif nearby()>=0:
		line="这里是「"+NAMES[nearby()]+"」，再看看船旗。"
		hint="要去的是「"+NAMES[passenger]+"」。"
	if cargo and nearby()!=passenger:hint="回船单也能由江渡代送，明天结账。"
	if dialog>=0:
		line="「"+NAMES[dialog]+"」    /    "+("货已送到" if cargo else "记住这户了")
		hint=VOICE[dialog]
		action="回船单" if cargo or seen==31 else "下一户"
		if guest_id>=0:action="回信笺"
	if warning!="":hint=warning
	_text(299,658,626,line,25,PALE,false,true)
	_text(299,719,626,hint,22,RIM)
	_text(948,698,277,action,28,INK,true,true)
	_dot(PAD.x,PAD.y,107,Color("0a3942ad"))
	draw_arc(PAD,96,0.,TAU,64,RIM,3,true)
	_dot(PAD.x+stick.x*54,PAD.y+stick.y*54,40,COIN)
	if pulse>0.:
		for j in 12:
			var p=dock(passenger)+Vector2.from_angle(j*TAU/12.)*(108.-pulse*70.)
			_dot(p.x,p.y,pulse*6.,RIM)
	if paused:
		_card(0,0,1280,800,Color("12332ae0"),0)
		_text(100,400,1080,"已靠稳    ·    轻点继续",32,PALE,true)
