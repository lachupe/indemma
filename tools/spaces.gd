extends SceneTree

# RETIRED (ARCH.30): a door to tools/geo.gd, which does what this tool did and writes the journal `geo undo` reads
# (docs/current/editor-and-map-edits.md, "From the shell: tools/geo.gd"). It edits nothing.

func _initialize() -> void:
	printerr("tools/spaces.gd is retired; use tools/geo.gd: apply a script `space ID` then sdraw MODE | smodel MODEL | sreject | srestore | sset X Y (cells) | ssize W H (cells) | sface DEG | sreset; read with `query space ID`, `query area NAME`")
	quit(2)
