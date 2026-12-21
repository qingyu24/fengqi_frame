extends "res://scenery.gd"
# One district of the shared bay. Movement, camera and input belong to the farm.
var game
var zone="B"
var time=0.
var points=[]
var finery=[]
const BANK_JOB=preload("res://bank_work.gd")
var bank_table
func sync_bank():
	if zone=="C" and bank_table==null and BANK_JOB.route_for(game)>=0:bank_table=BANK_JOB.build(self)

var ripple=[]
var props=[]
var flags=[]
const PIER=preload("res://fishing_pier.gd")
const FONT=preload("res://NotoFarm.ttf")
const NAMES={"B":"烤炉街","C":"白鹭林","D":"下湾旧园","E":"钟岬","F":"浮灯渡口","G":"青瓷坡","I":"双潮闸"}
const PICK={"wood":"木材","herb":"香草","clay":"陶泥","orange":"橘子","shell":"贝壳","fiber":"灯芯草","stone":"石料","bread":"热面包"}
var lanterns_ready=false
var high_trees=[]
var public_works=preload("res://public_works.gd").new()
var deeds=preload("res://register_props.gd").new()
var sluice=preload("res://sluice_props.gd").new()
var lowland=preload("res://lowland_props.gd").new()
var south_boat
var boat_charm
var plank_sheet
var repair
var knot
const OAK="!8f512f"
const PINE="!bb7642"
const DARK="!583424"
const BRICK="#b54e2f"
const WARM="*ffaf38"
const STONE="#998a78"
const WHITE="#ffecc5"
const SEA="~55aacc"
const FLOOR=.051

func _ready():
	if not game.story.get("travel") is Dictionary:game.story.travel={}
	compact=game.compact
	mats=game.mats
	meshes=game.meshes
	village_meshes=game.village_meshes
	fixed=group(self)
	_landscape()
	match zone:
		"B":_oven_street()
		"C":_birds()
		"D":_orchard()
		"E":_bell()
		"F":_port()
		"G":_pottery()
		"I":_dam()
	match zone:
		"F":sluice.dock(self)
		"G":sluice.kiln(self)
		"I":sluice.dam(self)
	deeds.make(self)
	public_works.make(self)
	_dressing()
	for li in lights:li.visible=false
	batch(fixed)
	# Flush paving and the soil beneath it receive shadows. Neither needs
	# to cast onto itself in the mobile orthographic shadow map.
	if compact and street_surface:
		for part in fixed.get_children():
			if part.material_override==street_surface or part.multimesh.mesh==street_paver:
				part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for crown in high_trees:batch(crown)
	high_trees.clear()

func batch(root):
	if compact:batch_tinted(root)
	else:super.batch(root)

# A thin slat, crate side, tile or block can be 12 triangles instead of
# 324 when the bevel would be subpixel. Keep rounded edges on the actors.
func box(p,x,y,z,w,h,d,c):
	if compact and fixed!=null and (p==fixed or fixed.is_ancestor_of(p)) and minf(w,minf(h,d))<=.258:
		return shape(p,Vector3(x,y,z),Vector3(w,h,d),c,0)
	return super.box(p,x,y,z,w,h,d,c)

func _spot(title,target,x,z,h=1.6):
	points.append({"title":title,"target":target,"pos":Vector3(x,FLOOR,z),"height":h,"rect":Rect2(),"npc":null,"node":null})
	return points.back()

func _pickup(item,x,z):
	if _claimed(item):return
	var p=_spot(PICK[item],"get:"+item,x,z,.96)
	var a=group(self,Vector3(x,.03,z))
	p.node=a
	match item:
		"wood":
			for j in 3:
				var yy=.132+(.226 if j==2 else 0.)
				var xx=(j-.5)*.271 if j!=2 else .0
				rod(a,Vector3(xx,yy,-.38),Vector3(xx,yy,.37),.265,OAK)
				rod(a,Vector3(xx,yy,.371),Vector3(xx,yy,.385),.199,"f5c689")
		"orange","bread":
			village_part(a,"bowl",Vector3.ZERO,PINE).scale*=1.51
			for j in 5:
				var b=ball(a,.19*sin(j*3.77),.51+.028*j,.17*cos(j*3.77),.311,.283,.309 if item=="orange" else .485,"ff7714" if item=="orange" else "efa13e")
				if item=="orange":leaf_spray(a,b.position+Vector3.UP*.128,.163,"^61902d",2)
		"herb","fiber":
			for i in 3:
				leaf_spray(a,Vector3(0,.134*i,0),.644-.076*i,"%3e953b",7)
				ball(a,.194*cos(i*2.4),.549,.22*sin(i*2.4),.156,.23,.162,"d696ff" if item=="herb" else "ffee92")
		"shell":
			for i in 8:
				var r=i*.221-.77
				ball(a,sin(r)*.327,.175,.224*cos(r),.129,.199,.567,"fff2ce" if i%2==0 else "ffa889").rotation=Vector3(.52,r,0)
			ball(a,0,.336,0,.19,.19,.19,"*f7e3db")
		_:
			for i in 4:
				shape(a,Vector3(sin(i*2.4)*.173,.145+i*.066,cos(i*2.4)*.186),Vector3(.55,.4,.41),STONE if item=="stone" else "#bf6340",-3)
	batch(a)

func _claimed(item):
	return int(game.story.travel.get(zone+":"+item,-1))>=int(game.day)

func use_point(p):
	if p.target=="bank_sort":
		if not game.bay.at_point(p) or bank_table==null:return
		var b=game.book
		b.wipe()
		b.street_chat=BANK_JOB.new()
		b.root.add_child(b.street_chat)
		b.street_chat.start(b,p)
		return
	if p.target=="trace":
		inspect_work(p.work)
		return
	if p.has("resident"):
		game.bay.walk_resident(p.resident)
		return
	var dir=position+p.pos-game.hero.position
	if dir.length()>.05:game.body.rotation.y=atan2(dir.x,dir.z)
	if p.target=="fish":
		game.body.rotation.y=PI if p.spot<2 else 0.
		game.book.open_fishing(p.spot)
		return
	if p.target.begins_with("get:"):
		var item=p.target.substr(4)
		if _claimed(item):return
		var prev=game.story.travel.duplicate(true)
		var backup=game.market_snapshot() if game.has_method("market_snapshot") else null
		var count=1 if item=="bread" else 2
		game.change_item(item,count)
		game.story.travel[zone+":"+item]=int(game.day)
		if not game.save_game():
			if backup!=null:
				game.market_restore(backup)
			else:
				game.change_item(item,-count)
				game.story.travel=prev
			game.say("保存失败，请再试一次")
		else:
			game.say("获得 "+PICK[item]+" × "+str(count)+"   ·   明日可再采")
			game.work_fx(position+p.pos,2)
			points.erase(p)
			p.node.queue_free()
			if game.get("sounds")!=null:game.sounds.play("coin")
	else:
		game.book.on_depart(p.target)

# Neighbours now live in world space and move between districts.
func advance(dt):
	time+=dt
	check_trace-=dt
	if check_trace<=0.:
		check_trace=.45
		sync_works()
	if zone=="B" and game.bay:
		var foot=game.bay.xz(game.hero.position)-game.bay.PLACES.B
		var night=game.clock>=17.85
		var mode=game.bay.loaves.mode
		shops.pose(self,dt,1.-smoothstep(.54,1.92,foot.distance_to(Vector2(-5.99,-2.3))),1.-smoothstep(.54,1.92,foot.distance_to(Vector2(4.45,-2.32))),night)
		bakery.pose(self,dt,mode,1.-smoothstep(.55,1.85,foot.distance_to(Vector2(-1.82,-2.22))),night)
		hook.tick(dt,1.3 if game.day%5==4 else 1.)
	deeds.update(self)
	public_works.sync(self)
	if zone in ["G","I"]:sluice.update(self)
	if zone=="F" and not lanterns_ready:refresh_lanterns()
	if south_boat:south_boat.tick(self)
	if boat_charm:
		boat_charm.rotation.z=.047*sin(time*1.75)
		boat_charm.rotation.x=.041*cos(time*1.33)
	for obj in finery:
		var turn=time*obj[2]+obj[3]
		obj[0].position.y=obj[1]+.104*sin(turn)
		obj[0].rotation.z=sin(turn*.7)*.041
	for j in props:
		match j[0]:
			"wheel":j[1].rotation.z+=dt*.492
			"flame":
				j[1].scale.y=j[2]*(.8+.23*sin(time*11.+j[3])+.106*sin(time*17.3))
			"smoke":
				var u=fmod(time*.28+j[3],1.)
				j[1].position=j[2]+Vector3(1.8*u*u,2.32*u,0)
				j[1].scale=Vector3.ONE*(.11+.49*sin(PI*u))
			"bell":
				j[1].rotation.z=.146*sin(time*1.96)
				if traces.has("copper"):
					traces.copper.transform=j[1].transform*Transform3D(Basis.IDENTITY,Vector3(0,-3.265,0))
			"kite":
				j[1].rotation.z=.285*sin(time*1.98)
				j[1].rotation.y=.146*cos(time*1.33)
			"neck":
				j[1].rotation.x=smoothstep(.58,.979,sin(time*2.4+j[3]))*1.109
	for f in flags:f.rotation.x=.16+.17*sin(time*2.37+f.position.x*1.3)
	for a in ripple:
		a[0].position.y=.076+.079*sin(time*4.+a[1])
		a[0].position.x=a[2]+.114*sin(time*1.7+a[1])

# Grassy margins, river and promontories wrap a mostly open walking surface.
var street_surface:ShaderMaterial
var street_paver:Mesh

