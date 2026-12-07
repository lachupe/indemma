#define _GNU_SOURCE
#include <dlfcn.h>
#include <fcntl.h>
#include <stdarg.h>
#include <stdio.h>
#include <string.h>
#include <strings.h>
#include <unistd.h>
#include <stdlib.h>
static int traced = -1;
static int tracing(void) {
  if (traced >= 0) return traced;
  const char *only = getenv("OPENTRACE_EXE");
  traced = 1;
  if (!only || !*only) return traced;
  char exe[4096]; ssize_t n = readlink("/proc/self/exe", exe, sizeof exe - 1);
  if (n <= 0) return traced = 0;
  exe[n] = 0;
  const char *base = strrchr(exe, '/');
  traced = strncasecmp(base ? base + 1 : exe, only, strlen(only)) == 0;
  const char *script = getenv("OPENTRACE_SCRIPT");
  if (!traced || !script || !*script) return traced;
  int fd = ((int(*)(const char*,int,...))dlsym(RTLD_NEXT, "open"))("/proc/self/cmdline", O_RDONLY);
  if (fd < 0) return traced = 0;
  char line[8192]; ssize_t m = read(fd, line, sizeof line - 1); close(fd);
  if (m <= 0) return traced = 0;
  for (ssize_t i = 0; i < m; i++) if (!line[i]) line[i] = ' ';
  line[m] = 0;
  traced = strstr(line, script) != NULL;
  return traced;
}
static void logp(const char *p) {
  const char *out = getenv("OPENTRACE_OUT");
  if (!out || !p || !tracing()) return;
  int fd = ((int(*)(const char*,int,...))dlsym(RTLD_NEXT, "open"))(out, O_WRONLY|O_APPEND|O_CREAT, 0644);
  if (fd < 0) return;
  char buf[4200]; int n = snprintf(buf, sizeof buf, "%s\n", p);
  if (n > 0) write(fd, buf, n < (int)sizeof buf ? n : (int)sizeof buf - 1);
  close(fd);
}
#define WRAP(name) \
int name(const char *p, int flags, ...) { static int (*real)(const char*,int,...); if (!real) real = dlsym(RTLD_NEXT, #name); \
  mode_t m = 0; if (flags & (O_CREAT|O_TMPFILE)) { va_list a; va_start(a, flags); m = va_arg(a, int); va_end(a); } \
  if (!(flags & (O_WRONLY|O_RDWR))) logp(p); return real(p, flags, m); }
WRAP(open)
WRAP(open64)
int openat(int d, const char *p, int flags, ...) { static int (*real)(int,const char*,int,...); if (!real) real = dlsym(RTLD_NEXT, "openat");
  mode_t m = 0; if (flags & (O_CREAT|O_TMPFILE)) { va_list a; va_start(a, flags); m = va_arg(a, int); va_end(a); }
  if (!(flags & (O_WRONLY|O_RDWR))) logp(p); return real(d, p, flags, m); }
int openat64(int d, const char *p, int flags, ...) { static int (*real)(int,const char*,int,...); if (!real) real = dlsym(RTLD_NEXT, "openat64");
  mode_t m = 0; if (flags & (O_CREAT|O_TMPFILE)) { va_list a; va_start(a, flags); m = va_arg(a, int); va_end(a); }
  if (!(flags & (O_WRONLY|O_RDWR))) logp(p); return real(d, p, flags, m); }
FILE *fopen(const char *p, const char *mode) { static FILE *(*real)(const char*,const char*); if (!real) real = dlsym(RTLD_NEXT, "fopen");
  if (mode && mode[0] == 'r' && !strchr(mode, '+')) logp(p); return real(p, mode); }
FILE *fopen64(const char *p, const char *mode) { static FILE *(*real)(const char*,const char*); if (!real) real = dlsym(RTLD_NEXT, "fopen64");
  if (mode && mode[0] == 'r' && !strchr(mode, '+')) logp(p); return real(p, mode); }
