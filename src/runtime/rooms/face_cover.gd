class_name FaceCover
extends RefCounted
## A door hidden from one face only (FIX.434): the bake lays the doorway on the side, and names in the entrance row's look
## (side_pieces.bin `entrances[key][4].secret_faces`, bake/side_frame.py header_look()) each face's state: the hidden face's `cover` (a door's
## cover word, rocks or curtain; else the hidden face's kit, whose wall stands; else its course kind), `found_leaf` and `found_material`.
## The game decides only the state: until the hidden face's room has found the door (DiscoveryPolicy.secret_found()), a cover stands on
## the hidden face over the doorway, and the doorway hangs the seeing face's own leaf (a door like any other from there); once found, the
## cover gives way to the found leaf. Nothing here reads a word of the room or the door: `cover` picks a piece by the bake's word alone.
##
## The cover is drawn on the hidden face only: a kit's wall module with its back on the side's line and its body in the hidden room, as
## the walls either side of the doorway stand (CaveKit.WALL_DEPTH), or a screen of the course's own pieces (RoomBorders.ACCENTS) on that
## side of the line. Both rooms build the same pair (the window shows one copy, EdgeLayer.owns_side()), so either copy shows it right.
## It is static: it stays when the door opens (DoorState swings the leaf behind it), and goes when the door is found and the room is built
## again.
##
## A way-in model's side (SpaceNesting.outer_portal(): the model holds its own door, the room hangs none) hidden from the room: the same
## cover stands in front of the model's door on the room's face while Discovery mode hides it (model_cover()): a screen of the door's own
## cover or of the land's rocks or hedge (model_cover_word()), never a wall of dressed stone.

const NODE: String = "FaceCover"
## The words of `cover` that are a screen of a course's pieces (RoomBorders.ACCENTS): the door's own rocks or curtain, and the courses
## of the land.
const SCREENS: Dictionary = {"rocks": "rocks", "curtain": "rocks", "hedge": "hedge", "fence": "fence", "palisade": "palisade", "wall": "wall"}
## The course kinds whose cover is a kit family's wall module (CaveRule.FAMILIES): dressed stone, and the land's rock.
const FAMILY_OF: Dictionary = {"stone": "worked", "cut_rock": "natural", "rock": "natural"}
## How far in front of the side's line the cover's back stands, so it does not meet the doorway piece's own faces.
const PROUD: float = 0.04
## How much wider than the gap a wall cover stands, so it laps the doorway's jambs.
const LAP: float = 0.6
## How much of a segment a kit's wall piece must span to be a cover (wall()).
const WHOLE: float = 0.75
## The leaves of a secret that are a piece of the wall itself (bake/side_frame.py WALL_LEAVES): the bake runs its kit wall whole over them, and
## no cover is wanted (secret_wall()).
const WALL_LEAVES: Array[String] = ["slab", "furniture", "cloth", "inlay", "rockdoor"]
## How much wider than a segment the cover over a secret's kit doorway stands (secret_wall()): over the doorway piece's own jambs.
const DOORWAY_LAP: float = 0.6

## The faces of room `id`'s side `side` where the door is hidden from one only: {"hidden": face, "seen": face}, each face
## {room, dir, side, cover, found_leaf, found_material}; {} where the side has no such row (no secret, or hidden from both or neither).
static func faces_of(build: RoomBuild, id: String, side: int) -> Dictionary:
	return faces_of_look(build.entrance_look(id, side)) if build != null else {}

## The same from an entrance row's look (side_pieces.bin `entrances[key][4]`).
static func faces_of_look(look: Dictionary) -> Dictionary:
	var faces: Variant = look.get("secret_faces", {})
	if not faces is Dictionary or (faces as Dictionary).size() != 2:
		return {}
	var out: Dictionary = {}
	for key: String in faces:
		var face: Dictionary = (faces as Dictionary)[key] if (faces as Dictionary)[key] is Dictionary else {}
		var shown: Dictionary = {"room": str(face.get("room", key.get_slice(":", 0))), "dir": key.get_slice(":", 1),
			"side": MapPresentation.SIDES.find(key.get_slice(":", 1)), "cover": str(face.get("cover", "")),
			"found_leaf": str(face.get("found_leaf", "")), "found_material": str(face.get("found_material", ""))}
		out["hidden" if bool(face.get("secret", false)) else "seen"] = shown
	return out if out.size() == 2 else {}

