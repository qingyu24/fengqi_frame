extends Node3D
# The same thrown profile is reused for all five vessels. Turning the clay
# keeps the glaze, the foot ring, the ink and the engraved bands together.
const INK=["195265","18426a","24553b","3c3574","74412e"]
const GLAZE=["70cbbb","78b7e0","9ac695","acaadf","ecaa7b"]
var pots=[]
var paints=[]
var applied=[-1.,-1.,-1.,-1.,-1.]

const POT="""
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform vec3 body;
uniform vec3 ink;
uniform float index;
uniform float seal;
varying vec3 p;
varying float layer;
const float pi=3.14159265;
const vec3 gold=vec3(.89,.625,.24);
const vec3 milk=vec3(1.,.962,.815);
void vertex(){
	p=VERTEX;
	layer=UV.y;
}
float stroke(float d,float w){
	return 1.-smoothstep(w-.003,w+.003,abs(d));
}
float ribbon(float u,float a,float b){
	return smoothstep(a-.004,a,u)*(1.-smoothstep(b,b+.004,u));
}
float noise2(vec2 v){
	vec3 a=fract(v.xyx*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float seg(vec2 v, vec2 a, vec2 b){
	vec2 ab=b-a;
	return length(v-a-ab*clamp(dot(v-a,ab)/dot(ab,ab),0.,1.));
}
float triangle(vec2 v,vec2 a,vec2 b,vec2 c){
	vec2 c0=b-a, c1=c-a, d=v-a;
	float det=c0.x*c1.y-c1.x*c0.y;
	vec2 r=vec2(d.x*c1.y-d.y*c1.x,d.y*c0.x-d.x*c0.y)/det;
	return smoothstep(-.015,.015,min(min(r.x,r.y),1.-r.x-r.y));
}
float motif(vec2 uv){
	float m=0.;
	if(index<.5){
		m=triangle(uv,vec2(-.58,.19),vec2(-.05,.19),vec2(-.05,-.65));
		m+=triangle(uv,vec2(.06,-.44),vec2(.06,.19),vec2(.49,.19));
		m+=ribbon(uv.y,.27,.53)*(1.-smoothstep(.83,.85,abs(uv.x)+.79*uv.y));
	}
	else if(index<1.5){
		m=triangle(uv,vec2(-.67,-.44),vec2(-.18,0.),vec2(-.67,.44));
		m+=1.-smoothstep(.467,.493,length((uv-vec2(.13,0.))*vec2(.88,1.42)));
		m-=1.-smoothstep(.058,.073,length(uv-vec2(.375,-.065)));
		m-=stroke(length(uv-vec2(.5,-.09))-.327,.016)*ribbon(uv.y,-.19,.24);
	}
	else if(index<2.5){
		for(int j=-1;j<=1;j++){
			float x=float(j);
			vec2 a=vec2(x*.33,-.30+.18*abs(x));
			m+=stroke(seg(uv,vec2(0.,.58),a),.036);
			m+=stroke(seg(uv,a,a+vec2(x*.18,-.29)),.103);
		}
	}
	else if(index<3.5){
		m=1.-smoothstep(.55,.571,length(uv));
		m-=1.-smoothstep(.525,.545,length(uv-vec2(.30,-.20)));
		m+=1.-smoothstep(.103,.126,length(uv-vec2(.354,-.256)));
	}
	else{
		m=triangle(uv,vec2(-.78,-.24),vec2(.04,.40),vec2(-.12,-.04));
		m+=triangle(uv,vec2(-.11,.02),vec2(.69,-.44),vec2(.03,.42));
		m+=triangle(uv,vec2(.69,-.44),vec2(.76,-.31),vec2(.33,-.19));
	}
	return clamp(m,0.,1.);
}
void fragment(){
	vec2 q=p.xz;
	float r=length(q);
	float a=atan(q.y,q.x+0.00001);
	float y=p.y;
	float u=sin(5.*a+index*1.42);
	float blotch=.4*cos(p.x*28.+3.*sin(p.y*9.))+.25*sin(p.z*22.+sin(18.*p.x))+.35*cos(a*4.+p.y*13.);
	float tooth=noise2(floor((q+p.y*.24)*197.));
	float wobble=.004*blotch+.003*tooth;
	vec3 col=mix(body,milk,.33+.17*blotch);
	if(layer<.41){
		// Exposed unglazed biscuit at the foot, with a slightly darker impressed die.
		col=vec3(.94,.841,.669)+.045*blotch;
		if(r<.33){
			col=mix(milk,body,.1+.13*blotch);
			float ring=stroke(r-.275,.006)+stroke(r-.265,.002);
			col=mix(col,ink,ring*.5);
			if(seal>.01){
				float shape=motif(vec2(p.x,-p.z)*3.62);
				float s=stroke(r-.222+wobble*.35,.009)+shape;
				col=mix(col,ink*.78,clamp(s,0.,1.)*seal*(.882+.115*tooth));
			}else{
				col=mix(col,ink,.14*stroke(r-.215,.004)*smoothstep(-.35,.22,sin(a*19.)));
			}
		}
		if(r>.327)col*=.85+.09*smoothstep(.34,.382,r)+.06*tooth;
	}
	else if(layer<.75){
		// A border of scalloped waves and a row of individual brushwork seals.
		float v=y+wobble;
		float arc=abs(fract(a*8./pi+.5)-.5);
		float wave=v+.25-.115*sqrt(max(0.,1.-pow(arc*1.96,2.)));
		col=mix(col,ink,.77*(1.-smoothstep(.006,.013,wave)));
		col=mix(col,milk,.86*stroke(wave+.018,.005));
		col=mix(col,gold,stroke(v+.274,.009));
		float x=fract(a*4./pi+.5)-.5;
		vec2 uv=vec2(x*.689,.077-v);
		float d=length(uv);
		float petal=length(uv*vec2(1.07,1.));
		float halo=petal+.008*cos(atan(uv.y,uv.x+.00001)*9.);
		col=mix(col,ink,.91*(1.-smoothstep(.219,.226,halo)));
		col=mix(col,milk,.93*(1.-smoothstep(.199,.207,d)));
		col=mix(col,gold,.93*stroke(d-.182,.006));
		if(d<.18)col=mix(col,ink,.98*motif(uv*5.1));
		float vine=stroke(v-(.066+.097*cos(8.*a)),.007)*smoothstep(.202,.23,d);
		col=mix(col,ink,.8*vine);
		float leaf=length(vec2(abs(uv.x)-.285,.123-abs(uv.y)) * vec2(.69,1.32));
		col=mix(col,ink,.82*(1.-smoothstep(.034,.041,leaf)));
		col=mix(col,ink,.9*(stroke(v-.308,.014)+stroke(v-.35,.005)));
		col=mix(col,gold,stroke(v-.334,.008));
		if(v>.36)col=mix(col,ink,.65);
		if(v>.41)col=mix(col,gold,.94);
	}else{
		// Ivory well, hand-painted rings at the lip.
		col=mix(milk,body,.12+.45*smoothstep(.3,.92,r)+.083*blotch);
		col*=.86+.14*smoothstep(-.29,.15,y);
		col=mix(col,ink,.9*(stroke(r-.244,.01)+stroke(r-.26,.005)+.81*motif(vec2(q.x,q.y)*3.45)));
		col=mix(col,ink,.78*(stroke(y-.331,.011)+stroke(y-.30,.004)));
		if(y>.40)col=mix(col,gold,.94);
	}
	col*=.975+.033*tooth+.013*sin(y*374.+u);
	vec3 n=normalize(NORMAL);
	if(n.z<0.)n=-n;
	vec3 l=normalize(vec3(-.55,.75,.69));
	float light=max(dot(n,l),0.);
	float fres=pow(1.-clamp(n.z,0.,1.),3.);
	vec3 refl=reflect(vec3(0.,0.,-1.),n);
	float spec=pow(max(0.,refl.x*-.576+refl.y*.575+refl.z*.581),29.);
	float spec2=pow(max(0.,dot(refl,normalize(vec3(.9,.14,.28)))),21.);
	float window=(1.-smoothstep(.15,.169,abs(refl.x+.61)))*(1.-smoothstep(.32,.363,abs(refl.y-.33)));
	window*=smoothstep(.009,.028,abs(refl.y-.348))*smoothstep(.014,.032,abs(refl.x+.56));
	float shine=layer<.41?.11:1.;
	col*=vec3(.634,.705,.733)+light*vec3(.50,.414,.353);
	col+=shine*(vec3(.9,1.,1.)*(.265*spec2+.196*fres)+vec3(1.,.959,.81)*(.36*spec+.48*window));
	col=clamp(col,vec3(.001),vec3(1.));
	ALBEDO=OUTPUT_IS_SRGB?col:pow(col,vec3(2.2));
}
"""

