extends RefCounted
## A stroke is only a proposal. No stock, plot or route changes until release.
## Its execution uses farm.act, including the normal save and rollback path.
const MOUSE=-1
const IDLE=-2
const SKIP=9
const VERBS={-2:"翻土",-1:"播种",0:"浇水",2:"采收"}
var owner=IDLE
var start=Vector2.ZERO
var last=Vector2.ZERO
var mode=SKIP
var seed=""
var cells=[]
var drawing=false
var outside=false
var shortage=false
var running=false
var sound=preload("res://furrow_sound.gd").new()
var ink=preload("res://furrow_ink.gd").new()

func kind(g,v):
	var plot=g.field.get(g.tile(v),[-2,false])
	if plot[0]<0:return int(plot[0])
	var id=plot[2] if plot.size()>2 else "seed"
	if plot[0]>=g.CROP[id][2]:return 2
	return SKIP if plot[1] else 0

func reset():
	owner=IDLE
	cells.clear()
	drawing=false
	outside=false
	shortage=false

func stop():
	reset()
	running=false

func begin(g,id,p):
	if running or g.tour or g.task!=null or g.photo or g.bay==null or g.bay.active!="A":return false
	if g.stick.owner!=g.stick.FREE or not g.bay.route.is_empty() or g.hero.position.distance_to(g.dst)>.02:return false
	var v=g.pick(p)
	if not g.valid(v):return false
	var job=kind(g,v)
	if job==SKIP:return false
	reset()
	owner=id
	start=p
	last=p
	mode=job
	seed=g.story.seed
	if mode==-1 and g.stock(seed)==0:shortage=true
	else:cells.append(v)
	return true

func _include(g,v):
	if not g.valid(v):return
	var i=cells.find(v)
	if i>=0:
		if i<cells.size()-1:
			cells.resize(i+1)
			shortage=false
		return
	if kind(g,v)!=mode:return
	if mode==-1 and cells.size()>=g.stock(seed):
		shortage=true
		return
	cells.append(v)

func drag(g,p):
	if not drawing and start.distance_to(p)<24.:return
	var n=cells.size()
	var first=not drawing
	drawing=true
	# Interpolate fast swipes on the soil plane. Avoid clipping corners of
	# neighbouring rows on a diagonal. A re-entry never bridges off-board travel.
	var to=g.pick(p)
	outside=not g.valid(to) or g.journal.hit(p)>=0
	if not outside:
		var a=g.soil_point(last)
		var b=g.soil_point(p)
		if a!=null and b!=null and g.valid(g.pick(last)):
			var count=ceili(a.distance_to(b)*9.)
			for step in range(1,count):
				var q=a.lerp(b,float(step)/count)
				var v=Vector3(round(q.x),0,round(q.z))
				if maxf(absf(q.x-v.x),absf(q.z-v.z))<.36:_include(g,v)
		_include(g,to)
	last=p
	if cells.size()!=n or (first and not cells.is_empty()):
		sound.mark(g,mode,cells.size(),cells.size()<n)

func release(g,p):
	drag(g,p)
	var single=not drawing
	var origin=start
	var cancel=outside
	var plan=cells.duplicate()
	reset()
	if single:
		if g.journal.hit(p)<0:g.tap_world(origin)
		return
	if cancel:
		g.say("已取消，田地没动")
		return
	if plan.is_empty():
		g.say("这种种子用完了，点种子袋换一种")
		return
	g.cancel_tour()
	g.bay.unmark()
	g.work_queue.append_array(plan)
	running=true
	g._start_jobs()

func can_work(g,v):
	return kind(g,v)==mode and (mode!=-1 or (g.story.seed==seed and g.stock(seed)>0))

func done(g):
	running=false
	if g.completed_jobs>0:sound.finish(g,mode,g.completed_jobs)

func activity(g):
	if mode==-1:return "播"+g.CROP[seed][0]
	return VERBS[mode]

func paint(j,g):
	if drawing:
		ink.paint(j,g,cells,mode,false)
		var text="回划可撤  ·  松手开始"
		if shortage:text="种子只够这些" if cells.size()>0 else "种子用完了"
		if outside:text="松手取消"
		var label=activity(g)+"  %d 格"%cells.size()
		var w=j.font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x+46.
		var r=j.font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+47.
		var x=640.-(w+r)*.5
		j.pill(x,31,w+r,62,Color("133f37f5"),27)
		j.pill(x+5,36,w-6,52,Color("ffd57b") if not outside else Color("ffb498"),23)
		j.text(x+w*.5,70,label,22,Color("263b34"))
		j.text(x+w+r*.5,69,text,19,j.OAT,true,0)
	elif running:
		var left=g.work_queue.duplicate()
		if g.task!=null:left.push_front(g.task)
		if not left.is_empty():ink.paint(j,g,left,mode,true)
