#!/usr/bin/env python3
"""Instruction count of the land shader on Mesa's Intel compiler, no graphics card needed (PERF.216, contract 11.1).

    python3 tools/land_shader_size.py            # land (Mobile), land_lit, Compatibility, and their texture sends
    python3 tools/land_shader_size.py --gate     # exit 1 when the Mobile unlit text is over the gate

The shader files are flattened as the engine reads them, turned into plain OpenGL by tools/shader_size/togl.py and linked on a
stub Intel device (tools/shader_size/shim.c) built into the scratch folder. The gate counts only with the compiler it was set with."""
import argparse
import os
import re
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(HERE, "shader_size"))
import togl  # noqa: E402

GATE = 6000
GATE_MESA = "26.2.7"
SHADER = "src/runtime/world/shaders/land.gdshader"
LIT = "src/runtime/world/shaders/land_lit.gdshader"
MOBILE, COMPATIBILITY = 1, 0
LAND_VARIANTS = (("land, Mobile", SHADER, MOBILE), ("land_lit, Mobile", LIT, MOBILE), ("land, Compatibility", SHADER, COMPATIBILITY))
TOOLS = ("gcc", "cpp", "pkg-config")


def flat(path, renderer, root=ROOT):
    def read(name):
        return open(os.path.join(root, name)).read() + "\n"

    def expand(name):
        return re.sub(r'#include\s+"res://([^"]+)"', lambda m: expand(m[1]), read(name))
    told = ["-DRENDERER_COMPATIBILITY=0", "-DRENDERER_MOBILE=1", "-DRENDERER_FORWARD_PLUS=2", "-DCURRENT_RENDERER=%d" % renderer]
    done = subprocess.run(["cpp", "-P", "-undef", "-nostdinc", "-w"] + told, input=expand(path), capture_output=True, text=True)
    if not done.stdout:
        raise RuntimeError("cpp: " + done.stderr)
    return done.stdout


def available():
    for tool in TOOLS:
        if subprocess.run(["which", tool], capture_output=True).returncode != 0:
            return False
    return subprocess.run(["pkg-config", "--exists", "epoxy", "gbm", "libdrm"], capture_output=True).returncode == 0


def build(folder):
    size = os.path.join(HERE, "shader_size")
    flags = subprocess.run(["pkg-config", "--cflags", "--libs", "epoxy", "gbm", "libdrm"], capture_output=True, text=True).stdout.split()
    subprocess.run(["gcc", "-O1", "-o", os.path.join(folder, "comp"), os.path.join(size, "comp.c")] + flags, check=True)
    subprocess.run(["gcc", "-O1", "-shared", "-fPIC", "-o", os.path.join(folder, "shim.so"), os.path.join(size, "shim.c")] + flags + ["-ldl"], check=True)


def measure(texts):
    with tempfile.TemporaryDirectory() as folder:
        build(folder)
        names = {}
        for name, text in texts.items():
            path = os.path.join(folder, "s%d.frag" % len(names))
            names[path] = name
            for stage, end in (("f", ".frag"), ("v", ".vert")):
                with open(path[:-5] + end, "w") as out:
                    out.write(togl.convert(text, {"px": 0.0125, "set": {}}, stage))
        env = dict(os.environ, SIZE_BUILD=folder)
        done = subprocess.run(["bash", os.path.join(HERE, "shader_size", "run.sh")] + list(names), capture_output=True, text=True, env=env)
    found = {}
    mesa = ""
    now = None
    for line in (done.stdout + done.stderr).splitlines():
        if "Mesa" in line and not mesa:
            mesa = re.search(r"Mesa (\d+\.\d+\.\d+)", line)[1] if re.search(r"Mesa (\d+\.\d+\.\d+)", line) else ""
        if line.startswith("@@ "):
            now = names.get(line[3:].strip())
        if "SIMD8 shader" in line and now:
            found[now] = int(re.search(r"SIMD8 shader: (\d+)", line)[1])
            sends = re.search(r"(\d+) sends", line)
            found[now + " sends"] = int(sends[1]) if sends else 0
    return found, mesa


def sizes(root=ROOT):
    texts = {name: flat(path, renderer, root) for name, path, renderer in LAND_VARIANTS}
    return measure(texts)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--gate", action="store_true")
    args = parser.parse_args()
    if not available():
        print("land_shader_size: gcc, cpp and the epoxy, gbm and libdrm development files are needed")
        return 2
    found, mesa = sizes()
    for name, _path, _renderer in LAND_VARIANTS:
        print("%6s  %s  (%s sends)" % (found.get(name, "?"), name, found.get(name + " sends", "?")))
    print("Mesa %s; the gate of %d counts with Mesa %s" % (mesa or "?", GATE, GATE_MESA))
    if args.gate and found.get("land, Mobile", GATE + 1) > GATE and mesa == GATE_MESA:
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