func _landscape():
	var boardwalk=zone=="F"
	var waterfront=zone in ["I","F","E","C"]
	if boardwalk:
		box(fixed,0,-.184,.833,16.34,.238,10.33,DARK)
		for j in 40:
			var x=(j-19.5)*.41
			for i in 2:
				box(fixed,x,-.129,-1.81+i*5.19,.403,.314,5.18,[PINE,"!b7723b","!b57b4b","!cf9156"][(j+3*i)%4])
				for z in [-2.33,2.35]:
					village_dot(fixed,x,.036,-1.81+i*5.19+z,.046,.024,.046,DARK)
		for side in [-1,1]:
			for j in 6:
				if j not in [2,3]:_pier_post(side*7.95,j*1.88-4.19)
		for j in 10:_pier_post(j*1.732-7.82,5.73)
	else:
		var ground=shape(fixed,Vector3(0,-.472,.945 if waterfront else -1.125),Vector3(16.7,.94,8.19 if waterfront else 12.75),STONE,0)
		# The country is built before any district, including on a reload.
		street_surface=game.mats["bay_meadow"]
		ground.material_override=street_surface
		var bend={"C":.679,"D":-.69,"E":.314,"G":-.29,"B":0.,"I":.482}.get(zone,0.)
		for i in 32:
			var x=.5*i-7.75
			for d in (3 if zone=="B" else 2):
				var paver=shape(fixed,Vector3(x+randf_range(-.065,.064),-.029,.31+bend*sin(x*.636)+.471*(d-1)+.124*sin(x*2.)+randf_range(-.063,.059)),Vector3(.586,.096,.566),["#d1aa7d","#dcbb91","#bea57f"][randi()%3],7,.945)
				street_paver=paver.mesh
				paver.rotation.y=randf_range(-.2,.2)
			if waterfront and (zone=="I" or absf(x)>1.4) and not (zone=="I" and absf(x-2.75)<1.34):
				box(fixed,x,-.27,5.123,.485,.667,.49,STONE if i%3 else "#bda48a")
		for j in 82:
			var x=randf_range(-7.78,7.78)
			var z=randf_range(-2.91,4.83)
			if absf(z-.35)<.93 or absf(x)<1.04:continue
			var r=randf_range(.071,.214)
			village_dot(fixed,x,.003,z,r,.033,r*.89,"#bc9255" if zone=="B" else "#a6be55")
			if j%4==1:leaf_spray(fixed,Vector3(x,.01,z),.217,"%538d38",3)
		for s in [-1,1]:
			for j in 17:
				var x=s*(7.54+randf_range(0,.41))
				var z=randf_range(-3.1,5.)
				if absf(z)<1.46:continue
				leaf_spray(fixed,Vector3(x,.113,z),.59,"^377548",6)
				if j%2:garden(x,z,["ffe0ca","ff7941","fff3c3"][j%3],1.27)
			for j in 8:
				var x=s*randf_range(1.,7.63)
				if zone=="I" and absf(x-2.75)<1.62:continue
				for k in 3:garden(x+randf_range(-.19,.19),4.926+randf_range(-.19,.2),["fff1b1","ffaf35","fff7e3","eb664b"][j%4],randf_range(.68,1.19))
				leaf_spray(fixed,Vector3(x,.03,4.932),.44,"^438434",6)
		for s in [-1,1]:
			if not waterfront:
				tree(s*7.42,-5.91,1.03)
				_screen_group(fixed.get_child(-1))
				tree(s*7.73,4.65,.78)
				_screen_group(fixed.get_child(-1))
			else:
				for j in 16:
					var at=j*.517-2.939
					if absf(at)>1.42:shape(fixed,Vector3(s*8.191,-.161,at),Vector3(.49,.694,.686),STONE,-3)
		if zone in ["B","D","G"]:
			for side in [-1,1]:fence(side*4.06-2.36,5.41,4)
	if not waterfront:
		var bands={}
		for i in 12:
			var x=(i-5.5)*1.34
			box(fixed,x,.271,-7.124,1.307,.84,.75,STONE)
			if i%2:
				tree(x,-6.79,.83)
				var row=int(i/4)
				if not bands.has(row):
					var cover=group(self,Vector3(x+1.34,0,-6.79))
					bands[row]=cover
					cover.add_to_group("shore_cover")
					high_trees.append(cover)
				var crown=fixed.get_child(-1)
				crown.reparent(bands[row],false)
				crown.position-=bands[row].position
	if zone in ["F","I","C"]:
		for j in 39:
			var x=randf_range(-11.,11.)
			var z=randf_range(-8.,-4.403) if j%2 else randf_range(5.999,9.857)
			shape(fixed,Vector3(x,-.272,z),Vector3(.621,.018,.049),"95e5cf",-3)

func _pier_post(x,z):
	tube(fixed,x,-.076,z,.287,1.311,OAK)
	tube(fixed,x,.596,z,.265,.036,"#ca9057")
	for i in 3:tube(fixed,x,.231+.073*i,z,.324,.068,"dcb16c")

func _lantern(parent,x,y,z):
	var a=group(parent,Vector3(x,y,z))
	ball(a,0,0,0,.415,.547,.419,"*fc6a18")
	for s in [-1,1]:
		tube(a,0,s*.245,0,.242,.057,DARK)
		tube(a,0,s*.131,0,.371,.022,"ffc552")
	tube(a,0,.355,0,.028,.211,DARK)
	tube(a,0,-.377,0,.065,.211,"ea3226",.26)

func _garland(x,z,end,z2,y):
	var n=ceili(absf(end-x)*2.)
	var last=Vector3(x,y,z)
	for i in n:
		var u=float(i+1)/n
		var at=Vector3(lerpf(x,end,u),y-.51*sin(PI*u),lerpf(z,z2,u))
		rod(fixed,last,at,.029,DARK)
		if i%2==0:
			var flag=group(self,(at+last)*.5)
			shape(flag,Vector3(0,-.222,0),Vector3(.367,.453,.051),["e9532f","fdb536","357c73","fff0c4"][(i/2)%4],4,1.).rotation.z=PI
			flags.append(flag)
		last=at

func _roof(a,w,d,y,tint):
	# Each curved canopy uses a swept, tiled skirt with lifted corners.
	var key="roof"+str(w)+"_"+str(d)
	if not village_meshes.has(key):
		var rows=[]
		for row in 7:
			var k=row/6.
			var slices=[]
			for j in 25:
				var f=(j/24.-.5)*2.
				var h=.81*pow(k,2)+.237*pow(absf(f),4)*(1.-k)
				slices.append(Vector3(w*f*.5,h,d*.5*(1.-k)))
			rows.append(slices)
		village_surface(key,rows)
	for s in [-1,1]:
		var wing=group(a,Vector3(0,y,0))
		if s<0:wing.rotation.y=PI
		village_part(wing,key,Vector3.ZERO,tint)
		for j in 17:
			var x=w*(j/16.-.5)
			var h=.237*pow(absf(x*2./w),4.)
			var last=Vector3(x,h,d*.5)
			for k in 3:
				var f=(k+1)/3.
				var end=Vector3(x,.81*f*f+h*(1.-f),d*.5*(1.-f))
				rod(wing,last,end,.071 if j%2 else .108,tint)
				last=end
			ball(wing,x,h,d*.5+.015,.106,.115,.125,"#e89937")
			if j<16:
				var right=Vector3(x+w/16.,.237*pow(absf((x+w/16.)*2./w),4.),d*.5)
				rod(wing,Vector3(x,h-.111,d*.5),right-.111*Vector3.UP,.189,DARK)
		box(wing,0,.029,d*.231,w*.91,.178,d*.441,PINE)
	rod(a,Vector3(-w*.517,y+.834,0),Vector3(w*.517,y+.834,0),.215,tint)
	for s in [-1,1]:
		ball(a,w*.513*s,y+.917,0,.213,.31,.221,"df9437")
		_lantern(a,s*(w*.5-.344),y-.499,d*.5-.18)

func _ember(a,r,mult=1.):
	for i in 7:
		var offset=Vector3((i-3)*r*.198,0,.1*sin(i*2.41))
		var flame=ball(self,0,0,0,.192*mult,(.321+.309*absf(sin(i)))*mult,.213*mult,"*ff6d18" if i%2 else "*ffcc52")
		flame.position=to_local(a.to_global(offset))
		flame.rotation.z=sin(i*2.67)*.298
		props.append(["flame",flame,flame.scale.y,float(i)])
	for j in 6:
		var smoke=ball(self,0,0,0,.224,.224,.224,"ffe4b6")
		props.append(["smoke",smoke,to_local(a.to_global(Vector3(0,2.765,-1.162))),j/6.])

