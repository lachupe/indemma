class_name CaptureInbox
extends RefCounted

# The capture console's live channel by files (FEAT.355, way 2): an agent or a test drops NNN.cmd into a folder (one or
# more commands, "# " or "##" lines are comments); the files are taken in the order of their number, each one's replies
# and events written to NNN.reply (one JSON line each; written whole, by a rename, so a reader never sees half of it), and
# the command file renamed NNN.done. tools/capture_console.gd and tests/capture_console_smoke.gd drive it.

var console: CaptureConsole
var folder: String
var _lines: PackedStringArray = []

func _init(capture: CaptureConsole, inbox: String) -> void:
	console = capture
	folder = inbox
	DirAccess.make_dir_recursive_absolute(folder)
	console.replied.connect(func(line: String) -> void: _lines.append(line))

## The next command file: the NNN.cmd of the smallest number, "" where none waits.
func next_file() -> String:
	var best: String = ""
	var best_number: int = -1
	for name: String in DirAccess.get_files_at(folder):
		if not name.ends_with(".cmd") or not name.get_basename().is_valid_int():
			continue
		var number: int = int(name.get_basename())
		if best_number < 0 or number < best_number:
			best_number = number
			best = folder.path_join(name)
	return best

## Runs the next command file, if one waits; whether one did.
func step() -> bool:
	var next: String = next_file()
	if next.is_empty():
		return false
	_lines.clear()
	for line: String in FileAccess.get_file_as_string(next).split("\n"):
		if CaptureConsole.is_command(line):
			await console.run(line)
		if console.quit_asked:
			break
	var part: String = next.get_basename() + ".reply.part"
	var reply := FileAccess.open(part, FileAccess.WRITE)
	reply.store_string("\n".join(_lines) + "\n")
	reply.close()
	DirAccess.rename_absolute(part, next.get_basename() + ".reply")
	DirAccess.rename_absolute(next, next.get_basename() + ".done")
	return true

## Takes command files until #quit, waiting a frame whenever none waits.
func serve(tree: SceneTree) -> void:
	while not console.quit_asked:
		if not await step():
			await tree.process_frame
