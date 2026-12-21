extends Node3D
const Geo=preload("res://cave_shapes.gd")
const Model=preload("res://teacup_model.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const TABLE=-.153
var lens=Camera3D.new()
var cup
var clay=StandardMaterial3D.new()
var view=Rect2()
var g=Geo.new()
var rng=RandomNumberGenerator.new()

func setup(panel):
	view=panel.WORK
	lens.keep_aspect=Camera3D.KEEP_HEIGHT
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	lens.size=1.566
	lens.current=true
	var center=Vector3(.105,.47,0)
	add_child(lens)
	lens.position=center+Vector3(0,1.474,5.)
	lens.look_at(center)
	lens.far=12.
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("ffe7b1")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("efdfea")
	var gl=RenderingServer.get_current_rendering_method()=="gl_compatibility"
	env.ambient_light_energy=.483 if gl else .568
	lens.environment=env
	for i in 3:
		var sun=DirectionalLight3D.new()
		add_child(sun)
		sun.position=[Vector3(-2.72,4.674,2.327),Vector3(1.33,3.47,-3.396),Vector3(2.727,2.,2.61)][i]
		sun.look_at(Vector3.ZERO)
		sun.light_energy=[.817,.681,.271][i]*(.711 if gl else 1.)
		sun.light_color=Color(["fff3d6","ffd39d","cadbff"][i])
		if i==0 and not panel.mobile:
			sun.shadow_enabled=true
			sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
			sun.directional_shadow_max_distance=8.
			sun.shadow_bias=.049
			sun.shadow_normal_bias=.927
			sun.shadow_opacity=.484
	clay.vertex_color_use_as_albedo=true
	clay.vertex_color_is_srgb=true
	clay.roughness=.76
	clay.metallic_specular=.24
	rng.seed=916
	_shelf()
	_board()
	_jars()
	g.bake(self,clay,false)
	cup=Model.build(panel.paint,true)
	add_child(cup)

func uv(at):
	# Inverse orthographic projection. Iterate for the slight taper so a
	# brush mark lands directly under a fingertip even on a turned mug.
	var q=(at-view.position)/view.size*Vector2(get_viewport().size)
	var p=lens.project_ray_origin(q)
	var slope=lens.project_ray_normal(q)
	var x=p.x
	var y=.5
	var z=.0
	for i in 4:
		var r=Model.radius(y)
		if absf(x)>r*.989:return Vector2(-1,-1)
		z=sqrt(r*r-x*x)
		y=p.y+(z-p.z)*slope.y/slope.z
	if y<.113 or y>.94:return Vector2(-1,-1)
	# Do not paint through the handle when it is turned towards the lens.
	var local=Basis(Y,-cup.rotation.y)*Vector3(x,y,z)
	if sin(cup.rotation.y)<-.27 and local.x>.391 and (y<.337 or y>.712):return Vector2(-1,-1)
	return Vector2(fposmod(.5+(atan2(x,z)-cup.rotation.y)/TAU,1.),1.-y)

func _shelf():
	g.block(Vector3(.03,.474,-2.217),Vector3(4.,2.,.084),"fbd89a")
	for j in 6:
		var x=j*.478-1.235
		g.block(Vector3(x,.56,-2.114),Vector3(.054,1.4,.065),"ad6c40")
	for j in 3:g.block(Vector3(0,.215+.491*j,-2.097),Vector3(3.6,.055,.079),"bb8757")
	for j in 32:
		var p=Vector3(rng.randf_range(-1.28,1.25),rng.randf_range(.183,.851),-2.171)
		if absf(p.x)<.371:continue
		g.pod(p,Vector3(.134,.081,.026),["b3c462","91ad4b","72a752"][j%3],Vector3(0,0,-.81+j*.74),10)
	g.block(Vector3(0,.213,-1.751),Vector3(3.,.094,.474),"895337")
	g.block(Vector3(0,.251,-1.751),Vector3(3.01,.033,.478),"d4975e")
	for i in 7:
		var p=Vector3(-.917+i*.318,.267,-1.746)
		var r=.102+.018*sin(i*2.1)
		var c=["448584","9b5846","e7c894","36677d","d88447","78a997","705777"][i]
		g.tube(p,p+Y*.142,r,c,1.03,16)
		g.pod(p+Y*.141,Vector3(r,.063,r),c)
		g.tube(p+Y*.156,p+Y*.242,r*.63,c,1.09,16)
		g.tube(p+Y*.228,p+Y*.263,r*.772,"67392b",1.,16)
		g.block(p+Y*.088+Z*r,Vector3(.114,.077,.015),"f6dfaf")
		for k in 3:g.block(p+Y*(.071+k*.017)+Z*(r+.011),Vector3(.053+k*.015,.007,.004),c)
		g.tube(p+Y*.254,p+Y*.267,r*.741,"945833",1.,14)
		g.tube(p+Y*.264,p+Y*.29,r*.331,"6b3e35",1.24,14)

func _board():
	for j in 8:
		var p=Vector3(0,TABLE-.054,j*.462-1.68)
		g.block(p,Vector3(3.56,.108,.458),["b27047","c27d50","b97548"][j%3])
		for i in 46:
			var q=p+Vector3(rng.randf_range(-1.425,1.45),.0545,rng.randf_range(-.215,.214))
			g.block(q,Vector3(.17+rng.randf()*.383,.001,.004),["c77c4d","b66b42","d28b59"][i%3])
	g.tube(Y*TABLE,Y*-.139,.809,"653526",1.,72)
	g.tube(Y*-.138,Y*-.075,.746,"81452e",1.062,72)
	g.tube(Y*-.086,Y*-.05,.802,"aa5b33",1.,72)
	g.tube(Y*-.063,Y*-.031,.807,"f9c674",1.,72)
	g.tube(Y*-.037,Y*-.012,.809,"b97140",.98,72)
	for j in 5:
		var r=[.794,.742,.728,.566,.557][j]
		g.tube(Y*-.016,Y*(-.01+j*.001),r,["d39253","754531","dda066","9c592b","db924e"][j],1.,72)
	for i in 36:
		var a=TAU*i/36.
		var p=Vector3(sin(a),0,cos(a))*.771
		g.block(p-Y*.01,Vector3(.006,.005,.031 if i%3==0 else .016),"82442c",Basis(Y,a))
	for i in 11:
		var r=.474-i*.013
		g.tube(Vector3(.047,-.008,-.031),Vector3(.047,-.005+i*.000401,-.031),r,Color("ca8445").darkened(i*.049),1.,48)

func _jars():
	var p=Vector3(-.761,TABLE,-.613)
	for j in 8:
		var q=p+Vector3(.105*sin(j*1.588),.3,.082*cos(j*1.348))
		var tip=q+Vector3((j-4)*.064,.446+sin(j*3.887)*.15,.147*cos(j*4.174))
		var axis=(tip-q).normalized()
		g.tube(p+Y*.092,q,.027,"5c3025")
		g.tube(q,tip,.022,["b24936","7b4730","e8b961","2d6973"][j%4],.807,9)
		g.tube(tip-axis*.105,tip+axis*.028,.023,"dda751",1.148,11)
		g.tube(tip+axis*.027,tip+axis*.117,.028,"66352e",1.164,9)
		g.tube(tip+axis*.111,tip+axis*.173,.033,"ae5f3c",.55,9)
		g.tube(tip+axis*.17,tip+axis*.213,.018,["ae5f3c","a83a34","367c73","335282"][j%4],.069,9)
		g.tube(tip-axis*.046,tip-axis*.033,.024,"b35137",1.,9)
	g.tube(p,p+Y*.356,.132,"3a8984",1.23,18)
	g.tube(p+Y*.351,p+Y*.376,.169,"f6d0a0",1.,18)
	g.tube(p+Y*.373,p+Y*.377,.144,"49372e",1.,18)
	for j in 12:
		var a=TAU*j/12.
		g.tube(p+Vector3(sin(a)*.138,.033,cos(a)*.138),p+Vector3(sin(a)*.161,.34,cos(a)*.161),.012,"7cbaa4",1.,6)
	for i in 4:
		var a=[Vector3(.99,TABLE,-.3),Vector3(.76,TABLE,-.824),Vector3(-.921,TABLE,.047),Vector3(1.086,TABLE,-1.017)][i]
		var color=["d45038","33568a","d89941","378476"][i]
		var h=.174 if i!=3 else .285
		g.tube(a,a+Y*h,.147,"efd2ac",.937,22)
		g.tube(a+Y*.061,a+Y*.074,.147,color,.986,22)
		g.tube(a+Y*.044,a+Y*.05,.147,color,.986,22)
		for k in 17:
			var angle=TAU*k/17.
			var dot=a+Vector3(.141*cos(angle),h*.687,.141*sin(angle))
			g.pod(dot,Vector3.ONE*.009,color,Vector3.ZERO,6)
		g.tube(a+Y*h,a+Y*(h+.024),.142,"ffdfb6",1.,22)
		g.tube(a+Y*(h+.023),a+Y*(h+.027),.119,color,1.,22)
		g.pod(a+Vector3(-.056,h+.027,.047),Vector3(.027,.006,.013),"fff1bc")
	var vase=Vector3(.801,TABLE,-1.216)
	g.pod(vase+Y*.147,Vector3(.154,.196,.147),"44878f")
	g.tube(vase+Y*.198,vase+Y*.348,.088,"3e677e",.786,12)
	for j in 7:
		var stem=vase+Vector3(.367*sin(j*5.981),.713+.344*sin(j*2.142),cos(j)*.157)
		g.tube(vase+Y*.304,stem,.009,"53713c",1.,5)
		for s in [-1,1]:
			g.pod(stem+Vector3(s*.053,-.07,0),Vector3(.091,.037,.018),"7b9c4e",Vector3(0,0,.634*s),8)
		for k in 6:g.pod(stem+Vector3(.054*cos(TAU*k/6),.054*sin(TAU*k/6),0),Vector3(.04,.034,.026),"fdedbe" if j%2==0 else "e89079",Vector3.ZERO,7)
		g.pod(stem+Z*.027,Vector3.ONE*.032,"ec9033")
