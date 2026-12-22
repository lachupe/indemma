# tier: fast
extends "res://tests/test_support.gd"

const Census = preload("res://tools/warm_kinds_census.gd")
const RATCHET: String = "res://tests/unheld_kinds_ratchet.json"

var failed: bool = false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	var census := Census.new()
	var text: String = census.held_set(root, Census.shipped_of(Census.WALK), Census.walks_shipped())
	if FileAccess.get_file_as_string(ShaderWarmup.SHIPPED) != text:
		print("warm_kinds_smoke: STALE: data/render/warm_kinds.json is behind the figures and catalogues (%s): run tools/warm_kinds.sh and commit it" % census.counts())
	check(census.dropped.is_empty(), "every held kind can be made: %s" % ", ".join(census.dropped))
	check(census.needs_dropped.is_empty(), "every need names a shader: %s" % ", ".join(census.needs_dropped))
	check(not census.owners.is_empty(), "the owners that draw outside the figures and catalogues are asked (%s)" % Census.ASK)
	check(census.unread.is_empty(), "every owner's %s entry is a piece, or a material on what was found: %s" % [Census.ASK, ", ".join(census.unread)])
	var alone: PackedStringArray = census.walk_only()
	check(alone.is_empty(), "every material held has an owner or a catalogue that draws it, none the walk alone (%s, ShaderWarmup.%s): %s" % [Census.ASK, "ON_WALKED", ", ".join(alone)])
	var table: Dictionary = ShaderWarmup.read_needs(ShaderWarmup.SHIPPED)
	var stale: PackedStringArray = []
	var owned: Dictionary = census.owned_needs()
	for id: String in owned:
		if table.get(id) != owned[id]:
			stale.append(id)
	check(stale.is_empty(), "the shipped file carries the needs each owner gives: %s" % ", ".join(stale))
	var unheld: PackedStringArray = census.shader_files_unheld()
	var most: int = int((JsonFile.read(RATCHET) as Dictionary).get("shader_files_on_no_format", 0))
	if unheld.size() > most:
		print("warm_kinds_smoke: WARNING: %d spatial shader files held on no format, more than %d (%s): %s" % [unheld.size(), most, RATCHET,
			", ".join(unheld)])
	walks_expire()
	walk_alone_named()
	print("warm_kinds_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)


func walks_expire() -> void:
	var shader: String = WarmMaterials.shader_paths()[0]
	var stays: Dictionary = {"m": shader, "f": Mesh.ARRAY_FORMAT_VERTEX, "p": Mesh.PRIMITIVE_POINTS, "i": false}
	var leaves: Dictionary = {"m": shader, "f": Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_TEX_UV2, "p": Mesh.PRIMITIVE_POINTS, "i": false}
	var held: Array[Dictionary] = Census.walked_again([], [stays, leaves], 1)
	for walk: int in range(2, 2 + Census.UNSEEN_MOST):
		held = Census.walked_again(held, [stays], walk)
		var by_id: Dictionary[String, Dictionary] = {}
		for kind: Dictionary in held:
			by_id[ShaderWarmup.kind_id(kind)] = kind
		var unseen: int = walk - 1
		check(Census.unseen_too_long(by_id[ShaderWarmup.kind_id(leaves)], walk) == (unseen >= Census.UNSEEN_MOST)
			and not Census.unseen_too_long(by_id[ShaderWarmup.kind_id(stays)], walk) and int(by_id[ShaderWarmup.kind_id(stays)]["w"]) == walk,
			"a walk kind unseen in %d walks %s, one seen stays" % [unseen, "leaves" if unseen >= Census.UNSEEN_MOST else "stays"])
	var census := Census.new()
	var text: String = census.held_set(root, held, 1 + Census.UNSEEN_MOST)
	check(census.expired.has(ShaderWarmup.kind_id(leaves)) and not census.found.has(ShaderWarmup.kind_id(leaves))
		and text.contains("\"walks\": %d," % (1 + Census.UNSEEN_MOST)), "the held set leaves it out and counts the walks")


func walk_alone_named() -> void:
	var census := Census.new()
	census.found.assign({"a": {"m": "walked", "s": Census.WALK}, "b": {"m": "owned", "s": Census.CATALOGUE},
		"c": {"m": "owned", "s": Census.WALK}, "d": {"m": "worn", "s": Census.FIGURE}})
	check(census.walk_only() == PackedStringArray(["walked"]), "a material only the walk holds is named, one an owner also draws is not")
