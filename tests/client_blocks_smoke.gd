# tier: fast
extends "res://tests/test_support.gd"

const MULTI: String = "# My rules\n#alias gt=tell group $0\n\n# --- fight\n" \
	+ "#alias fight={\n  # open with a bash\n  bash $target\n  #if {$hp < 30} {\n    flee\n  }\n  say done\n}\n" \
	+ "#bind F5={\n  look\n  score\n}\n" \
	+ "#action >hunger You are hungry.={\n  eat bread\n  drink water\n}\n" \
	+ "#alias last=look\n# the end\n"

func _initialize() -> void:
	call_deferred("run")

func profile_of(text: String, character: String = "") -> InputProfile:
	var made := InputProfile.new(character)
	made.clear()
	made.read_text(text, "test.txt")
	return made

func single_lines() -> void:
	var text: String = "# one\n#alias a=say a;say b\n#bind F6=look\n#var v=1\n#action >hi Hello=say hi\n#button One=one\n"
	var errors: PackedStringArray = InputProfile.new().read_text(text, "t")
	check(errors.is_empty(), "a single-line file reads clean: %s" % [errors])
	var made: InputProfile = profile_of(text)
	check_eq(made.aliases, {"a": "say a;say b"}, "a single-line alias is as before")
	check_eq(made.lines["alias|a"], 2, "a line's number is its first line")
	check_eq(made.spans["alias|a"], Vector2i(2, 2), "a single line spans one row")
	check_eq(made.spans["bind|%s" % made.bindings.keys()[0]], Vector2i(3, 3), "a bind spans one row")
	check_eq(made.written_over(text), text, "a single-line file is written back as it is")

func statements() -> void:
	var rows: Array[Dictionary] = InputProfile.statements("# c\n\n#alias a={\n x\n}\n#alias b=y\n")
	check_eq(rows.size(), 2, "comments and blank lines are no statement: %s" % [rows])
	check_eq([rows[0]["start"], rows[0]["end"], rows[1]["start"], rows[1]["end"]], [3, 5, 6, 6], "spans of a block and a line")
	check(not bool(rows[0]["open"]), "a closed block is not open")
	var event: Array[Dictionary] = InputProfile.statements("#event {Char.Vitals} {\n  #if {$gmcp.hp < 10} {\n    flee\n  }\n}\n#event {x} {y}\n")
	check_eq([event[0]["start"], event[0]["end"], event.size()], [1, 5, 2], "an #event block spans its balanced braces")
	var escaped: Array[Dictionary] = InputProfile.statements("#alias a=say \\{ open\n#alias b=say \\} shut\n#alias c=ok\n")
	check_eq(escaped.size(), 3, "an escaped brace opens nothing")
	var stray: Array[Dictionary] = InputProfile.statements("#alias a=say }\n#alias b=ok\n")
	check_eq(stray.size(), 2, "a stray closing brace opens nothing")
	var unclosed: Array[Dictionary] = InputProfile.statements("#alias a={\n x\n#alias b=ok\n")
	check(bool(unclosed[0]["open"]), "a block that never closes says so")
	check_eq([unclosed[0]["start"], unclosed[0]["end"], unclosed.size()], [1, 1, 3], "and then stands as its own line, the rest read as before")

func multi_line() -> void:
	var made: InputProfile = profile_of(MULTI)
	var errors: PackedStringArray = InputProfile.new().read_text(MULTI, "t")
	check(errors.is_empty(), "the multi-line file reads clean: %s" % [errors])
	check(made.aliases.has("fight") and made.aliases.has("gt") and made.aliases.has("last"), "all three aliases are read")
	check(made.aliases["fight"].contains("#if {$hp < 30} {\n    flee\n  }"), "nested braces stay inside the body: %s" % [made.aliases["fight"]])
	check_eq(made.spans["alias|fight"], Vector2i(5, 12), "the block spans its rows")
	check_eq(made.spans["alias|last"], Vector2i(21, 21), "the line after a block keeps its own row")
	check_eq(made.spans["bind|%s" % made.bindings.keys()[0]], Vector2i(13, 16), "a bind block spans its rows")
	check_eq(made.actions[">hunger"]["commands"], "\n  eat bread\n  drink water\n", "an action block keeps its commands")
	check_eq(made.spans["action|>hunger"], Vector2i(17, 17 + 3), "an action block spans its rows")
	check_eq(made.written_over(MULTI), MULTI, "the multi-line file is written back as it is")

