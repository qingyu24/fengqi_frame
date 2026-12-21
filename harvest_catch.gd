extends RefCounted

# Farm-only gestures. Motion is cosmetic; the plot transaction and its timer
# stay with the farmer. All positions below are in farm coordinates.
var active=false
var moving=false
var target=Vector3.ZERO
var facing=0.
var initial=0.
var reach=0.
var emitted=0
var fruit
var drops=[]
const DIRT=.139

func stop():
	active=false
	if fruit!=null:
		fruit.queue_free()
		fruit=null

func start(g,where,item):
	stop()
	active=true
	moving=false
	emitted=0
	initial=g.body.rotation.y
	var d=where-g.hero.position
	d.y=0.
	# A joystick user may stand directly on the work tile. Aim just beyond
	# the boots, with a margin for the spray, without moving the avatar.
	reach=d.length()
	var offset=.31 if g.tool==-2 else 0.
	facing=atan2(d.x,d.z)-offset if reach>.028 else initial
	g.hoe.position=Vector3(0,-.01,.026)
	var toe=g.hero.position+Vector3(.13,0,.4).rotated(Vector3.UP,facing)
	target=where+(toe-where).clamp(-Vector3.ONE*.27,Vector3.ONE*.27)
	target.y=DIRT
	if g.tool==2:
		fruit=g.group(g,target)
		_produce(g,item)
		g.batch(fruit)
		fruit.visible=false

func face(g,u,running):
	if moving or u>=1.:return
	if running:
		# Never fling a crop across the map or leave a stream trailing the
		# watering can. Already airborne drops finish at the original tile.
		moving=true
		g.hoe.visible=false
		g.can.visible=false
		if emitted==0:_burst(g,target,g.tool)
		if fruit!=null:
			fruit.queue_free()
			fruit=null
		return
	g.hoe.visible=g.tool==-2
	g.can.visible=g.tool in [0,1]
	g.body.rotation.y=lerp_angle(initial,facing,smoothstep(0.,.28,u))

func animate(g,u,effort,dip):
	if u>=1.:
		stop()
		return
	if moving:return
	var arm=g.arms[1]
	var sweep=sin(PI*clampf((u-.36)/.52,0.,1.))
	match g.tool:
		-2:
			var swing=1.-smoothstep(.21,.56,u)
			g._pose(arm[0],-.09-effort*(.61+.65*swing),-.075,.18+.125*effort)
		-1:
			g._pose(arm[0],-.09-.76*effort,-.073-.42*sweep,.18+.13*effort)
		2:
			g._pose(g.head,-.291+.367*dip+.136*sweep,.393*effort,-.069*sweep)
			g._pose(arm[0],-.09-.66*effort,.11*effort,.18+.29*effort)
			g._pose(arm[1],-.155-.91*sweep)
	var grip=g.hero.transform*g.body.transform*g.pilot.transform*g.pilot.get_bone_global_pose(arm[2])
	var yaw=g.body.basis
	match g.tool:
		-2:
			# Rotate around the grip, solving for the blade height at contact.
			var strike=smoothstep(.22,.55,u)*(1.-smoothstep(.64,.96,u))
			var base=grip*Vector3(0,-.01,.026)
			var depth=base.y-DIRT
			var advance=lerpf(.058,.41,smoothstep(0.,.69,reach))
			var shaft=clampf(sqrt(maxf(.001,advance*advance+depth*depth-.22*.22)),.25,.57)
			var pitch=asin(clampf(depth/Vector2(.22,shaft).length(),-1.,1.))-atan2(.22,shaft)
			var angle=lerpf(.08-.95*effort,pitch,strike)
			var turn=lerpf(-.95,-.5,smoothstep(.08,.39,reach))
			var axe=yaw*Basis.from_euler(Vector3(angle,turn*effort,0.))
			g.hoe.basis=grip.basis.inverse()*axe
			g.hoe.position=Vector3(0,-.01,.026)+g.hoe.basis*Vector3(0,0,(shaft-.5)*strike)
			if u>=.54 and not emitted:
				var point=grip*g.hoe.transform*Vector3(0,-.22,.5)
				point.y=DIRT
				_burst(g,point,-2)
				emitted=1
		-1:
			_scatter(g,u,grip*Vector3(0,-.018,.087),false)
		0,1:
			g.can.basis=grip.basis.inverse()*yaw*Basis.from_euler(Vector3(.08+.61*effort,-.75*effort,0.))
			_scatter(g,u,grip*g.can.transform*Vector3(0,-.045,.431),true)
		2:
			var flight=clampf((u-.14)/.55,0.,1.)
			var palm=grip.origin+yaw*Vector3(.035,.088,.126)
			fruit.visible=flight>0.
			fruit.position=target.lerp(palm,flight)
			fruit.position+=yaw*Vector3(.41,.63,.19)*4.*flight*(1.-flight)
			fruit.rotation=Vector3(.24,facing-.83*flight,.52-.88*flight)
			fruit.scale=Vector3.ONE*maxf(.01,smoothstep(0.,.23,flight)*(1.-smoothstep(.81,.99,u)))
			if u>=.66 and not emitted:
				_burst(g,palm,2)
				emitted=1

