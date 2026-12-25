"""togl.py SHADER.gdshader RENDERER OUTDIR SCENES.json : the shader's own vertex()+fragment() as plain OpenGL 4.5 (no engine lighting), one .vert/.frag per scene.
`sub` [[regex, text]] changes the source first (before/after tests). A scene is {"name":{"px":metres per pixel,"set":{uniform:glsl text},"v":{"attribute":glsl text}}}. The full-screen triangle is a flat floor seen from above
(object space x,z metres round 0; y 0). The camera hangs `eye` metres above. Built-ins become globals; outputs go to two targets."""
import os
import re
import sys

sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
BI_V='''float fake_d(float x){return x;} vec2 fake_d(vec2 x){return x;} vec3 fake_d(vec3 x){return x;}
vec3 VERTEX=vec3(0),NORMAL=vec3(0,1,0),TANGENT=vec3(1,0,0),BINORMAL=vec3(0,0,1); vec2 UV=vec2(0),UV2=vec2(0); vec4 COLOR=vec4(1),CUSTOM0=vec4(0),CUSTOM1=vec4(0),CUSTOM2=vec4(0),CUSTOM3=vec4(0),INSTANCE_CUSTOM=vec4(0),POSITION=vec4(0);
mat4 MODEL_MATRIX=mat4(1),VIEW_MATRIX=mat4(1),INV_VIEW_MATRIX=mat4(1),PROJECTION_MATRIX=mat4(1),INV_PROJECTION_MATRIX=mat4(1),MODELVIEW_MATRIX=mat4(1),MAIN_CAM_INV_VIEW_MATRIX=mat4(1); mat3 MODEL_NORMAL_MATRIX=mat3(1),MODELVIEW_NORMAL_MATRIX=mat3(1); vec3 CAMERA_POSITION_WORLD=vec3(0),CAMERA_DIRECTION_WORLD=vec3(0,-1,0),NODE_POSITION_WORLD=vec3(0),NODE_POSITION_VIEW=vec3(0); vec2 VIEWPORT_SIZE=vec2(1280,720); float POINT_SIZE=1.; int VIEW_INDEX=0,INSTANCE_ID=0,VERTEX_ID=0; bool OUTPUT_IS_SRGB=false; float ROUGHNESS=1.;
'''
BI_F=BI_V.replace('vec4 COLOR','vec3 VIEW=vec3(0,0,1),ALBEDO=vec3(0),EMISSION=vec3(0),NORMAL_MAP=vec3(.5,.5,1),LIGHT_VERTEX=vec3(0),BACKLIGHT=vec3(0),BENT_NORMAL_MAP=vec3(0); vec2 SCREEN_UV=vec2(0),POINT_COORD=vec2(0),ALPHA_TEXTURE_COORDINATE=vec2(0); vec4 FRAGCOORD=vec4(0),FOG=vec4(0),IRRADIANCE=vec4(0),RADIANCE=vec4(0); float ALPHA=1.,METALLIC=0.,SPECULAR=.5,AO=1.,AO_LIGHT_AFFECT=0.,RIM=0.,RIM_TINT=.5,CLEARCOAT=0.,CLEARCOAT_ROUGHNESS=0.,ANISOTROPY=0.,NORMAL_MAP_DEPTH=1.,SSS_STRENGTH=0.,ALPHA_SCISSOR_THRESHOLD=0.,ALPHA_HASH_SCALE=1.,ALPHA_ANTIALIASING_EDGE=0.,DEPTH=0.,PREMUL_ALPHA_FACTOR=1.; bool FRONT_FACING=true; vec4 COLOR')
TY=r'(?:(?:highp|mediump|lowp)\s+)?(\w+)'
def convert(flat,scene,stage):
    t=re.sub(r'^\s*(shader_type|render_mode|stencil_mode)\b[^;]*;','',flat,flags=re.M)
    t=re.sub(r'^\s*group_uniforms[^;]*;','',t,flags=re.M)
    for a,b in scene.get('sub',[]):
        t,n=re.subn(a,lambda m,b=b:b,t,flags=re.S|re.M)
        if not n: raise SystemExit('substitution found nothing: '+a)
    sets=dict(scene.get('set',{})); known=set()
    def uni(m):
        body=m[2]; d=re.match(r'\s*'+TY+r'\s+(\w+)\s*(\[[^\]]*\])?\s*(?::[^=]*)?(=.*)?$',body,re.S)
        if not d: raise SystemExit('uniform? '+body)
        ty,name,arr,val=d.groups(); known.add(name)
        if name in sets: val='= '+str(sets[name])
        if 'sampler' in ty: val=''; ty={'samplerExternalOES':'sampler2D'}.get(ty,ty)
        return 'uniform %s %s%s %s;'%(ty,name,arr or '',val or '')
    t=re.sub(r'^\s*(global\s+|instance\s+)?uniform\s+([^;]*);',uni,t,flags=re.M)
    miss=[k for k in sets if k not in known]
    if miss: print('  not a uniform here:',miss,file=sys.stderr)
    loc=[0]
    def var(m):
        flat_=bool(re.search(r'\bflat\b',m[1])); r=re.sub(r'\b(flat|smooth)\b','',m[1]).strip()
        ty=re.match(TY,r)[1]; name=re.search(r'(\w+)\s*(\[[^\]]*\])?\s*$',r); n=int(re.search(r'\d+',name[2])[0]) if name[2] else 1
        s='layout(location=%d) %s %s %s %s%s;'%(loc[0],'flat' if flat_ or ty in('int','uint','ivec2') else '', 'out' if stage=='v' else 'in',ty,('' if stage=='v' else 'in_')+name[1],name[2] or '')
        loc[0]+=n*{'mat3':3,'mat4':4,'mat2':2}.get(ty,1)
        if stage=='f': s+=' %s %s%s;'%(ty,name[1],name[2] or ''); copies.append('%s=in_%s;'%(name[1],name[1]))
        return s
    copies=[]
    t=re.sub(r'^\s*varying\s+([^;]*);',var,t,flags=re.M)
    def cut(t,fn):
        m=re.search(r'^void %s\(\)\s*\{'%fn,t,re.M)
        if not m: return t
        i=m.end(); d=1
        while d: d+=(t[i]=='{')-(t[i]=='}'); i+=1
        return t[:m.start()]+t[i:]
    t=cut(t,'fragment' if stage=='v' else 'vertex'); t=cut(t,'light')
    t=re.sub(r'\bCUSTOM0\b','CUSTOM0',t)
    t=re.sub(r'\b(packed|cast|patch|sample|subroutine|common|active|filter|input|output|shared)\b',r'\1_',t)
    if stage=='v': t=re.sub(r'\b(dFdx|dFdy|fwidth)(Coarse|Fine)?\s*\(',r'fake_d(',t)
    head='#version 450\n#define TIME 100.0\n#define PI 3.14159265358979\n#define TAU 6.28318530717959\n#define E 2.71828182845905\n'
    eye=float(scene.get('eye',22.0)); px=float(scene['px'])
    if stage=='v':
        main='layout(location=30) out vec3 at_view;\nvoid main(){ vec2 c=vec2(gl_VertexID==1?3.:-1.,gl_VertexID==2?3.:-1.); VERTEX=vec3(c.x*%g,0.,-c.y*%g); UV=c*.5+.5; UV2=UV; mat4 cam=mat4(vec4(1,0,0,0),vec4(0,0,-1,0),vec4(0,1,0,0),vec4(0,%g,0,1)); INV_VIEW_MATRIX=cam; VIEW_MATRIX=inverse(cam); CAMERA_POSITION_WORLD=cam[3].xyz; MODELVIEW_MATRIX=VIEW_MATRIX; vec3 w=VERTEX; %s\n%s gl_Position=vec4(c,0.,1.); at_view=(VIEW_MATRIX*vec4(w,1.)).xyz; }\n'%(px*640,px*360,eye,' '.join('%s=%s;'%kv for kv in scene.get('v',{}).items()),'vertex();' if re.search(r'^void vertex\(\)',t,re.M) else '')
        return head+BI_V+t+main
    main='layout(location=30) in vec3 at_view; layout(location=0) out vec4 o0; layout(location=1) out vec4 o1;\nvoid main(){ %s mat4 cam=mat4(vec4(1,0,0,0),vec4(0,0,-1,0),vec4(0,1,0,0),vec4(0,%g,0,1)); INV_VIEW_MATRIX=cam; VIEW_MATRIX=inverse(cam); CAMERA_POSITION_WORLD=cam[3].xyz; VERTEX=at_view; VIEW=normalize(-at_view); NORMAL=(VIEW_MATRIX*vec4(0,1,0,0)).xyz; TANGENT=(VIEW_MATRIX*vec4(1,0,0,0)).xyz; BINORMAL=(VIEW_MATRIX*vec4(0,0,-1,0)).xyz; FRAGCOORD=gl_FragCoord; SCREEN_UV=gl_FragCoord.xy/VIEWPORT_SIZE; UV=SCREEN_UV; UV2=UV; %s\n fragment(); o0=vec4(ALBEDO+EMISSION+BACKLIGHT,ALPHA); o1=vec4(NORMAL+NORMAL_MAP*NORMAL_MAP_DEPTH,ROUGHNESS+SPECULAR+AO+METALLIC); }\n'%(' '.join(copies),eye,' '.join('%s=%s;'%kv for kv in scene.get('f',{}).items()))
    return head+BI_F+t+main
