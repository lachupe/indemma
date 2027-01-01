"""FIX.823 (ADR 0223): no exception leaves the embedded core into Godot. Every method a native class of the core's
binding (native/mumecore_godot/) binds for GDScript runs its body inside guarded(), its class's door to the one guard
helper, guard.h's guarded_call() (the binding's only catch): what throws
becomes a core fault that closes the link with its reason, never the game. This forbids a bound method whose body does
not start with guarded(...) (the ratchet is 0; EXEMPT names the bodies that run no code that can throw, with why).

    python3 -m unittest tests.test_native_guards
"""
# guards: native/mumecore_godot/src/*
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCES = ROOT / "native" / "mumecore_godot" / "src"
BIND = re.compile(r"ClassDB::bind_(?:static_)?method\([^;]*?&(\w+)::(\w+)\)\s*;")
# Bound methods that run no code that can throw.
EXEMPT = {
    ("MumeCoreGodot", "version"): "returns a string literal",
    ("HeapTrim", "is_supported"): "returns a compile-time constant",
    ("HeapTrim", "trim"): "one C library call, which throws nothing",
    ("WindowHide", "hide"): "calls of the system's C libraries, which throw nothing",
}


def first_statement(text: str, cls: str, name: str) -> str | None:
    """The text after the opening brace of `cls::name(...)`'s definition, whitespace collapsed; None if not defined."""
    match = re.search(r"\b" + cls + r"::" + name + r"\s*\([^)]*\)\s*(?:const\s*)?\{", text)
    if match is None:
        return None
    return " ".join(text[match.end():match.end() + 200].split())


class NativeGuards(unittest.TestCase):
    def test_every_bound_method_is_guarded(self):
        bound, unguarded = [], []
        for path in sorted(SOURCES.glob("*.cpp")):
            text = path.read_text(encoding="utf-8")
            for cls, name in BIND.findall(text):
                bound.append((cls, name))
                if (cls, name) in EXEMPT:
                    continue
                body = first_statement(text, cls, name)
                if body is None:
                    unguarded.append(f"{path.name}: {cls}::{name}: its definition was not found here")
                elif not re.match(r"(?:return\s+)?guarded\s*\(", body):
                    unguarded.append(f"{path.name}: {cls}::{name}: starts with {body[:60]!r}")
        self.assertGreater(len(bound), 10, "the bind_method calls were not found; has the binding moved?")
        self.assertEqual(unguarded, [], "every bound method runs its body in guarded() (FIX.823, ADR 0223)")

    def test_one_guard_helper(self):
        """The binding catches in one place, guard.h's guarded_call(); a second try/catch would be a second guard."""
        found = []
        for path in sorted(SOURCES.iterdir()):
            if path.suffix not in (".cpp", ".h") or path.name == "guard.h":
                continue
            for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
                if re.search(r"\b(?:try\s*\{|catch\s*\()", line):
                    found.append(f"{path.name}:{number}: {line.strip()}")
        self.assertEqual(found, [], "catch only in guard.h's guarded_call() (FIX.823)")

    def test_exempt_names_are_bound(self):
        text = "".join(p.read_text(encoding="utf-8") for p in SOURCES.glob("*.cpp"))
        bound = set(BIND.findall(text))
        self.assertEqual([key for key in EXEMPT if key not in bound], [], "an EXEMPT entry names no bound method")


if __name__ == "__main__":
    unittest.main()
