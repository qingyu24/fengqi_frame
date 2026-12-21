extends Control

const FONT=preload("res://NotoFarm.ttf")
const IVORY=Color("fff0ce")
const GOLD=Color("ffcb73")
const SUN=Color("fff8be")
const TEAL=Color("174740")
const DARK=Color("132f37")
const SHADES=[Color("488974"),Color("4e8399"),Color("a1593d"),Color("725878"),Color("ae633b")]
const MINT=Color("92e9c8")
const SKY="""
shader_type canvas_item;
render_mode unshaded;
uniform float clock=0.;
uniform float dusk=0.;
uniform float pulse=0.;
float hash(vec2 p) {
 vec3 a=fract(p.xyx*.1031);
 a+=dot(a,a.yzx+33.33);
 return fract((a.x+a.y)*a.z);
}
void fragment(){
 vec2 p=UV*vec2(1280.,800.);
 vec3 c;
 float s=clock;
 float y=p.y;
 vec3 blue=vec3(.065,.196,.242);
 if(y<278.){
  vec3 top=mix(vec3(.20,.27,.41),vec3(.066,.125,.23),dusk);
  vec3 mid=mix(vec3(.87,.535,.438),vec3(.40,.25,.40),dusk);
  vec3 low=mix(vec3(1.,.799,.5),vec3(.961,.53,.32),dusk);
  c=mix(top,mid,smoothstep(25.,186.,y));
  c=mix(c,low,smoothstep(148.,268.,y));
  float d=length(p-vec2(314.,167.+dusk*68.));
  c+=vec3(.64,.35,.134)*exp(-d*.010);
  c=mix(c,vec3(1.,.96,.711),1.-smoothstep(39.,41.,d));
  vec2 cell=floor(p/vec2(28.,20.));
  float v=hash(cell);
  vec2 spot=fract(p/vec2(28.,20.))-.2-.61*vec2(v,hash(cell+5.));
  c+=vec3(.73,.87,.89)*(.45+.55*sin(613.*v+s*2.))*smoothstep(.5,.92,v)*(1.-smoothstep(0.,.089,length(spot)))*(.24+dusk*.69)*(1.-smoothstep(70.,268.,y));
 }else{
  float water=(y-278.)/318.;
  float band=floor(y*.44);
  float b=hash(vec2(floor(.019*p.x+.59*sin(band*.7+.77*s)),band));
  float f=sin(p.x*.047+band*3.1+sin(.13*p.x+band*3.1+.6*s)+s*1.48);
  vec3 surface=mix(vec3(.733,.512,.403),vec3(.34,.32,.425),dusk);
  c=mix(surface,blue,smoothstep(.0,.83,water));
  c+=vec3(.062,.11,.125)*(1.-dusk*.52)*smoothstep(.15,.33,water);
  float u=exp(-abs(p.x-314.)/(25.+water*129.));
  c+=vec3(.63,.37,.16)*u*(.63+.48*f+.57*b)*(1.-dusk*.66);
  c+=(b-.58)*.084+smoothstep(.891,.97,b)*vec3(.069,.074,.079);
  c+=vec3(.054,.07,.06)*f;
 }
 c+=(hash(floor(p))-.5)*.03;
 c+=pulse*vec3(.18,.11,.044);
 COLOR=vec4(c,1.);
}
"""
var v
var field
var ink
var canvas
var layout={}
var _star
var _top

func _rect(r,t,k=0.):
	if k<=0.:canvas.draw_rect(r,Color(t));return
	var code=str(t)+str(k)
	if not layout.has(code):
		var style=StyleBoxFlat.new()
		style.bg_color=Color(t)
		style.set_corner_radius_all(int(k))
		layout[code]=style
	canvas.draw_style_box(layout[code],r)

func box(x,y,w,h,t,k=0.):
	_rect(Rect2(x,y,w,h),t,k)
func dot(x,y,r,t):
	canvas.draw_circle(Vector2(x,y),r,Color(t),true,-1,true)
func line(x,y,z,w,t,h=2.):
	canvas.draw_line(Vector2(x,y),Vector2(z,w),Color(t),h,true)
func poly(p,t):
	var points=PackedVector2Array()
	for i in range(0,p.size(),2):points.append(Vector2(float(p[i]),float(p[i+1])))
	canvas.draw_colored_polygon(points,Color(t))
func art(x=0.,y=0.,s=1.,a=0.):
	canvas.draw_set_transform(Vector2(x,y),a,Vector2(s,s))
