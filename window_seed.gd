extends RefCounted
# A tagged seed is spent first when sowing, last for other inventory uses.
# This is provenance only. The normal seed counter remains authoritative.
static func state(g):
	var d=g.story.get("life")
	return d.get("window_seed",{}) if d is Dictionary and d.get("window_seed") is Dictionary else {}

static func marked(g,k):
	var plots=state(g).get("plots")
	return plots is Dictionary and plots.has(k)

static func adjust(g,n):
	var s=state(g)
	if s.get("packet")==true and n<=0:s.erase("packet")

static func plant(g,k,id):
	var s=state(g)
	if id!="seed" or s.get("packet")!=true:return false
	s.erase("packet")
	if not s.get("plots") is Dictionary:s.plots={}
	s.plots[k]=true
	return true

static func reap(g,k,id):
	if not marked(g,k):return false
	var s=state(g)
	s.plots.erase(k)
	if id!="seed":return false
	s.harvest=true
	return true

static func ready(g):
	return state(g).get("harvest")==true

static func receive(g,loaf):
	var s=state(g)
	g.story.life.window_seed=s
	if loaf:
		s.erase("harvest")
		s.baked=true
	else:
		s.packet=true

static func hint(g):
	var s=state(g)
	if ready(g):return "带面团去告诉何满，插着小鸡牌的胡萝卜收上来了。"
	if s.get("plots") is Dictionary and not s.plots.is_empty():return "小鸡木牌旁边长着何满送的胡萝卜，浇两晚水再去看看。"
	if s.get("packet")==true:return "下次种胡萝卜，先用何满送的种子。面团认得那块小鸡牌。"
	return ""

static func stake(g,a):
	var p=g.group(a,Vector3(-.32,0,.27))
	p.rotation.y=.19
	g.box(p,0,.29,0,.044,.56,.042,"8b5029")
	g.box(p,0,.55,0,.32,.224,.058,"ba622d")
	g.box(p,0,.56,.01,.288,.192,.065,"287465")
	g.ball(p,0,.55,.051,.17,.14,.054,"fff2cc")
	g.ball(p,.04,.594,.067,.103,.102,.047,"fff8da")
	g.ball(p,.066,.604,.093,.018,.021,.013,"34201b")
	g.ball(p,.104,.581,.077,.06,.035,.026,"ffae39")
	g.ball(p,.034,.653,.07,.047,.046,.029,"da4521")

static func roll(g,p):
	g.ball(p,0,.135,0,.59,.29,.45,"af5625")
	g.ball(p,0,.178,0,.6,.287,.46,"efaa47")
	g.ball(p,-.147,.315,.03,.322,.31,.31,"ffc168")
	for j in [-1,1]:
		g.ball(p,.046,.189,j*.186,.294,.136,.117,"f9cc7c").rotation.z=.24
		g.ball(p,-.229,.363,.03+j*.124,.038,.043,.036,"532917")
		g.ball(p,.26,.253,j*.049,.18,.085,.083,"e79c41").rotation.z=.58
		g.ball(p,-.128+j*.047,.472,.03,.087,.09,.074,"c15b23")
	g.ball(p,-.305,.314,.033,.126,.067,.101,"bc5520")
	for j in 3:g.ball(p,.035+.056*j,.319,.009,.023,.015,.058,"fff0bc").rotation.y=.4

static func board(g,p):
	g.box(p,0,.067,0,1.26,.116,.691,"a85b30")
	g.box(p,0,.121,0,1.235,.048,.665,"e7a459")
	for j in 12:
		for z in 6:
			var shade=["fff4d9","ffb49a","d85d4b"][j%2+z%2]
			g.box(p,(j-5.5)*.094,.15,(z-2.5)*.094,.095,.012,.095,shade)
	g.batch(p)
