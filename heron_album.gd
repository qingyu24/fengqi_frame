extends RefCounted
# Three poses in the same world, one small photograph per habitat. Kept
# together with the save slot so its backup and rollback include the image.
const NAMES=["溪边的守候","衔银归来","借一阵风"]
const WATER=["溪流","内湖","外湾"]
const SIGN=["林岫","江渡","程汐"]
const TARGETS=[Vector2(-5.3,-16.73),Vector2(23.,-14.7),Vector2(51.65,30.84)]
const HINTS=["等白鹭站稳，拍到它凝视水面的样子。","鱼跃出水的瞬间，拍下白鹭嘴里的银光。","看它压低身子。翅膀一展，就能按快门了。"]
const WORDS=["棚子往后挪了一点。今天我蹲在芦苇后头，看它等了好久。它也在等鱼，我也在等鱼。","那片银光太熟悉了。小时候我总以为，白鹭是从水里把星星一颗颗衔出来的。","从翅尖下面穿过去的风，一直吹到我家的窗前。这一回，谁都没去追它。"]
const TINT=[Color("d8ebd0"),Color("d0e8e7"),Color("f4daba")]
const TEAL=Color("163f3b")
const WHITE=Color("fff7df")
const INK=Color("183936")
const BIRD=preload("res://shore_heron.gd")
const PHOTO=Rect2(265,133,750,500)
var bird
var mode=false
var fade=0.
var timer=0.
var by=0.
var hold=0.
var shot
var hint=""
var close_lens=false
var valid=false
var cycle=0
var normal_look=Vector3.ZERO
var was_cast=false
var texture_cache={}

static func book(g):
	var v=g.story.get("egret",{})
	return v if v is Dictionary else {}

static func invitation(g,i):
	if i==0:return 1
	var arrival=book(g).get("visit"+str(i),0)
	if int(arrival)>0:return int(arrival)
	var last=int(g.story.get("tide_sent",0))
	if last>0 and (last-1)%3==i:return last+1
	return 0

static func invite(g,i,delay):
	var when=invitation(g,i)
	if when>0 and when<=g.day+delay and book(g).has("visit"+str(i)):return
	var diary=book(g)
	diary["visit"+str(i)]=mini(when if when>0 else g.day+delay,g.day+delay)
	g.story.egret=diary

static func available(g,i):
	var day=invitation(g,i)
	return day>0 and day<=g.day

static func count(g):
	var n=0
	var d=book(g)
	for i in 3:
		if d.get(str(i)) is Dictionary:n+=1
	return n

static func visit(b,i):
	b.close()
	b.game.bay.mark_water(TARGETS[i])

static func image_of(data):
	if not data is Dictionary or not data.get("frame") is String or data.frame.length()>175000:return null
	var im=Image.new()
	if im.load_jpg_from_buffer(Marshalls.base64_to_raw(data.frame))!=OK:return null
	return ImageTexture.create_from_image(im)

const POSES=["破水","衔银","仰首"]
const NOTES=["鱼尾一甩，水珠还挂在喙尖。","它停了一会儿，鱼鳞正对着光。","长喙向上抬，银光就要消失了。"]
const TIPS=["在长喙刚露出水面时按快门。","等它抬起头，鱼还悬在喙边。","在它仰起头、咽下鱼之前拍。"]

# Store older poses only. Today's print is already part of the chapter save.
static func series(s):
	var prints={}
	var history=s.get("reed_history",{})
	if history is Dictionary:
		for k in POSES:
			if history.get(k) is Dictionary:prints[k]=history[k]
	var latest=s.get("reed_watch",{})
	if latest is Dictionary and latest.get("moment") in POSES:prints[latest.moment]=latest
	return prints

static func contact_sheet(b):
	var prints=series(b.state)
	b.wipe()
	b.sheet()
	b.label("旧沟三瞬",109,81,233,62,32,TEAL)
	b.label("林岫的底片夹    %d / 3"%prints.size(),330,85,400,55,21,b.HINT)
	b.button("潮痕与白鹭",808,85,203,56,page.bind(b),false,20)
	for i in 3:
		var x=108+i*359
		var data=prints.get(POSES[i],{})
		var picture=image_of(data)
		b.blank(x,165,337,422,Color("fffdf2"),17,Color("ebd5ab"))
		b.blank(x+12,177,313,213,TINT[i],9)
		if picture:
			var view=b.image_at(picture,x+12,177,313,213)
			view.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		else:
			b.label("0"+str(i+1),x+12,196,313,120,58,TEAL,true)
			b.label("等你来拍",x+12,305,313,43,20,TEAL,true)
		b.label(POSES[i],x+20,403,297,54,28,TEAL,true)
		b.label("第 %d 天   /   白鹭林"%int(data.day) if data.has("day") else "快门提示",x+16,460,305,33,18,b.HINT,true)
		b.label(NOTES[i] if picture else TIPS[i],x+25,495,287,74,20,INK,true)
	var text="白鹭林的旧沟，每天留一张。再拍同一姿态，会换成新照片。"
	if prints.size()==3:text="林岫把照片排好。「一口鱼的工夫，原来能看见这么多事。我得把这三张都带去镇公所。」"
	b.label(text,113,601,766,105,21,TEAL)
	var today=int(b.state.sites.get("C",0))>=b.game.day
	b.button("今日已记 · 收好" if today else "标出白鹭栖地",894,622,272,65,b.close if today else pin_reeds.bind(b),true,21)

