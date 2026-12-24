"""bake/land reads the client's settle input (bake/room_rules/settle_input.py document()) only through its readers: settle_rows.solve_part()
(the solve's and the land stage's part, the values a height window keys), read_stage's attach calls (fine.py: each room's own rows into its
record, keyed with the room) and the fine stage's settle rule (settle.py settling_of(), after the windows, handed it by the bake). heights_step.py's
solved() and trial() hand it on to those and read nothing of it (the story cache keys the whole of it). A stage
that took the settle from the context elsewhere, or a new function handed it, would read values no window key holds. No offender is
allowed: the count is held at 0."""
# tier: fast
# reads: none
import ast
import os
import sys
import unittest

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
LAND = os.path.join(ROOT, "bake", "land")

TAKES_FROM_CONTEXT = {"read_stage.py"}
HANDED = {("fine.py", "attach_natural"), ("fine.py", "attach_deck_fronts"), ("fine.py", "attach_house_floors"), ("fine.py", "attach_built_floors"),
          ("settle.py", "settling_of"), ("fine_stage.py", "fine_stamp"), ("fine_stage.py", "fine_stage"), ("settle_rows.py", "solve_part"),
          ("heights_step.py", "solved"), ("heights_step.py", "trial")}


def is_solve_part(node):
    return (isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute) and node.func.attr == "solve_part"
            and isinstance(node.func.value, ast.Name) and node.func.value.id == "settle_rows")


def takes_settle(node):
    if isinstance(node, ast.Call) and isinstance(node.func, ast.Name) and node.func.id == "getattr" and len(node.args) >= 2:
        return isinstance(node.args[1], ast.Constant) and node.args[1].value == "settle"
    return isinstance(node, ast.Attribute) and node.attr == "settle" and isinstance(node.ctx, ast.Load)


def offenders(name, tree):
    parents, out = {}, []
    for parent in ast.walk(tree):
        for child in ast.iter_child_nodes(parent):
            parents[child] = parent
    for node in ast.walk(tree):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
            params = [a.arg for a in node.args.args + node.args.kwonlyargs + node.args.posonlyargs]
            if "settle" in params and (name, node.name) not in HANDED:
                out.append("%s:%d %s() is handed the settle" % (name, node.lineno, node.name))
        elif takes_settle(node):
            parent = parents.get(node)
            if isinstance(parent, ast.Call) and parent.func is node:
                continue
            if name in TAKES_FROM_CONTEXT or (is_solve_part(parent) and parent.args and parent.args[0] is node):
                continue
            out.append("%s:%d takes the settle from the context outside settle_rows.solve_part()" % (name, node.lineno))
    return out


class SettleReads(unittest.TestCase):
    def test_bake_land_reads_the_settle_only_through_its_readers(self):
        found = []
        for name in sorted(os.listdir(LAND)):
            if name.endswith(".py"):
                with open(os.path.join(LAND, name), encoding="utf-8") as handle:
                    found += offenders(name, ast.parse(handle.read(), name))
        self.assertEqual(found, [])

    def test_the_rule_sees_a_read_outside_its_readers(self):
        tree = ast.parse("def stage(ctx):\n    a = getattr(ctx, 'settle', None)\n    b = ctx.settle\n    c = settle_rows.solve_part(ctx.settle)\n"
                         "    solver.settle(a)\n\ndef helper(rooms, settle):\n    return settle\n")
        self.assertEqual(sorted(line.split(" ")[0] for line in offenders("land_stage.py", tree)),
                         ["land_stage.py:2", "land_stage.py:3", "land_stage.py:7"])


if __name__ == "__main__":
    sys.exit(unittest.main())
