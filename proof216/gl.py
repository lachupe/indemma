"""gl.py: a small OpenGL 4.5 wrapper for numpy (ctypes over libepoxy and gbm), off screen, on weak (AMD), nv (RTX) or cpu (Mesa llvmpipe)."""
import ctypes as C,os,time,re,sys
import numpy as np
V='/usr/share/glvnd/egl_vendor.d/'
_names='''CreateShader:I:I ShaderSource::IiPP CompileShader::I GetShaderiv::IIP GetShaderInfoLog::IiPP CreateProgram:I: AttachShader::II LinkProgram::I GetProgramiv::IIP GetProgramInfoLog::IiPP
UseProgram::I GetActiveUniform::IIiPPPP GetUniformLocation:i:IP DrawArrays::Iii Finish:: Viewport::iiii CreateTextures::IiP TextureStorage2D::IiIii TextureStorage3D::IiIiii TextureSubImage2D::IiiiiiIIP
TextureSubImage3D::IiiiiiiiIIP TextureParameteri::IIi GenerateTextureMipmap::I BindTextureUnit::II CreateFramebuffers::iP NamedFramebufferTexture::IIIi NamedFramebufferDrawBuffers::IiP BindFramebuffer::II
CreateVertexArrays::iP BindVertexArray::I GetTextureImage::IiIIiP DeleteTextures::iP DeleteProgram::I Uniform1i::ii Uniform1f::if Uniform2fv::iiP Uniform3fv::iiP Uniform4fv::iiP Uniform1fv::iiP Uniform1iv::iiP Uniform2iv::iiP Uniform3iv::iiP Uniform4iv::iiP
GenQueries::iP BeginQuery::II EndQuery::I GetQueryObjectui64v::IIP GetError:I: GetString:s:I Clear::I DeleteFramebuffers::iP'''
TY={'I':C.c_uint,'i':C.c_int,'f':C.c_float,'P':C.c_void_p,'s':C.c_char_p,'':None}
class GL:
    def __init__(s,where='weak'):
        os.environ['MESA_SHADER_CACHE_DISABLE']='true'; os.environ['__GL_SHADER_DISK_CACHE']='0'
        os.environ['__EGL_VENDOR_LIBRARY_FILENAMES']=V+('10_nvidia.json' if where=='nv' else '50_mesa.json')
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
        x=fn('eglCreateContext','P','PPPP')(d,None,None,C.addressof(at)); 
        if not x or not fn('eglMakeCurrent','I','PPPP')(d,None,None,x): raise SystemExit('context failed')
        s.name=s.GetString(0x1F01).decode(); va=C.c_uint(); s.CreateVertexArrays(1,C.addressof(va)); s.BindVertexArray(va.value); s.tg={}
        q=C.c_uint(); s.GenQueries(1,C.addressof(q)); s.q=q.value
    def tex(s,a,srgb=False,wrap='repeat',mips=True,aniso=1,near=False,chain=None):
        """a: HxWx4 or NxHxWx4, uint8 or float32"""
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
            for i in range(4): s.DrawArrays(4,0,3)
            s.Finish()
        m=[]
        for i in range(N):
            s.BeginQuery(0x88BF,s.q); s.DrawArrays(4,0,3); s.EndQuery(0x88BF); r=C.c_uint64(); s.GetQueryObjectui64v(s.q,0x8866,C.addressof(r)); m.append(r.value)
        return min(m)/(W*H),sorted(m)[N//2]/(W*H)
