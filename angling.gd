extends RefCounted
# Coordinates are normalized across the fishable part of the projected water.
# The same moving fish are drawn, attracted to the lure, hooked and recorded.
const BAITS=["草籽","拟虾","亮片"]
const HABIT=["小鱼喜欢浅滩","中层鱼跟虾游","大鱼偏爱深水"]
const POWER=[.1,.37,.69,.22,.44,.84,.36,.53,1.]
const LANE=[.831,.511,.178]
var random=RandomNumberGenerator.new()
var schools=[]
var aim=Vector2(.35,.71)
var target=-1
var bait=0
var phase="idle"
var nibble=0.
var stress=0.
var rush=false
var warning=false
var reeling=false
var bob=0.
var age=0.
var time=0.
var strength=0.
var window=0.
var progress=0.
var perfect=false
var next_rush=0.
var rush_end=0.
var nibbles=[]
var dart=1.
var angling_side=0.
var sweep_count=0
var sweep_fx=0.
var attempted=false
var assist=true
var rod=0
var hooked_at=Vector2.ZERO
var cast_at=Vector2.ZERO
var lost=""
var spot=-1
var events=[]
var escape_time=0.
var current=0.
var drift_sign=1.
var last_cast=Vector2(.35,.71)
var casts=0
var next_wave=0.
var pull=0.
var locality=0.
var scattering_until=0.
var feeding_bite=false
var weather=0.

func setup(basin,day,hour,bank,seed_value=-1):
	if seed_value==-1:random.randomize()
	else:random.seed=seed_value
	spot=basin
	var origin=bank.get("origin",Vector2.ZERO)
	locality=sin(origin.x*.69+origin.y*.42+hour*.65)
	weather=1. if day%5==4 else 0.
	current=(.021+.006*spot+.005*weather)*(.75+.25*cos(hour*.42+day))
	drift_sign=1. if locality>=0 else -1.
	time=0.
	casts=0
	scattering_until=0.
	events.clear()
	schools.clear()
	for i in 3:
		var offset=random.randf_range(-.46,.46)+i*1.97+locality
		var id=spot*3+i
		var speed=[.76,.54,.37][i]*(1.+.18*sin(hour*.45+i*1.8)+.11*weather)
		schools.append({"pos":Vector2.ZERO,"face":1.,"species":id,"size":1.,"offset":offset,"rhythm":offset,"speed":speed,"scared":-3.,"feeding":0.})
		refresh_size(i)
	last_cast=bank.get("aim",Vector2(random.randf_range(.18,.58),.79)).clamp(Vector2.ZERO,Vector2.ONE)
	reset()

func refresh_size(i):
	schools[i].size=[.81,1.,1.25][i]*random.randf_range(.93,1.099)

func reset():
	phase="idle"
	aim=last_cast
	target=-1
	stress=0.
	reeling=false
	rush=false
	warning=false
	nibble=0.
	bob=0.
	progress=0.
	perfect=false
	lost=""
	swim()

func swim():
	for i in schools.size():
		if i==target:continue
		var f=schools[i]
		var u=time-f.scared
		# Accelerate for the first half second then ease into a new route.
		# Closed form keeps the same motion on a slow renderer.
		var a=f.offset+time*f.speed
		if u<1.1:a-=1.26*pow(1.-u/1.1,3.)
		var rhythm=time*(.89+.09*i)+f.rhythm+locality+i*.78
		a+=.101*sin(rhythm)
		f.feeding=smoothstep(.50,.93,cos(rhythm)) if u>1.8 else 0.
		var z=LANE[i]+.085*sin(a*2.13+locality+i)+.034*sin(rhythm*.83+spot)
		f.pos=Vector2(.505+.402*sin(a),z)
		f.face=1. if cos(a)>0. else -1.

func splash():
	events.append("splash")
	if assist:return
	for f in schools:
		if time-f.scared<1.8:continue
		var d=((aim-f.pos)*Vector2(1.52,.98)).length()
		if d>.087:continue
		# The boost starts at zero displacement. Rhythm is independent of it.
		f.offset+=1.26
		f.scared=time
		f.feeding=0.
		scattering_until=time+1.8


func cast(easy,level):
	if phase!="idle":return
	phase="wait"
	assist=easy
	rod=level
	aim=aim.clamp(Vector2.ZERO,Vector2.ONE)
	last_cast=aim
	cast_at=aim
	feeding_bite=false
	casts+=1
	bob=0.
	age=0.
	nibble=0.
	target=-1
	lost=""
	nibbles.clear()
	events.append("cast")

func set_aim(point):
	var p=point.clamp(Vector2.ZERO,Vector2.ONE)
	if phase=="idle":aim=p
	elif phase=="wait" and target<0 and age>.65:
		# A flick twitches the bait but cannot teleport it across the water.
		aim=aim.move_toward(p,.155)
		cast_at=aim
		events.append("splash")

func find_fish():
	var best=1.
	for i in schools.size():
		var f=schools[i]
		if not assist and time-f.scared<1.8:continue
		var delta=(aim-f.pos)*Vector2(1.52,.98)
		var radius=(.178+.016*rod+(.068 if assist else 0.)+(.068 if i==bait else 0.))
		radius+=.054*f.feeding
		var score=delta.length()/radius
		if score>=1.:continue
		# Two schools may feed in the same patch. In the gentler mode a
		# suitable bait breaks a near tie, but cannot reach beyond its scent.
		if assist and i==bait:score*=.82
		if score<best:
			best=score
			target=i
	if target<0:return
	var fish=schools[target]
	feeding_bite=fish.feeding>.55
	strength=clampf(POWER[fish.species]+.36*(fish.size-[.81,1.,1.25][target]),.05,1.)
	var t=random.randf_range(.39,.74)+best*.44
	var count=random.randi_range(1,2 if bait==target else 3)
	for j in count:
		nibbles.append(t)
		t+=random.randf_range(.36,.83)
	next_wave=t+strength*.21
	age=0.
	window=(1.77 if assist else 1.01)+.087*rod-.32*strength

