#!/usr/bin/env bash
# run.sh FILE.frag... : compile on the stub Intel device (Mesa iris, no GPU touched). Core dumps off.
H=$(cd "$(dirname "$0")"; pwd); ulimit -c 0
export GBM_BACKEND=dri __EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json MESA_SHADER_CACHE_DISABLE=true INTEL_DEBUG=${DBG-fs}
exec nice -n 15 env LD_PRELOAD=$H/shim.so $H/comp "$@"
