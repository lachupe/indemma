class_name ShipModel
extends RefCounted

# A ship moored at a quay drawn as its model on one footprint (PortalIcon, the "ship" icon): the outside of
# an instance whose rooms are the ship's decks (TODO FIX.74, the White Ship at the Grey Havens and at Avallone,
# the large fishing boat at the Fish Quay).
#
# The hull and masts come from Quaternius' Pirate Kit (CC0, res://assets/props/quaternius-pirate-kit/). The user
# found the kit "so cartoonish, be careful": so its one textured mesh is cut apart by the colour of the atlas each
# triangle samples, the black flags, the skulls and the red trim are left out (with them the black cannons), and
# what remains is drawn in plain muted colours of the project's palette: pale timber and white sails for the
# elven White Ship, weathered brown and canvas for the fishing boat. No characters, treasure or palms of the kit.
# Unseen: the look waits for the user's pictures before it ships.

const KIT := "res://assets/props/quaternius-pirate-kit/"
## The atlas colours the kit's ships are painted in, by the part they paint.
const ATLAS: Dictionary = {
	"hull": Color8(87, 65, 44), "timber": Color8(136, 94, 56), "timber_dark": Color8(92, 64, 52),
	"timber_light": Color8(141, 95, 56), "rigging": Color8(133, 123, 128), "sail": Color8(168, 154, 106),
	"trim": Color8(178, 161, 94), "trim_dark": Color8(144, 114, 69),
	"black": Color8(58, 55, 57), "skull": Color8(199, 199, 199), "red": Color8(139, 30, 31)}
## Parts never drawn: the flags, the skulls and crossbones, the red trim, the cannons.
const LEFT_OUT: Array[String] = ["black", "skull", "red"]
## What each part is drawn as, by look: "elven" (the White Ship) or "plain" (a fishing boat).
const LOOKS: Dictionary = {
	"elven": {"hull": Color(0.80, 0.77, 0.69), "timber": Color(0.74, 0.70, 0.62), "timber_dark": Color(0.66, 0.62, 0.55),
		"timber_light": Color(0.78, 0.75, 0.67), "rigging": Color(0.58, 0.56, 0.52), "sail": Color(0.93, 0.92, 0.89),
		"trim": Color(0.86, 0.84, 0.78), "trim_dark": Color(0.70, 0.67, 0.60)},
	"plain": {"hull": Color(0.40, 0.33, 0.26), "timber": Color(0.47, 0.38, 0.29), "timber_dark": Color(0.36, 0.30, 0.24),
		"timber_light": Color(0.50, 0.41, 0.31), "rigging": Color(0.50, 0.48, 0.44), "sail": Color(0.77, 0.73, 0.64),
		"trim": Color(0.62, 0.55, 0.44), "trim_dark": Color(0.52, 0.45, 0.36)}}
## The kit's files: the White Ship is the three-master, anything smaller the boat.
const LARGE := "Ship_Large.gltf"
const SMALL := "Ship_Small.gltf"
## A ship of this many rooms or more is the large one.
const LARGE_ROOMS: int = 3

## The model's pieces for a ship space: [[mesh, transform, colour, label], ...], its length along the
## footprint's front (`across`), centred along it, no deeper than `deep`, and lying alongside: its side
## ALONGSIDE off the footprint's front (-Z, the anchor's quay or pier), where its gangway leads (TODO FIX.74).
## Centred in the footprint, the White Ship lay about five units of open water off the end of the pier at the Grey
## Havens, its gangway reaching nothing (captures-2026-10-08/havens/SHIPLINE-1707-after.png beside the checkout). Empty
## where the kit is missing.
static func pieces(record: Dictionary, across: float, deep: float) -> Array:
	if is_wreck(record):
		return wreck_pieces(across, deep)
	var rooms: int = (record.get("members", []) as Array).size()
	var file: String = LARGE if rooms >= LARGE_ROOMS else SMALL
	var name: String = str(record.get("name", "")).to_lower()
	var look: Dictionary = LOOKS["elven" if "white ship" in name or file == LARGE else "plain"]
	var parts: Dictionary = parts_of(file)
	if parts.is_empty():
		return []
	var box := AABB()
	for part: String in parts:
		var aabb: AABB = (parts[part] as Mesh).get_aabb()
		box = aabb if box.size == Vector3.ZERO else box.merge(aabb)
	var fit: float = minf(across * 0.95 / maxf(box.size.x, 0.01), deep * 0.95 / maxf(box.size.z, 0.01))
	var centre := Vector3(box.get_center().x, 0.0, box.get_center().z)
	var placement := Transform3D(Basis.from_scale(Vector3.ONE * fit), -centre * fit + Vector3(0.0, 0.0, alongside_z(box.size.z * fit, deep)))
	var out: Array = []
	for part: String in parts:
		out.append([parts[part], placement, look.get(part, Color(0.6, 0.58, 0.54)), "Ship_" + part])
	return out