static func pin_reeds(b):
	b.close()
	b.game.bay.mark_site("C")

static func page(b):
	var g=b.game
	var d=book(g)
	b.wipe()
	b.sheet()
	var n=count(g)
	b.label("潮痕与白鹭",108,83,225,61,32,TEAL)
	b.label("林岫的观鸟簿     %d / 3"%n,348,89,402,52,21,b.HINT)
	b.button("旧沟三瞬",636,86,181,56,contact_sheet.bind(b),false,20)
	b.button("今日渔讯",837,86,177,56,b.port_log.show_log.bind(b),false,20)
	for i in 3:
		var x=108+359*i
		var data=d.get(str(i),{})
		var picture=image_of(data)
		b.blank(x,166,337,449,Color("fffdf2"),20,Color("ebd5ab"))
		b.blank(x+12,178,313,210,TINT[i],13)
		var ready=available(g,i)
		if picture:
			var view=TextureRect.new()
			view.position=Vector2(x+12,178)
			view.size=Vector2(313,210)
			view.texture=picture
			view.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			view.mouse_filter=Control.MOUSE_FILTER_IGNORE
			b.root.add_child(view)
			b.label("第 %d 天   ·   "%int(data.day)+data.place,x+16,392,306,34,17,b.HINT,true)
		else:
			b.person([6,4,11][i],x+99,189,138)
			b.label(SIGN[i]+"   /   "+WATER[i],x+19,336,299,42,20,TEAL,true)
			b.label("白鹭已到" if ready else ("明天来访" if invitation(g,i)>0 else "等一封信"),x+16,392,306,34,17,b.HINT,true)
		b.label(NAMES[i],x+14,427,309,45,24,TEAL,true)
		var msg=HINTS[i] if ready else ("收到回信了，明天起都可以来拍。" if invitation(g,i)>0 else "在这里放流一尾鱼，或寄出对应的观察记录，次日再来。")
		b.label((SIGN[i]+"  "+WORDS[i]) if picture else msg,x+20,465,298,84,17,b.INK)
		b.button("回去重拍" if picture else "带我去"+WATER[i],x+23,550,291,52,visit.bind(b,i),not picture,20)
	b.blank(108,632,1056,65,Color("1c524c"),18)
	b.label("林岫把三张照片钉在一起。翻过来，背面是一条从溪流通往大海的细线。    邮票 +3 已收下" if n==3 else "到了岸边，在抛竿前点「观鸟」。照片只保存在这份农场存档里。集齐三张可得 3 枚邮票。",130,640,1014,49,19,WHITE,true)

func spawn(s,p):
	if bird or not available(p.game,p.spot):return
	var f=s.field
	bird=BIRD.new()
	s.add_child(bird)
	bird.setup(p.game)
	# Keep the bird beyond the fish lanes and inside the same body of water.
	var best=f.world(Vector2(.83,.0))
	var score=-100.
	for u in [.89,.68,1.03,.44,.21]:
		for d in [1.13,.77,.38,0.]:
			var candidate=f.world(Vector2(u,0))-s.base_back*d
			var xy=Vector2(candidate.x,candidate.z)
			if not f.coast.wet(xy) or f.coast.wall(xy):continue
			var v=d-absf(u-.76)*1.32
			for j in 8:
				if f.coast.wet(xy+Vector2.from_angle(TAU*j/8)*.37):v+=.22
			if v>score:
				best=candidate
				score=v
	bird.position=best
	bird.scale*=.77
	normal_look=best-s.facing*1.86+s.base_back*.85
	bird.animate(.016,normal_look,false)

func step(s,p,dt):
	if not bird:return
	var casting=p.phase=="wait"
	var startle=casting and not was_cast and s.current.distance_to(bird.position)<2.13
	was_cast=casting
	fade=move_toward(fade,1. if mode else 0.,dt*2.27)
	if mode:
		hold=maxf(0.,hold-dt)
		if hold==0. and not shot:hint=""
		if shot:return
		timer+=dt
		by-=dt
		if by<=0. and not bird.eating and not bird.flying:
			if p.spot==1 or (p.spot==0 and cycle%2==0):bird.catch_fish()
			else:startle=true
			cycle+=1
			by=5.05
	bird.animate(dt,normal_look if mode else normal_look.lerp(s.current,.23),startle)
	valid=fade==1. and ((not bird.flying and not bird.eating) if p.spot==0 else ((bird._meal>.93 and bird._meal<2.13) if p.spot==1 else (bird.flying and bird._flight>.37 and bird._flight<2.81)))

