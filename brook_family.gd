extends RefCounted
# A chance meeting on the actual bank, using the player's own movement,
# time and camera. No transfer, second viewport or stop-the-clock dialogue.
const TUFT=preload("res://tuft.gd")
const CALLS=preload("res://duck_calls.gd")
const UI=preload("res://brook_signals.gd")
const LOST=Vector2(14.53,.31)
const BANK=Vector2(10.97,5.69)
const NEST=Vector2(8.43,4.04)
const CREEK=Rect2(10.28,-2.07,5.59,10.25)
const COVE=Rect2(7.,-2.65,9.08,11.1)
const SONGS=[[0,1,0],[0,0,1],[1,0,1],[1,1,0],[1,0,0],[0,1,1]]
const GIFTS=[["fiber","灯芯草"],["shell","贝壳"],["bsd","草莓种"]]
const WORDS=[
	"我认得这家。它们住在桥南边，信上画了三只脚印。",
	"桥板底下安静了。回去我把那根晃动的钉子也敲平。",
	"年轻时走这条路，我总催林岫快点。\n刚才你一停，那小家伙就赶上了。原来等一等，也没多难。",
	"它一叫，我下意识就去掏面包。还好你腾出两手，吹了个哨。",
	"你留意小的那只了吗？它贴着岸游，知道那里的水慢。",
	"咱们就停在这里吧。再靠近一点，它妈妈又得带它们搬家。",
	"我小时候走累了，会装作在看水鸟。\n外婆明明知道，还是跟着我蹲下来。",
	"你刚才吹的那三声，拿陶哨应该也能吹出来。得留两个孔。",
	"明天修河岸，这一小段先留着。等它们长出飞羽再动工。",
	"你没吹哨时，它先看的是你的嘴。\n我也是这样，先看见别人想说话，然后才听见。",
	"两个音就够了。咱们刚才还吹慢了半拍，它照样认得。",
	"下次抄水位时，我把这一窝也记上。\n往常那一栏只写几尺几寸，还挺可惜的。"]
var team=[]
var calls
var lilies
var pos=[LOST,Vector2(7.91,5.51),NEST]
var yaw=[-.54,1.42,1.34]
var chirp=[0.,0.,0.]
var state="lost"
var time=0.
var nearby=false
var hush=false
var notice=false
var playing=false
var listen_at=Vector2.ZERO
var note=""
var span=0.
var score=[]
var heard=0
var echo=0
var delay=0.
var lock=0.
var wait_for_me=false
var call_back=0.
var linger=0.
var lens=0.
var story_time=0.
var crossing=Vector2.ZERO
var reunited=false
var flap=false
var error=false
var visiting=false
var present=""
var waiting=0.
var last=Vector2.INF
var track=PackedVector2Array()
var hot=Rect2()

static func data(g):
	var v=g.story.get("creek",{})
	return v if v is Dictionary else {}

func start_day(b):
	var g=b.game
	var memo=data(g)
	reunited=int(memo.get("home",0))>0
	state="home" if reunited else "lost"
	pos=[Vector2(9.06,5.36) if reunited else LOST,Vector2(7.91,5.51),NEST]
	# A partly completed walk survives both closing the app and sleeping.
	var stop=memo.get("pause",[])
	if not reunited and stop is Array and stop.size()==2 and typeof(stop[0]) in [TYPE_INT,TYPE_FLOAT] and typeof(stop[1]) in [TYPE_INT,TYPE_FLOAT]:
		var spot=Vector2(stop[0],stop[1])
		if spot.is_finite() and CREEK.has_point(spot) and b.can_walk(spot):
			pos[0]=spot
			state="lead"
	wait_for_me=state=="lead"
	playing=false
	visiting=false
	error=false
	last=Vector2.INF
	waiting=0.
	span=0.
	notice=false
	nearby=false
	hush=false
	linger=0.
	lens=0.
	time=0.
	track.clear()
	if lilies:lilies.hide()
	if calls:calls.silence()
	for duck in team:duck.hide()

