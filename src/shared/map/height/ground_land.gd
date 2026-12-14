class_name GroundLand
extends RefCounted


const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

var source: GroundHeight.Source = GroundHeight.Source.NONE
var surface: WorldSurfaceScript = null
var sampler: Callable = Callable()
var image: Image = null
var cuts: Image = null
var per: int = 1
var west: int = 0
var north: int = 0
var wide: int = 0
var deep: int = 0
var holder: Object = null
var land_cells: LandCellFacts = null
var side_banks: WorldRows = null

static func of_surface(loaded: WorldSurfaceScript) -> GroundLand:
	var made := GroundLand.new()
	made.surface = loaded
	if loaded == null or not loaded.loaded or loaded.fine == null:
		return made
	made.holder = loaded
	made.land_cells = loaded.land_cells
	made.side_banks = loaded.side_banks
	made.source = GroundHeight.Source.FINE
	made.image = loaded.fine
	made.cuts = loaded.cuts
	made.per = WorldSurfaceScript.FINE_PER_CELL
	made.west = loaded.west
	made.north = loaded.north
	made.wide = loaded.width
	made.deep = loaded.height
	return made

static func of_sampler(reads: Callable) -> GroundLand:
	var made := GroundLand.new()
	if reads.is_valid():
		made.source = GroundHeight.Source.SAMPLER
		made.sampler = reads
		var land: Object = reads.get_object()
		made.holder = land
		if land != null and "land_cells" in land:
			made.land_cells = land.get("land_cells") as LandCellFacts
		if land != null and "side_banks" in land:
			made.side_banks = land.get("side_banks") as WorldRows
	return made
