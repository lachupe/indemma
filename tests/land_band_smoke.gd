# tier: fast
extends "res://tests/test_support.gd"

const CASE: String = "res://tests/fixtures/land_band.json"
const CLOSE: float = 0.0001

var failed: int = 0

func _initialize() -> void:
	var held: Dictionary = TypedRead.dict_of(JSON.parse_string(FileAccess.get_file_as_string(CASE)))
	band_cells(held)
	shares(held)
	miniatures(held)
	print("Land band smoke: " + ("FAILED" if failed > 0 else "ok"))
	end_test(1 if failed > 0 else 0)

func expect(good: bool, said: String) -> void:
	if not good:
		failed += 1
		push_error(said)

static func cell_of(value: Variant) -> Vector2i:
	var pair: Array = value
	return Vector2i(TypedRead.int_val(pair[0]), TypedRead.int_val(pair[1]))

static func cells_of(held: Dictionary, name: String) -> Dictionary[Vector2i, bool]:
	var found: Dictionary[Vector2i, bool] = {}
	for value: Variant in TypedRead.arr(held, name):
		found[cell_of(value)] = true
	return found

func band_cells(held: Dictionary) -> void:
	var band := ForestBand.new()
	band.specs = TypedRead.dict(held, "filler")
	for value: Variant in TypedRead.arr(held, "seeds"):
		var seed: Array = value
		band.seeds[cell_of(seed)] = [str(seed[2]), TypedRead.int_val(seed[3]), []]
	band.voters = cells_of(held, "voters")
	band.hills = cells_of(held, "hills")
	var closed: Dictionary[Vector2i, bool] = cells_of(held, "closed")
	var raised: Dictionary[Vector2i, float] = {}
	for value: Variant in TypedRead.arr(held, "heights"):
		raised[cell_of(value)] = TypedRead.num_of((value as Array)[2])
	band.open = func(cell: Vector3i) -> bool: return not closed.has(Vector2i(cell.x, cell.y))
	band.height = func(cell: Vector2i) -> float: return raised.get(cell, 0.0)
	band.light_all()
	var wanted: Array = TypedRead.arr(held, "band")
	expect(wanted.size() == band.cells.size(), "land_band: %d cells lit, %d in the case" % [band.cells.size(), wanted.size()])
	for value: Variant in wanted:
		var row: Array = value
		var got: Array = band.cells.get(cell_of(row), [])
		var same: bool = got.size() == 5 and int(got[0]) == TypedRead.int_val(row[2]) and str(got[1]) == str(row[3]) \
			and int(got[2]) == TypedRead.int_val(row[4]) and Vector2i(got[3]) == cell_of(row[5]) and absf(float(got[4]) - TypedRead.num_of(row[6])) < CLOSE
		expect(same, "land_band: cell %s is %s, the case says %s" % [cell_of(row), got, row])

func shares(held: Dictionary) -> void:
	for value: Variant in TypedRead.arr(held, "keep"):
		var row: Dictionary = value
		var at: Array = row["at"]
		var got: float = ForestBand.keep_at(Vector2(TypedRead.num_of(at[0]), TypedRead.num_of(at[1])), cell_of(row["seed"]),
			TypedRead.arr(row, "keep"), TypedRead.int_of(row, "band"))
		expect(absf(got - TypedRead.num(row, "share")) < CLOSE, "land_band: keep at %s is %f, the case says %f" % [at, got, TypedRead.num(row, "share")])

func miniatures(held: Dictionary) -> void:
	for value: Variant in TypedRead.arr(held, "miniature"):
		var row: Dictionary = value
		var at: Array = row["at"]
		var rect: Array = row["rect"]
		var got: float = SettledLand.miniature_share(Rect2(TypedRead.num_of(rect[0]), TypedRead.num_of(rect[1]), TypedRead.num_of(rect[2]), TypedRead.num_of(rect[3])),
			Vector2(TypedRead.num_of(at[0]), TypedRead.num_of(at[1])), SettledLand.MINIATURE_CLASS_RING)
		expect(absf(got - TypedRead.num(row, "share")) < CLOSE, "land_band: miniature share at %s is %f, the case says %f" % [at, got, TypedRead.num(row, "share")])
