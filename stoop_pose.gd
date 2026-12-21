extends RefCounted
# A visitor keeps their street rig and footwork. Arm zero is also used by
# the parasol, whose grip is applied after this layer on wet days.
const Shapes=preload("res://cave_shapes.gd")
const Food=preload("res://stoop_food.gd")
const BASKET=["107674","ab382c","8e386d","bb5a20","245885","5e835e","64832e","4681a8","af3036","e66d20","244671","825240"]
var actor
var skin
var dressed
var empty_hand
var purse:Node3D
var basket:Node3D
var food=""
var bones=[]
var street=[]
var playing=[]
var last_phase=""
var beat_no=-1
var beat_start=-2.
var swing=0.
var sway=0.
var material

func _start(a):
	actor=a
	bones=[a.chest,a.head]+a.arms[0]+a.arms[1]
	street.resize(8)
	playing.resize(8)
	for k in 8:playing[k]=a.rig.get_bone_pose_rotation(bones[k])
	skin=a.rig.get_node_or_null(^"Neighbour")

func clear():
	if is_instance_valid(skin) and dressed and skin.mesh==empty_hand:
		skin.mesh=dressed
	if is_instance_valid(actor) and is_instance_valid(actor.rig) and not actor.chatting:
		var rig=actor.rig
		if rig.get_bone_pose_rotation(actor.head).is_equal_approx(playing[1]):
			actor._expression(1.,0.,0.,.072)
		for k in bones.size():
			if rig.get_bone_pose_rotation(bones[k]).is_equal_approx(playing[k]):
				rig.set_bone_pose_rotation(bones[k],street[k])
	for prop in [basket,purse]:
		if is_instance_valid(prop):
			prop.hide()
			prop.queue_free()
	actor=null
	skin=null
	dressed=null
	empty_hand=null
	basket=null
	purse=null
	food=""
	beat_start=-2.
	beat_no=-1
	swing=0.
	sway=0.
	last_phase=""

# The work tool is the final, rigid wrist-bound part appended after the
# hat by residents_actor._gear. Keep the original hand, the Skin and all
# the bones. Change only the visible triangle list for this transaction.
func _put_away():
	if not is_instance_valid(skin) or dressed:return
	var m=skin.mesh
	if not m or m.get_surface_count()!=1:return
	var a=m.surface_get_arrays(0)
	var links=a[Mesh.ARRAY_BONES]
	var ids=a[Mesh.ARRAY_INDEX]
	if not links or not ids:return
	var end=links.size()/4
	var cut=end
	while cut>0 and links[4*(cut-1)]==actor.hand:cut-=1
	if cut==end or cut==0:return
	var keep=ids.size()
	while keep>2 and ids[keep-1]>=cut and ids[keep-2]>=cut and ids[keep-3]>=cut:keep-=3
	if keep==0 or keep==ids.size():return
	a[Mesh.ARRAY_INDEX]=ids.slice(0,keep)
	empty_hand=ArrayMesh.new()
	empty_hand.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	empty_hand.surface_set_material(0,m.surface_get_material(0))
	dressed=m
	skin.mesh=empty_hand

func _paint():
	if material==null:
		material=StandardMaterial3D.new()
		material.vertex_color_use_as_albedo=true
		material.vertex_color_is_srgb=true
		material.roughness=.63
	return material

