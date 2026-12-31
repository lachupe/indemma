# tier: fast timeout=60
extends "res://tests/test_support.gd"

func _initialize() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 318
	for share: float in [0.0, 0.1, 0.5, 1.0]:
		var cells: Dictionary[Vector3i, bool] = cells_of(dice, share)
		check_picture(cells, share)
		check_picture(cells, share, [0, 5])
	end_test(0)

func cells_of(dice: RandomNumberGenerator, share: float) -> Dictionary[Vector3i, bool]:
	var cells: Dictionary[Vector3i, bool] = {Vector3i(-4, 7, -1): share > 0.0, Vector3i(9, 16, 1): share > 0.0}
	for _k: int in 90:
		cells[Vector3i(dice.randi_range(-4, 9), dice.randi_range(7, 16), dice.randi_range(-1, 1))] = dice.randf() < share
	return cells

func shown(cells: Dictionary[Vector3i, bool], cell: Vector3i) -> bool:
	if cells.has(cell):
		return cells[cell]
	for dx: int in range(-1, 2):
		for dy: int in range(-1, 2):
			if bool(cells.get(cell + Vector3i(dx, dy, 0), false)):
				return true
	return false

func check_picture(cells: Dictionary[Vector3i, bool], share: float, whole: Array[int] = []) -> void:
	var low := Vector3i(-4, 7, -1)
	var high := Vector3i(9, 16, 1)
	var picture: Image = CaveShellCells.picture_of(cells, low, high, whole)
	check_eq(picture.get_size(), Vector2i(16, 36), "one cell of margin round the rooms, a storey under a storey")
	var wrong: int = 0
	for storey: int in 3:
		for row: int in 12:
			for column: int in 16:
				var cell := low + Vector3i(column - 1, row - 1, storey)
				if (picture.get_pixel(column, storey * 12 + row).r > 0.5) != (cell.z in whole or shown(cells, cell)):
					wrong += 1
	check_eq(wrong, 0, "with %d%% of the rooms known a cell shows when its room is known, or when it has none and a known one lies beside it; the storeys %s show whole" % [roundi(share * 100.0), whole])
