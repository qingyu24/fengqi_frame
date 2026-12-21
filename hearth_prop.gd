extends "res://cave_shapes.gd"
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const O=Vector3.ZERO

# An open or closed revolved profile, ordered from the base up the outside
# then back down the inner wall. Each pair of rows can have a separate glaze.
func wheel(at,rings,n=28):
	if lite:n=maxi(8,int(n*.74))
	var start=points.size()
	for j in rings.size():
		var row=rings[j]
		var pre=rings[maxi(0,j-1)]
		var next=rings[mini(rings.size()-1,j+1)]
		var gradient=Vector2(next[0]-pre[0],next[1]-pre[1]).normalized()
		var c=Color(row[2])
		for i in n:
			var u=TAU*i/n
			var v=Vector3(sin(u),0.,cos(u))
			_point(at+v*row[0]+Y*row[1],v*gradient.y-Y*gradient.x,c)
			if j:
				var k=start+(j-1)*n+i
				var l=start+(j-1)*n+(i+1)%n
				_tri(k,k+n,l)
				_tri(l,k+n,l+n)

func bead(at,r,y,h,c,n=30):
	var rows=[]
	for j in 7:
		var u=TAU*j/6.
		rows.append([r+cos(u)*h,y+sin(u)*h,c])
	wheel(at,rows,n)

func slab(at,w,d,h,r,c,n=5):
	var a=Color(c)
	var outline=[]
	for j in 4:
		var centre=Vector3((1. if j<2 else -1.)*(w*.5-r),0.,(1. if j==0 or j==3 else -1.)*(d*.5-r))
		for i in n+1:
			var u=(j+i/float(n))*PI*.5
			outline.append(centre+Vector3(sin(u),0.,cos(u))*r)
	for j in outline.size():
		var b=outline[j]
		var q=outline[(j+1)%outline.size()]
		plane(at+b,at+b+Y*h,at+q+Y*h,at+q,a.darkened(.19))
		var index=points.size()
		for off in [O,q,b]:_point(at+off+Y*h,Y,a)
		_tri(index,index+1,index+2)

# Small leaves fold along a pale midrib.
func leaf(root,tip,width,c):
	var axis=tip-root
	var dir=axis.normalized()
	var v=dir.cross(Y if absf(dir.y)<.91 else Z).normalized()
	var lift=v.cross(dir)
	var middle=root+axis*.44+lift*width*.478
	var side=root+axis*.456
	for sign in [-1,1]:
		var edge=side+v*sign*width
		var base=points.size()
		var clr=Color(c).lightened(.084 if sign>0 else 0.)
		var norm=(lift+v*sign*.44).normalized()
		for pt in [root,middle,tip,edge]:
			_point(pt,norm,clr.darkened(.18 if pt==root else 0.))
		if sign>0:
			_tri(base,base+1,base+3)
			_tri(base+1,base+2,base+3)
			_tri(base,base+3,base+1)
			_tri(base+1,base+3,base+2)
		else:
			_tri(base,base+3,base+1)
			_tri(base+1,base+3,base+2)
			_tri(base,base+1,base+3)
			_tri(base+1,base+2,base+3)

func flower(p,s,tint):
	var core=p+Y*.025
	var n=7
	for i in n:
		var a=TAU*i/n
		var dir=Vector3(sin(a),0.,cos(a))
		pod(p+dir*.093*s,Vector3(.055,.032,.086)*s,tint,Vector3(.259,a,0),7)
	pod(core,Vector3(.069,.046,.069)*s,"e9771d",O,8)
	pod(core+Y*.024*s,Vector3(.055,.039,.055)*s,"ffc844",O,8)

func penumbra(at,rx,rz,strength,ny=18):
	var n=12 if lite else ny
	var start=points.size()
	for j in 4:
		var amp=[0.,.51,.77,1.][j]
		var col=Color(0.,0.,0.,[1.,.813,.287,0.][j]*strength)
		for i in n:
			var a=i*TAU/n
			_point(at+amp*(X*sin(a)*rx+Z*cos(a)*rz),Y,col)
			if j:
				var u=start+(j-1)*n+i
				var v=start+(j-1)*n+(i+1)%n
				_tri(u,u+n,v)
				_tri(v,u+n,v+n)

func crumb(at,n,spread,c):
	for i in n:
		var p=at+Vector3(.921*sin(i*1.65),0.,.56*cos(i*3.32))*spread*sqrt((i+1.)/n)
		var r=.004+.008*sin(.32*i*i)*sin(.32*i*i)
		shard(p,r,r*1.283,c,Vector2.ZERO,4)