func _spawn(g):
	if not calls:
		calls=CALLS.new()
		g.add_child(calls)
		calls.build(g)
	if not lilies:
		lilies=preload("res://brook_lilies.gd").new()
		g.add_child(lilies)
		lilies.setup(g)
	if team.size()==3:return
	for i in 3:
		var v=TUFT.new()
		g.add_child(v)
		v.build(i,g.compact or g.light_mode)
		v.name=["Chick","Stripe","Mother"][i]
		team.append(v)

func done():return reunited
static func read_water(g,place):
	if place not in ["萤草河滩","农场东桥","磨坊溪潭"]:return false
	return int(data(g).get("visits",0))>=1 and int(data(g).get("home",0))>0
func focused():return nearby and not hush
func immersed():return focused() and (playing or linger>0. or state=="swim")
func memory(g,i,s):
	var v=data(g)
	if int(v.get("with",-2))==i and int(v.get("home",0))>0:
		if int(v.home)==g.day:return WORDS[i]
		if int(v.get("last",0))==g.day:return "桥下又有几只小黄脑袋。你吹的那支调子，它们现在唱得比你熟了。"
		if g.bay.xz(g.hero.position).distance_to(BANK)<5.:return "还记得咱俩蹲在这里的那天吗？听听，它们又在叫了。"
	return s
func glance(b,hero):
	if not focused() or (state=="lead" and hero.distance_to(pos[0])>5.75):return Vector2.INF
	if state=="lost" or playing or wait_for_me or done():return pos[0]
	return NEST if hero.distance_to(BANK)<3.4 else pos[0]

func _speak(s,t=3.2):
	span=t
	note=s

func _sound(b,cue,at,level=1.):
	if not calls:return
	var screen=b.game.cam.label_at(b.flat(at))
	calls.play(cue,clampf((screen.x-640.)/535.,-1.,1.),level)

func _tune(b):
	var g=b.game
	playing=true
	b.outing.finish_chat()
	listen_at=b.xz(g.hero.position)
	visiting=done()
	error=false
	score=SONGS[posmod(g.day+int(data(g).get("visits",0)),SONGS.size())].duplicate()
	if visiting:
		score.append((g.day+1)%2)
		if int(data(g).get("visits",0))>=2:score.append(int(g.day%3==0))
	_repeat()
	b.clear()
	g.dst=g.hero.position
	g.stick.reset()
	g.selected=null
	g.task=null
	g.cancel_tour()
	g.mouse_farming=false
	g.overview=false
	g.msg_time=0.

func _repeat():
	heard=0
	echo=0
	delay=.33
	span=0.
	lock=0.

func _listen(b,dt):
	if heard>=score.size():return
	delay-=dt
	if delay>0.:return
	_sound(b,"high" if score[heard] else "low",pos[0])
	heard+=1
	delay=.58
	lock=.29
	chirp[0]=.4

func _attempt(b,tone):
	if not playing or heard<score.size() or lock>0.:return
	_sound(b,"high_whistle" if tone else "low_whistle",b.xz(b.game.hero.position))
	lock=.16
	if score[echo]!=tone:
		_repeat()
		_speak("它歪了歪头。再听一遍。",1.9)
		delay=.64
		return
	echo+=1
	if echo<score.size():return
	var g=b.game
	var old=g.market_snapshot()
	var v=data(g)
	if visiting:
		if int(v.get("last",0))>=g.day:
			playing=false
			return
		var row=GIFTS[int(v.get("visits",0))%GIFTS.size()]
		g.change_item(row[0],1)
		present=row[1]
		v.visits=int(v.get("visits",0))+1
		v.last=g.day
	else:
		v.pause=[pos[0].x,pos[0].y]
	g.story.creek=v
	if not g.save_game():
		g.market_restore(old)
		_repeat()
		_speak("进度没存好。稍后可以再吹一次。")
		return
	playing=false
	chirp[0]=.77
	_sound(b,"answer",pos[0])
	if visiting:
		linger=6.3
		if int(v.visits)==1:_speak("捡到灯芯草。留意草下的气泡，抛竿前能看出鱼爱吃什么。",5.9)
		elif int(v.visits)==3:_speak("第三朵花开了。小鸭把一粒草莓种推到你脚边。",5.9)
		else:_speak("小鸭拨开水草，露出一枚贝壳。" if present=="贝壳" else "顺着它游来的方向，捡到了"+present+"。",5.1)
		return
	state="lead"
	call_back=2.3
	wait_for_me=false
	_speak("它跟上来了。沿着这边的岸，往桥南走。",3.7)