## Whether the hidden face's room has found the door (the game's state).
static func found(catalogue: MapCatalogue, hidden: Dictionary) -> bool:
	return catalogue != null and catalogue.discovery != null and catalogue.discovery.secret_found(str(hidden["room"]), str(hidden["dir"]))

## The record the doorway hangs (DoorLeafDispatch.hang()): the seeing face's own door while not found; found, the same with the hidden
## face's found leaf and material (DoorLeafDispatch.state_look()).
static func record(build: RoomBuild, faces: Dictionary, is_found: bool) -> Dictionary:
	var seen: Dictionary = faces["seen"]
	var door: Dictionary = EdgeWays.door_on(build.catalogue, build.overlay, str(seen["room"]), int(seen["side"])) if build != null else {}
	if not is_found:
		return door
	var hidden: Dictionary = faces["hidden"]
	var shown: Dictionary = door.duplicate()
	shown["found_leaf"] = hidden["found_leaf"]
	shown["found_material"] = hidden["found_material"]
	return DoorLeafDispatch.state_look(shown, true)

## Hangs the doorway of `view`'s side `side` where it is hidden from one face only (RoomDoors.build_doorway()): the seeing face's leaf, and
## while not found the cover on the hidden face. Returns the leaf name hung, NODE where a cover stands (no words over it: they would give the
## door away from the hidden face), "" where the side is no such (the caller hangs its door as any other).
static func hang(view: MapRoomView, frame: Node3D, surface: Node3D, turn: Transform3D, side: int, wall: String, gap: float,
		context: Dictionary) -> String:
	var faces: Dictionary = faces_of(view.room_build, view.id, side)
	if faces.is_empty():
		return ""
	var hidden: Dictionary = faces["hidden"]
	var known: bool = found(view.room_build.catalogue, hidden)
	var leaf: String = DoorLeafDispatch.hang(view, record(view.room_build, faces, known), frame, surface, turn, side, known, wall,
		DoorLeafDispatch.counts(view), context)
	if not known and not rock_hides(view) and stand(view, frame, turn, str(hidden["cover"]), gap if not is_nan(gap) else 1.4, str(hidden["room"]) == view.id,
			"%s:%s" % [hidden["room"], hidden["dir"]]) != null:
		return NODE
	return leaf

## Whether the room stands in a cave shell, whose own rock hides a secret until it is found (CaveSecretDraw): no cover is placed there.
static func rock_hides(view: MapRoomView) -> bool:
	return view.room_build != null and view.room_build.in_shell(view.id)

## The doorway's leaf (RoomDoors.build_doorway()): hang()'s, with `wall` "" for a box ("": not one-faced), else the secret's whole
## wall while it is not found (secret_wall(), FIX.512): NODE then; "" where neither stands.
static func hang_or_wall(view: MapRoomView, frame: Node3D, surface: Node3D, turn: Transform3D, side: int, wall: String, gap: float,
		context: Dictionary, door: Dictionary) -> String:
	var leaf: String = hang(view, frame, surface, turn, side, "" if wall == "box" else wall, gap, context)
	return NODE if leaf.is_empty() and secret_wall(view, frame, turn, side, wall, door) else leaf

## FIX.512 (decided by Fable, 2026-11-14, option B): a secret in a kit wall whose leaf is a door (not a piece of the wall, WALL_LEAVES) has its
## doorway in the wall the bake lays (bake/side_frame.py whole_of(): the user, "there is both wall and door"). While Discovery mode has not
## shown it to the character (DiscoveryPolicy.secret_unknown(): never with the mode off), a whole wall module of the side's kit stands over that
## doorway on both faces, no hint of it; found, the room is built again and the door hangs in its doorway. `wall` the kit family the side's wall
## is built in (DoorArch.hold()), "" or "box" where no kit walls it. Whether a cover stands (the caller then hangs no leaf).
static func secret_wall(view: MapRoomView, holder: Node3D, turn: Transform3D, side: int, wall: String, door: Dictionary) -> bool:
	if rock_hides(view) or not bool(door.get("secret", false)) or bool(door.get("described", false)) or wall.is_empty() or wall == "box" \
			or str(door.get("leaf", "")) in WALL_LEAVES:
		return false    # (a secret its words describe openly, ADR 0145, is drawn as found from the start: no cover)
	var catalogue: MapCatalogue = view.room_build.catalogue if view.room_build != null else null
	if catalogue == null or catalogue.discovery == null \
			or not catalogue.discovery.secret_unknown(catalogue, view.id, MapPresentation.SIDES[side]):
		return false
	var kit: String = view.side_kits[side] if side < view.side_kits.size() else ""
	var cover: String = kit if not WallKitRule.base(kit).is_empty() else wall
	var made: bool = false
	for inward: bool in [true, false]:
		made = stand(view, holder, turn, cover, CaveKit.SEGMENT + DOORWAY_LAP - LAP, inward, view.edge_key(side)) != null or made
	return made

