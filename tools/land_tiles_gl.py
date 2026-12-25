import ctypes as C
import os
import re
import subprocess
import sys
import time

import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")


_names='''CreateShader:I:I ShaderSource::IiPP CompileShader::I GetShaderiv::IIP GetShaderInfoLog::IiPP CreateProgram:I: AttachShader::II LinkProgram::I GetProgramiv::IIP GetProgramInfoLog::IiPP
UseProgram::I GetActiveUniform::IIiPPPP GetUniformLocation:i:IP DrawArrays::Iii Finish:: Viewport::iiii CreateTextures::IiP TextureStorage2D::IiIii TextureStorage3D::IiIiii TextureSubImage2D::IiiiiiIIP
TextureSubImage3D::IiiiiiiiIIP TextureParameteri::IIi GenerateTextureMipmap::I BindTextureUnit::II CreateFramebuffers::iP NamedFramebufferTexture::IIIi NamedFramebufferDrawBuffers::IiP BindFramebuffer::II
CreateVertexArrays::iP BindVertexArray::I GetTextureImage::IiIIiP DeleteTextures::iP DeleteProgram::I Uniform1i::ii Uniform1f::if Uniform2fv::iiP Uniform3fv::iiP Uniform4fv::iiP Uniform1fv::iiP Uniform1iv::iiP Uniform2iv::iiP Uniform3iv::iiP Uniform4iv::iiP
GenQueries::iP BeginQuery::II EndQuery::I GetQueryObjectui64v::IIP GetError:I: GetString:s:I Clear::I DeleteFramebuffers::iP'''
TY={'I':C.c_uint,'i':C.c_int,'f':C.c_float,'P':C.c_void_p,'s':C.c_char_p,'':None}
class GL:
    def __init__(s,where='weak'):
        os.environ['MESA_SHADER_CACHE_DISABLE']='true'; os.environ['__GL_SHADER_DISK_CACHE']='0'
        os.environ['__EGL_VENDOR_LIBRARY_FILENAMES']=subprocess.run([os.path.join(ROOT,'tools','headless_gpu_run.sh'),'--name-egl='+('nvidia' if where=='nv' else 'mesa')],capture_output=True,text=True,check=True).stdout.strip()
        if where=='cpu': os.environ['LIBGL_ALWAYS_SOFTWARE']='1'; os.environ['GALLIUM_DRIVER']='llvmpipe'
        e=s.e=C.CDLL('libepoxy.so.0')
        def fn(n,res,args): p=C.c_void_p.in_dll(e,'epoxy_'+n); return C.cast(p,C.CFUNCTYPE(TY[res],*[TY[a] for a in args]))
        for w in _names.split(): n,res,args=w.split(':'); setattr(s,n,fn('gl'+n,res,args))
        gd=fn('eglGetPlatformDisplayEXT','P','IPP'); gd.restype=C.c_void_p
        if where=='nv':
            dv=(C.c_void_p*8)(); n=C.c_int(); fn('eglQueryDevicesEXT','I','iPP')(8,dv,C.addressof(n)); d=gd(0x313F,dv[0],None)
        elif where=='cpu': d=gd(0x31DD,None,None)
        else:
            g=C.CDLL('libgbm.so.1'); g.gbm_create_device.restype=C.c_void_p; d=gd(0x31D7,g.gbm_create_device(os.open('/dev/dri/renderD129',os.O_RDWR)),None)
        if not fn('eglInitialize','I','PPP')(d,None,None): raise SystemExit('egl init failed')
        fn('eglBindAPI','I','I')(0x30A2); at=(C.c_int*5)(0x3098,4,0x30FB,5,0x3038)
        x=fn('eglCreateContext','P','PPPP')(d,None,None,C.addressof(at))
        if not x or not fn('eglMakeCurrent','I','PPPP')(d,None,None,x): raise SystemExit('context failed')
        s.name=s.GetString(0x1F01).decode(); va=C.c_uint(); s.CreateVertexArrays(1,C.addressof(va)); s.BindVertexArray(va.value); s.tg={}
        q=C.c_uint(); s.GenQueries(1,C.addressof(q)); s.q=q.value
    def tex(s,a,srgb=False,wrap='repeat',mips=True,aniso=1,near=False,chain=None):
        a=np.ascontiguousarray(a); arr=a.ndim==4; h,w=a.shape[-3:-1]; t=C.c_uint(); s.CreateTextures(0x8C1A if arr else 0x0DE1,1,C.addressof(t)); t=t.value
        lv=int(np.log2(max(w,h)))+1 if mips else 1; f=0x8814 if a.dtype==np.float32 else 0x8C43 if srgb else 0x8058; ty=0x1406 if a.dtype==np.float32 else 0x1401
        if arr: s.TextureStorage3D(t,lv,f,w,h,a.shape[0]); s.TextureSubImage3D(t,0,0,0,0,w,h,a.shape[0],0x1908,ty,a.ctypes.data)
        else: s.TextureStorage2D(t,lv,f,w,h); s.TextureSubImage2D(t,0,0,0,w,h,0x1908,ty,a.ctypes.data)
        if chain:
            for k,b in enumerate(chain):
                b=np.ascontiguousarray(b); s.TextureSubImage2D(t,k+1,0,0,b.shape[1],b.shape[0],0x1908,ty,b.ctypes.data)
        elif mips: s.GenerateTextureMipmap(t)
        s.TextureParameteri(t,0x2801,0x2600 if near else 0x2703 if mips else 0x2601); s.TextureParameteri(t,0x2800,0x2600 if near else 0x2601)
        for k in (0x2802,0x2803): s.TextureParameteri(t,k,0x2901 if wrap=='repeat' else 0x812F)
        if aniso>1: s.TextureParameteri(t,0x84FE,aniso)
        return t
    def level(s,t,k,layer,b):
        b=np.ascontiguousarray(b); s.TextureSubImage3D(t,k,0,0,layer,b.shape[1],b.shape[0],1,0x1908,0x1401,b.ctypes.data)
    def free(s,*t):
        for x in t: s.DeleteTextures(1,C.addressof(C.c_uint(x)))
    def sh(s,ty,src,name):
        x=s.CreateShader(ty); b=C.c_char_p(src.encode()); s.ShaderSource(x,1,C.addressof(b),None); s.CompileShader(x); ok=C.c_int(); s.GetShaderiv(x,0x8B81,C.addressof(ok))
        if not ok.value: l=C.create_string_buffer(4000); s.GetShaderInfoLog(x,4000,None,C.addressof(l)); raise SystemExit(name+': '+l.value.decode())
        return x
    def program(s,frag):
        return s.link(open(frag[:-5]+'.vert').read(),open(frag).read(),frag)
    def link(s,vert,fragment,frag):
        t0=time.time(); P=s.CreateProgram(); s.AttachShader(P,s.sh(0x8B31,vert,frag+' vert')); s.AttachShader(P,s.sh(0x8B30,fragment,frag)); s.LinkProgram(P)
        ok=C.c_int(); s.GetProgramiv(P,0x8B82,C.addressof(ok))
        if not ok.value: l=C.create_string_buffer(4000); s.GetProgramInfoLog(P,4000,None,C.addressof(l)); raise SystemExit(frag+': '+l.value.decode())
        n=C.c_int(); s.GetProgramiv(P,0x8B86,C.addressof(n)); u={}
        for i in range(n.value):
            nm=C.create_string_buffer(200); sz=C.c_int(); ty=C.c_uint(); s.GetActiveUniform(P,i,200,None,C.addressof(sz),C.addressof(ty),C.addressof(nm)); k=nm.value.decode(); u[re.sub(r'\[0\]$','',k)]=(s.GetUniformLocation(P,C.addressof(nm)),sz.value,ty.value)
        return {'id':P,'u':u,'link':time.time()-t0,'name':os.path.basename(frag)}
    def set(s,P,vals,must=False):
        s.UseProgram(P['id'])
        for k,v in vals.items():
            if k not in P['u']:
                if must: print('  not active:',k)
                continue
            l,n,ty=P['u'][k]
            if ty in(0x8B5E,0x8DC1): u=P.setdefault('units',{}).setdefault(k,len(P.get('units',{}))); s.BindTextureUnit(u,v); s.Uniform1i(l,u); continue
            fl={0x1406:1,0x8B50:2,0x8B51:3,0x8B52:4}.get(ty); it={0x1404:1,0x8B56:1,0x8B53:2,0x8B54:3,0x8B55:4}.get(ty)
            a=np.ascontiguousarray(np.asarray(v,dtype=np.float32 if fl else np.int32).ravel()); w=fl or it; m=len(a)//w
            if m==0: raise SystemExit('too few values: %s %r'%(k,v))
            getattr(s,'Uniform%d%sv'%(w,'f' if fl else 'i'))(l,min(m,n),a.ctypes.data)
    def target(s,W,H):
        if (W,H) not in s.tg:
            t=(C.c_uint*2)(); s.CreateTextures(0x0DE1,2,C.addressof(t)); fb=C.c_uint(); s.CreateFramebuffers(1,C.addressof(fb))
            for i in range(2): s.TextureStorage2D(t[i],1,0x8814,W,H); s.NamedFramebufferTexture(fb.value,0x8CE0+i,t[i],0)
            db=(C.c_uint*2)(0x8CE0,0x8CE1); s.NamedFramebufferDrawBuffers(fb.value,2,C.addressof(db)); s.tg[(W,H)]=(fb.value,t[0],t[1])
        return s.tg[(W,H)]
    def draw(s,P,W,H,read=(0,1)):
        fb,a,b=s.target(W,H); s.BindFramebuffer(0x8D40,fb); s.Viewport(0,0,W,H); s.UseProgram(P['id']); s.Clear(0x4000); s.DrawArrays(4,0,P.get('count',3)); out=[]
        for i in read:
            o=np.empty((H,W,4),np.float32); s.GetTextureImage((a,b)[i],0,0x1908,0x1406,o.nbytes,o.ctypes.data); out.append(o[::-1])
        e=s.GetError()
        if e: raise SystemExit('gl error %x'%e)
        return out
    def ns(s,P,W=1280,H=720,N=40,warm=.9):
        fb,_,_=s.target(W,H); s.BindFramebuffer(0x8D40,fb); s.Viewport(0,0,W,H); s.UseProgram(P['id']); t=time.time()
        while time.time()-t<warm:
            for _ in range(4): s.DrawArrays(4,0,3)
            s.Finish()
        m=[]
        for _ in range(N):
            s.BeginQuery(0x88BF,s.q); s.DrawArrays(4,0,3); s.EndQuery(0x88BF); r=C.c_uint64(); s.GetQueryObjectui64v(s.q,0x8866,C.addressof(r)); m.append(r.value)
        return min(m)/(W*H),sorted(m)[N//2]/(W*H)


BI_V='''float fake_d(float x){return x;} vec2 fake_d(vec2 x){return x;} vec3 fake_d(vec3 x){return x;}
vec3 VERTEX=vec3(0),NORMAL=vec3(0,1,0),TANGENT=vec3(1,0,0),BINORMAL=vec3(0,0,1); vec2 UV=vec2(0),UV2=vec2(0); vec4 COLOR=vec4(1),CUSTOM0=vec4(0),CUSTOM1=vec4(0),CUSTOM2=vec4(0),CUSTOM3=vec4(0),INSTANCE_CUSTOM=vec4(0),POSITION=vec4(0);
mat4 MODEL_MATRIX=mat4(1),VIEW_MATRIX=mat4(1),INV_VIEW_MATRIX=mat4(1),PROJECTION_MATRIX=mat4(1),INV_PROJECTION_MATRIX=mat4(1),MODELVIEW_MATRIX=mat4(1),MAIN_CAM_INV_VIEW_MATRIX=mat4(1); mat3 MODEL_NORMAL_MATRIX=mat3(1),MODELVIEW_NORMAL_MATRIX=mat3(1); vec3 CAMERA_POSITION_WORLD=vec3(0),CAMERA_DIRECTION_WORLD=vec3(0,-1,0),NODE_POSITION_WORLD=vec3(0),NODE_POSITION_VIEW=vec3(0); vec2 VIEWPORT_SIZE=vec2(1280,720); float POINT_SIZE=1.; int VIEW_INDEX=0,INSTANCE_ID=0,VERTEX_ID=0; bool OUTPUT_IS_SRGB=false; float ROUGHNESS=1.;
'''
BI_F=BI_V.replace('vec4 COLOR','vec3 VIEW=vec3(0,0,1),ALBEDO=vec3(0),EMISSION=vec3(0),NORMAL_MAP=vec3(.5,.5,1),LIGHT_VERTEX=vec3(0),BACKLIGHT=vec3(0),BENT_NORMAL_MAP=vec3(0); vec2 SCREEN_UV=vec2(0),POINT_COORD=vec2(0),ALPHA_TEXTURE_COORDINATE=vec2(0); vec4 FRAGCOORD=vec4(0),FOG=vec4(0),IRRADIANCE=vec4(0),RADIANCE=vec4(0); float ALPHA=1.,METALLIC=0.,SPECULAR=.5,AO=1.,AO_LIGHT_AFFECT=0.,RIM=0.,RIM_TINT=.5,CLEARCOAT=0.,CLEARCOAT_ROUGHNESS=0.,ANISOTROPY=0.,NORMAL_MAP_DEPTH=1.,SSS_STRENGTH=0.,ALPHA_SCISSOR_THRESHOLD=0.,ALPHA_HASH_SCALE=1.,ALPHA_ANTIALIASING_EDGE=0.,DEPTH=0.,PREMUL_ALPHA_FACTOR=1.; bool FRONT_FACING=true; vec4 COLOR')
TYPE_RE=r'(?:(?:highp|mediump|lowp)\s+)?(\w+)'
def convert(flat,scene,stage):
    t=re.sub(r'^\s*(shader_type|render_mode|stencil_mode)\b[^;]*;','',flat,flags=re.M)
    t=re.sub(r'^\s*group_uniforms[^;]*;','',t,flags=re.M)
    for a,b in scene.get('sub',[]):
        t,n=re.subn(a,lambda m,b=b:b,t,flags=re.S|re.M)
        if not n: raise SystemExit('substitution found nothing: '+a)
    sets=dict(scene.get('set',{})); known=set()
    def uni(m):
        body=m[2]; d=re.match(r'\s*'+TYPE_RE+r'\s+(\w+)\s*(\[[^\]]*\])?\s*(?::[^=]*)?(=.*)?$',body,re.S)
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
        ty=re.match(TYPE_RE,r)[1]; name=re.search(r'(\w+)\s*(\[[^\]]*\])?\s*$',r); n=int(re.search(r'\d+',name[2])[0]) if name[2] else 1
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


def flat(name, defs=()):
    def read(path):
        with open(os.path.join(ROOT, path)) as handle:
            text = handle.read() + "\n"
        return re.sub(r'#include\s+"res://([^"]+)"', lambda m: read(m[1]), text)
    told = ["-DRENDERER_COMPATIBILITY=0", "-DRENDERER_MOBILE=1", "-DRENDERER_FORWARD_PLUS=2", "-DCURRENT_RENDERER=2"] + ["-D" + d for d in defs]
    done = subprocess.run(["cpp", "-P", "-undef", "-nostdinc", "-w"] + told, input=read(name), capture_output=True, text=True)
    if not done.stdout:
        raise SystemExit("cpp: " + done.stderr)
    return done.stdout


GRID = """
uniform vec4 proof_view; uniform vec4 proof_grid;
void main() {
	int quad = gl_VertexID / 6; int corner = gl_VertexID % 6; int across = int(proof_grid.w);
	ivec2 at = ivec2(quad % across, quad / across);
	ivec2 more = corner == 0 ? ivec2(0) : (corner == 1 || corner == 3) ? ivec2(1, 0) : (corner == 2 || corner == 5) ? ivec2(0, 1) : ivec2(1);
	vec2 xz = proof_grid.xy + vec2(at + more) * proof_grid.z;
	VERTEX = vec3(xz.x, 0.0, xz.y); COLOR = vec4(0.0);
	vertex();
	vec2 p = (VERTEX.xz - proof_view.xy) / proof_view.zw;
	gl_Position = vec4(p.x * 2.0 - 1.0, 1.0 - p.y * 2.0, 0.0, 1.0);
}
"""
FRAG = """
layout(location=0) out vec4 o0; layout(location=1) out vec4 o1;
uniform float proof_eye;
void main() {
	%s
	CAMERA_POSITION_WORLD = proof_eye > 0.0 ? world_at + vec3(0.0, proof_eye, 0.0) : vec3(world_at.x, 2000.0, world_at.z);
	FRAGCOORD = gl_FragCoord;
	fragment();
	o0 = vec4(lit_encoded(ALBEDO), ALPHA); o1 = vec4(EMISSION, 1.0);
}
"""


def swap(text, pairs):
    for a, b in pairs:
        text, n = re.subn(a, lambda m, b=b: b, text, count=1, flags=re.S | re.M)
        if n != 1:
            raise SystemExit("not found: " + a)
    return text


def program(g, name, pairs=(), defs=(), keep=None, edit=None):
    text = flat(name, defs)
    if edit:
        text = edit(text)
    text = swap(text, pairs)
    scene = {"px": 1, "set": {}}
    v = convert(text, scene, "v")
    f = convert(text, scene, "f")
    v = v[:v.rindex("layout(location=30) out")] + GRID
    cut = f.rindex("layout(location=30) in")
    copies = re.search(r"void main\(\)\{ (.*?) mat4 cam=", f[cut:], re.S)[1]
    f = f[:cut] + FRAG % copies
    if keep:
        for end, code in ((".vert", v), (".frag", f)):
            with open(keep + end, "w") as handle:
                handle.write(code)
    p = g.link(v, f, name)
    print("linked", name, round(p["link"], 1), "s", flush=True)
    return p


def draw(g, p, vals, view, size, step=0.5, eye=0.0, part=512, targets=1):
    import numpy as np
    x0, z0, units = view
    out = [np.empty((size, size, 4), np.float32) for _ in range(targets)]
    texel = units / size
    g.set(p, dict(vals, proof_eye=eye))
    for r in range(0, size, part):
        for c in range(0, size, part):
            h, w = min(part, size - r), min(part, size - c)
            vx, vz, ux, uz = x0 + c * texel, z0 + r * texel, w * texel, h * texel
            gx, gz = np.floor((vx - 0.6) / step) * step, np.floor((vz - 0.6) / step) * step
            n = int(np.ceil((max(ux, uz) + 1.2) / step)) + 1
            g.set(p, dict(proof_view=(vx, vz, ux, uz), proof_grid=(gx, gz, step, n)))
            p["count"] = n * n * 6
            got = g.draw(p, w, h, tuple(range(targets)))
            for k in range(targets):
                out[k][r:r + h, c:c + w] = got[k]
    return out
