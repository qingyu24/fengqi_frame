extends RefCounted
# Pure cooking session. No inventory is changed here.
const COLD=.14
const LANE=[.56,.38,.42,.48,.45,.61]
const TEMPO=[7.1,7.8,6.8,6.35,6.55,7.7]
const GOALS=[4,5,4,4,4,5]
const TURN_GOAL=[0.,2.4,1.6,1.95,0.,0.]
const BAKE=[0,4,5]
var recipe=0
var phase="preview"
var heat=COLD
var turn=0.
var progress=0.
var flash=0.
var time=0.
var ticks=0.
var warmth=0.
var strokes=0
var turns=0.
var completing=false
var fired=false
var shifts=0
var score=0
var record=0.
var last_mark=-1.
var bells=[]
var paused=false

func state():
	return {"phase":phase,"recipe":recipe,"heat":heat,"progress":progress,"turn":turn,"flash":flash,"time":time}

func begin(i):
	recipe=i
	phase="prep"
	heat=COLD
	turn=0.
	progress=0.
	flash=0.
	ticks=0.
	warmth=0.
	strokes=0
	turns=0.
	completing=false
	fired=false
	shifts=0
	score=0
	record=0.
	last_mark=-1.
	bells.clear()
	paused=false

func baking():
	return recipe in BAKE

func target():
	# Dough first rises, then colours. Jam starts hot and finishes low.
	var stage=smoothstep(.35,.8,progress)
	var shift=[.132,-.114,-.093,-.101,.186,.124][recipe]
	return LANE[recipe]+stage*shift+sin(progress*TAU+recipe*.7)*.042

func safe():
	return absf(heat-target())<=.144

func point():
	var i=strokes
	if baking():return Vector2(-112. if i%2==0 else 112.,-38.+21.*i)
	return Vector2(67.*(i-(GOALS[recipe]-1)*.5),((i+recipe)%2-.5)*55.)

func prep():
	if phase!="prep" or paused or completing:return
	strokes+=1
	progress=float(strokes)/GOALS[recipe]
	bells.append("knead" if baking() else "chop")
	flash=1.
	if strokes>=GOALS[recipe]:completing=true

func stir(delta):
	if phase!="cook" or baking() or paused or absf(delta)>.45*PI:return
	turn+=delta
	if heat<.19:return
	# Accumulate arcs, not the number of input events or repeated taps.
	var prev=turns
	turns+=absf(delta)/TAU
	if int(prev*3.)!=int(turns*3.):
		bells.append("stir")
		flash=.66

func shift_window():
	return baking() and shifts<2 and progress>=[.29,.655][shifts]

func rotate_pan():
	if phase!="cook" or paused or not shift_window():return
	shifts+=1
	turn=shifts*PI
	flash=1.
	bells.append("bell")

func stir_amount():
	return shifts/2. if baking() else minf(1.,turns/TURN_GOAL[recipe])

func advance(dt,fan,spoon):
	if paused:return
	time+=dt
	ticks+=dt
	flash=maxf(0.,flash-dt*3.2)
	if completing and phase=="prep" and flash<=.01:
		phase="cook"
		completing=false
		ticks=0.
		progress=0.
		bells.append("pour")
		return
	if phase!="cook":return
	if fan:fired=true
	if not fired:return
	# Integrate in small deterministic steps, also on low refresh displays.
	var remaining=dt
	while remaining>.00001:
		var step=minf(remaining,.02)
		remaining-=step
		var rate=.447-heat*.14 if fan else -.126-heat*.114
		heat=clampf(heat+rate*step,.076,1.)
		if spoon and not baking():stir(step*3.38)
		var delta=step*clampf((heat-.149)/.255,0.,1.14)/TEMPO[recipe]
		# There is no unattended timeout, and the pan can wait for a turn.
		var barrier=1.
		if baking() and shifts<2:barrier=[.476,.853][shifts]
		elif not baking():barrier=.57+.43*stir_amount()
		var before=progress
		progress=minf(progress+delta,barrier)
		if heat>.18 and delta>0.:
			if safe():warmth+=progress-before
			elif heat>.77:warmth-=step*.04
		if shift_window() and last_mark!=shifts:
			bells.append("bell")
			last_mark=shifts
		if progress>=.99999:
			progress=1.
			record=clampf(warmth,0.,1.)
			score=3 if record>=.755 else (2 if record>=.5 else 1)
			phase="plate"
			ticks=0.
			flash=1.
			bells.append("done")
			break
