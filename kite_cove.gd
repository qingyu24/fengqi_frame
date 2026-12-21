extends Node3D
# Scale is deliberately different for the distant cove and the near sail.
# Turned landscape elements share one vertex-coloured, unlit mesh.
var cam=Camera3D.new()
var ink=StandardMaterial3D.new()
var brush=SurfaceTool.new()
var sea_mat=ShaderMaterial.new()
var sun_mat=ShaderMaterial.new()
var clouds=[]
var gulls=[]
var sails=[]
var rotor
var _dice=RandomNumberGenerator.new()
var eye=Vector2.ZERO
var weather=0.

func begin():
	brush.clear()
	brush.begin(Mesh.PRIMITIVE_TRIANGLES)

func attach(to):
	var a=MeshInstance3D.new()
	a.mesh=brush.commit()
	a.material_override=ink
	a.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(a)
	return a

func v(p,c):
	brush.set_color(c)
	brush.add_vertex(p)
func tri(a,b,c,col):
	v(a,col);v(b,col);v(c,col)
func quad(a,b,c,d,col):
	tri(a,b,c,col);tri(c,d,a,col)
func lit(col,l):
	return Color(minf(col.r*l,1.),minf(col.g*l,1.),minf(col.b*l,1.))
func tube(o,r,R,h,c,n=12):
	for i in n:
		var a=TAU*i/n
		var b=TAU*(i+1)/n
		var d=Vector3(cos(a),0,sin(a))
		var e=Vector3(cos(b),0,sin(b))
		var u=o+Vector3.UP*h
		quad(o+d*r,o+e*r,u+e*R,u+d*R,lit(c,.83+.19*cos(a+.33)))
		tri(u,u+d*R,u+e*R,lit(c,1.09))
func sphere(o,r,c,n=10,m=6):
	for j in m:
		var a=PI*(j*1./m-.5)
		var b=PI*((j+1.)/m-.5)
		var ca=cos(a)
		var cb=cos(b)
		var low=o+Vector3.UP*r.y*sin(a)
		var high=o+Vector3.UP*r.y*sin(b)
		for i in n:
			var x=TAU*i/n
			var y=TAU*(i+1.)/n
			var d=Vector3(cos(x),0,sin(x))*r
			var e=Vector3(cos(y),0,sin(y))*r
			var sh=.911+.18*(.4*cos(x)*ca+sin(a+.21))
			quad(low+d*ca,low+e*ca,high+e*cb,high+d*cb,lit(c,sh))
func sea():
	var s=MeshInstance3D.new()
	var q=PlaneMesh.new()
	q.size=Vector2(420.,420.)
	s.mesh=q;s.position=Vector3(0,-4.8,-80)
	sea_mat.shader=Shader.new()
	sea_mat.shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 p;
uniform float t;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	float a=sin(p.z*6.+p.x*1.2+t*1.3+sin(p.x*.96+t))+sin(p.z*13.+t*2.1+p.x*.58);
	float b=sin(p.z*26.-t*1.65+p.x*.46+a*1.1);
	float d=1.-smoothstep(0.,24.,-p.z);
	vec3 rgb=mix(vec3(.42,.75,.76),vec3(.06,.57,.66),d);
	float shore=smoothstep(.58,1.,sin(p.z*.54+.31*sin(p.x*1.7+t)+p.x*.23))*.1;
	rgb+=vec3(.18,.8,.62)*shore;
	rgb+=vec3(.16,.21,.19)*(.11*(a+b)+.86*smoothstep(2.25,2.8,a+b));
	float sun=(1.-smoothstep(.025,.37,abs((p.x-1.)/(10.-p.z)-.34+.044*a)));
	rgb=mix(rgb,vec3(1.,.91,.61),sun*(.4+.22*b+.3*a));
	rgb+=smoothstep(2.,2.85,a+b)*vec3(.72,.6,.4);
	rgb=mix(rgb,vec3(1.,.81,.68),smoothstep(22.,78.,-p.z));
	ALBEDO=OUTPUT_IS_SRGB?rgb:pow(max(rgb,vec3(.001)),vec3(2.2));
}"""
	s.material_override=sea_mat
	add_child(s)
	var sky=MeshInstance3D.new()
	var plane=QuadMesh.new()
	plane.size=Vector2(3,2.1)
	sky.mesh=plane
	sky.position.z=-1.
	sky.extra_cull_margin=10.
	sun_mat.shader=Shader.new()
	sun_mat.shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec2 sunpos;
uniform float glow;
void vertex(){POSITION=vec4(VERTEX.xy,CLIP_SPACE_FAR,1.);}
void fragment(){
	vec2 uv=SCREEN_UV;
	float d=length((uv-sunpos)*vec2(1.6,1.));
	vec3 deep=mix(vec3(.17,.60,.84),vec3(.34,.49,.76),glow);
	vec3 orange=mix(vec3(1.,.86,.65),vec3(1.,.64,.47),glow);
	vec3 rgb=mix(deep,vec3(.55,.808,.907),smoothstep(.0,.32,uv.y));
	rgb=mix(rgb,orange,smoothstep(.14,.43,uv.y));
	rgb=mix(rgb,vec3(1.,.87,.64),.69*exp(-d*4.));
	rgb+=vec3(1.,.69,.32)*.44*exp(-d*12.);
	rgb=mix(rgb,vec3(1.,1.,.83),1.-smoothstep(.064,.067,d));
	ALBEDO=OUTPUT_IS_SRGB?rgb:pow(rgb,vec3(2.2));
}"""
	sky.material_override=sun_mat
	cam.add_child(sky)