func _kiln(x,z,ceramic=false):
	var a=group(fixed,Vector3(x,0,z))
	if ceramic:a.scale*=1.211
	var tint="#c36634" if ceramic else "#ad4325"
	tube(a,0,.342,0,2.76,.684,STONE)
	ball(a,0,.601,0,2.969,3.031,2.934,tint)
	for j in 8:
		var radius=1.471*sqrt(1.-pow(j*.12,2))
		for i in 15:
			var t=(i-7.+(j%2)*.49)*.221
			var b=box(a,sin(t)*radius,.61+j*.18,cos(t)*radius,.217*radius,.171,.17,[tint,"#db6934","#e1934c","#bc5e33"][randi()%4])
			b.rotation.y=t
			b.rotation.x=-j*.126
	for j in 7:
		tube(a,0,2.065+.181*j,-.073,.712,.172,tint if j%2 else "#d67542")
	tube(a,0,3.332,-.073,.944,.212,DARK)
	tube(a,0,3.439,-.073,.663,.021,"282322")
	ball(a,0,.741,1.331,1.357,1.482,.655,"351918")
	box(a,0,.607,1.511,1.427,.22,.849,"4d2317")
	for i in 15:
		var t=i*PI/14.
		box(a,.771*cos(t),.757+.771*sin(t),1.472,.201,.164,.471,"#e2ae72" if i%3 else "#ffda92").rotation.z=t
	for s in [-1,1]:
		for j in 3:box(a,s*.768,.218+.211*j,1.484,.22,.197,.362,"#ca8050")
	for i in 5:
		rod(a,Vector3((i-2)*.236,.744,1.39),Vector3((i-2)*.245,.734,1.887),.148,DARK)
	_ember(group(a,Vector3(0,.867,1.763)),.774,1.27 if ceramic else 1.)
	if ceramic:
		for s in [-1,1]:
			for j in 4:
				_jar(a,s*(1.314+.291*(j%2)),0,.22+j*.431,.975+j*.267,j)

func _jar(a,x,y,z,k,i):
	var pot=group(a,Vector3(x,y,z))
	pot.scale*=k
	village_part(pot,"jar",Vector3.ZERO,["#ede6c8","#71b6a8","#9c4a32","#29596c"][i%4])
	var ink="30668a" if i%2==0 else "ffde92"
	for h in [.189,.32,.481]:
		tube(pot,0,h,0,.522 if h<.4 else .349,.027,ink)
	tube(pot,0,.431,0,.246,.017,DARK)
	for j in 9:
		var t=j*TAU/9
		shape(pot,Vector3(.253*sin(t),.256,.253*cos(t)),Vector3(.069,.108,.067),ink,-3)

func _pavilion(x,z,w,h,color,walls=false):
	var a=group(fixed,Vector3(x,0,z))
	for s in [-1,1]:
		for t in [-1,1]:
			tube(a,s*w*.377,h*.5,t*.85,.181,h,OAK if walls else BRICK)
			tube(a,s*w*.377,.189,t*.85,.311,.361,STONE,.897)
			tube(a,s*w*.377,h-.266,t*.85,.212,.123,"efb154")
			rod(a,Vector3(s*w*.377,h-.676,t*.85),Vector3(s*w*.21,h-.091,t*.85),.131,OAK)
		box(a,0,h-.075,s*.85,w*.884,.193,.244,OAK)
		box(a,0,h-.19,s*.85,w*.84,.059,.243,"f2ae54")
	box(a,0,.079,0,w*.931,.178,2.38,"#c39a69")
	if zone in ["B","D","G","C","E","F"]:
		var roof=group(a)
		_roof(roof,w,2.789,h,color)
		var cut=group(self,Vector3(x,0,z))
		cut.add_to_group("shore_cover")
		roof.reparent(cut,false)
		batch(cut)
	else:_roof(a,w,2.789,h,color)
	if walls:
		box(a,0,h*.5,-.16,w*.742,h-.031,1.819,WHITE)
		for s in [-1,1]:
			box(a,s*w*.214,h*.52,.788,w*.202,h*.455,.081,DARK)
			for u in [-1,1]:
				for v in [-1,1]:
					box(a,s*w*.214+u*w*.043,h*.52+v*h*.099,.839,w*.069,h*.176,.064,"*ffcc71")
		box(a,0,.955,.783,.913,1.776,.115,DARK)
		for i in 5:box(a,(i-2)*.151,.929,.853,.146,1.558,.091,"#2e7469")
		ball(a,.263,.977,.927,.106,.106,.088,"ffcb31")
	return a

var shops
var bakery
var hook
func _oven_street():
	shops=preload("res://shops_front.gd").new()
	shops.build(self)
	bakery=preload("res://bakery_front.gd").new()
	bakery.build(self)
	hook=preload("res://bread_hook.gd").new()
	add_child(hook)
	hook.build(self)
	_kiln(-.061,-4.302)
	# The old sluice plank stands on the edge of the paved oven apron.
	var bench=group(fixed,Vector3(1.656,.06,-2.883))
	bench.rotation.y=-.185
	for s in [-1,1]:
		box(bench,.608*s,.223,0,.162,.446,.45,OAK)
		box(bench,.608*s,.058,0,.204,.116,.565,DARK)
		box(bench,.608*s,.39,0,.19,.066,.503,"c98843")
		for t in [-1,1]:
			ball(bench,s*.608,.558,.15*t,.067,.033,.067,"c49051")
	box(bench,0,.18,0,1.28,.118,.102,PINE)
	box(bench,0,.481,0,1.642,.148,.504,OAK)
	box(bench,0,.509,.252,1.629,.025,.017,"cb8c4a")
	for k in [-1,1]:
		box(bench,.326+k*.035,.481,.254,.016,.09,.017,"fee1af").rotation.z=-.17
	plank_sheet=group(self,bench.position)
	plank_sheet.rotation.y=bench.rotation.y
	box(plank_sheet,-.208,.566,.025,.888,.02,.428,"eed4a4").rotation.y=-.073
	box(plank_sheet,-.31,.597,.05,.286,.05,.053,DARK).rotation.y=-.33
	box(plank_sheet,.095,.581,.061,.093,.01,.105,"9b3b21")
	batch(plank_sheet)
	repair=group(self,bench.position)
	repair.rotation.y=bench.rotation.y
	for x in [.6,-.6]:
		for y in [.244,.297,.35]:
			box(repair,x,y,0,.185,.049,.476,"d8582a" if y!=.297 else "f1b43f")
		ball(repair,x,.312,.235,.086,.1,.087,"fce1a0")
	box(repair,.02,.566,.0,1.011,.02,.442,"fff6dd")
	for x in [-.47,-.39,.39,.47]:box(repair,x,.579,0,.03,.011,.447,"d15f30")
	for x in [-.169,.17]:
		ball(repair,x,.69,0,.307,.263,.444,"e39033")
		for z in [-.1,0,.1]:ball(repair,x,.812-absf(z)*.17,z,.15,.03,.048,"fff1ae").rotation.y=-.448
	batch(repair)
	refresh_trade()
	market()
	var stall=fixed.get_child(-1)
	stall.position=Vector3(6.42,0,-3.67)
	stall.scale.x=.78
	stall.rotation.y=-.09
	var post=group(fixed,Vector3(-4.36,0,-3.064))
	tube(post,0,.667,0,.224,1.331,"28614e")
	box(post,0,1.331,0,1.099,.853,.711,"b02e24")
	ball(post,0,1.71,0,1.138,.457,.713,"d74322")
	box(post,0,1.491,.378,.711,.126,.054,DARK)
	box(post,0,1.155,.381,.481,.281,.057,"fff3ce")
	for s in [-1,1]:rod(post,Vector3(s*.219,1.273,.414),Vector3(0,1.126,.414),.024,"af4e2a")
	ball(post,0,1.119,.437,.087,.089,.039,"c94029")
	_garland(-7.74,-3.48,-3.43,-3.36,3.25)
	_garland(2.69,-3.18,7.76,-3.39,3.37)
	for x in [2.717]:flower_pot(fixed,x,.06,-2.987,1.25,true,"ed5231")
	_spot("公共烤炉","site",-.17,-2.19,1.443)
	_spot("红邮筒","story",-4.483,-1.845,1.971)
	_spot("逛集市","shop",6.26,-1.784,1.56)
	_pickup("wood",-5.735,3.541)
	_pickup("bread",5.947,3.475)

func _egret(x,z,k):
	var a=group(fixed,Vector3(x,-.285,z))
	a.scale*=k
	a.rotation.y=randf_range(-1.,1.)
	for s in [-1,1]:
		rod(a,Vector3(s*.084,0,0),Vector3(s*.064,.738,0),.039,DARK)
	ball(a,0,.743,0,.471,.425,.754,"fffbe9")
	for s in [-1,1]:
		ball(a,s*.174,.768,-.057,.207,.324,.673,"efe4bd").rotation.x=.232
	var neck=group(self,to_local(a.to_global(Vector3(0,.843,.16))))
	neck.scale*=k
	neck.rotation.y=a.rotation.y
	rod(neck,Vector3.ZERO,Vector3(0,.29,.194),.139,"fffbec")
	rod(neck,Vector3(0,.29,.194),Vector3(0,.599,.144),.131,"fffbec")
	ball(neck,0,.611,.193,.244,.211,.32,"fffbec")
	rod(neck,Vector3(0,.588,.291),Vector3(0,.567,.71),.115,"ff9d13",.05)
	for s in [-1,1]:ball(neck,s*.113,.638,.207,.042,.055,.046,"1f2724")
	batch(neck)
	neck.add_to_group("shore_cover")
	_screen_group(a)
	props.append(["neck",neck,0,x])

func _tunnel(x,z):
	var a=group(fixed,Vector3(x,0,z))
	ball(a,0,.827,-.286,4.835,4.733,3.493,STONE)
	ball(a,0,.534,1.131,2.37,3.23,.964,"242128")
	for j in 13:
		var t=j*PI/12
		var y=.432+1.941*sin(t)
		var x1=1.467*cos(t)
		var c=["#8e8778","#b7a689","#847c70"][j%3]
		var rock=shape(a,Vector3(x1,y,1.392),Vector3(.86,.861,.861),c,7,.76)
		rock.rotation.z=t
		if j%2==1:leaf_spray(a,Vector3(x1,y+.439,1.645),.576,"^4d892c",7)
	for s in [-1,1]:
		tube(a,s*.921,1.033,1.851,.168,2.171,OAK)
		_lantern(a,s*.894,1.333,2.056)
		rod(a,Vector3(s*.91,1.351,1.856),Vector3(s*.239,1.917,1.856),.155,PINE)
	box(a,0,1.967,1.857,2.413,.227,.253,OAK)
	for i in 5:box(a,0,.049,i*.262+.965,1.765,.101,.216,PINE)