func miss(why):
	var failed=target
	reset()
	if failed>=0:
		schools[failed].offset+=.74
		swim()
	lost=why
	events.append("escape")

func strike():
	if phase=="wait":
		if age<.65 and target<0:return
		miss("提早了，等漂沉下去出现叹号时再提竿" if target>=0 else "已收回鱼线，往鱼游去的方向试试")
		return
	if phase!="bite":return
	perfect=bob<=.38 and not assist
	phase="fight"
	age=0.
	bob=0.
	nibble=0.
	hooked_at=aim
	stress=.245
	progress=.04
	escape_time=0.
	sweep_count=0
	sweep_fx=0.
	angling_side=0.
	attempted=false
	dart=1. if aim.x<.32 or (aim.x<.68 and random.randf()<.5) else -1.
	reeling=false
	next_rush=random.randf_range(.94,1.4)
	rush_end=0.
	pull=random.randf_range(.85,1.17)
	events.append("hook")

func advance(dt):
	if phase=="landed":return
	time+=dt
	swim()
	if phase=="idle":return
	var prev=age
	age+=dt
	bob+=dt
	match phase:
		"wait":
			if target<0:
				if prev<.65 and age>=.65:splash()
				if age>=.65:
					aim.x=clampf(aim.x+dt*current*drift_sign,0.,1.)
					find_fish()
					if target<0 and age>6.7:miss("鱼没有靠过来，瞄准鱼影前方或换一种饵")
				return
			nibble=0.
			for t in nibbles:
				if prev<t and age>=t:events.append("nibble")
				if age>=t and age<t+.23:nibble=sin(PI*(age-t)/.23)
			var f=schools[target]
			var dest=aim+Vector2(.037*f.face*-1.,.032)
			f.pos=f.pos.move_toward(dest,.86*dt)
			if age>=next_wave:
				phase="bite"
				bob=0.
				nibble=0.
				events.append("bite")
		"bite":
			if bob>=window:miss("鱼松口了，下次看到叹号立刻提竿")
		"fight":
			fight(dt)

# Turn the rod against a dash. One attempt per burst, with a timed
# release as a safe alternative when the angler would rather not swipe.
func sweep(side):
	if phase!="fight" or attempted or not (rush or warning):return false
	attempted=true
	reeling=false
	if side*dart>=0.:
		sweep_fx=-.54
		stress=minf(.97,stress+.105)
		perfect=false
		return false
	sweep_count+=1
	sweep_fx=.63
	progress=maxf(progress,minf(.982,progress+.092))
	stress=maxf(.132,stress-.253)
	escape_time=0.
	events.append("hook")
	return true

func fight(dt):
	sweep_fx=move_toward(sweep_fx,0.,dt)
	if rush and age>=rush_end:
		rush=false
		dart=1. if aim.x<.23 or (aim.x<.76 and random.randf()<.48) else -1.
		attempted=false
	warning=age>next_rush-(.5 if assist else .32) and age<next_rush
	if age>=next_rush:
		rush=true
		var style=[.69,.95,1.19,.77,1.03,1.28,.82,1.08,.89][schools[target].species]
		rush_end=age+(.48+.32*strength)*random.randf_range(.85,1.12)*style
		next_rush=rush_end+random.randf_range(1.4,2.05)*style-.28*strength
		pull=random.randf_range(.88,1.13)
		events.append("rush")
	var force=(.34+.16*strength)*pull
	var heat=(force+(.56 if rush else 0.))*(.86 if assist else 1.)*(1.-rod*.09)
	var relief=.74 if not rush else .29
	stress=clampf(stress+dt*(heat if reeling else -relief),0.,1.)
	if stress>.82:perfect=false
	if stress>=1.:
		miss("线绷得太紧了，鱼冲刺时松开让它游一会儿")
		return
	if stress<.05 and not reeling:
		escape_time+=dt
		if escape_time>(2.75 if assist else 1.63):
			miss("鱼线松了太久，试着短按几次把线带紧")
			return
	else:escape_time=0.
	var gain=(.34-.108*strength+.026*rod)*(1.09 if assist else 1.)
	if rush:gain*=.19
	if stress<.11:gain*=.52
	if stress>.85:gain*=.3
	var loss=.049 if rush else .024
	progress=clampf(progress+dt*(gain if reeling else -loss),0.,1.)
	var pos=hooked_at.lerp(Vector2(.033,.881),progress)
	var side=dart*(.20 if sweep_fx<=0. else .047) if rush else sin(age*(2.45+strength*.92))*.074
	angling_side=lerpf(angling_side,side,1.-exp(-dt*(6. if rush else 3.)))
	var sway=angling_side*(1.-progress)
	aim=(pos+Vector2(sway,.095*sin(age*3.1)*(1.-progress))).clamp(Vector2.ZERO,Vector2.ONE)
	schools[target].pos=aim
	schools[target].face=dart if rush else -1.
	if progress>=.9999:
		phase="landed"
		reeling=false
		events.append("land")
	elif age>32.:
		miss("鱼游进了水草，趁它歇息时多收一点线")