## A ship's wreck on the sea bed (MAPEDIT.6, the space's `kind` "wreck"): the Sunken Ship in the Sunken Wreck (110719),
## whose hold (Inside a Sunken Ship, 110720) is the instance. The user, 2026-10-16: "The south room is IN the ship. So
## place the ship on the southern border, make it much bigger and let me enter it." The room's words: "Algae, coral, and
## other sea life cling to the surfaces ... The starboard side of the ship has been cracked and broken, and a large
## hole allows entrance into the ship's hold." No pack has a broken hull: this is the kit's three-master with what
## would not last on a sea bed left out (sails and rigging), its masts broken off WRECK_CUT over its keel, in sodden,
## weed-dark colours, listing away from its anchor and a little bow down, sunk into the bed, and a dark hole in the side
## that faces the anchor's room at the footprint's middle, where the way in is walked.
static func is_wreck(record: Dictionary) -> bool:
	return str(record.get("kind", "")) == "wreck"

## A wreck's colours: the White Ship's parts gone dark with water and weed.
const WRECK_LOOK: Dictionary = {"hull": Color(0.26, 0.27, 0.21), "timber": Color(0.31, 0.31, 0.24),
	"timber_dark": Color(0.22, 0.23, 0.19), "timber_light": Color(0.34, 0.34, 0.26), "trim": Color(0.33, 0.33, 0.27),
	"trim_dark": Color(0.27, 0.27, 0.22)}
## The parts a wreck leaves out besides LEFT_OUT: its canvas and rigging rotted away.
const WRECK_LEFT_OUT: Array[String] = ["sail", "rigging"]
## Where the masts are broken off, over the kit's keel in its own units (the deck stands at about 3.6 to 4.1 over it, the
## stern castle's rail to 4.6, the masts' tops at 11.5): stumps over the deck, the stern's rail broken away with them, so
## that the wreck lies under the sea seen from the Shallow Gulf over it.
const WRECK_CUT: float = 4.2
## How the wreck lies: listing away from the anchor (radians about the hull's length; its side to the anchor turned up a
## little, the hole with it), its bow a little down, and how deep its keel is sunk into the bed, in the footprint's units.
const WRECK_LIST: float = 0.15
const WRECK_PITCH: float = 0.03
const WRECK_SINK: float = 0.5
## The hole in its side: its height over the keel and its half height and half length, in the kit's units, and how far
## into the hull it reaches past the side.
const HOLE_AT: float = 2.0
const HOLE_HALF: Vector2 = Vector2(1.6, 1.0)
const HOLE_DEPTH: float = 1.4
## The colour of the hull round the hole, which tints the dark of the flooded hold (OpeningDark).
const HOLE_ROUND := Color(0.28, 0.26, 0.22)
## The label of the hole's piece, which PortalIcon draws as an opening's dark (OpeningDark).
const HOLE_LABEL := "Ship_hole"

