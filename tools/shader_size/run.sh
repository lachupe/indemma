#!/usr/bin/env bash
H=$(cd "$(dirname "$0")"; pwd); ulimit -c 0
B=${SIZE_BUILD:?}
export GBM_BACKEND=dri __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json MESA_SHADER_CACHE_DISABLE=true INTEL_DEBUG=${DBG-fs}
exec nice -n 15 env LD_PRELOAD=$B/shim.so $B/comp "$@"