# Keep occluding crowns and roofs in their own batch. A bank camera can
# temporarily clear these without modifying the trees or walkability.
func _screen_group(parent):
	var g=group(self,parent.position)
	g.add_to_group("shore_cover")
	parent.reparent(g,false)
	parent.position=Vector3.ZERO
	batch(g)

func _birds():
	_tunnel(-5.596,-5.09)
	# Birdwatcher's hut on a stone plinth, tucked between the tunnel and the marsh.
	box(fixed,-2.385,-.251,-4.618,3.08,.556,3.06,STONE)
	_pavilion(-2.385,-4.616,3.005,2.279,"#2c7776",true)
	_lantern(fixed,-1.315,1.826,-3.535)
	for j in 3:box(fixed,-2.385,.111-.039*j,-3.486+j*.25,1.174,.159,.325,PINE)
	flower_pot(fixed,-3.37,.04,-3.126,.86,true,"ffc443")
	_survey_trees()
	sync_bank()
	# Keep the casting lane clear of tree crowns on the near bank.
	for j in 6:
		var x=7.21+.17*j
		var z=-3.32-.267*(j%3)
		var h=.84+.17*(j%4)
		rod(fixed,Vector3(x,-.334,z),Vector3(x+.125,h,z),.051,"83a443")
		rod(fixed,Vector3(x+.125,h,z),Vector3(x+.162,h+.29,z),.109,"ae5b30")
		leaf_spray(fixed,Vector3(x,-.151,z),.543,"%4f8e39",5)
	for i in 3:_egret(i*.771-.4,-4.123-(i%2)*.97,1.029+randf()*.171)
	for i in 54:
		var x=randf_range(-2.975,6.43)
		var z=randf_range(-6.552,-3.227)
		if absf(x-5.25)<1.55:continue
		tube(fixed,x,-.269,z,randf_range(.357,.745),.044,"63a045" if i%3 else "89bc58")
		if i%5==1:
			for j in 7:
				var t=j*.897
				ball(fixed,x+.113*sin(t),-.19,z+.113*cos(t),.141,.183,.132,"ffabb3").rotation.z=.379
			ball(fixed,x,-.103,z,.165,.098,.165,"ffc05b")
	var fringe=group(self)
	fringe.add_to_group("shore_cover")
	for i in 29:
		var x=randf_range(-3.13,6.835)
		if absf(x)>.989 and absf(x-5.25)>1.72 and absf(x+1.43)>.84:leaf_spray(fringe,Vector3(x,.127,-3.081),.768,"%5c9a46",8)
	batch(fringe)
	_angler(0)
	_spot("矿洞","cave",-5.532,-2.33,1.595)
	_spot("白鹭栖地","site",0,-2.36,1.196)
	_pickup("herb",-5.643,3.21)
	_pickup("wood",4.758,3.199)

func _angler(i):
	PIER.new().build(game,self,i)
	points.append(PIER.point(i))

func _orchard():
	_pavilion(-3.848,-4.837,3.784,2.577,"#cc5935",true)
	_lantern(fixed,-2.655,2.011,-3.773)
	flower_pot(fixed,-4.88,.08,-3.63,.8,false,"ffe97e")
	for j in 5:
		if j==1:continue
		var x=j*3.481-6.987
		if j!=2:tree(x,-5.01,.896,true)
	for j in 7:
		var t=j*.893
		box(fixed,cos(t)*1.44,.298,-4.311+.953*sin(t),.728,.596,.631,STONE).rotation.y=t
	for i in 9:
		var j=i%3
		var u=i/3
		var x=-6.178+j*.651
		var z=-3.84+u*.548
		village_part(fixed,"bowl",Vector3(x,.014,z),PINE).scale*=1.264
		rod(fixed,Vector3(x,.217,z),Vector3(x,.846+j*.106,z),.06,OAK)
		leaf_spray(fixed,Vector3(x,.817+j*.103,z),.457,"^76a536",6)
	for i in 3:
		var crate=group(fixed,Vector3(4.107+i*.919,0,-3.062))
		box(crate,0,.236,0,.877,.492,.815,PINE)
		for j in 9:
			var k=j%3
			ball(crate,(k-1)*.255,.531+.076*sin(j),((j/3)-1)*.236,.247,.248,.238,"ff7f15" if j%2 else "ffd130")
		for j in 2:box(crate,0,.17+j*.231,.397,.913,.096,.072,DARK)
	_garland(2.557,-3.516,7.845,-3.703,2.184)
	_spot("老橘树","site",0,-2.376,1.524)
	lowland.orchard(self)
	_spot("果摊","shop",4.997,-2.361,1.244)
	_pickup("orange",4.357,2.744)
	_pickup("herb",-5.184,3.11)
	_pickup("wood",5.861,.834)

func _bell():
	_pavilion(.139,-4.371,5.0,3.431,"#b64124")
	for j in 4:
		box(fixed,.139,.166-.048*j,-3.176+j*.18,3.918,.287-.046*j,.339,"#cfb699")
	lathe("bronze",[Vector2(.842,-1.753),Vector2(.839,-1.667),Vector2(.696,-1.56),Vector2(.619,-1.413),Vector2(.557,-.526),Vector2(.473,-.343),Vector2(.228,-.287),Vector2(.147,-.176),Vector2(.111,-.065)],24)
	var gong=group(self,Vector3(.139,3.316,-4.255))
	village_part(gong,"bronze",Vector3.ZERO,"#e09528")
	for h in [-.591,-1.443,-1.594]:
		tube(gong,0,h,0,1.153 if h>-.8 else 1.41,.066,"ffd86a")
	for i in 15:
		var t=i*TAU/15
		ball(gong,.561*cos(t),-.853,.561*sin(t),.159,.156,.147,"925218")
	ball(gong,0,-1.756,0,.315,.323,.315,DARK)
	tube(gong,0,-1.982,0,.043,1.25,"c22a23")
	batch(gong)
	props.append(["bell",gong])
	tree(-7.422,-4.228,1.52)
	_screen_group(fixed.get_child(-1))
	tree(8.721,-4.462,1.055)
	_screen_group(fixed.get_child(-1))
	fence(-7.06,-3.012,4)
	fence(2.562,-3.012,1)
	_garland(-7.318,-3.721,-1.682,-4.189,2.795)
	var booth=_pavilion(5.385,-4.843,3.883,2.661,"#34799a",true)
	for j in 5:_lantern(booth,4.14+j*.59-5.385,2.31-.23*sin(j*.78),1.174)
	_screen_group(booth)
	_paperfish(7.13,-3.784)
	for s in [-1,1]:
		for i in 5:
			if s==1 and i in [2,3]:continue
			flower_pot(fixed,s*(2.6+i*.989),0,-3.142,1.206 if i%2 else .985,i%2==1,"ee6353" if i%2 else "ffecc4")
	knot=group(self,Vector3(-1.441,2.455,-3.112))
	tube(knot,0,.25,0,.044,.641,"eee1ab")
	for s in [-1,1]:
		ball(knot,.107*s,-.079,0,.167,.336,.125,"c25927").rotation.z=s*.83
		box(knot,s*.052,-.398,0,.09,.64,.041,"e19535").rotation.z=s*.082
	ball(knot,0,-.077,0,.146,.155,.143,"fcca72")
	box(knot,0,-.776,0,.244,.499,.039,"f6e2b1")
	for y in [-.699,-.811]:box(knot,0,y,.018,.168,.038,.012,"ba3921")
	batch(knot)
	refresh_trade()
	_spot("钟亭","site",.139,-2.33,1.284)
	_pickup("fiber",-5.546,3.412)
	_pickup("herb",5.785,3.654)

func refresh_trade():
	if zone=="B":
		plank_sheet.visible=preload("res://furnace_letters.gd").pending(game)
		repair.visible=game.story.sites.has("B")
	if zone=="E":knot.visible=game.story.sites.has("E")

func _paperfish(x,z):
	tube(fixed,x,1.773,z,.101,3.551,PINE)
	ball(fixed,x,3.663,z,.248,.249,.249,"df9f28")
	var fish=group(self,Vector3(x,3.066,z))
	for j in 2:
		var a=group(fish,Vector3(0,-j*.817,0))
		a.scale*=.81 if j==1 else 1.
		var hue="ec4b25" if j==0 else "218aa4"
		ball(a,.819,.009,0,1.684,.731,.416,hue)
		for s in [-1,1]:
			ball(a,.304,.104,.142*s,.217,.234,.093,"fff2bd")
			ball(a,.307,.123,.192*s,.13,.149,.084,"282022")
			ball(a,1.727,.159*s,0,.781,.298,.168,hue).rotation.z=s*.526
		for i in 4:
			for k in 2:ball(a,.69+i*.211,.086-.178*k,.188,.106,.111,.049,"ffcc4e")
	batch(fish)
	props.append(["kite",fish])

