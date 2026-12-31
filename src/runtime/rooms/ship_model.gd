class_name ShipModel
extends RefCounted
const LapSpy_ship_model = preload("res://tools/lap_spy.gd")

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
	LapSpy_ship_model.lap("ship_model:45")
	if is_wreck(record):
		LapSpy_ship_model.lap("ship_model:46")
		return wreck_pieces(across, deep)
	LapSpy_ship_model.lap("ship_model:47")
	var rooms: int = (record.get("members", []) as Array).size()
	LapSpy_ship_model.lap("ship_model:48")
	var file: String = LARGE if rooms >= LARGE_ROOMS else SMALL
	LapSpy_ship_model.lap("ship_model:49")
	var name: String = str(record.get("name", "")).to_lower()
	LapSpy_ship_model.lap("ship_model:50")
	var look: Dictionary = LOOKS["elven" if "white ship" in name or file == LARGE else "plain"]
	LapSpy_ship_model.lap("ship_model:51")
	var parts: Dictionary = parts_of(file)
	LapSpy_ship_model.lap("ship_model:52")
	if parts.is_empty():
		LapSpy_ship_model.lap("ship_model:53")
		return []
	LapSpy_ship_model.lap("ship_model:54")
	var box := AABB()
	LapSpy_ship_model.lap("ship_model:55")
	for part: String in parts:
		LapSpy_ship_model.lap("ship_model:56")
		var aabb: AABB = (parts[part] as Mesh).get_aabb()
		LapSpy_ship_model.lap("ship_model:57")
		box = aabb if box.size == Vector3.ZERO else box.merge(aabb)
	LapSpy_ship_model.lap("ship_model:58")
	var fit: float = minf(across * 0.95 / maxf(box.size.x, 0.01), deep * 0.95 / maxf(box.size.z, 0.01))
	LapSpy_ship_model.lap("ship_model:59")
	var centre := Vector3(box.get_center().x, 0.0, box.get_center().z)
	LapSpy_ship_model.lap("ship_model:60")
	var placement := Transform3D(Basis.from_scale(Vector3.ONE * fit), -centre * fit + Vector3(0.0, 0.0, alongside_z(box.size.z * fit, deep)))
	LapSpy_ship_model.lap("ship_model:61")
	var out: Array = []
	LapSpy_ship_model.lap("ship_model:62")
	for part: String in parts:
		LapSpy_ship_model.lap("ship_model:63")
		out.append([parts[part], placement, look.get(part, Color(0.6, 0.58, 0.54)), "Ship_" + part])
	LapSpy_ship_model.lap("ship_model:64")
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
	LapSpy_ship_model.lap("ship_model:75")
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

