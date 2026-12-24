extends SceneTree
func _initialize() -> void:
	var out: String = OS.get_environment("OUT")
	var image: Image = LandBind.noise_image()
	var file := FileAccess.open(out.path_join("noise.bin"), FileAccess.WRITE)
	file.store_buffer(image.get_data())
	file.close()
	var told: Dictionary = {"tables": CoverCodecs.all_tables(), "held": CoverCodecs.held_tables(), "palette": LandInputsFile.open("res://data/world").palette}
	var text := FileAccess.open(out.path_join("told.txt"), FileAccess.WRITE)
	text.store_string(var_to_str(told))
	text.close()
	quit(0)
