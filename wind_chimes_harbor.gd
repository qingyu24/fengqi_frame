extends Control

var time=0.
var stillness=0.
var sky:GradientTexture2D
var ridges=[]
var rng=RandomNumberGenerator.new()

func _ready():
	var grad=Gradient.new()
	grad.offsets=PackedFloat32Array([0.,.25,.459,.46,.60,.81,1.])
	grad.colors=PackedColorArray([Color("254364"),Color("ed957b"),Color("ffde95"),Color("86b9b0"),Color("2f8480"),Color("115158"),Color("0f3537")])
	sky=GradientTexture2D.new()
	sky.width=4
	sky.height=512
	sky.fill_to=Vector2.DOWN
	sky.gradient=grad
	rng.seed=2530
	for i in 4:
		var points=PackedVector2Array()
		var base=364+i*16
		for x in range(-40,1341,15):
			var height=absf(sin(x*.004+2.86+i*.37))
			var a=(.66+.24*sin(x*.013+i*1.3)+.08*sin(x*.05))*height
			points.append(Vector2(x,base-(164-15*i)*a-rng.randf_range(0.,10.)))
		points.append(Vector2(1340,base))
		points.append(Vector2(-40,base))
		ridges.append(points)

func _draw():
	draw_texture_rect(sky,Rect2(0,0,1280,800),false)
	var sun=Vector2(465,249)
	for i in 12:
		draw_circle(sun,54+i*11,Color("fff1ac0c"))
	draw_circle(sun,53,Color("fff3b3"),true,-1.,true)
	for i in 23:
		var x=fposmod(i*179.+sin(time*.12+i)*20.,1451.)-86
		var y=154+((i*127)%137)
		draw_line(Vector2(x,y),Vector2(x+34+i*13%134,y),Color("ffdeb740"),3.+i%6,true)
	for i in 4:
		draw_colored_polygon(ridges[i],[Color("d2806b"),Color("9a6661"),Color("47545b"),Color("28505a")][i])
		if i==2:
			_lighthouse(Vector2(1142,326),.9)
			_lighthouse(Vector2(146,311),1.24)
	for i in 10:
		var x=99.+i*57
		var glow=Color("ffeab7")
		var p=Vector2(x,380+sin(13.*i)*9.)
		draw_circle(p,8.,Color(glow,.16))
		draw_circle(p,2.,glow)
	# A path of light between the two headlands.
	for i in 120:
		var x=fposmod(i*111.+cos(i+time)*4.,1300.)
		var y=417+(i*61%169)
		draw_line(Vector2(x,y),Vector2(x+12+i*7%48,y),Color("b7e9d045"),1.9,true)
	for i in 57:
		var x=465.+sin(i*8.+time*.45)*(.375+i*.012)*99.
		var y=404+i*3
		var a=15.+sin(i*27.+time*1.6)*15.
		draw_line(Vector2(x-a,y),Vector2(x+a,y),Color("ffce818a"),2.,true)
	_boat(Vector2(817+sin(time*.19)*23.,448+cos(time*2.2)*1.6),.79)
	_boat(Vector2(128-sin(time*.29)*11.,484+cos(time*2.)*2.),.55)
	for i in 5:
		var p=Vector2(401.+i*28+fposmod(time*9.,815.),193+sin(time+i)*8.-i*7.)
		var w=3.+sin(time*3.3+i)*6.
		draw_polyline(PackedVector2Array([p+Vector2(-10,-w),p,p+Vector2(10,-w)]),Color("3d4a48"),2.,true)
	if stillness>0.:
		draw_rect(Rect2(0,130,1280,460),Color(Color("072939"),stillness*.6))
		_signal_lamp(136.,true)
		_signal_lamp(1144.,false)
	_frame()
	for i in 44:
		var p=Vector2(fposmod(i*151.+time*(11+i%6),1280),fposmod(i*47.-time*7.+sin(i+time*.8)*9.,550)+100)
		draw_circle(p,1.9,Color(1.,.93,.55,.52+.31*sin(time*3.+i)))

func _lighthouse(p,s):
	var c=Color("254452")
	draw_colored_polygon(PackedVector2Array([p+Vector2(-19,50)*s,p+Vector2(-9,-31)*s,p+Vector2(9,-31)*s,p+Vector2(19,50)*s]),c)
	draw_rect(Rect2(p+Vector2(-12,-47)*s,Vector2(24,16)*s),c)
	var glow=1.-stillness if p.x>640 else 1.
	draw_rect(Rect2(p+Vector2(-8,-45)*s,Vector2(16,12)*s),c.lerp(Color("fff0a2"),glow))
	draw_circle(p+Vector2(0,-39)*s,23*s,Color(Color("ffdd92"),.23*glow))
	draw_colored_polygon(PackedVector2Array([p+Vector2(-18,-47)*s,p+Vector2(0,-62)*s,p+Vector2(18,-47)*s]),c)