static func wreck_pieces(across: float, deep: float) -> Array:
	LapSpy_ship_model.lap("ship_model:103")
	var parts: Dictionary = parts_of(LARGE)
	LapSpy_ship_model.lap("ship_model:104")
	if parts.is_empty():
		LapSpy_ship_model.lap("ship_model:105")
		return []
	LapSpy_ship_model.lap("ship_model:106")
	var kept: Dictionary = {}
	LapSpy_ship_model.lap("ship_model:107")
	var box := AABB()
	LapSpy_ship_model.lap("ship_model:108")
	for part: String in parts:
		LapSpy_ship_model.lap("ship_model:109")
		if part in WRECK_LEFT_OUT:
			LapSpy_ship_model.lap("ship_model:110")
			continue
		LapSpy_ship_model.lap("ship_model:111")
		var cut: Mesh = ModelMeshes.derived(parts[part] as Mesh, cut_above.bind(parts[part] as Mesh, keel_of(parts) + WRECK_CUT))
		LapSpy_ship_model.lap("ship_model:112")
		if cut == null:
			LapSpy_ship_model.lap("ship_model:113")
			continue
		LapSpy_ship_model.lap("ship_model:114")
		kept[part] = cut
		LapSpy_ship_model.lap("ship_model:115")
		var aabb: AABB = cut.get_aabb()
		LapSpy_ship_model.lap("ship_model:116")
		box = aabb if box.size == Vector3.ZERO else box.merge(aabb)
	LapSpy_ship_model.lap("ship_model:117")
	if kept.is_empty():
		LapSpy_ship_model.lap("ship_model:118")
		return []
	LapSpy_ship_model.lap("ship_model:119")
	var fit: float = minf(across * 0.95 / maxf(box.size.x, 0.01), deep * 0.9 / maxf(box.size.z, 0.01))
	LapSpy_ship_model.lap("ship_model:120")
	var centre := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	LapSpy_ship_model.lap("ship_model:121")
	var lie := Basis(Vector3.RIGHT, WRECK_LIST) * Basis(Vector3.BACK, WRECK_PITCH)
	LapSpy_ship_model.lap("ship_model:122")
	var turned := Transform3D(lie * Basis.from_scale(Vector3.ONE * fit), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -centre)
	LapSpy_ship_model.lap("ship_model:123")
	var lowest: float = INF
	LapSpy_ship_model.lap("ship_model:124")
	for part: String in kept:
		LapSpy_ship_model.lap("ship_model:125")
		var mesh: Mesh = kept[part]
		LapSpy_ship_model.lap("ship_model:126")
		for surface: int in mesh.get_surface_count():
			LapSpy_ship_model.lap("ship_model:127")
			for point: Vector3 in GpuReadback.arrays(mesh, surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				LapSpy_ship_model.lap("ship_model:128")
				lowest = minf(lowest, (turned * point).y)
	LapSpy_ship_model.lap("ship_model:129")
	var placement := Transform3D(Basis.IDENTITY, Vector3(0.0, -WRECK_SINK - lowest, alongside_z(box.size.z * fit, deep))) * turned
	LapSpy_ship_model.lap("ship_model:130")
	var out: Array = []
	LapSpy_ship_model.lap("ship_model:131")
	for part: String in kept:
		LapSpy_ship_model.lap("ship_model:132")
		out.append([kept[part], placement, WRECK_LOOK.get(part, Color(0.28, 0.28, 0.23)), "Ship_" + part])
	LapSpy_ship_model.lap("ship_model:133")
	var hole := ShapeLibrary.make_cylinder(1.0, 1.0, HOLE_DEPTH + 0.3, 12, 1)
	LapSpy_ship_model.lap("ship_model:134")
	var hole_y: float = box.position.y + HOLE_AT
	LapSpy_ship_model.lap("ship_model:135")
	var side_z: float = side_of(kept, hole_y, HOLE_HALF.y * 0.5)
	LapSpy_ship_model.lap("ship_model:136")
	var at := Vector3(box.get_center().x, hole_y, side_z - 0.05 + (HOLE_DEPTH + 0.3) * 0.5)
	LapSpy_ship_model.lap("ship_model:137")
	var shape := Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(HOLE_HALF.x, 1.0, HOLE_HALF.y))
	LapSpy_ship_model.lap("ship_model:138")
	out.append([hole, placement * Transform3D(shape, at), HOLE_ROUND, HOLE_LABEL])
	LapSpy_ship_model.lap("ship_model:139")
	return out