func build(lite):
	var cam=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=8.
	cam.position=Vector3(0,0,16)
	add_child(cam)
	cam.current=true
	var mesh=_throw(76 if lite else 128)
	var shader=Shader.new()
	shader.code=POT
	for i in 5:
		var m=ShaderMaterial.new()
		m.shader=shader
		m.set_shader_parameter("body",Vector3(Color(GLAZE[i]).r,Color(GLAZE[i]).g,Color(GLAZE[i]).b))
		m.set_shader_parameter("ink",Vector3(Color(INK[i]).r,Color(INK[i]).g,Color(INK[i]).b))
		m.set_shader_parameter("index",float(i))
		var pot=MeshInstance3D.new()
		add_child(pot)
		pot.mesh=mesh
		pot.material_override=m
		pot.visible=false
		pots.append(pot)
		paints.append(m)

func set_pot(i,at,s,tilt,yaw,stamp):
	var p=pots[i]
	p.visible=true
	p.position=Vector3((at.x-640.)*.01,(400.-at.y)*.01,0.)
	p.basis=Basis(Vector3.RIGHT,tilt)*Basis(Vector3.UP,yaw)*Basis.from_scale(Vector3.ONE*(s*.01))
	if applied[i]!=stamp:
		paints[i].set_shader_parameter("seal",float(stamp))
		applied[i]=stamp

