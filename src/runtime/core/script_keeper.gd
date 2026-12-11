extends RefCounted

# Holds every loaded script of the project until GDScriptLanguage::finish(), so that the engine's exit clears all of
# them (FIX.165).
#
# Godot 4.7.2's GDScriptLanguage::finish() walks its list of live scripts, newest first, clearing each one (its
# constants, static vars and functions, which breaks the cycles between scripts), and holds the one it clears while it
# takes the next. When it lets that one go, the script may be freed, and with it its base (`extends`): if the base is
# the very next script of the list and nothing else held it, the walk reads the next of a script that is gone, which
# is null, and stops. Every older script is then never cleared: the cycles among them stay, with every static cache
# they hold (NatureKit's meshes, the RegEx patterns, the materials, the animations) -- 2,345 objects at the exit of
# first_person_smoke since HUD v1 slice 2 (2f5f7bd40) moved the load order, none before it. Nothing of ours is wrong;
# which pair of scripts stops the walk follows only the order the scripts were first loaded in.
# Reproduced with three scripts and no project code (an old.gd and a derived.gd each kept by a preload of itself,
# base.gd loaded just before derived.gd and held only by it): old.gd's static RegEx is left at exit.
#
# hold_loaded(), called once as the process ends (tests/test_support.gd's _finalize(); tests/shared_runner.gd after
# its last test), takes a reference to every script of the project loaded at that moment. While this script holds them
# none is freed during the walk, so it never stops early and clears them all; this script, the first preload of
# either, is the oldest and is cleared last, and letting its list go then frees them all.
#
# Only at the very end: held for a whole session, a script nobody uses would keep its static state between tests.

const ROOTS: PackedStringArray = ["res://src", "res://tests", "res://scenes", "res://addons", "res://bake", "res://tools"]

static var _held: Array[Script] = []

## Takes every .gd under ROOTS that is loaded now (ResourceLoader's cache); returns how many.
static func hold_loaded() -> int:
	for root: String in ROOTS:
		_hold_under(root)
	return _held.size()

static func _hold_under(folder: String) -> void:
	var dir := DirAccess.open(folder)
	if dir == null:
		return
	for name: String in dir.get_directories():
		if not name.begins_with("."):
			_hold_under(folder.path_join(name))
	for name: String in dir.get_files():
		if name.ends_with(".gd"):
			var path: String = folder.path_join(name)
			if ResourceLoader.has_cached(path):
				var script := ResourceLoader.get_cached_ref(path) as Script
				if script != null:
					_held.append(script)
