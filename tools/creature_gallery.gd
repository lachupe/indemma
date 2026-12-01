extends SceneTree

# Stands every creature the project can draw in a labelled grid, to be looked at.
#
#     ./run.sh --script tools/creature_gallery.gd
#     ./run.sh --script tools/creature_gallery.gd -- --models
#     ./run.sh --script tools/creature_gallery.gd -- --filter=orc
#     ./run.sh --script tools/creature_gallery.gd -- --ortho
#     ./run.sh --script tools/creature_gallery.gd -- --capture
#     ./run.sh --headless --script tools/creature_gallery.gd -- --report
#
# --models shows every model found rather than one per archetype, --filter narrows to the
# entries whose name or path contains a word, and --capture writes a contact sheet and exits
# instead of staying open. --report builds the grid, lists what is in it and exits without
# drawing, which is the only one of these that works under --headless: a headless run never
# finishes a frame, so there is nothing to photograph.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	call_deferred("run")

func capture(path: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)

func run() -> void:
	var gallery := CreatureGallery.new()
	var capturing: bool = false
	var reporting: bool = false
	var suffix: String = ""
	if HeadlessWorld.flag("models"):
		gallery.mode = CreatureGallery.MODE_MODELS
		suffix = "-models"
	if not HeadlessWorld.argument("filter").is_empty():
		gallery.filter = HeadlessWorld.argument("filter")
		suffix += "-" + gallery.filter
	if HeadlessWorld.flag("ortho"):
		gallery.orthographic = true
		suffix += "-ortho"
	capturing = capturing or HeadlessWorld.flag("capture")
	reporting = reporting or HeadlessWorld.flag("report")
	root.add_child(gallery)
	await process_frame
	await process_frame
	print("%s: %d shown, %d models found" % [
		gallery.mode, gallery.entries.size(), gallery.catalogue.model_count()])
	if reporting:
		for entry: Dictionary in gallery.entries:
			print("  %-14s %5.2f  %s" % [entry["label"], float(entry["height"]),
				str(entry["model"]).trim_prefix("res://assets/")])
		quit(0)
		return
	if not capturing:
		return
	# Two more frames so that every model has finished importing into the scene before the
	# picture is taken; a freshly instantiated glTF is not drawn on the frame it appears.
	await process_frame
	await process_frame
	var path: String = HeadlessWorld.scratch().path_join("creature-gallery%s.png" % suffix)
	await capture(path)
	print("wrote " + path)
	quit(0)
