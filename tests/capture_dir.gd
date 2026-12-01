# Where a test's --capture pictures go. They used to be written into res://tests/ and some were committed, so
# every capture run left the checkout dirty and the repository grew; a capture is a thing to look at, not a
# fixture. They now go to the directory INDEMMA_CAPTURE_DIR names, or else user://captures/ (the tests' own user
# directory, run.sh: never the game's), and the full path is printed so the picture can be found.
#
#   const CaptureDir = preload("res://tests/capture_dir.gd")
#   root.get_texture().get_image().save_png(CaptureDir.path("map-room.png"))
extends RefCounted

const DEFAULT := "user://captures"

## The path to save the capture FILE_NAME at; the directory is made, and the path printed.
static func path(file_name: String) -> String:
	var directory: String = OS.get_environment("INDEMMA_CAPTURE_DIR")
	if directory.is_empty():
		directory = DEFAULT
	DirAccess.make_dir_recursive_absolute(directory)
	var full: String = directory.path_join(file_name)
	print("capture: " + ProjectSettings.globalize_path(full))
	return full
