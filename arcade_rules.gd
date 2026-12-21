extends RefCounted
## Independent game state for the three amusement stalls.
## All in-progress run data consists only of JSON scalars and arrays.
const LEVELS=18
const PREVIEW=3
const NAMES=["丰收连连看","花园翻翻牌","果篮快接"]
const LINK=0
const MEMORY=1
const CATCH=2
# Columns, rows, distinct kinds, play seconds, and (memory only) preview seconds.
# When memory has two fewer cards than grid cells, remove opposite corners.
const GRID=[
 [
  [4,3,3,84],[4,4,3,96],[4,4,4,91],[5,4,4,108],[5,4,5,104],[6,4,5,118],
  [6,4,6,111],[7,4,6,124],[7,4,7,119],[8,4,7,128],[8,4,8,121],[9,4,8,130],
  [8,5,9,137],[8,5,10,130],[8,6,10,144],[10,5,11,140],[9,6,11,137],[10,6,12,135]
 ],
 [
  [3,2,3,60,PREVIEW],[4,2,4,68,PREVIEW],[5,2,5,76,PREVIEW],[4,3,6,84,PREVIEW],[4,3,6,78,PREVIEW],[4,4,7,90,PREVIEW],
  [4,4,7,85,PREVIEW],[4,4,8,96,PREVIEW],[4,4,8,91,PREVIEW],[6,3,9,102,PREVIEW],[6,3,9,96,PREVIEW],[5,4,10,110,PREVIEW],
  [5,4,10,104,PREVIEW],[6,4,11,118,PREVIEW],[6,4,11,112,PREVIEW],[6,4,12,128,PREVIEW],[6,4,12,121,PREVIEW],[6,4,12,115,PREVIEW]
 ]
]
# Required fruit, seconds, spawn interval, fall speed, hazard chance, basket half-width.
const ORCHARD=[
 [8,40,1.12,145,0.,85.],[9,41,1.12,150,0.,85.],[10,42,1.09,155,0.,84.],
 [11,43,1.09,155,.04,84.],[12,44,1.06,162,.04,83.],[14,46,1.03,169,.05,82.],
 [16,48,1.,175,.06,81.],[18,50,.97,182,.08,80.],[20,51,.94,190,.09,79.],
 [22,52,.91,198,.1,78.],[24,53,.88,206,.12,76.],[26,54,.85,215,.13,75.],
 [28,55,.82,224,.15,74.],[30,56,.80,234,.17,72.],[32,57,.78,244,.18,71.],
 [34,58,.76,255,.2,69.],[36,59,.74,267,.21,68.],[38,60,.72,279,.23,66.]
]
const OLD_GRID=[
	[[6,4,6,110],[6,4,8,90],[8,4,8,108],[8,5,10,117],[10,5,11,127],[10,6,12,125]],
	[[4,3,6,75],[4,4,8,85],[6,3,9,88],[5,4,10,92],[6,4,12,108],[6,4,12,85]]
]
# Required fruit, seconds, spawn interval, fall speed, hazard chance, basket half-width.
const OLD_ORCHARD=[[12,48,1.12,154,0.,81.],[16,50,1.,175,.1,78.],[20,52,.91,194,.14,75.],[25,54,.81,222,.17,72.],[31,58,.72,250,.2,69.],[38,60,.64,279,.23,66.]]
const NET_Y=458.
const FIELD_W=864.
const MAX_RECORDS=30
var state:Dictionary
var file_path:String
var recovered=false
var storage_failed=false
var active=0
var s:Dictionary
var rng=RandomNumberGenerator.new()

func _init():
	rng.randomize()
	state=fresh()

func fresh():
	var row=[]
	row.resize(LEVELS)
	row.fill(0)
	return {"version":2,"best":[0,0,0],"rounds":[0,0,0],"unlocked":[1,1,1],"stars":[row,row.duplicate(),row.duplicate()],"history":[],"sessions":[{},{},{}],"muted":false}

func _num(a,lo,hi,whole=false):
	if not (a is float or a is int):return false
	return is_finite(a) and a>=lo and a<=hi and (not whole or a==int(a))

func _arr(a,n):
	return a is Array and a.size()==n