## The wreck's pieces, as pieces() gives them: the hull as long as the footprint across allows (no wider than `deep`),
## its keel WRECK_SINK under the footprint's ground (the anchor room's sea bed), with the hole last.
static func wreck_pieces(across: float, deep: float) -> Array:
	var parts: Dictionary = parts_of(LARGE)
	if parts.is_empty():
		return []
	var kept: Dictionary = {}
	var box := AABB()
	for part: String in parts:
		if part in WRECK_LEFT_OUT:
			continue
		var cut: Mesh = cut_above(parts[part] as Mesh, keel_of(parts) + WRECK_CUT)
		if cut == null:
			continue
		kept[part] = cut
		var aabb: AABB = cut.get_aabb()
		box = aabb if box.size == Vector3.ZERO else box.merge(aabb)
	if kept.is_empty():
		return []
	var fit: float = minf(across * 0.95 / maxf(box.size.x, 0.01), deep * 0.9 / maxf(box.size.z, 0.01))
	var centre := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	# Lying: the hull turned about its keel's middle, then set with its keel WRECK_SINK in the bed, alongside the front.
	var lie := Basis(Vector3.RIGHT, WRECK_LIST) * Basis(Vector3.BACK, WRECK_PITCH)
	var turned := Transform3D(lie * Basis.from_scale(Vector3.ONE * fit), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -centre)
	# Its lowest point as it lies (the keel's bow end, the bilge on the side turned down) WRECK_SINK under the bed.
	var lowest: float = INF
	for part: String in kept:
		var mesh: Mesh = kept[part]
		for surface: int in mesh.get_surface_count():
			for point: Vector3 in GpuReadback.arrays(mesh, surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				lowest = minf(lowest, (turned * point).y)
	var placement := Transform3D(Basis.IDENTITY, Vector3(0.0, -WRECK_SINK - lowest, alongside_z(box.size.z * fit, deep))) * turned
	var out: Array = []
	for part: String in kept:
		out.append([kept[part], placement, WRECK_LOOK.get(part, Color(0.28, 0.28, 0.23)), "Ship_" + part])
	# The hole: a flattened cylinder along the hull's beam, in its front side (-Z, the anchor's) at its middle, reaching
	# HOLE_DEPTH in and a little proud of the side, so that where it pierces the hull a dark opening shows.
	var hole := ShapeLibrary.make_cylinder(1.0, 1.0, HOLE_DEPTH + 0.3, 12, 1)
	var hole_y: float = box.position.y + HOLE_AT
	var side_z: float = side_of(kept, hole_y, HOLE_HALF.y * 0.5)
	var at := Vector3(box.get_center().x, hole_y, side_z - 0.05 + (HOLE_DEPTH + 0.3) * 0.5)
	var shape := Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(HOLE_HALF.x, 1.0, HOLE_HALF.y))
	out.append([hole, placement * Transform3D(shape, at), HOLE_ROUND, HOLE_LABEL])
	return out

