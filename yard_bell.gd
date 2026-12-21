extends RefCounted
const Stories=preload("res://yard_stories.gd")
const COLORS=[["e6442b","ffbc40"],["52aba1","f09870"],["65ac3a","238f9c"],["496ebc","af587a"]]
const TUNES=[[[0,4,7,12],[7,4,2,0]],[[0,7,4,2],[4,9,7,4]],[[4,7,9,12],[12,9,4,7]],[[0,0,7,9],[9,4,2,0]]]
var tassel
var age=9.
var index=0
var tune=[]
var at=0

func select(c,bell):
	age=9.
	tune=[]
	if is_instance_valid(tassel):tassel.free()
	var r=c.life.birds[c.index]
	if Stories.stage(r)!=3:return
	var k=int(r.street_choice)
	index=c.index
	var g=c.game
	tassel=g.group(bell)
	var col=COLORS[index][k]
	g.rod(tassel,Vector3(0,-.25,0),Vector3(0,-.402,0),.018,"764026")
	g.ball(tassel,0,-.355,0,.069,.065,.069,"fad165")
	g.box(tassel,0,-.55,0,.154,.326,.022,"ffd687")
	g.box(tassel,0,-.55,.011,.134,.299,.018,col)
	for side in [-1,1]:
		g.ball(tassel,side*.025,-.52,.026,.044,.092,.015,"fff8ca").rotation.z=side*-.53
	g.ball(tassel,0,-.60,.026,.036,.038,.016,"fff8ca")
	for j in 3:g.box(tassel,(j-1)*.047,-.748,0,.033,.123-.025*j,.015,col)
	g.batch(tassel)

func play(c):
	var r=c.life.birds[c.index]
	if Stories.stage(r)!=3 or age<.3:return
	var k=int(r.street_choice)
	tune=TUNES[c.index][k]
	at=0
	age=0.
	c._notice(Stories.ECHO[c.index][k])

func step(c,bell):
	if is_instance_valid(tassel):
		tassel.rotation.z=.09*sin(c.elapsed*3.1)+.4*sin(age*14.)*exp(-age*2.)
	if at<tune.size() and age>=[.0,.226,.53,.89][at]:
		c.game.sounds.play("glass_sea",-17.,pow(2.,tune[at]/12.))
		at+=1
	bell.rotation.z+=.42*sin(age*14.)*exp(-age*2.)
