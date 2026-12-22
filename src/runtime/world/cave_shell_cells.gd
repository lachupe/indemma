class_name CaveShellCells
extends RefCounted
## With Discovery mode on, the cave shell shows only the rooms the map would build (DiscoveryPolicy.drawn()): entered, or seen now from the
## character's eyes. A shell tile is one mesh over many rooms, so the rule goes to its shaders as a picture of the frame's cells
## (shell_cells.gdshaderinc): 1 a room drawn, 0 one not; a cell with no shell room of its own is 1 beside a drawn one, so the rock round it stands.
## From the character's own eyes (first person) the whole shell stands: what is seen through a way is seen.

## The cells round the frame's rooms the picture keeps, so that the rock past its outer rooms has a cell to read.
const MARGIN: int = 1

var _texture: ImageTexture = null
## What the picture was made for: [frame, the policy, its revision, the file].
var _made_for: Array = []
var _on: bool = false
var _grid := Vector4(0.0, 0.0, 1.0, 1.0)
var _storeys := Vector2(0.0, 1.0)

## Whether the picture changed since the last call: made again for `frame` of `file` under `catalogue`'s Discovery rule; none `inside`.
func follow(file: TileStore, frame: String, catalogue: MapCatalogue, inside: bool) -> bool:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue) if catalogue != null else null
	var on: bool = policy != null and policy.enabled and not inside and file != null and file.frames.has(frame)
	var state: Array = [frame, policy, policy.revision if policy != null else -1, file, on]
	if state == _made_for:
		return false
	_made_for = state
	_on = on
	if on:
		make(file.frames[frame]["rooms"] as Array, catalogue, policy)
	return true

## The picture of `rooms`' cells, drawn or not.
func make(rooms: Array, catalogue: MapCatalogue, policy: DiscoveryPolicy) -> void:
	var cells: Dictionary[Vector3i, bool] = {}
	var low := Vector3i(1 << 30, 1 << 30, 1 << 30)
	var high := -low
	for room: Variant in rooms:
		var id: String = str(room)
		if not catalogue.room_table.has(id):
			continue
		var cell: Vector3i = catalogue.layout.cell_of(id)
		cells[cell] = bool(cells.get(cell, false)) or policy.drawn(id)
		low = Vector3i(mini(low.x, cell.x), mini(low.y, cell.y), mini(low.z, cell.z))
		high = Vector3i(maxi(high.x, cell.x), maxi(high.y, cell.y), maxi(high.z, cell.z))
	if cells.is_empty():
		_on = false
		return
	var columns: int = high.x - low.x + 1 + MARGIN * 2
	var rows: int = high.y - low.y + 1 + MARGIN * 2
	var storeys: int = high.z - low.z + 1
	var picture := Image.create_empty(columns, rows * storeys, false, Image.FORMAT_R8)
	for storey: int in range(storeys):
		for row: int in range(rows):
			for column: int in range(columns):
				var cell := Vector3i(low.x - MARGIN + column, low.y - MARGIN + row, low.z + storey)
				var shown: bool = bool(cells[cell]) if cells.has(cell) else beside_drawn(cells, cell)
				picture.set_pixel(column, storey * rows + row, Color(1.0 if shown else 0.0, 0.0, 0.0))
	_texture = ImageTexture.create_from_image(picture)
	_grid = Vector4(low.x - MARGIN, low.y - MARGIN, columns, rows)
	_storeys = Vector2(low.z, storeys)

## Whether a cell holding no shell room lies beside one drawn, on its storey.
static func beside_drawn(cells: Dictionary[Vector3i, bool], cell: Vector3i) -> bool:
	for dx: int in range(-1, 2):
		for dy: int in range(-1, 2):
			if bool(cells.get(cell + Vector3i(dx, dy, 0), false)):
				return true
	return false

## Gives `material` (a shader with shell_cells.gdshaderinc) the rule as it stands.
func apply(material: Material) -> void:
	var shader := material as ShaderMaterial
	if shader == null:
		return
	shader.set_shader_parameter(&"shell_cells_on", _on)
	if _on:
		shader.set_shader_parameter(&"shell_cells", _texture)
		shader.set_shader_parameter(&"shell_cells_grid", _grid)
		shader.set_shader_parameter(&"shell_cells_storeys", _storeys)
