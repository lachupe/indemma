// comp FILE.frag... : links each fragment program (with FILE.vert beside it if there) on the stub Intel device, prints wall and processor seconds. INTEL_DEBUG=fs prints the sizes.
#include <epoxy/gl.h>
#include <epoxy/egl.h>
#include <gbm.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
static double T(int c){struct timespec t;clock_gettime(c,&t);return t.tv_sec+t.tv_nsec/1e9;}
static char*slurp(const char*p){FILE*f=fopen(p,"rb");if(!f)return 0;fseek(f,0,2);long n=ftell(f);rewind(f);char*b=malloc(n+1);n=fread(b,1,n,f);b[n]=0;fclose(f);return b;}
static GLuint sh(GLenum t,const char*s,const char*n){GLuint x=glCreateShader(t);glShaderSource(x,1,&s,0);glCompileShader(x);GLint ok;glGetShaderiv(x,GL_COMPILE_STATUS,&ok);if(!ok){char l[2000];glGetShaderInfoLog(x,2000,0,l);fprintf(stderr,"%s: %s\n",n,l);}return x;}
int main(int c,char**v){int fd=open("/dev/null",O_RDWR);struct gbm_device*g=gbm_create_device(fd);if(!g){fprintf(stderr,"no gbm\n");return 1;}EGLDisplay d=eglGetPlatformDisplayEXT(EGL_PLATFORM_GBM_KHR,g,0);if(!eglInitialize(d,0,0)){fprintf(stderr,"egl init %x\n",eglGetError());return 1;}
 eglBindAPI(EGL_OPENGL_API);EGLint ca[]={EGL_CONTEXT_MAJOR_VERSION,4,EGL_CONTEXT_MINOR_VERSION,5,EGL_NONE};EGLContext x=eglCreateContext(d,EGL_NO_CONFIG_KHR,EGL_NO_CONTEXT,ca);if(!eglMakeCurrent(d,0,0,x)){fprintf(stderr,"ctx %x\n",eglGetError());return 1;}
 fprintf(stderr,"%s | %s\n",glGetString(GL_RENDERER),glGetString(GL_VERSION));
 for(int i=1;i<c;i++){char*s=slurp(v[i]);char q[700];snprintf(q,700,"%s",v[i]);strcpy(strrchr(q,'.'),".vert");char*vs=slurp(q);fprintf(stderr,"@@ %s\n",v[i]);double w=T(CLOCK_MONOTONIC),u=T(CLOCK_PROCESS_CPUTIME_ID);GLuint P=glCreateProgram();glAttachShader(P,sh(GL_VERTEX_SHADER,vs?vs:"#version 450\nvoid main(){gl_Position=vec4(gl_VertexID);}",q));glAttachShader(P,sh(GL_FRAGMENT_SHADER,s,v[i]));double fe=T(CLOCK_PROCESS_CPUTIME_ID)-u;glLinkProgram(P);GLint ok;glGetProgramiv(P,GL_LINK_STATUS,&ok);if(!ok){char l[2000];glGetProgramInfoLog(P,2000,0,l);fprintf(stderr,"%s\n",l);}fprintf(stderr,"@@done %s ok=%d wall=%.2f cpu=%.2f parse=%.2f\n",v[i],ok,T(CLOCK_MONOTONIC)-w,T(CLOCK_PROCESS_CPUTIME_ID)-u,fe);glDeleteProgram(P);free(s);}
 fflush(0);_exit(0);}
