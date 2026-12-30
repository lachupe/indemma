"""Regression fixtures for the source checks used by architecture_smoke."""
import json
import re
import tempfile
import unittest
from pathlib import Path

from tools.architecture_scan import (Source, additional_hits, carried, deferred_report, mume_reads, pattern_hits, typing_report,
                                     untyped_choices)
from tools.text_check import Rules

ROOT = Path(__file__).resolve().parents[1]


class TypingRules(unittest.TestCase):
    def settings(self, limit):
        return {"roots": ["res://src"], "rules": {"res://src": 0, "res://tests": 1}, "warnings": ["unsafe_cast"],
                "ceilings": {"directory_rules_excluded": 1, "unsafe_warning_ignores": limit}}

    def test_a_conversion_must_lower_the_ceiling_and_cannot_be_reversed(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            settings = self.settings(0)
            self.assertFalse(typing_report(root, settings)["problems"])
            settings["rules"]["res://src"] = 2
            self.assertTrue(typing_report(root, settings)["problems"])
            settings["ceilings"]["directory_rules_excluded"] = 0
            self.assertFalse(typing_report(root, settings)["problems"])
            settings["rules"]["res://src"] = 0
            self.assertTrue(typing_report(root, settings)["problems"])

    def test_project_exclusions_match_the_ceiling(self):
        project = (ROOT / "project.godot").read_text()
        rules = json.loads(re.search(r"^gdscript/warnings/directory_rules=(\{[^}]*\})", project, re.M)[1])
        ceiling = json.loads((ROOT / "tests/architecture_allowlist.json").read_text())["typing"]["directory_rules_excluded"]
        self.assertEqual(sum(value == 0 for value in rules.values()), ceiling)

    def test_ignores_inside_comments_and_strings_are_not_annotations(self):
        sample = """# @warning_ignore('unsafe_cast')
var doc = '''text
@warning_ignore_start("unsafe_cast")
'''
print('@warning_ignore("unsafe_cast")')
@warning_ignore('integer_division') # "unsafe_cast"
"""
        self.assertEqual(list(Source(sample).suppressions({"unsafe_cast"})), [])

    def test_multiline_and_multiple_ignores_need_real_reasons(self):
        sample = """# known type
@warning_ignore_start(
    "integer_division", # )
    'unsafe_cast'
)
@warning_ignore('integer_division') @warning_ignore("UNSAFE_CAST") var s = '#'
@warning_ignore(
    "unsafe_cast"
) # checked
"""
        self.assertEqual(list(Source(sample).suppressions({"unsafe_cast"})), [(2, True), (6, False), (7, True)])
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "src"
            path.mkdir()
            (path / "example.gd").write_text(sample)
            report = typing_report(Path(folder), self.settings(2))
            self.assertEqual(report["ignores"], 3)
            self.assertEqual(len(report["problems"]), 2)
            self.assertIn("example.gd:6", report["problems"][0])

    def test_the_report_names_a_node_carried_to_a_later_call(self):
        with tempfile.TemporaryDirectory() as folder:
            (Path(folder) / "src").mkdir()
            (Path(folder) / "src/example.gd").write_text("func a(node: Node) -> void:\n\tdress.call_deferred(node)\n")
            problems = typing_report(Path(folder), self.settings(2))["problems"]
            self.assertTrue(any("src/example.gd:2: a later call carries `node`" in problem for problem in problems), problems)

    def test_a_typed_list_never_takes_an_untyped_literal_from_a_ternary(self):
        sample = """var a: Array[int] = list() if ready else []
var b: Array[Array] = [] if ready else list()
static var c: Dictionary[String, bool] = list() if ready else {}
var d: Array[int] = (list() if ready
    else [])
var e: Array[int] = list() if ready else other() if late else [1]
var f: Array[int] = list() if ready else ([] as Array[int])
var g: Array[int] = [one if ready else two]
var h: Array = list() if ready else []
var i: Array[int] = pick([] if ready else {})
# var j: Array[int] = list() if ready else []
"""
        self.assertEqual(list(untyped_choices(Source(sample))), [1, 2, 3, 4, 6])

    def test_no_script_of_src_holds_the_ternary_form(self):
        found = [f"{path.relative_to(ROOT)}:{line}" for path in sorted((ROOT / "src").rglob("*.gd"))
                 for line in untyped_choices(Source(path.read_text(encoding="utf-8")))]
        self.assertEqual(found, [])


class ArchitectureReads(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        rules = Rules((ROOT / "tests/architecture_smoke.gd").read_text())
        cls.patterns = {kind: re.compile(rules.kinds[kind], re.M) for kind in
                        ("file_write", "json_read", "protocol", "hud_colour_literal", "private_reach", "thread_new")}

    def test_a_swapped_discovery_policy_is_looked_for_in_every_code_folder(self):
        rules = Rules((ROOT / "tests/architecture_smoke.gd").read_text())
        for rel in ("tools/found_gd/rooms/secrets_hidden.gd", "tools/lib/baked_fixture.gd", "tests/face_opening_smoke.gd",
                    "src/shared/map/map_catalogue.gd", "bake/a_step.gd"):
            self.assertTrue(rules.applies("discovery_swap", rel), rel)
        self.assertFalse(rules.applies("discovery_swap", "src/runtime/profile/discovery_policy.gd"))
        pattern = {"discovery_swap": re.compile(rules.kinds["discovery_swap"], re.M)}
        sample = "map.discovery = null\nmap.set(\"discovery\", null)\nif map.discovery == null:\n    pass\n"
        self.assertEqual(pattern_hits(Source(sample), pattern), {"discovery_swap": [1, 2]})

    def test_logical_calls_leave_comments_and_quoted_code_alone(self):
        sample = """var file = FileAccess.open(
    path, # Thread.new()
    FileAccess.WRITE)
var value = JSON.parse_string(
    FileAccess.get_file_as_string(path))
var example = 'Thread.new() # FileAccess.open(path, FileAccess.WRITE)'
var text = '''a
Thread.new()
'''
var channel = 'Room.Info'  # "Room.Info"
var tint = "#FFFFFF" # #FFFFFF
"""
        self.assertEqual(pattern_hits(Source(sample), self.patterns),
                         {"file_write": [1], "json_read": [4], "protocol": [10], "hud_colour_literal": [11]})

    def test_both_quote_styles_literal_paths_and_code_names(self):
        sample = """var a = preload(
    'res://src/a.gd')
var b = load ("../b.gd")
var c: Top
var d = ResourceLoader.load("res://src/d.gd")
var e = "Top" # load('res://src/fake.gd')
var f = 'preload("res://src/hidden.gd")'
"""
        self.assertEqual(list(Source(sample).references({"Top": "src/top.gd"}, "src/core/example.gd")),
                         [("src/top.gd", "Top", 4), ("src/a.gd", "a.gd", 2), ("src/b.gd", "b.gd", 3), ("src/d.gd", "d.gd", 5)])

    def test_new_static_indexed_typed_and_chained_receivers_are_separate_from_existing_limits(self):
        sample = """class_name Owned
func run():
    Owned._ok()
    self._ok()
    super._ok()
    Other._static()
    (thing as Other)._typed()
    items[i]._field
    owner.child._member()
    get_child()._private()
    Other._static()
    print("Other._fake()")
"""
        source = Source(sample)
        self.assertEqual(pattern_hits(source, self.patterns)["private_reach"], [9])
        hits = additional_hits("src/a.gd", source, lambda: "Other._static()")
        self.assertEqual([line for line, _ in hits["private_reach"]], [7, 8, 10, 11])
        self.assertFalse(any(additional_hits("src/a.gd", source, lambda: sample).values()))

    def test_same_method_names_in_separate_classes_have_separate_call_graphs(self):
        sample = """class A:
    func on_output(text):
        self.read(text)
    func read(text):
        if text.contains("foo"): return
class B:
    func read(text):
        if text.ends_with("bar"): return
    func other(): pass
"""
        self.assertEqual(mume_reads(Source(sample)), [5])

    def test_registered_signal_callable_and_inline_handlers(self):
        sample = """func setup():
    router.on_terminal(
        self.consume.bind(1))
    link.terminal_output.connect(Callable(self, 'other'))
    router.on_terminal(func(text): text.contains('x'))
    # router.on_terminal(ignore)
func consume(text): text.match('yes')
func other(text): text.begins_with('more')
func ignore(text): text.contains('no')
"""
        self.assertEqual(mume_reads(Source(sample)), [5, 7, 8])

    def test_split_registration_helper_and_terminal_reads_keep_physical_locations(self):
        sample = """func setup():
    (router.on_terminal
        (self.inspect_line))
    (link.terminal_output
        .connect
        (Callable(self, 'other')))
func inspect_line(text):
    return (matches
        (text))
func matches(text):
    return (text.contains
        ('danger'))
func other(text):
    return (text
        .ends_with
        ('!'))
func untouched(text):
    return (text.contains
        ('safe'))
"""
        self.assertEqual(mume_reads(Source(sample)), [11, 15])

    def test_split_inline_registration_stays_in_its_class(self):
        sample = """class A:
    func setup():
        (router.on_terminal
            (func(text):
                return (read
                    (text))))
    func read(text): return text.match('a')
class B:
    func read(text): return text.match('b')
"""
        self.assertEqual(mume_reads(Source(sample)), [7])


class LaterCalls(unittest.TestCase):
    def found(self, sample):
        return [name for _line, name in carried(Source(sample))]

    def test_a_node_carried_to_a_later_call_is_refused(self):
        sample = """var queue := IoQueue.new()
var scroll: ScrollContainer

func a(node: Node, rows: Array, loose) -> void:
	dress.call_deferred(node)
	scroll.ensure_control_visible.call_deferred(scroll)
	root.add_child.call_deferred(queue)
	call_deferred("dress", loose)
	set_deferred(&"owner", node.owner)
	each.call_deferred(rows)
	dress.bind(node).call_deferred()
	get_tree().create_timer(1.0).timeout.connect(
		dress.bind(node))
	Later.after(scroll, 1.0, dress.bind(node))
	Later.deferred(dress.bind(node), [])
	get_tree().call_group_flags(SceneTree.GROUP_CALL_DEFERRED, &"all", &"dress", node)
	signalled.connect(func(one: Node) -> void:
		dress.call_deferred(one))
"""
        self.assertEqual(self.found(sample), ["node", "scroll", "queue", "loose", "node.owner", "rows", "node", "node", "node", "node", "node", "one"])

    def test_values_and_the_owner_of_a_timer_are_allowed(self):
        sample = """enum Kind { A }
var beside: Rect2

func a(node: Node, index: int, names: Array[String], kind: Kind, then: Callable) -> void:
	place.call_deferred(beside)
	switch.call_deferred(index, names, kind, then, "node", &"x", -1.5, true, null, Vector2.ZERO, Box.LIMIT)
	take.call_deferred(node.get_instance_id())
	then.call_deferred(then.call())
	set_deferred("size", get_combined_minimum_size())
	call_deferred("open")
	dress.call_deferred()
	Later.deferred(dress, [node])
	Later.after(node, 1.0, dress.bind(node, index))
	get_tree().create_timer(1.0).timeout.connect(dress.bind(index))
	button.pressed.connect(dress.bind(node))
"""
        self.assertEqual(self.found(sample), [])

    def test_the_tree_carries_none(self):
        self.assertEqual(deferred_report(ROOT, ["res://src"]), [])
