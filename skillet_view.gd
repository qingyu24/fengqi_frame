extends "res://conversation_page.gd"
const Meal=preload("res://skillet_rules.gd")
const PINE=Color("103938f5")
const PAPER=Color("fff5dc")
const TEA=Color("397562")
const FOG=Color("b2e8ca")
const HONEY=Color("ffce73")
const BRICK=Color("a73925")
var h
var s
var r
var result={}
var paused=false
var selected=-1
var dragging=-1
var origin=Vector2.ZERO
var trace=Vector2.ZERO
var text=""
var tt=0.
var wait=0.
var beat=0
func open(room):
	h=room
	g=h.game
	b=g.book
	s=h.range_table
	r=s.rules
	size=Vector2(1280,800)
	mouse_filter=MOUSE_FILTER_IGNORE
	s.change("intro")
	s.start()
	wait=.55
	reset()
func reset():
	zones.clear()
	selected=-1
	s.side=-1
	dragging=-1
	finger=-2
	pressed=""
	text=""
	tt=0.
	beat=0
	if paused:
		zones.resume=Rect2(308,447,312,81)
		zones.leave=Rect2(652,447,308,81)
		queue_redraw()
		return
	if s.scene in ["intro","fire","sort","done"]:
		zones.close=Rect2(1101,31,140,65)
	match s.scene:
		"intro":zones.start=Rect2(908,656,287,83)
		"fire":zones.slow=Rect2(906,31,181,65)
		"sort":
			zones.pack=Rect2(903,675,310,86)
			zones.keep=Rect2(633,675,249,86)
		"done":zones.finish=Rect2(907,655,295,85)
	if s.scene in ["fire","sort"]:
		for j in 3:
			var p=s.xy(j)
			zones["pan"+str(j)]=Rect2(p.x-95,p.y-88,190,231)
	queue_redraw()
func note(line,duration=2.):
	text=line
	tt=duration
	queue_redraw()
func close():
	dispose()
	s.finish()
	h.skillet_ui=null
	h._close_panel()
	if not result.is_empty():
		h._say("纸袋收好。碰到哪位街坊想一起吃，就选「分一张饼」。" if result.pack else "自己的那份已装好，背包里多了一份热面包。")
	queue_free()
func back():
	if not live:return
	if paused:act("resume")
	elif s.scene in ["fire","sort"]:
		paused=true
		reset()
	elif s.scene in ["intro","done"]:close()
func act(key):
	if wait>0.:return
	if key=="close":back();return
	if key in ["leave","finish"]:close();return
	if key=="resume":
		paused=false
		reset()
		return
	if paused:return
	if key=="start":
		r.active=true
		s.change("fire")
		s.voice=-1
		reset()
		return
	if key=="slow":
		r.slow=not r.slow
		note("收了风门，三只锅都慢下来。" if r.slow else "打开风门，恢复原来的火。",1.4)
		return
	if key in ["keep","pack"] and s.scene=="sort":
		if key=="pack" and not Meal.parcel(g).is_empty():
			note("上回那份还在纸袋里，这次先留给自己。")
			return
		for cake in r.pans:
			if cake.glide>0.:note("等饼放稳再开饭。");return
		result=r.serve(g,key=="pack")
		if result.is_empty():
			note("这桌没存下。请检查存储空间再试。")
			return
		s.change("share")
		s.voice=9
		g.sounds.play("coin",-23.,.8)
		reset()
		return
	if not key.begins_with("pan"):return
	var j=int(key.right(1))
	if s.scene=="sort":
		if selected>=0 and j!=selected:exchange(selected,j)
		else:selected=j if selected!=j else -1
		s.side=selected
		return
	if s.scene!="fire":return
	match r.tap(j):
		"flip":
			g.sounds.play("turnover",-17.,.90+j*.10)
			s.jump(j)
			if r.pans[r.order[j]].face.max()<Meal.READY:note("这一面还浅。再翻回来，多烙一会儿。")
		"lift":
			g.sounds.play("ding",-20.,.88+j*.15)
			s.jump(j)
		_:pass
func exchange(a,b_index):
	if r.swap(a,b_index):
		selected=-1
		s.side=-1
		s.jump(b_index)
		g.sounds.play("turnover",-19.,1.24)
		queue_redraw()
func _notification(what):
	super._notification(what)
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and live and is_instance_valid(s):
		dragging=-1
		s.side=-1
		if s.scene in ["fire","sort"]:
			paused=true
			reset()
