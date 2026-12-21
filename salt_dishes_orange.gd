extends Control

# A clipped orange twig, a fallen blossom and two fruits from another tree.
const GOLD=Color("f6c363")

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(1280,800)

# Bake the stippled fruit and petals into a few vertex-coloured meshes.
# Drawing each dot as a separate canvas command was costly on mobile GPUs.
var _pts=PackedVector2Array()
var _cols=PackedColorArray()
var _idx=PackedInt32Array()
var _cache=[]
var _batch=0

func _oval(x,y,w,h,tilt,tint):
	if _batch<_cache.size():return
	var n=32 if w>19. else (12 if w>3. else 5)
	var base=_pts.size()
	var mid=Vector2(x,y)
	var sx=Vector2.from_angle(tilt)
	var sy=Vector2(-sx.y,sx.x)
	_pts.append(mid)
	_cols.append(tint)
	for j in n:
		var v=Vector2.from_angle(TAU*j/n)
		_pts.append(mid+sx*v.x*w+sy*v.y*h)
		_cols.append(tint)
		_idx.append(base)
		_idx.append(base+1+j)
		_idx.append(base+1+(j+1)%n)

func _dot(p,r,c):
	_oval(p.x,p.y,r,r,0.,c)

func _flush():
	if _batch>=_cache.size():
		var mesh=ArrayMesh.new()
		if _idx.size()>0:
			var arrays=[]
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX]=_pts
			arrays[Mesh.ARRAY_COLOR]=_cols
			arrays[Mesh.ARRAY_INDEX]=_idx
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			_pts.clear()
			_cols.clear()
			_idx.clear()
		_cache.append(mesh)
	var cached=_cache[_batch]
	if cached.get_surface_count():draw_mesh(cached,null)
	_batch+=1

func _blossom(p,s):
	_oval(p.x+5,p.y+8,23*s,15*s,.3,Color("37131544"))
	for i in 5:
		var a=i*TAU*.2+.03*p.x
		var at=p+Vector2.from_angle(a)*11.*s
		_oval(at.x,at.y,13*s,8*s,a,Color("efdab1"))
		_oval(at.x-1,at.y-2,12*s,7*s,a+.08,Color("fff4cf"))
	_dot(p,s*6.,GOLD)
	for i in 10:
		var at=p+Vector2.from_angle(i*TAU*.1)*8.*s
		draw_line(p,at,Color("eba040"),s)
		_dot(at,2.*s,Color("fff596"))

func _leaf(base,angle,length_,s,shade,lite):
	_flush()
	var top=PackedVector2Array()
	var bottom=PackedVector2Array()
	var mid=PackedVector2Array()
	for i in 25:
		var u=i/24.
		var amount=sin(u*PI)
		var x=u*length_
		var h=-.098*amount*length_
		top.append(Vector2(x,h-s*amount*(.965+.09*cos(31.*u))))
		bottom.append(Vector2(x,h+s*amount*1.19))
		mid.append(Vector2(x,h))
	draw_set_transform(base+Vector2(11,22),angle-.045)
	var backwards=bottom.duplicate()
	backwards.reverse()
	draw_colored_polygon(top+backwards,Color("31131436"))
	draw_set_transform(base,angle)
	var inner=mid.duplicate()
	inner.reverse()
	inner.remove_at(0)
	inner.remove_at(inner.size()-1)
	draw_colored_polygon(top+inner,lite)
	draw_colored_polygon(bottom+inner,shade)
	draw_polyline(mid,lite.lightened(.15),1.77,true)
	for i in [5,9,13,17]:
		draw_line(mid[i],top[i+5],Color("cfe57355"),1.72,true)
		draw_line(mid[i],bottom[i+4],Color("afce7038"),1.31,true)
	draw_set_transform(Vector2.ZERO)

func _fruit(x,y,r):
	var rng=RandomNumberGenerator.new()
	rng.seed=int(x*3.)
	for i in 7:
		_oval(x+16,y+r*.37,r*(1.22-i*.03),r*(1.-i*.023),.21,Color("4d200f13"))
	_oval(x+9,y+.21*r,r,r*.94,.21,Color("4d200f6d"))
	for i in 32:
		var s=i/32.
		var tint=Color("b8400f").lerp(Color("f8850f"),smoothstep(0.,.32,s))
		tint=tint.lerp(Color("ffd148"),smoothstep(.17,.96,s))
		_oval(x-.287*s*r,y-.314*s*r,r*(1.-s),r*(.96-.93*s),.22,tint)
	for i in 180:
		var a=rng.randf_range(0.,TAU)
		var p=Vector2(x,y)+Vector2.from_angle(a)*sqrt(rng.randf())*r*.926
		_dot(p,rng.randf_range(.28,1.52),Color("ffe78a66") if i%2 else Color("af472027"))
	_oval(x-r*.48,y-r*.462,r*.185,r*.049,-.65,Color("fff8bbad"))
	_oval(x-r*.43,y-r*.331,r*.097,r*.032,-.65,Color("fff8bb87"))
	var base=Vector2(x+.16*r,y-.41*r)
	_oval(base.x,base.y,r*.17,r*.116,.27,Color("a94d16b4"))
	for i in 5:
		var a=i*TAU/5.
		var p=base+Vector2.from_angle(a)*.09*r
		_oval(p.x,p.y,r*.117,r*.045,a,Color("668128"))
	_dot(base,5.,Color("805119"))

func _draw():
	_batch=0
	var dark=Color("245b39")
	var green=Color("5e922e")
	var sun=Color("b5c938")
	_leaf(Vector2(-58,83),.77,210.,39.,dark,green)
	_leaf(Vector2(-14,83),.21,222.,41.,green,sun)
	draw_line(Vector2(-32,38),Vector2(142,143),Color("5c361c"),10.,true)
	_leaf(Vector2(54,91),1.44,181.,32.,Color("266049"),Color("519449"))
	_fruit(63,123,63)
	_leaf(Vector2(132,136),.74,124.,24.,dark,green)
	_blossom(Vector2(125,153),1.08)
	_blossom(Vector2(88,258),.72)
	_leaf(Vector2(1313,474),-2.257,202.,43.,dark,green)
	_leaf(Vector2(1277,481),-1.82,180.,31.,green,sun)
	_fruit(1241,541,67)
	_fruit(1179,602,49)
	_leaf(Vector2(1263,477),-2.84,131.,29.,dark,green)
	_leaf(Vector2(1202,575),-3.22,117.,23.,dark,Color("86a43c"))
	_blossom(Vector2(1198,547),.87)
	_blossom(Vector2(747,89),.72)
	_oval(700,109,13.,6.,.63,Color("ffebbb"))
	_oval(773,69,10.,6.,-1.1,Color("ffefc5"))
	_oval(227,559,14.,6.,.35,Color("ffeebb"))
	_oval(774,240,11.,6.,-.35,Color("fff5cf"))
	_oval(821,585,12.,6.,.91,Color("fff3cc"))
	_oval(60,560,13.,6.,-.93,Color("f6e4c8"))
	_flush()
