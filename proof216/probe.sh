#!/usr/bin/env bash
cd "$(dirname "$0")/.."
export OUT="$1"
./run.sh --headless -s res://proof216/probe.gd
nvidia-smi --query-gpu=name,driver_version,memory.free --format=csv
ls /usr/share/glvnd/egl_vendor.d /usr/lib/x86_64-linux-gnu | grep -iE "egl|epoxy|gbm|gallium|nvidia"
python3 -c "
import ctypes
for n in ('libepoxy.so.0','libEGL.so.1','libGL.so.1','libOpenGL.so.0','libEGL_nvidia.so.0','libgbm.so.1'):
    try: ctypes.CDLL(n); print('has',n)
    except OSError as e: print('no',n,e)
import numpy,PIL; print(numpy.__version__,PIL.__version__)"
which python3 cpp; python3 -V
ls -la data/world | wc -l; sha256sum data/world/{paint.bin,paint_ways.bin,ground_field.bin,height_fine.bin,land_inputs.bin,far_levels.0.bin,classes.bin,cover.bin} assets/ground/*.webp assets/floors/*.webp
