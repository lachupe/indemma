class_name LandHeight
extends RefCounted

# How high the land between the rooms is drawn at a point, worked out on the CPU the way world_terrain.gdshader's
# vertex() raises it (docs/current/ground-and-ways.md, "Trodden paths"): for the walker, whose figure crosses the free cells of a trodden
# path (PathRecord) on the land and not on a room's floor. A copy of the shader's land_height() and of the lift the
# vertex adds, read from the same inputs the land's material is given (the surface's heights, the near texture and the
# uniforms), so the two agree but for what the mesh does between its vertices (FINEST apart round the camera, which
# drawn_at() follows):
#   land_height(xz) = the near texture's heights inside its window, eased to h outside it, where
#     h     the surface's height, bilinear between its texels (world_height, filter_linear, clamped at the box's edge): the
#           bake's land holds its own detail (world.json height.detail_baked, required at load: BAKE.15), nothing is added;
#   y = the land node's height + (land_height - focus_height) * ramp + base   (world_on), else node + base.
# What it leaves out: the outer band of a ring, where it eases to the next coarser ring (far from the camera's point,
# 154 units and more).
#
# Plain data, so that it stands in the ground layer: the app hands it the land's images and uniforms
# (Walker.land_height()), a test a made-up surface.

## The land's vertices round the camera, FINEST apart (WorldTerrain.FINEST), standing at LATTICE + n * FINEST (the fine
## grid's points): what the mesh interpolates between, on the triangles GroundHeight.triangle_height() reads.
const FINEST: float = 2.0
const LATTICE: float = 1.0
## The land's shader blends from the near texture to the coarse heights over the window's last BLEND_CELLS cells.
const BLEND_CELLS: float = 2.0

## The surface's heights (WorldSurface.heights, one texel a cell or `texels` to a cell; any format get_pixel() reads).
var heights: Image
## The near texture's image and place (NearWindow.image, rect()), or null: the land is the surface's heights
## everywhere.
var near: Image
var near_rect := Vector4.ZERO
## world_box: the box's west and north cells, and its width and height in cells.
var box := Vector4(0.0, 0.0, 1.0, 1.0)
## world_origin: the window's origin cell, whose middle is world XZ (0, 0); north is -Z.
var origin := Vector2.ZERO
## world_on, world_focus, world_focus_height, world_ramp_near, world_ramp_far.
var on: bool = true
var focus := Vector2.ZERO
var focus_height: float = 0.0
var ramp_near: float = 0.0
var ramp_far: float = 0.0
## The shader's `base` (-TerrainFacts.LAND_UNDER).
var base: float = -TerrainFacts.LAND_UNDER
## The land node's height in the world (its rings stand at 0 under it).
var node_y: float = 0.0
## The cells the land is the ground of (WorldTerrain.owned_image, the shader's world_owned: one texel a cell of the box, 255 there),
## or null (owned_on false): `base` everywhere. The shader lays the land `base` under a plate only (base * (1 - owned)).
var owned: Image = null
## The fine land ring 0 is drawn from (split_on: its vertices snapped onto the cut lines), or null: the lattice of at() below.
var ground: GroundHeight = null

## How high the land is drawn at `xz` (world XZ, the land's own space): its vertex's height there.
func at(xz: Vector2) -> float:
	var h: float = land_height(xz)
	if not on:
		return node_y + under(xz)
	return node_y + (h - focus_height) * ramp(xz) + under(xz)

## How far the shader lays the land under its heights at `xz`: `base` under a plate, none on a cell the land owns (vertex()'s
## `under`). Always `base` until 2026-10-19 (BUGHUNT 1.3): the walker stood 0.30 under the land on every owned cell.
func under(xz: Vector2) -> float:
	if owned == null:
		return base
	var uv: Vector2 = uv_of(xz)
	var x: int = clampi(floori(uv.x * owned.get_width()), 0, owned.get_width() - 1)
	var y: int = clampi(floori(uv.y * owned.get_height()), 0, owned.get_height() - 1)
	return base * (1.0 - owned.get_pixel(x, y).r)

## The same, as the mesh draws it. With the fine land (`ground`), ring 0's: its vertices on the cut lines where those cross
## (GroundHeight.ring0_at()), lifted and laid under as vertex() does. Else between its vertices FINEST apart (the finest ring's, on
## the grid's points): the triangles of the lattice round `xz`, each quad cut by the parity of its index
## (WorldTerrain.ring_arrays()). Left out still: the outer band of ring 0 and the coarser rings past it (BUGHUNT 1.7).
func drawn_at(xz: Vector2) -> float:
	if ground != null and ground.has_fine():
		var h: float = ground.ring0_at(xz.x + origin.x * Grid.SIZE, xz.y - origin.y * Grid.SIZE)
		if not on:
			return node_y + under(xz)
		return node_y + (h - focus_height) * ramp(xz) + under(xz)
	var lattice: Vector2 = (xz - Vector2.ONE * LATTICE) / FINEST
	var cell: Vector2 = lattice.floor()
	var t: Vector2 = lattice - cell
	var origin: Vector2 = cell * FINEST + Vector2.ONE * LATTICE
	var h00: float = at(origin)
	var h10: float = at(origin + Vector2(FINEST, 0.0))
	var h01: float = at(origin + Vector2(0.0, FINEST))
	var h11: float = at(origin + Vector2(FINEST, FINEST))
	return GroundHeight.triangle_height(h00, h10, h01, h11, t, ((int(cell.x) + int(cell.y)) & 1) == 0)

