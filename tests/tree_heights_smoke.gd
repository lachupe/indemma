# tier: fast
extends "res://tests/test_support.gd"

const SEEDS: int = 24
const HAIR: float = 0.01

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func site_of(key: String, terrain: String = "FOREST") -> DressingSite:
	var site: DressingSite = DressingSite.warm()
	site.id = key
	site.key = key
	site.terrain = terrain
	site.border_open = [true, true, true, true]
	return site

func rng_of(key: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = key.hash()
	return rng

func heights_of(groups: Dictionary[String, Array], species: Array) -> Array:
	var found: Array = []
	for piece: String in groups:
		if not piece in species:
			continue
		for pose: Transform3D in groups[piece]:
			found.append([piece, NatureKit.height_of(piece) * pose.basis.get_scale().y])
	return found

func within(found: Array, span: Vector2, factor_of: Callable, what: String) -> void:
	check(not found.is_empty(), "%s: trees are drawn" % what)
	for row: Array in found:
		var factor: float = factor_of.call(row[0])
		var tall: float = row[1]
		check(tall >= span.x * factor - HAIR and tall <= span.y * factor + HAIR,
			"%s: a %s drawn %.2f tall, its class %.2f to %.2f times %.2f" % [what, row[0], tall, span.x, span.y, factor])

func species_of(site: DressingSite) -> Array:
	return NatureKit.trial_trees(site.id, 0, NatureKit.TREES[NatureKit.FOREST_TREES[0]], site.mood, site.region, site.species)

func run() -> void:
	table()
	canopies()
	forest()
	dark_wood()
	spill()
	barriers()
	faces()
	print("tree_heights_smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)

func table() -> void:
	check_eq(TreeHeights.refused(), "", "the shipped table gives every height the game asks for")
	check(not TreeHeights.refused(null).is_empty(), "no table is refused")
	for growth: String in TreeHeights.ASKED:
		var fewer: Dictionary = TypedRead.dict_of(TreeHeights.TABLE.data).duplicate(true)
		TypedRead.dict(fewer, "classes").erase(growth)
		check(TreeHeights.refused(fewer).contains(growth), "a table without %s is refused" % growth)
		for field: String in TreeHeights.ASKED[growth]:
			var broken: Dictionary = TypedRead.dict_of(TreeHeights.TABLE.data).duplicate(true)
			TypedRead.dict(TypedRead.dict(broken, "classes"), growth).erase(field)
			check(TreeHeights.refused(broken).contains(growth), "a table without the %s of %s is refused" % [field, growth])

func canopies() -> void:
	var classes: Dictionary = {Canopy.CLOSED: "wood", Canopy.SHADED: "shaded_wood", Canopy.LONE: "lone"}
	for tier: StringName in classes:
		var found: Array = []
		var tall: float = 1.0
		for i: int in range(SEEDS):
			var site: DressingSite = site_of("canopy")
			var groups: Dictionary[String, Array] = {}
			CanopyStand.dress(groups, site, rng_of("%s:%d" % [tier, i]), tier)
			found.append_array(heights_of(groups, species_of(site)))
			tall = NatureKit.trial_tall(site.id, site.mood)
		var growth: String = classes[tier]
		var factor_of: Callable = func(piece: String) -> float:
			return 1.0 if tier == Canopy.LONE else NatureKit.trial_height(piece) * tall
		within(found, TreeHeights.span(growth), factor_of, growth)

func forest() -> void:
	var found: Array = []
	var taller: float = 1.0
	for i: int in range(SEEDS):
		var site: DressingSite = site_of("forest")
		taller = NatureKit.trial_tall(site.id, site.mood)
		for tree_scale: float in [1.0, 4.0]:
			var groups: Dictionary[String, Array] = {}
			TerrainPlacing.dress_forest(groups, site, rng_of("forest:%d" % i), 1.0, tree_scale)
			found.append_array(heights_of(groups, species_of(site)))
	var span := Vector2(TreeHeights.least("room") * TerrainPlacing.TREE_UNEVEN.x, TreeHeights.cap("room") * TerrainPlacing.TREE_UNEVEN.y)
	var factor_of: Callable = func(piece: String) -> float:
		return NatureKit.trial_height(piece) * (taller if NatureKit.is_kit_tree(piece) else 1.0)
	within(found, span, factor_of, "room")

func dark_wood() -> void:
	for own: Array in [[], [20.0, 21.0]]:
		var patch: Dictionary = {} if own.is_empty() else {"tree_height": own}
		var span: Vector2 = TreeHeights.span("dark_wood") if own.is_empty() else Vector2(20.0, 21.0)
		var found: Array = []
		var kit: Dictionary = {}
		var tall: float = 1.0
		for i: int in range(SEEDS):
			var site: DressingSite = site_of("dark")
			kit = NatureKit.trial_deep(site.id, site.mood, site.region, site.species)
			tall = NatureKit.trial_tall(site.id, site.mood)
			var groups: Dictionary[String, Array] = {}
			TerrainPlacing.dress_deep_forest(groups, site, rng_of("dark:%d" % i), patch)
			var living: Array = []
			if kit.is_empty():
				living.append_array(NatureKit.TREES["tree_mirk"])
			else:
				for piece: String in kit["trees"]:
					if not piece in (kit["dead"] as Array):
						living.append(piece)
			found.append_array(heights_of(groups, living))
		var factor_of: Callable = func(piece: String) -> float:
			return 1.0 if kit.is_empty() else NatureKit.trial_height(piece) * tall
		within(found, span, factor_of, "dark wood, %s" % ("the class" if own.is_empty() else "a region's own"))

func spill() -> void:
	var found: Array = []
	for i: int in range(SEEDS):
		var site: DressingSite = site_of("spill", "FIELD")
		site.side.edge = SideFalloff.Room.new()
		site.side.edge.facing = 15
		var groups: Dictionary[String, Array] = {}
		SideDressing.spill(groups, site, rng_of("spill:%d" % i))
		found.append_array(heights_of(groups, species_of(site)))
	var factor_of: Callable = func(piece: String) -> float:
		return NatureKit.trial_height(piece)
	within(found, TreeHeights.span("room_spill"), factor_of, "room_spill")

func barriers() -> void:
	for look: String in GrowthBarrier.ARRANGEMENTS:
		var arrangements: Array = GrowthBarrier.ARRANGEMENTS[look]
		var seen: Dictionary = {}
		for i: int in range(SEEDS):
			var key: String = "tall:%s:%d" % [look, i]
			var arrangement: Dictionary = arrangements[rng_of(key + ":growth").randi() % arrangements.size()]
			var gaps: Array[Vector2] = []
			for piece: Dictionary in GrowthBarrier.plan(key, look, false, gaps):
				if piece["layer"] != "tree":
					continue
				var span: Vector2 = TreeHeights.span(str(arrangement["growth"]))
				var tall: float = piece["size"]
				seen[arrangement["growth"]] = true
				check(tall >= span.x - HAIR and tall <= span.y + HAIR, "%s: a tree %.2f tall, its class %.2f to %.2f" % [arrangement["name"], tall, span.x, span.y])
		var wanted: Dictionary = {}
		for row: Dictionary in arrangements:
			if row.has("growth"):
				wanted[row["growth"]] = true
		check_eq(seen.size(), wanted.size(), "%s: every arrangement with trees draws some" % look)

func faces() -> void:
	var span: Vector2 = TreeHeights.span("face_pine")
	var pines: int = 0
	for i: int in range(SEEDS):
		for piece: Dictionary in FaceDressing.plan("sandstone", i % 4, "top", "tall:%d" % i, false):
			if piece["layer"] != "pine":
				continue
			pines += 1
			var tall: float = piece["tall"]
			check(tall >= span.x - HAIR and tall <= span.y + HAIR, "a face's pine %.2f tall, its class %.2f to %.2f" % [tall, span.x, span.y])
	check(pines > 0, "pines stand on a sandstone face")
