class_name RecordSky
extends SkyRule.OnLayout

func beside(room: Variant, side: int) -> Array:
	return catalogue.room_table.rooms_at(catalogue.room_table.coordinate(str(room)) + Grid.OFFSETS[side])

func beside_moved() -> bool:
	return false
