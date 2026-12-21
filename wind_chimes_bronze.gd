extends Node3D

# One mesh per swinging shell. The raised decoration shares its vertex buffer.
var mat:ShaderMaterial
var shells=[]
var clappers=[]
var pos=PackedVector3Array()
var norm=PackedVector3Array()
var colors=PackedColorArray()
var idx=PackedInt32Array()
const GOLD=Color("f6b95b")
const DARK=Color("4c3224")
const SHELL=[Color("30867b"),Color("2d7081"),Color("9e5c3a")]
const CORD=[Color("be4c2d"),Color("479780"),Color("226476")]

func build():
	var cam=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=8.
	cam.position.z=12
	add_child(cam)
	var shader=Shader.new()
	shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 p;
void vertex(){ p=VERTEX; }
void fragment(){
	vec3 n=normalize(NORMAL);
	float k=dot(n,normalize(vec3(-0.7,0.45,0.4)));
	vec3 base=COLOR.rgb;
	float spots=sin(39.*p.x+15.*p.z+sin(p.y*43.))*cos(59.*p.y+sin(76.*p.z))*0.022;
	float l=0.65+0.42*k+0.17*n.y+spots;
	vec3 light=vec3(1.,.83,.56);
	float shine=pow(max(0.,dot(n,normalize(vec3(-.51,.13,1.)))),24.)*.38;
	float edge=pow(1.-abs(n.z),3.)*.87;
	vec3 c=base*l+light*(shine+edge)*(.3+base*.9)+vec3(.02,.04,.06)*max(0.,-k);
	c=clamp(c,vec3(0.),vec3(1.));
	ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
}
"""
	mat=ShaderMaterial.new()
	mat.shader=shader
	for i in 3:
		var shell=Node3D.new()
		shell.position=Vector3((i-1)*3.48,2.53,0)
		shell.scale=Vector3.ONE*[1.05,.975,.917][i]
		add_child(shell)
		shells.append(shell)
		# Crown, shoulder, sound bow and lip
		_turn([[.01,0],[.17,.03],[.21,.22],[.16,.39],[.08,.47]],GOLD)
		_turn([[.12,.26],[.43,.32],[.65,.47],[.78,.66],[.81,.85],[.845,1.45],[.92,1.88],[1.01,2.13],[1.19,2.33],[1.19,2.46],[1.08,2.50],[.01,2.50]],SHELL[i])
		for line in [[.26,.29],[.34,.51],[.55,.735],[.71,.808],[.78,.824],[.95,.841],[1.82,.93],[1.88,.945],[2.12,1.043],[2.34,1.206],[2.44,1.203]]:
			_band(line[0],line[1],.036 if line[0] in [.34,.71,2.34] else .017,GOLD)
		_band(2.40,1.196,.027,DARK)
		for j in 24:
			var a=TAU*j/24.
			var d=Vector3(sin(a),0,cos(a))
			_gem(d*.838+Vector3.DOWN*.865,.032,GOLD)
			_gem(d*.98+Vector3.DOWN*2,.048 if j%2==0 else .026,GOLD)
		for j in 12:
			var a=TAU*j/12.
			var d=Vector3(sin(a),0,cos(a))
			if (absf(d.x)<.42 and d.z>0) or absf(d.z)<.15: continue
			_diamond(d*.854+Vector3.DOWN*1.392,d,.131,.26,GOLD)
			_diamond(d*.938+Vector3.DOWN*1.392,d,.051,.098,DARK)
		# Ringed compass roses, with one, two or three engraved ticks
		for j in 36:
			var a=TAU*j/36.
			_gem(Vector3(.349*cos(a),-1.398+.349*sin(a),.901),.023,GOLD)
		for j in 8:
			var a=TAU*j/8.
			var direction=Vector3(sin(a),cos(a),0)
			var h=.145 if j%2==0 else .092
			_diamond(Vector3(0,-1.398,.924)+direction*h,Vector3.BACK,.054,h,GOLD,direction)
		_gem(Vector3(0,-1.398,.957),.103,Color("fff4bc"))
		_gem(Vector3(0,-1.398,1.027),.072,Color("379783") if i!=1 else Color("bb5738"))
		for j in i+1:
			_gem(Vector3((j-i*.5)*.123,-1.764,.956),.036,GOLD)
		_flush(shell)
		var bob=Node3D.new()
		shell.add_child(bob)
		clappers.append(bob)
		_turn([[.1,2.46],[.122,2.63],[.154,2.68],[.109,2.77],[.035,2.78],[.035,3.09]],GOLD)
		_turn([[.04,2.78],[.086,2.89],[.058,2.98],[.156,3.397],[.053,3.44]],CORD[i])
		_band(2.99,.076,.025,GOLD)
		_band(3.31,.154,.015,GOLD)
		for j in 12:
			var a=TAU*j/12.
			var d=Vector3(sin(a),0,cos(a))
			_diamond(d*.122+Vector3.DOWN*3.24,d,.016,.113,CORD[i].lightened(.25),Vector3.UP-d*.23)
		_flush(bob)

func animate(ages,clock):
	for i in 3:
		var t=ages[i]
		var v=exp(-1.96*t)
		shells[i].rotation.z=sin(1.61*clock+i)*.019+sin(10*t)*v*.216
		shells[i].rotation.y=sin(clock+i)*.033+v*.12*sin(11*t)
		clappers[i].rotation.z=-sin(clock*1.7+i)*.023-v*.27*sin(15*t)

func _band(h,r,s,c):
	_turn([[r-s,h-s],[r,h-s],[r+s*.44,h],[r,h+s],[r-s,h+s]],c)

func _turn(profile,c):
	const N=48
	for k in range(1,profile.size()):
		var u=profile[k-1]
		var v=profile[k]
		var at=pos.size()
		for j in N+1:
			var a=TAU*j/N
			var d=Vector3(sin(a),0,cos(a))
			var n=(d*(v[1]-u[1])+Vector3.UP*(v[0]-u[0])).normalized()
			for q in [u,v]:
				pos.append(d*q[0]+Vector3.DOWN*q[1])
				norm.append(n)
				colors.append(c)
			var b=at+j*2
			if j<N: idx.append_array([b,b+2,b+1,b+1,b+2,b+3])

func _gem(center,r,c):
	var d=Vector3(center.x,0,center.z).normalized()
	_diamond(center,d,r,r,c)

func _diamond(center,d,w,h,c,up=Vector3.UP):
	var right=up.cross(d)
	var at=pos.size()
	for v in [up*h,right*w,-up*h,-right*w,Vector3.ZERO]:
		pos.append(center+v+(d*w*.68 if v==Vector3.ZERO else Vector3.ZERO))
		norm.append((d+v.normalized()*.64).normalized())
		colors.append(c)
	idx.append_array([at,at+1,at+4,at+1,at+2,at+4,at+2,at+3,at+4,at+3,at,at+4])

func _flush(parent):
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pos
	arrays[Mesh.ARRAY_NORMAL]=norm
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_INDEX]=idx
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mi=MeshInstance3D.new()
	mi.mesh=m
	mi.material_override=mat
	parent.add_child(mi)
	pos.clear()
	norm.clear()
	colors.clear()
	idx.clear()
