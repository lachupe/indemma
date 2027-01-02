class_name CaveShellCells
extends RefCounted

const MARGIN: int = 1

var _texture: ImageTexture = null
var _made_for: Array = []
var _on: bool = false
var _grid := Vector4(0.0, 0.0, 1.0, 1.0)
var _storeys := Vector2(0.0, 1.0)

func follow(file: TileStore, frame: String, catalogue: MapCatalogue, inside: bool, own: Array[int] = [], seen: Array[String] = [], hidden: Array[String] = []) -> bool:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue) if catalogue != null else null
	var discovers: bool = policy != null and policy.enabled
	var has_links: bool = not seen.is_empty() or not hidden.is_empty()
	var on: bool = catalogue != null and (discovers or has_links) and not inside and file != null and file.frames.has(frame)
	var state: Array = [frame, policy, policy.revision if policy != null else -1, file, on]
	if on and has_links:
		state.append_array([own, seen, hidden])
	if state == _made_for:
		return false
	_made_for = state.duplicate(true)
	_on = on
	if on:
		make(file.frames[frame]["rooms"] as Array, catalogue, policy if discovers else null, own, seen, hidden)
	return true

static func cells_of(rooms: Array, catalogue: MapCatalogue, policy: DiscoveryPolicy, own: Array[int], seen: Array[String], hidden: Array[String] = []) -> Dictionary[Vector3i, bool]:
	var layout: MapLayout = catalogue.layout
	var linked: Dictionary[int, bool] = {}
	for id: String in seen + hidden:
		if layout.room_table.has(id):
			var storey: int = layout.storey_of(id)
			if storey not in own:
				linked[storey] = true
	var cells: Dictionary[Vector3i, bool] = {}
	for room: Variant in rooms:
		var id: String = str(room)
		if not catalogue.room_table.has(id):
			continue
		var storey: int = layout.storey_of(id)
		if not (seen.is_empty() and hidden.is_empty() or linked.has(storey) or storey in own):
			continue
		var shown: bool = false if id in hidden else (id in seen if linked.has(storey) else policy == null or policy.drawn(id))
		for taken: Vector3i in layout.cells_under(id):
			cells[taken] = cells.get(taken, false) or shown
	return cells

func make(rooms: Array, catalogue: MapCatalogue, policy: DiscoveryPolicy, own: Array[int], seen: Array[String], hidden: Array[String] = []) -> void:
	var cells: Dictionary[Vector3i, bool] = cells_of(rooms, catalogue, policy, own, seen, hidden)
	var low := Vector3i(1 << 30, 1 << 30, 1 << 30)
	var high := -low
	for cell: Vector3i in cells:
		low = Vector3i(mini(low.x, cell.x), mini(low.y, cell.y), mini(low.z, cell.z))
		high = Vector3i(maxi(high.x, cell.x), maxi(high.y, cell.y), maxi(high.z, cell.z))
	if cells.is_empty():
		_on = false
		return
	if not seen.is_empty() or not hidden.is_empty():
		for storey: int in own:
			low.z = mini(low.z, storey)
			high.z = maxi(high.z, storey)
	var whole: Array[int] = []
	if policy == null:
		whole = own
	_texture = ImageTexture.create_from_image(picture_of(cells, low, high, whole))
	_grid = Vector4(low.x - MARGIN, low.y - MARGIN, high.x - low.x + 1 + MARGIN * 2, high.y - low.y + 1 + MARGIN * 2)
	_storeys = Vector2(low.z, high.z - low.z + 1)

static func picture_of(cells: Dictionary[Vector3i, bool], low: Vector3i, high: Vector3i, whole: Array[int] = []) -> Image:
	var columns: int = high.x - low.x + 1 + MARGIN * 2
	var rows: int = high.y - low.y + 1 + MARGIN * 2
	var picture := Image.create_empty(columns, rows * (high.z - low.z + 1), false, Image.FORMAT_R8)
	for cell: Vector3i in cells:
		if not cells[cell]:
			continue
		for dx: int in range(-1, 2):
			for dy: int in range(-1, 2):
				var beside: Vector3i = cell + Vector3i(dx, dy, 0)
				if bool(cells.get(beside, true)):
					picture.set_pixel(beside.x - low.x + MARGIN, (beside.z - low.z) * rows + beside.y - low.y + MARGIN, Color.RED)
	for storey: int in whole:
		if storey >= low.z and storey <= high.z:
			picture.fill_rect(Rect2i(0, (storey - low.z) * rows, columns, rows), Color.RED)
	return picture

func apply(material: Material) -> void:
	var shader := material as ShaderMaterial
	if shader == null:
		return
	shader.set_shader_parameter(&"shell_cells_on", _on)
	if _on:
		shader.set_shader_parameter(&"shell_cells", _texture)
		shader.set_shader_parameter(&"shell_cells_grid", _grid)
		shader.set_shader_parameter(&"shell_cells_storeys", _storeys)
