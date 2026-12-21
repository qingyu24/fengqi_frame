extends Node3D
# One baked surface for the tray and snacks. The cups use the saved ceramic designs.
const Model=preload("res://teacup_model.gd")
const Paint=preload("res://teacup_paint.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var geo=preload("res://cave_shapes.gd").new()
var tint=StandardMaterial3D.new()

func plate(center,r):
	geo.tube(center-U*.037,center+U*.027,r*.88,"45271e",1.,32)
	geo.tube(center,center+U*.077,r*.87,"fff1d1",1.155,44)
	geo.tube(center+U*.077,center+U*.096,r,"266c62",.998,44)
	geo.tube(center+U*.096,center+U*.101,r*.94,"fbefd5",.998,44)
	geo.tube(center+U*.1,center+U*.11,r*.87,"eaae5f",.998,44)
	geo.tube(center+U*.11,center+U*.114,r*.84,"fff0cc",.995,44)

func teacup(center,pattern,angle):
	plate(center,.65)
	var m=Model.make(pattern)
	add_child(m)
	m.position=center+U*.114
	m.rotation.y=angle
	m.scale=Vector3.ONE*.91
	var top=m.position+U*.785
	geo.tube(top-U*.06,top,.39,"b45521",1.,44)
	geo.tube(top,top+U*.006,.369,"cc7522",1.,44)
	geo.pod(top+U*.008-X*.212-Z*.13,Vector3(.085,.004,.023),"ffeada",Vector3(0,.92,0))
	for i in 2:
		geo.pod(top+U*.008+X*(.133+i*.073)+Z*(.142-i*.115),Vector3(.048,.007,.11),"7d9e41",Vector3(0,.81-i*.82,0))

func bun(p):
	geo.pod(p+U*.09,Vector3(.38,.135,.245),"bc5622",Vector3.ZERO,18)
	geo.pod(p+U*.14,Vector3(.38,.15,.246),"e98729",Vector3.ZERO,18)
	for i in range(-1,2):
		geo.pod(p+X*i*.169+U*(.279-.014*abs(i)),Vector3(.039,.012,.121),"ffdb81",Vector3(.069,-.43,.04*i),10)
	for i in 6:
		geo.pod(p+X*(.208*cos(2.4*i))+U*.247+Z*(.147*sin(2.4*i)),Vector3(.021,.01,.018),"fff0bc")
	
func fruit(p,kind):
	var berry=kind=="berry"
	var skin="df3733" if berry else "f4901a"
	geo.pod(p,Vector3(.19,.19,.19),skin,Vector3.ZERO,14)
	if berry:
		for i in 7:
			geo.pod(p+Vector3(.172*cos(i),.055*sin(i*4.),.178*sin(i)),Vector3(.012,.022,.012),"ffe178")
	for i in 3:
		geo.pod(p+Vector3(.061*cos(i*2.09),.185,.061*sin(i*2.09)),Vector3(.058,.02,.115),"649634",Vector3(.21,-i*2.09+.745,0))
	geo.pod(p+Vector3(-.085,.135,.106),Vector3(.037,.013,.022),"fff0ba",Vector3(.68,.13,.47))

func setup(t,guest,kind):
	var camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=3.56
	add_child(camera)
	camera.position=Vector3(1.2,4.35,4.81)
	camera.look_at(Vector3(.08,.3,.114),U)
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ffe5c2")
	env.ambient_light_energy=.46
	camera.environment=env
	var gl=RenderingServer.get_current_rendering_method()=="gl_compatibility"
	for j in 2:
		var sun=DirectionalLight3D.new()
		add_child(sun)
		sun.light_energy=[1.17,.59][j]*(.73 if gl else 1.)
		sun.light_color=Color("fff1d7" if j==0 else "fbd1b4")
		sun.rotation_degrees=Vector3(-46,-47 if j==0 else 118,0)
		if j==0 and not gl:
			sun.shadow_enabled=true
			sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
			sun.directional_shadow_max_distance=12.
			sun.shadow_opacity=.44
	for i in 12:
		var z=(i-6)*.53
		geo.block(Vector3(0,-.215,z),Vector3(7,.12,.526),["b66b43","c37a48","c8824c"][i%3])
		for j in 18:
			geo.block(Vector3(cos(j*3.64+i)*2.,-.154,z+.247*cos(j)),Vector3(.107*abs(j-9),.003,.008),"ab633d")
	for i in 10:
		var x=-2.01+.307*i
		geo.block(Vector3(x,-.14,0),Vector3(.309,.022,6),"eab78b" if i%2==0 else "f9dbad")
		for j in 19:
			geo.block(Vector3(x,-.128,j*.307-2.9),Vector3(.305,.003,.304),["db9877","f4b995"][i%2] if j%2 else ["f9c5a5","ffe3ba"][i%2])
	geo.tube(-U*.107,Vector3.ZERO,1.94,"7d402e",1.,72)
	geo.tube(-U*.014,U*.012,1.966,"edba65",1.,72)
	geo.tube(U*.006,U*.019,1.9,"964b30",1.,72)
	geo.tube(U*.013,U*.022,1.816,"a35637",1.,72)
	var own=t.get("display",Paint.recipe(4))
	var peer=t.get("cups",{}).get(str(guest),{}).get("pattern",Paint.recipe(guest))
	if int(own.get("guest",4))==guest:own=Paint.recipe(posmod(guest+4,12))
	teacup(Vector3(-.85,.024,-.43),own,2.97)
	teacup(Vector3(.795,.025,-.55),peer,-.38)
	var dish=Vector3(.16,.031,.85)
	plate(dish,.736)
	if kind=="bread":
		bun(dish+U*.11-Z*.208)
		bun(dish+U*.12+Z*.21)
	elif kind in ["berry","orange"]:
		for i in 5:
			fruit(dish+U*.292+Vector3(.344*cos(i*TAU/5.),0,.344*sin(i*TAU/5.)),kind)
		fruit(dish+U*.535,kind)
	else:
		for j in 3:
			var n=dish+Vector3(.31*cos(j*2.094),.155,.31*sin(j*2.094))
			geo.tube(n-U*.033,n+U*.033,.237,"e99339",1.,14)
			geo.tube(n+U*.033,n+U*.04,.207,"f4b957",1.,14)
			for i in 5:
				geo.pod(n+Vector3(.091*sin(i*1.256),.043,.091*cos(i*1.256)),Vector3(.045,.012,.066),"fee6a5",Vector3(0,i*1.256,0))
			geo.tube(n+U*.041,n+U*.057,.043,"b64029")
	tint.vertex_color_use_as_albedo=true
	tint.vertex_color_is_srgb=true
	tint.roughness=.81
	geo.bake(self,tint,false)
