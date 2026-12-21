extends RefCounted
const S=preload("res://rain_score.gd")
const SHELL=Color("fff6db")
const CREAM=Color("fffbed")
const LINE=Color("dcc59d")
const SMALL=Color("79503b")
const DARK=Color("113d43")
const GOLD=Color("ffcc6e")
const PEAR=Color("dbefdd")
const PALE=Color("d4eee6")
const BLUE=Color("469caa")
const INK=Color("1c5659")

func draw(v):
	if v.camera and S.wet(v.g):
		for j in 65:
			var x=fposmod(float(j*737)-v.time*41.,1336.)-9.
			var y=fposmod(float(j*47)+v.time*(356.+22*(j%8)),816.)-11.
			v.draw_line(Vector2(x,y),Vector2(x-1.66,y+14+j%4),Color("e2fdff42"),1.5,true)
	if v.mode=="guide":_guide(v)
	elif v.mode=="confirm":
		v.draw_rect(Rect2(0,0,1280,800),Color("09232b96"))
		paper(v,125,216,1030,389)
		v._text(193,309,899,"这几拍还没挂到窗前",35,DARK,true,true)
		v._text(193,392,899,"要把刚才的改动带回家吗？原来的谱子会被换掉。",26,SMALL,true)
		v.button("resume","接着编")
		v.button("discard","放弃改动")
		v.button("save_exit","保存再走",true)
	elif v.mode=="edit":v.studio.draw(v)
	else:_stand(v)
	if v.mode!="confirm":v.button("close","收起  ×")
	if v.note_time>0.:
		if v.mode=="echo":v.banner(678,502,546,v.tag,Color("983e2c"),21)
		elif v.mode=="guide":v.banner(96,680,638,v.tag,Color("983e2c"),22)
		elif v.mode=="edit":v.banner(312,121,656,v.tag)
		else:v.banner(300,27,697,v.tag)

func paper(v,x,y,w,h):
	v._card(x,y+10,w,h,Color("182e375f"),35)
	v._card(x,y,w,h,SHELL,35,CREAM,4)
	v._card(x+12,y+12,w-24,h-24,Color.TRANSPARENT,26,LINE,1.6)

func notes(v,x,y,s,c):
	v.draw_set_transform(Vector2(x,y),-.14,Vector2.ONE*s)
	for a in [-1,1]:
		v._dot(a*10,9 if a<0 else 5,6.6,c)
		v._stroke(a*10+5,8 if a<0 else 4,a*10+5,-12 if a<0 else -16,3.7,c)
	v._stroke(-5,-12,15,-16,6,c)
	v.draw_set_transform(Vector2.ZERO)

func drop(v,x,y,r,c):
	v._shape([x-r*.86,y-r*.39,x,y-r*1.84,x+r*.86,y-r*.39],c)
	v._dot(x,y,r,c)
	v._dot(x-.34*r,y-.26*r,r*.24,Color("ffffffbc"))

func oval(v,x,y,rx,ry,c):
	v.draw_set_transform(Vector2(x,y),0.,Vector2(rx,ry)/38.)
	v.draw_circle(Vector2.ZERO,38.,c,true,-1,true)
	v.draw_set_transform(Vector2.ZERO)

func vessel(v,j,x,y,s):
	var color=Color(S.COLORS[j])
	var dark=Color(S.INKS[j])
	oval(v,x,y+39*s,76*s,14*s,Color("254f5531"))
	if j==0:
		for d in [-1,1]:v.draw_arc(Vector2(x+d*60*s,y-8*s),16*s,0,TAU,28,dark,8*s,true)
	v._card(x-62*s,y-20*s,124*s,62*s,dark,31*s if j!=1 else 15*s)
	v._card(x-57*s,y-18*s,114*s,54*s,color,31*s if j!=1 else 11*s)
	oval(v,x,y-19*s,67*s,24*s,dark)
	oval(v,x,y-21*s,62*s,20*s,CREAM)
	oval(v,x,y-20*s,54*s,15*s,Color("57a5ae"))
	oval(v,x-6*s,y-22*s,37*s,9*s,Color("8cdace"))
	oval(v,x-6*s,y-22*s,23*s,4*s,Color("f2ffdb"))
	if j==0:
		for a in 5:v._dot(x+(a-2)*20*s,y+14*s,3.6*s,GOLD)
	elif j==1:
		for a in 6:v._stroke(x+(a-2.5)*18*s,y+6*s,x+(a-2.5)*18*s,y+32*s,2.3*s,Color("357754"))
		v._stroke(x-63*s,y+12*s,x+63*s,y+12*s,6*s,Color("fcd377"))
	else:
		for a in 5:v.draw_arc(Vector2(x+(a-2)*19*s,y+21*s),10*s,PI,TAU,15,SHELL,3*s,true)
	drop(v,x-4*s,y-(61+6*sin(v.time*3.+j))*s,10*s,Color("407c9c"))
	for sign_x in [-1,1]:v._spark(x+sign_x*81*s,y-43*s)

