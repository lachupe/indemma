extends SceneTree

# RETIRED (ARCH.30): a door to tools/geo.gd, which does what this tool did and writes the journal `geo undo` reads
# (docs/current/editor-and-map-edits.md, "From the shell: tools/geo.gd"). It edits nothing.

func _initialize() -> void:
	printerr("tools/elevation.gd is retired; use tools/geo.gd: apply a script `mselect KEY` then mraise U (raise), mraise off (unraise) or mraise auto (reset); read with `query room KEY`")
	quit(2)
