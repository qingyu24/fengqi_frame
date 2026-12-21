extends RefCounted

# Keep the existing quick tap. A deliberate hold opens four neighbouring beds.
const Art=preload("res://life_art.gd")
const STEP=[Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD]
const HOLD=.19
const DARK=Color("163e36f5")
const GOLD=Color("ffda74")
const SKY=Color("82e5ff")
var owner=-1
var start=Vector2.ZERO
var base=Vector3.ZERO
var elapsed=0.
var moved=false
var direction=Vector2.ZERO
var aim=-1
var stamp=""
var aborted=false

func reset():
	owner=-1
	elapsed=0.
	moved=false
	aim=-1
	stamp=""
	aborted=false

func available(g):
	return g.uses_stick() and not g.photo and not g.tour and not g.locked and g.task==null and g.bay.active=="A" and not g.journal.at_pin() and not g.furrow.drawing and not g.furrow.running

func begin(g,e):
	clear_view(g)
	reset()
	if g.busy>0 or not available(g):return
	var hand=g.hand_target()
	if hand[1]!="plot":return
	owner=-2 if e is InputEventMouse else e.index
	base=hand[2]
	start=e.position

func held():
	return owner!=-1 and not aborted and elapsed>=HOLD

func current(g):
	return not aborted and available(g) and g.journal.matches_press(18) and g.nearby()==base and g.busy<=0. and not g.pinching

func tick(g,dt):
	if owner==-1:return
	elapsed+=minf(.1,dt)
	if not current(g):aborted=true

func key(g,v):
	return g.tile(v)+"/"+g.action(v)+"/"+str(g.story.seed)

func drag(g,e):
	if (-2 if e is InputEventMouse else e.index)!=owner:return
	var d=e.position-start
	if not current(g) or d.length()>174:
		aborted=true
		return
	if d.length()<33:
		aim=-1
		stamp=""
		return
	if d.length()<42:return
	moved=true
	if not held():
		aborted=true
		return
	# A camera tilt while held must not select a different plot on release.
	if aim>=0 and start.direction_to(e.position).dot(direction)>.995:return
	direction=d.normalized()
	var next=0
	var best=-2.
	var p=g.cam.label_at(base)
	for i in 4:
		var dir=p.direction_to(g.cam.label_at(base+STEP[i]))
		var score=d.normalized().dot(dir)+(.095 if aim==i else 0.)
		if score>best:
			best=score
			next=i
	if aim!=next:
		aim=next
		var v=base+STEP[aim]
		stamp=key(g,v) if g.valid(v) else ""

func release(g,e):
	if (-2 if e is InputEventMouse else e.index)!=owner:return false
	var previous=aim
	drag(g,e)
	var used=moved or aborted or e.canceled or held()
	if not e.canceled and current(g) and held() and aim>=0 and aim==previous:
		var v=base+STEP[aim]
		if g.valid(v) and key(g,v)==stamp and g.stick.axis.is_zero_approx():
			var a=g.action(v)
			if a.begins_with("已浇"):g.say("这株今天已浇过水")
			elif a.begins_with("播种") and g.stock(g.story.seed)==0:g.say("种子用完了，换一种再播吧")
			else:g.walk_to(v)
	clear_view(g)
	reset()
	return used

func target(g):
	if not available(g):return null
	if held() and aim>=0:
		var v=base+STEP[aim]
		return v if g.valid(v) else null
	var v=g.nearby()
	if v!=null and g.hand_target()[1]=="plot":return v
	return null

func frame(j,v,color):
	var pts=PackedVector2Array()
	for delta in [Vector3(-.47,.15,-.47),Vector3(.47,.15,-.47),Vector3(.47,.15,.47),Vector3(-.47,.15,.47)]:
		pts.append(j.game.cam.label_at(v+delta))
	for width in [7.,3.5]:
		for i in 4:
			var p=pts[i]
			for sign in [-1,1]:
				var q=p.lerp(pts[(i+sign+4)%4],.27)
				j.stroke(p.x,p.y,q.x,q.y,width,DARK if width>4 else color)

