extends RefCounted
const FIELD=preload("res://fishing_water.gd")
const TEST=preload("res://coast_qa.gd")
func run(b):
	if not OS.has_feature("editor"):return
	var g=b.game
	var bay=g.bay
	g.save_path="user://qa_tidal_19.json"
	g.mobile_ui=true
	g.sounds.enabled=false
	bay.teleport("A")
	var places=TEST.LIST.duplicate()
	g.story.controls="stick"
	if g.showcase:
		var tree=b.get_tree()
		for area in bay.PLACES:
			if area!="A":bay.district(area)
		for spot in places:
			assert(bay.walk_water(spot))
			b.walk_to_next_room()
			var p=b.active
			assert(p.live_bank)
			for i in 16:p._process(.04)
			if "--zoom20" in OS.get_cmdline_user_args():
				p.shore.top_view=true
				p.set_process(false)
				for j in 28:p._process(.04)
				for corner in [Vector2.ZERO,Vector2.ONE,Vector2.RIGHT,Vector2.DOWN]:
					var q=p.shore.project(corner)
					assert(Rect2(55,163,1170,367).has_point(q))
					assert(p.shore.at(q).distance_to(corner)<.001)
			await b.capture("bank"+str(places.find(spot)))
			print("BANK ",places.find(spot)," ",p.location.name," ",p.shore.field.patch.size," ",p.shore.distance," ",p.shore.pitch)
			p._close()
			await tree.process_frame
			await tree.process_frame
			assert(not g.locked)
			g.update_camera(1.)
		print("WORLD_BANK_OK")
		tree.quit()
		return
	if "--grid19" in OS.get_cmdline_user_args():
		scan(bay)
		b.get_tree().quit()
		return
	var total=0
	var maximum=0
	for point in places:
		var data=bay.coast.approach(bay,Vector2.ZERO,point)
		assert(not data.is_empty())
		var a=FIELD.new()
		var start=Time.get_ticks_usec()
		var ok=a.setup(bay.coast,data)
		var cost=Time.get_ticks_usec()-start
		total+=cost
		maximum=maxi(maximum,cost)
		print(data.name," ",ok," ",a.patch.size," ",cost,"us off ",a.adjusted)
		if ok:
			for i in 41:
				for j in 20:
					var q=a.world(Vector2(i/40.,j/19.))
					var u=Vector2(q.x,q.z)
					if not bay.coast.wet(u):print("DRY ",u)
					assert(bay.coast.wet(u))
	print("BANKS tested ",places.size()," avg ",total/places.size()," max ",maximum)
	b.get_tree().quit()

func scan(bay):
	var coast=bay.coast
	var rng=RandomNumberGenerator.new()
	rng.seed=190113
	var total=0
	var missing=0
	var dry=0
	var moved=0
	var count=0
	var begin=Time.get_ticks_usec()
	var warning=0
	var step=1. if "--full19" in OS.get_cmdline_user_args() else (.5 if "--fine19" in OS.get_cmdline_user_args() else 2.5)
	for i in ceili(82/step):
		for j in ceili(66/step):
			var hit=Vector2(i*step-16.+.37,j*step-33.+.42)
			if not coast.wet(hit):continue
			var origin=bay.PLACES[bay.PLACES.keys()[rng.randi_range(0,7)]]
			var data=coast.approach(bay,origin,hit)
			if data.is_empty():
				print("NO PATH ",hit)
				missing+=1
				continue
			var a=FIELD.new()
			if not a.setup(coast,data):
				if warning<6:print("NO POOL ",data)
				warning+=1
				continue
			if a.adjusted:moved+=1
			total+=1
			for h in 17:
				for v in 13:
					var pos=a.world(Vector2(h/16.,v/12.))
					if not coast.wet(Vector2(pos.x,pos.z)):
						if dry<3:print("DRY ",data.name," ",hit," ",pos)
						dry+=1
					count+=1
	print("GRID19 ",total," samples ",count," missing ",missing," no pool ",warning," dry ",dry," moved ",moved," time ",(Time.get_ticks_usec()-begin)/1e6)