func _weave(item,lite):
	basket=Node3D.new()
	basket.name="WillowBasket"
	actor.add_child(basket)
	var f=Shapes.new(lite)
	var n=10 if lite else 14
	var cloth=BASKET[actor.index]
	# An oval willow basket, contrasting woven stripe and a cotton bow.
	f.tube(Vector3(0,-.376,0),Vector3(0,-.352,0),.151,"9b4822",1.04,n)
	for j in n:
		var a=TAU*j/n
		var b=TAU*(j+1)/n
		var p=Vector3(.175*sin(a),0,.192*cos(a))
		var q=Vector3(.175*sin(b),0,.192*cos(b))
		var top=Vector3.DOWN*.236
		var bottom=Vector3.DOWN*.366
		f.plane(p*.80+bottom,q*.80+bottom,q+top,p+top,Color("e6a345" if j%2 else "eaaf61"))
		f.plane(p+top,q+top,q*.8+bottom,p*.8+bottom,Color("bc742c"))
		f.tube(p*.812+bottom,p+top,.011,"fcd184",1.,5)
		f.tube(p*.91+Vector3.DOWN*.292,q*.91+Vector3.DOWN*.292,.016,cloth,1.,5)
		f.tube(p+top,q+top,.014,"934421",1.,6)
		if not lite:
			f.tube(p*.865+Vector3.DOWN*.334,q*.865+Vector3.DOWN*.334,.009,"b96c31",1.,5)
			f.tube(p*.983+Vector3.DOWN*.253,q*.983+Vector3.DOWN*.253,.008,"ffdd80",1.,5)
	var prev=Vector3(0,-.247,-.19)
	for j in 10:
		var u=PI*(j+1)/10.
		var next=Vector3(0,-.247+.247*sin(u),-.19*cos(u))
		f.tube(prev,next,.016,"713621",1.,6)
		prev=next
	for side in [-1.,1.]:
		f.pod(Vector3(.044*side,-.245,.21),Vector3(.054,.032,.016),cloth,Vector3(0,0,.34*side),8)
		f.beam(Vector3(0,-.237,.209),Vector3(.052*side,-.319,.199),.031,.013,cloth)
	f.pod(Vector3(0,-.248,.228),Vector3.ONE*.026,"ffe487",Vector3.ZERO,7)
	f.bake(basket,_paint(),false)
	var goods=Food.new()
	basket.add_child(goods)
	goods.position=Vector3(0,-.32,0)
	goods.scale=Vector3.ONE*.59
	goods.build(item,lite)
	food=item

func _pose(k,x,y,z,weight):
	var rig=actor.rig
	var base=rig.get_bone_pose_rotation(bones[k])
	# A zero-time sync may repeat the previous pose.
	if not base.is_equal_approx(playing[k]) or street[k]==null:street[k]=base
	playing[k]=playing[k].slerp(Quaternion.from_euler(Vector3(x,y,z)),weight)
	rig.set_bone_pose_rotation(bones[k],playing[k])

func _props(phase,t,dt,item,lite):
	var paying=phase=="pay"
	var holding=phase=="carry"
	var show_purse=paying and t>=.07 and t<1.059
	var show_basket=(holding or (paying and t>1.053)) and not item.is_empty()
	if is_instance_valid(purse):purse.visible=show_purse
	if is_instance_valid(basket):basket.visible=show_basket
	if not paying and not holding:
		if dressed and is_instance_valid(skin) and skin.mesh==empty_hand:skin.mesh=dressed
		return
	if not dressed:_put_away()
	elif is_instance_valid(skin) and skin.mesh==dressed:skin.mesh=empty_hand
	if not show_purse and not show_basket:return
	var hand=actor.rig.get_bone_global_pose(actor.hand)
	if show_purse:
		if not is_instance_valid(purse):
			purse=Food.new()
			purse.name="CoinPurse"
			actor.add_child(purse)
			purse.build("purse",lite)
		var u=smoothstep(.07,.236,t)*(1.-smoothstep(.886,1.059,t))
		var tip=smoothstep(.331,.576,t)*(1.-smoothstep(.719,.956,t))
		purse.rotation=Vector3(.072+.668*tip,.47,.097-.301*tip)
		purse.scale=Vector3.ONE*maxf(.001,.615*u)
		purse.position=hand*Vector3(.015,-.026,.127)-purse.basis*Vector3.UP*.343
	if show_basket:
		if food!=item or not is_instance_valid(basket):
			if is_instance_valid(basket):
				basket.hide()
				basket.queue_free()
			_weave(item,lite)
		var reach=1.-smoothstep(1.055,1.37,t) if paying else 0.
		var target=.043*sin(2.*actor.idle)+.16*sin(actor.stride-.65)*actor.gait
		# Counter the shoulder swing, keeping the groceries upright.
		swing=lerpf(swing,target,1.-exp(-dt*11.))
		basket.position=hand*Vector3(-.006,.003,.059)+Vector3(0,.174,.23)*reach
		basket.rotation=Vector3(.04+swing,.12+.055*cos(actor.idle*3.),.043+.026*sin(actor.stride))
		basket.scale=Vector3.ONE*maxf(.001,1.-reach*reach)

