extends RefCounted

# Canvas overlay on the same plane as farm.pick(). Only the four corners
# need projecting. Curves and trim stay a readable width at any zoom.
const BED=[
	Vector3(-.45,.1,-.45),Vector3(.45,.1,-.45),
	Vector3(.45,.1,.45),Vector3(-.45,.1,.45)]
const HUES={-2:Color("ffcf8b"),-1:Color("cafa89"),0:Color("86e8ff"),2:Color("ffb170")}
const INK=Color("153733")
const PAPER=Color("fff9e9")
const GOLD=Color("ffd18a")

var _face:Vector2
var _radius:float

func paint(j:CanvasItem,g,cells:Array,mode:int,running:bool):
	if cells.is_empty():return
	var cam=g.cam
	# Follow the head as the farmer stoops. A fixed ground-space hole would
	# slide up over the next crop at shallow camera angles.
	var head:Vector3=g.hero.position+Vector3.UP*1.46
	if is_instance_valid(g.pilot) and g.pilot.get_bone_count()>g.head:
		head=g.pilot.global_transform*g.pilot.get_bone_global_pose(g.head).origin
	head+=Vector3.UP*.2
	_face=cam.label_at(head)
	_radius=_face.distance_to(cam.label_at(head+cam.global_basis.x*.84))+2.
	var hue:Color=HUES.get(mode,GOLD)
	var last=cells.size()-1
	var start:PackedVector2Array
	var end:PackedVector2Array
	var centers=PackedVector2Array()
	var arrows=PackedVector2Array()
	var crossings={}
	for i in cells.size():
		var bed=PackedVector2Array()
		for p in BED:bed.append(cam.label_at(cells[i]+p))
		centers.append(cam.label_at(cells[i]+Vector3.UP*.1))
		if i==0:start=bed
		if i==last:end=bed
		var focus=i==(0 if running else last)
		_frame(j,bed,centers[i],hue,focus,running)
		if i>0:
			# A swipe can skip beds that need a different tool. Never draw
			# a line across those beds or suggest they'll be tended.
			var span:Vector3=cells[i]-cells[i-1]
			var edge:Vector3=cells[i-1]+span*(.5/maxf(1.,maxf(absf(span.x),absf(span.z))))
			var point=cam.label_at(edge+Vector3.UP*.1)
			# A figure-eight can leave two diagonal arrows on one corner.
			# Pull each into its own bed only at such a crossing.
			if crossings.has(edge):
				var k:int=crossings[edge]
				arrows[k]=point.move_toward(centers[k],15.)
				point=point.move_toward(centers[i-1],15.)
			else:crossings[edge]=i-1
			arrows.append(point)
	for i in arrows.size():
		var p=arrows[i]
		if p.distance_to(_face)<_radius+9.:continue
		var d=centers[i].direction_to(centers[i+1])
		var normal=Vector2(-d.y,d.x)
		var tick=PackedVector2Array([p-d*2.8-normal*4.8,p+d*2.3,p-d*2.8+normal*4.8])
		j.draw_circle(p,8.4,INK,true,-1.,true)
		j.draw_polyline(tick,PAPER if not running or i==0 else hue,2.6,true)
	var first=_anchor(j,start,centers[0],arrows,false)
	_tool(j,first,mode,hue)
	arrows.append(first)
	if last>0:
		var finish=_anchor(j,end,centers[last],arrows,true)
		_flag(j,finish)

func _frame(j:CanvasItem,q:PackedVector2Array,at:Vector2,hue:Color,focus:bool,running:bool):
	var path=PackedVector2Array()
	for i in 4:
		var p=q[i]
		var a=(q[(i+3)%4]-p)*.14
		var b=(q[(i+1)%4]-p)*.14
		path.append(p+a)
		path.append(p+(4.*a+b)/9.)
		path.append(p+(a+4.*b)/9.)
		path.append(p+b)
	path.append(path[0])
	var width=3.4 if focus else (1.85 if running else 2.2)
	var tint=hue.lerp(PAPER,.45 if focus else .08)
	var far=at.distance_to(_face)>_radius+maxf(q[0].distance_to(q[2]),q[1].distance_to(q[3]))*.54+3.
	if far:
		j.draw_colored_polygon(path.slice(0,-1),Color(hue,.17 if focus else (.045 if running else .09)))
		_stroke(j,path,tint,width)
		return
	# Clip only the few outlines next to the head, in screen space.
	var strip=PackedVector2Array()
	for i in path.size()-1:
		var a=path[i]
		var b=path[i+1]
		var show_a=a.distance_to(_face)>_radius
		var show_b=b.distance_to(_face)>_radius
		if show_a:
			if strip.is_empty():strip.append(a)
			var t=Geometry2D.segment_intersects_circle(a,b,_face,_radius)
			if t<0.:
				strip.append(b)
				continue
			strip.append(a.lerp(b,t))
			_stroke(j,strip,tint,width)
			strip=PackedVector2Array()
		if show_b:
			var t=Geometry2D.segment_intersects_circle(b,a,_face,_radius)
			if t>=0.:strip.append(b.lerp(a,t))
			strip.append(b)
	_stroke(j,strip,tint,width)

