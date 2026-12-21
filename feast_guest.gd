extends "res://residents_actor.gd"
# Neighbours leave their tools at the door.
func _gear(_mesh):pass

func dine(t,stand,engage):
	var f=t+index*2.13
	var busy=.5+.5*sin(f*1.61)
	var breath=sin(f*2.42)
	var blink=clampf(absf(fposmod(f+1.05,3.74)-.584)*15.,.055,1.)
	var laugh=smoothstep(.58,.88,sin(f*1.38))
	var wave=engage*(.836+.161*sin(t*5.2))
	var lift=sin(f*6.77)*.023*laugh
	for eye in eyes:rig.set_bone_pose_scale(eye,Vector3(1,blink,1))
	rig.set_bone_pose_position(hips,Vector3(.008*breath,lerpf(.586,.511,stand),0.))
	_rotate(chest,.091+.025*breath-.13*laugh,.086*sin(f*1.72),.037*breath)
	_rotate(head,-.253+.112*sin(f*.92)-laugh*.115+.034*sin(f*10)*laugh,.197*sin(f*.78)+.04*busy,.057*breath)
	for k in 2:
		var s=2*k-1
		var a=lerpf(-1.425,.024*s,stand)
		_rotate(legs[k][0],a,.063*s,.021*s)
		_rotate(legs[k][1],-a+.122*(1.-stand)*sin(f*3.5+k))
		_rotate(legs[k][2],.074*breath)
		var high=wave if k==0 else 0.
		var up=.095*busy+.149*laugh
		_rotate(arms[k][0],-.997-up+.669*high,.049*s,.323*s+s*(1.862+.325*sin(t*11.))*high)
		_rotate(arms[k][1],-.993-laugh*.51-.165*busy+.742*high)
		_rotate(arms[k][2],.53,0.,lift)
