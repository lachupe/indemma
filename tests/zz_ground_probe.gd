# tier: map own
extends SceneTree

const ReliefMaths = preload("res://src/shared/map/height/relief_maths.gd")
const BakedLayout = preload("res://src/shared/map/baked_layout.gd")

func _initialize() -> void:
	var trial: WorldRows = BakedLayout.open("/workspace/out/runs/fix-bugfixing-bake-1228j-1229-043229-61156/world")
	var main: WorldRows = BakedLayout.open(ProjectSettings.globalize_path("res://data/world"))
	var totals: Dictionary = {"sides": 0, "joined": 0}
	var joined_rooms: PackedStringArray = []
	for id: String in trial.head("room_ids") as PackedStringArray:
		var now: Dictionary = trial.row(MapLayout.GROUND_TABLE, id)
		var was: Dictionary = main.row(MapLayout.GROUND_TABLE, id)
		if not now.has("rl") or not was.has("rl"):
			continue
		var after: PackedFloat32Array = now["rl"]
		var before: PackedFloat32Array = was["rl"]
		if after.size() < 21 or before.size() < 21:
			continue
		for side: int in 4:
			if before[13 + side] > 0.1 and after[13 + side] == 0.0:
				totals["sides"] += 1
				var near: Dictionary = (now.get("ac", [{}, {}, {}, {}]) as Array)[side]
				var ramps: int = 0
				for k: int in range(ReliefMaths.LIFT_AT + 10, before.size() - 5, 6):
					if int(before[k]) >= ReliefMaths.RAMP_CODE and int(before[k]) % ReliefMaths.ABUTMENT_CODE == side:
						ramps += 1
				print("SIDE %s:%d lift %.1f joined %s rise %.1f climb %s ramps %d to %s" % [id, side, before[13 + side],
					near.get("joined", "-"), near.get("rise", 0.0), near.get("climb", "-"), ramps, near.get("room", "-")])
				if near.get("joined", false) and near.get("rise", 0.0) > 1.5:
					totals["joined"] += 1
					joined_rooms.append("%s:%d->%s %.1f" % [id, side, near.get("room", ""), near.get("rise", 0.0)])
	print("COUNT levelled sides ", totals["sides"], " of them with a way through and over 1.5 m ", totals["joined"])
	print("JOINED ", ", ".join(joined_rooms))
	for id: String in ["116587", "116597", "116602", "96690", "34378"]:
		var now: Dictionary = trial.row(MapLayout.GROUND_TABLE, id)
		var was: Dictionary = main.row(MapLayout.GROUND_TABLE, id)
		for side: int in 4:
			var near: Dictionary = (now.get("ac", [{}, {}, {}, {}]) as Array)[side]
			print("ROOM %s:%d main lift %.1f trial lift %.1f joined %s rise %.1f to %s" % [id, side,
				(was["rl"] as PackedFloat32Array)[13 + side], (now["rl"] as PackedFloat32Array)[13 + side],
				near.get("joined", "-"), near.get("rise", 0.0), near.get("room", "-")])
	print("zz_ground_probe: passed")
	quit(0)