func _follow(b,dt,hero):
	var g=b.game
	var dist=hero.distance_to(pos[0])
	if not wait_for_me and (dist>3.56 or not CREEK.has_point(hero)):
		wait_for_me=true
		track.clear()
		_sound(b,"lost",pos[0])
		chirp[0]=.64
	if wait_for_me:return
	var prev=pos[0]
	if waiting>.06 and dist<1.51:
		var side=Vector2(cos(g.angle),-sin(g.angle))
		var direction=pos[0]-hero
		var winner=prev
		var best=-2.
		for sign_at in [1.,-1.]:
			var spot=hero+side*sign_at*1.13+Vector2(.075,.08)
			if not CREEK.has_point(spot) or spot.distance_to(Vector2(12.63,.68))<.6:continue
			if not b.can_walk(spot) or not b.straight(prev,spot):continue
			var rank=1.31-.23*spot.distance_to(prev)
			if b.outing.partner>=0 and spot.distance_to(b.residents.all[b.outing.partner].at)<.93:rank-=1.13
			if rank>best:
				best=rank
				winner=spot
		if winner!=prev:
			var radius=minf(dist,.86)
			var to=winner-hero
			var alpha=direction.angle()
			var next=rotate_toward(alpha,to.angle(),dt*2.96)
			var foot=hero+Vector2.from_angle(next)*move_toward(dist,to.length(),dt*1.91)
			if foot.distance_to(hero)>=radius-.001 and CREEK.has_point(foot) and b.can_walk(foot):
				pos[0]=foot
				var record=data(g)
				record.pause=[foot.x,foot.y]
				g.story.creek=record
				track.clear()
	# Waddle only on the dry, reachable bank. Ignore the adjacent bridge and
	# the other bank, even if they are in direct line of sight.
	if (dist>1.51 or (dist>1.05 and waiting<.06)) and CREEK.has_point(hero):
		var budget=minf(dist-.95,(2.04+.36*clampf(dist-1.,0.,2.))*dt)
		if track.is_empty() or track[-1].distance_to(hero)>.32:
			track.clear()
			if b.straight(prev,hero):track.append(hero)
			else:track=b.grid.get_point_path(b.nearest_cell(prev),b.nearest_cell(hero))
		for iteration in 8:
			if track.is_empty() or budget<.0001:break
			var point=pos[0].move_toward(track[0],budget)
			if not CREEK.has_point(point) or not b.can_walk(point) or point.distance_to(Vector2(12.63,.68))<.38:
				# Scoop around the letter post at the eastern foot of the bridge.
				if point.distance_to(Vector2(12.63,.68))<.38:
					var turn=(pos[0]-Vector2(12.63,.68)).normalized()
					var tangent=turn.orthogonal()
					if tangent.dot(hero-pos[0])<0.:tangent=-tangent
					point=pos[0]+(turn*.33+tangent).normalized()*budget
				if not b.can_walk(point) or not CREEK.has_point(point):
					track.clear()
					break
			budget-=pos[0].distance_to(point)
			pos[0]=point
			if point.distance_squared_to(track[0])<.0001:track.remove_at(0)
			elif budget<.0001 or pos[0]==prev:break
		if prev!=pos[0]:
			var v=data(g)
			v.pause=[pos[0].x,pos[0].y]
			g.story.creek=v
	# Coming near alone never completes the walk. The bird must catch up.
	if hero.distance_to(BANK)<1.27 and pos[0].distance_to(BANK)<2.06 and waiting>.41 and not error:
		_reunite(b)

