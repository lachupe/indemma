# tier: fast
extends "res://tests/test_support.gd"

const PIECE: String = "trees_1119_ancient_giant"

var failed: bool = false

func run() -> void:
	check_crown()
	end_test(1 if failed else 0)

func check_crown() -> void:
	var before: Variant = ProjectSettings.get_setting(GraphicsWords.KIT_SETTING, null)
	var path: String = NatureMeshes.path_of(PIECE, false)
	var drawn: Dictionary[String, int] = {}
	for setting: String in ["full", "light"]:
		ProjectSettings.set_setting(GraphicsWords.KIT_SETTING, setting)
		NatureMeshes.follow_build()
		var scene: PackedScene = KitLoad.scene(path)
		var found: Array[Array] = [[BoxMesh.new(), Transform3D.IDENTITY, null, ""]]
		RoomTrees.crown_shell(path, scene, found)
		check_eq(found.size(), 2, "%s draws the hollow tree as wood and leaf crown" % setting)
		if found.size() != 2:
			continue
		var leaves := found[1][0] as Mesh
		check(leaves.has_meta(Palette.CANOPY_CUTOUT), "%s draws leaf cards, not the scan's lumps" % setting)
		drawn[setting] = leaves.surface_get_array_index_len(0)
	ProjectSettings.set_setting(GraphicsWords.KIT_SETTING, before)
	NatureMeshes.follow_build()
	if drawn.size() == 2:
		check(drawn["light"] < drawn["full"], "the Light tree setting draws fewer leaf triangles")