# Use exact endpoints and elapsed time, so seeds and drops land in their
# furrow even with a coarse frame interval. Gravity is in metres per second².
func _throw(g,start,goal,size,color,seconds,gravity):
	var a=g.shape(g,start,size,color,-3)
	a.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drops.append([a,start,goal,seconds,0.,.5*gravity*seconds*seconds])

func _scatter(g,u,source,water):
	var count=(9 if g.compact else 15) if water else 4
	while emitted<count and u>=.28+.34*emitted/count:
		var n=emitted
		var spot=target+Vector3(.156*cos(n*2.4),0,.16*sin(n*2.4))
		if water:
			_throw(g,source,spot,Vector3(.065,.133,.065),"*32aafa" if n%3 else "*a1ebff",.158+.012*(n%3),9.8)
		else:
			_throw(g,source,spot,Vector3(.079,.098,.072),"*ffc456" if n%2 else "ffe196",.26+.012*(n%2),14.)
		emitted+=1

func _burst(g,at,tool):
	for n in (5 if g.compact else 8):
		var axis=Vector3(cos(2.4*n),0,sin(2.4*n))
		var extent=.19+.064*(n%4)
		var color="*ffd46a" if n%2 else "*fff6c6"
		if tool==-2:color="d38a4a" if n%2 else "834624"
		if tool in [0,1]:color="*92ebff"
		var a=Vector3.ONE*(.067+.014*(n%3))
		if tool==2:a=Vector3(.041,.114,.041)
		_throw(g,at,at+axis*extent,a,color,.235+.041*(n%4),14.)

func tick(dt):
	for i in range(drops.size()-1,-1,-1):
		var p=drops[i]
		if p[4]>=p[3]:
			p[0].queue_free()
			drops.remove_at(i)
			continue
		p[4]+=dt
		var t=minf(1.,p[4]/p[3])
		p[0].position=p[1].lerp(p[2],t)+Vector3.UP*p[5]*t*(1.-t)
		if t>=1.:p[0].scale.y*=.35

func _produce(g,item):
	match item:
		"carrot":
			g.tube(fruit,0,-.064,0,.048,.341,"ef741e",5.4)
			g.ball(fruit,0,.098,0,.267,.175,.261,"ff9227")
			for i in [-1,0,1]:
				g.ball(fruit,.073*i,.237,0,.102,.262,.073,"8eb836" if i else "4d982c").rotation.z=-.72*i
		"pumpkin":
			for j in 7:
				var a=TAU*j/7
				g.ball(fruit,.115*sin(a),0,.115*cos(a),.207,.331,.207,"ffae25")
			g.rod(fruit,Vector3.ZERO,Vector3(.035,.206,0),.086,"637830",.64)
		_:
			var berry=item=="berry"
			g.ball(fruit,0,.032,0,.34,.306,.341,"e92e44" if berry else "fa4020")
			if berry:
				g.tube(fruit,0,-.078,0,.095,.195,"e92e44",3.45)
				for row in 2:
					for k in 6:
						var a=TAU*k/6.+.5*row
						var r=.164-.042*row
						g.ball(fruit,r*cos(a),.043-.122*row,r*sin(a),.034,.046,.034,"ffd678")
			for k in 5:
				var angle=k*TAU/5
				g.ball(fruit,.06*sin(angle),.169,.06*cos(angle),.085,.058,.2,"74a829").rotation.y=angle