func _port():
	south_boat=preload("res://launch_lights.gd").new()
	south_boat.build(self)
	_pavilion(-5.421,-4.871,4.689,2.748,"#694839",true)
	market()
	var stall=fixed.get_child(-1)
	stall.position=Vector3(-5.019,0,-3.419)
	stall.scale*=.874
	stall.rotation.y=.111
	_screen_group(stall)
	var ferry=group(self,Vector3(.17,-.266,-5.446))
	finery.append([ferry,-.249,1.192,.309])
	for j in 5:
		var wide=4.186+.205*j
		var body_tint=PINE if j==4 else DARK if j%2 else OAK
		shape(ferry,Vector3(0,.051+.146*j,0),Vector3(wide,.148,1.495+j*.203),body_tint,12,1.046)
	for j in 15:
		var x=(j-7)*.277
		box(ferry,x,.704,0,.263,.134,2.03-.881*pow(absf(x)/2.,2),PINE if j%2 else OAK)
	tube(ferry,-.161,2.267,0,.12,3.741,DARK)
	ball(ferry,-.161,4.117,0,.194,.212,.196,"f5ad44")
	for s in [-1,1]:
		rod(ferry,Vector3(2.107*s,.679,.183),Vector3(-.161,4.122,0),.028,"f0c384")
		_lantern(ferry,1.821*s,1.167,.147)
	for j in 8:
		var y=1.54+j*.288
		var w=1.977-.073*j
		var z=.27*sin(j*PI/8.)
		box(ferry,.072,y,z,w,.286,.139,"#ffd997").rotation.z=.127
		box(ferry,.072,y-.147,z+.076,w+.117,.045,.088,OAK).rotation.z=.127
	var sigil=group(ferry,Vector3(.038,2.569,.379))
	ball(sigil,0,0,0,.635,.677,.047,"ca4e24")
	ball(sigil,.217,.133,.044,.553,.531,.036,"ffdf99")
	for x in [-1.151,1.19]:
		tube(ferry,x,1.02,.247,.527,.628,OAK)
		for j in 2:tube(ferry,x,.857+j*.349,.247,.541,.062,"334039")
	batch(ferry)
	lowland.port(self,ferry)
	_angler(1)
	for j in 5:
		var x=-2.22+1.176*j
		box(fixed,x,.082,-3.879,1.148,.137,.864,PINE)
	for s in [-1,1]:
		tube(fixed,s*2.585,1.571,-3.832,.139,3.149,OAK)
		_lantern(fixed,s*2.583,2.696,-3.713)
	for j in (17 if compact else 39):
		var x=randf_range(-11.,11.)
		var z=randf_range(8.79,10.6) if j%2 else randf_range(-8.31,-4.585)
		if z<0 and (absf(x-5.25)<1.83 or absf(x)<2.64 or preload("res://bay_bridges.gd")._shore(Vector2(x+24,z+24))>-.64):continue
		var a=group(self,Vector3(x,-.308,z))
		box(a,0,.041,0,.391,.076,.389,OAK)
		tube(a,0,.217,0,.283,.313,"*ff9c39",1.31)
		tube(a,0,.381,0,.321,.022,"*ffeab3")
		batch(a)
		finery.append([a,-.287,randf_range(1.19,2.35),x*3.144])
	for x in [-7.407,-2.587,2.759,7.486]:
		tube(fixed,x,1.267,-4.052,.133,2.534,DARK)
		_lantern(fixed,x,2.199,-3.924)
	_boat_desk()
	_spot("归灯夜航","nightboat",2.91,-1.26,2.38)
	_spot("浮灯船","site",.237,-2.371,1.48)
	_spot("水产摊","shop",-4.012,-1.822,1.58)
	_pickup("shell",5.124,3.518)
	_pickup("wood",-5.626,3.153)

# A miniature painted ferry marks the night ticket stand. The extra
# shore lights appear the moment the first voyage has been recorded.
func _boat_desk():
	var stall=group(fixed,Vector3(2.91,0,-2.81))
	var sea="#14716b"
	for s in [-1,1]:
		for z in [-.44,.399]:
			tube(stall,.877*s,.431,z,.145,.802,DARK)
			tube(stall,.877*s,.247,z,.156,.085,"d5a654")
		tube(stall,1.023*s,1.115,-.213,.128,2.201,OAK)
		tube(stall,1.023*s,2.147,-.213,.147,.134,"f6bc49")
		_lantern(stall,1.014*s,1.66,.154)
		rod(stall,Vector3(1.018*s,2.133,-.301),Vector3(1.018*s,2.133,.259),.093,DARK)
	box(stall,0,.548,0,1.873,.575,.861,sea)
	for k in 11:box(stall,(k-5)*.168,.564,.444,.157,.539,.039,"!236254" if k%2 else "!276e60")
	for k in 2:box(stall,0,.284+.545*k,.445,1.963,.062,.1,"dcb375")
	for j in 4:box(stall,0,.864,(j-1.5)*.269,2.331,.12,.26,"!c27a47" if j%2 else PINE)
	# Moon and wake, repeated on the little sail.
	for x in [-.379,.379]:
		ball(stall,x,.476,.487,.455,.048,.044,"99e3c8")
		ball(stall,x*.868,.553,.487,.28,.046,.044,"a7dccc")
	ball(stall,0,.627,.489,.316,.318,.064,WARM)
	ball(stall,.059,.681,.514,.296,.286,.065,sea)
	boat_charm=group(self,Vector3(2.91,.963,-2.81))
	var hull=boat_charm
	for k in 3:
		shape(hull,Vector3(0,.013+.079*k,0),Vector3(.941+.203*k,.094,.461+.037*k),[DARK,sea,"efac45"][k],10,1.135)
	tube(hull,-.084,.659,0,.042,1.252,DARK)
	ball(hull,-.084,1.296,0,.109,.117,.11,"ffcd69")
	for j in 6:
		var h=.346+.125*j
		var w=.759-.058*j
		box(hull,.05,h,.078*sin(j*.59),w,.122,.072,WHITE)
		box(hull,.05,h-.056,.051+.078*sin(j*.59),w+.032,.018,.045,"d69c5d")
	ball(hull,.061,.666,.135,.252,.273,.032,BRICK)
	ball(hull,.113,.706,.155,.201,.205,.024,"ffd47a")
	for s in [-1,1]:
		rod(hull,Vector3(s*.589,.135,.066),Vector3(-.084,1.244,0),.017,"dcad76")
		tube(hull,s*.504,.329,.06,.166,.233,"*ff8537")
	batch(hull)
	refresh_lanterns()

func refresh_lanterns():
	if zone!="F" or lanterns_ready or int(game.story.get("lantern",{}).get("sailings",0))<1:return
	lanterns_ready=true
	var festival=group(self)
	festival.name="VoyageLights"
	for s in [-1,1]:
		var x=s*2.081
		var end=s*6.694
		var z=5.227
		var last=Vector3(x,2.428,z)
		for post in [x,end]:
			tube(festival,post,1.23,z,.12,2.5,OAK)
			ball(festival,post,2.505,z,.187,.193,.186,"e9af4a")
		for j in 10:
			var u=(j+1)*.1
			var at=Vector3(lerpf(x,end,u),2.431-.479*sin(u*PI),z)
			rod(festival,last,at,.026,DARK)
			if j==2 or j==7:
				_lantern(festival,at.x,at.y-.331,z)
			else:
				var pennant=group(self,(last+at)*.5)
				shape(pennant,Vector3(0,-.177,0),Vector3(.319,.364,.063),["dd4826","ffbb39","2f8978","fff3c1"][j%4],4,.082).rotation.z=PI
				flags.append(pennant)
			last=at
	batch(festival)

func _pottery():
	_pavilion(-5.616,-4.387,4.66,2.709,"#326361",true)
	_tunnel(5.813,-5.225)
	_kiln(-.423,-4.912,true)
	for i in 2:
		box(fixed,-5.507,.446+i*.628,-3.195,3.777,.127,.763,PINE)
		for j in 6:
			_jar(fixed,-7.018+.617*j,.511+i*.628,-3.186,.941+(.206 if (i+j)%2==0 else 0),i+j)
	for s in [-1,1]:
		box(fixed,-5.516+1.777*s,.544,-3.352,.13,1.195,.493,OAK)
	for i in 3:
		_jar(fixed,2.087+.271*i,0,-3.524+.375*i,1.471+.27*(i%2),1+i)
	_garland(-7.329,-4.184,-1.081,-4.271,2.91)
	_spot("青瓷窑","site",-.386,-2.337,1.634)
	_spot("制作台","craft",-4.377,-1.873,1.918)
	_spot("矿洞","cave",5.873,-2.387,1.604)
	_pickup("clay",-5.934,3.221)
	_pickup("stone",3.508,2.465)
	_pickup("wood",5.985,.674)

func _dam():
	for s in [-1,1]:
		var a=_pavilion(s*3.336,-4.834,2.899,2.909,"#a74c29")
		box(a,0,1.028,.808,1.244,2.055,.13,DARK)
		for j in 6:box(a,(j-2.5)*.174,.877,.898,.162,1.692,.113,"!3b8177")
		ball(a,-.341,1.,1.016,.114,.114,.129,"ffc830")
		for j in 6:box(a,(j-2.5)*.347,1.996,.317,.327,1.527,.083,PINE)
		for j in 2:
			box(a,0,.719+j*1.423,.688,2.243,.134,.143,DARK)
			for i in 7:box(a,(i-3)*.306,.462+j*1.421,.692,.066,.554,.077,OAK)
		for j in 7:
			for k in 4:
				box(fixed,s*(4.11+j*.736),-.149+k*.358,-4.912,.728,.363,1.661,STONE if (k+j)%2 else "#bda992")
		for j in 5:
			var x=s*(.327+.38*j)
			shape(fixed,Vector3(x,.329,-4.662),Vector3(.441,1.347,.856),SEA,0)
			for k in 2:
				var bubble=shape(self,Vector3(x,.039,-4.107+k*.329),Vector3(.572,.349,.464),"b5f3e2",-3)
				ripple.append([bubble,randf()*6.284,x])
		var wall=group(fixed,Vector3(1.105*s,1.667,-4.779))
		for j in 8:box(wall,(j-3.5)*.246,0,0,.231,1.817,.169,OAK)
		for j in [-1,1]:box(wall,0,j*.569,.111,2.07,.144,.164,"30443e")
	for i in [-1,0,1]:
		var x=i*2.167
		for k in 8:box(fixed,x,.01+k*.337,-4.779,.479,.327,1.107,STONE if k%2==0 else "#c7b695")
	box(fixed,0,2.643,-4.777,4.97,.245,.777,DARK)
	_wheel(-5.864,-4.113)
	_angler(2)
	var ruler=group(fixed,Vector3(-2.154,0,-3.195))
	box(ruler,0,1.085,0,.187,2.21,.104,WHITE)
	for j in 18:
		box(ruler,-.043 if j%3 else 0,.13+j*.112,.059,.087 if j%3 else .179,.041,.023,"2c464c" if j%3 else "b73527")
	_spot("双潮闸","site",0,-2.406,1.551)
	_pickup("shell",5.724,3.176)
	_pickup("clay",-4.944,3.342)
	_pickup("fiber",-2.043,4.033)