func _throw(n):
	# Outer wall, rounded rim and concave interior form one continuous surface.
	var profile=[Vector2(.00001,-.369),Vector2(.216,-.369),Vector2(.296,-.369),Vector2(.325,-.372),Vector2(.332,-.391),Vector2(.332,-.427),Vector2(.343,-.446),Vector2(.379,-.446),Vector2(.397,-.437),Vector2(.4,-.392),Vector2(.418,-.362),Vector2(.518,-.329),Vector2(.603,-.286),Vector2(.71,-.219),Vector2(.802,-.132),Vector2(.875,-.022),Vector2(.921,.082),Vector2(.955,.205),Vector2(.978,.333),Vector2(.999,.396),Vector2(1.,.414),Vector2(.991,.431),Vector2(.976,.44),Vector2(.961,.431),Vector2(.955,.41),Vector2(.934,.347),Vector2(.902,.214),Vector2(.87,.093),Vector2(.818,-.024),Vector2(.756,-.118),Vector2(.659,-.21),Vector2(.554,-.264),Vector2(.458,-.289),Vector2(.316,-.308),Vector2(.122,-.314),Vector2(.00001,-.315)]
	var positions=PackedVector3Array()
	var normals=PackedVector3Array()
	var uvs=PackedVector2Array()
	var indices=PackedInt32Array()
	for j in profile.size():
		var a=profile[j]
		var delta=(profile[mini(profile.size()-1,j+1)]-profile[maxi(0,j-1)]).normalized()
		var layer=0. if j<10 else (.6 if j<=22 else 1.)
		for k in n:
			var t=TAU*k/n
			var axis=Vector3(cos(t),0.,sin(t))
			positions.append(axis*a.x+Vector3.UP*a.y)
			normals.append(axis*delta.y-Vector3.UP*delta.x)
			uvs.append(Vector2(t,layer))
			if j>0:
				var left=(j-1)*n+k
				var right=(j-1)*n+((k+1)%n)
				indices.append_array(PackedInt32Array([left,right,right+n,left,right+n,left+n]))
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=positions
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uvs
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