func tower(p):
	tube(p,1.07,.97,.32,Color("7a6462"))
	var c=p+Vector3.UP*.27
	for i in 5:
		tube(c,.811-i*.068,.743-i*.068,.79,Color("fff5d3") if i%2==0 else Color("df5743"))
		c.y+=.79
	for i in 3:
		var pos=p+Vector3(0,.81+i*1.55,.77-i*.13)
		sphere(pos,Vector3(.164,.223,.08),Color("3b4d58"),8,5)
	tube(c,.57,.838,.13,Color("354659"))
	c.y+=.13
	tube(c,.48,.48,.69,Color("ffbf44"))
	for i in 6:
		var v1=c+Vector3(sin(i*PI/3.),0,cos(i*PI/3.))*.466
		tube(v1,.046,.046,.67,Color("895043"),5)
	c.y+=.69
	tube(c,.793,.073,.56,Color("b34236"))
	tube(c,.04,.04,.91,Color("5d453b"),5)
	tri(c+Vector3.UP*.55,c+Vector3.UP*.92,c+Vector3(-.76,.74,0),Color("ed633b"))
func house(p,h,i):
	var w=h*1.31
	var u=Vector3.UP*h
	var a=p-Vector3.RIGHT*w
	var b=p+Vector3.RIGHT*w
	var f=Vector3.FORWARD*h
	var c=Color("ffdc94") if i%2 else Color("ffe9bf")
	var roof=[Color("a24637"),Color("ce6540"),Color("438a86")][i%3]
	quad(a,b,b+u,a+u,c)
	quad(b,b+f,b+f+u,b+u,lit(c,.71))
	quad(a,a+f,a+f+u,a+u,lit(c,.83))
	quad(a+u-f*.2,b+u-f*.2,b+u*1.73+f*.5,a+u*1.73+f*.5,roof)
	quad(a+u+f*1.17,b+u+f*1.17,b+u*1.73+f*.5,a+u*1.73+f*.5,lit(roof,1.14))
	tri(b+u,b+u+f,b+u*1.73+f*.5,c)
	for j in [-1,0,1]:
		var l=p+Vector3(j*w*.65-h*.125,.15*h if j else .0,.04)
		var k=l+Vector3.RIGHT*.29*h
		quad(l,k,k+u*.56,l+u*.56,Color("476075"))
	tube(a+Vector3(.46,h,-.51),.13,.13,.87,Color("915448"),5)
func island(x,y,z,r,i):
	var c=Vector3(x,y,z)
	var foot=Vector3(x,-4.83,z)
	var green=Color("66865c") if i==0 else Color("76a368")
	tube(foot,r*1.17,r*.98,y+4.38,Color("936958"),16)
	tube(c-Vector3.UP*.51,r*1.04,r*.966,.52,green,16)
	for k in 30:
		var a=k*TAU/30
		var off=Vector3(cos(a),0,sin(a))
		var l=_dice.randf_range(1.,2.1)
		sphere(foot+off*r*1.16,Vector3(2.14,.087,2.17),Color("b2e4d0"),7,3)
		sphere(foot+off*r*1.12,Vector3(l,l*.58,l),Color("88655b") if k%2 else Color("775d59"),8,4)
		if k%3==0:sphere(c+off*r*.94,Vector3(1.36,.57,1.36),lit(green,.94),9,4)
	for k in 35:
		var off=Vector3(sin(k*58.),0,cos(k*58.))*_dice.randf_range(.18,.938)*r
		var p=c+off
		if p.distance_to(c)<1.6 or (off.z>1.4 and absf(off.x)<2.8):continue
		var h=_dice.randf_range(1.,2.3)
		var pine=Color("2b6351") if k%3 else Color("3f7762")
		tube(p,.07,.06,.59,Color("98664a"),5)
		if k%3:
			for a in 2:
				tube(p+Vector3.UP*(.21+h*.27*a),h*(.33-.08*a),.03,h*.72,pine,8)
		else:sphere(p+Vector3.UP*h*.51,Vector3(.735,h*.52,.73),Color("9ab348"),8,5)
	if i==0:tower(c)
	else:
		var a=c+Vector3(0,2.05,1.04)
		tube(c,1.27,.85,2.45,Color("fff3c4"))
		tube(c+Vector3.UP*2.45,1.15,.04,.83,Color("bd5233"))
		rotor=Node3D.new()
		add_child(rotor)
		rotor.position=a
		for b in range(-2,3):house(c+Vector3(b*1.93,0,2.7+.41*(b%2)),.682,b+3)
