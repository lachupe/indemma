extends SceneTree


func _initialize() -> void:
	var user: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = ""
	for argument: String in user:
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
	var relaunch: String = OS.get_environment(RendererChoice.RELAUNCH_ENV)
	var file: FileAccess = FileAccess.open(out, FileAccess.READ_WRITE if FileAccess.file_exists(out) else FileAccess.WRITE)
	file.seek_end()
	file.store_line("%d %s %s" % [SecondStart.times(user), relaunch if not relaunch.is_empty() else "-", RendererChoice.restarted()])
	file.close()
	if SecondStart.times(user) == 0:
		SecondStart.start_again(self, 0)
	elif not RendererChoice.restarted():
		RendererChoice.restart(self, RendererChoice.RESTARTED_ARG)
	else:
		quit(0)
