"""Only the SSR water include declares hint_screen_texture; plain water variants never copy the screen (PERF.50; principle 1, ratchet 0).

    python3 -m unittest tests.test_shader_screen_copy
"""
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SKIP = {".git", ".godot", "storage", "keep", "node_modules"}
SSR_OWNER = "src/runtime/world/shaders/water_ssr.gdshaderinc"
SCREEN_TEX = re.compile(r"\bhint_screen_texture\b")
DEPTH_TEX = re.compile(r"\bhint_depth_texture\b")
INCLUDE_RE = re.compile(r'^\s*#include\s+"res://([^"]+)"', re.MULTILINE)
COMMENTS = re.compile(r'"[^"]*"|//[^\n]*|/\*[\s\S]*?\*/')


def strip_comments(code):
    return COMMENTS.sub(lambda m: m.group(0) if m.group(0).startswith('"') else "\n" * m.group(0).count("\n"), code)


def expand_shader(rel, defines):
    path = os.path.join(ROOT, rel)
    with open(path, encoding="utf-8") as handle:
        raw = strip_comments(handle.read())
    active = [True]
    out = []
    for line in raw.splitlines():
        stripped = line.strip()
        if stripped.startswith("#define "):
            if all(active):
                parts = stripped.split()
                if len(parts) >= 2:
                    defines.add(parts[1])
            continue
        if stripped.startswith("#if "):
            active.append(all(active))
            continue
        if stripped.startswith("#ifdef "):
            name = stripped.split()[1]
            active.append(all(active) and name in defines)
            continue
        if stripped.startswith("#ifndef "):
            name = stripped.split()[1]
            active.append(all(active) and name not in defines)
            continue
        if stripped.startswith("#else"):
            parent = all(active[:-1]) if len(active) > 1 else True
            active[-1] = parent and not active[-1]
            continue
        if stripped.startswith("#endif"):
            if len(active) > 1:
                active.pop()
            continue
        if not all(active):
            continue
        inc = INCLUDE_RE.match(line)
        if inc:
            out.append(expand_shader(inc.group(1), defines))
        else:
            out.append(line)
    return "\n".join(out)


class ShadersGuardScreenCopy(unittest.TestCase):
    def test_no_shader_declares_screen_texture_outside_ssr_owner(self):
        found = []
        for base, dirs, files in os.walk(ROOT):
            dirs[:] = [name for name in dirs if name not in SKIP]
            for name in files:
                if not name.endswith((".gdshader", ".gdshaderinc")):
                    continue
                path = os.path.join(base, name)
                rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
                if rel == SSR_OWNER:
                    continue
                with open(path, encoding="utf-8") as handle:
                    plain = strip_comments(handle.read())
                for number, line in enumerate(plain.splitlines(), 1):
                    if SCREEN_TEX.search(line):
                        found.append("%s:%d %s" % (rel, number, line.strip()))
        self.assertEqual(found, [], "hint_screen_texture belongs only in water_ssr.gdshaderinc")

    def test_plain_water_variants_drop_screen_copy_and_surface_drops_depth(self):
        surface_plain = expand_shader("src/runtime/world/shaders/water_surface.gdshader", set())
        reach_plain = expand_shader("src/runtime/world/shaders/water_reach.gdshader", set())
        surface_ssr = expand_shader("src/runtime/world/shaders/water_surface_ssr.gdshader", set())
        reach_ssr = expand_shader("src/runtime/world/shaders/water_reach_ssr.gdshader", set())
        self.assertIsNone(SCREEN_TEX.search(surface_plain))
        self.assertIsNone(DEPTH_TEX.search(surface_plain))
        self.assertIsNone(SCREEN_TEX.search(reach_plain))
        self.assertIsNotNone(DEPTH_TEX.search(reach_plain))
        self.assertIsNotNone(SCREEN_TEX.search(surface_ssr))
        self.assertIsNotNone(DEPTH_TEX.search(surface_ssr))
        self.assertIsNotNone(SCREEN_TEX.search(reach_ssr))


if __name__ == "__main__":
    unittest.main()
