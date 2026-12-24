// LD_PRELOAD stand-in for an Intel i915 device on top of /dev/null: answers just enough ioctls for Mesa's iris to create a context
// and compile shaders. Nothing reaches any GPU. Env: STUB_PCI (hex id, default 7d51), STUB_LOG=1 prints what is unknown.
#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/ioctl.h>
#include <xf86drm.h>
#include <i915_drm.h>
static int lg(void){static int l=-1;if(l<0)l=getenv("STUB_LOG")!=0;return l;}
static int pci(void){const char*s=getenv("STUB_PCI");return s?strtol(s,0,16):0x7d51;}
#define MAXBO 65536
static size_t bosz[MAXBO];static int nbo=1;static unsigned nctx=1,nvm=1,nsync=1;
#define FAKE_OFF 0x100000000000ull
drmVersionPtr drmGetVersion(int fd){drmVersionPtr v=calloc(1,sizeof*v);v->version_major=1;v->version_minor=6;v->name=strdup("i915");v->name_len=4;v->date=strdup("0");v->desc=strdup("i915");v->date_len=1;v->desc_len=4;return v;}
static int fill(drmDevicePtr*d){struct{drmDevice d;drmPciBusInfo b;drmPciDeviceInfo i;char*n[DRM_NODE_MAX];char nm[DRM_NODE_MAX][32];}*x=calloc(1,sizeof*x);x->d.nodes=x->n;for(int i=0;i<DRM_NODE_MAX;i++)x->n[i]=x->nm[i];strcpy(x->nm[DRM_NODE_RENDER],"/dev/null");x->d.available_nodes=1<<DRM_NODE_RENDER;x->d.bustype=DRM_BUS_PCI;x->d.businfo.pci=&x->b;x->b.dev=2;x->d.deviceinfo.pci=&x->i;x->i.vendor_id=0x8086;x->i.device_id=pci();*d=&x->d;return 0;}
int drmGetDevice2(int fd,uint32_t f,drmDevicePtr*d){return fill(d);} int drmGetDevice(int fd,drmDevicePtr*d){return fill(d);}
void drmFreeDevice(drmDevicePtr*d){*d=0;} int drmGetDevices2(uint32_t f,drmDevicePtr d[],int n){if(d&&n)fill(d);return 1;}
int drmGetNodeTypeFromFd(int fd){return DRM_NODE_RENDER;} char*drmGetRenderDeviceNameFromFd(int fd){return strdup("/dev/null");}char*drmGetDeviceNameFromFd2(int fd){return strdup("/dev/null");}
int drmGetCap(int fd,uint64_t c,uint64_t*v){*v=c==DRM_CAP_PRIME?3:(c==DRM_CAP_SYNCOBJ||c==DRM_CAP_SYNCOBJ_TIMELINE);return 0;}
static int par(int p,int*v){switch(p){
 case I915_PARAM_CHIPSET_ID:*v=pci();return 0;case I915_PARAM_REVISION:*v=4;return 0;case I915_PARAM_CS_TIMESTAMP_FREQUENCY:*v=19200000;return 0;
 case I915_PARAM_HAS_ALIASING_PPGTT:*v=3;return 0;case I915_PARAM_NUM_FENCES_AVAIL:*v=32;return 0;case I915_PARAM_MMAP_GTT_VERSION:*v=4;return 0;case I915_PARAM_MMAP_VERSION:*v=1;return 0;
 case I915_PARAM_SUBSLICE_TOTAL:*v=8;return 0;case I915_PARAM_EU_TOTAL:*v=128;return 0;case I915_PARAM_SLICE_MASK:*v=1;return 0;case I915_PARAM_SUBSLICE_MASK:*v=0xff;return 0;
 case I915_PARAM_HAS_SCHEDULER:*v=0x1f;return 0;case I915_PARAM_CMD_PARSER_VERSION:*v=10;return 0;case I915_PARAM_HAS_CONTEXT_ISOLATION:*v=1;return 0;
 default:*v=1;return 0;}}
static int query(struct drm_i915_query*q){struct drm_i915_query_item*it=(void*)(uintptr_t)q->items_ptr;for(unsigned i=0;i<q->num_items;i++,it++){char b[4096];memset(b,0,sizeof b);int n=-EINVAL;switch(it->query_id){
 case DRM_I915_QUERY_TOPOLOGY_INFO:case DRM_I915_QUERY_GEOMETRY_SUBSLICES:{struct drm_i915_query_topology_info*t=(void*)b;t->max_slices=1;t->max_subslices=8;t->max_eus_per_subslice=16;t->subslice_offset=1;t->subslice_stride=1;t->eu_offset=2;t->eu_stride=2;t->data[0]=1;t->data[1]=0xff;memset(t->data+2,0xff,16);n=sizeof*t+18;break;}
 case DRM_I915_QUERY_ENGINE_INFO:{struct drm_i915_query_engine_info*e=(void*)b;int c[]={0,1,2,3,4};e->num_engines=5;for(int k=0;k<5;k++)e->engines[k].engine.engine_class=c[k];n=sizeof*e+5*sizeof(e->engines[0]);break;}
 case DRM_I915_QUERY_MEMORY_REGIONS:{struct drm_i915_query_memory_regions*m=(void*)b;m->num_regions=1;m->regions[0].region.memory_class=I915_MEMORY_CLASS_SYSTEM;m->regions[0].probed_size=m->regions[0].unallocated_size=16ull<<30;n=sizeof*m+sizeof(m->regions[0]);break;}
 default:if(lg())fprintf(stderr,"stub: query %llu\n",(unsigned long long)it->query_id);}
 if(n>0&&it->length){memcpy((void*)(uintptr_t)it->data_ptr,b,n);}it->length=n;}return 0;}
