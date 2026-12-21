extends Node3D
## One indexed mesh, including the filling, toasted seeds and chopped garnish.
const CRUST = preload("res://skillet_cake.gdshader")
const R := .273
# Filling, diced pieces, flecks, garnish and shape.
const FLAVOURS := {
	"pumpkin":["e87717","ffb218","ffdc61","799632","pepita"],
	"carrot":["c44a1c","ff731c","ffad32","6caa35","julienne"],
	"herb":["426324","70ab36","b5d656","3a862e","greens"],
	"berry":["94163a","e42d42","ff6573","d7284c","fruit"],
	"tomato":["c32514","ea3e19","ff8933","4d9b37","greens"],
	"orange":["e86a13","ff8c18","ffcc42","ff9c1c","fruit"],
	"jam":["a6370d","f6760d","ffac23","ef6008","fruit"],
	"bread":["a05824","da8d41","ffdf8e","be8645","crumb"],
	"fish":["de8860","ffba8c","fff3cc","699c36","flake"],
	"soup":["b56737","ff9946","ffdda8","739033","flake"]
}
const NAMES := {"金瓜":"pumpkin","胡萝卜":"carrot","草莓":"berry","香草":"herb","番茄":"tomato","甜橘":"orange","橘子酱":"jam","热面包":"bread","鲜鱼":"fish","鱼汤":"soup"}

static var _flour:Texture2D
var _surface := ShaderMaterial.new()
var _model := MeshInstance3D.new()
var _random := RandomNumberGenerator.new()
var _fold := FastNoiseLite.new()
var _steps:int
var _sides:int
var _tool:SurfaceTool
var _count:int
var _shade:Image

func build(item:String, lite:bool) -> void:
	if not _model.get_parent():
		add_child(_model)
	item = NAMES.get(item,item)
	var filling:Array = FLAVOURS.get(item,FLAVOURS.pumpkin)
	_random.seed = item.hash()
	_fold.seed = _random.randi_range(5,99999)
	_fold.frequency = 3.9
	_fold.fractal_octaves = 2
	_fold.fractal_gain = .35
	if not _flour:
		var f := FastNoiseLite.new()
		f.frequency = .048
		f.fractal_octaves = 4
		f.fractal_gain = .58
		var im := f.get_image(256,256)
		im.generate_mipmaps()
		_flour = ImageTexture.create_from_image(im)
	_surface.shader = CRUST
	_surface.set_shader_parameter("flour",_flour)
	_surface.set_shader_parameter("offset",Vector2(_random.randf(),_random.randf())*.12)
	_surface.set_shader_parameter("syrup",Color(filling[1]))
	toast(0,0)
	bite(0)
	_sides = 60 if lite else 112
	_steps = 12 if lite else 23
	_tool = SurfaceTool.new()
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_count = 0
	_skin(1)
	_skin(-1)
	_middle(filling)
	_shade = Image.create(256,256,false,Image.FORMAT_RG8)
	_decoration(filling,1)
	_decoration(filling,-1)
	_shade.generate_mipmaps()
	_surface.set_shader_parameter("crumbs",ImageTexture.create_from_image(_shade))
	_shade = null
	_tool.generate_normals()
	_model.mesh = _tool.commit()
	_model.material_override = _surface
	_tool = null

func toast(top:float,bottom:float) -> void:
	_surface.set_shader_parameter("heat",Vector2(top,bottom))

func bite(amount:float) -> void:
	_surface.set_shader_parameter("bite_size",clampf(amount,0,1))

func _rand(lo:float,hi:float) -> float:
	return _random.randf_range(lo,hi)

func _rim(a:float) -> float:
	return 1.+.012*sin(3.*a)+.009*cos(5.*a+.8)+.006*sin(13.*a-.6)+.003*cos(24.*a)

func _height(q:Vector2,side:int) -> float:
	var n := _fold.get_noise_2d(q.x+side*2.,q.y)
	var fine := _fold.get_noise_2d(q.y*1.94,q.x*1.94+side*6.)
	var r := q.length_squared()
	return .055-.004*r-.006*r*r*r+.007*n+.006*smoothstep(.16,.78,n)+.003*fine

# UV.x is the material group, UV.y the side. UV2 stores contact and lift.
func _vert(v:Vector3,col:Color,kind:float,side:int,contact:float,lift:float) -> void:
	_tool.set_color(col)
	_tool.set_uv(Vector2(kind,.5+side*.5))
	_tool.set_uv2(Vector2(contact,lift))
	_tool.add_vertex(v)
	_count += 1

func _tri(a:int,b:int,c:int,flip:bool) -> void:
	_tool.add_index(a)
	_tool.add_index(c if flip else b)
	_tool.add_index(b if flip else c)

func _connect(first:int,n:int,flip:bool,fan:=false) -> void:
	for i in n:
		var a := first+i
		var b := first+(i+1)%n
		if fan:
			_tri(first-1,a,b,flip)
		else:
			_tri(a-n,a,b,flip)
			_tri(a-n,b,b-n,flip)

