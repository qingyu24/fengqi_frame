extends RefCounted
# Coordinates are metres in the sand pool. The empty shell is the only
# moving piece. Each swap leaves a smaller one for the next tenant.
const START=Vector2(24.97,-2.65)
const END=Vector2(59.16,-.10)
const ISLET=Vector3(64.07,-.255,.22)
const BOOTS=Vector3(24.90,.05,-3.24)
const HEIGHT=-.235
const INIT=Vector2(-2.32,.91)
const BODY=[.86,.72,.58]
const FREE=[.94,.78,.65,.6]
const TITLES=["粉棘螺","青尖螺","橘纹螺"]
const HOMES=[
	[Vector2(1.97,-.79),Vector2(1.79,.88),Vector2(-1.89,-.81)],
	[Vector2(2.13,.81),Vector2(-1.79,-.87),Vector2(.64,-1.08)],
	[Vector2(-1.67,-.94),Vector2(1.98,-.62),Vector2(.44,.99)],
	[Vector2(1.01,-1.06),Vector2(-1.92,-.32),Vector2(2.16,.55)]]
const REEFS=[
	[Vector3(.07,.55,.318)],
	[Vector3(.15,.83,.266),Vector3(-.45,-.69,.314)],
	[Vector3(-1.08,-.082,.36),Vector3(.66,-.56,.31)],
	[Vector3(.06,-.495,.33),Vector3(.07,.93,.283),Vector3(1.59,-.33,.21)]]
const FLOWS=[Vector2(0.,.38),Vector2(-.52,-.43),Vector2(.65,.34),Vector2(.12,-.91)]
const GLASS=[
	[Vector2(-1.16,.15),Vector2(.58,-.85)],
	[Vector2(1.52,-.49),Vector2(-.99,.18)],
	[Vector2(.34,.38),Vector2(-.31,-.85)],
	[Vector2(1.11,.4),Vector2(-.91,.64)]]
const COLORS=["fff6dc","26c8bc","ff9b3b"]
const NAMES=["白贝","海青","琥珀"]
var tint=0
const STEP=1./120.
const FRICTION=8.
const LIMIT=3.21
var layout=0
var stage=0
var at=INIT
var velocity=Vector2.ZERO
var moving=false
var count=0
var bounce=false
var hit=-1
var time=0.
var accum=0.

static func data(g):
	var d=g.story.get("tidepool",{})
	return d if d is Dictionary else {}

static func delivered(g):
	var d=g.story.get("basket",{})
	return d is Dictionary and int(d.get("flags",0))&1!=0

static func rescued(g):
	return int(data(g).get("picked",0))>0

static func visits(g):
	return maxi(0,int(data(g).get("visits",0)))

static func today(g):
	return int(data(g).get("last",-1))==g.day

static func ready(g):
	return g.story.m>=3 and delivered(g)

static func carry(g):
	return rescued(g) and visits(g)==0

static func adopt(g):
	if not ready(g) or rescued(g) or g.bay.active!="B" or g.bay.xz(g.hero.position).distance_to(START)>1.45:return false
	var before=g.market_snapshot()
	g.story.tidepool={"picked":g.day,"visits":0,"stage":0,"shots":0}
	if g.save_game():return true
	g.market_restore(before)
	return false

static func shell_place(i,p):
	return HOMES[i][p]+Vector2(-.702 if HOMES[i][p].x>0 else .696,.0)

func setup(g):
	var d=data(g)
	var days=visits(g)
	stage=3 if today(g) else clampi(int(d.get("stage",0)),0,2)
	layout=(maxi(0,days-1) if stage==3 else days)%4
	count=maxi(0,int(d.get("shots",0)))
	tint=clampi(int(d.get("glass",0)),0,2)
	at=INIT if stage==0 else shell_place(layout,stage-1)
	velocity=Vector2.ZERO
	moving=false
	hit=-1
	bounce=false
	accum=0.

# Commit at handover, never at touch-down or when leaving the pool.
func exchange(g):
	if g.bay.active!="" or not rescued(g) or today(g) or stage not in range(3) or hit!=stage or moving:return false
	if g.bay.xz(g.hero.position).distance_to(END)>1.41:return false
	var d=data(g)
	if int(d.get("stage",0))!=stage or layout!=visits(g)%4:return false
	var old=g.market_snapshot()
	d.stage=(stage+1)%3
	d.shots=count
	d.glass=tint
	if stage==2:
		var socket=visits(g)%3
		var tones=d.get("tones",[0,0,0])
		if tint!=0:tones[socket]=tint
		d.tones=tones
		d.glass=0
		d.visits=visits(g)+1
		d.last=g.day
		d.best=mini(int(d.get("best",99999)),count)
		d.previous=count
		d.shots=0
		g.change_item("shell",1)
		if int(d.visits)<=3:g.story.stamps+=1
	if not g.save_game():
		g.market_restore(old)
		return false
	at=shell_place(layout,stage)
	stage+=1
	hit=-1
	return true

func launch(to):
	if moving or stage>=3 or not to.is_finite():return false
	var move=to-at
	if move.length()<.085:return false
	velocity=move.normalized()*sqrt(2.*FRICTION*minf(LIMIT,move.length()))
	count+=1
	moving=true
	bounce=false
	hit=-1
	accum=0.
	time=0.
	return true

func step(dt):
	accum+=clampf(dt,0.,.15)
	while accum>=STEP and moving:
		accum-=STEP
		_tick()

func _tick():
	time+=STEP
	var speed=velocity.length()
	if speed<.048 or time>2.45:
		stop()
		return
	var prev=at
	var v=(velocity+FLOWS[layout]*STEP).move_toward(Vector2.ZERO,FRICTION*STEP)
	at+=(velocity+v)*(.5*STEP)
	velocity=v
	if tint==0:
		for pick in 2:
			if GLASS[layout][pick].distance_squared_to(at)<.083:
				tint=pick+1
				break
	var edge=at.clamp(Vector2(-2.645,-1.222),Vector2(2.645,1.222))
	if edge!=at:
		velocity=velocity.bounce((at-edge).normalized())*.49
		at=edge
		bounce=true
	for r in REEFS[layout]:
		var obstacle=Vector2(r.x,r.y)
		var offset=at-obstacle
		var radius=r.z+.184
		if offset.length_squared()<radius*radius:
			var norm=offset.normalized() if offset.length_squared()>.00001 else (prev-at).normalized()
			at=obstacle+norm*radius
			if velocity.dot(norm)<0.:
				velocity=velocity.bounce(norm)*.58
				bounce=true
	for i in 3:
		var p=HOMES[layout][i]
		var offset=at-p
		var limit=.29+BODY[i]*.312
		if offset.length_squared()<limit*limit:
			at=p+offset.normalized()*(limit+.01)
			hit=i
			stop()
			return

func stop():
	velocity=Vector2.ZERO
	moving=false
	accum=0.

func preview(to):
	var check=get_script().new()
	check.layout=layout
	check.stage=stage
	check.at=at
	if not check.launch(to):return []
	var trail=[]
	for j in 240:
		check._tick()
		if j%4==0 or not check.moving:trail.append(check.at)
		if not check.moving:break
	return trail