func arc(x,y,r,a,b,t,w=2.):
	canvas.draw_arc(Vector2(x,y),r,a,b,48,Color(t),w,true)
func text(x,y,s,px,color,center=true):
	var p=Vector2(x,y+px*.354)
	if center:p.x-=FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
	canvas.draw_string(FONT,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func setup(controller):
	v=controller
	field=ColorRect.new()
	field.size=size
	field.mouse_filter=MOUSE_FILTER_IGNORE
	var shader=Shader.new()
	shader.code=SKY
	var m=ShaderMaterial.new()
	m.shader=shader
	field.material=m
	add_child(field)
	var sub=SubViewport.new()
	sub.disable_3d=true
	sub.size=Vector2i(1280,800)
	sub.transparent_bg=true
	sub.gui_disable_input=true
	sub.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(sub)
	var hills=Control.new()
	hills.size=size
	hills.draw.connect(_hills.bind(hills))
	sub.add_child(hills)
	ink=TextureRect.new()
	ink.size=size
	ink.texture=sub.get_texture()
	ink.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(ink)
	var motion=Control.new()
	motion.size=size
	motion.mouse_filter=MOUSE_FILTER_IGNORE
	motion.draw.connect(_animate.bind(motion))
	add_child(motion)
	_top=motion
	_star=GradientTexture2D.new()
	_star.fill=GradientTexture2D.FILL_RADIAL
	_star.fill_from=Vector2(.5,.5)
	_star.fill_to=Vector2(.5,1.)
	_star.width=128
	_star.height=128
	var grad=Gradient.new()
	grad.offsets=PackedFloat32Array([0.,.25,.58,1.])
	grad.colors=PackedColorArray([Color.WHITE,Color(1.,1.,1.,.705),Color(1.,1.,1.,.24),Color(1.,1.,1.,0.)])
	_star.gradient=grad

func _draw():
	field.material.set_shader_parameter("clock",v.clock)
	field.material.set_shader_parameter("dusk",v.twilight)
	field.material.set_shader_parameter("pulse",v.flash)
	ink.modulate=Color.WHITE.lerp(Color("a2b2d2"),v.twilight*.6)
	_top.queue_redraw()

func glow(x,y,w,h,t):
	canvas.draw_texture_rect(_star,Rect2(x-w,y-h,w*2,h*2),false,Color(t))

func _hills(h):
	canvas=h
	var rng=RandomNumberGenerator.new()
	rng.seed=81266
	for j in 16:
		var x=rng.randf_range(0.,1280.)
		var y=rng.randf_range(70.,195.)
		var w=rng.randf_range(34.,206.)
		poly([x,y,x+w*.25,y-3,x+w,y,x+w+18,y+2,x+w*.49,y+4],"ffe0ae38")
	for n in 4:
		var ridge=PackedVector2Array()
		for i in 90:
			var x=i*15.
			var height=cos(.0038*x+n*.671)+.341*sin(.029*x+.878*n)+.425*cos(.014*x+n*.821)
			var y=199+23*n-height*(44.-5.9*n)-rng.randf_range(1.,8.)
			if n==3:y=maxf(199.,y-34.)
			ridge.append(Vector2(x,minf(y,263.)))
		ridge.append(Vector2(1340,277))
		ridge.append(Vector2(0,277))
		canvas.draw_colored_polygon(ridge,[Color("b26e66"),Color("8a5f62"),Color("665368"),Color("37455a")][n])
		for i in 85:
			if n<2:continue
			var p=ridge[i]
			var a=rng.randf_range(11.,36.)
			poly([p.x-12,p.y+7,p.x-rng.randf_range(0.,7.),p.y-a,p.x+10,p.y+7],["495064","37455a"][n-2])
	for i in 80:
		var x=i*17
		var y=256-rng.randf_range(1.,8.)
		var s=26.-sin(.017*x)*16.
		if x>200 and x<493:continue
		var r=rng.randf_range(14.,43.)
		line(x,y,x,y-r,"293b4b",2)
		for j in 3:
			var w=4.+j*3.
			var p=y-r+j*11.
			poly([x-w,p+14,x,p-6,x+w,p+14],"283945")
	for n in 2:
		var x=[102.,1071.][n]
		art(x,235,[.49,.87][n])
		poly([-18,0,-9,-93,9,-93,18,0],"ffe5b1")
		box(-13,-93,26,24,"713c39")
		box(-15,-116,30,26,"442f3a")
		box(-11,-111,22,17,"fabc56")
		poly([-21,-116,0,-135,21,-116],"713c39")
		box(-2,-139,4,10,"372c33")
		for z in [-7,0,7]:line(z,-93,z,-112,"754132",2)
		glow(0,-103,66.,56.,"ffc040a0")
	art()
	for i in 29:
		var x=i*47+rng.randf_range(-7.,6.)
		var y=269.-rng.randf_range(0.,11.)
		var k=rng.randf_range(.45,1.14)
		if x>204 and x<449:continue
		art(x,y,k)
		box(-19,-25,38,28,["bc7056","95494a","b98358","995d4d"][i%4])
		poly([-25,-24,-14,-40,14,-40,25,-24],"462f41")
		line(-24,-23,24,-23,"613744",4)
		box(6,-51,6,15,"57434a")
		line(8,-51,8,-58,"bbb7ae6c",4)
		for j in 3:
			box(-14+11*j,-18,7,12,"62363b")
			if (i+j)%3!=2:box(-13+11*j,-17,5,10,"ffd97a")
	art()
	for i in 48:
		var x=i*27+rng.randf_range(-6,5)
		dot(x,275,rng.randf_range(4.,15.),"243740")
	box(0,274,1280,5,"374457")
	for i in 33:
		var x=i*40.+21.
		if i%3==1:continue
		dot(x,272,2.4,"ffd98b")
		glow(x,272,13.,9.,"f78f3399")
	for i in 20:
		var x=rng.randf_range(0,1280)
		var y=rng.randf_range(290,584)
		line(x,y,x+rng.randf_range(20.,70.),y,"ffdc9256",1.7)
	canvas=null

func _pillars():
	for j in 2:
		var x=13 if j==0 else 1267
		for r in [72,61,46]:
			box(x-r*.5,4,r,615,"342836" if r!=61 else "844737")
		for i in 5:line(x+3*i-5,33,x+i*3-4,594,"a9654236",2.)
		for y in [89,106,453,482,545]:
			box(x-39,y,78,24,"422932")
			box(x-39,y,78,16,"955034")
			line(x-39,y,x+39,y,"eca54f",2)
			dot(x+12*(1 if j==0 else -1),y+8,5,"ffc668")
		var d=1-j*2
		poly([x,14,x+158*d,14,x+104*d,54,x+76*d,100,x+49*d,115,x,192],"442835")
		for z in [0,12,24]:
			line(x,z+164,x+146*d,18+z,"824737",7)
			line(x,z+166,x+146*d,20+z,"dd934e",2)
	for y in [-1,23]:
		box(0,y,1280,28,"452839")
		box(0,y,1280,23,"714332")
		line(0,y+1,1280,y+1,"b77142",2)
	for x in [550,730]:
		for i in 5:line(x+i*6-12,0,x+i*6-19,50,"bb7747",5)
	for i in 19:
		var x=i*76+31
		dot(x,33,4,"cd8443")

func _animate(layer):
	canvas=layer
	var s=v.clock
	for i in 32:
		var x=i*40+21
		if i%3==1:continue
		for j in 4:
			var d=sin(s*.88+i+j*68.)*3.
			line(x-d,285.+j*4,x+d,285.+j*4,"f8bc6e96",2.)
	glow(1072,145,41.,23.,Color("ffdb84",.28+.08*sin(s)))
	for i in 5:
		var p=v.boat(i)
		var k=[.79,1.,1.15,.831,1.151][i]
		art(p.x,p.y+sin(s*2.+i*4.)*3.,k,sin(s*1.72+i)*.016)
		_boat(i)
	art()
	if v.struck>=0.:
		for j in 3:
			var t=v.struck-j*.31
			if t<0. or t>3.6:continue
			art(643,354,1.)
			canvas.draw_set_transform(Vector2(640,415),0.,Vector2(1.,.285))
			arc(0,0,t*261.,0.,TAU,Color("ffebb1",.91*(1.-t/3.6)),6.)
			arc(0,0,t*261.+14.,0.,TAU,Color("f4af72",.47*(1.-t/3.6)),3.)
			art()
	# Gulls above the roofs rise with the strike.
	for j in 14:
		var age=maxf(0.,v.struck-.142*(j%6))
		var p=Vector2(fposmod(j*177.+s*11.2+age*55.,1360.)-31,148.+19.*sin(j*41.)+j%3*34.-(77.+j*9.)*smoothstep(0.,4.2,age))
		var k=.592+.152*(j%3)
		var y=sin(s*4.1+j)*6.-2.
		art(p.x,p.y,k)
		line(-13,y,-5,y-2,"462f45",2)
		line(-5,y-2,0,3,"462f45",2)
		line(0,3,7,y-1,"462f45",2)
		line(7,y-1,12,y,"462f45",2)
	art()
	for i in 30:
		var x=fposmod(127.*i+cos(s*.51+i)*31.+s*6.,1280.)
		var y=573.-fposmod(27.*i+s*15.,538.)
		var q=(1.+sin(s*1.711+i))*.29
		dot(x,y,1.3,Color(SUN,q))
		glow(x,y,9.,9.,Color(GOLD,q*.6))
	_pillars()
	canvas=null

func _boat(i):
	var lit=v.checked[i]
	var roof=["475c5d","4a4456","74514c","48405c","6b3c41"][i]
	var s=v.clock
	for n in 5:
		var x=sin(s+41.*n)*18.
		line(-61+x,91+6*n,58+x,91+6*n,Color("ffdc7e7c") if lit else Color("13294269"),4.)
	if lit:
		glow(7,93,75,41,"f49f403f")
		glow(-4,55,124,83,Color("ffcc5e",.34+.16*sin(s)))
	poly([-90,62,85,62,59,91,-62,91],"252738")
	box(-64,77,124,7,"994b32")
	poly([-86,65,86,65,77,71,-78,71],"e59149")
	box(-55,23,111,39,"7d4135")
	box(-50,28,101,30,"512e31")
	for j in 5:
		box(-47+j*20,30,15,24,"ffdb73" if lit else "b57957")
		box(-46+j*20,31,13,8,"fff0b4" if lit else "835045")
		line(-39+j*20,29,-39+j*20,54,"62383f",2.)
	poly([-68,29,-42,6,44,6,68,29],roof)
	for j in 13:
		line(-42+j*7,8,-58+j*9.7,26,"90796e",1.8)
	line(-69,28,69,28,"492b2a",5.)
	line(-69,26,69,26,"f8ad52",2.)
	line(32,4,32,-37,"39293a",4)
	var wave=sin(s*3.+i)*4.
	poly([32,-36,65,-33+wave,56,-26+wave,67,-17+wave,32,-21],"ffbb43" if lit else "a94d3b")
	line(-55,36,-64,61,"563333",3)
	for j in [-1,1]:
		var x=61*j
		line(x,28,x,41,"341e22",2.)
		if lit:glow(x,48,29,29,"ffb349c9")
		box(x-6,38,12,18,"efe07d" if lit else "9d472a",5)
		line(x-5,38,x+5,38,"763225",3)
		line(x-5,56,x+5,56,"763225",3)
	if lit:
		# A signal on each roof echoes the actual strike in order.
		var f=sin((v.struck-.14*i)*9.2)*13. if v.struck>=0 else 2.
		for y in [44,48]:
			line(-33,y,-54,y-f*.41,"fae879",1.8)
		if v.since[i]<1.62:
			var r=v.since[i]
			glow(-1,10,151,122,Color("fff0aa",.48*(1.-r/1.63)))
		for n in 4:
			var t=fposmod(s*.39+.28*n+.12*i,1.)
			var x=55.*cos(i+n*3.+s*.42)
			var y=18-t*86.
			dot(x,y,2.,Color("ffea91",sin(PI*t)))
			glow(x,y,14.,14.,Color("ffd450",sin(PI*t)*.7))


func _glyph(i,p,k,fill):
	art(p.x,p.y,k)
	match i:
		0:
			poly([-21,11,21,11,15,17,-15,17],fill)
			poly([-18,7,2,-19,2,7],fill)
			poly([7,-10,7,7,19,7],fill)
		1:
			poly([-21,-10,-21,11,-8,0],fill)
			var a=PackedVector2Array()
			for n in 26:a.append(Vector2(5.+16.*cos(TAU*n/26.),11.*sin(TAU*n/26.)))
			canvas.draw_colored_polygon(a,fill)
			dot(13,-2,2.3,DARK)
		2:
			for j in [-1,0,1]:
				var x=j*13.
				var y=-12.+abs(j)*6.
				line(0,18,x,y,fill,3.8)
				line(x,y,x+j*4,y-7,fill,6)
				dot(x+j*4,y-7,3,fill)
		3:
			var a=PackedVector2Array()
			var t=acos(8./22.)
			for j in 33:a.append(Vector2.from_angle(lerpf(t,TAU-t,j/32.)-.62)*17.)
			for j in range(1,32):a.append(Vector2.from_angle(-.62)*12.36+Vector2.from_angle(lerpf(PI+t,PI-t,j/32.)-.62)*17.)
			canvas.draw_colored_polygon(a,fill)
			dot(11,-10,4,fill)
		4:poly([-23,-10,-12,-11,0,1,16,-13,24,-10,12,-3,0,16,-14,-3],fill)
	art()

func _stamp(i,p,light,highlight=false):
	var x=p.x
	var y=p.y
	if light or highlight:glow(x,y,62,62,Color("fda73995") if light else Color("fef5c790"))
	if highlight:arc(x,y,39.+2.*sin(v.clock*4.),0.,TAU,SUN,3.)
	dot(x,y+3,31,"51302f")
	dot(x,y,30,GOLD if light or highlight else IVORY)
	dot(x,y,27,DARK if not light else "a3582f")
	dot(x,y,24,SHADES[i] if not light else "ffda7c")
	_glyph(i,p,.87,DARK if light else IVORY)

func _rail():
	box(0,595,1280,205,"281f2b")
	box(0,600,1280,200,"583732")
	for i in 5:
		var y=609+i*42
		box(0,y,1280,39,["714439","894e34","714338"][i%3])
		line(0,y+1,1280,y+1,"b37649",2)
		for j in 17:
			var x=fposmod(j*141.23+i*71.,1240.)
			var z=y+2+fposmod(31.*j+13*i,33.)
			line(x,z,x+134,z+sin(i+j)*2.4,"db975027",2.)
	box(0,581,1280,26,"412636",6)
	box(0,583,1280,9,"b26639")
	line(0,581,1280,581,"e69757",3.)
	for j in range(0,1280,87):
		dot(j+16,599,3.2,"a56947")
		dot(j+15,598,1.4,GOLD)
	box(21,612,743,176,"3b252b",20)
	box(24,609,737,174,"ac6b43",20)
	box(28,612,729,168,"143337",18)
	for i in 5:
		var x=v.note(i).x
		var t=v.ages[i]
		var lit=v.checked[i] and v.phase!="done"
		var active=v.selected==i or t<.5 or v.guided(i)
		var a=sin(t*14.)*exp(-t*4.)
		if active:box(x-66,619,132,155,"2e6056",16)
		if i!=4:line(x+73,629,x+73,757,"33605c",1.5)
		var y=630.+(4-i)*3.
		for d in [-1,1]:
			line(x+23*d,619,x+26*d,y+6,"ba6f34",4)
			line(x+22*d,619,x+25*d,y+6,"f5b75a",1.5)
		art(x,y,1.,a*.075)
		box(-33,0,66,83,"5f3630",9)
		box(-30,2,60,81,"c77e3b",7)
		box(-25,1,44,80,"ffcf68",5)
		box(-22,4,12,77,"fff09d",4)
		for z in [0,10,69,77]:
			box(-36,z,72,7,"9e522d",4)
			box(-35,z,70,4,"eaa04a",2)
			box(-23,z,17,4,"ffde88",2)
		art()
		_stamp(i,Vector2(x-a*4,y+44),lit,active)
		if v.guided(i):arc(x,y+44,43.,0.,TAU,MINT,5.)
		if lit:
			dot(x+36,639,11.,MINT)
			line(x+30,638,x+35,643,DARK,2.2)
			line(x+35,643,x+42,633,DARK,2.2)
		if v.key:
			dot(x-48,644,14.,TEAL)
			text(x-48,644,str(i+1),18,IVORY)
		text(x,749,v.NAMES[i],23,MINT if lit else IVORY)
		if t<1.:
			for n in 3:
				var q=Vector2(x+sin(n*41.+t*5.)*27,629-t*(65.+35*n))
				dot(q.x,q.y,3.,Color(GOLD,1.-t))
				glow(q.x,q.y,17,17,Color(GOLD,.81*(1.-t)))

func _banner():
	box(779,614,479,166,"34232a",19)
	box(779,609,479,166,"173a3c",19)
	box(779,609,479,11,"25504a",7)
	if v.phase=="done":
		var cap="自由弹奏   /   保留末尾十二音"
		var line1="点船听回话，敲音管写新曲。" if not v.key else "数字键弹奏，T 跟奏，R 回放。"
		var listen="停一停" if v.replay else "听回声"
		if v.lesson!="":
			cap="五户回声    /    第 %d 段    ·    %d 声"%[v.length_now-1,v.length_now]
			listen="再听一遍"
			if v.lesson=="listen":line1="先听，等灯停了再敲。"
			elif v.lesson=="answer":
				line1="轮到你了。敲下方的音管。"
				if v.speech>0.:line1=v.message
				elif v.idle>=3.:line1="下一声是「"+v.NAMES[v.calls[v.step]]+"」。"
			else:
				line1="五家都应了。你听，海面静了。" if v.length_now==5 else "这段齐了。再添一声？"
				listen="从头来" if v.length_now==5 else "下一段"
		elif v.speech>0.:
			cap=v.talker
			line1=v.message
		elif v.replay:
			if v.preview:
				cap="初次敲钟    /    原曲"
				listen="听新曲"
			line1="正在回放    %d / %d"%[maxi(1,v.played+1),v.debut.size() if v.preview else v.tune.size()]
		elif v.changed:cap="新曲    /    已记下 %d 音"%v.tune.size()
		text(804,641,cap,20,GOLD,false)
		text(804,673,line1,23,IVORY,false)
		_rect(v.REPLAY,"336456",16)
		text(v.REPLAY.get_center().x,728,listen,22,IVORY)
		_rect(v.NEXT,GOLD,16)
		text(v.NEXT.get_center().x,728,"收好钟谱" if not v.practice else ("保存新曲" if v.changed else "回到钟亭"),24,DARK)
		return
	var caption="陆笙    /    报平安"
	var title="还差这五家的回话。"
	var hint="先点音管，再点同纹的船。也能拖动。"
	if v.phase=="call":
		if v.count>0:title="已有 %d 家回话。"%v.count
		if v.key:hint="按 1 到 5 试音，再按一下同一个键。"
		if v.selected>=0:
			title="「"+v.NAMES[v.selected]+"」号在哪里？"
			hint="按空格替它点名。" if v.key else "轻点船纹，也可以拖过去。"
	elif v.phase=="wait":
		title="五户都在。"
		hint="岸上、船上，都有人回话了。"
	elif v.phase=="pull":
		caption="陆笙    /    第三声"
		title="钟绳给你。慢慢拉。" if v.choice==0 else "你替麦芽升旗，我来敲。"
		hint="按空格。" if v.key else ("往下拉过亮圈松手，也可点绳结。" if v.choice==0 else "往上升到亮圈，也可点旗绳。")
		if v.tension>.66:hint="可以松手了。"
	elif v.phase=="lift":
		caption="陆笙    /    第三声"
		title="我看见了。"
		hint="爸，你听。"
	elif v.phase=="echo":
		caption="陆笙    /    第三声"
		title="爸，你等的人，都回话了。"
		hint="整整十二年。" if v.age<2.4 else "原来从钟亭，听得到锅盖响。"
		if v.age>=2.4 and v.supper in range(3):
			hint=["栈桥上，江渡举起了茶杯。","有人掰开面包，分了你一半。","江渡拿汤勺，轻轻敲了下锅沿。"][v.supper]
	if v.speech>0.:
		caption=v.talker
		title=v.message
		if v.phase=="call":hint="再听听别家。" if v.selected<0 else ("按空格接着点名。" if v.key else ("先点选音管，再点船纹。" if v._marked<0 else "敲响「"+v.NAMES[v.selected]+"」号的音管。"))
	text(805,643,caption,20,GOLD,false)
	var px=25
	while px>17 and FONT.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>425.:px-=1
	text(805,692,title,px,IVORY,false)
	text(805,738,hint,21,"a7d9bf",false)

func _guide():
	var a=v.grip()
	var b=v.goal()
	var t=v.tension
	var p=a.lerp(b,t)
	if v.choice==1:
		var x=877.
		var y=314.-t*213.
		line(x,33,x,562,"52312b",6.)
		line(x,33,x,562,"e0b167",2.6)
		dot(x,68,15,"c67f38")
		dot(x,68,8,"543327")
		var h=6.*sin(v.clock*3.31)
		poly([x+8,y,x+70,y+7,x+113,y+1+h,x+96,y+36+h,x+123,y+76+h,x+67,y+81,x+8,y+74],"ae3e2f")
		line(x+7,y+2,x+8,y+72,"f7cf70",6)
		_glyph(4,Vector2(x+52,y+38),1.43,IVORY)
	if v.phase!="pull":return
	canvas.draw_dashed_line(a,b,Color("fff7baad"),3.,7.)
	arc(b.x,b.y,24.+2.*sin(v.clock*4.),0.,TAU,SUN,3.)
	var d=(b-a).normalized()
	var q=a.lerp(b,.55+.12*sin(v.clock*3.))
	for s in [-1,1]:canvas.draw_line(q,q-d*14.+d.orthogonal()*12.*s,SUN,4.,true)
	glow(p.x,p.y,51,51,"ffe08a5a")
	arc(p.x,p.y,32+3.*sin(v.clock*3.),0.,TAU,GOLD,3.)
	if v.choice==1:
		dot(p.x,p.y,25,TEAL)
		_glyph(4,p,.86,GOLD)
	if t>.66:dot(b.x,b.y,8,SUN)

func overlay(layer):
	canvas=layer
	for i in 5:
		var p=v.boat(i)
		var focused=i==v.selected and (v.idle>1.8 or v.drag or v.key)
		if v.phase=="call" or v.phase=="wait":
			_stamp(i,p,v.checked[i],focused)
			if focused:arc(p.x,p.y,46.,0.,TAU,SUN,2.)
		if v.phase=="done" and v.lesson=="":
			_stamp(i,p,true,v.last_voice==i and v.speech>0.)
		if v.phase in ["call","wait","done"] and v.lesson=="" and v.checked[i]:
			box(p.x-62,p.y+39,124,39,"143239ed",13)
			text(p.x,p.y+58,v.speaker(i),22,IVORY)
		if v.since[i]<.89:
			arc(p.x,p.y,37.+v.since[i]*53.,0.,TAU,Color(SUN,.76*(1.-v.since[i])),3.)
	if v.phase=="pull" or (v.choice==1 and v.phase in ["lift","echo","done"]):_guide()
	if v.flash>0.:
		glow(640,271,290,250,Color("ffedba",v.flash*.33))
	_rail()
	_banner()
	box(38,20,363,64,"143239f0",21)
	text(59,52,"钟岬  /  "+("点名" if v.phase=="call" else "余音" if v.phase=="done" else "第三声"),22,IVORY,false)
	for i in 5:
		var x=240+i*33
		dot(x,52,12.,GOLD if v.checked[i] else "38635c")
		_glyph(i,Vector2(x,52),.394,DARK if v.checked[i] else IVORY)
	if v.phase=="done":
		if v.lesson=="" and not v.debut.is_empty():
			_rect(v.ORIGINAL,"153c3df0",18)
			text(v.ORIGINAL.get_center().x,53,"停止原曲" if v.replay and v.preview else "听初次钟谱",23,IVORY)
		_rect(v.LESSON,"20665b",18)
		text(v.LESSON.get_center().x,53,"跟着敲" if v.lesson=="" else "自由弹奏",24,IVORY)
		if v.lesson!="":
			var left=640-(v.length_now-1)*42
			box(left-42,19,84*v.length_now,69,"143239ef",21)
			for k in v.length_now:
				var x=left+84*k
				var hearing=v.lesson=="listen" and k==v.cursor
				var lit=k<v.step
				dot(x,53,27,GOLD if hearing else MINT if lit else "38635c")
				if hearing or lit:_glyph(v.calls[k],Vector2(x,53),.86,DARK)
				else:text(x,53,str(k+1),23,IVORY)
				if k==v.step and v.lesson=="answer":arc(x,53,30.,0.,TAU,GOLD,3.)
	_rect(v.EXIT,"163a3ef0",18)
	text(v.EXIT.get_center().x,v.EXIT.get_center().y,"离开",23,IVORY)
	if v.phase=="call" and v.drag and v.selected>=0:
		var a=v.note(v.selected)
		var b=v.pointer.clamp(Vector2(41,43),Vector2(1239,754))
		canvas.draw_dashed_line(a,b,Color("ffe799b0"),3.,8.)
		_stamp(v.selected,b,true,true)
	if v._paused:
		box(0,0,1280,800,"122631af")
		box(405,344,470,112,DARK,18)
		text(640,402,"轻点继续",30,GOLD)
	canvas=null