func _skin(side:int) -> void:
	var h := _height(Vector2.ZERO,side)
	_vert(Vector3(0,h*side,0),Color.WHITE,0,side,1.,h-.040)
	# Rolled edge curling back under the dough.
	var lip := [Vector3(.958,.042,.83),Vector3(.982,.036,.53),Vector3(.998,.027,.17),
		Vector3(.995,.018,.08),Vector3(.975,.012,.04),Vector3(.914,.010,0.)]
	for ring in range(1,_steps+lip.size()+1):
		var start := _count
		var outside := ring>_steps
		var profile:Vector3 = lip[ring-_steps-1] if outside else Vector3(.927*ring/_steps,0,1.)
		for i in _sides:
			var a := TAU*i/_sides
			var q := Vector2.from_angle(a)*profile.x
			var p := q*R*_rim(a)
			var y := _height(q,side)
			var lift := y-.040
			if outside:
				y = profile.y+.002*sin(7*a+side)+.001*cos(15*a+side)+.0019*sin(26*a+profile.z*1.1)
				lift = .004*profile.z
			_vert(Vector3(p.x,side*y,p.y),Color.WHITE,0,side,profile.z,lift)
		_connect(start,_sides,side<0,ring==1)

func _middle(f:Array) -> void:
	for k in 5:
		var start := _count
		for i in _sides:
			var a := TAU*i/_sides
			var r := (.97-.01*(k-2)*(k-2)) * _rim(a)+.009*sin(17*a+k*.6)+.006*cos(12*a)
			var p := Vector2.from_angle(a)*r*R
			var col := Color(f[0]).lerp(Color(f[1]),_rand(.04,.52))
			_vert(Vector3(p.x,(2-k)*.009,p.y),col,1,0,0.,0.)
		if k>0:
			_connect(start,_sides,false)
	var n := 44 if _steps<20 else 72
	for i in n:
		var a := TAU*(i+_rand(-.23,.23))/n
		var p := Vector2.from_angle(a)*R*_rim(a)*_rand(.952,.977)
		var c := Color(f[_random.randi_range(1,3) if i%3 else 1])
		var size := Vector3(_rand(.009,.019),_rand(.005,.011),_rand(.006,.012))
		_piece(Vector3(p.x,_rand(-.007,.007),p.y),size,PI*.5-a,c,0,0.,f[4]!="fruit" and i%3==0)

func _decoration(f:Array,side:int) -> void:
	var n := 25 if _steps<20 else 45
	for i in n:
		var a := i*2.39996+_rand(-.32,.32)
		var r := sqrt(_rand(.005,.76))
		var size := Vector3(.008,.0024,.0039)
		var c := Color("ffe19a") if i%5 else Color("513329")
		var diced := false
		if i<n*.35:
			c = Color(f[3])
			r *= .81
			match f[4]:
				"pepita":
					size = Vector3(.016,.0036,.0078)
					c = c.lerp(Color("bbcd59"),_rand(0,.72))
				"julienne":
					diced = true
					size = Vector3(.019,.004,.0055)
					if i%2:
						c = Color("ff5c13")
					else:
						size.x = .008
				"greens":
					diced = true
					size = Vector3(.012,.003,.006)
					c = c.lerp(Color("b6d43d"),_rand(0,.63))
				"fruit","crumb":
					diced = true
					size = Vector3(.009,.004,.006)
				"flake":
					diced = true
					size = Vector3(.011,.003,.004)
					if i%2:
						c = Color(f[2])
		var q := Vector2.from_angle(a)*r
		var p := q*R*_rim(a)
		var h := _height(q,side)
		_piece(Vector3(p.x,h*side,p.y),size*_rand(.76,1.26),_rand(0,PI),c,side,h-.04,diced)

# Bake both faces’ contact shadows once. The shadows follow the mesh as it rises.
func _shadow(pos:Vector3,size:Vector3,yaw:float,side:int) -> void:
	var p := Vector2(pos.x,pos.z)*(128./R)+Vector2(128.5,128.5)
	var span := ceili(size.x*128./R)+2
	var axis := Vector2.from_angle(-yaw)
	var scale := Vector2(size.x,size.z)*(128./R)+Vector2.ONE*.86
	for y in range(int(p.y)-span,int(p.y)+span+1):
		for x in range(int(p.x)-span,int(p.x)+span+1):
			var delta := Vector2(x,y)-p
			var d := (Vector2(delta.dot(axis),delta.cross(axis))/scale).length_squared()
			if d<1.9 and x>=0 and x<256 and y>=0 and y<256:
				var col := _shade.get_pixel(x,y)
				var opacity := 1.-smoothstep(.06,1.9,d)
				if side==1:
					col.r = maxf(opacity,col.r)
				else:
					col.g = maxf(opacity,col.g)
				_shade.set_pixel(x,y,col)

# A beveled cut for diced fillings, a tapered hull for sesame and pepitas.
func _piece(pos:Vector3,size:Vector3,yaw:float,c:Color,side:int,lift:float,diced:bool) -> void:
	if side!=0:
		_shadow(pos,size,yaw,side)
	var n := 4 if diced else 6
	var rot := Basis(Vector3.UP,yaw)*Basis(Vector3.FORWARD,_rand(-.29,.29) if side==0 else _rand(-.105,.105))
	var start := _count
	for k in 2:
		for j in n:
			var a := TAU*(j+.5)/n
			var v := Vector3(cos(a),(.53-k*1.06),sin(a))
			if diced:
				v.x *= 1.38
				v.z *= 1.38
			else:
				v.z *= 1.-.29*v.x
				v.x *= .93
			var tint := c.darkened(.16) if (k==1 and side==1) or (k==0 and side==-1) else c
			_vert(pos+rot*(v*size),tint,2,side,0.,lift)
	_connect(start+n,n,false)
	for k in 2:
		var ring := start+k*n
		var center := _count
		_vert(pos+rot*Vector3(0,(1.-2*k)*size.y,0),c.lightened(.09),2,side,0.,lift)
		for j in n:
			_tri(center,ring+j,ring+(j+1)%n,k==1)