func _wheel(x,z):
	var wheel=group(self,Vector3(x,1.388,z))
	for j in 14:
		var a=group(wheel,Vector3.ZERO)
		a.rotation.z=j*TAU/14.
		box(a,0,.866,0,.093,1.673,.227,OAK)
		box(a,0,1.661,0,.553,.113,.821,PINE)
		for s in [-1,1]:
			rod(a,Vector3(0,1.521,s*.325),Vector3(.66,1.37,s*.325),.152,DARK)
			ball(a,0,1.521,s*.41,.092,.093,.093,"f0bb4d")
	rod(wheel,Vector3(0,0,-.61),Vector3(0,0,.616),.522,PINE)
	batch(wheel)
	props.append(["wheel",wheel])

func _dressing():
	# Foreground silhouettes and small tools give each stop its own use.
	match zone:
		"B":
			_wagon(-7.135,3.266,1.091)
			_wagon(7.765,3.906,-1.285)
			for j in 3:
				flower_pot(fixed,6.869+j*.327,0,-2.511+j*.455,1.27-.139*j,j==1,"fc7138")
			_clothline(2.066,5.387,6.119)
			_clothline(-6.444,5.387,-4.113)
		"C":
			for s in [-1,1]:
				for j in 7:
					var h=1.512+randf()*2.231
					var x=s*randf_range(7.68,8.14)
					var z=-2.972+randf()*4.935
					if absf(z)<1.45:continue
					rod(fixed,Vector3(x,-.285,z),Vector3(x-.206*s,h,z),.104,"#779d44",.589)
					for i in 4:
						leaf_spray(fixed,Vector3(x-.184*s,h-.421*i,z),.784,"^42914d",5)
			for i in 2:_egret(-6.744+i*.798,5.83+sin(i*6.)*.305,.884)
			for j in 44:
				var x=randf_range(-9.,9.)
				var z=randf_range(5.558,8.845)
				if absf(x)<1.9 or z>6.19:continue
				tube(fixed,x,-.263,z,randf_range(.271,.899),.051,"629346" if j%2 else "72a840")
				if j%4==1:leaf_spray(fixed,Vector3(x,-.18,z),.713,"^729a39",7)
		"D":
			_wagon(7.403,3.765,-1.072)
			_wagon(-7.362,3.62,1.)
			for s in [-1,1]:
				for i in 11:
					var x=s*randf_range(2.162,6.87)
					var z=randf_range(5.76,7.211)
					var h=randf_range(.543,1.19)
					leaf_spray(fixed,Vector3(x,h*.53,z),.732,"^588628",7)
					rod(fixed,Vector3(x,0,z),Vector3(x,h*.655,z),.067,OAK)
					ball(fixed,x,h*.591,z+.23,.278,.276,.288,"fb8915")
		"E":
			for s in [-1,1]:
				for j in 12:
					var x=s*(3.068+j*.459)
					var z=5.616+randf_range(-.189,.299)
					shape(fixed,Vector3(x,-.272,z),Vector3(.72,randf_range(.613,1.121),1.167),STONE,-3)
					if j%2==1:leaf_spray(fixed,Vector3(x,.27,z),.889,"^409052",7)
			for x in [-7.366,7.374]:
				_paperfish(x,2.34)
			for j in 5:
				var branch=group(fixed,Vector3(-7.751+j*.639,.266,-3.366))
				branch.rotation.z=.093*j
				rod(branch,Vector3.ZERO,Vector3(0,1.637,0),.068,OAK)
				leaf_spray(branch,Vector3(0,1.514,0),.857,"^b05a5f",9)
		"F":
			for s in [-1,1]:
				for j in 2:
					_barrel(s*(7.552-.238*(j%2)),.062,-2.5+.8*j,.939+randf()*.169)
				for j in 7:
					var x=s*(7.81-j*1.102)
					var z=5.512
					var xx=s*(7.81-(j+1)*1.102)
					if j%2==0 and j!=6:_lantern(fixed,x,.777,z)
					rod(fixed,Vector3(x,.494,z),Vector3(xx,.267,z),.045,"c29055")
					tube(fixed,x,.522,z,.091,1.06,DARK)
			for j in 4:
				_torch((-1 if j%2 else 1)*(6.873 if j<2 else 2.085),1.271,-2.823 if j<2 else 5.22)
		"G":
			for j in 7:
				var x=2.753+j*.642
				_jar(fixed,x,.026,5.083,.951+.463*sin(j*4.6),j)
				if j%2:flower_pot(fixed,x+.187,0,5.629,.921,true,"ffe1a4")
			_wagon(-7.371,3.221,.885)
			_torch(-.429,.889,-2.375)
		"I":
			box(fixed,1.061,.125,5.383,.677,.648,.582,STONE)
			for s in [-1,1]:
				for i in 9:
					var x=s*(2.033+i*.701)
					if absf(x-2.75)<1.62:continue
					var z=5.431
					box(fixed,x,.13,z,.687,.664,.617,STONE if i%2==0 else "#c6ae89")
					if i%3==2:_lantern(fixed,x,.884,z)
			for i in 7:
				leaf_spray(fixed,Vector3(-6.854+i*.637,.023,-2.851),.726,"^3c713e",7)
	if zone!="F":
		for j in (79 if compact else 155):
			var x=randf_range(-8.12,8.12)
			var z=randf_range(-2.819,4.961)
			if absf(x)<1.05 or absf(z-.31)<1.113:continue
			if zone=="I" and z>4.05 and absf(x-2.75)<1.4:continue
			if zone=="C" and z< -2.04 and absf(x-5.25)<1.4:continue
			if zone=="B":
				village_dot(fixed,x,.001,z,.069+.077*randf(),.029,.058,"#9d784a")
			else:
				for i in 3:
					var angle=(i-1)*.718
					var col="%6c9b36" if j%2 else "%b7c655"
					shape(fixed,Vector3(x+.044*(i-1),.059,z),Vector3(.066,randf_range(.12,.258),.044),col,-3).rotation.z=-angle
				if j%8==0:garden(x,z,"fff3cc" if j%3 else "ff8a59",.587)
	for j in (8 if compact else 17):
		var glow=ball(self,randf_range(-7.837,7.833),randf_range(.61,2.818),randf_range(-1.,5.28),.031,.031,.031,"*ffe391")
		finery.append([glow,glow.position.y,randf_range(.923,2.9),j*.393])

func _barrel(x,y,z,k):
	var a=group(fixed,Vector3(x,y,z))
	a.scale*=k
	tube(a,0,.382,0,.598,.748,OAK)
	for i in 12:
		var t=i*TAU/12
		var b=box(a,.286*sin(t),.393,.286*cos(t),.152,.784,.089,PINE if i%2 else OAK)
		b.rotation.y=t
	tube(a,0,.769,0,.574,.047,"#ba8245")
	for i in 2:tube(a,0,.171+.453*i,0,.674,.079,"414845")

func _wagon(x,z,rot):
	var a=group(fixed,Vector3(x,0,z))
	a.rotation.y=rot
	box(a,0,.611,0,1.834,.183,.997,PINE)
	for s in [-1,1]:
		for j in 2:
			box(a,0,.854+j*.173,s*.472,1.857,.146,.116,PINE)
			box(a,s*.833,.854+j*.173,0,.117,.168,.857,OAK)
		for j in 12:
			var t=j*TAU/12.
			var pt=Vector3(.493*sin(t),.543+.493*cos(t),s*.636)
			var next=Vector3(.493*sin(t+.526),.543+.493*cos(t+.526),s*.636)
			rod(a,pt,next,.117,DARK)
			if j%2:rod(a,Vector3(0,.543,s*.636),pt,.065,PINE)
		ball(a,0,.543,s*.674,.242,.242,.147,DARK)
		ball(a,0,.543,s*.736,.114,.114,.09,"e8ab4b")
	for j in 12:
		var t=j%4
		var c="e7801d" if zone=="D" else "e4a045"
		ball(a,(t-1.5)*.393,1.028+.043*cos(j*3.2),(j/4-1)*.245,.376,.355,.332,c)

func _clothline(x,z,end):
	for j in 6:
		var at=Vector3(lerpf(x,end,j/5.),.746,z)
		if j%2:
			var a=group(self,at)
			box(a,0,-.229,0,.497,.452,.04,["f6ca49","278571","cf5d36"][j/2])
			box(a,0,-.319,.021,.506,.034,.021,"ffdfad")
			flags.append(a)
		else:flower_pot(fixed,at.x,.032,z-.286,.983,true,"e55239")