## Stands the cover of word `cover` on the hidden face of the side `turn` frames (its origin on the side's line at the gap's middle, +Z out
## of `view`'s room), `gap` wide: inward (the hidden face is `view`'s own) or outward. Returns the node, null where nothing stands (no
## piece for the word, or its pack missing).
static func stand(view: MapRoomView, holder: Node3D, turn: Transform3D, cover: String, gap: float, inward: bool, seed_key: String) -> Node3D:
	var node := Node3D.new()
	node.name = NODE
	node.set_meta("cover", cover)
	# The cover's own frame: +Z into the hidden room, its back on the line.
	node.transform = turn * Transform3D(Basis(Vector3.UP, 0.0 if not inward else PI), Vector3(0.0, 0.0, PROUD * (-1.0 if inward else 1.0)))
	holder.add_child(node)
	var width: float = maxf(gap, 1.4) + LAP
	var made: bool = false
	if SCREENS.has(cover):
		made = screen(view, node, str(SCREENS[cover]), width, seed_key)
	else:
		made = wall(view, node, cover, width, seed_key)
	if not made:
		node.free()
		return null
	return node

## A kit's wall module across the gap, body toward +Z: the kit named (WallKitRule), else the family the course kind is drawn in.
static func wall(view: MapRoomView, node: Node3D, cover: String, width: float, seed_key: String) -> bool:
	var family: String = WallKitRule.base(cover)
	var kit: String = cover if not family.is_empty() else ""
	if family.is_empty():
		family = cover if CaveRule.FAMILIES.has(cover) else str(FAMILY_OF.get(cover, ""))
	if family.is_empty() or not CaveRule.available(family):
		return false
	var mesh: Mesh = CaveKit.mesh("wall", family, kit)
	# A kit whose wall is no whole wall (a ruin's broken stub, narrower than WHOLE of a segment) would leave the doorway showing beside
	# it: the family's own plain wall stands for it.
	if mesh != null and not kit.is_empty() and mesh.get_aabb().size.x < WHOLE * CaveKit.SEGMENT:
		mesh = CaveKit.mesh("wall", family)
	if mesh == null:
		return false
	var piece := MeshInstance3D.new()
	piece.name = "CoverWall"
	piece.mesh = mesh
	var rng := RandomNumberGenerator.new()
	rng.seed = (seed_key + ":face-cover").hash()
	piece.material_override = view.shaded_material(mesh, 1 + rng.randi() % 3)
	# The kit's pieces face into the room that built them (-Z of the side's frame): turned to face +Z, the hidden room.
	# Stretched across by the mesh's own bounds (a kit's wall is not always a whole segment wide, nor centred on its origin).
	var box: AABB = mesh.get_aabb()
	var across: float = width / maxf(box.size.x, 0.5)
	piece.transform = Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(across, 1.0, 1.0)), Vector3.ZERO) \
		* Transform3D(Basis(), Vector3(-box.get_center().x, 0.0, 0.0))
	node.add_child(piece)
	return true

## A screen of the course's own pieces (RoomBorders.ACCENTS[accent]) across the gap, on the hidden face's side of the line.
static func screen(view: MapRoomView, node: Node3D, accent: String, width: float, seed_key: String) -> bool:
	if not NatureKit.available() or not RoomBorders.ACCENTS.has(accent):
		return false
	var spec: Dictionary = RoomBorders.ACCENTS[accent]
	var names: Array[String] = []
	names.assign(spec["pieces"])
	var pool: Array[String] = NatureKit.present(names)
	if pool.is_empty():
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = (seed_key + ":face-cover").hash()
	var tall: Vector2 = spec["tall"]
	var count: int = maxi(3, ceili(width / 1.0) + 1)
	var heap := ArrayMesh.new()
	for k: int in range(count):
		var mesh: Mesh = NatureKit.mesh(pool[rng.randi() % pool.size()])
		if mesh == null:
			continue
		var box: AABB = mesh.get_aabb()
		var high: float = maxf(tall.y, 2.5) * rng.randf_range(0.9, 1.05)
		var wide: float = width / count * 1.8
		var deep: float = rng.randf_range(0.8, 1.1)
		var stretch := Vector3(wide / maxf(box.size.x, 0.01), high / maxf(box.size.y, 0.01), deep / maxf(box.size.z, 0.01))
		var at := Vector3(-width * 0.5 + width * (k + 0.5) / count, -float(spec.get("sink", 0.0)), deep * 0.5 + 0.15)
		var shaded: ShaderMaterial = view.shaded_material(mesh, rng.randi() % view.SHADES.size())
		RoomDoors.append_mesh(heap, mesh, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.08, 0.08)) * Basis.from_scale(stretch), at)
			* Transform3D(Basis(), -Vector3(box.get_center().x, box.position.y, box.get_center().z)), shaded)
	if heap.get_surface_count() == 0:
		return false
	var piece := MeshInstance3D.new()
	piece.name = "CoverScreen"
	piece.mesh = heap
	node.add_child(piece)
	return true