func _input(e):
	if not live or not visible:return
	if e is InputEventKey:
		if e.pressed and not e.echo and not paused and wait<=0.:
			if e.keycode in [KEY_1,KEY_2,KEY_3]:
				var which="pan"+str(e.keycode-KEY_1)
				if zones.has(which):act(which)
			elif e.keycode==KEY_SPACE:
				if zones.has("slow"):act("slow")
				elif zones.has("start"):act("start")
		super._input(e)
		return
	var touch=e is InputEventScreenTouch or e is InputEventScreenDrag
	var motion=e is InputEventScreenDrag or e is InputEventMouseMotion
	if not (touch or motion or e is InputEventMouseButton):return
	get_viewport().set_input_as_handled()
	if wait>0. or e.device==InputEvent.DEVICE_ID_EMULATION:return
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return
	var id=e.index if touch else -1
	var pos=get_global_transform_with_canvas().affine_inverse()*e.position
	var key=hit(pos)
	if dragging>=0:
		if id!=finger:return
		trace=pos
		if motion:return
		if e.pressed:return
		var j=dragging
		finger=-2
		dragging=-1
		s.side=-1
		if not e.canceled and key.begins_with("pan"):
			var to=int(key.right(1))
			if j==to:
				if pos.distance_to(origin)<57.:act(key)
			else:exchange(j,to)
		queue_redraw()
		return
	if motion:return
	if finger==-2 and e.pressed and key.begins_with("pan"):
		finger=id
		dragging=int(key.right(1))
		origin=pos
		trace=pos
		s.side=dragging
		return
	super._input(e)
func _process(dt):
	if not live or paused or not is_instance_valid(h):return
	dt=minf(dt,.10)
	wait=maxf(0.,wait-dt)
	tt=maxf(0.,tt-dt)
	s.step(dt)
	match s.scene:
		"intro":s.voice=3 if s.time<3. else -1
		"fire":
			if r.cooked==3:
				s.change("sort")
				s.voice=9
				reset()
		"sort":s.voice=9 if s.time<2.4 else -1
		"share":
			if s.time>1.20:
				s.change("eat")
				s.voice=-1
				beat=0
		"eat":
			if beat<4 and s.time>=[1.,1.30,2.95,3.25][beat]:
				g.sounds.play("crunch",-20.,1.12 if beat%2==0 else .86)
				beat+=1
			if s.time>4.20:s.voice=9
			if s.time>5.45:
				s.change("done")
				s.voice=3
				reset()
		"done":s.voice=3 if s.time<3. else -1
	queue_redraw()
func btn(key,label,bg,fg,px=23):
	var box=zones[key]
	_card(box.position.x,box.position.y,box.size.x,box.size.y,bg.lightened(.13) if pressed==key else bg,20)
	_text(box.position.x+10,box.get_center().y,box.size.x-20,label,px,fg,true,true)
func caption(who,line,next,action=""):
	_card(55,622,1170,151,PINE,30,Color("fff3c448"),2)
	var w=677 if action else 909
	_text(88,665,112,who,26,HONEY,false,true)
	_text(208,665,w,line,25,PAPER,false,true)
	_text(90,724,w+91,next,22,FOG)
	if action:btn(action,"生火烙饼" if action=="start" else "收拾好，起身",HONEY,PINE,25)
func pan_badge(j):
	var v=r.pans[r.order[j]]
	var base=s.xy(j)
	var x=base.x
	var y=base.y+9.
	var lit=dragging==j or selected==j
	var cue=Meal.feel(v)
	var color=HONEY if cue=="脆" else (Color("fc9672") if cue=="焦" else FOG)
	if lit or (s.scene=="fire" and not v.lift and v.face[v.down]>=Meal.READY):
		draw_arc(base,88.,0.,TAU,58,HONEY if not lit else Color.WHITE,4.,true)
	var sort=s.scene=="sort"
	var live_fire=not v.lift and not sort
	var order=Meal.label(v.item)
	if live_fire:
		# A fire on the outside edge of the pan shows its current power.
		var n=clampi(roundi(r.heat[j]*4),1,4)
		for k in 4:
			var fx=x-18+12*k
			_dot(fx,y+49,5.2,PINE)
			_dot(fx,y+49,3.5,Color("ff903d") if k<n else Color("c4c2a8"))
	_card(x-92,y+59,184,74,PINE if not lit else TEA,19,Color("fff9c673") if lit else Color.TRANSPARENT,2)
	var word=cue+" · "+order
	if live_fire:
		word="翻面" if v.face[v.down]>=Meal.READY else order
		if Meal.cooked_enough(v):word="起锅  ·  "+cue
		if v.spin>0.:word="翻面中"
		color=HONEY if v.face[v.down]>=Meal.READY else PAPER
		_text(x-85,y+80,170,word,22,color,true,true)
		# Two crusts, two tiny marks. The bottom bar is touching the fire.
		for n in 2:
			var a=v.face[v.down if n==1 else 1-v.down]
			var offset=y+99+n*16
			_card(x-70,offset,140,8,Color("568179"),4)
			if a>0.:
				_card(x-70,offset,140.*a/1.46,8,Color("fc7655") if a>=Meal.BURNT else (HONEY if a>=Meal.CRISP else FOG),4)
			for q in [Meal.READY,Meal.CRISP]:
				var p=x-70+140.*q/1.46
				_stroke(p,offset-2,p,offset+10,2,PAPER)
	else:
		_text(x-85,y+80,170,word,21,color,true,true)
		var name="已起锅"
		if sort:
			name=["何满  ·  脆","留一份","麦芽  ·  软"][j]
			if j!=1 and cue==Meal.TASTE[3 if j==0 else 9]:name+="  ✓"
		_text(x-84,y+113,168,name,19,PAPER,true)
