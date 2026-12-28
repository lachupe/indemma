extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const WORDS: String = "Account or character name"

var app: MapExplorer
var out: String = ""

func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for i: int in range(count):
		await process_frame
	await RenderingServer.frame_post_draw

func device_rect(control: Control) -> Rect2:
	return control.get_viewport().get_final_transform() * control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)

func ink_rows(image: Image, rect: Rect2, wide: float) -> Array:
	var box := Rect2i(Vector2i(rect.position.floor()) - Vector2i(0, 2), Vector2i(int(wide), int(ceilf(rect.size.y)) + 4))
	box = box.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	var rows: Array = []
	var ground: float = image.get_pixel(box.position.x, box.position.y).get_luminance()
	for y: int in range(box.position.y, box.end.y):
		var sum: float = 0.0
		for x: int in range(box.position.x, box.end.x):
			sum += maxf(image.get_pixel(x, y).get_luminance() - ground, 0.0)
		rows.append(int(roundf(sum)))
	return rows

func report(tag: String, dialog: LoginDialog) -> void:
	var image: Image = root.get_texture().get_image()
	var scale: float = root.get_final_transform().get_scale().x
	var font: Font = dialog.field_label.get_theme_font("font")
	var size: int = dialog.field_label.get_theme_font_size("font_size")
	print("PROBE %s scale=%.4f window=%s factor=%.4f dialog=%s line=%.2f ascent=%.2f over=%.3f" % [tag, scale, root.size, root.content_scale_factor,
		device_rect(dialog), font.get_height(size), font.get_ascent(size), root.get_oversampling()])
	for part: Array in [["prompt", dialog.prompt_label], ["field", dialog.field_label], ["name", dialog.name_field]]:
		var control: Control = part[1]
		print("PROBE   %s logical=%s device=%s min=%s" % [part[0], control.get_global_rect(), device_rect(control), control.get_combined_minimum_size()])
	print("PROBE   prompt rows %s" % [ink_rows(image, device_rect(dialog.prompt_label), 200.0 * scale)])
	print("PROBE   field rows %s" % [ink_rows(image, device_rect(dialog.field_label), 160.0 * scale)])
	var box := Rect2i(device_rect(dialog)).grow(4).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	image.get_region(box).save_png(out.path_join(tag + ".png"))

func run() -> void:
	create_timer(900.0).timeout.connect(func() -> void: quit(2))
	out = HeadlessWorld.argument("out", "user://p")
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1920, 1080)
	app = HeadlessWorld.open_world(self, "login_probe")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	app.link.free()
	app.link = OfflineLink.new()
	root.add_child(app)
	current_scene = app
	await frames(30)
	app.start_controller.phase = "in"
	app.start_controller.set_in_game(false)
	var dialog: LoginDialog = app.login_dialog
	(app.link as OfflineLink).feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "upstream": "connected", "game": "menu", "echo": true,
		"login": {"kind": "name", "serial": 1, "text": "By what name do you wish to be known?"}}]])
	dialog.name_field.text = "Bim"
	for size: Vector2i in [Vector2i(1024, 700), Vector2i(1280, 800), Vector2i(1366, 768), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(1920, 1200), Vector2i(2560, 1440), Vector2i(1440, 900), Vector2i(1680, 1050), Vector2i(1706, 960), Vector2i(2560, 1600)]:
		for setting: StringName in [&"auto", &"100", &"115", &"130", &"150"]:
			if setting != &"auto" and size.x < 1900:
				continue
			UiScale.apply(root, setting)
			root.size = size
			UiScale.refresh(root)
			await frames(8)
			report("%dx%d-%s" % [size.x, size.y, setting], dialog)
	dialog.visible = false
	var layer := CanvasLayer.new()
	layer.layer = 100
	root.add_child(layer)
	var ground := ColorRect.new()
	ground.color = Color(0.09, 0.125, 0.11)
	ground.size = Vector2(420, 400)
	layer.add_child(ground)
	for i: int in range(20):
		var label := HudStyle.text(WORDS, HudStyle.SMALL_SIZE, &"text")
		label.position = Vector2(10 if i < 10 else 210, 10 + (i % 10) * 20 + i % 10)
		label.theme = load("res://assets/ui/hud_theme.tres")
		ground.add_child(label)
	var base: FontFile = load("res://assets/fonts/FiraSans-Regular.ttf")
	var whole_pixel: FontFile = base.duplicate() as FontFile
	whole_pixel.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	var unhinted: FontFile = base.duplicate() as FontFile
	unhinted.hinting = TextServer.HINTING_NONE
	var unrounded: FontFile = base.duplicate() as FontFile
	unrounded.keep_rounding_remainders = false
	var variants: Dictionary = {"as-is": base, "whole-pixel": whole_pixel, "unhinted": unhinted, "no-remainders": unrounded}
	for variant: String in variants:
		for i: int in range(20):
			(ground.get_child(i) as Label).add_theme_font_override("font", variants[variant] as Font)
		for percent: int in [100, 105, 110, 115, 120, 125, 130, 133, 135, 136, 140, 145, 150, 175, 200]:
			root.set_meta(UiScale.SETTING_META, &"auto")
			root.size = Vector2i(1920, 1200)
			await frames(2)
			root.content_scale_factor = float(percent) * 0.01 / UiScale.stretch(Vector2(root.size))
			await frames(5)
			var image: Image = root.get_texture().get_image()
			var scale: float = root.get_final_transform().get_scale().x
			image.get_region(Rect2i(0, 0, int(420.0 * scale), int(230.0 * scale)).intersection(Rect2i(Vector2i.ZERO, image.get_size()))).save_png(out.path_join("ladder-%s-%d.png" % [variant, percent]))
			for i: int in range(10):
				var label: Label = ground.get_child(i)
				print("PROBE ladder %s s=%.4f y=%.0f frac=%.2f rows %s" % [variant, scale, label.position.y, fposmod(label.position.y * scale, 1.0), ink_rows(image, device_rect(label), 160.0 * scale)])
	quit(0)