static int drmio(unsigned long r,void*a){switch(_IOC_NR(r)){
 case 0x00:{return 0;}
 case 0x09:return 0;
 case 0x0c:{struct drm_get_cap*c=a;return drmGetCap(0,c->capability,(uint64_t*)&c->value);}
 case 0xBF:{struct drm_syncobj_create*c=a;c->handle=nsync++;return 0;} case 0xC0:return 0; case 0xC3:case 0xCA:case 0xC4:case 0xC5:case 0xCB:case 0xCC:case 0xCD:return 0;
 case 0x40+DRM_I915_GETPARAM:{struct drm_i915_getparam*g=a;return par(g->param,g->value);}
 case 0x40+DRM_I915_QUERY:return query(a);
 case 0x40+DRM_I915_GEM_CREATE:{struct drm_i915_gem_create*c=a;int h=nbo++;bosz[h%MAXBO]=c->size;c->handle=h;return 0;}
 case 0x40+DRM_I915_GEM_CREATE_EXT:{struct drm_i915_gem_create_ext*c=a;int h=nbo++;bosz[h%MAXBO]=c->size;c->handle=h;return 0;}
 case 0x40+DRM_I915_GEM_USERPTR:{struct drm_i915_gem_userptr*c=a;c->handle=nbo++;return 0;}
 case 0x40+DRM_I915_GEM_MMAP_GTT:{struct drm_i915_gem_mmap_offset*m=a;m->offset=FAKE_OFF+((uint64_t)m->handle<<32);return 0;}
 case 0x40+DRM_I915_GEM_VM_CREATE:{struct drm_i915_gem_vm_control*v=a;v->vm_id=nvm++;return 0;}
 case 0x40+DRM_I915_GEM_CONTEXT_CREATE:{struct drm_i915_gem_context_create*v=a;v->ctx_id=nctx++;return 0;}
 case 0x40+DRM_I915_GEM_CONTEXT_GETPARAM:{struct drm_i915_gem_context_param*p=a;if(p->param==I915_CONTEXT_PARAM_GTT_SIZE)p->value=1ull<<48;else if(p->param==I915_CONTEXT_PARAM_VM)p->value=nvm++;else p->value=0;return 0;}
 case 0x40+DRM_I915_GEM_BUSY:{struct drm_i915_gem_busy*b=a;b->busy=0;return 0;} case 0x40+DRM_I915_GEM_MADVISE:{struct drm_i915_gem_madvise*m=a;m->retained=1;return 0;}
 case 0x40+DRM_I915_GEM_GET_APERTURE:{struct drm_i915_gem_get_aperture*g=a;g->aper_size=g->aper_available_size=1ull<<32;return 0;}
 case 0x40+DRM_I915_REG_READ:{struct drm_i915_reg_read*g=a;g->val=1;return 0;}
 case 0x40+DRM_I915_GEM_EXECBUFFER2:case 0x40+DRM_I915_GEM_WAIT:case 0x40+DRM_I915_GEM_SET_DOMAIN:case 0x40+DRM_I915_GEM_CONTEXT_SETPARAM:case 0x40+DRM_I915_GEM_CONTEXT_DESTROY:case 0x40+DRM_I915_GEM_VM_DESTROY:case 0x40+DRM_I915_GET_RESET_STATS:case 0x40+DRM_I915_GEM_SET_TILING:case 0x40+DRM_I915_GEM_SET_CACHING:return 0;}
 if(lg())fprintf(stderr,"stub: ioctl nr 0x%lx\n",(unsigned long)_IOC_NR(r));errno=EINVAL;return -1;}
int ioctl(int fd,unsigned long r,...){va_list v;va_start(v,r);void*a=va_arg(v,void*);va_end(v);if(_IOC_TYPE(r)=='d')return drmio(r,a);static int(*o)(int,unsigned long,...);if(!o)o=dlsym(RTLD_NEXT,"ioctl");return o(fd,r,a);}
static void*mm(void*a,size_t n,int p,int f,int fd,off64_t o){static void*(*r)(void*,size_t,int,int,int,off64_t);if(!r)r=dlsym(RTLD_NEXT,"mmap64");if((uint64_t)o>=FAKE_OFF)return r(a,n,PROT_READ|PROT_WRITE,MAP_PRIVATE|MAP_ANONYMOUS|MAP_NORESERVE|(f&MAP_FIXED),-1,0);return r(a,n,p,f,fd,o);}
void*mmap(void*a,size_t n,int p,int f,int fd,off_t o){return mm(a,n,p,f,fd,o);} void*mmap64(void*a,size_t n,int p,int f,int fd,off64_t o){return mm(a,n,p,f,fd,o);}
