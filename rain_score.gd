extends RefCounted
const ZONES=["B","C","E","A"]
const NAMES=["暖铜盆","青竹筒","海纹碗","门前的雨谱"]
const LAND=["烤炉街","白鹭林","钟岬","农舍"]
const LABEL=["铜","竹","瓷"]
const PITCH=["宫","商","角","徵","羽"]
const COLORS=["e69254","78ba82","62b9d8"]
const INKS=["924226","285d43","206180"]
const ACTORS=[3,6,10]
const WHERE=["布告牌与花篱之间","过了北桥，留意林边那堆木头","纸鱼迎风的一面","农舍门前"]
const ROWS=["出炉的时候我总听岔，分不清是有人敲门，还是檐上的雨。","上游有一小节竹子裂了口，水灌满以后，它自己就会响。","我听见第五声，等了很久才明白，最后那个空拍也是它的。"]
const REPLY=["听出来了。咚，咚咚，后面那一下是麦芽用指节敲的。","刚才白鹭转了两回头。第二回，是你在敲。","你把中间那口气留住了。下次起雾，船上也能认出你的房子。"]
const MUSIC=[[0,2,2,1],[1,3,0,2,1],[4,2,3,1,2,0]]
const RHYTHM=[[0,2,3,6],[0,1,4,5,7],[0,1,2,4,5,7]]
const TEMPO=[.50,.365,.28]
const SPEED=["慢板","行板","快板"]
const LEN=8
const HOME=Vector2(-4.12,-1.24)
const POS=[Vector2(23.67,2.18),Vector2(2.64,-20.73),Vector2(21.3,-20.57),HOME]
const POINTS=[Vector2(23.67,1.08),Vector2(2.64,-21.88),Vector2(21.30,-21.7),HOME]
const ROW_COUNT=3
const SEATS=24
const REST=-1
static func wet(g):
	return int(g.day)%5==4

static func data(g):
	var s=g.story.get("rain_song",{})
	return s if s is Dictionary else {}

static func flags(g):
	return int(data(g).get("flags",0))&7

static func earned(g,i):
	return i in range(3) and (flags(g)&(1<<i))!=0

static func count(g):
	return int(earned(g,0))+int(earned(g,1))+int(earned(g,2))

static func playable(g):
	return int(g.story.m)>=3 and (wet(g) or flags(g)!=0)

static func available(g,i):
	return playable(g) and (wet(g) if i in range(3) else i==3 and flags(g)!=0)

static func close(g,i):
	return available(g,i) and g.bay.active==ZONES[i] and g.bay.xz(g.hero.position).distance_to(POS[i])<([2.01,2.01,2.01,2.45][i])

static func duet(g):
	var d=g.story.get("lunch",{}).get("album",{})
	return d.has("54") or d.has("55")

static func phrase(g,i):
	var notes=MUSIC[i].duplicate()
	if earned(g,i):
		var rng=RandomNumberGenerator.new()
		rng.seed=g.day*11171+i*241
		# Second visits have a longer, weather-specific phrase.
		for j in notes.size():notes[j]=posmod(notes[j]+rng.randi_range(1,4),5)
		notes.append(rng.randi_range(0,4))
	return notes

static func beat(i,n):
	return RHYTHM[i][n] if n<RHYTHM[i].size() else 8

static func collect(g,i,reply):
	if not i in range(3) or not close(g,i) or reply!=phrase(g,i):return {}
	var prev=g.market_snapshot()
	var d=data(g)
	var first=not earned(g,i)
	if not first and int(d.get("encore",{}).get(str(i),-1))==g.day:return {"fresh":false,"gain":0,"paid":false}
	var old=flags(g)
	var gain=0
	if first:
		if not d.has("found"):d.found={}
		d.found[str(i)]=int(g.day)
		d.flags=old|(1<<i)
		if d.flags==7:
			gain=2
			d.complete=g.day
	else:
		if not d.has("encore"):d.encore={}
		d.encore[str(i)]=g.day
		if int(d.get("bonus",-1))!=g.day:
			gain=1
			d.bonus=g.day
	g.story.stamps+=gain
	g.story.rain_song=d
	if not g.save_game():
		g.market_restore(prev)
		return {}
	return {"fresh":first,"gain":gain,"paid":true}

static func blank():
	var arr=[]
	arr.resize(SEATS)
	arr.fill(REST)
	return arr

