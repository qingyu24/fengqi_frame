extends RefCounted
# Small landmarks outside village boundaries. Each paper can be read again.
const PAGES=[
	["风车背面","白鹭林以南的山坡",Vector2(-1.83,-11.02),"一袋麦子换来的风","何满","风车没有转的那三天，面包是轮流用邻居家的小炉子烤的。小麦磨得很粗，第一口还会碰到硬壳。今天我照着那个方子留了一块，掰开时闻见了松针。","bread","热面包"],
	["桥头的结","农场东桥外的路边",Vector2(12.63,.68),"回来的那一头","叶舟","这段绳子的两头都打了结。靠岸的那头是我绑的，另一头一直找不到是谁。昨天修桥时，赵伯看了一眼，说小孩子打的结也挺结实的。","wood","木材"],
	["橘花标本","旧园以北的草坡",Vector2(-4.91,14.23),"四月的落款","许婆","那年我没写日期，随手把一朵橘花压进了信里。现在纸都黄了，一翻开，还是知道那天是四月。给你的这颗橘子，记得把籽留下。","orange","橘子"],
	["蓝色鱼鳞","浮灯渡口北岸",Vector2(22.7,12.1),"留一盏灯","江渡","船回得晚，一路都在找那盏灯。上岸才发现，是有人把玻璃罐里的小萤火虫挪到了窗台。后来我也在船尾留了一盏，照一照最后的桨。","shell","贝壳"],
	["陶片的背面","青瓷坡西北的林口",Vector2(40.24,-9.92),"半只小碗","沈砚","烧裂的小碗被我埋进了花盆。今早换土，根须已贴着它长出另一半圆弧。原先想敲碎再用，现在决定把它原样放回去。","clay","陶泥"],
	["潮线旁的草","双潮闸以北的原野",Vector2(46.37,10.29),"第十三个记号","程汐","潮尺上的第十三道痕是我刻的。那次大家用门板抬高了苗床，一直忙到天亮。水退后，板缝里冒出的第一片叶子，和你地里的长得一模一样。","fiber","灯芯草"]]
var points=[]
var game
var hint=""
var current=0

func create(g,bay):
	game=g
	var fixed=g.group(g)
	fixed.name="WayfarerLetters"
	for i in PAGES.size():
		var row=PAGES[i]
		var at=row[2]
		for step in 65:
			var v=row[2]+Vector2.from_angle(step*2.399)*sqrt(step)*.34
			if not bay.can_walk(v) or bay.area_at(v)!="":continue
			if not bay.can_walk(v+Vector2(.26,.26)) or not bay.can_walk(v-Vector2(.26,.26)):continue
			at=v
			break
		var place=bay.flat(at)
		points.append({"pos":place,"target":"wild","page_id":i,"zone":"","title":row[0]})
		var a=g.group(fixed,place)
		a.rotation.y=.31-.12*(i%4)
		g.box(a,0,.125,0,.632,.273,.55,"#977b55")
		g.tube(a,0,.49,0,.158,.82,"!8d5d38")
		g.box(a,0,.923,0,.886,.585,.121,"!764832")
		g.box(a,0,.941,.083,.706,.411,.061,"fff0c1")
		for j in [-1,1]:
			g.rod(a,Vector3(j*.342,1.118,.129),Vector3(0,.921,.129),.026,"995b37")
		g.ball(a,0,.936,.15,.146,.145,.051,"c33b29")
		g.box(a,.04,1.271,0,1.066,.107,.398,"!266b5f")
		g.tube(a,-.273,1.423,0,.148,.195,"*ffbe63")
		for j in 5:
			var dir=Vector3(sin(i+j*2.4),0,cos(i+j*2.4))
			var tip=dir*.54+Vector3.UP*(.301+.096*cos(j))
			g.rod(a,dir*.361,tip,.04,"%639332")
			g.ball(a,tip.x,tip.y,tip.z,.145,.132,.141,"ffd775" if j%2 else "fff5dd")
	g.batch(fixed)

func near(p):
	var dist=5.6
	var best={}
	for a in points:
		var d=p.distance_to(a.pos)
		if d<dist:
			best=a
			dist=d
	return best

func shelf():
	var b=game.book
	b.wipe()
	b.sheet()
	var owned=game.story.get("scraps",{})
	b.label("原野拾信    /    %d 封已读"%owned.size(),111,88,755,55,26,b.TEAL)
	b.label("沿路找绿顶的小信牌。第一次读信会收到一份小礼物，集齐六封再得两张邮票。",113,151,1026,51,20,b.INK)
	for i in PAGES.size():
		var row=PAGES[i]
		var done=owned.has(str(i))
		var x=112+(i%2)*534
		var y=227+(i/2)*128
		b.blank(x,y,516,111,Color("d8e8cf" if done else "f1dfbb"),19)
		b.label(row[3] if done else row[0],x+23,y+11,302,40,24,b.TEAL)
		b.label(row[1],x+23,y+56,311,38,19,b.HINT)
		b.button("重读" if done else "去找信",x+371,y+22,123,65,open_letter.bind(i) if done else find_page.bind(i),not done,20)
	b.button("返回手记",898,634,239,67,b.entrances.page.bind(b),false)

func find_page(i):
	game.book.close()
	game.bay.mark_point(points[i])

func open_letter(i):
	current=i
	var row=PAGES[i]
	var b=game.book
	b.wipe()
	b.sheet()
	var owned=game.story.get("scraps",{}).duplicate()
	var message="第 %d 天收到"%int(owned.get(str(i),game.day))
	if not owned.has(str(i)):
		owned[str(i)]=game.day
		var prev=game.market_snapshot()
		game.change_item(row[6],1)
		game.story["scraps"]=owned
		message="随信收到  ·  "+row[7]+" × 1"
		if owned.size()==PAGES.size():
			game.story.stamps+=2
			message+="    邮票 × 2"
		if game.save_game():game.sounds.play("ding")
		else:
			game.market_restore(prev)
			message="未能保存，稍后可以再读一次"
	b.label("原野拾信    /    0%d    ·    "%(i+1)+row[1],112,88,845,55,23,b.TEAL)
	b.blank(114,168,1051,397,Color("f3e3c2"),25)
	b.label(row[3],169,196,661,65,34,b.TEAL)
	b.label(row[5],170,274,932,171,27,b.INK)
	b.label("—— "+row[4],841,459,218,61,24,b.RED,true)
	b.label(message,134,603,576,64,22,b.RED)
	b.button("全部拾信",747,603,178,68,shelf,false,20)
	b.button("收好信",944,603,196,68,b.close,true,20)
