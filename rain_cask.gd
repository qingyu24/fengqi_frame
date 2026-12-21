extends RefCounted
const NEED=preload("res://duck_round.gd")
const TAB=Rect2(866,715,354,68)

static func unlocked(g):
	return g.story.get("tides",{}).has("model")

static func status(g):
	return int(g.story.get("rain_cask",{}).get("full",-1))

static func until_rain(g):
	return 5-posmod(int(g.day)-4,5)

static func refill(g):
	if g.day%5==4 and status(g)==0:g.story.rain_cask.full=1

# The offcuts belong to the model record. A completed cask uses them once.
static func commit(g,row):
	if not unlocked(g) or typeof(row)!=TYPE_INT:return -1
	var old=g.market_snapshot()
	var fields=g.field.duplicate(true)
	var n=0
	if row==-1:
		if status(g)!=-1 or g.stock("fiber")<2 or g.stock("clay")<1:return -1
		g.change_item("fiber",-2)
		g.change_item("clay",-1)
		g.story.rain_cask={"day":g.day,"full":1}
	else:
		if status(g)!=1 or row not in range(5) or not NEED.demand(g)[row]:return -1
		for j in 7:
			var f=g.field.get(str(row*7+j),[])
			if f.is_empty() or f[0]<0 or f[1]:continue
			if f[0]>=g.CROP[f[2] if f.size()>2 else "seed"][2]:continue
			f[1]=true
			n+=1
		g.story.rain_cask.full=0
		g.story.wet=true
	if not g.save_game():
		g.market_restore(old)
		g.field=fields
		return -1
	g.redraw()
	g.update_tip()
	g.channels.refresh()
	return n

static func model(w,a,full):
	var t=w.game.group(a,Vector3(-.62,0.,-1.08))
	t.rotation.y=.84
	w._tube(t,0,.069,0,.79,.14,"81604a")
	w._tube(t,0,.42,0,.66,.60,"582f21")
	for j in 16:
		var b=w.game.group(t)
		b.rotation.y=j*TAU/16
		w._beam(b,Vector3(0,.438,.339),Vector3(.141,.69,.049),["bf6034","ea9850","cf773e","d58948"][j%4])
		w._beam(b,Vector3(0,.793,.339),Vector3(.138,.025,.065),"ffd483")
		for h in [.22,.681]:
			w._beam(b,Vector3(0,h,.37),Vector3(.156,.077,.033),"197973")
			if j%2==0:w._ball(b,0,h,.392,.036,.036,.029,"ffcf65")
	w._tube(t,0,.765 if full else .738,0,.644,.023,"46d7dd" if full else "663a27")
	if full:
		for j in 3:w._beam(t,Vector3(.075*j-.09,.781,.09-.084*j),Vector3(.126,.007,.023),"ceffff")
	w._rod(t,Vector3(0,.35,.33),Vector3(0,.35,.526),.087,"ffc055")
	w._tube(t,0,.307,.521,.092,.13,"e7933e")
	w._tube(t,0,.414,.47,.04,.106,"865232")
	w._beam(t,Vector3(0,.471,.47),Vector3(.18,.05,.05),"db4730")