func _reunite(b):
	var g=b.game
	var old=g.market_snapshot()
	var v=data(g)
	v.erase("pause")
	v.merge({"home":g.day,"last":g.day,"with":b.outing.partner,"visits":0},true)
	g.story.creek=v
	if not g.save_game():
		g.market_restore(old)
		error=true
		_speak("这次没存好。留在岸边，再试一次。",5.)
		return
	error=false
	reunited=true
	state="swim"
	story_time=0.
	crossing=pos[0]
	flap=false
	g.overview=false
	g.mouse_farming=false
	_sound(b,"mother",pos[2])
	chirp[2]=.7
	span=0.

func _swim(b,dt,hero):
	var g=b.game
	var home=NEST
	var first=Vector2(9.06,5.36)
	var second=Vector2(7.88,5.5)
	var reel=state=="swim"
	if reel:
		story_time+=dt
		var t=smoothstep(.45,2.74,story_time)
		# The first step on water splashes. The shore has the same elevation
		# and visible mesh as fishing, not a separate painted plane.
		pos[0]=crossing.lerp(first,t)+Vector2(.1,.18)*sin(PI*t)
		if not flap and b.coast.wet(pos[0]):
			flap=true
			_sound(b,"paddle",pos[0])
			chirp[0]=.72
		if story_time>=2.78:
			state="home"
			linger=6.2
			_sound(b,"reunion",NEST)
			chirp[0]=.49
			chirp[1]=.94
			chirp[2]=.55
			_speak("先前隔着桥的两声叫唤，现在挨在一起了。",4.1)
	var age=clampi(g.day-int(data(g).get("home",g.day)),0,8)
	for i in 3:
		var speed=.43+i*.04
		if i==0 and reel:continue
		var radius=.06 if reel else .153
		var to=[first,second,home][i]+Vector2(cos(time*speed+i),sin(time*.73+i)) * radius
		if i==0 and visiting and (playing or linger>0.):to+=Vector2(.06,.07)
		if b.coast.wet(to):pos[i]=pos[i].move_toward(to,dt*(.62 if reel else .53))
		if i<2:team[i].scale=Vector3.ONE*(1.+age*.023)

func frame(g):
	var bank=done()
	var place=(Vector3(8.56,.095,4.99) if bank else team[0].position+Vector3(0,.56,0))
	if state=="swim":
		var k=smoothstep(.13,2.77,story_time)
		place=(team[0].position+Vector3(0,.58,0)).lerp(place,k)
		return [place,lerpf(7.2,5.96,k),.58,lerp_angle(.02,.195,k)]
	if bank:return [place,6.27,.557,.195]
	var v=g.hero.position-team[0].position
	var a=atan2(v.x,v.z)
	# Prefer a camera on the road rather than behind the letterbox.
	var best=INF
	var angle=.0
	for s in [-1.,1.]:
		var candidate=wrapf(a+1.17*s,-PI,PI)
		var rank=absf(candidate-g.angle)
		if g.bay.outing.partner>=0:
			var guest=g.bay.residents.all[g.bay.outing.partner].at-pos[0]
			var axis=Vector2(sin(candidate),cos(candidate))
			if guest.dot(axis)>0. and absf(guest.cross(axis))<1.26:rank+=6.9
		for centre in [Vector2(12.63,.68),Vector2(16.26,3.34),Vector2(15.82,1.9)]:
			var off=centre-pos[0]
			var off_axis=Vector2(sin(candidate),cos(candidate))
			if off.dot(off_axis)>0. and absf(off.cross(off_axis))<.84:rank+=4.7
		if rank<best:
			angle=candidate
			best=rank
	return [place+v.limit_length(.22),6.28,.495,angle]

