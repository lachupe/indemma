# tier: fast
extends "res://tests/test_support.gd"

# One take-up of a layout made again (ARCH.17, src/runtime/editor/overlay_relayout.gd): the document's (a change on disk, an overlay
# adopted) and the editor's step go through OverlayRelayout.take_up(), so the same post-commit steps run after both, and
# neither caller does one of them by hand. What differs (the minimap, the distant map spread over frames) is an argument.
#
#   ./run.sh --headless --script tests/overlay_relayout_smoke.gd

## The steps after the commit, which only OverlayRelayout.take_up() does.
const STEPS: Array[String] = ["LayoutPipeline.commit(", "take_up_ground(", "OverlayRelayout.reload_window(", "follow_ground(",
	"world_terrain.follow(", "show_minimap(", "minimap.show_map("]
const CALLERS: Array[String] = ["res://src/runtime/app/overlay_document.gd"]

func run() -> void:
	for path: String in CALLERS:
		var code: String = _code(path)
		check(code.contains("OverlayRelayout.take_up("), "%s takes a relayout up through OverlayRelayout.take_up()" % path.get_file())
		for step: String in STEPS:
			check(not code.contains(step), "%s does not do %s itself" % [path.get_file(), step])
	var shared: String = _code("res://src/runtime/editor/overlay_relayout.gd")
	for step: String in ["LayoutPipeline.commit(", "take_up_ground(", "reload_window(", "show_minimap(", "room_changed(", "follow_ground("]:
		check(shared.contains(step), "OverlayRelayout.take_up() does %s" % step)
	end_test(0)

## The file's code lines, comments left out.
func _code(path: String) -> String:
	var lines: PackedStringArray = []
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		if not line.strip_edges().begins_with("#"):
			lines.append(line)
	return "\n".join(lines)