## How far out the hull's front side (-Z) stands at `height` (within `band` of it), in the kit's units: the least z of its
## points there, which is where the side is at its widest at that height.
static func side_of(parts: Dictionary, height: float, band: float) -> float:
	LapSpy_ship_model.lap("ship_model:144")
	var side: float = 0.0
	LapSpy_ship_model.lap("ship_model:145")
	for part: String in parts:
		LapSpy_ship_model.lap("ship_model:146")
		var mesh: Mesh = parts[part]
		LapSpy_ship_model.lap("ship_model:147")
		for surface: int in mesh.get_surface_count():
			LapSpy_ship_model.lap("ship_model:148")
			for point: Vector3 in GpuReadback.arrays(mesh, surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				LapSpy_ship_model.lap("ship_model:149")
				if absf(point.y - height) <= band:
					LapSpy_ship_model.lap("ship_model:150")
					side = minf(side, point.z)
	LapSpy_ship_model.lap("ship_model:151")
	return side

## The kit's keel: the lowest point of its parts, in its own units.
static func keel_of(parts: Dictionary) -> float:
	LapSpy_ship_model.lap("ship_model:155")
	var low: float = INF
	LapSpy_ship_model.lap("ship_model:156")
	for part: String in parts:
		LapSpy_ship_model.lap("ship_model:157")
		low = minf(low, (parts[part] as Mesh).get_aabb().position.y)
	LapSpy_ship_model.lap("ship_model:158")
	return low

## `mesh` without its triangles that reach over `height` (a wreck's masts broken off). Null where nothing is left.
static func cut_above(mesh: Mesh, height: float) -> Mesh:
	LapSpy_ship_model.lap("ship_model:162")
	var tool := SurfaceTool.new()
	LapSpy_ship_model.lap("ship_model:163")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_ship_model.lap("ship_model:164")
	var left: int = 0
	LapSpy_ship_model.lap("ship_model:165")
	for surface: int in mesh.get_surface_count():
		LapSpy_ship_model.lap("ship_model:166")
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		LapSpy_ship_model.lap("ship_model:167")
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		LapSpy_ship_model.lap("ship_model:168")
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		# parts_of()'s meshes are committed without an index: their triangles are the vertices three by three.
		LapSpy_ship_model.lap("ship_model:170")
		var listed: Variant = arrays[Mesh.ARRAY_INDEX]
		LapSpy_ship_model.lap("ship_model:171")
		var indices: PackedInt32Array = listed if listed is PackedInt32Array else PackedInt32Array()
		LapSpy_ship_model.lap("ship_model:172")
		if indices.is_empty():
			LapSpy_ship_model.lap("ship_model:173")
			indices = PackedInt32Array(range(vertices.size()))
		LapSpy_ship_model.lap("ship_model:174")
		for t: int in range(0, indices.size() - 2, 3):
			LapSpy_ship_model.lap("ship_model:175")
			if maxf(vertices[indices[t]].y, maxf(vertices[indices[t + 1]].y, vertices[indices[t + 2]].y)) > height:
				LapSpy_ship_model.lap("ship_model:176")
				continue
			LapSpy_ship_model.lap("ship_model:177")
			for k: int in 3:
				LapSpy_ship_model.lap("ship_model:178")
				tool.set_normal(normals[indices[t + k]])
				LapSpy_ship_model.lap("ship_model:179")
				tool.add_vertex(vertices[indices[t + k]])
			LapSpy_ship_model.lap("ship_model:180")
			left += 1
	LapSpy_ship_model.lap("ship_model:181")
	return GpuReadback.made(tool) if left > 0 else null

## How far a moored hull's side stands off its quay or pier (the footprint's front, pieces()): a fender's width.
const ALONGSIDE: float = 0.4

## Where a hull `beam` wide lies across a footprint `deep` deep (pieces()): its middle, in the footprint's frame (-Z the
## front), so that its side is ALONGSIDE off the front; in the middle where the beam leaves no room for that.
static func alongside_z(beam: float, deep: float) -> float:
	LapSpy_ship_model.lap("ship_model:189")
	return minf(0.0, -deep * 0.5 + ALONGSIDE + beam * 0.5)

static func parts_of(file: String) -> Dictionary:
	LapSpy_ship_model.lap("ship_model:192")
	var result: Dictionary = {}
	LapSpy_ship_model.lap("ship_model:193")
	var scene: PackedScene = KitLoad.scene(KIT + file) if ResourceLoader.exists(KIT + file) else null
	LapSpy_ship_model.lap("ship_model:194")
	if scene == null:
		LapSpy_ship_model.lap("ship_model:195")
		return result
	LapSpy_ship_model.lap("ship_model:196")
	if KitLoad.is_stand_in(scene):
		LapSpy_ship_model.lap("ship_model:197")
		result["hull"] = KitLoad.stand_in_mesh(KIT + file)
		LapSpy_ship_model.lap("ship_model:198")
		return result
	LapSpy_ship_model.lap("ship_model:199")
	var atlas: Image = atlas_of(KIT + file)
	LapSpy_ship_model.lap("ship_model:200")
	if atlas == null:
		LapSpy_ship_model.lap("ship_model:201")
		return result
	LapSpy_ship_model.lap("ship_model:202")
	var root: Node = scene.instantiate()
	LapSpy_ship_model.lap("ship_model:203")
	var meshes: Array[MeshInstance3D] = []
	LapSpy_ship_model.lap("ship_model:204")
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		LapSpy_ship_model.lap("ship_model:205")
		meshes.append(node as MeshInstance3D)
	LapSpy_ship_model.lap("ship_model:206")
	var tools: Dictionary = {}
	LapSpy_ship_model.lap("ship_model:207")
	for view: MeshInstance3D in meshes:
		LapSpy_ship_model.lap("ship_model:208")
		var at: Transform3D = view.transform
		LapSpy_ship_model.lap("ship_model:209")
		for surface: int in view.mesh.get_surface_count():
			LapSpy_ship_model.lap("ship_model:210")
			var arrays: Array = GpuReadback.arrays(view.mesh, surface)
			LapSpy_ship_model.lap("ship_model:211")
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			LapSpy_ship_model.lap("ship_model:212")
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			LapSpy_ship_model.lap("ship_model:213")
			var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			LapSpy_ship_model.lap("ship_model:214")
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			LapSpy_ship_model.lap("ship_model:215")
			if indices.is_empty():
				LapSpy_ship_model.lap("ship_model:216")
				indices = PackedInt32Array(range(vertices.size()))
			LapSpy_ship_model.lap("ship_model:217")
			for t: int in range(0, indices.size() - 2, 3):
				LapSpy_ship_model.lap("ship_model:218")
				var uv: Vector2 = (uvs[indices[t]] + uvs[indices[t + 1]] + uvs[indices[t + 2]]) / 3.0
				LapSpy_ship_model.lap("ship_model:219")
				var part: String = part_at(atlas, uv)
				LapSpy_ship_model.lap("ship_model:220")
				if part in LEFT_OUT:
					LapSpy_ship_model.lap("ship_model:221")
					continue
				LapSpy_ship_model.lap("ship_model:222")
				if not tools.has(part):
					LapSpy_ship_model.lap("ship_model:223")
					var made := SurfaceTool.new()
					LapSpy_ship_model.lap("ship_model:224")
					made.begin(Mesh.PRIMITIVE_TRIANGLES)
					LapSpy_ship_model.lap("ship_model:225")
					tools[part] = made
				LapSpy_ship_model.lap("ship_model:226")
				var tool: SurfaceTool = tools[part]
				LapSpy_ship_model.lap("ship_model:227")
				for k: int in 3:
					LapSpy_ship_model.lap("ship_model:228")
					tool.set_normal((at.basis * normals[indices[t + k]]).normalized())
					LapSpy_ship_model.lap("ship_model:229")
					tool.add_vertex(at * vertices[indices[t + k]])
	LapSpy_ship_model.lap("ship_model:230")
	root.free()
	LapSpy_ship_model.lap("ship_model:231")
	for part: String in tools:
		LapSpy_ship_model.lap("ship_model:232")
		result[part] = GpuReadback.made(tools[part] as SurfaceTool)
	LapSpy_ship_model.lap("ship_model:233")
	return result

## The part of ATLAS nearest the colour the atlas has at `uv`.
static func part_at(atlas: Image, uv: Vector2) -> String:
	LapSpy_ship_model.lap("ship_model:237")
	var x: int = clampi(int(fposmod(uv.x, 1.0) * atlas.get_width()), 0, atlas.get_width() - 1)
	LapSpy_ship_model.lap("ship_model:238")
	var y: int = clampi(int(fposmod(uv.y, 1.0) * atlas.get_height()), 0, atlas.get_height() - 1)
	LapSpy_ship_model.lap("ship_model:239")
	var colour: Color = atlas.get_pixel(x, y)
	LapSpy_ship_model.lap("ship_model:240")
	var best: String = "hull"
	LapSpy_ship_model.lap("ship_model:241")
	var nearest: float = INF
	LapSpy_ship_model.lap("ship_model:242")
	for part: String in ATLAS:
		LapSpy_ship_model.lap("ship_model:243")
		var c: Color = ATLAS[part]
		LapSpy_ship_model.lap("ship_model:244")
		var d: float = Vector3(c.r - colour.r, c.g - colour.g, c.b - colour.b).length_squared()
		LapSpy_ship_model.lap("ship_model:245")
		if d < nearest:
			LapSpy_ship_model.lap("ship_model:246")
			nearest = d
			LapSpy_ship_model.lap("ship_model:247")
			best = part
	LapSpy_ship_model.lap("ship_model:248")
	return best

## The atlas image a kit .gltf embeds, read from the file itself (not the imported texture, which a headless
## or a compressed import may not give back as pixels).
static func atlas_of(path: String) -> Image:
	LapSpy_ship_model.lap("ship_model:253")
	var text: String = FileAccess.get_file_as_string(path)
	LapSpy_ship_model.lap("ship_model:254")
	var gltf: Variant = JSON.parse_string(text)
	LapSpy_ship_model.lap("ship_model:255")
	if not gltf is Dictionary or (gltf.get("images", []) as Array).is_empty():
		LapSpy_ship_model.lap("ship_model:256")
		return null
	LapSpy_ship_model.lap("ship_model:257")
	var uri: String = str((gltf["buffers"] as Array)[0].get("uri", ""))
	LapSpy_ship_model.lap("ship_model:258")
	var data: PackedByteArray
	LapSpy_ship_model.lap("ship_model:259")
	if uri.begins_with("data:"):
		LapSpy_ship_model.lap("ship_model:260")
		data = Marshalls.base64_to_raw(uri.substr(uri.find(",") + 1))
	else:
		LapSpy_ship_model.lap("ship_model:262")
		data = FileAccess.get_file_as_bytes(path.get_base_dir().path_join(uri))
	LapSpy_ship_model.lap("ship_model:263")
	var image_entry: Dictionary = (gltf["images"] as Array)[0]
	LapSpy_ship_model.lap("ship_model:264")
	var image := Image.new()
	LapSpy_ship_model.lap("ship_model:265")
	if image_entry.has("bufferView"):
		LapSpy_ship_model.lap("ship_model:266")
		var view: Dictionary = (gltf["bufferViews"] as Array)[int(image_entry["bufferView"])]
		LapSpy_ship_model.lap("ship_model:267")
		var start: int = int(view.get("byteOffset", 0))
		LapSpy_ship_model.lap("ship_model:268")
		if image.load_png_from_buffer(data.slice(start, start + int(view["byteLength"]))) != OK:
			LapSpy_ship_model.lap("ship_model:269")
			return null
	elif image.load(path.get_base_dir().path_join(str(image_entry.get("uri", "")))) != OK:
		LapSpy_ship_model.lap("ship_model:271")
		return null
	LapSpy_ship_model.lap("ship_model:272")
	return image
