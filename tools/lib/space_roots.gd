extends RefCounted

const ORIGIN: Vector3i = Vector3i.ZERO

static func wanted(catalogue: MapCatalogue, room: String) -> Array[Dictionary]:
	var layout: MapLayout = catalogue.layout
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var found: Array[Dictionary] = []
	var held: Array = (SpaceRead.spaces_held_by(layout, layout.frame_of(room))["by_room"] as Dictionary).get(room, [])
	for space: StringName in held:
		if policy.space_streamed(catalogue, space):
			found.append({"key": space, "space": space, "side": -1})
	var doors: Dictionary = layout.side_models_of(room)
	for side: int in doors:
		if not catalogue.mapped(room) or policy.way_unknown(catalogue, room, BakedRooms.SIDES[side]):
			continue
		found.append({"key": StringName("%s|%s|%d" % [doors[side]["space"], room, side]), "space": StringName(str(doors[side]["space"])), "side": side})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["key"]) < str(b["key"]))
	return found

static func build(parent: Node, catalogue: MapCatalogue, overlay: MapOverlay, index: BuildingIndex, room: String, entry: Dictionary) -> LocalSpaceRoot:
	var layout: MapLayout = catalogue.layout
	var made := LocalSpaceRoot.new()
	parent.add_child(made)
	if int(entry["side"]) < 0:
		made.configure(catalogue, overlay, entry["space"], index, ORIGIN, layout.frame_of(room))
		made.follow("")
	else:
		made.configure_portal(catalogue, overlay, layout.side_portal(room, int(entry["side"])), index, ORIGIN, layout.frame_of(room))
	return made

static func build_space(parent: Node, catalogue: MapCatalogue, overlay: MapOverlay, index: BuildingIndex, id: StringName, frame: StringName) -> LocalSpaceRoot:
	var made := LocalSpaceRoot.new()
	parent.add_child(made)
	made.configure(catalogue, overlay, id, index, ORIGIN, frame)
	made.follow("")
	return made

static func build_portal(parent: Node, catalogue: MapCatalogue, overlay: MapOverlay, index: BuildingIndex, portal: Dictionary, frame: StringName) -> LocalSpaceRoot:
	var made := LocalSpaceRoot.new()
	parent.add_child(made)
	made.configure_portal(catalogue, overlay, portal, index, ORIGIN, frame)
	return made
