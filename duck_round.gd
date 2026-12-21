extends RefCounted

static func available(g):
	return g.story.get("mine",{}).get("duck") is Dictionary

# With a draft, simulate the same overnight growth as Farm.command(2).
static func demand(g,draft=null):
	var need=[0,0,0,0,0]
	if draft!=null and g.day%5==3:return need
	for key in g.field:
		var f=g.field[key]
		if f[0]<0:continue
		var i=floori(int(key)/7.)
		if i not in range(5):continue
		var stage=int(f[0])
		if draft==null:
			if f[1]:continue
		elif f[1] or i in draft:stage+=1
		if stage<g.CROP[f[2] if f.size()>2 else "seed"][2]:need[i]+=1
	return need

static func pick(need,level,age):
	var out=[]
	for i in 5:
		if need[i]>0:out.append(i)
	out.sort_custom(func(a,b):
		if age[a]!=age[b]:return age[a]>age[b]
		return need[a]>need[b] if need[a]!=need[b] else a<b)
	out.resize(mini(out.size(),level))
	return out

static func ages(g):
	return g.story.get("canal",{}).get("ages",[0,0,0,0,0]).duplicate()

static func today(g,level):
	var c=g.story.get("canal",{})
	if c.get("auto",false) and c.level==level and c.get("day",-1)==g.day:
		return c.rows.map(func(i):return int(i))
	return pick(demand(g),level,ages(g))

static func after(g,rows,morning):
	var age=ages(g)
	var need=demand(g)
	for i in 5:
		if i in rows or not need[i]:age[i]=0
		elif morning:age[i]+=1
	return age

static func forecast(g,rows,level,smart):
	var need=demand(g,rows)
	var next=pick(need,level,after(g,rows,false)) if smart else rows.filter(func(i):return need[i]>0)
	return describe(next,need)

static func describe(rows,need):
	var nums=[]
	var count=0
	for i in rows:
		if need[i]>0:
			nums.append(str(i+1))
			count+=need[i]
	return "第 %s 行    ·    %d 格苗"%["、".join(nums),count] if count else "无需补水"

static func report(g):
	var c=g.story.canal
	if not c.flow:return "雨水浇透了田，小鸭在水槽边歇脚。" if g.day%5==4 else "小鸭转了一圈，田里没有缺水的苗。"
	var nums=c.rows.map(func(i):return str(int(i)+1))
	return "小鸭巡过第 %s 行，浇了 %d 格苗。"%["、".join(nums),c.flow]