## world_surface.gdshaderinc's world_uv().
func uv_of(xz: Vector2) -> Vector2:
	var cell := Vector2(xz.x / Grid.SIZE + origin.x, -xz.y / Grid.SIZE + origin.y)
	return Vector2((cell.x - box.x + 0.5) / box.z, (box.y - cell.y + 0.5) / box.w)

## world_ramp().
func ramp(xz: Vector2) -> float:
	if ramp_far <= ramp_near:
		return 1.0
	return smoothstep(ramp_near, ramp_far, xz.distance_to(focus))

## world_terrain.gdshader's land_height(): the near texture's heights inside its window (GroundHeight), eased over the
## window's last cells to land_height_far(), which is all of it outside.
func land_height(xz: Vector2) -> float:
	if near == null:
		return land_height_far(xz)
	var cell := Vector2(xz.x / Grid.SIZE + origin.x, -xz.y / Grid.SIZE + origin.y)
	var weight: float = near_weight(near_rect, cell)
	if weight <= 0.0:
		return land_height_far(xz)
	var near_h: float = near_height(near, near_rect, cell)
	return near_h if weight >= 1.0 else lerpf(land_height_far(xz), near_h, weight)

## The part of land_height() outside the near texture: the surface's heights (the shader's land_height_far()).
func land_height_far(xz: Vector2) -> float:
	return surface_height(uv_of(xz))

## The surface's height at `uv`, filtered linearly as world_height is, clamped to the edge.
func surface_height(uv: Vector2) -> float:
	if heights == null:
		return 0.0
	var size := Vector2(heights.get_width(), heights.get_height())
	var p: Vector2 = uv * size - Vector2(0.5, 0.5)
	var base_texel: Vector2 = p.floor()
	var f: Vector2 = p - base_texel
	var x0: int = clampi(int(base_texel.x), 0, int(size.x) - 1)
	var y0: int = clampi(int(base_texel.y), 0, int(size.y) - 1)
	var x1: int = clampi(int(base_texel.x) + 1, 0, int(size.x) - 1)
	var y1: int = clampi(int(base_texel.y) + 1, 0, int(size.y) - 1)
	var top: float = lerpf(heights.get_pixel(x0, y0).r, heights.get_pixel(x1, y0).r, f.x)
	var bottom: float = lerpf(heights.get_pixel(x0, y1).r, heights.get_pixel(x1, y1).r, f.x)
	return lerpf(top, bottom, f.y)

## How much of the near texture the land takes at the cell coordinates `cell`: 0 outside the window and in its last
## BLEND_CELLS cells, 1 further in. world_terrain.gdshader's near_weight().
static func near_weight(rect: Vector4, cell: Vector2) -> float:
	if rect.w < 0.5:
		return 0.0
	var d := Vector2(cell.x - rect.x, rect.y - cell.y)
	var inside: float = minf(minf(d.x, rect.z - d.x), minf(d.y, rect.z - d.y))
	return smoothstep(0.0, BLEND_CELLS, inside)

static func near_changed(before: Vector4, after: Vector4) -> Array[Rect2]:
	var made: Array[Rect2] = []
	if before == after:
		return made
	var old: Rect2 = near_cells(before)
	var new: Rect2 = near_cells(after)
	var kept: Rect2 = old.grow(-BLEND_CELLS).intersection(new.grow(-BLEND_CELLS))
	made.append_array(outside(old, kept))
	made.append_array(outside(new, kept))
	return made

static func near_cells(rect: Vector4) -> Rect2:
	return Rect2(rect.x, rect.y - rect.z, rect.z, rect.z)

static func outside(whole: Rect2, hole: Rect2) -> Array[Rect2]:
	var made: Array[Rect2] = []
	var inner: Rect2 = whole.intersection(hole)
	if not inner.has_area():
		made.append(whole)
		return made
	for strip: Rect2 in [Rect2(whole.position.x, whole.position.y, whole.size.x, inner.position.y - whole.position.y),
			Rect2(whole.position.x, inner.end.y, whole.size.x, whole.end.y - inner.end.y),
			Rect2(whole.position.x, inner.position.y, inner.position.x - whole.position.x, inner.size.y),
			Rect2(inner.end.x, inner.position.y, whole.end.x - inner.end.x, inner.size.y)]:
		if strip.has_area():
			made.append(strip)
	return made

## The near texture bilinear at the cell coordinates `cell` (the CPU copy of textureLod() on `world_near`), clamped at
## its edge. `image` is the near image, `rect` near_rect().
static func near_height(image: Image, rect: Vector4, cell: Vector2) -> float:
	var size: float = float(image.get_width())
	var p := Vector2((cell.x - rect.x) / rect.z * size - 0.5, (rect.y - cell.y) / rect.z * size - 0.5)
	var corner: Vector2 = p.floor()
	var f: Vector2 = p - corner
	var last: int = image.get_width() - 1
	var x0: int = clampi(int(corner.x), 0, last)
	var y0: int = clampi(int(corner.y), 0, last)
	var x1: int = clampi(int(corner.x) + 1, 0, last)
	var y1: int = clampi(int(corner.y) + 1, 0, last)
	var top: float = lerpf(image.get_pixel(x0, y0).r, image.get_pixel(x1, y0).r, f.x)
	var bottom: float = lerpf(image.get_pixel(x0, y1).r, image.get_pixel(x1, y1).r, f.x)
	return lerpf(top, bottom, f.y)
