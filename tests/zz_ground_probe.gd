# tier: map own
extends SceneTree

const BakedLayout = preload("res://src/shared/map/baked_layout.gd")

func _initialize() -> void:
	var worlds: Array[String] = [
		"/workspace/out/runs/fix-bugfixing-bake-1228j-1229-043229-61156/world",
		ProjectSettings.globalize_path("res://data/world"),
	]
	for folder: String in worlds:
		print("WORLD ", folder)
		var rows: WorldRows = BakedLayout.open(folder)
		if rows == null:
			print("NO LAYOUT")
			continue
		for id: String in ["34340", "34341", "34353", "34378", "34379", "95065"]:
			var record: Dictionary = rows.row(MapLayout.GROUND_TABLE, id)
			print("ROOM ", id, " ", var_to_str(record).replace("\n", " "))
	print("zz_ground_probe: passed")
	quit(0)