func _animate(b,dt,before,hero):
	for i in 3:
		var v=team[i]
		var wet=i!=0 or (done() and b.coast.wet(pos[i]))
		var level=-.273 if wet else .004
		if i==0 and state=="swim":
			level=maxf(-.273,b.coast.height(pos[0])+.019)
			level+=.34*sin(PI*smoothstep(.84,2.64,story_time))
		v.position=Vector3(pos[i].x,level,pos[i].y)
		var d=pos[i]-before[i]
		var look=pos[0] if i==2 and state=="swim" else hero
		if done() and state!="swim":
			look=pos[i]+Vector2(.72+.44*cos(time*1.34),.89+.41*sin(time*1.7+i*1.4))
			if i==0 and not visiting:look=pos[i]+Vector2(-.54+.59*cos(time*1.34),.83)
			if i==2 and not playing:look=pos[i]+Vector2(.31*cos(time*1.01),.98)
		elif i==1:look=pos[2]+Vector2(.65,.1)
		var ray=d if d.length_squared()>.000001 and (not wet or (i==0 and state=="swim")) else look-pos[i]
		yaw[i]=lerp_angle(yaw[i],atan2(ray.x,ray.y),1.-exp(-dt*9.))
		chirp[i]=maxf(0.,chirp[i]-dt)
		v.pose(dt,d.length()/maxf(dt,.001),yaw[i],wet,minf(1.,chirp[i]*6.))
		v.visible=true

func _arrive(b,hero):
	if state=="lost" and not notice and hero.distance_to(LOST)<3.87:
		notice=true
		_sound(b,"lost",pos[0])
		chirp[0]=.8
		if b.outing.partner>=0:
			var line="看脚边。它在找谁？"
			match b.outing.partner:
				2:line="等等，草里有双小黄脚。"
				5,6:line="别去抱。咱俩蹲下来看看。"
				9:line="一高一低，它在叫谁呢？"
				0:line="奇怪，早上明明是三只。"
			_speak(b.outing.name_of(b.outing.partner)+"　"+line,4.8)

func step(b,dt,hero):
	var g=b.game
	if g.story.m<3:return
	if hero.distance_squared_to(BANK)>210. and state!="swim":
		if not team.is_empty() and team[0].visible:
			for v in team:v.hide()
			lilies.hide()
			calls.silence()
		notice=false
		nearby=false
		hush=false
		lens=0.
		linger=0.
		playing=false
		return
	if team.is_empty():_spawn(g)
	dt=clampf(dt,0.,.1)
	time+=dt
	span=maxf(0.,span-dt)
	lock=maxf(0.,lock-dt)
	linger=maxf(0.,linger-dt)
	call_back=maxf(0.,call_back-dt)
	waiting=waiting+dt if hero.distance_squared_to(last)<.0001 else 0.
	last=hero
	var before=pos.duplicate()
	var dist=hero.distance_to(pos[0])
	if state=="lead":_follow(b,dt,hero)
	if done():_swim(b,dt,hero)
	var within=COVE.has_point(hero) and b.area_at(hero)=="" and hero.x>10.26
	var here=hero.distance_to(BANK) if done() else dist
	if not within or here>(12.7 if state=="lead" and wait_for_me else (5.75 if state=="lead" else (2.47 if done() else 4.01))):
		if here>5.8 or not within:hush=false
		nearby=false
		notice=false
		linger=0.
		playing=false
	else:
		nearby=not g.photo and not g.overview
		if nearby and not hush:_arrive(b,hero)
	if playing and (here>2.97 or not nearby):playing=false
	if playing:_listen(b,dt)
	if playing and waiting<.025 and hero.distance_to(listen_at)>.45:
		playing=false
	if state=="lead" and focused() and not wait_for_me and call_back<=0. and hero.distance_to(BANK)<3.94:
		_sound(b,"mother",pos[2],.74)
		chirp[2]=.56
		call_back=6.3
	if immersed() and not playing and waiting<.03 and state!="swim":linger=0.
	if not nearby or g.photo or g.overview:hush=false
	var zoom=immersed() and waiting>.19
	lens=move_toward(lens,1. if zoom else 0.,dt*(1.52 if zoom else 3.3))
	if zoom and waiting>.35:
		var d=(NEST if done() else pos[0])-hero
		g.body.rotation.y=lerp_angle(g.body.rotation.y,atan2(d.x,d.y),1.-exp(-dt*9.))
	_animate(b,dt,before,hero)
	lilies.visible=true
	lilies.sway(dt,int(data(g).get("visits",0)))

