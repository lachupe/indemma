extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

# A play-test driver for the user's own MUME character (docs: tickets that need play, 2026-11-02). It starts the real
# scene like tests/session_live_smoke.gd, attached to a MMapper that has the frontend protocol on, and then does what
# the files in INBOX say, one command a file, in name order, writing what it sees to OUT/events.log and pictures to
# OUT/shots/. A session (a person or Claude) writes a command, reads the result, writes the next: nothing here plays by itself.
#
#   xvfb-run -a -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY ./run.sh --script tools/live_play_driver.gd -- \
#       --map=PATH --mmapper=ws://127.0.0.1:4253 --no-profile --inbox=DIR --out=DIR --login-file=FILE
#
# Commands (the file's text; a file ending .cmd is taken, then removed):
#   login            answers MUME's login prompts from the login file (account=, character=, password= lines). The pass
#                    phrase goes only through CommandSink.send_login(): not echoed, not logged, never written by this script.
#   send TEXT        one line to MUME, as the command line would send it
#   wait SECONDS     do nothing for a while (the engine keeps running)
#   shot NAME        OUT/shots/NAME.png, the whole window
#   dump             where the body stands, the login prompt kind, the last 40 transcript lines, the open dialogs
#   ui_buttons F     every visible button whose text or tooltip holds F: text, state, where
#   click X Y        a real mouse click at that screen point (a figure, a map cell)
#   press TEXT       a real click on the centre of the first visible enabled button with that text or tooltip
#   shops [DEPTH]    rooms within DEPTH steps whose name or flags say shop (a walk: the directions to type)
#   type HINT|TEXT   types TEXT into the visible text field whose placeholder or text holds HINT and presses Enter
#   key A B ...      presses the named keys together (a combo), holds a moment, releases them
#   find WORDS       rooms (nearest first, up to 12) whose name holds a word of the comma list, with the way there
#   walkto ID        types the shortest way to that room one step at a time (stops when a step does not arrive)
#   where            the room the body stands in: id, name, exits, flags
#   windows          the open windows and popups (title, size)
#   profile_info     the creation view's lists (sides, races, classes, bodies) so a choice can be named
#   profile_create N [k=v ...]   opens the profile screen as a player would, sets name N (the character too), the
#                    lists named (side=, race=, subrace=, class=, sex=), steps to a body (body=N), presses Create
#   profile_state    what the played profile holds, what the store wrote, which body the player's figure wears
#   stop             end the driver (the connection closes; the character stays as MUME keeps a lost link)
#
# Every send is noted in events.log with its text, except the login's answers ("login: name sent", "login: pass phrase sent").

var app: Node3D
var inbox: String = ""
var out: String = ""
var login_file: String = ""
var fields: Dictionary = {}
var logf: FileAccess
var busy: bool = false

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--inbox="):
			inbox = a.substr(8)
		elif a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--login-file="):
			login_file = a.substr(13)
	DirAccess.make_dir_recursive_absolute(inbox)
	DirAccess.make_dir_recursive_absolute(out + "/shots")
	logf = FileAccess.open(out + "/events.log", FileAccess.WRITE)
	call_deferred("start")

func note(line: String) -> void:
	logf.store_line("[%s] %s" % [Time.get_time_string_from_system(), line])
	logf.flush()

func start() -> void:
	OS.set_environment(SoundEngine.QUIET_ENV, "0")
	app = HeadlessWorld.open_world(self, "live_play_driver")
	if app == null:
		return
	root.add_child(app)
	await process_frame
	await until(func() -> bool: return app.catalogue != null, 120.0)
	await until(func() -> bool: return app.link.state == "connected", 20.0)
	note("ready: link %s, role %s, map rooms %d" % [app.link.state, app.link.role, app.catalogue.rooms.size()])
	var seen: int = app.console.all_lines().size()
	while true:
		await process_frame
		var lines: PackedStringArray = app.console.all_lines()
		if lines.size() != seen:  # what MUME sends reaches the events log as it arrives (a scrollback trim restarts the count)
			for i in range(mini(seen, lines.size()) if lines.size() >= seen else 0, lines.size()):
				logf.store_line("  < " + lines[i])
			logf.flush()
			seen = lines.size()
		if not busy:
			await next_command()