func _valid_run(run,g):
	if not run is Dictionary:return false
	if run.is_empty():return true
	for key in ["level","score","chain","peak","matched","lifes","clues","shuffle","turns","seed","spawns","cols","rows","goal"]:
		if not _num(run.get(key),0,2147483647,true):return false
		run[key]=int(run[key])
	var n=run.level
	var old=run.get("legacy",false)
	if not old is bool or n<1 or n>(OLD_ORCHARD.size() if old else LEVELS) or run.get("game")!=g:return false
	for key in ["time","combo","lock","peek","spawn","basket","aim","age"]:
		if not _num(run.get(key),0,100000):return false
	if run.time<=0 or run.time>duration(g,n,old) or run.matched>=run.goal or run.lifes<=0 or run.lifes>3:return false
	if run.seed==0 or run.seed>=2147483647 or run.chain>run.peak or run.peak>run.matched or run.score>100000:return false
	if run.shuffle>2 or run.clues>3 or run.combo>4.21 or run.peek>12.01 or run.lock>1.16:return false
	if g!=MEMORY and (run.peek>0 or run.lock>0):return false
	var study=run.get("study",false)
	if not study is bool or (study and (g!=MEMORY or run.peek<=0. or run.turns!=0 or run.clues!=2)):return false
	if not run.get("board") is Array or not run.get("open") is Array or not run.get("drops") is Array:return false
	if g==CATCH:
		var cfg=(OLD_ORCHARD if old else ORCHARD)[n-1]
		if run.goal!=cfg[0] or run.drops.size()>16:return false
		var w=cfg[5]
		if run.basket<w or run.basket>FIELD_W-w or run.aim<w or run.aim>FIELD_W-w or run.spawn>maxf(1.12,cfg[2])+.01:return false
		if not run.board.is_empty() or not run.open.is_empty():return false
		for d in run.drops:
			if not _arr(d,5):return false
			for v in d:
				if not _num(v,-1000,1000):return false
			if not _num(d[2],0,13,true) or d[3]<=0 or d[0]<0 or d[0]>FIELD_W or d[1]>=NET_Y:return false
			d[2]=int(d[2])
	else:
		var spec=(OLD_GRID if old else GRID)[g][n-1]
		if run.cols!=spec[0] or run.rows!=spec[1] or run.cols*run.rows!=run.board.size():return false
		if run.goal!=(spec[2] if g==MEMORY else run.board.size()/2):return false
		if run.goal*2<run.board.size() and (run.board.front()!=-1 or run.board.back()!=-1):return false
		var check={}
		for i in run.board.size():
			var value=run.board[i]
			if not _num(value,-1,11,true):return false
			value=int(value)
			check[value]=check.get(value,0)+1
			run.board[i]=value
		if check.get(-1,0)!=run.board.size()-2*(run.goal-run.matched):return false
		for count in check.values():
			if count%2!=0:return false
		if run.open.size()>(1 if g==LINK else 2):return false
		for j in run.open.size():
			if not _num(run.open[j],0,run.board.size()-1,true):return false
			run.open[j]=int(run.open[j])
			if run.board[run.open[j]]<0:return false
		if run.open.size()==2:
			if run.lock<=0. or run.open[0]==run.open[1]:return false
		elif run.lock>0.:return false
	run.game=g
	return true

func _valid(data):
	if not data is Dictionary or not _num(data.get("version"),1,2,true) or not data.get("muted") is bool:return false
	var old=data.version==1
	var size=OLD_ORCHARD.size() if old else LEVELS
	for key in ["best","rounds","unlocked","stars","sessions"]:
		if not _arr(data.get(key),3):return false
	for g in 3:
		if not _num(data.best[g],0,100000000,true) or not _num(data.rounds[g],0,100000000,true) or not _num(data.unlocked[g],1,size,true):return false
		if not _arr(data.stars[g],size):return false
		for i in size:
			if not _num(data.stars[g][i],0,3,true):return false
			data.stars[g][i]=int(data.stars[g][i])
		for f in ["best","rounds","unlocked"]:data[f][g]=int(data[f][g])
		if old and data.sessions[g] is Dictionary and not data.sessions[g].is_empty():data.sessions[g].legacy=true
		if not _valid_run(data.sessions[g],g):return false
		if data.sessions[g].get("level",1)>data.unlocked[g]:return false
	if not data.get("history") is Array or data.history.size()>MAX_RECORDS:return false
	for row in data.history:
		if not _arr(row,6):return false
		var limits=[2,size,100000000,3,10000]
		for j in 5:
			if not _num(row[j],0,limits[j],true):return false
			row[j]=int(row[j])
		if row[1]<1 or not row[5] is String or row[5].length()>24:return false
	if old:
		for g in 3:
			if data.unlocked[g]==size and data.stars[g].back()>0:data.unlocked[g]=size+1
			while data.stars[g].size()<LEVELS:data.stars[g].append(0)
	data.version=2
	return true