func nested() -> void:
	var text: String = "#alias deep={\n  #if {a} {\n    #if {b} {\n      x\n    } {\n      y\n    }\n  }\n}\n#alias after=z\n"
	var made: InputProfile = profile_of(text)
	check_eq(made.spans["alias|deep"], Vector2i(1, 9), "three levels of braces close on the last row")
	check_eq(made.aliases["after"], "z", "and the next line is read after it")
	check(InputProfile.new().read_text(text, "t").is_empty(), "nested braces read clean")

func in_place() -> void:
	var made: InputProfile = profile_of(MULTI)
	made.aliases["fight"] = "\n  bash $target\n  say changed\n"
	var text: String = made.written_over(MULTI)
	var rows: PackedStringArray = text.split("\n")
	check_eq(text.split("\n").size(), MULTI.split("\n").size() - 4, "the block is replaced by its new rows alone")
	check(rows.has("  say changed") and not text.contains("flee"), "the changed block is the new text: %s" % [rows])
	for kept: String in ["# My rules", "# --- fight", "# the end", "#alias gt=tell group $0", "#alias last=look", "  look", "  eat bread"]:
		check(rows.has(kept), "the file keeps '%s'" % kept)
	check(rows.find("#alias gt=tell group $0") < rows.find("#alias fight={") and rows.find("#alias fight={") < rows.find("#bind F5={")
		and rows.find("#bind F5={") < rows.find("#alias last=look"), "the order is kept")
	check(not text.contains("# open with a bash"), "a comment inside the replaced block goes with it")
	var again: InputProfile = profile_of(text)
	check_eq(again.aliases["fight"], "\n  bash $target\n  say changed\n", "the new file reads back to the new body")
	check_eq(again.spans["alias|last"], Vector2i(17, 17), "the spans follow the new rows")

func single_into_block() -> void:
	var made: InputProfile = profile_of("#alias a=x\n# keep\n#alias b=y\n")
	made.aliases["a"] = "one\ntwo"
	var text: String = made.written_over("#alias a=x\n# keep\n#alias b=y\n")
	check_eq(text, "#alias a={one\ntwo}\n# keep\n#alias b=y\n", "a body of several rows is written as a block in the line's place")
	var back: InputProfile = profile_of(text)
	check_eq(back.aliases["a"], "one\ntwo", "and reads back the same")
	made.aliases["a"] = "x"
	check_eq(made.written_over(text), "#alias a=x\n# keep\n#alias b=y\n", "a block shortened to one row is a single line again")

func removal() -> void:
	var made: InputProfile = profile_of(MULTI)
	made.aliases.erase("fight")
	made.bindings.erase(made.bindings.keys()[0])
	var text: String = made.written_over(MULTI)
	check(not text.contains("#alias fight") and not text.contains("bash") and not text.contains("score"), "a removed block goes whole: %s" % [text])
	check(text.contains("# --- fight") and text.contains("#alias last=look") and text.contains("eat bread"), "its neighbours stay")
	check(InputProfile.new().read_text(text, "t").is_empty(), "what is left reads clean")

func added() -> void:
	var made: InputProfile = profile_of(MULTI)
	made.aliases["fresh"] = "\n  look\n  score\n"
	var text: String = made.written_over(MULTI)
	var rows: PackedStringArray = text.split("\n")
	check(rows.find(InputProfile.ADDED_HEADING) > rows.find("# the end"), "a new block goes to the last section")
	check_eq(profile_of(text).aliases["fresh"], "\n  look\n  score\n", "and reads back")

func duplicate_last_wins() -> void:
	var text: String = "#alias a={\n  one\n}\n#alias a=two\n"
	var made: InputProfile = profile_of(text)
	check_eq(made.aliases["a"], "two", "the later definition wins")
	made.aliases["a"] = "three"
	check_eq(made.written_over(text), "#alias a={\n  one\n}\n#alias a=three\n", "the change lands on the live row")

func errors_name_the_first_row() -> void:
	var errors: PackedStringArray = InputProfile.new().read_text("#alias ok=1\n#alias bad={\n  x\n}\n#bind NoSuchKeyAtAll={\n  y\n}\n", "f.txt")
	check_eq(errors.size(), 1, "one refused block is one error: %s" % [errors])
	check(errors[0].begins_with("f.txt:5:"), "named by the row it starts on: %s" % [errors])

func unclosed_block() -> void:
	var made := InputProfile.new()
	made.clear()
	var errors: PackedStringArray = made.read_text("#alias a={\n  x\n#alias b=ok\n", "f.txt")
	check(Array(errors).any(func(e: String) -> bool: return e.begins_with("f.txt:1:") and e.contains("never closed")), "an unclosed block is named: %s" % [errors])
	check(made.aliases.has("b"), "the lines after it are still read")