func _boat(p,s):
	var dark=Color("204652")
	draw_colored_polygon(PackedVector2Array([p+Vector2(-48,-16)*s,p+Vector2(51,-15)*s,p+Vector2(31,0)*s,p+Vector2(-28,0)*s]),dark)
	draw_line(p,p-Vector2(0,94)*s,dark,3)
	for j in [-1,1]:
		draw_colored_polygon(PackedVector2Array([p+Vector2(j*4,-23)*s,p+Vector2(j*4,-90+j*10)*s,p+Vector2(j*37,-24)*s]),Color("ffdb9c") if j==1 else Color("c57452"))
	draw_line(p+Vector2(-39,4)*s,p+Vector2(59,4)*s,Color("fcd194"),2.5)

func _frame():
	var timber=Color("352a26")
	var side=Color("63412e")
	var rim=Color("e5a058")
	for s in [-1,1]:
		var x=640+s*577
		draw_line(Vector2(x,304),Vector2(x-s*182,85),timber,42.,true)
		draw_line(Vector2(x-s*15,315),Vector2(x-s*201,85),side,8.,true)
		draw_rect(Rect2(x-24,85,48,551),timber)
		draw_rect(Rect2(x-s*18-7,85,12,551),side)
		for h in [173,334,509]:
			draw_rect(Rect2(x-29,h,58,25),Color("174442"))
			for j in [0,22]:draw_rect(Rect2(x-29,h+j,58,3),rim)
			draw_circle(Vector2(x,h+12),5,rim)
	draw_rect(Rect2(0,0,1280,129),timber)
	draw_rect(Rect2(0,16,1280,91),Color("523930"))
	for i in 50:
		var x=i*117%1350
		var y=i*37%83+19
		draw_line(Vector2(x,y),Vector2(x+39+i*31%123,y),Color("f9994310"),1.+i%3)
	draw_rect(Rect2(0,104,1280,4),rim)
	draw_rect(Rect2(0,123,1280,7),side)
	for center in [150.,469.,811.,1130.]:
		for j in 7:
			var x=center+(j-3)*12
			var p=Vector2(x,115)
			var shift=Vector2(0.,3.+(3.-absf(3.-j)))
			draw_colored_polygon(PackedVector2Array([p-shift,p+Vector2(5,0),p+shift,p-Vector2(5,0)]),rim)
	for i in 3:
		var x=292+348*i
		draw_rect(Rect2(x-24,90,48,49),Color("154747"))
		for j in 8:
			draw_line(Vector2(x-15,95+10*j),Vector2(x+15,101+10*j),Color("70492e"),11.,true)
			draw_line(Vector2(x-15,91+10*j),Vector2(x+15,97+10*j),rim,3.,true)
	for h in [590,598,636]:
		draw_rect(Rect2(0,h,1280,21),side if h==590 else timber)

func _signal_lamp(x,on):
	var a=stillness
	var p=Vector2(x,363.+sin(time*2.+x)*2.)
	var edge=Color(Color("ffdeac"),a)
	var dark=Color(Color("142e37"),a)
	if on:
		for j in 5:
			draw_circle(p,34.+j*8.+3.*sin(time*3.),Color(Color("ffd579"),a*.085))
		for j in 6:
			var q=p+Vector2(sin(j*2.+time)*6.,29.+j*4.)
			var w=Vector2(12.-j,0.)
			draw_line(q-w,q+w,Color(Color("ffca61"),a*(.91-j*.12)),2.,true)
	draw_arc(p-Vector2(0,19),9.,PI,TAU,14,edge,2.,true)
	draw_rect(Rect2(p-Vector2(15,18),Vector2(30,37)),Color(Color("ffb441" if on else "102633"),a))
	if on:draw_rect(Rect2(p-Vector2(9,15),Vector2(18,30)),Color(Color("fff7bd"),a))
	for side in [-1.,1.]:
		draw_line(p+Vector2(15*side,-18),p+Vector2(15*side,19),edge,2.,true)
		draw_line(p+Vector2(-19,19*side),p+Vector2(19,19*side),dark,7.,true)
		draw_line(p+Vector2(-18,19*side),p+Vector2(18,19*side),edge,2.,true)
