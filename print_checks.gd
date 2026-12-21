extends RefCounted
const Book=preload("res://print_book.gd")
const Paper=preload("res://print_paper.gd")
const View=preload("res://print_view.gd")
var g
var b
var slot="user://qa_print_%d.json"%OS.get_process_id()
var bad="user://qa_no_print_%d/fail.json"%OS.get_process_id()
func frames(n=2):
	for k in n:await g.get_tree().process_frame
func sale(i,j):
	return {"who":i,"item":Book.D.IDS[j],"day":7,"gold":71,"time":521,"level":0,"note":"正好","heard":false}
func proof(r,ink):
	var p=r.duplicate()
	p.merge({"stamp":0,"turn":3,"x":55,"y":345,"map":str(ink).repeat(4000)})
	return p
func tap(v,key):
	var at=v.zones[key].get_center()
	b.send_finger(5,at,"down")
	b.send_finger(5,at,"up")
func run(book):
	if not OS.has_feature("editor"):return
	b=book
	g=b.game
	g.set_process(false)
	g.sounds.enabled=false
	g.save_path=slot
	g.story.m=3
	g.story.choices=[0,0,0]
	g.story.minimal=true
	g.mobile_ui=true
	g.day=8
	assert(Book.pages(g).is_empty() and Book.orders(g,"oven").is_empty())
	var old_money=g.gold
	var old_cargo=g.cargo
	var all=[]
	for i in 12:all.append(sale(i,i%10))
	g.story.stoop={"receipts":all}
	var raw=JSON.stringify(all)
	all=JSON.parse_string(raw)
	g.story.stoop.receipts=all
	for i in 12:
		var r=all[i]
		var p=proof(r,2)
		assert(r in Book.orders(g,Book.room(i)))
		assert(not Book.store(g,p,"home"))
		assert(not Book.store(g,p,"arcade"))
		assert(Book.store(g,p,Book.room(i)))
		assert(Book.pages(g).size()==i+1)
		assert(Book.pages(g)[0].who==i)
	var shelf=Book.pages(g)
	g.story.woodcuts=[]
	g.restore()
	assert(Book.pages(g)==JSON.parse_string(JSON.stringify(shelf)) and Book.pages(g).size()==12)
	shelf=Book.pages(g)
	assert(g.cargo==old_cargo and g.gold==old_money)
	assert(g.story.stoop.receipts==all)
	print("PRINT_STATE_OK 12 people, 10 buildings, JSON save and load, old balance")
	var bad_data=[true,{},null,{"item":"berry"},proof(all[0],0),proof(all[1],4),proof(all[2],1),proof(all[3],1)]
	bad_data[6].x=622
	bad_data[7].map="0".repeat(123)
	for invalid in bad_data:assert(not Book.valid_page(invalid))
	g.story.woodcuts=bad_data+shelf+shelf
	assert(Book.pages(g)==shelf)
	g.story.woodcuts=shelf
	var plate=Paper.new()
	b.add_child(plate)
	for i in 12:
		for j in 10:
			plate.reset(sale(i,j))
			assert(plate.area==0)
			plate.dab(Vector2(1,46),Vector2(639,46),2)
			assert(not plate.complete and plate.area>680)
			plate.stamp_at(Vector2(674,-11))
			assert(plate.imprint.x==585 and plate.imprint.y==55)
			assert(not Book.valid_page(plate.export_page()))
			for y in range(113,400,73):plate.dab(Vector2(0,y),Vector2(639,y),1)
			var saved=plate.export_page()
			assert(Book.valid_page(saved))
			plate.reset(saved)
			assert(saved==plate.export_page())
			var lines={}
			for tone in 4:
				saved.map=str(tone).repeat(1280)+"1".repeat(2720)
				assert(Book.valid_page(saved))
				lines[Book.response(saved)]=true
			assert(lines.size()==4)
	plate.queue_free()
	print("PRINT_INK_OK 120 combinations, 480 reactions, import and edge bounds")
	var old=g.market_snapshot()
	g.save_path=bad
	assert(not Book.store(g,shelf[5]) and g.market_snapshot()==old)
	assert(not Book.store(g,proof(all[3],3),"oven") and g.market_snapshot()==old)
	g.save_path=slot
	assert(Book.store(g,shelf[5]))
	assert(Book.pages(g)[0]==shelf[5])
	assert(Book.store(g,proof(all[3],3),"oven") and Book.pages(g).size()==12)
	assert(Book.find(g,3).map.begins_with("3"))
	g.story.stoop.receipts=[{"item":"","who":3,"day":8,"gold":0},sale(2,0)]
	assert(Book.orders(g,"oven").is_empty() and not Book.store(g,proof(all[3],2),"oven"))
	assert(Book.pages(g).size()==12)
	print("PRINT_ROLLBACK_OK no arbitrary sale, expired ticket, refused sale, failed save, rehang")
	g.story.stoop.receipts=all
	b.enter_house("oven")
	await frames()
	var h=b.active
	assert(h.has_node("PrintSample") and h.print_orders.size()==2)
	h._interact(h.points.size()-1)
	var v=h.impression
	await frames()
	tap(v,"stamp")
	assert(v.mode=="rub" and not v.prompt.is_empty())
	var at=View.CARD.position+Vector2(25,25)
	b.send_finger(3,at,"down")
	var before=v.sheet.area
	tap(v,"close")
	b.send_finger(5,at+Vector2(550,40),"drag")
	assert(v.sheet.area==before and v.paper_down)
	b.send_finger(3,at+Vector2(655,51),"drag")
	v._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(v.finger==-2 and not v.paper_down)
	v._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	assert(v.sheet.area>before)
	tap(v,"next")
	assert(v.confirm=="next" and v.row==0)
	tap(v,"stay")
	tap(v,"undo")
	assert(v.sheet.area==0 and not v.changed)
	for y in range(42,500,84):
		var right=View.CARD.position+Vector2(798,y)
		b.send_finger(4,View.CARD.position+Vector2(1,y),"down")
		b.send_finger(4,right,"drag")
		b.send_finger(4,right,"up")
	tap(v,"stamp")
	tap(v,"keep")
	assert(v.mode=="seal" and not v.prompt.is_empty())
	b.send_finger(4,at,"down")
	b.send_finger(4,at,"up")
	tap(v,"red2")
	tap(v,"rotate")
	tap(v,"keep")
	assert(v.confirm=="keep")
	g.save_path=bad
	tap(v,"accept")
	assert(v.mode=="seal" and "保存失败" in v.prompt and Book.find(g,3).map.begins_with("3"))
	g.save_path=slot
	tap(v,"keep")
	tap(v,"accept")
	assert(v.mode=="saved" and int(Book.find(g,3).stamp)==2)
	tap(v,"finish")
	assert(not h._panel_open())
	h._exit()
	await frames(8)
	assert(not is_instance_valid(b.active))
	print("PRINT_TOUCH_OK actual room, two fingers, focus, change sheet, undo, replace, retry")
	for ext in ["",".bak",".tmp"]:
		if FileAccess.file_exists(slot+ext):DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+ext))
	g.get_tree().quit()