func view(s,at,tilt,zoom,dt):
	var k=smoothstep(0.,1.,fade)
	var centre=bird.rig.global_position+Vector3.UP*.541-s.facing*.112
	var bent=bird.eating and bird._meal>.28 and bird._meal<1.43
	if bent:centre.y-=.091
	var high=.24 if bird.flying else .405
	var dist=5.32 if bird.flying else 4.66
	if close_lens:dist*=.84
	return [at.lerp(centre,k),lerpf(tilt,high,k),lerpf(zoom,dist,k)]

func photograph(p):
	if shot or not mode or hold>0:return
	if not valid:
		hint="等取景框变成金色，再按快门"
		hold=.55
		return
	# The UI uses a logical canvas of 1280 by 800, with safe letterboxing.
	var vp=p.get_viewport()
	var image=vp.get_texture().get_image()
	if not image or image.is_empty():
		hint="暂时无法取景，换个角度试试"
		hold=1.
		return
	# The root texture excludes the OS letterbox. A window transform
	# would pull part of the zoom button into photos on wide devices.
	var pixels=Vector2(image.get_size())
	var scale_px=pixels/Vector2(1280,800)
	var rect=Rect2i(Rect2(PHOTO.position*scale_px,PHOTO.size*scale_px))
	if rect.size.x<150 or rect.size.y<100:return
	image=image.get_region(rect)
	image.resize(480,320,Image.INTERPOLATE_LANCZOS)
	shot=ImageTexture.create_from_image(image)
	hint="这张照片要放进观鸟簿吗？"
	p._sound("seed",1.3)

func save(p):
	if not shot:return
	var g=p.game
	var old=g.market_snapshot()
	var data=book(g)
	var bytes=shot.get_image().save_jpg_to_buffer(.84)
	if bytes.is_empty() or bytes.size()>130000:
		hint="没能保存照片，请重拍一张"
		return
	data[str(p.spot)]={"frame":Marshalls.raw_to_base64(bytes),"day":int(g.day),"place":p.location.name}
	g.story.egret=data
	var award=count(g)==3 and not data.get("gift",false)
	if award:
		data.gift=true
		g.story.stamps+=3
	if not g.save_game():
		g.market_restore(old)
		p._sync()
		hint="存档未写入，照片还在，请重试"
		return
	p._sound("ding")
	p._notice("三张齐了！林岫送来 3 枚邮票，去今日渔讯翻看观鸟簿" if award else "「"+NAMES[p.spot]+"」已收进今日渔讯的观鸟簿")
	shot=null
	mode=false

func action(p,key):
	if not mode:
		if key!="watch":return false
		if not bird:
			p._notice("白鹭明天会来，之后随时可以拍" if invitation(p.game,p.spot)>0 else "放流一尾鱼就能遇见白鹭，也可以寄出这片水域的观察记录")
			return true
		mode=true
		close_lens=false
		timer=0.
		hold=0.
		hint=""
		by=3.66 if p.spot==0 else 1.18
		cycle=0
		p._sound("seed")
		return true
	if key in ["close","watch","pause"]:
		if shot:shot=null
		else:mode=false
	elif key=="shutter":
		if shot:save(p)
		else:photograph(p)
	elif key=="lens":
		if shot:shot=null
		else:close_lens=not close_lens
	return true

func draw(p):
	var yes=valid or shot!=null
	var tint=Color("ffcf70") if yes else WHITE
	for r in [Rect2(0,0,1280,126),Rect2(0,641,1280,159),Rect2(0,126,257,515),Rect2(1023,126,257,515)]:p.draw_rect(r,Color("0d302ea4"))
	p._card(26,26,360,69,TEAL,31)
	p._text(37,61,336,NAMES[p.spot]+"   /   "+WATER[p.spot],26,WHITE,true,true)
	p._pill("close",1055,26,194,69,"返回取景" if shot else "回去钓鱼",false,22)
	p._text(405,61,470,p.location.name+"    ·    观鸟簿   %d / 3"%count(p.game),24,WHITE,true,true)
	for x in [257,1023]:
		for y in [126,641]:
			p._stroke(x,y,x+(39 if x<500 else -39),y,4,tint)
			p._stroke(x,y,x,y+(39 if y<500 else -39),4,tint)
	if shot:p.draw_texture_rect(shot,PHOTO,false)
	p._card(39,346,178,72,TEAL,33)
	p._text(39,382,178,"已拍下" if shot else ("现在拍" if valid else "静候"),23,tint,true,true)
	p._pill("lens",1051,349,194,72,"重拍" if shot else ("标准镜头" if close_lens else "靠近些"),false,21)
	p._card(28,680,911,84,Color("123b36de"),30)
	p._text(47,722,870,hint if hint!="" else HINTS[p.spot],25,WHITE,true,true)
	p._pill("shutter",964,663,288,115,("收进观鸟簿" if shot else ("拍  照" if p.touch_ui else "拍照   空格")),true,28)