func _read(file):
	if not FileAccess.file_exists(file):return null
	var handle=FileAccess.open(file,FileAccess.READ)
	if handle==null or handle.get_length()>160000:return null
	var raw=handle.get_as_text()
	handle.close()
	if raw.is_empty():return null
	var parser=JSON.new()
	if parser.parse(raw)!=OK:return null
	var data=parser.data
	return data if _valid(data) else null

func restore(path):
	file_path=path
	for ext in ["",".tmp",".bak"]:
		var found=_read(path+ext)
		if found!=null:
			state=found
			recovered=ext!=""
			return true
	recovered=FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak")
	return false

func _write():
	# Never rotate a corrupt primary into the last known-good backup.
	var tmp=file_path+".tmp"
	var bak=file_path+".bak"
	var file=FileAccess.open(tmp,FileAccess.WRITE)
	if file==null:return false
	var raw=JSON.stringify(state)
	file.store_string(raw)
	file.flush()
	file.close()
	if FileAccess.get_file_as_string(tmp)!=raw or _read(tmp)==null:return false
	if _read(file_path)!=null and DirAccess.copy_absolute(file_path,bak)!=OK:return false
	if DirAccess.rename_absolute(tmp,file_path)!=OK:return false
	return true

func save():
	storage_failed=not _write()
	return not storage_failed

func can_play(g,level):
	return g>=0 and g<3 and level>=1 and level<=state.unlocked[g]

func total_stars(g):
	var stars=0
	for x in state.stars[g]:stars+=int(x)
	return stars

func total_rounds():
	return state.rounds[0]+state.rounds[1]+state.rounds[2]

func duration(g,level,old=false):
	if g==CATCH:return (OLD_ORCHARD if old else ORCHARD)[level-1][1]
	return (OLD_GRID if old else GRID)[g][level-1][3]

func orchard():
	return (OLD_ORCHARD if s.get("legacy",false) else ORCHARD)[s.level-1]

# The per-session random stream also survives save and resume.
func _rand():
	s.seed=(int(s.seed)*48271)%2147483647
	return float(s.seed)/2147483647.

func _shuffle(a):
	for i in range(a.size()-1,0,-1):
		var j=int((i+1)*_rand())
		var old=a[j]
		a[j]=a[i]
		a[i]=old

func start(g,level,seed_value=0):
	if not can_play(g,level):return false
	active=g
	s={"game":g,"level":level,"time":float(duration(g,level)),"score":0,"chain":0,"peak":0,"combo":0.,"turns":0,"matched":0,"goal":0,"lifes":3,"clues":3,"shuffle":2,"board":[],"cols":0,"rows":0,"open":[],"lock":0.,"peek":0.,"basket":432.,"aim":432.,"drops":[],"spawn":.45,"spawns":0,"age":0.,"seed":seed_value if seed_value>0 else rng.randi_range(1,2147483646)}
	if g==CATCH:
		s.goal=ORCHARD[level-1][0]
	else:
		var cfg=GRID[g][level-1]
		s.cols=cfg[0]
		s.rows=cfg[1]
		s.goal=cfg[2] if g==MEMORY else s.cols*s.rows/2
		var types=range(12)
		_shuffle(types)
		for i in s.goal:
			var kind=types[i%cfg[2]]
			s.board.append(kind)
			s.board.append(kind)
		_shuffle(s.board)
		if g==LINK:ensure_move()
		else:
			s.clues=2
			s.peek=float(cfg[4])
			if s.goal*2<s.cols*s.rows:
				s.board.push_front(-1)
				s.board.append(-1)
	state.sessions[g]=s
	return true

func resume(g):
	if g<0 or g>2 or state.sessions[g].is_empty():return false
	active=g
	s=state.sessions[g]
	# Older saves may still have up to twelve seconds remaining. Keep a
	# shorter remainder and preserve a deliberate "slow look" pause.
	if g==MEMORY:s.peek=minf(PREVIEW,s.peek)
	if g==LINK:ensure_move()
	return true

