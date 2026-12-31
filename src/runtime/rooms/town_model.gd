class_name TownModel
extends RefCounted

# The ruins round a model on one footprint (PortalIcon, a hand's `model_ruins`): a broken ring of wall, a few roofless
# houses and rubble. Everything comes from the space's seed, so a ruin keeps its breaks in every build.

## How far in from the footprint's edge the wall stands, how tall it is and how thick.
const WALL_INSET: float = 1.0
const WALL_HIGH: float = 1.7
const WALL_THICK: float = 0.5
## A ruin's ring (ruins()): the share of its stretches still standing, and how many roofless houses stand in it.
const RUIN_STANDING: float = 0.6
const RUIN_HOUSES: int = 3
## A house: its walls' height, and the least and most a house is across.
const HOUSE_HIGH: float = 1.25
const HOUSE_SIZE := Vector2(1.5, 2.5)
## What the walls and the houses are, before the palette of the room it stands by.
const WALL_STONE := Color(0.74, 0.72, 0.67)
const PLASTER: Array[Color] = [Color(0.86, 0.82, 0.72), Color(0.78, 0.72, 0.62), Color(0.7, 0.62, 0.5), Color(0.83, 0.8, 0.74)]

## The parts of a ruin round a model on a footprint `across` wide and `deep` deep (PortalIcon, a hand's `model_ruins`):
## the broken ring of an old curtain wall a little in from the footprint's edge, standing to a share of its height in
## stretches with gaps between, a few roofless house shells inside it and rubble at their feet; the middle left clear
## for the model. Fornost's Old Castle on its hill with the ruins round it (the user, 2026-10-30: "granite hill, ruined
## castle on it, ruins around"). Its seed keeps the same breaks in every build. [mesh, material, label] each.
static func ruins(across: float, deep: float, look: Dictionary, seed: String, clear: float) -> Array[Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("ruins:" + seed).hash()
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.25)
	var half := Vector2(across * 0.5 - WALL_INSET * 0.6, deep * 0.5 - WALL_INSET * 0.6)
	var stone := SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outs: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
	for side: int in range(4):
		var out: Vector3 = outs[side]
		var along := Vector3(-out.z, 0.0, out.x)
		var basis := Basis(along, Vector3.UP, along.cross(Vector3.UP))
		var reach: float = half.y if side % 2 == 0 else half.x
		var out_by: float = half.x if side % 2 == 0 else half.y
		var x: float = -reach
		while x < reach:
			var length: float = minf(rng.randf_range(0.8, 2.4), reach - x)
			if rng.randf() < RUIN_STANDING:
				var high: float = WALL_HIGH * rng.randf_range(0.25, 1.0)
				var run := ShapeLibrary.make_box(Vector3(length, high, WALL_THICK))
				Smial.add_part(stone, run, Transform3D(basis, out * out_by + along * (x + length * 0.5) + Vector3.UP * high * 0.5),
					Color.WHITE * rng.randf_range(0.86, 1.02))
			else:
				rubble(stone, out * out_by + along * (x + length * 0.5), length, rng)
			x += length + rng.randf_range(0.0, 0.6)
	# Roofless houses between the ring and the clear middle.
	var placed: int = 0
	var tries: int = 0
	while placed < RUIN_HOUSES and tries < 40:
		tries += 1
		var at := Vector3(rng.randf_range(-half.x + 1.2, half.x - 1.2), 0.0, rng.randf_range(-half.y + 1.2, half.y - 1.2))
		if absf(at.x) < clear * 0.5 + 0.9 and absf(at.z) < clear * 0.5 + 0.9:
			continue
		placed += 1
		var size := Vector2(rng.randf_range(HOUSE_SIZE.x, HOUSE_SIZE.y), rng.randf_range(HOUSE_SIZE.x, HOUSE_SIZE.y))
		var turn := Basis(Vector3.UP, rng.randf_range(-0.3, 0.3))
		for wall: int in range(4):
			if rng.randf() < 0.25:
				continue
			var long_side: bool = wall % 2 == 0
			var high: float = HOUSE_HIGH * rng.randf_range(0.4, 1.1)
			var piece := ShapeLibrary.make_box(Vector3(size.x if long_side else 0.22, high, 0.22 if long_side else size.y))
			var offset := Vector3(0.0 if long_side else (size.x * 0.5 if wall == 1 else -size.x * 0.5), high * 0.5,
				0.0 if not long_side else (size.y * 0.5 if wall == 0 else -size.y * 0.5))
			Smial.add_part(stone, piece, Transform3D(turn, at + turn * offset), PLASTER[rng.randi() % PLASTER.size()] * 0.8 / WALL_STONE)
		rubble(stone, at + turn * Vector3(size.x * 0.6, 0.0, 0.0), 1.0, rng)
	return [[GpuReadback.made(stone), Palette.shade(null, tint * WALL_STONE, 1.0, 0.0, Palette.DETAIL_ROCK), "Ruins"]]

static func rubble(stone: SurfaceTool, at: Vector3, length: float, rng: RandomNumberGenerator) -> void:
	var unit: Array = Smial.unit_box()
	for i: int in range(maxi(1, int(length * 1.5))):
		var block := Vector3(rng.randf_range(0.25, 0.6), rng.randf_range(0.15, 0.4), rng.randf_range(0.25, 0.6))
		var spot: Vector3 = at + Vector3(rng.randf_range(-length * 0.5, length * 0.5), 0.1, rng.randf_range(-0.5, 0.5))
		Smial.add_box(stone, unit, block, Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)), spot), Color.WHITE * rng.randf_range(0.8, 0.98))