func _torch(x,y,z):
	if compact:return
	var li=OmniLight3D.new()
	add_child(li)
	li.position=Vector3(x,y,z)
	li.light_color=Color("ffa645")
	li.light_energy=2.655
	li.omni_range=3.492

# A receipt leaves a physical trace at its destination, without a new collider.
const KEEPS={
 "sunroll":["B",-2.97,-2.48,1.01,"炉边的餐包","何满","何满掰开的那一只还留在篮里。橙红的小丁藏在松软的面包芯里，纸上沾了两粒芝麻。"],
 "pawbowl":["C",-1.43,-2.54,.51,"面团的小碗","唐杏","碗底印着一只爪子。唐杏用麻绳编了个垫圈，面团再用鼻尖推，碗也不会滑进水里。"],
 "drytray":["D",6.94,-2.98,.87,"橘香晒盘","许婆","薄片从边上慢慢卷起来。许婆留的那一道空隙，正好能看见篾条一上一下的纹路。"],
 "slime":["G",-2.53,-1.88,.92,"窑边的青釉","沈砚","窑口还热。碗沿那圈青比碗底深一点，釉在这里停过。"],
 "core":["C",-4.11,-3.08,1.03,"听石架","林岫","铜丝托着回声核。把耳朵靠近，水声里还夹着矿车过弯的轻响。"],
 "fiber":["F",-.48,-3.32,1.18,"邮船风灯","叶舟","风把灯芯吹向岸边，火苗却没灭。灯座上刻着邮船靠岸的时辰。"],
 "pearl":["F",1.18,-3.48,1.19,"引航珠灯","江渡","潮珠里浮着一弯月。船还没靠岸，水上已经多了一道光。"],
 "iron":["I",-2.16,-3.09,.85,"水尺铁桩","程汐","两枚新铆钉压着铁箍。水面来回晃，尺上的红线纹丝不动。"],
 "crystal":["B",2.36,-2.45,1.36,"蓝晶风铃","麦芽","光从三片蓝晶之间漏下来。风一吹，墙上的蓝色就跟着跑。"],
 "copper":["E",.14,-4.25,1.46,"钟舌铜环","陆笙","新垫片还泛着亮。钟声落下去，最后一点余音越过了树梢。"],
 "stone":["B",-7.51,.31,.22,"桥头补石","赵伯","新石头的棱角都磨圆了。空车往返三趟，只在灰里压出两道浅印。"]
}
var traces={}
var check_trace=0.

static func find_work(g,who):
	var data=g.story.get("shop",{})
	if not data is Dictionary:return ""
	var saved=data.get("works",{})
	for id in KEEPS:
		if KEEPS[id][5]!=who:continue
		if id in ["sunroll","pawbowl","drytray"]:
			var market=preload("res://market.gd")
			if market.delivered(g,"carrot") and market.JOBS[0][(g.day-1)%market.JOBS[0].size()][3]==who:return id
			return ""
		if (saved is Dictionary and saved.has(id)) or preload("res://market.gd").delivered(g,id):return id
	return ""

static func work_pin(id):
	var v=KEEPS[id]
	return {"title":v[4],"zone":v[0],"target":"trace","work":id,"pos":Vector3(v[1],FLOOR,clampf(v[2]+1.28,-1.96,2.4))}

func sync_works():
	for id in KEEPS:
		var v=KEEPS[id]
		if v[0]!=zone:continue
		var seen=find_work(game,v[5])==id
		if traces.has(id):
			traces[id].visible=seen
			continue
		if not seen:continue
		var a=group(self,Vector3(v[1],FLOOR,v[2]))
		traces[id]=a
		_make_work(a,id)
		batch(a)

func _crop_work(a,id):
	var bowl=id=="pawbowl"
	var y=.15 if bowl else .652
	if not bowl:
		for s in [-1,1]:
			for k in [-1,1]:
				box(a,.402*s,.32,.277*k,.084,.64,.084,"6b432f")
			box(a,0,.442,.274*s,.88,.107,.052,"ad6937")
	tube(a,0,y-.046,0,1.23,.105,"905331",.96)
	tube(a,0,y+.012,0,1.26,.043,"edb961")
	if bowl:
		for j in 32:
			var t=j*TAU/32.
			ball(a,.489*cos(t),y+.079,.489*sin(t),.12,.108,.162,"d99542" if j%2==0 else "ffe1a1").rotation.y=-t
		tube(a,0,y+.142,0,.805,.235,"217068",1.14)
		tube(a,0,y+.265,0,.942,.044,"ffdf8d")
		tube(a,0,y+.284,0,.854,.033,"fffbdf")
		var m=group(a,Vector3(0,y+.305,0))
		ball(m,0,0,.069,.208,.019,.166,"337a73")
		for j in 4:
			var x=(j-1.5)*.109
			ball(m,x,0,-.093+absf(x)*.45,.082,.019,.09,"337a73")
		for j in 5:
			var t=j*.72
			box(m,.311*cos(t),.033,.31*sin(t),.082,.062,.081,"ed6921").rotation.y=t
		return
	if id=="sunroll":
		box(a,0,y+.047,0,.879,.024,.874,"fff3cd").rotation.y=.218
		for j in 3:
			var x=[-.227,.202,-.016][j]
			var z=[-.168,-.212,.174][j]
			var bun=group(a,Vector3(x,y+.154,z))
			bun.rotation.y=-.36+j*.25
			ball(bun,0,0,0,.416,.235,.351,"cf6723")
			ball(bun,0,.055,-.006,.408,.196,.351,"f5a83b")
			for n in 3:
				ball(bun,(n-1)*.085,.143-absf(n-1)*.017,0,.039,.027,.19,"ffde8c").rotation.y=.45
			if j==2:
				ball(bun,0,.019,.131,.357,.198,.106,"ffdf8f")
				for n in 7:
					box(bun,.118*sin(n*4.),.038+.038*cos(n*3.),.182-.018*absf(sin(n*4.)),.034,.031,.022,"e05b1e").rotation.z=n
		for j in 3:ball(a,.267+.042*j,y+.069,.26-.038*j,.025,.021,.043,"b3622b")
	else:
		for j in range(-6,7):
			var span=2.*sqrt(.315-pow(j*.082,2))
			box(a,j*.082,y+.049,0,.079,.036,span,"d79743")
			box(a,0,y+.072,j*.082,span,.021,.046,"efc377")
		for j in 16:
			var dir=Vector3(cos(j*2.4),0,sin(j*2.4))
			var p=dir*(.142+.299*sqrt(j/15.))
			if p.x<0.:
				tube(a,p.x,y+.108,p.z,.162,.033,"ea631a")
				tube(a,p.x,y+.128,p.z,.114,.016,"ffa731")
				tube(a,p.x,y+.138,p.z,.056,.009,"ffd166")
			else:
				var peel=group(a,p+Vector3.UP*(y+.122))
				peel.rotation.y=j
				for k in range(-2,3):
					var t=k*.49
					box(peel,.071*sin(t),.024*(1.-cos(t)),.047*cos(t),.044,.032,.051,"ffb322").rotation.y=t
	for j in 36:
		var t=j*TAU/36.
		ball(a,.566*cos(t),y+.108,.566*sin(t),.089,.108,.136,"b96e31" if j%2 else "f7c66e").rotation.y=-t