func build():
	_dice.seed=299
	ink.vertex_color_use_as_albedo=true
	ink.vertex_color_is_srgb=true
	ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.cull_mode=BaseMaterial3D.CULL_DISABLED
	cam.fov=46.
	cam.far=250.
	add_child(cam)
	sea()
	begin()
	for row in 3:
		var last
		var col=[Color("dbaea3"),Color("b197a4"),Color("7e8f9b")][row]
		for k in range(-48,49):
			var x=k*2.18
			var h=2.94-row*1.425+sin(x*.168+row*3)*2.61+sin(x*.509)*.8+_dice.randf_range(-.45,.45)
			var peak=Vector3(x,h,-87.+row*16.)
			if last!=null:quad(last,peak,peak+Vector3.DOWN*12.,last+Vector3.DOWN*12.,col)
			last=peak
	for j in 13:
		var p=Vector3(-47.+j*8.,-4.74,-45.+_dice.randf_range(-4.,5.))
		sphere(p,Vector3(9.,_dice.randf_range(1.65,5.43),5.),Color("608482"),13,6)
	island(-10.57,-2.47,-12.,5.25,0)
	island(13.27,-3.1,-17.2,6.15,1)
	attach(self)
	begin()
	for j in 4:
		var d=Vector3(sin(j*PI*.5),cos(j*PI*.5),0.)
		var e=d.rotated(Vector3.BACK,PI*.5)
		quad(d*.34,d*2.51,d*2.48+e*.48,d*.74+e*.25,Color("fbdfa8"))
		quad(d*-.036,d*2.56,d*2.56-e*.096,-e*.071,Color("703d34"))
	sphere(Vector3.ZERO,Vector3.ONE*.263,Color("996546"))
	attach(rotor)
	for i in 6:
		begin()
		var w=_dice.randf_range(1.4,2.45)
		for j in 9:
			var h=_dice.randf_range(.43,1.08)*minf(1.,(4.7-absf(j-4))*.51)
			sphere(Vector3(j-4,h*.74,0)*w,Vector3(1.42,h*1.42,1.)*w,Color("fff1da"),10,6)
		var cloud=attach(self)
		cloud.position=Vector3(-42.+i*16,_dice.randf_range(5.,13.),-51.+_dice.randf_range(-4.,5.))
		clouds.append(cloud)
	for i in 6:
		begin()
		tube(Vector3.ZERO,.544,.671,.24,Color("6d483b"),8)
		tube(Vector3.UP*.1,.039,.027,2.1,Color("5d4030"),5)
		tri(Vector3(.073,2.13,0.),Vector3(.073,.5,0.),Vector3(.71,.5,.02),Color("fff0c6"))
		tri(Vector3(-.021,1.79,-.065),Vector3(-.024,.46,-.065),Vector3(-.681,.46,-.01),Color("fa7744") if i%2 else Color("eec56c"))
		var boat=attach(self)
		boat.scale=Vector3(.84,.78,.45)*_dice.randf_range(.51,1.21)
		boat.position=Vector3(-10+i*4.,-4.788,-8.-float(i%3)*7.)
		sails.append(boat)
func frame(dt,time,pos,progress):
	eye=eye.lerp((pos-Vector2(640,360))/Vector2(520.,335.),1.-exp(-2.45*dt))
	cam.position=Vector3(eye.x*1.33,1.12-eye.y*.841,10.-.83*progress)
	cam.rotation=Vector3(-.112-.045*eye.y,-.029*eye.x,0.)
	sea_mat.set_shader_parameter("t",time)
	sun_mat.set_shader_parameter("sunpos",Vector2(.744-eye.x*.019,.225-.059*eye.y))
	weather=lerpf(weather,progress,1.-exp(-dt))
	sun_mat.set_shader_parameter("glow",weather)
	rotor.rotation.z=-time*.64
	for i in clouds.size():
		var n=clouds[i]
		n.position.x=wrapf(-42.+i*16.+time*(.41+.06*(i%3)),-56.,56.)
	for i in sails.size():
		var boat=sails[i]
		boat.position.x=wrapf(-10+i*4.+time*(.27 if i%2 else -.18),-16.,16.)
		boat.position.y=-4.788+.041*sin(time*2.18+i*.57)
		boat.rotation.z=.086*sin(time*1.33+i)

