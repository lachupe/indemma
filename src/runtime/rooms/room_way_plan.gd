class_name RoomWayPlan
extends RefCounted

var direction: String
var kind: String
var material: String
var lining: String
var family: String
var walls: String
var anchor: Dictionary
var size: Vector2
var reach: float
var rail: float
var door: bool
var kit: bool
var walled: bool
var of_kit: bool
var carved_rail: bool
var returning: bool
var ledge: String
var stair_kit: String
var laid_as: Vector2
var wall_kit: String
var key: String
var _taken: Array = []
var _stair: ArrayMesh

func draft() -> WayDraft:
	_taken = kit_pieces()
	_stair = stair()
	return WayDraft.new(RoomWayPlan.shaped.bind(self, _taken[0], _stair))

func kit_pieces() -> Array:
	var swatch: Vector2 = RoomWaysBuilder.RoomCeiling.swatch(family, wall_kit if of_kit else "") if kit else Vector2.ZERO
	var pieces: Array = [swatch]
	if of_kit:
		pieces.append_array(KitStair.parts_of(stair_kit))
		pieces.append(KitStair.broken_part(stair_kit) if bool(anchor[KitStair.BROKEN]) else null)
	return pieces

func stair() -> ArrayMesh:
	return KitStair.laid(stair_kit, direction == "up", reach, size, true, not ledge.is_empty(), bool(anchor[KitStair.BROKEN])) if of_kit else null

func meshes(drafted: WayDraft) -> Array:
	var now: Array = kit_pieces()
	if drafted != null and not drafted.waits() and now == _taken:
		return drafted.parts().duplicate()
	return RoomWayPlan.shaped(self, now[0], stair())

static func shaped(plan: RoomWayPlan, swatch: Vector2, laid: ArrayMesh) -> Array:
	var up: bool = plan.direction == "up"
	var mesher := RoomWaysBuilder.Mesher.new(plan.kit, swatch)
	mesher.own_normals = plan.walled
	mesher.rail = plan.rail
	RoomWaysBuilder.shape(mesher, plan.kind, plan.direction, plan.size, plan.material, plan.lining, plan.door, plan.anchor)
	if plan.returning:
		KitStair.return_landing(mesher, plan.size)
	var rails: ArrayMesh = null
	if plan.carved_rail:
		rails = KitStair.spiral_balustrade(up, plan.reach, plan.rail) if plan.kind == "winding" \
			else KitStair.balustrade(up, plan.reach, plan.size, plan.door, plan.rail)
	var made: Array = [mesher.solid_mesh(), mesher.plain_mesh(), mesher.rough_mesh(), mesher.model, mesher.timber_mesh(), mesher.dark_mesh(),
		mesher.shaft_mesh(), mesher.colour_of(mesher.shaft_stuff), laid if laid != null else rails]
	for at: int in made.size():
		if made[at] is ArrayMesh:
			made[at] = ModelMeshes.leveled(made[at] as ArrayMesh)
	return made
