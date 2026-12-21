extends RefCounted
# The wood and the loose sheet use the same grit as the rubbed script.
# A single R8 texture is the only dynamic asset.
const SHARED = """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D pressure : filter_linear, repeat_disable;
uniform vec3 inverse_x = vec3(1.,0.,0.);
uniform vec3 inverse_y = vec3(0.,1.,0.);
varying vec2 point;
void vertex() {
    vec3 world = vec3((MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy,1.);
    point = vec2(dot(inverse_x,world),dot(inverse_y,world));
}
float hash(vec2 q) {
    vec3 a = fract(vec3(q.xyx) * vec3(.1031,.1030,.0973));
    a += dot(a,a.yzx+33.33);
    return fract((a.x+a.y)*a.z);
}
float pulp(vec2 q) {
    vec2 p=floor(q);
    vec2 f=fract(q);
    f=f*f*(3.0-2.0*f);
    return mix(mix(hash(p),hash(p+vec2(1.,0.)),f.x),
        mix(hash(p+vec2(0.,1.)),hash(p+1.),f.x),f.y);
}
float rubbed(vec2 p) {
    return texture(pressure,(p-vec2(128.,128.))/vec2(1024.,512.)).r;
}
"""
const BOARD = """
float marble(vec2 p,vec2 c) {
    vec2 d=(p-c)/vec2(95.,39.);
    return d.y*52.*exp(-dot(d,d));
}
void fragment() {
    vec2 p=point;
    float speck=hash(floor(p));
    float mote=pulp(p*.066);
    float beam=pulp(p*vec2(.005,.008));
    // A shallow, slightly skewed sheet with a broken, feathered edge.
    vec2 q=p-vec2(640.,380.);
    q+=vec2(-q.y,q.x)*.021;
    float edge=4.*(mote-.5)+1.6*(speck-.5)+7.*(beam-.5);
    float dist=max(max(abs(q.x)-486.,abs(q.y)-218.),max(q.x-q.y-658.,q.y-q.x-674.))+edge;
    float grain=hash(floor(p*vec2(.43,.69)));
    vec3 c;
    if (dist<0.) {
        float leaf=pulp(q*vec2(.008,.02));
        float wash=clamp(.60+leaf*.24+.15*beam-length(q*vec2(.00088,.00154))-.36*exp(dist*.045),.0,1.);
        c=mix(vec3(.80,.566,.318),vec3(1.06,1.057,.882),wash);
        c+=.053*(speck-.5)+.037*(grain-.5)+.036*(mote-.5);
        c+=.019*(pulp(p*vec2(.027,.92))-.5);
        float groove=abs(q.x+34.+2.*mote);
        c+=.054*exp(-groove*.3)-.041*exp(-abs(groove-4.)*.24);
        float fox=step(.84,mote)*smoothstep(105.,205.,abs(q.y));
        c-=fox*.051+smoothstep(.989,1.,speck)*.12;
        // Carbon dust settles in the open grain, with small uninked pinholes.
        float charcoal=rubbed(p);
        float fiber=pulp(p*vec2(.022,.55));
        float depth=clamp((charcoal-.095)*(.147+.19*fiber+.13*(mote-.5)+.21*(grain-.5)+.22*(speck-.5)),0.,.6);
        c=mix(c,vec3(.096,.12,.106),depth);
        c+=.10*step(-1.55,dist);
    } else {
        float knot=marble(p,vec2(124.,436.))+marble(p,vec2(932.,101.))+marble(p,vec2(1178.,236.));
        vec2 v=vec2(p.x,p.y-knot+beam*4.+sin(.018*p.x)*3.);
        float fiber=pulp(v*vec2(.013,.64));
        float band=pulp(v*vec2(.004,.061));
        float streak=.49*band+.21*fiber+.19*beam+.12*sin(.85*v.y+band*3.7);
        c=mix(vec3(.233,.096,.066),vec3(.745,.437,.209),streak);
        c+=(speck-.5)*.059+(grain-.5)*.06;
        float seam=mod(p.y+p.x*.013+9.+mote*2.,167.);
        c*=.46+.54*smoothstep(.5,4.,seam);
        c+=.123*(1.-smoothstep(.6,2.1,abs(seam-5.)));
        c*=.52+.48*smoothstep(0.,22.,dist);
    }
    float sun=sin(p.x*.012+p.y*.009);
    c+=vec3(.092,.065,.027)*smoothstep(-.57,.7,sun+beam*.51);
    c*=1.-.37*smoothstep(.59,1.,length((p-vec2(615.,347.))/vec2(739.,536.)));
    c=mix(c,vec3(.042,.145,.129),.94*(1.-smoothstep(36.,151.,p.y)));
    c=mix(c,vec3(.042,.145,.129),.97*smoothstep(612.,699.,p.y));
    COLOR=vec4(c,1.);
}
"""
const INK = """
void fragment() {
    float grit=hash(floor(point));
    float patch=pulp(point*.22);
    float worn=pulp(point*vec2(.022,.37));
    float value=rubbed(point);
    float scuff=.37*grit+.36*patch+.27*worn;
    float ink=smoothstep(.09,.61,value+.25*(scuff-.5)) * smoothstep(.15,.45,scuff);
    COLOR.a*=mix(.075*patch,1.,ink);
}
"""
static func material_for(part:String,texture:Texture2D) -> ShaderMaterial:
	var shader=Shader.new()
	shader.code=SHARED+part
	var mat=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("pressure",texture)
	return mat
