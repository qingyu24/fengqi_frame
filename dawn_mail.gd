extends RefCounted

const PEOPLE=["掌舵人","看灯人","水手"]
const ORDERS=[[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]
const Ribbon=preload("res://ribbon_flower.gd")

static func step(g):
	var n=g.story.get("dawn_mail",0)
	if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or int(n) not in range(4):return 0
	return int(n)

static func ready_at(g,room):
	if room not in ["post","oven"]:return false
	if step(g)>0:return true
	for who in ["叶舟","何满"]:
		if Ribbon.active(g.story.friends.get(who,{}),g.day)>=0:return true
	return false

static func order(g):
	return ORDERS[posmod(int(g.story.get("dawn_order",g.day)),6)]

static func fits(g,tray):
	var o=order(g)
	return tray.size()==3 and tray.has(1) and tray.has(2) and tray.has(3) and tray[o[0]]==tray[o[1]]+1 and tray[o[2]]!=3

static func advance(g,expected,room,tray=[]):
	if not ready_at(g,"post") or step(g)!=expected:return false
	match expected:
		0:
			if room!="post":return false
		1:
			if room!="oven" or not fits(g,tray):return false
		2:
			if room!="ferry" or not g.bay.resident_near(4):return false
		_:return false
	var old=g.market_snapshot()
	if expected==0:g.story.dawn_order=int(g.day)%6
	if expected==2:
		g.story.stamps+=2
		g.story.dawn_landed=g.day
	g.story.dawn_mail=expected+1
	if g.save_game():return true
	g.market_restore(old)
	return false

static func hint(g):
	return ["叶舟在邮局的便条桌上留了只邮袋。","带早饭单去何满面包房，看看配方桌。","到江渡身边交谈，点「递上早饭篮」。","江渡捎回了船上的饭旗，邮局和面包房各留了一面。"][step(g)]

static func decorate(r,a,k):
	if not ready_at(r.game,r.room_id):return
	if r.room_id=="post" and k=="paper":
		var bag=r.group(a,Vector3(-.38,.87,0))
		r.box(bag,0,.244,0,.79,.49,.37,"773b26")
		r.box(bag,0,.32,.063,.812,.37,.32,"247267")
		r.box(bag,0,.498,0,.825,.046,.46,"3f9981")
		r.box(bag,0,.32,.24,.14,.364,.044,"d4803e")
		for j in 7:
			var t=(j-3)*.33
			r.ball(bag,.108*sin(t),.166+.095*cos(t),.28,.079,.146,.062,"ffce94" if j%2 else "fff1c4").rotation.z=-t
		r.ball(bag,0,.141,.293,.16,.089,.063,"fff7d2")
		for j in [-1,1]:
			r.rod(bag,Vector3(.22*j,.51,0),Vector3(.135*j,.665,0),.046,"945338")
		r.box(bag,0,.664,0,.31,.058,.055,"ae673b")
	elif r.room_id=="oven" and k=="tea":
		r.tube(a,0,.93,0,1.04,.076,"905139")
		r.tube(a,0,.976,0,.99,.025,"ffdfad")
		for j in 3:
			var x=(j-1)*.28
			r.ball(a,x,1.081,0,.274,.219,.55,"dc782d")
			for m in j+1:r.ball(a,x,1.188,(m-j*.5)*.103,.178,.028,.04,"ffdd85").rotation.y=.21
	else:return
	if step(r.game)==3:
		var side=1 if k=="paper" else -1
		var x=.61*side
		var y=.845 if k=="paper" else .68
		r.tube(a,x,y+.04,-.19,.18,.10,"bf7937")
		r.rod(a,Vector3(x,y,-.19),Vector3(x,2.01,-.19),.041,"81452a")
		r.ball(a,x,2.04,-.19,.113,.113,.113,"ffcd58")
		var cx=x+.362*side
		r.box(a,cx,1.72,-.19,.724,.49,.056,"d64628")
		for d in [-1,1]:
			r.box(a,cx,1.72+d*.208,-.147,.722,.027,.02,"ffd684")
		r.ball(a,cx,1.72,-.14,.282,.262,.038,"ffdc69")
		r.box(a,cx,1.664,-.107,.369,.052,.032,"fff2ce")
		r.box(a,cx,1.723,-.107,.288,.022,.032,"fff2ce")