func _guide(v):
	var g=v.g
	v.draw_rect(Rect2(0,0,1280,800),Color("092b39b7"))
	paper(v,71,62,1138,709)
	notes(v,143,126,1.25,INK)
	v._text(183,125,411,"雨落有声",37,DARK,false,true)
	var w="第 %d 天   ·   %s    /    收到 %d 种声音"%[g.day,"雨" if S.wet(g) else "晴",S.count(g)]
	v._text(624,125,492,w,23,INK,true,true)
	var sentence="沿着檐下走，听听雨点落在哪里。记住一段，就能回家编曲。"
	if S.duet(g):sentence="麦芽把茶杯挪到檐下。她说，雨点落在不同的地方，听起来像三个人在接话。"
	if not S.wet(g):sentence="雨停了。下一场雨在第 %d 天，今天可以回农舍听听收来的声音。"%(g.day+posmod(4-g.day,5))
	v._text(124,183,1048,sentence,23,SMALL,false)
	for j in 3:
		var r=v.zones["road"+str(j)]
		var x=r.position.x
		var y=r.position.y
		var tint=Color(S.INKS[j])
		var got=S.earned(g,j)
		v._card(x,y+4,340,340,LINE,24)
		v._card(x,y,340,340,Color("fffdf2"),24,LINE,1.6)
		v._card(x+9,y+9,322,157,[Color("f9e0c1"),PEAR,Color("d6ecef")][j],20)
		vessel(v,j,x+170,y+98,1.075)
		v._card(x+21,y+22,86,36,tint,17)
		v._text(x+23,y+39,81,"已收下" if got else "0"+str(j+1),18,CREAM,true,true)
		v._text(x+23,y+202,295,S.LAND[j]+"  ·  "+S.NAMES[j],26,tint,true,true)
		v._text(x+12,y+242,316,S.WHERE[j],21,SMALL,true)
		dest_label(v,j,x,y+275)
		v.button("hear"+str(j),"正在听   ·   停下" if v.preview==j else ("听一听" if got else "还未收录"),v.preview==j,21,got)
	if v.note_time<=0.:
		var m="从任意一处开始，雨停了也能留到下次。" if S.count(g)==0 else "收来的声音会挂在门前。晴天也能听见。"
		v._text(123,709,590,m,23,INK)
	v.button("home","在家编曲" if S.close(g,3) else "标出农舍门前",true,25,S.count(g)>0)

func dest_label(v,j,x,y):
	var g=v.g
	var color=Color(S.INKS[j]) if S.wet(g) else Color("988d7c")
	var title="下雨时来听"
	if S.wet(g):
		title="就在身边    ·    听雨" if S.close(g,j) else "标记这里    ·    %d 米"%ceili(g.bay.xz(g.hero.position).distance_to(S.POS[j]))
	v._card(x+15,y,310,53,color if v.pressed!="road"+str(j) else DARK,20)
	v._text(x+22,y+25,296,title,22,CREAM,true,true)

func line(v,x,y,width,text,size=26):
	var chars=int(width/size)-1
	var row=0
	while not text.is_empty():
		var cut=mini(text.length(),chars)
		if cut<text.length():
			for j in range(cut-1,int(chars*.53),-1):
				if text[j] in "，。！？…、":cut=j+1;break
			if text[cut] in "，。！？…、":cut+=1
		v._text(x,y+row*(size+14),width,text.left(cut),size,DARK)
		row+=1
		text=text.substr(cut)