func settle(win):
	if state.sessions[active].is_empty():return {}
	var score_before=s.score
	var bonus=int(ceil(s.time))*5 if win else 0
	if win and active==CATCH:bonus+=s.lifes*90
	if win and active==LINK:bonus+=s.shuffle*36
	if win and active!=CATCH:bonus+=s.clues*40
	var stars=0
	if win:
		stars=1
		if s.time>=duration(active,s.level,s.get("legacy",false))*.23:stars+=1
		if s.peak>=min(5,s.goal):stars+=1
		state.unlocked[active]=maxi(state.unlocked[active],mini(LEVELS,s.level+1))
		state.stars[active][s.level-1]=maxi(state.stars[active][s.level-1],stars)
	var score=s.score+bonus
	var best=score>state.best[active]
	state.best[active]=maxi(score,state.best[active])
	state.rounds[active]+=1
	var stamp=Time.get_datetime_string_from_system(false,true).substr(5,11)
	state.history.push_front([active,s.level,score,stars,s.peak,stamp])
	if state.history.size()>MAX_RECORDS:state.history.pop_back()
	state.sessions[active]={}
	save()
	return {"score":score,"bonus":bonus,"base":score_before,"best":best,"stars":stars,"won":win,"level":s.level,"peak":s.peak,"time":int(ceil(s.time)),"matched":s.matched,"goal":s.goal,"attempts":s.turns}

func point(i):
	return Vector2i(i%s.cols,i/s.cols)

func _empty(p,a,b):
	if p==a or p==b:return true
	if p.x<0 or p.y<0 or p.x>=s.cols or p.y>=s.rows:return true
	return s.board[p.y*s.cols+p.x]<0

func _straight(u:Vector2i,v:Vector2i,a:Vector2i,b:Vector2i):
	if u.x!=v.x and u.y!=v.y:return false
	var step=(v-u).sign()
	while u!=v:
		u+=step
		if not _empty(u,a,b):return false
	return true

func path(i,j):
	if i==j or i<0 or j<0 or i>=s.board.size() or j>=s.board.size() or s.board[i]<0 or s.board[i]!=s.board[j]:return []
	var a=point(i)
	var b=point(j)
	if _straight(a,b,a,b):return [a,b]
	for p in [Vector2i(a.x,b.y),Vector2i(b.x,a.y)]:
		if p!=a and p!=b and _straight(a,p,a,b) and _straight(p,b,a,b):return [a,p,b]
	# Every two-corner path has a horizontal or vertical middle segment.
	# Enumerate both kinds, including one virtual blank cell around the board.
	var best=[]
	var cost=1000
	for axis in 2:
		if a[1-axis]==b[1-axis]:continue
		for k in range(-1,(s.cols if axis==0 else s.rows)+1):
			if k==a[axis] or k==b[axis]:continue
			var p=a
			var q=b
			p[axis]=k
			q[axis]=k
			var span=absi(k-a[axis])+absi(k-b[axis])+absi(a[1-axis]-b[1-axis])
			if span<cost and _straight(a,p,a,b) and _straight(p,q,a,b) and _straight(q,b,a,b):
				cost=span
				best=[a,p,q,b]
	return best

func find_pair():
	for i in s.board.size():
		if s.board[i]<0:continue
		for j in range(i+1,s.board.size()):
			if s.board[i]==s.board[j] and not path(i,j).is_empty():return [i,j]
	return []

func rearrange():
	var ids=[]
	var tiles=[]
	for i in s.board.size():
		if s.board[i]<0:continue
		ids.append(i)
		tiles.append(s.board[i])
	if ids.size()<2:return
	s.open=[]
	for attempt in 6:
		_shuffle(tiles)
		for n in ids.size():s.board[ids[n]]=tiles[n]
		if not find_pair().is_empty():return
	# First two remaining positions in row-major order are either
	# adjacent across empty cells, or both visible from the outer rim.
	var duplicate=tiles.find(tiles[0],1)
	if duplicate>=1:
		s.board[ids[duplicate]]=tiles[1]
		s.board[ids[1]]=tiles[0]

func ensure_move():
	if s.matched==s.goal or not find_pair().is_empty():return false
	rearrange()
	return true

func clue():
	if active==CATCH or s.clues<=0 or s.lock>0 or s.peek>0:return []
	if active==MEMORY:
		s.clues-=1
		s.peek=minf(PREVIEW,2.+float(s.goal)*.25)
		return [0]
	ensure_move()
	var move=find_pair()
	if not move.is_empty():
		s.clues-=1
		s.open=[]
	return move

func manual_shuffle():
	if active!=LINK or s.shuffle<=0:return false
	s.shuffle-=1
	rearrange()
	return true

func _award(points):
	s.chain+=1
	s.peak=maxi(s.peak,s.chain)
	s.combo=4.2
	var amount=points+mini(10,s.chain-1)*12
	s.score+=amount
	return amount

