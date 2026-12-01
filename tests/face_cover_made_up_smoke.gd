# tier: fast
extends "res://tests/test_support.gd"

# A door hidden from one face only (FIX.446, on FIX.434's FaceCover), on a made-up two-room side: room A's east face is hidden, room B's
# west face sees the door. The bake's `secret_faces` names the faces (read from the row, no words): until A's secret is found the cover
# stands on the hidden face only (wholly on A's side of the line, as wide as the gap); the seeing face is never covered; found, no cover.
# Where the pack is not installed the stand-up part is skipped (face_cover_smoke checks every real side on the map).
#
#   ./run.sh --headless --script tests/face_cover_made_up_smoke.gd

func _initialize() -> void: call_deferred("run")

func look(cover: String) -> Dictionary:
	return {"frame": "kit_doorway", "leaf": "kit", "material": "timber", "leaf_size": [2.7, 3.41], "secret_faces": {
		"A:east": {"room": "A", "secret": true, "cover": cover, "found_leaf": "kit", "found_material": "timber"},
		"B:west": {"room": "B", "secret": false, "cover": "", "found_leaf": "", "found_material": ""}}}

func run() -> void:
	var faces: Dictionary = FaceCover.faces_of_look(look("stone"))
	check(not faces.is_empty(), "the row's two faces are read")
	check(str(faces["hidden"]["room"]) == "A" and str(faces["hidden"]["dir"]) == "east" and str(faces["seen"]["room"]) == "B", "A east is hidden, B west sees it")
	check(str(faces["hidden"]["cover"]) == "stone", "the cover word is the bake's")
	var plain: Dictionary = look("stone")
	plain.erase("secret_faces")
	check(FaceCover.faces_of_look(plain).is_empty(), "a row with no secret_faces is no such side")
	var both: Dictionary = look("stone")
	both["secret_faces"]["B:west"]["secret"] = true
	check(FaceCover.faces_of_look(both).is_empty(), "hidden from both faces is no such side")
	var catalogue := MapCatalogue.new()
	catalogue.discovery.secrets.erase("A")
	check(not FaceCover.found(catalogue, faces["hidden"]), "not found at first")
	catalogue.discovery.secrets["A"] = {"east": true}
	check(FaceCover.found(catalogue, faces["hidden"]), "found once A has learnt its east door")
	check(not FaceCover.found(catalogue, faces["seen"]), "B's learning nothing of A's door is no find")
	var view := MapRoomView.new()
	root.add_child(view)
	# The frame of a side: +Z out of the viewing room. From A (the hidden face's own room) the cover stands inward, behind the line.
	for word: String in ["stone", "hedge", "rocks"]:
		var node: Node3D = FaceCover.stand(view, view, Transform3D.IDENTITY, word, 2.0, true, "A:east")
		if node == null:
			print("Face cover made-up smoke: no piece for '%s' here (pack not installed); not measured" % word)
			continue
		var box := AABB()
		var first: bool = true
		for mesh: Node in node.find_children("*", "MeshInstance3D", true, false):
			var m := mesh as MeshInstance3D
			var local: AABB = node.get_parent().global_transform.affine_inverse() * m.global_transform * m.get_aabb()
			box = local if first else box.merge(local)
			first = false
		check(box.end.z <= 0.05, "'%s' stands on the hidden room's side of the line (z %.2f..%.2f)" % [word, box.position.z, box.end.z])
		check(box.size.x >= 2.0 - 0.01, "'%s' spans the gap (%.2f)" % [word, box.size.x])
		node.free()
	var seen_side: Node3D = FaceCover.stand(view, view, Transform3D.IDENTITY, "none", 2.0, false, "B:west")
	check(seen_side == null, "the word 'none' stands nothing")
	view.free()
	end_test(0)
