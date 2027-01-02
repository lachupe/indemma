#!/usr/bin/env python3
"""Instruction count and worst-case texture reads of the land shader, no graphics card needed (PERF.216, FIX.2568, contract 11.1).

    python3 tools/land_shader_size.py            # land (Mobile), land_lit, Compatibility: instructions, texture sends, reads
    python3 tools/land_shader_size.py --gate     # exit 1 over a gate, exit 3 when it cannot judge
    python3 tools/land_shader_size.py --system   # count with the installed compiler instead (never gated)

The shader files are flattened as the engine reads them, turned into plain OpenGL by tools/shader_size/togl.py and linked on a
stub Intel device (tools/shader_size/shim.c) built into the scratch folder. The instruction gate counts with one compiler, Mesa
GATE_MESA, whatever the machine has installed: its package is fetched once into the user's cache folder, checked against
PINNED_SHA256 and unpacked there, never installed. The reads are counted from the text: every branch taken, every loop run to its
end, each call followed."""
import argparse
import ast
import hashlib
import os
import re
import subprocess
import sys
import tempfile
import urllib.error
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(HERE, "shader_size"))
import togl  # noqa: E402

GATE = 6000
GATE_MESA = "26.2.7"
PINNED_URL = "https://archive.archlinux.org/packages/m/mesa/mesa-1%3A26.2.7-1-x86_64.pkg.tar.zst"
PINNED_SHA256 = "3427b12adf9e4c3904063eeb35dff9ffb8601cbc7fa7a6984bad3d91adf764e8"
READS_GATE = 359
LOOP_MOST = {"in_land_cut": {"held": 63}}
NO_READS = ("textureSize", "textureQueryLod", "textureQueryLevels")
NOT_FUNCTIONS = ("if", "for", "while", "switch", "return")
NOT_COUNTED = ("while", "do")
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


def pinned_folder():
    cache = os.environ.get("XDG_CACHE_HOME") or os.path.join(os.path.expanduser("~"), ".cache")
    return os.path.join(cache, "indemma", "shader_size", "mesa-" + GATE_MESA)


def pinned():
    folder = pinned_folder()
    lib = os.path.join(folder, "usr", "lib")
    if os.path.isdir(os.path.join(lib, "dri")):
        return lib
    try:
        os.makedirs(folder, exist_ok=True)
    except OSError as error:
        raise RuntimeError("no folder for Mesa %s: %s" % (GATE_MESA, error)) from error
    try:
        fetch_into(folder, lib)
    except OSError as error:
        raise RuntimeError("Mesa %s could not be unpacked in %s: %s" % (GATE_MESA, folder, error)) from error
    return lib


def fetch_into(folder, lib):
    with tempfile.TemporaryDirectory(dir=folder) as work:
        package = os.path.join(work, "mesa.pkg.tar.zst")
        try:
            with urllib.request.urlopen(PINNED_URL, timeout=120) as source, open(package, "wb") as out:
                out.write(source.read())
        except urllib.error.URLError as error:
            raise RuntimeError("Mesa %s could not be fetched from %s: %s" % (GATE_MESA, PINNED_URL, error)) from error
        with open(package, "rb") as read:
            told = hashlib.sha256(read.read()).hexdigest()
        if told != PINNED_SHA256:
            raise RuntimeError("the fetched Mesa %s package has sha256 %s, not %s" % (GATE_MESA, told, PINNED_SHA256))
        unpacked = os.path.join(work, "unpacked")
        os.makedirs(unpacked)
        done = subprocess.run(["tar", "--zstd", "-xf", package, "-C", unpacked, "usr/lib"], capture_output=True, text=True)
        if done.returncode != 0:
            raise RuntimeError("the Mesa %s package did not unpack: %s" % (GATE_MESA, done.stderr.strip()))
        try:
            os.replace(os.path.join(unpacked, "usr"), os.path.join(folder, "usr"))
        except OSError:
            if not os.path.isdir(os.path.join(lib, "dri")):
                raise


def measure(texts, lib=None):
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
        if lib:
            env.update(LD_LIBRARY_PATH=os.pathsep.join([lib] + [p for p in [os.environ.get("LD_LIBRARY_PATH", "")] if p]),
                GBM_BACKENDS_PATH=os.path.join(lib, "gbm"), LIBGL_DRIVERS_PATH=os.path.join(lib, "dri"))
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


def functions(text):
    found = {}
    for m in re.finditer(r"^[ \t]*(?:[A-Za-z_]\w*(?:\[\d*\])?[ \t]+)+(\w+)[ \t]*\([^;{}()]*\)\s*\{", text, re.M):
        if m[1] in NOT_FUNCTIONS:
            continue
        found[m[1]] = text[m.end():closing(text, m.end(), "{", "}")]
    return found


def closing(text, at, opens, closes):
    depth = 1
    while depth:
        depth += (text[at] == opens) - (text[at] == closes)
        at += 1
    return at - 1


def constants(text):
    found = {}
    for m in re.finditer(r"\bconst\s+(?:int|float|uint)\s+(\w+)\s*=\s*([^;]+);", text):
        found[m[1]] = m[2]
    return found