func primary(b):
	if not focused() or immersed():return ""
	var hero=b.xz(b.game.hero.position)
	if state=="lost":
		if hero.distance_to(pos[0])<=2.82:return "听小鸭叫"
	elif state=="lead":
		if error:return "再试一次"
		if wait_for_me and CREEK.has_point(hero) and hero.distance_to(pos[0])<3.08:return "吹哨等它"
	elif done() and hero.distance_to(BANK)<2.12:
		return "看看小鸭" if int(data(b.game).get("last",0))==b.game.day else "跟它对唱"
	return ""

func hint(b):
	if span>0.:return note
	if state=="lost":return "草丛里传来一声细细的叫唤。"
	if state=="lead":
		if wait_for_me:
			if primary(b)=="":return "它停下了。走回它身边，吹声哨。"
			return "它落在后面了，吹声哨再走吧。"
		if BANK.distance_to(b.xz(b.game.hero.position))<1.27:return "停在这里，等它跟上来。"
		return "沿溪往南，走几步等一等它。"
	return ""

func press(b,id):
	if not focused():return
	var g=b.game
	if id==42:
		hush=true
		playing=false
		linger=0.
		return
	if id==41 and playing:_repeat();return
	if id==39 or id==40:_attempt(b,id-39);return
	if id!=38 or primary(b)=="":return
	if error:
		error=false
		return
	if state=="lead":
		wait_for_me=false
		track.clear()
		_sound(b,"whistle",b.xz(g.hero.position))
		chirp[0]=.35
		_speak("它听见了。慢一点，等它追上来。")
	elif state=="home" and int(data(g).get("last",0))==g.day:
		linger=12.
		visiting=false
		_sound(b,"answer",pos[0])
		chirp[0]=.43
		var days=g.day-int(data(g).home)
		_speak("还认得你。明天再来听听它的新调子。" if days==0 else "第 %d 天见面，翅膀又长了一点。"%(days+1) if days<9 else "从咱们第一次见面，已经过去 %d 天。"%days,3.5)
	else:_tune(b)

func key(b,k):
	if not focused():return false
	if k==KEY_ESCAPE and immersed():press(b,42);return true
	if k==KEY_R and playing:press(b,41);return true
	if k in [KEY_1,KEY_2] and playing:press(b,39 if k==KEY_1 else 40);return true
	if k==KEY_F and primary(b)!="":press(b,38);return true
	return false

func passing_by(b):
	return state=="lost" and b.following() and not immersed()

func hit(b,at):
	if not focused():return -1
	if immersed():
		if UI.LEAVE.has_point(at):return 42
		if playing:
			if UI.REPLAY.has_point(at):return 41
			if UI.LOW.has_point(at):return 39
			if UI.HIGH.has_point(at):return 40
		# Keep a score tap from sending the avatar into the water.
		return 43
	if primary(b)!="" and ((not passing_by(b) and UI.START.has_point(at)) or hot.has_point(at)):return 38
	return -1

func paint(b,u):
	if focused():UI.paint(self,b,u)