func _stand(v):
	var j=v.i
	var color=Color(S.INKS[j])
	var name=v.lane.S.LAND[j]+"   ·   "+S.NAMES[j]
	v.banner(37,28,321,name,v.GLASS,23)
	if v.mode=="echo":
		_echo(v)
		return
	var done=v.mode=="found"
	paper(v,724,133,512,594)
	var person=preload("res://shared_notes.gd").name_of(S.ACTORS[j])
	v._card(771,169,127,50,color,22)
	v._text(777,193,115,person,24,CREAM,true,true)
	var n=str(v.notes.size())+" 声"
	v._text(913,194,269,("今天多听了一声" if not v.found.is_empty() and not v.found.fresh else "檐下的雨    /    "+n),22,SMALL,true)
	v.draw_dashed_line(Vector2(772,248),Vector2(1182,248),LINE,2.,8.)
	if v.mode=="stand":
		line(v,776,295,407,v.mouth)
		v._card(768,436,421,125,Color("eee4ca"),18)
		v._text(789,473,380,"先听一遍，再按顺序轻敲。",23,INK,false,true)
		v._text(789,519,393,"不赶拍子。跟着亮起的琴键也行。",22,SMALL)
		v.button("start","听这段雨",true,26)
		v.banner(170,679,413,"轻点"+S.NAMES[j]+"，试试声音")
	elif done:
		line(v,776,296,412,S.REPLY[j] if v.found.fresh else "你听见最后多出来的那一声了。下次再来，这段雨还会换个调。")
		v._card(767,444,427,119,PALE,22)
		var gain=int(v.found.gain)
		var t="带回"+S.NAMES[j] if v.found.fresh else "这一遍也接住了"
		if gain>0:t+="   ·   邮票 +%d"%gain
		v._text(778,481,405,t,24,DARK,true,true)
		v._text(778,525,403,"三种声音齐了，回家试试合奏。" if S.count(v.g)==3 else "已收下 %d 种声音。可以回家编曲了。"%S.count(v.g),21,INK,true)
		v.button("map","翻开雨谱",true)
		v.button("leave","留在这")
		v.banner(166,674,423,"  ".join(v.notes.map(func(key):return S.PITCH[key])),v.GLASS,26)
	else:
		line(v,776,306,408,"这段雨还没存好。你刚才敲的音都在，留在桌边再试一次。")
		v.button("retry","重新保存",true,24)

func _echo(v):
	var j=v.i
	var color=Color(S.INKS[j])
	paper(v,682,128,544,373)
	v._text(722,191,469,"听完轮到你" if v.echo else ("接住了" if v.pending else "轮到你了"),32,DARK,false,true)
	var step=v.phase if v.echo else v.reply.size()
	v._text(1025,192,154,str(step)+"  /  "+str(v.notes.size())+"  声",23,SMALL,true,true)
	for k in v.notes.size():
		var x=954+(k-(v.notes.size()-1)*.5)*66
		var seen=k<step
		var now=k==step and not v.echo
		var fill=color if seen else (GOLD if now else Color("e3d9c4"))
		v._dot(x,285,27,fill)
		if seen or v.help:
			v._text(x-24,284,48,S.PITCH[v.notes[k]],23,CREAM if seen else DARK,true,true)
		else:v._dot(x,285,6,DARK if now else SMALL)
	var tip="看琴键，也可以只用耳朵听。" if v.echo else ("照着圆点弹，黄色标的是下一声。" if v.help else "按刚才的顺序弹，慢慢来。")
	v._text(710,367,486,tip,23,INK,true)
	v.button("replay","再听一遍",false,22)
	v.button("hint","收起提示" if v.help else "跟着弹",v.help,22)
	v._card(53,553,1174,199,Color("0a323bea"),32)
	for k in 5:
		var r=v.zones["key"+str(k)]
		var x=r.position.x
		var lit=v.glow[k]
		var guide=v.help and not v.echo and not v.pending and k==v.notes[mini(v.reply.size(),v.notes.size()-1)]
		var y=r.position.y+lit*9
		var hot=lit>.18
		var base=Color(S.COLORS[j]).lightened(.14*k)
		v._card(x,580,213,150,Color(S.INKS[j]),25)
		var fill=Color("ffe2b2") if guide else CREAM
		if hot:fill=GOLD.lerp(CREAM,1.-lit) if v.wrong!=k else Color("f19478")
		v._card(x,y,213,145,fill,25,GOLD if guide else CREAM,3)
		v._card(x+17,y+14,179,23,base,11)
		v._text(x+12,y+79,189,S.PITCH[k],37,DARK,true,true)
		if guide:drop(v,x+156,y+80,9,color)
		for n in range(k+1):v._dot(x+106+(n-k*.5)*14,y+118,4.3,color)
