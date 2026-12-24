# tier: fast
"""cave_shell_top never samples with implicit gradients inside a per-pixel branch (FIX.1436): the mip level there is
undefined. A branch or loop counts as per-pixel unless its condition names only uniforms; a function called from inside
one counts as inside it.

    python3 -m unittest tests.test_shader_branch_sampling

FIX.1445: nor does fragment() read a derivative (dFdx, dFdy, fwidth, an implicit-level sample) after its first discard;
the derivatives are taken first and handed on, to textureGrad where a sample needs them.
"""
# guards: src/*.gdshader src/*.gdshaderinc tools/shader_inputs.py
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import shader_inputs as si  # noqa: E402

SHADER = "src/runtime/world/shaders/cave_shell_top.gdshader"
IMPLICIT = re.compile(r"\b(?:texture|textureProj)\s*\(")
DERIVATIVE = re.compile(r"\b(?:dFdx|dFdy|fwidth|dFdxCoarse|dFdyCoarse|dFdxFine|dFdyFine)\s*\(|\b(?:texture|textureProj)\s*\(")
BRANCH = re.compile(r"\b(if|for|while|switch)\s*\(|\belse\b(?!\s*if\b)")
CALL = re.compile(r"\b([A-Za-z_]\w*)\s*\(")
UNIFORM_NAME = re.compile(r"\buniform\s+(?:(?:lowp|mediump|highp)\s+)?\w+\s+(\w+)")


def closing(code, start, opener, closer):
    depth = 0
    for i in range(start, len(code)):
        if code[i] == opener:
            depth += 1
        elif code[i] == closer:
            depth -= 1
            if depth == 0:
                return i
    raise ValueError("unbalanced %s%s" % (opener, closer))


def statement_end(code, start):
    start += len(code[start:]) - len(code[start:].lstrip())
    if code.startswith("{", start):
        return closing(code, start, "{", "}") + 1
    nested = BRANCH.match(code, start)
    if nested:
        head_end = closing(code, nested.end() - 1, "(", ")") + 1 if nested.group(1) else nested.end()
        end = statement_end(code, head_end)
        other = re.compile(r"\s*else\b").match(code, end)
        return statement_end(code, other.end()) if nested.group(1) == "if" and other else end
    depth = 0
    for i in range(start, len(code)):
        depth += {"(": 1, "{": 1, ")": -1, "}": -1}.get(code[i], 0)
        if code[i] == ";" and depth == 0:
            return i + 1
    return len(code)


def per_pixel_blocks(body, uniforms):
    chain_per_pixel = False
    for match in BRANCH.finditer(body):
        start = match.end()
        if match.group(1):
            end = closing(body, match.end() - 1, "(", ")")
            names = set(re.findall(r"(?<![.\w])[A-Za-z_]\w*", body[start:end])) - {"true", "false"}
            continued = re.search(r"\belse\s*$", body[: match.start()]) is not None
            chain_per_pixel = not names <= uniforms or (continued and chain_per_pixel)
            start = end + 1
        if chain_per_pixel:
            yield body[start : statement_end(body, start)]


def offences(code):
    functions = si.functions_of(code)
    uniforms = set(UNIFORM_NAME.findall(code))
    found = set()
    seen = set()
    todo = [(name, False) for name in si.ENTRY_POINTS if name in functions]
    while todo:
        name, inside = todo.pop()
        if (name, inside) in seen:
            continue
        seen.add((name, inside))
        regions = [(functions[name], inside)]
        if not inside:
            regions += [(block, True) for block in per_pixel_blocks(functions[name], uniforms)]
        for text, per_pixel in regions:
            if per_pixel and IMPLICIT.search(text):
                found.add(name)
            todo += [(callee, per_pixel) for callee in CALL.findall(text) if callee in functions]
    return sorted(found)


def reads_after_discard(code):
    body = si.functions_of(code)["fragment"]
    last = body.rfind("discard")
    if last < 0:
        return []
    return DERIVATIVE.findall(body[statement_end(body, last) :])


class TheRule(unittest.TestCase):
    def found(self, body, helpers=""):
        text = "uniform bool on;\nuniform sampler2D a;\n%s\nvoid fragment() {\n%s\n}\n" % (helpers, body)
        return offences(si.strip_comments(text))

    def test_a_sample_in_a_per_pixel_branch_is_found(self):
        self.assertEqual(self.found("if (UV.x > 0.5) { ALBEDO = texture(a, UV).rgb; }"), ["fragment"])
        self.assertEqual(self.found("if (UV.x > 0.5) ALBEDO = texture(a, UV).rgb;"), ["fragment"])
        self.assertEqual(self.found("if (UV.x > 0.5) {} else { ALBEDO = texture(a, UV).rgb; }"), ["fragment"])

    def test_a_helper_called_from_a_per_pixel_branch_is_inside_it(self):
        helper = "vec4 read() { return texture(a, vec2(0.0)); }"
        self.assertEqual(self.found("if (UV.x > 0.5) { ALBEDO = read().rgb; }", helper), ["read"])
        self.assertEqual(self.found("ALBEDO = read().rgb;", helper), [])

    def test_uniform_branches_explicit_gradients_and_comments_pass(self):
        self.assertEqual(self.found("if (on) { ALBEDO = texture(a, UV).rgb; }"), [])
        self.assertEqual(self.found("if (UV.x > 0.5) { ALBEDO = textureLod(a, UV, 0.0).rgb; }"), [])
        self.assertEqual(self.found("if (UV.x > 0.5) {\n// texture(a, UV) }\n/* } texture(a, UV); */\n}"), [])


class TheOrderOfDiscardAndDerivatives(unittest.TestCase):
    def after(self, body):
        return reads_after_discard(si.strip_comments("uniform sampler2D a;\nvoid fragment() {\n%s\n}\n" % body))

    def test_a_derivative_after_a_discard_is_found(self):
        self.assertEqual(self.after("if (UV.x > 0.5) { discard; }\nvec3 d = dFdx(VERTEX);"), ["dFdx("])
        self.assertEqual(self.after("if (UV.x > 0.5) discard;\nfloat w = fwidth(UV.x);"), ["fwidth("])
        self.assertEqual(self.after("if (UV.x > 0.5) { discard; }\nALBEDO = texture(a, UV).rgb;"), ["texture("])

    def test_derivatives_before_the_discard_and_explicit_levels_pass(self):
        self.assertEqual(self.after("vec3 d = dFdx(VERTEX);\nif (UV.x > 0.5) { discard; }\nALBEDO = textureGrad(a, UV, d.xy, d.xy).rgb;"), [])
        self.assertEqual(self.after("if (UV.x > 0.5) { discard; }\nALBEDO = textureLod(a, UV, 0.0).rgb;"), [])


class TheCaveShell(unittest.TestCase):
    def test_no_implicit_gradients_in_a_per_pixel_branch(self):
        for family in si.FAMILIES:
            with self.subTest(family=family):
                code = si.preprocess(os.path.join(ROOT, SHADER), {}, family)
                self.assertIn("fragment", si.functions_of(code))
                self.assertEqual(offences(code), [])

    def test_no_derivative_after_the_last_discard(self):
        for family in si.FAMILIES:
            with self.subTest(family=family):
                code = si.preprocess(os.path.join(ROOT, SHADER), {}, family)
                self.assertEqual(reads_after_discard(code), [])


if __name__ == "__main__":
    unittest.main()
