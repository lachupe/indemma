class_name SideFacts
extends RefCounted
const LapSpy_side_facts = preload("res://tools/lap_spy.gd")
## What the builders of a room's sides and ways keep on the room (MapRoomView.side_facts) for each other and for what asks
## after the build. It replaces the Node metas "face_spans", "cliff_facts", "cliff_taken" and "model_way_<direction>"; an empty field is a room without that fact, as the absent meta was.

## Where this room's floor gives way to the land, four lists plus the cliffs' four (RoomFaces.face_facts()); empty until worked out.
var face_spans: Array = []
## [room id, cliff sides (Vector4), cliff stretches, rounded corners (Vector4)] as RoomFaces.cliff_facts() worked them out; empty until then.
var cliff_facts: Array = []
## [room id, discs] what of the floor the cliffs take (RoomCliffs.cliff_taken()); empty until worked out.
var cliff_taken: Array = []
## The directions whose way is a hand's model (RoomWaysBuilder.build_way()): direction -> true.
var model_way: Dictionary = {}