func _draw():
	if not live or not s:return
	var scene=s.scene
	_card(36,31,319,65,PINE,20)
	_text(58,63,282,"何满面包房   /   炉边多一份",22,PAPER,true,true)
	if zones.has("close"):btn("close","起身" if scene in ["intro","done"] else "暂停",PINE,PAPER)
	if paused:
		_card(0,0,1280,800,Color("10272ca4"),0)
		_card(232,244,816,337,PAPER,32)
		_text(272,314,733,"炉火暂时收住了",34,PINE,true,true)
		_text(269,383,742,"离开会放下这桌进度。回来还能重做，不扣食材。",23,TEA,true)
		btn("resume","接着烙",PINE,PAPER)
		btn("leave","先起身",BRICK,PAPER)
		return
	if scene=="intro":
		caption("何满","我总说下一炉烤完再歇。麦芽把凳子搬来了。","你管火，我俩管吃。左边给我烙脆些，麦芽喜欢软的。","start")
	elif scene in ["fire","sort"]:
		for j in 3:pan_badge(j)
		if dragging>=0 and origin.distance_to(trace)>18.:
			draw_line(origin,trace,HONEY,4.,true)
			draw_arc(trace,18.,0,TAU,28,PAPER,4.,true)
		if scene=="fire":
			btn("slow","开大风门" if r.slow else "放慢火候",HONEY if r.slow else PINE,PINE if r.slow else PAPER)
			_card(425,32,430,62,PINE,22)
			_text(439,63,402,"何满吃脆的    ·    麦芽吃软的",22,PAPER,true,true)
			_card(165,674,950,95,PINE,25)
			var hint="下边那条是锅底这面。提示翻面或起锅时，点一下饼。"
			if r.cooked>0:hint="已起锅 %d / 3　·　拖到另一只锅上，能换火候。"%r.cooked
			_text(191,701,898,text if tt>0. else hint,23,PAPER,true,true)
			_text(191,741,898,"第一道线是熟，平均过第二道线变脆。拖动两张饼能换锅。",19,FOG,true)
		else:
			_card(60,668,1160,100,PINE,24)
			_text(87,700,505,"拖动换位，把中间这张留下。",24,PAPER,false,true)
			_text(87,739,505,"脆的给何满，软的给麦芽。选好就开饭。",20,FOG)
			btn("keep","自己留着",PAPER,PINE)
			btn("pack","装袋送街坊" if Meal.parcel(g).is_empty() else "还有一份没送",HONEY,PINE)
			if tt>0.:
				_card(392,120,497,65,PINE,20)
				_text(411,152,460,text,21,HONEY,true)
	elif scene=="share":caption("麦芽","哥，把手伸出来。","趁热吃，你坐着就好。")
	elif scene=="eat":
		if s.time<3.9:caption("麦芽","烫。嘶……还是第一口最好吃。","火小了。剩下那张，我找纸包起来。")
		else:caption("麦芽","哥，明天也一起坐着吃吧。","盘子都空了，哥哥还没起身。")
	elif scene=="done":
		var line=["火有点急。下回咱们早点把风门收小。","总有一张跟记忆里的味道一样。","外面脆，里面还热着。她那一张也正好。"][int(result.match)]
		var extra="见到街坊，选「分一张饼」。" if result.pack else "背包里多了一份热面包。"
		if result.love[0]+result.love[1]>0:extra+="　交情 +%d"%(result.love[0]+result.love[1])
		if result.stamps:extra+="　邮票 +%d"%result.stamps
		caption("何满",line,extra,"finish")