## A way-in model's side of room `view` (SpaceNesting.outer_portal()) whose own exit there is a door hidden from the room and not found:
## the cover in front of the model's door, on the room's face. Returns the node, null where none stands.
## Read from the map's own exit (DiscoveryPolicy.secret_unknown()), never from whether the side is built open: while the door is hidden the
## character's exits have no way there (MapCatalogue.exits_of()), so the side is never open then, and a check of it left no cover anywhere
## after FIX.483 (11594 south, FIX.597).
static func model_cover(view: MapRoomView, holder: Node3D, side: int, plane: Vector3) -> Node3D:
	var build: RoomBuild = view.room_build
	if build == null or build.catalogue == null or not build.catalogue.rooms.has(view.id):
		return null
	var space: StringName = SpaceNesting.outer_portal(build.catalogue.layout, view.id, side)
	if space.is_empty():
		return null
	# A house drawn as a model shows its painted shut door until the door is found (FEAT.271, the user's decision 2): nothing stands before it.
	if SpaceNesting.house_model(build.catalogue.layout, space):
		return null
	# A cave's mouth holds the bake's leaf in its own opening (CaveMouth: the overhang's shut(), the inset's inset_leaf_of()): a wall of
	# dressed stone before it stood as a flat dark block on the room's side in front of the mouth (5533, 5800; FEAT.224 diagnosis).
	if str((build.catalogue.layout.frames.spaces[space] as Dictionary).get("icon", "")) == "cave":
		return null
	# A town or village drawn as its model: the city draws its own gate (the bake's portal piece, EntranceModels.CITY_PIECES):
	# no wall of dressed stone before it (1122 Harlond East Gate stood a dark slab before Grey Havens, FEAT.224 tower entrances).
	if str(EdgeWays.portal_on(build.catalogue, build.overlay, view.id, MapPresentation.SIDES[side], null, str(space)).get("piece", "")) in EntranceModels.CITY_PIECES:
		return null
	# Only while Discovery mode hides the door from the character (DiscoveryPolicy.secret_unknown(): never with the mode off, as
	# secret_wall()): with the whole map shown the model's own door is the way in, and a wall before it stood as a grey slab at every
	# hidden way into a place (FIX.483: 12998 the palisade's log gate, 12780 the bushy path).
	if build.catalogue.discovery == null or not build.catalogue.discovery.secret_unknown(build.catalogue, view.id, MapPresentation.SIDES[side]):
		return null
	# A secret its words describe openly is drawn as found from the start (EdgeWays.described_on(), ADR 0145): nothing before it.
	if EdgeWays.described_on(build.catalogue, build.overlay, view.id, side):
		return null
	var turn := Transform3D(Basis(Vector3.UP, CaveKit.facing(view.normals[side])), plane)
	return stand(view, holder, turn, model_cover_word(build, view.id, side), CaveKit.SEGMENT - LAP, true, view.edge_key(side))

## What hides a way-in model's door while it is not found (model_cover()): the door's own baked cover where it is a screen (rocks, a
## curtain of growth), else the land's: rocks in rock and hill country, a hedge anywhere else. Never a wall of dressed stone standing
## alone on open land (FIX.483, the user, 2026-11-14: "I thought the grey doors were gone").
static func model_cover_word(build: RoomBuild, id: String, side: int) -> String:
	var cover: String = str(EdgeWays.door_on(build.catalogue, build.overlay, id, side).get("cover", ""))
	if SCREENS.has(cover):
		return cover
	var terrain: String = build.catalogue.layout.terrain_of(id)
	return "rocks" if terrain in ["MOUNTAINS", "HILLS", "CAVERN", "TUNNEL", "RAPIDS"] else "hedge"
