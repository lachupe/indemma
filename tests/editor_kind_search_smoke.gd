# tier: fast
extends "res://tests/test_support.gd"

# FEAT.403, the props editor's kind search: it reads names as they are shown, so a space and an underscore are the same
# ("weapon rack" finds weapon_rack), a typed look or side is left off, and a search that finds nothing says so in the list
# and chooses nothing. editor_smoke.gd has the editor itself.
#
#   ./run.sh --headless --script tests/editor_kind_search_smoke.gd

var failed: bool = false

func run() -> void:
	check(OverlayEditorPanel.kind_matches("stone bench", "stone_bench", "edge") and OverlayEditorPanel.kind_matches("Stone_Bench", "stone_bench", "edge")
		and OverlayEditorPanel.kind_matches("bench:worn@east", "stone_bench", "edge") and OverlayEditorPanel.kind_matches("", "x", "edge")
		and not OverlayEditorPanel.kind_matches("stone bench", "stone_circle", "edge"), "Spaces and underscores are the same in the search")
	var panel := OverlayEditorPanel.new()
	panel.filter.text = "weapon rack"
	panel.fill_kinds()
	check(panel.kinds.item_count >= 1 and str(panel.kinds.get_item_metadata(0)) == "weapon_rack" and "weapon rack" in panel.kinds.get_item_text(0),
		"Typing the name as shown lists weapon_rack")
	check(panel.kinds_count.text.ends_with(" kinds") and panel.kinds_count.text.contains(" of "), "the search says how many kinds it shows of all: %s" % panel.kinds_count.text)
	panel.filter.text = "zzqx nothing"
	panel.fill_kinds()
	check(panel.kinds.item_count == 1 and panel.kinds.is_item_disabled(0) and "No kind matches" in panel.kinds.get_item_text(0) and panel.chosen_kind().is_empty(),
		"A search with no match says so and chooses nothing")
	check(panel.kinds_count.text.begins_with("0 of "), "and counts none: %s" % panel.kinds_count.text)
	panel.free()
	print("Editor kind search smoke: done")
	end_test(1 if failed else 0)
