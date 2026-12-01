extends SceneTree

# Measures every GLB under assets/nature so that a piece's native size can be recorded in
# NatureKit.PIECES without guessing. A piece is placed by its real footprint and stood at a
# real height, and both come from these numbers.
#
#   ./run.sh --headless --script tools/kit_probe.gd
#   ./run.sh --headless --script tools/kit_probe.gd -- --pack=survival
#
# Prints one line per mesh: pack, file, width (the larger of x and z), depth, height, and
# where the mesh's origin sits relative to its base, since a piece modelled around its
# centre has to be lifted to stand on the floor.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var only: String = ""
	only = HeadlessWorld.argument("pack", only)
	var root_dir := DirAccess.open("res://assets/nature")
	if root_dir == null:
		push_error("No assets/nature directory")
		quit(1)
		return
	print("%-9s %-28s %7s %7s %7s %7s" % ["pack", "file", "width", "depth", "height", "base_y"])
	for pack: String in root_dir.get_directories():
		if not only.is_empty() and pack != only:
			continue
		var dir := DirAccess.open("res://assets/nature/" + pack)
		var files: Array[String] = []
		for file: String in dir.get_files():
			if file.ends_with(".glb"):
				files.append(file)
		files.sort()
		for file: String in files:
			var path: String = "res://assets/nature/%s/%s" % [pack, file]
			if not ResourceLoader.exists(path):
				print("%-9s %-28s (not imported)" % [pack, file])
				continue
			var scene: PackedScene = load(path)
			if scene == null:
				print("%-9s %-28s (failed to load)" % [pack, file])
				continue
			var node: Node3D = scene.instantiate()
			var box := AABB()
			var first: bool = true
			for child: Node in node.find_children("*", "MeshInstance3D", true, false):
				var mesh: MeshInstance3D = child
				# Transforms relative to the scene root, so a piece assembled from several
				# offset parts is measured as the whole it is.
				var local: AABB = relative_transform(mesh, node) * mesh.get_aabb()
				box = local if first else box.merge(local)
				first = false
			node.free()
			if first:
				print("%-9s %-28s (no meshes)" % [pack, file])
				continue
			print("%-9s %-28s %7.3f %7.3f %7.3f %7.3f" % [
				pack, file.trim_suffix(".glb"), maxf(box.size.x, box.size.z), minf(box.size.x, box.size.z),
				box.size.y, box.position.y])
	quit(0)

func relative_transform(node: Node3D, ancestor: Node3D) -> Transform3D:
	var result := Transform3D()
	var current: Node = node
	while current != null and current != ancestor:
		if current is Node3D:
			result = (current as Node3D).transform * result
		current = current.get_parent()
	return result