func until(predicate: Callable, seconds: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if predicate.call():
			return true
	return false

func wait_seconds(s: float) -> void:
	var deadline: int = Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < deadline:
		await process_frame

func next_command() -> void:
	var names: PackedStringArray = []
	for f in DirAccess.get_files_at(inbox):
		if f.ends_with(".cmd"):
			names.append(f)
	if names.is_empty():
		return
	names.sort()
	busy = true
	var path: String = inbox + "/" + names[0]
	var text: String = FileAccess.get_file_as_string(path).strip_edges()
	DirAccess.remove_absolute(path)
	var word: String = text.get_slice(" ", 0)
	var rest: String = text.substr(word.length()).strip_edges()
	match word:
		"login":
			await do_login()
		"send":
			note("send: " + rest)
			app.session_controller.sink.send(rest)
			await wait_seconds(1.5)
		"wait":
			await wait_seconds(float(rest))
			note("waited " + rest)
		"shot":
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/shots/%s.png" % [out, rest])
			note("shot: " + rest)
		"dump":
			dump()
		"ui_buttons":
			ui_buttons(rest)
		"click":
			await click_at(Vector2(float(rest.get_slice(" ", 0)), float(rest.get_slice(" ", 1))))
			await wait_seconds(2.0)
		"rclick":
			await click_at(Vector2(float(rest.get_slice(" ", 0)), float(rest.get_slice(" ", 1))), MOUSE_BUTTON_RIGHT)
			await wait_seconds(2.0)
		"press":
			await press_button(rest)
			await wait_seconds(2.0)
		"windows":
			windows()
		"type":
			type_into(rest)
		"key":
			await press_keys(rest)
		"find":
			find_rooms(rest)
		"walkto":
			await walk_to_room(rest)
		"shops":
			shops(int(rest.get_slice(" ", 0)) if rest != "" else 14, rest.get_slice(" ", 1))
		"where":
			var rid: String = str(app.body_view.current)
			var room: Dictionary = app.catalogue.rooms.get(rid, {})
			note("where: %s (%s) exits=%s flags=%s" % [rid, str(room.get("name", "")), str(room.get("exits", room.get("ways", ""))).substr(0, 160), str(room.get("flags", "")).substr(0, 120)])
		"profile_info":
			profile_info()
		"profile_create":
			await profile_create(rest)
		"profile_state":
			profile_state()
		"stop":
			note("stop")
			logf.close()
			quit(0)
		_:
			note("unknown command: " + text)
	busy = false

func dump() -> void:
	var lines: PackedStringArray = app.console.all_lines()
	var tail: PackedStringArray = lines.slice(maxi(0, lines.size() - 40))
	var kind: String = app.login_dialog.kind if app.login_dialog != null else "?"
	var room: String = str(app.body_view.current)
	var rname: String = str(app.catalogue.rooms[room]["name"]) if app.catalogue.rooms.has(room) else ""
	note("dump: room=%s (%s) login_prompt=%s transcript_lines=%d" % [room, rname, kind, lines.size()])
	for l in tail:
		logf.store_line("    | " + l)
	logf.flush()

func do_login() -> void:
	if fields.is_empty():
		for l in FileAccess.get_file_as_string(login_file).split("\n"):
			if "=" in l:
				fields[l.get_slice("=", 0)] = l.substr(l.find("=") + 1)
	var sink: Variant = app.session_controller.sink
	var dlg: Variant = app.login_dialog
	for step in 4:
		if not await until(func() -> bool: return dlg != null and dlg.kind != "", 25.0):
			note("login: no prompt within 25 s (state: %s)" % ("none" if dlg == null else "idle"))
			return
		if dlg.kind == "name":
			sink.send_login(str(fields.get("account", "")), false)
			note("login: name sent")
		elif dlg.kind == "password":
			sink.send_login(str(fields.get("password", "")), true)
			note("login: pass phrase sent")
		await wait_seconds(3.0)
	dump()


func _screen() -> Object:
	app.profiles_controller.open_profiles()
	return app.profile_screen

func profile_info() -> void:
	var sc: Object = _screen()
	note("profile_info: sides=%s races=%s classes=%s subraces=%s bodies=%d first=%s" % [sc.side_ids, sc.race_ids, sc.class_ids, sc.subrace_ids, sc.bodies.size(), sc.chosen_body()])

func profile_create(spec: String) -> void:
	var sc: Object = _screen()
	var parts: PackedStringArray = spec.split(" ", false)
	var pname: String = parts[0] if parts.size() > 0 else "Idwar"
	var body_steps: int = 0
	sc.name_field.text = pname
	for kv in parts.slice(1):
		var k: String = kv.get_slice("=", 0)
		var v: String = kv.get_slice("=", 1)
		if k == "body":
			body_steps = int(v)
		elif k == "sex":
			sc.sex.select(1 if v == "female" else 0)
			sc.refresh_avatars() if sc.has_method("refresh_avatars") else null
		else:
			note("pick %s=%s -> %s" % [k, v, str(sc.pick(k, v))])
	await process_frame
	for step: int in absi(body_steps):
		sc.avatar_picker.browse(signi(body_steps))
	sc.validate()
	note("create: body=%s problem='%s' button_disabled=%s" % [sc.chosen_body(), sc.problem.text, str(sc.create_button.disabled)])
	sc.create_profile()
	if sc.setup_page.visible:
		sc.setup_page.use()
	await wait_seconds(2.0)
	profile_state()

func profile_state() -> void:
	var prof: Dictionary = app.profile
	var slug: String = str(prof.get("slug", ""))
	var on_disk: String = ""
	if not slug.is_empty():
		var path: String = app.profiles.folder(slug) + "/profile.json"
		on_disk = "file %s exists=%s" % [path, str(FileAccess.file_exists(path))]
		if FileAccess.file_exists(path):
			var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if j is Dictionary:
				on_disk += " model=%s avatar_id=%s" % [str(j.get("model", "")), str(j.get("avatar_id", ""))]
	var drawn: String = ""
	var actor: Object = app.actor
	if actor != null:
		drawn = "actor=%s" % str(actor)
		for n: Node in actor.find_children("*", "Node3D", true, false):
			var sf: String = str(n.scene_file_path) if n.get("scene_file_path") != null else ""
			if sf != "":
				drawn += " scene=" + sf
				break
	note("profile_state: slug=%s name=%s model=%s avatar_id=%s | %s | %s" % [slug, str(prof.get("name", "")), str(prof.get("model", "")), str(prof.get("avatar_id", "")), on_disk, drawn])


func _buttons(node: Node, out: Array) -> void:
	if node is Button and (node as Button).is_visible_in_tree():
		out.append(node)
	for c in node.get_children():
		_buttons(c, out)

func ui_buttons(filter: String) -> void:
	var list: Array = []
	_buttons(root, list)
	var n: int = 0
	for b: Button in list:
		var label: String = b.text + " | " + b.tooltip_text
		if filter != "" and not label.to_lower().contains(filter.to_lower()):
			continue
		var r: Rect2 = b.get_global_rect()
		logf.store_line("  [btn] '%s' tip='%s' disabled=%s at (%d,%d) %dx%d" % [b.text, b.tooltip_text.replace("\n", " "), str(b.disabled), r.position.x, r.position.y, r.size.x, r.size.y])
		n += 1
	note("ui_buttons: %d of %d visible buttons match '%s'" % [n, list.size(), filter])

func click_at(p: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = pressed
		e.position = p
		e.global_position = p
		root.push_input(e)
		var m := InputEventMouseMotion.new()
		m.position = p
		await process_frame
	note("click at (%d,%d)" % [p.x, p.y])

func press_button(text: String) -> void:
	var list: Array = []
	_buttons(root, list)
	for b: Button in list:
		if (b.text + " " + b.tooltip_text).to_lower().contains(text.to_lower()):
			if b.disabled:
				note("press '%s': that button is disabled" % text)
				return
			await click_at(b.get_global_rect().get_center())
			note("pressed '%s' (%s)" % [b.text, b.tooltip_text.replace("\n", " ")])
			return
	note("press '%s': no visible button matches" % text)

func windows() -> void:
	var n: int = 0
	for w in app.find_children("*", "Window", true, false):
		note("window: %s visible=%s" % [w.name, str(w.visible)])
		n += 1
	var panels: Array = []
	for c: Node in app.hud.get_children():
		if c is Control and (c as Control).visible and c is PanelContainer:
			panels.append("%s %dx%d" % [c.name, c.size.x, c.size.y])
	note("hud panels: " + ", ".join(panels))


func shops(depth: int, extra: String = "") -> void:
	var start: String = str(app.body_view.current)
	var seen: Dictionary = {start: ""}
	var frontier: Array = [start]
	var hits: Array = []
	var words: PackedStringArray = (PackedStringArray(extra.split(",", false)) if extra != "" else PackedStringArray()) + PackedStringArray(["grocer", "baker", "smith", "shop", "store", "market", "armour", "weapon", "butcher", "tailor", "general"])
	for d in depth:
		var next: Array = []
		for id: String in frontier:
			var exits: Dictionary = app.catalogue.exits_of(id)
			for dir: String in exits:
				var outs: Array = exits[dir].get("outgoing", [])
				if outs.is_empty():
					continue
				var to: String = str(outs[0])
				if seen.has(to) or not app.catalogue.rooms.has(to):
					continue
				seen[to] = (seen[id] + " " + dir).strip_edges()
				next.append(to)
				var room: Dictionary = app.catalogue.rooms[to]
				var name: String = str(room.get("name", "")).to_lower()
				var meta: String = str(room.get("flags", "")) + str(room.get("load_flags", ""))
				var hit: bool = "SHOP" in meta
				for w in words:
					if name.contains(w):
						hit = true
				if hit:
					hits.append("%s (%s) steps=%d: %s" % [to, str(room.get("name", "")), d + 1, seen[to]])
		frontier = next
	note("shops from %s within %d: %d" % [start, depth, hits.size()])
	for h: Variant in hits.slice(0, 14):
		logf.store_line("    " + h)
	logf.flush()


func _fields(node: Node, out: Array) -> void:
	if node is LineEdit and (node as LineEdit).is_visible_in_tree():
		out.append(node)
	for c in node.get_children():
		_fields(c, out)

func type_into(spec: String) -> void:
	var hint: String = spec.get_slice("|", 0).to_lower()
	var text: String = spec.substr(spec.find("|") + 1)
	var list: Array = []
	_fields(root, list)
	for f: LineEdit in list:
		if (f.placeholder_text + " " + f.text).to_lower().contains(hint):
			f.grab_focus()
			f.text = text
			f.text_changed.emit(text)
			f.text_submitted.emit(text)
			note("typed into '%s': %s" % [f.placeholder_text, text])
			return
	note("type: no visible field matches '%s' (%d fields)" % [hint, list.size()])

func press_keys(spec: String) -> void:
	var codes: Array = []
	for name in spec.split(" ", false):
		var code: int = OS.find_keycode_from_string(name)
		if code == 0:
			note("key: unknown key " + name)
			return
		codes.append(code)
	for pressed: bool in [true, false]:
		for code: int in codes:
			var e := InputEventKey.new()
			e.keycode = code
			e.physical_keycode = code
			e.pressed = pressed
			Input.parse_input_event(e)
		if pressed:
			await wait_seconds(0.4)
	await wait_seconds(1.0)
	note("keys: " + spec)


func _path_to(start: String, goal_test: Callable, depth: int) -> Array:
	var seen: Dictionary = {start: []}
	var frontier: Array = [start]
	var found: Array = []
	for d in depth:
		var next: Array = []
		for id: String in frontier:
			var exits: Dictionary = app.catalogue.exits_of(id)
			for dir: String in exits:
				var outs: Array = exits[dir].get("outgoing", [])
				if outs.is_empty():
					continue
				var to: String = str(outs[0])
				if seen.has(to) or not app.catalogue.rooms.has(to):
					continue
				seen[to] = seen[id] + [dir]
				next.append(to)
				if goal_test.call(to):
					found.append([to, seen[to]])
		frontier = next
	return found

func find_rooms(words: String) -> void:
	var list: PackedStringArray = words.to_lower().split(",", false)
	var found: Array = _path_to(str(app.body_view.current), func(id: String) -> bool:
		var n: String = str(app.catalogue.rooms[id].get("name", "")).to_lower()
		for w in list:
			if n.contains(w):
				return true
		return false, 30)
	note("find %s: %d rooms" % [words, found.size()])
	for f: Variant in found.slice(0, 12):
		logf.store_line("    %s (%s) %d steps: %s" % [f[0], str(app.catalogue.rooms[f[0]].get("name", "")), f[1].size(), " ".join(f[1])])
	logf.flush()

func walk_to_room(target: String) -> void:
	var found: Array = _path_to(str(app.body_view.current), func(id: String) -> bool: return id == target, 40)
	if found.is_empty():
		note("walkto %s: no way found" % target)
		return
	var path: Array = found[0][1]
	note("walkto %s: %d steps: %s" % [target, path.size(), " ".join(path)])
	for dir: Variant in path:
		app.session_controller.sink.send(str(dir))
		await wait_seconds(1.4)
	note("walkto: standing in %s" % str(app.body_view.current))