func _stroke(j:CanvasItem,points:PackedVector2Array,tint:Color,width:float):
	if points.size()<2:return
	j.draw_polyline(points,Color(INK,.81),width+2.6,true)
	j.draw_polyline(points,tint,width,true)

func _anchor(j:CanvasItem,q:PackedVector2Array,at:Vector2,marks:PackedVector2Array,flag:bool)->Vector2:
	# Work at the rim instead of under the fingertip or on top of the plant.
	var best=-INF
	var result=at
	var tucked=false
	for i in 4:
		var corner=q[i].lerp(q[(i+1)%4],.13)
		var pos=corner+Vector2(6,-12) if flag else corner
		var away=pos-_face
		var shift=maxf(_radius+17.-away.length(),0.)
		# A wide straw brim may hide the entire first bed. Slip the badge
		# just outside the brim until the underlying corner comes back.
		var offset=away.normalized()*shift
		pos+=offset
		corner+=offset
		var score=-shift*2.
		score+=(pos.y-at.y)*(-.14 if flag else .12)
		score+=(pos.x-at.x)*(.035 if flag else -.035)
		for m in marks:score+=minf(pos.distance_to(m)-27.,0.)*2.
		if score>best:
			best=score
			result=corner
			tucked=shift>6.
	if tucked and not flag:
		# Point back to the obscured corner, not the neighbouring plot.
		var d=result.direction_to(_face)
		var wing=Vector2(-d.y,d.x)*5.
		j.draw_colored_polygon(PackedVector2Array([result+d*12.+wing,result+d*21.,result+d*12.-wing]),INK)
	return result

func _tool(j:CanvasItem,p:Vector2,mode:int,hue:Color):
	j.draw_circle(p,16.,INK,true,-1.,true)
	j.draw_circle(p,13.8,hue,false,1.9,true)
	match mode:
		-2:
			j.draw_line(p+Vector2(-6,7),p+Vector2(4,-6),GOLD,3.,true)
			j.draw_polyline(PackedVector2Array([p+Vector2(-3,-7),p+Vector2(5,-2),p+Vector2(3,2)]),PAPER,3.5,true)
		-1:
			j.draw_line(p+Vector2(0,7),p+Vector2(0,-1),PAPER,2.,true)
			for s in [-1.,1.]:
				var a=p+Vector2(0,-1-s*1.5)
				j.draw_colored_polygon(PackedVector2Array([a+Vector2(0,3),a+Vector2(s,-2),a+Vector2(s*4,-4),a+Vector2(s*8,-4),a+Vector2(s*7,0),a+Vector2(s*4,3)]),hue)
		0:
			j.draw_colored_polygon(PackedVector2Array([p+Vector2(-5.5,0),p+Vector2(0,-9),p+Vector2(5.5,0)]),hue)
			j.draw_circle(p+Vector2(0,2),5.9,hue,true,-1.,true)
			j.draw_circle(p+Vector2(-2,3),1.6,PAPER,true,-1.,true)
		2:
			for i in 3:j.draw_circle(p+Vector2(4.5*(i-1),-1.-3.5*(i%2)),3.25,hue,true,-1.,true)
			j.draw_colored_polygon(PackedVector2Array([p+Vector2(-8,1),p+Vector2(8,1),p+Vector2(5,7),p+Vector2(-5,7)]),PAPER)

func _flag(j:CanvasItem,p:Vector2):
	var a=p+Vector2(0,-22)
	var cloth=PackedVector2Array([a,a+Vector2(16,0),a+Vector2(12,5.5),a+Vector2(16,11),a+Vector2(0,11)])
	j.draw_circle(p,5.5,INK,true,-1.,true)
	j.draw_line(p,a,INK,5.6,true)
	j.draw_polyline(cloth,INK,4.5,true)
	j.draw_colored_polygon(cloth,GOLD)
	j.draw_line(p,a,PAPER,2.3,true)
	j.draw_circle(p,2.5,GOLD,true,-1.,true)