func _break_combo():
	s.chain=0
	s.combo=0.

func tap(index):
	if active==CATCH or index<0 or index>=s.board.size() or s.board[index]<0 or s.lock>0 or s.peek>0:return {}
	if s.open.is_empty():
		s.open=[index]
		return {"kind":"choose"}
	var a=int(s.open[0])
	if a==index:
		if active==LINK:s.open=[]
		return {"kind":"choose"}
	var route=[]
	if active==LINK:
		route=path(a,index)
		if route.is_empty():
			s.open=[index]
			_break_combo()
			return {"kind":"blocked" if s.board[a]==s.board[index] else "other"}
	s.turns+=1
	if active==MEMORY and s.board[a]!=s.board[index]:
		s.open.append(index)
		s.lock=1.15 if s.level<=6 else 1.
		_break_combo()
		return {"kind":"mismatch"}
	var value=s.board[a]
	s.board[a]=-1
	s.board[index]=-1
	s.open=[]
	s.matched+=1
	var gain=_award(100)
	var moved=active==LINK and ensure_move()
	return {"kind":"match","gain":gain,"a":a,"b":index,"path":route,"value":value,"shuffled":moved,"win":s.matched>=s.goal}

func aim(x):
	var w=orchard()[5]
	s.aim=clampf(x,w,FIELD_W-w)

func _fruit():
	var cfg=orchard()
	var x=85.+_rand()*694.
	var kind=randi_from_seed()
	# Thorns do not appear on the first two throws, nor twice in a row.
	if s.spawns>=2 and _rand()<cfg[4] and (s.drops.is_empty() or s.drops.back()[2]!=13):kind=13
	elif s.spawns%7==6:kind=12
	if not s.drops.is_empty():
		var prev=float(s.drops.back()[0])
		if kind==13 or s.drops.back()[2]==13:
			if absf(x-prev)<234.:x=prev+(-278. if prev>432 else 278.)
		elif absf(x-prev)>510.:x=prev+signf(x-prev)*495.
	s.drops.append([x,-26.,kind,cfg[3]*(.96+_rand()*.08),_rand()*TAU])
	s.spawn=cfg[2]
	s.spawns+=1

func randi_from_seed():
	return [0,1,3,6,8,9][int(_rand()*6)]

func study():
	if active!=MEMORY or s.peek<=0. or s.turns!=0 or s.clues!=2:return false
	s.study=not s.get("study",false)
	return true

func cover():
	if active!=MEMORY or s.peek<=0.:return false
	s.erase("study")
	s.peek=0.
	return true

func tick(dt):
	var events=[]
	s.age+=dt
	if s.peek>0:
		if not s.get("study",false):
			s.peek=maxf(0.,s.peek-dt)
			if s.peek<.000001:s.peek=0.
		return events
	# Give the second face time to turn over and be seen before the clock runs.
	if s.lock>0.:
		var held=minf(s.lock,dt)
		s.lock-=held
		dt-=held
		if s.lock<=0.:s.open=[]
		if dt<=0.:return events
	s.time=maxf(0.,s.time-dt)
	if s.combo>0 and active==LINK:
		s.combo=maxf(0.,s.combo-dt)
		if s.combo<=0.:_break_combo()
	if s.time<=0.:
		events.append({"kind":"time"})
		return events
	if active!=CATCH:return events
	var cfg=orchard()
	s.basket=move_toward(s.basket,s.aim,dt*1175.)
	s.spawn=maxf(0.,s.spawn-dt)
	if s.spawn<=0.:_fruit()
	for i in range(s.drops.size()-1,-1,-1):
		var d=s.drops[i]
		var before=d[1]
		d[1]+=d[3]*dt
		if before<NET_Y and d[1]>=NET_Y:
			var hit=absf(d[0]-s.basket)<=cfg[5]
			var thorn=d[2]==13
			s.turns+=1
			s.drops.remove_at(i)
			if hit and not thorn:
				s.matched+=1
				var gain=_award(160 if d[2]==12 else 80)
				events.append({"kind":"fruit","gain":gain,"x":d[0],"bonus":d[2]==12,"win":s.matched>=s.goal})
				if s.matched>=s.goal:break
			elif hit or not thorn:
				s.lifes-=1
				_break_combo()
				events.append({"kind":"thorn" if thorn else "miss","x":d[0],"out":s.lifes<=0})
				if s.lifes<=0:break
	return events