func paint(j):
	var g=j.game
	var v=target(g)
	var aiming=held()
	var hand=j.HAND
	if aiming:
		var o=g.cam.label_at(base)
		for i in 4:
			var to=base+STEP[i]
			var dir=o.direction_to(g.cam.label_at(to))
			var pt=hand+dir*69.
			var good=g.valid(to)
			j.dot(pt.x,pt.y,16,DARK)
			for s in [-1,1]:
				var q=pt-dir*4+dir.orthogonal()*s*7
				var p=pt+dir*4
				j.stroke(q.x,q.y,p.x,p.y,4,(GOLD if aim==i else j.WHITE) if good else Color("75877b"))
	if v==null and not aiming:return
	var x=640.
	var y=636. if not j.simple() or g.msg_time>0 else 722.
	var hint="长按右侧按钮选邻格"
	if aiming:hint="滑向邻格，松手取消" if not moved else "松开照料，回中取消"
	if aiming and (v==null or (moved and aim<0) or not g.stick.axis.is_zero_approx()):
		var reason="田地边缘" if v==null else ("先松开左摇杆" if not g.stick.axis.is_zero_approx() else "已回中")
		j.pill(x-168,y-32,336,64,DARK,31)
		j.text(x,y+7,reason+"   ·   松手取消",21,j.CREAM)
		return
	var cell=g.field.get(g.tile(v),[-2,false])
	var seed=cell[2] if cell.size()>2 else ("seed" if cell[0]>=0 else g.story.seed)
	var spec=g.CROP[seed]
	var wet=cell[1]
	var ripe=cell[0]>=spec[2]
	var hue=GOLD if ripe or cell[0]<0 else (Color("b9f2ad") if wet else SKY)
	var title=spec[0]
	var detail="成熟  ·  可收获"
	if cell[0]<0:
		title="空地" if cell[0]==-2 else spec[0]+"种子"
		detail="先翻土" if cell[0]==-2 else "可播种  ·  余 %d 粒"%g.stock(seed)
	elif not ripe:
		detail=("已浇" if wet else "缺水")+"  ·  还需 %d 晚"%(spec[2]-int(cell[0]))
		if wet and aiming:hint="已浇过，松手不操作"
	if aiming and cell[0]==-1 and g.stock(seed)==0:hint="种子不足，松手取消"
	frame(j,v,hue)
	j.pill(x-212,y-36,424,76,DARK,36,hue)
	j.dot(x-170,y+2,29,j.CREAM)
	Art.icon(j,"seed" if cell[0]<0 else spec[1],x-170,y+2,.79)
	j.text(x-125,y-1,title,22,j.WHITE,false)
	j.text(x-125,y+23,detail,17,hue,false,0)
	j.stroke(x-1,y-18,x-1,y+21,2,Color("ffffff44"))
	j.text(x+102,y-1,"第 %d 格"%(int(g.tile(v))+1),20,hue)
	j.text(x+102,y+23,hint,17,j.WHITE,true,0)

# A screen-door fade keeps the rig in the opaque pass, including on GLES.
var veil:ShaderMaterial
func clear_view(g):
	if veil and is_instance_valid(g.walker_skin) and g.walker_skin.material_override==veil:
		g.walker_skin.material_override=null

func reveal(g):
	if not held() or not is_instance_valid(g.walker_skin) or (moved and aim<0):
		clear_view(g)
		return
	var v=target(g)
	if v==null:
		clear_view(g)
		return
	var hat=g.cam.label_at(g.hero.position+Vector3.UP*1.72)
	var feet=g.cam.label_at(g.hero.position+Vector3.UP*.24)
	var point=g.cam.label_at(v+Vector3.UP*.34)
	var size=g.cam.label_at(v+Vector3.RIGHT).distance_to(g.cam.label_at(v))
	var gap=Geometry2D.get_closest_point_to_segment(point,feet,hat).distance_to(point)
	if gap>size*.85:
		clear_view(g)
		return
	if not veil:
		veil=ShaderMaterial.new()
		veil.shader=Shader.new()
		veil.shader.code="""
shader_type spatial;
void fragment(){
	vec2 xy=mod(floor(FRAGCOORD.xy),vec2(2.));
	if(xy.x+xy.y>0.5)discard;
	ALBEDO=OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	ROUGHNESS=.84;
	SPECULAR=.23;
}
"""
	g.walker_skin.material_override=veil
