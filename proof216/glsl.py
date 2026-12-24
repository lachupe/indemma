import os, re, subprocess
import togl
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def flat(name, defs=(), base=None, renderer=2):
    def read(path):
        own = os.path.join(ROOT, "proof216", os.path.basename(path))
        first = base and os.path.join(ROOT, "proof216", base, os.path.basename(path))
        text = open(first if first and os.path.exists(first) else own if os.path.exists(own) else os.path.join(ROOT, path)).read() + "\n"
        return re.sub(r'#include\s+"res://([^"]+)"', lambda m: read(m[1]), text)
    told = ["-DRENDERER_COMPATIBILITY=0", "-DRENDERER_MOBILE=1", "-DRENDERER_FORWARD_PLUS=2", "-DCURRENT_RENDERER=%d" % renderer] + ["-D" + d for d in defs]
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
        text, n = re.subn(a, lambda m: b, text, count=1, flags=re.S | re.M)
        if n != 1:
            raise SystemExit("not found: " + a)
    return text


def program(g, name, pairs=(), defs=(), keep=None, base=None):
    text = swap(flat(name, defs, base), pairs)
    scene = {"px": 1, "set": {}}
    v = togl.convert(text, scene, "v")
    f = togl.convert(text, scene, "f")
    v = v[:v.rindex("layout(location=30) out")] + GRID
    cut = f.rindex("layout(location=30) in")
    copies = re.search(r"void main\(\)\{ (.*?) mat4 cam=", f[cut:], re.S)[1]
    f = f[:cut] + FRAG % copies
    if keep:
        open(keep + ".vert", "w").write(v)
        open(keep + ".frag", "w").write(f)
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