func step(n,phase:String,t:float,dt:float,item:String,beat:int,lite:bool):
	if not is_instance_valid(n.actor) or not is_instance_valid(n.actor.rig) or n.actor.chatting or phase not in ["listen","look","pay","carry","skip"]:
		clear()
		return
	if actor!=n.actor:
		clear()
		_start(n.actor)
	var d=clampf(dt,0.,.1)
	var ease=1.-exp(-d*17.)
	var a=actor
	var id=a.index
	var breath=sin(a.idle*2.44+id*1.37)
	var slow=sin(a.idle*1.92+id)
	var look=0.
	var tilt=.0
	var bend=.04
	var nod=-.17
	var wink=1.
	var joy=.22
	var lips=.037
	var think=0.
	var point=.0
	var reach=.0
	var lift=.0
	var wave=.0
	var side=.0
	var hold=.0
	var shake=.0
	var glance=0.
	if last_phase!=phase:
		beat_no=-1
		beat_start=-2.
		last_phase=phase
	match phase:
		"listen":
			if beat!=beat_no:
				beat_no=beat
				if beat>=0:beat_start=t
			var dtap=t-beat_start
			var accent=sin(PI*clampf(dtap/.28,0.,1.))
			var emph=1.18 if beat%4==0 else .82
			var dance=(1.22 if id in [3,6,9] else .83)*emph
			sway=lerpf(sway,1. if beat%2==0 else -1.,1.-exp(-d*6.2))
			tilt=.068*sway*dance
			nod=-.24+.128*accent*dance
			look=.084*slow
			joy=.56+.42*accent
			wink=1.-.87*smoothstep(.38,.61,t)*(1.-smoothstep(1.26,1.58,t))
			point=.22+.55*accent*dance
			shake=.13*sway
			lips=.11+.21*accent
		"look":
			var scan=t+.053*(id%3)
			look=.32-.28*smoothstep(.34,.78,scan)-.34*smoothstep(1.,1.44,scan)+.3*smoothstep(1.81,2.24,scan)
			var choose=smoothstep(.5,1.08,t)*(1.-smoothstep(1.62,2.26,t))
			bend=.135+.057*choose
			tilt=.059*slow
			nod=.077+.08*choose
			think=.58+.22*choose
			point=.76*choose
			shake=.12*choose
			glance=-.012
		"pay":
			reach=smoothstep(.088,.43,t)*(1.-smoothstep(.79,1.07,t))
			lift=smoothstep(1.055,1.33,t)*(1.-smoothstep(1.34,1.58,t))
			hold=smoothstep(1.05,1.58,t)
			side=-.12*reach
			bend=.089+.085*lift
			nod=.022-.18*reach+.112*lift
			joy=.66
			lips=.105+.29*reach
		"carry":
			hold=1.
			var walking=a.gait
			joy=.76
			bend=.085+.03*walking
			side=.096*walking*sin(a.stride)
			shake=.39*walking*sin(a.stride)
			look=.05*slow-.087*side
			tilt=.022*breath
			nod=-.175+.029*sin(a.stride*2.)*walking
			lips=.084
		"skip":
			var softness=smoothstep(.09,.33,t)*(1.-smoothstep(1.44,1.92,t))
			look=.26*sin(t*9.4)*softness
			wave=softness
			shake=.42*sin(t*12.74)*softness
			bend=.051+.09*softness
			tilt=-.066*softness
			nod=-.163+.091*softness
			joy=.43
			think=.35
	var blink=clampf(absf(fmod(a.idle+id*1.751+.6,3.73)-.277)*13.,.055,1.)
	# Leave the street actor's dialogue state untouched.
	var was=[a.joy,a.pondering,a.emphasis]
	a.joy=joy
	a.pondering=think
	a.emphasis=.64
	a._expression(maxf(.049,blink*wink),.032*look,glance,lips)
	a.joy=was[0]
	a.pondering=was[1]
	a.emphasis=was[2]
	_pose(0,bend,.062*look+side,tilt*.48+.015*breath,ease)
	_pose(1,nod+.019*breath,look,tilt,ease)
	var bag=.278 if id in [0,4,6,11] else 0.
	_pose(2,-.32-point*.64+shake-.18*wave,-.084,-.46-.3*point-bag-1.41*wave,ease)
	_pose(3,-.312-.64*point-.15*wave+.051*breath,.07,-.34*wave-shake*wave,ease)
	_pose(4,-.14*point,0.,-.31*wave,ease)
	var shoulder=-.285-.96*reach-.11*hold-.79*lift-.153*a.gait*sin(a.stride)*hold
	var elbow=-.448-.32*reach+.242*hold-.051*breath
	var spread=(.534 if id==11 else .418)+.313*hold-.25*reach-.1*lift
	_pose(5,shoulder,-.33*reach,spread,ease)
	_pose(6,elbow,0.,0.,ease)
	_pose(7,-shoulder-elbow-.1*reach,0.,-spread,ease)
	_props(phase,t,d,item,lite)