static func example(g):
	var arr=blank()
	for i in 3:
		if earned(g,i):
			for j in MUSIC[i].size():arr[i*LEN+RHYTHM[i][j]]=MUSIC[i][j]
	return arr

static func stored(g):
	var a=data(g).get("notes",[])
	if not a is Array or a.size()!=SEATS:return []
	var valid=blank()
	for j in SEATS:
		if typeof(a[j]) not in [TYPE_FLOAT,TYPE_INT] or not int(a[j]) in range(-1,5):return []
		if int(a[j])!=-1 and not earned(g,int(j/LEN)):return []
		valid[j]=int(a[j])
	return valid if valid.count(-1)<SEATS else []

static func current(g):
	var arr=stored(g)
	if arr.is_empty():return example(g)
	var original=int(data(g).get("used",flags(g)))
	for i in 3:
		if earned(g,i) and not (original & (1<<i)):
			for j in MUSIC[i].size():arr[i*LEN+RHYTHM[i][j]]=MUSIC[i][j]
	return arr

static func speed(g):
	return clampi(int(data(g).get("speed",1)),0,2)

static func save(g,notes,tempo,chime,listen=true):
	if not close(g,3) or not notes is Array or notes.size()!=SEATS or not tempo in range(3):return false
	var d=data(g)
	for j in SEATS:
		if not notes[j] is int or notes[j]<-1 or notes[j]>4:return false
		if notes[j]>=0 and not earned(g,int(j/LEN)):return false
	if notes.count(-1)==SEATS:return false
	var old=g.market_snapshot()
	d.notes=notes.duplicate()
	d.used=flags(g)
	d.speed=tempo
	d.chime=bool(chime)
	d.day=g.day
	d.listen=listen
	g.story.rain_song=d
	if g.save_game():return true
	g.market_restore(old)
	return false

static func greeting(g,i):
	var d=data(g)
	if int(d.get("day",-9))!=g.day-1:return ""
	if i not in [3,6,9,10]:return ""
	if stored(g).is_empty():return ""
	if i==9 and duet(g):return "我沿着你家门前那几声敲茶杯。陆笙听出来了，还把自己的杯子借给我敲。"
	var j=ACTORS.find(i)
	if j<0 or stored(g).slice(j*8,j*8+8).count(-1)==8:return ""
	return ["我今天照着你那段铜声揉面，揉到最后少按了一下。听，面团替我补上了。","今早小竹筒里已经没水了。经过你家，才听见昨天的雨。","谱子上的雨停了，手还想再敲两下。该把窗户开给谁听呢？"][j]

# A reply is a second bar. It quotes the player's actual row without
# changing the original or requiring them to give up the previous response.
static func answer(g,i):
	if greeting(g,i)=="":return {}
	var all=stored(g)
	var j=ACTORS.find(i)
	if i==9:j=all.find_custom(func(n):return n>=0)/8
	if j<0:return {}
	var row=all.slice(j*8,j*8+8)
	var out=[]
	var title=""
	match i:
		3:
			title="揉面的一拍"
			# Keep the downbeat. The last hit is an answer an octave's fifth away.
			out=row.duplicate()
			var seed_pitch=row[row.find_custom(func(n):return n>=0)]
			out[7]=(seed_pitch+3)%5
			out[1]=seed_pitch
		6:
			title="白鹭回头"
			out=row.duplicate()
			out.reverse()
		10:
			title="钟后的回声"
			for n in row:out.append(4-n if n>=0 else -1)
		9:
			title="两只茶杯"
			for n in 8:
				var q=row[posmod(n-1,8)]
				out.append((q+2)%5 if q>=0 else -1)
	if out==row:
		var slot=out.find_custom(func(n):return n>=0)
		out[slot]=(out[slot]+1)%5
	return {"id":int(i),"notes":out,"track":j,"name":title}

static func response(g):
	var d=data(g).get("answer",{})
	if not d is Dictionary or not int(d.get("track",-1)) in range(3) or not int(d.get("id",-1)) in [3,6,9,10]:return {}
	var raw=d.get("notes",[])
	if not raw is Array or raw.size()!=8 or not d.has("name"):return {}
	for n in raw:
		if not typeof(n) in [TYPE_INT,TYPE_FLOAT] or not int(n) in range(-1,5):return {}
	return d

static func accept(g,i):
	if not g.bay.resident_near(i):return false
	var a=answer(g,i)
	if a.is_empty():return false
	var old=g.market_snapshot()
	data(g).answer=a
	data(g).listen=true
	if g.save_game():return true
	g.market_restore(old)
	return false