def number(text, consts, seen=()):
    text = re.sub(r"int\s*\(\s*min\s*\(\s*\w+\s*,\s*0\.0\s*\)\s*\)", "0", text)

    def named(m):
        if m[0] in seen or m[0] not in consts:
            raise ValueError(m[0])
        return "(%s)" % number(str(consts[m[0]]), consts, seen + (m[0],))
    text = re.sub(r"\b[A-Za-z_]\w*\b", named, re.sub(r"(\d)u\b", r"\1", text))
    tree = ast.parse(text.strip(), mode="eval")
    for node in ast.walk(tree):
        if not isinstance(node, (ast.Expression, ast.BinOp, ast.UnaryOp, ast.Constant, ast.Add, ast.Sub, ast.Mult, ast.Div, ast.USub)):
            raise ValueError(text)
    return eval(compile(tree, "bound", "eval"))


def trips(header, consts):
    m = re.fullmatch(r"\s*(?:int|float|uint)\s+(\w+)\s*=\s*(.+?);\s*\1\s*(<=|<)\s*(.+?);\s*\1\s*(?:\+\+|\+=\s*1(?:\.0)?)\s*", header, re.S)
    if not m:
        raise ValueError("loop not understood: for (%s)" % header.strip())
    first, last = m[2].strip(), m[4].strip()
    if last.startswith(first + " + "):
        first, last = "0", last[len(first) + 3:]
    try:
        return max(0, int(round(number(last, consts) - number(first, consts))) + (1 if m[3] == "<=" else 0))
    except ValueError as unknown:
        raise ValueError("loop bound '%s' has no declared maximum (%s): add it to LOOP_MOST" % (last, unknown)) from unknown


def is_read(name):
    return (name.startswith("texture") or name.startswith("texelFetch")) and name not in NO_READS


def reads_of(body, fns, consts, memo, stack, by_call=None):
    total = 0
    at = 0
    bounds = dict(consts, **LOOP_MOST.get(stack[-1], {}))
    refused = re.search(r"\b(%s)\b\s*[({]" % "|".join(NOT_COUNTED), body)
    if refused:
        raise ValueError("%s(): a %s loop cannot be counted; write a for with a known end" % (stack[-1], refused[1]))
    for m in re.finditer(r"\b(\w+)\s*\(", body):
        if m.start() < at:
            continue
        name = m[1]
        if name == "for":
            end = closing(body, m.end(), "(", ")")
            if not re.match(r"\s*\{", body[end + 1:]):
                raise ValueError("%s(): a for without braces cannot be counted" % stack[-1])
            block = body.index("{", end)
            done = closing(body, block + 1, "{", "}")
            inner = {} if by_call is not None else None
            times = trips(body[m.end():end], bounds)
            total += times * reads_of(body[block + 1:done], fns, consts, memo, stack, inner)
            for callee, count in (inner or {}).items():
                by_call[callee] = by_call.get(callee, 0) + times * count
            at = done + 1
        elif is_read(name):
            total += 1
            if by_call is not None:
                by_call[""] = by_call.get("", 0) + 1
        elif name in fns and name not in stack:
            if name not in memo:
                memo[name] = reads_of(fns[name], fns, consts, memo, stack + (name,))
            total += memo[name]
            if by_call is not None and memo[name]:
                by_call[name] = by_call.get(name, 0) + memo[name]
    return total


def reads(text):
    fns = functions(text)
    by_call = {}
    total = reads_of(fns["fragment"], fns, constants(text), {}, ("fragment",), by_call)
    return total, by_call


def sizes(root=ROOT, system=False):
    texts = {name: flat(path, renderer, root) for name, path, renderer in LAND_VARIANTS}
    return measure(texts, None if system else pinned())


def read_counts(root=ROOT):
    return {name: reads(flat(path, renderer, root)) for name, path, renderer in LAND_VARIANTS}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--gate", action="store_true")
    parser.add_argument("--system", action="store_true")
    args = parser.parse_args()
    if not available():
        print("land_shader_size: gcc, cpp and the epoxy, gbm and libdrm development files are needed")
        return 3 if args.gate else 2
    counted = read_counts()
    try:
        found, mesa = sizes(system=args.system)
    except RuntimeError as error:
        print("land_shader_size: cannot judge: %s" % error)
        return 3
    for name, _path, _renderer in LAND_VARIANTS:
        total, by_call = counted[name]
        parts = ", ".join("%s %d" % (callee or "its own", count) for callee, count in sorted(by_call.items(), key=lambda row: -row[1]))
        print("%6s  %s  (%s sends; %d reads at most: %s)" % (found.get(name, "?"), name, found.get(name + " sends", "?"), total, parts))
    print("Mesa %s; the gate of %d instructions counts with Mesa %s; the gate of %d reads counts on any machine" % (mesa or "?", GATE, GATE_MESA, READS_GATE))
    if not args.gate:
        return 0
    if args.system:
        print("land_shader_size: --gate judges with Mesa %s only; leave --system out" % GATE_MESA)
        return 3
    if mesa != GATE_MESA or "land, Mobile" not in found:
        print("land_shader_size: cannot judge: the pinned compiler answered as Mesa '%s' with %s" % (mesa, sorted(found)))
        return 3
    over = found["land, Mobile"] > GATE or any(total > READS_GATE for total, _by_call in counted.values())
    return 1 if over else 0


if __name__ == "__main__":
    sys.exit(main())