## How far out the hull's front side (-Z) stands at `height` (within `band` of it), in the kit's units: the least z of its
## points there, which is where the side is at its widest at that height.
static func side_of(parts: Dictionary, height: float, band: float) -> float:
	var side: float = 0.0
	for part: String in parts:
		var mesh: Mesh = parts[part]
		for surface: int in mesh.get_surface_count():
			for point: Vector3 in GpuReadback.arrays(mesh, surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				if absf(point.y - height) <= band:
					side = minf(side, point.z)
	return side

## The kit's keel: the lowest point of its parts, in its own units.
static func keel_of(parts: Dictionary) -> float:
	var low: float = INF
	for part: String in parts:
		low = minf(low, (parts[part] as Mesh).get_aabb().position.y)
	return low

## `mesh` without its triangles that reach over `height` (a wreck's masts broken off). Null where nothing is left.
static func cut_above(mesh: Mesh, height: float) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var left: int = 0
	for surface: int in mesh.get_surface_count():
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		# parts_of()'s meshes are committed without an index: their triangles are the vertices three by three.
		var listed: Variant = arrays[Mesh.ARRAY_INDEX]
		var indices: PackedInt32Array = listed if listed is PackedInt32Array else PackedInt32Array()
		if indices.is_empty():
			indices = PackedInt32Array(range(vertices.size()))
		for t: int in range(0, indices.size() - 2, 3):
			if maxf(vertices[indices[t]].y, maxf(vertices[indices[t + 1]].y, vertices[indices[t + 2]].y)) > height:
				continue
			for k: int in 3:
				tool.set_normal(normals[indices[t + k]])
				tool.add_vertex(vertices[indices[t + k]])
			left += 1
	return tool.commit() if left > 0 else null

## How far a moored hull's side stands off its quay or pier (the footprint's front, pieces()): a fender's width.
const ALONGSIDE: float = 0.4

## Where a hull `beam` wide lies across a footprint `deep` deep (pieces()): its middle, in the footprint's frame (-Z the
## front), so that its side is ALONGSIDE off the front; in the middle where the beam leaves no room for that.
static func alongside_z(beam: float, deep: float) -> float:
	return minf(0.0, -deep * 0.5 + ALONGSIDE + beam * 0.5)

## The kit ship `file` cut into one mesh per part of ATLAS (LEFT_OUT left out). Not cached (no static state,
## tests/architecture_smoke.gd): three ships are built, at some tens of milliseconds each.
static func parts_of(file: String) -> Dictionary:
	var result: Dictionary = {}
	var scene: PackedScene = ModelTextures.load_scene(KIT + file) if ResourceLoader.exists(KIT + file) else null
	var atlas: Image = atlas_of(KIT + file)
	if scene == null or atlas == null:
		return result
	var root: Node = scene.instantiate()
	var meshes: Array[MeshInstance3D] = []
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		meshes.append(node as MeshInstance3D)
	var tools: Dictionary = {}
	for view: MeshInstance3D in meshes:
		var at: Transform3D = view.transform
		for surface: int in view.mesh.get_surface_count():
			var arrays: Array = GpuReadback.arrays(view.mesh, surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			if indices.is_empty():
				indices = PackedInt32Array(range(vertices.size()))
			for t: int in range(0, indices.size() - 2, 3):
				var uv: Vector2 = (uvs[indices[t]] + uvs[indices[t + 1]] + uvs[indices[t + 2]]) / 3.0
				var part: String = part_at(atlas, uv)
				if part in LEFT_OUT:
					continue
				if not tools.has(part):
					var made := SurfaceTool.new()
					made.begin(Mesh.PRIMITIVE_TRIANGLES)
					tools[part] = made
				var tool: SurfaceTool = tools[part]
				for k: int in 3:
					tool.set_normal((at.basis * normals[indices[t + k]]).normalized())
					tool.add_vertex(at * vertices[indices[t + k]])
	root.free()
	for part: String in tools:
		result[part] = (tools[part] as SurfaceTool).commit()
	return result

## The part of ATLAS nearest the colour the atlas has at `uv`.
static func part_at(atlas: Image, uv: Vector2) -> String:
	var x: int = clampi(int(fposmod(uv.x, 1.0) * atlas.get_width()), 0, atlas.get_width() - 1)
	var y: int = clampi(int(fposmod(uv.y, 1.0) * atlas.get_height()), 0, atlas.get_height() - 1)
	var colour: Color = atlas.get_pixel(x, y)
	var best: String = "hull"
	var nearest: float = INF
	for part: String in ATLAS:
		var c: Color = ATLAS[part]
		var d: float = Vector3(c.r - colour.r, c.g - colour.g, c.b - colour.b).length_squared()
		if d < nearest:
			nearest = d
			best = part
	return best

## The atlas image a kit .gltf embeds, read from the file itself (not the imported texture, which a headless
## or a compressed import may not give back as pixels).
static func atlas_of(path: String) -> Image:
	var text: String = FileAccess.get_file_as_string(path)
	var gltf: Variant = JSON.parse_string(text)
	if not gltf is Dictionary or (gltf.get("images", []) as Array).is_empty():
		return null
	var uri: String = str((gltf["buffers"] as Array)[0].get("uri", ""))
	var data: PackedByteArray
	if uri.begins_with("data:"):
		data = Marshalls.base64_to_raw(uri.substr(uri.find(",") + 1))
	else:
		data = FileAccess.get_file_as_bytes(path.get_base_dir().path_join(uri))
	var image_entry: Dictionary = (gltf["images"] as Array)[0]
	var image := Image.new()
	if image_entry.has("bufferView"):
		var view: Dictionary = (gltf["bufferViews"] as Array)[int(image_entry["bufferView"])]
		var start: int = int(view.get("byteOffset", 0))
		if image.load_png_from_buffer(data.slice(start, start + int(view["byteLength"]))) != OK:
			return null
	elif image.load(path.get_base_dir().path_join(str(image_entry.get("uri", "")))) != OK:
		return null
	return image