func run_side() -> void:
	var parts: PackedStringArray = CommandEngine.split_commands("\n  say a\n  # note\n  say b\n  #if {x} {\n    say c\n    say d\n  }\n")
	var kept: Array = Array(parts).map(func(p: String) -> String: return p.strip_edges()).filter(func(p: String) -> bool: return not p.is_empty())
	check_eq(kept, ["say a", "say b", "#if {x} {\n    say c\n    say d\n  }"], "a block body runs row by row, a comment row is not a command: %s" % [kept])
	check_eq(CommandEngine.split_commands("say a;say b"), PackedStringArray(["say a", "say b"]), "a single line splits as before")
	check_eq(CommandEngine.split_commands("# not a comment here;look"), PackedStringArray(["# not a comment here", "look"]),
		"a single line keeps a leading # word as it was")

func engine_runs_a_block() -> void:
	var engine := CommandEngine.new()
	engine.core = profile_of("#alias go={\n  say one\n  # note\n  say two\n}\n")
	var sent: Array[String] = []
	engine.send = func(text: String) -> void: sent.append(text)
	engine.restack()
	engine.run_typed("go")
	check_eq(sent, ["say one", "say two"], "an alias block sends its rows in order, notes skipped: %s" % [sent])

func comment_rows() -> void:
	var kept: Callable = func(text: String) -> Array:
		return Array(CommandEngine.split_commands(text)).map(func(p: String) -> String: return p.strip_edges()).filter(func(p: String) -> bool: return not p.is_empty())
	check_eq(kept.call("\n  # bash; then flee\n  bash x\n"), ["bash x"], "a semicolon in a comment row splits nothing and runs nothing")
	check_eq(kept.call("\n  # TODO: add {\n  say a\n  say b\n"), ["say a", "say b"], "an open brace in a comment row swallows no row")
	check_eq(kept.call("\n  # closes } here\n  say a\n  say b\n"), ["say a", "say b"], "a close brace in a comment row ends nothing")
	check_eq(kept.call("say a;say b"), ["say a", "say b"], "single-line text is split as before")
	var made: InputProfile = profile_of("#alias a={\n  # closes } here\n  say a\n}\n#alias b={\n  # opens { here\n  say b\n}\n#alias c=ok\n")
	check_eq(made.aliases["a"], "\n  # closes } here\n  say a\n", "a close brace in a comment row leaves the outer braces off the body")
	check_eq(made.aliases["b"], "\n  # opens { here\n  say b\n", "an open brace in a comment row leaves the outer braces off the body")
	check_eq(made.aliases["c"], "ok", "and the next rule is read after them")
	check_eq(made.spans["alias|b"], Vector2i(5, 8), "the span ignores the comment's braces")
	check(CommandEngine.unbrace("{\n # } x\n a\n}") == "\n # } x\n a\n", "unbrace reads the block as the file reader does")
	check_eq(CommandEngine.matching_brace("{a \\} b}", 0), 7, "an escaped brace is no close")

func stray_braces() -> void:
	var made: InputProfile = profile_of("#alias a=say } {\n  look\n}\n#action >bar ] }={\n  say hi\n}\n#alias z=ok\n")
	check_eq(made.spans["alias|a"], Vector2i(1, 3), "a stray close brace before the open one does not cancel it")
	check_eq(made.spans["action|>bar"], Vector2i(4, 6), "nor in an action")
	check_eq(made.aliases["z"], "ok", "the rule after is its own")

func var_and_list_blocks() -> void:
	var text: String = "#var x={\n  a\n  b\n}\n#list view={\n  world,\n  log\n}\n"
	var made: InputProfile = profile_of(text)
	check_eq(made.vars["x"], "\n  a\n  b\n", "a #var block is read")
	check_eq(made.written_over(text), text, "and kept as it is")
	made.vars["x"] = "one\ntwo"
	made.lists["view"] = "p\nq"
	var back: InputProfile = profile_of(made.written_over(text))
	check_eq([back.vars["x"], back.lists["view"]], ["one\ntwo", "p\nq"], "a changed #var and #list of several rows read back")
	check_eq(profile_of(made.all_text()).vars["x"], "one\ntwo", "all_text writes it as a block too")

func backslash_at_row_end() -> void:
	var made: InputProfile = profile_of("#alias a=x\\\n#alias b=y\n")
	check(made.aliases.has("a") and made.aliases.has("b"), "a backslash at the end of a row joins no row")

func run() -> void:
	single_lines()
	statements()
	multi_line()
	nested()
	in_place()
	single_into_block()
	removal()
	added()
	duplicate_last_wins()
	errors_name_the_first_row()
	unclosed_block()
	run_side()
	comment_rows()
	stray_braces()
	var_and_list_blocks()
	backslash_at_row_end()
	engine_runs_a_block()
	end_test()
