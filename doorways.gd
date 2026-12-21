extends RefCounted

# id, district, doorstep (metres in district), display name, memento.
const DOORS=[
	["home","A",-4.,-1.61,"农舍","桌沿刻着两道量身高的短线。"],
	["mill","A",2.58,-6.41,"风车磨坊","旧面粉袋还缝着一片风车叶。"],
	["post","B",-5.99,-2.30,"邮局","寄往岛外的第一张邮票。"],
	["oven","B",-1.82,-2.22,"面包房","麦芽用纸包好一块面包边。"],
	["store","B",4.45,-2.32,"杂货铺","一张赊账单，末尾写着已清。"],
	["grove","C",-2.31,-2.27,"护林屋","白鹭的羽毛夹在迁徙记录里。"],
	["orchard","D",-3.81,-2.26,"果园小屋","七号树的木牌上有一圈年轮。"],
	["bell","E",.86,-2.32,"钟楼","一张写着潮时的旧乐谱。"],
	["arcade","E",5.22,-2.29,"游戏屋","磨平了字的木头游戏币。"],
	["port","F",-6.08,-2.34,"渔具屋","一段旧鱼线被编成了手绳。"],
	["kiln","G",-6.25,-2.35,"陶坊","一块试釉片，颜色像雨后的海。"],
	["dam","I",-3.35,-2.24,"闸门值房","墙上钉着一张褪色的值班表。"],
	["dam","I",3.35,-2.24,"东闸门",""]]
const COUNT=12
var list=[]
func _init():
	for row in DOORS:
		list.append({"room":row[0],"zone":row[1],"pos":Vector3(row[2],1.09 if row[0]=="mill" else .04,row[3]),"title":row[4],"target":"door","node":null,"npc":null})

func first_visit(g,room):
	var history=g.story.get("guestbook",{}).duplicate()
	if history.has(room):return ""
	var stamps=g.story.stamps
	history[room]=g.day
	var n=history.size()
	if n%3==0:g.story.stamps+=1
	g.story["guestbook"]=history
	if not g.save_game():
		history.erase(room)
		g.story.stamps=stamps
		return "这次串门未保存，请重试"
	return "串门手记    %d / 12"%n+("     收到邮票 × 1" if n%3==0 else "     新增一条见闻")

func page(book):
	book.wipe()
	book.sheet()
	var visits=book.state.get("guestbook",{})
	book.label("手账    /    串门手记",112,88,456,51,25,book.TEAL)
	book.label("到访   %d / 12      ·      每拜访三处新家，收到一张邮票"%visits.size(),477,87,550,55,18,book.RED)
	for i in COUNT:
		var x=108+(i%3)*359
		var y=158+(i/3)*122
		var row=DOORS[i]
		var done=visits.has(row[0])
		book.blank(x,y,344,111,Color("e1ecd1" if done else "f3e3c1"),17)
		book.label(row[4],x+16,y+8,163,34,23,book.TEAL)
		book.label("第 %d 天到访"%int(visits[row[0]]) if done else book.area(row[1])[1],x+16,y+40,161,30,16,book.HINT)
		book.label(row[5] if done else "到访后，记下一件小事。",x+16,y+71,317,33,16,book.INK)
		book.button("标出位置",x+213,y+12,116,50,walk.bind(book,i),not done,18)
	book.label("标出门牌，沿途可以随时改道。",115,657,547,49,19,book.HINT)
	book.button("原野拾信  %d / 6"%book.state.get("scraps",{}).size(),692,650,224,61,book.game.bay.letters.shelf,true,20)
	book.button("返回手账",935,650,220,61,book.open_page.bind(7),false,20)

func walk(book,i):
	book.close()
	book.game.bay.mark_point(list[i])
