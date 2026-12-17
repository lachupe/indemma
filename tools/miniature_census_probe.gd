# ticket: FEAT.118
extends "res://tools/lib/tool_base.gd"

# Prints the census of every miniature in the loaded world (tools/miniature_census.gd: footprint, scale, rooms, relief, the
# held rooms' floors against the land, lifted and built rooms, the land over built floors), for the miniatures study
# (docs/tasks/archive/space-model/miniatures-2026-10-26.md) and FEAT.118. One JSON line per miniature with --out=FILE, totals printed.
# tests/miniature_census_smoke.gd holds the same numbers nightly. Headless, read only.
#
#   ./run.sh --headless --script res://tools/miniature_census_probe.gd -- --map=$(tools/store_paths.py map) [--out=FILE]

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const MiniatureCensus = preload("res://tools/miniature_census.gd")

func run() -> void:
	var out: String = ""
	out = HeadlessWorld.argument("out", out)
	var world: Node = HeadlessWorld.open_world(self, "miniature_census_probe")
	if world == null:
		return
	world.auto_load = false
	world.persist_settings = false
	root.add_child(world)
	world.startup_watch.begin_load(HeadlessWorld.require(), HeadlessWorld.OVERLAY)
	if not await await_until(func() -> bool: return not world.loading, 300.0, "the map load"):
		end_test(1)
		return
	var census: Array[Dictionary] = MiniatureCensus.measure((world.catalogue as MapCatalogue).layout)
	checks_run += 1
	print("miniature_census: %s" % JSON.stringify(MiniatureCensus.totals(census)))
	if not out.is_empty():
		var lines: PackedStringArray = []
		for line: Dictionary in census:
			lines.append(JSON.stringify(line))
		var file := FileAccess.open(out, FileAccess.WRITE)
		file.store_string("\n".join(lines) + "\n")
		file.close()
		print("miniature_census: wrote %d lines to %s" % [lines.size(), out])
	end_test(0)