func _make_work(a,id):
	if id in ["sunroll","pawbowl","drytray"]:
		_crop_work(a,id)
		return
	var brass="efab54"
	var teal="216563"
	var dark="47373b"
	if id in ["slime","core"]:
		for x in [-.54,.54]:
			for z in [-.21,.21]:box(a,x,.32,z,.093,.64,.093,DARK)
		box(a,0,.58,0,1.44,.13,.73,PINE)
		box(a,0,.48,.31,1.37,.095,.046,teal)
		for x in [-.56,.56]:ball(a,x,.48,.34,.06,.06,.044,brass)
	match id:
		"slime":
			if not village_meshes.has("glaze_inner"):
				lathe("glaze_inner",[Vector2(.36,.411),Vector2(.31,.301),Vector2(.225,.204),Vector2(.145,.164),Vector2(.001,.164)],24)
				lathe("glaze_rim",[Vector2(.363,.361),Vector2(.387,.414),Vector2(.379,.428),Vector2(.352,.429),Vector2(.346,.402)],24)
			for j in 2:
				var b=group(a,Vector3(-.28+j*.68,.65,.016))
				b.scale=Vector3.ONE*(1. if j==0 else .75)
				tube(b,0,.042,0,.36,.084,"246c68")
				if not village_meshes.has("glaze_outer"):
					lathe("glaze_outer",[Vector2(.17,.072),Vector2(.26,.152),Vector2(.32,.245),Vector2(.365,.364),Vector2(.375,.4)],24)
				village_part(b,"glaze_outer",Vector3.ZERO,"85d8bf")
				village_part(b,"glaze_rim",Vector3.ZERO,"ffdb88")
				village_part(b,"glaze_inner",Vector3.ZERO,"68baa8")
				for i in 12:
					var t=i*PI/6.
					ball(b,.327*sin(t),.31,.327*cos(t),.064,.066,.064,"f8eed0")
				for i in 5:
					var t=i*TAU/5.
					ball(b,.108*sin(t),.173,.108*cos(t),.081,.018,.156,"f8efca").rotation.y=t
				ball(b,0,.176,0,.09,.02,.09,brass)
		"core":
			for s in [-1,1]:
				tube(a,s*.49,1.,0,.094,.74,teal)
				rod(a,Vector3(.49*s,1.36,0),Vector3(.16*s,1.22,0),.034,brass)
			ball(a,0,1.1,0,.66,.62,.49,"57538c")
			for i in 13:
				var t=i*TAU/13.
				ball(a,.24*cos(t),1.1+.24*sin(t),.163,.073,.073,.073,brass)
			ball(a,0,1.1,.21,.226,.228,.091,"*549da6")
		"fiber","pearl":
			tube(a,0,.36,0,.21,.73,OAK)
			for y in [.15,.66]:tube(a,0,y,0,.253,.056,brass)
			for y in [.79,1.49]:tube(a,0,y,0,.71,.106,teal)
			tube(a,0,1.635,0,.86,.228,teal,.24)
			ball(a,0,1.79,0,.138,.158,.138,brass)
			for s in [-1,1]:
				for j in [-1,1]:tube(a,.221*s,1.14,.221*j,.048,.66,brass)
			if id=="pearl":
				ball(a,0,1.14,0,.532,.532,.532,"*4d9f96")
				ball(a,-.092,1.26,.209,.129,.14,.077,"*fff3d4")
			else:
				tube(a,0,.928,0,.25,.19,brass)
				ball(a,0,1.15,0,.355,.491,.323,"*b56524")
				ball(a,0,1.096,.091,.185,.3,.203,"*fff5bf")
		"crystal":
			tube(a,0,.93,0,.091,1.91,DARK)
			box(a,0,1.93,.16,1.37,.084,.14,PINE)
			for j in [-1,0,1]:
				var y=1.12+abs(j)*.25
				rod(a,Vector3(j*.395,1.92,.19),Vector3(j*.395,y,.19),.024,brass)
				for k in [-1,1]:
					var gem=tube(a,j*.395,y+k*.125,.19,.30,.25,"43c9ec" if j else "497ae6",.07)
					if k<0:gem.rotation.x=PI
				ball(a,j*.395,y-.302,.19,.1,.1,.1,brass)
		"copper":
			for y in [1.38,1.49]:tube(a,0,y,0,.404,.08,brass)
			tube(a,0,1.43,0,.39,.08,"b95428")
			for s in [-1,1]:
				rod(a,Vector3(0,1.42,0),Vector3(s*.37,1.17,0),.093,brass)
				ball(a,s*.37,1.17,0,.153,.153,.153,teal)
		"iron":
			for s in [-1,1]:
				tube(a,.226*s,.57,0,.12,1.14,"354652")
				tube(a,.226*s,1.13,0,.164,.069,brass)
			for y in [.34,.92]:
				box(a,0,y,.05,.603,.106,.118,"48596a")
				for s in [-1,1]:ball(a,s*.22,y,.11,.083,.083,.059,brass)
		"stone":
			for j in 3:
				for k in 2:
					var x=(j-1)*.465
					var z=(k-.5)*.47
					box(a,x,.029,z,.452,.109,.452,"cfb798" if (j+k)%2 else "a59077")
					box(a,x,.086,z,.45,.012,.071,"92775b")

func inspect_work(id):
	sync_works()
	if not traces.has(id) or not traces[id].visible:return
	var v=KEEPS[id]
	var b=game.book
	b.wipe()
	b.root.get_child(0).hide()
	game.journal.hide()
	b.work_camera=Camera3D.new()
	game.add_child(b.work_camera)
	var target=traces[id].to_global(Vector3.UP*v[3])
	b.work_camera.environment=game.cam.environment
	b.work_camera.fov=36.
	var offset=Vector3(.54,1.35,2.55)
	if id=="copper":
		offset=Vector3(-1.27,-.43,1.79)
		var sky=game.cam.environment.duplicate()
		sky.background_mode=Environment.BG_COLOR
		sky.background_color=Color("183250" if game.clock>=18. else "97dce5")
		b.work_camera.environment=sky
	elif id=="stone":offset=Vector3(-.66,2.03,1.44)
	elif id in ["pearl","fiber"]:offset=Vector3(.25 if id=="fiber" else -.48,.52,2.59)
	elif id=="slime":offset=Vector3(.71,1.44,1.65)
	elif id in ["sunroll","pawbowl","drytray"]:offset=Vector3(.38,1.62,1.96)
	b.work_camera.global_position=target+offset
	b.work_camera.look_at(target-Vector3.UP*(.36 if id in ["sunroll","pawbowl","drytray"] else .2))
	b.work_camera.make_current()
	b.work_hidden=[]
	for n in [game.hero]+game.bay.residents.near.map(func(r):return r.actor):
		if is_instance_valid(n) and n.visible:
			n.hide()
			b.work_hidden.append(n)
	b.blank(92,576,1096,176,Color("102e30f3"),28,Color("f8da97"))
	b.label(v[4]+"    /    "+v[5],134,591,770,50,26,Color("ffda8e"))
	b.label(v[6],134,640,791,89,23,Color("fff9e7"))
	b.button("回到街上",950,627,201,72,b.close)
	if game.get("sounds")!=null:game.sounds.play("ding",-18.,.91)



# The survey trees are part of the bank, visible outside the finder too.
const BANK=Vector3(2.58,-.29,-6.19)
func _survey_trees():
	var p=group(fixed,BANK)
	for j in 2:
		var x=-.64 if j==0 else .66
		var d=-1 if j==0 else 1
		var foot=Vector3(x,.06,0)
		ball(p,x,-.09,-.34,1.84,.62,1.38,"79834a")
		for k in 5:
			var a=k*1.37
			var tip=foot+Vector3(.43*cos(a),.04,.33*sin(a))
			if j==1:tip.z=minf(.16,tip.z)
			rod(p,foot+Vector3(0,.4,0),tip,.19,"75452b",.36)
			if j==1 and tip.z>.15:continue
			ball(p,tip.x,.11,tip.z,.34,.20,.25,"979253" if k%2 else "a39273")
		tube(p,x,.76,0,.42,1.45,"814628",.74)
		for k in 9:
			var a=k*.7
			var z=.18*sin(a)
			rod(p,Vector3(x+.18*cos(a),.21,z),Vector3(x+.153*cos(a+.14),1.39,.153*sin(a+.14)),.036,"a56234" if k%2 else "663922",.6)
		for k in 3:
			var limb=Vector3(x+d*(.62-.47*k),1.67+.38*(k%2)+j*.15,-.15-.24*(k%2))
			rod(p,Vector3(x,1.04+.07*k,0),limb,.235,"814628",.58)
			for n in 5:
				var a=n*TAU/5.
				var f=limb+Vector3(.44*cos(a),.36+.18*sin(3.*a),.38*sin(a))
				ball(p,f.x,f.y,f.z,1.18,.86,1.09,["639035","91b442","4a823d","749f38","38734a"][n])
			for n in 3:
				var f=limb+Vector3((n-1)*.27,.1+.14*sin(k*3+n+j),.63+.06*cos(k+n))
				ball(p,f.x,f.y,f.z,.17,.18,.17,"ff8e17" if n%2 else "ffc12a")
				ball(p,f.x+.038,f.y+.085,f.z,.14,.04,.081,"527934").rotation.z=.33
		for n in 2:
			tube(p,x,1.02+n*.05,0,.385,.042,"bc6338" if n else "d7a252")
	# A pale healed crescent over darker bark.
	for k in 9:
		var a=(k-4)*.285
		var x=-.64+.122*sin(a)
		var y=.75+.074*sin(a)-.069*cos(a)
		ball(p,x,y,.156+.042*cos(a),.068,.088,.044,"522b18")
		ball(p,x,y+.014,.176+.042*cos(a),.052,.05,.03,"ffcd7a")
	box(p,-.64,1.019,.208,.233,.181,.045,"ffca66").rotation.z=.06
	box(p,-.64,1.035,.234,.16,.018,.008,"6f3926").rotation.z=.16
	box(p,-.656,1.015,.234,.018,.129,.008,"6f3926")
	box(p,-.615,.96,.234,.099,.018,.008,"6f3926")
	# The enamel staff is tied to the second trunk. A pale scuff crosses the scale.
	box(p,.66,.60,.236,.278,1.43,.103,"65331c")
	box(p,.66,.60,.294,.23,1.38,.028,"ffdf9d")
	for k in 18:
		box(p,.609,.058+k*.066,.312,.128 if k%3==0 else .063,.018,.014,"ab3524" if k%3==0 else "263f40")
	box(p,.66,1.28,.269,.29,.064,.132,"295650")
	box(p,.66,.132,.331,.279,.029,.019,"fffee0")
	ball(p,.66,1.19,.314,.101,.101,.036,"ac692c")
	ball(p,.66,1.19,.333,.057,.057,.02,"392a23")
	for k in 9:
		var a=k*.71
		ball(p,-.39+.31*cos(a),.15,.27+.12*sin(a),.19,.12,.13,"93b93b")
	# Low fruiting twigs frame the bank when looking across the water.
	for x in [-1.21,-.27,.16,1.25]:
		var side=signf(x)
		var tip=Vector3(x,1.43+.13*cos(x*13.),.46)
		rod(p,Vector3(.64*side,1.32,0),tip,.052,"663922",.6)
		for j in 3:
			var f=tip+Vector3((j-1)*.098,-.065+.04*cos(j*4+x),.05*sin(j*3.7))
			ball(p,f.x,f.y,f.z,.133,.154,.147,"ff8e17" if j!=1 else "ffc12a")
			ball(p,f.x+.04,f.y+.06,f.z,.19,.047,.11,"527934" if j%2 else "91b442").rotation.z=(j-1)*.61
			ball(p,f.x-.018,f.y+.024,f.z+.065,.028,.029,.013,"ffeb95")
