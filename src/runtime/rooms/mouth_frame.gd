class_name MouthFrame
extends RefCounted
const LapSpy_mouth_frame = preload("res://tools/lap_spy.gd")
## The frame of a laid cave mouth (FEAT.224; the user, 2026-11-12: "The actual models, please use them"): the whole rock mouth model the
## bake picked (bake/planes/mouth_frames.py; CaveMouth.frame_of()) drawn round the inset's opening, and the opening's shaded dark
## (OpeningDark). The bake decides the model and its scale; this only draws what it was given. PortalIcon.build_inset() calls it.

## The frame models' table: each model's turn to face the room, its bounds and its measured opening (tools/mouth_frames_measure.py).
const MOUTH_FRAMES: String = "res://data/props/mouth_frames.json"
## The rock entrances that stand free (a whole rock, its back and sides made to be seen), rows as MOUTH_FRAMES': never the bake's to
## pick, so not in its table (CaveMouth.build_knob() in a room with no land round it). A row's `own`: drawn in the model's own painted
## stone, not the face's tone; `hollow`: its hollow is black in the model itself, no dark panel; its opening's `dark`: how far behind
## the model's front the dark stands (past the rim's boulders).
const FREE_MOUTHS: String = "res://data/props/free_mouths.json"
## How far before the inset's front (toward the room) a frame model's front stands: a hair proud of the face the bake cut.
const FRAME_FRONT: float = -0.1
const FRAME_OPENING: StringName = &"frame_opening"
## The deepest the opening's dark stands behind the inset's front: the bare opening's (PortalIcon.INSET_DARK), before the back of the
## bake's pocket, which ends just behind that plate (bake/planes/mouth_land.py POCKET_DEPTH, 0.65 behind the seat: the hill behind the plate is
## whole, MAPEDIT.887, FIX.531; 112998 S: a dark panel past the pocket's back went behind its wall, and the wall showed through).
const FRAME_DARK_MOST: float = 0.6
## The share of a frame's opening depth its dark stands at (FRAME_DARK_MOST at most): into the opening, before a recess's back (a
## shallow model's opening is measured open where its rock stands 60% of its depth back, tools/mouth_frames_measure.py RECESS).
const FRAME_DARK_SHARE: float = 0.45
## The least depth the dark stands at behind the inset's front .
const FRAME_DARK_LEAST: float = 0.25
## How far under the door's floor the dark panel reaches, so that no land or sill between floor points shows under it (a raised sill).
const DARK_UNDER: float = 0.4
## The pale faces whose own stone a frame model takes (the land shader's face colours, world_terrain.gdshader face_families(): chalk,
## ice); every other face (clay, sandstone, cut bank, rock) gives the rock of the place, ROCK_TONE or the region's (FIX.517: a mouth cut
## into a sandstone or clay side was drawn in that face's ochre, 68 of 176 mouths orange or brown in grey rock; the user, 2026-11-14:
## "We do not have orange mountains"). A frame model is the rock round the opening, whatever earth the side round it is.
const PALE_TONES: Dictionary = {"chalk": Color(0.76, 0.75, 0.70), "ice": Color(0.74, 0.82, 0.87)}
const ROCK_TONE: Color = Color(0.384, 0.384, 0.369)
## The most saturation (HSV) a mouth's tone keeps: muted, as the region rocks are (data/overlays/regions.json, 0.03 to 0.18); a region
## rock past it is pulled toward its own brightness until it is within (muted()). The frame and its dark take it.
const MUTED_MOST: float = 0.2
## A frame model is drawn this much darker than the face's colour: the land's faces are lit along the slope, a model's front square on.
const TONE_SHADE: float = 0.92
## The opening's dark panel stands this much larger than the opening (its edge hidden in the rock round it).
const DARK_MARGIN: float = 1.15

## The row of MOUTH_FRAMES for the model `id`, {} where it has none.
static func row_of(id: String) -> Dictionary:
	LapSpy_mouth_frame.lap("mouth_frame:44")
	var doc: Variant = JsonFile.cached(MOUTH_FRAMES)
	LapSpy_mouth_frame.lap("mouth_frame:45")
	if not doc is Dictionary:
		LapSpy_mouth_frame.lap("mouth_frame:46")
		return {}
	LapSpy_mouth_frame.lap("mouth_frame:47")
	for row: Variant in (doc as Dictionary).get("frames", []) as Array:
		LapSpy_mouth_frame.lap("mouth_frame:48")
		if row is Dictionary and str((row as Dictionary).get("id", "")) == id and (row as Dictionary).get("opening") is Dictionary:
			LapSpy_mouth_frame.lap("mouth_frame:49")
			return row
	LapSpy_mouth_frame.lap("mouth_frame:50")
	var free: Variant = JsonFile.cached(FREE_MOUTHS)
	LapSpy_mouth_frame.lap("mouth_frame:51")
	for row: Variant in ((free as Dictionary).get("frames", []) as Array) if free is Dictionary else []:
		LapSpy_mouth_frame.lap("mouth_frame:52")
		if row is Dictionary and str((row as Dictionary).get("id", "")) == id and (row as Dictionary).get("opening") is Dictionary:
			LapSpy_mouth_frame.lap("mouth_frame:53")
			return row
	LapSpy_mouth_frame.lap("mouth_frame:54")
	return {}

static func knob_most() -> Vector3:
	LapSpy_mouth_frame.lap("mouth_frame:57")
	var table: Dictionary = JsonFile.cached(FREE_MOUTHS)
	LapSpy_mouth_frame.lap("mouth_frame:58")
	var most: Array = TypedRead.arr(table, "knob_most")
	LapSpy_mouth_frame.lap("mouth_frame:59")
	return Vector3(float(most[0]), float(most[1]), float(most[2]))

## The id of the mouth model whose file is `path` (a row of MOUTH_FRAMES or FREE_MOUTHS, by its `path`), "" where none: such a file is
## drawn only as a mouth, by its row (build(): its turn, its dark, its scale), never as a raw model of the place (FIX.548, 106051 W: a
## hand's Rock_Entrance_Free_Dark drawn raw over its footprint stood as a big arch turned sideways, the forest seen straight through it).
static func mouth_model_id(path: String) -> String:
	LapSpy_mouth_frame.lap("mouth_frame:65")
	if path.is_empty():
		LapSpy_mouth_frame.lap("mouth_frame:66")
		return ""
	LapSpy_mouth_frame.lap("mouth_frame:67")
	for file: String in [MOUTH_FRAMES, FREE_MOUTHS]:
		LapSpy_mouth_frame.lap("mouth_frame:68")
		var doc: Variant = JsonFile.cached(file)
		LapSpy_mouth_frame.lap("mouth_frame:69")
		for row: Variant in ((doc as Dictionary).get("frames", []) as Array) if doc is Dictionary else []:
			LapSpy_mouth_frame.lap("mouth_frame:70")
			if row is Dictionary and str((row as Dictionary).get("path", "")) == path:
				LapSpy_mouth_frame.lap("mouth_frame:71")
				return str((row as Dictionary).get("id", ""))
	LapSpy_mouth_frame.lap("mouth_frame:72")
	return ""

## Whether `path` is a mouth model's file (mouth_model_id()).
static func mouth_model(path: String) -> bool:
	LapSpy_mouth_frame.lap("mouth_frame:76")
	return not mouth_model_id(path).is_empty()

## The kind of the frame models of dressed stone (bake/planes/mouth_frames.py DWARVEN_KIND): drawn in the rock's colour whatever face they are set in.
const DRESSED_KIND: String = "dwarven"

static func tone_of(frame: Dictionary, _rocky: bool, catalogue: MapCatalogue, overlay: MapOverlay) -> Color:
	LapSpy_mouth_frame.lap("mouth_frame:82")
	var family: String = str(frame.get("family", ""))
	LapSpy_mouth_frame.lap("mouth_frame:83")
	if DRESSED_KIND in (row_of(str(frame.get("model", ""))).get("kinds", []) as Array):
		LapSpy_mouth_frame.lap("mouth_frame:84")
		family = "rock"     # dressed granite stays stone grey on a bank or a sandstone knoll (71268 W came out orange)
	LapSpy_mouth_frame.lap("mouth_frame:85")
	var tone: Color = PALE_TONES.get(family, ROCK_TONE)
	LapSpy_mouth_frame.lap("mouth_frame:86")
	var room: String = str(frame.get("room", ""))
	LapSpy_mouth_frame.lap("mouth_frame:87")
	if not PALE_TONES.has(family) and catalogue != null and overlay != null and catalogue.room_table.has(room):
		LapSpy_mouth_frame.lap("mouth_frame:88")
		var land: Dictionary = overlay.land_of(catalogue, room)
		LapSpy_mouth_frame.lap("mouth_frame:89")
		if land.has("rock"):
			LapSpy_mouth_frame.lap("mouth_frame:90")
			tone = Color.html(str(land["rock"]))
	LapSpy_mouth_frame.lap("mouth_frame:91")
	tone = muted(tone)
	LapSpy_mouth_frame.lap("mouth_frame:92")
	return Color(tone.r * TONE_SHADE, tone.g * TONE_SHADE, tone.b * TONE_SHADE)

## `tone` pulled toward its own brightness until its saturation is MUTED_MOST at the most (a muted one as it is).
static func muted(tone: Color) -> Color:
	LapSpy_mouth_frame.lap("mouth_frame:96")
	if tone.s <= MUTED_MOST:
		LapSpy_mouth_frame.lap("mouth_frame:97")
		return tone
	LapSpy_mouth_frame.lap("mouth_frame:98")
	var brightness: float = tone.r * 0.2126 + tone.g * 0.7152 + tone.b * 0.0722
	LapSpy_mouth_frame.lap("mouth_frame:99")
	var grey := Color(brightness, brightness, brightness)
	LapSpy_mouth_frame.lap("mouth_frame:100")
	var low: float = 0.0
	LapSpy_mouth_frame.lap("mouth_frame:101")
	var high: float = 1.0
	LapSpy_mouth_frame.lap("mouth_frame:102")
	for i: int in range(16):     # the most of the colour kept with its saturation within (saturation grows with the share kept)
		LapSpy_mouth_frame.lap("mouth_frame:103")
		var middle: float = (low + high) * 0.5
		LapSpy_mouth_frame.lap("mouth_frame:104")
		if grey.lerp(tone, middle).s <= MUTED_MOST:
			LapSpy_mouth_frame.lap("mouth_frame:105")
			low = middle
		else:
			LapSpy_mouth_frame.lap("mouth_frame:107")
			high = middle
	LapSpy_mouth_frame.lap("mouth_frame:108")
	return grey.lerp(tone, low)

static func opening_of(frame: Dictionary) -> Dictionary:
	LapSpy_mouth_frame.lap("mouth_frame:111")
	if frame.get("bare") is Array:
		LapSpy_mouth_frame.lap("mouth_frame:112")
		var bare_size: Array = frame["bare"] as Array
		LapSpy_mouth_frame.lap("mouth_frame:113")
		if bare_size.size() >= 2 and float(bare_size[0]) > 0.0 and float(bare_size[1]) > 0.0:
			LapSpy_mouth_frame.lap("mouth_frame:114")
			return {"width": float(bare_size[0]), "height": float(bare_size[1]), "depth": 1.0, "sink": float(frame.get("sink", 0.0))}
		LapSpy_mouth_frame.lap("mouth_frame:115")
		return {}
	LapSpy_mouth_frame.lap("mouth_frame:116")
	var id: String = str(frame.get("model", ""))
	LapSpy_mouth_frame.lap("mouth_frame:117")
	var row: Dictionary = row_of(id)
	LapSpy_mouth_frame.lap("mouth_frame:118")
	var given: Array = frame.get("scale", []) as Array
	LapSpy_mouth_frame.lap("mouth_frame:119")
	if row.is_empty() or given.size() < 3:
		LapSpy_mouth_frame.lap("mouth_frame:120")
		return {}
	LapSpy_mouth_frame.lap("mouth_frame:121")
	var o: Dictionary = row["opening"]
	LapSpy_mouth_frame.lap("mouth_frame:122")
	var span: Array = o.get("x", [0.0, 0.0]) as Array
	LapSpy_mouth_frame.lap("mouth_frame:123")
	var width: float = (float(span[1]) - float(span[0])) * float(given[0])
	LapSpy_mouth_frame.lap("mouth_frame:124")
	var height: float = (float(o.get("top", 0.0)) - float(o.get("sill", 0.0))) * float(given[1])
	LapSpy_mouth_frame.lap("mouth_frame:125")
	var depth: float = float(o.get("depth", 1.0)) * float(given[2])
	LapSpy_mouth_frame.lap("mouth_frame:126")
	if width <= 0.0 or height <= 0.0:
		LapSpy_mouth_frame.lap("mouth_frame:127")
		return {}
	LapSpy_mouth_frame.lap("mouth_frame:128")
	var clear: float = minf(TypedRead.num(o, "clear", INF) * TypedRead.num_of(given[0], 1.0), width)
	LapSpy_mouth_frame.lap("mouth_frame:129")
	return {"width": width, "clear": clear, "height": height, "depth": depth, "sink": 0.0}

static func build(icon: PortalIcon, frame: Dictionary, tone: Color) -> bool:
	LapSpy_mouth_frame.lap("mouth_frame:132")
	if frame.get("bare") is Array:
		LapSpy_mouth_frame.lap("mouth_frame:133")
		return bare(icon, frame, tone)
	LapSpy_mouth_frame.lap("mouth_frame:134")
	var id: String = str(frame.get("model", ""))
	LapSpy_mouth_frame.lap("mouth_frame:135")
	var row: Dictionary = row_of(id)
	LapSpy_mouth_frame.lap("mouth_frame:136")
	var given: Array = frame.get("scale", []) as Array
	LapSpy_mouth_frame.lap("mouth_frame:137")
	if row.is_empty() or given.size() < 3:
		LapSpy_mouth_frame.lap("mouth_frame:138")
		return false
	LapSpy_mouth_frame.lap("mouth_frame:139")
	var mesh: Mesh = CaveKit.loaded("mouth_frames/" + id, str(row.get("path", "")))
	LapSpy_mouth_frame.lap("mouth_frame:140")
	if mesh == null:
		LapSpy_mouth_frame.lap("mouth_frame:141")
		return false
	# a hand's mouth model (CaveMouth.knob_frame(), OWN_COLOUR) says which file the place draws, as a hand's model does (PortalIcon.place_model())
	LapSpy_mouth_frame.lap("mouth_frame:143")
	if bool(frame.get(OWN_COLOUR, false)):
		LapSpy_mouth_frame.lap("mouth_frame:144")
		icon.set_meta("model", str(row.get("path", "")))
	LapSpy_mouth_frame.lap("mouth_frame:145")
	var scale := Vector3(float(given[0]), float(given[1]), float(given[2]))
	LapSpy_mouth_frame.lap("mouth_frame:146")
	var o: Dictionary = row["opening"]
	LapSpy_mouth_frame.lap("mouth_frame:147")
	var span: Array = o.get("x", [0.0, 0.0]) as Array
	LapSpy_mouth_frame.lap("mouth_frame:148")
	var box_z: Array = (row.get("bounds", {}) as Dictionary).get("z", [0.0, 0.0]) as Array
	LapSpy_mouth_frame.lap("mouth_frame:149")
	var turn := Basis(Vector3.UP, float(row.get("turn", 0)) * PI * 0.5)
	LapSpy_mouth_frame.lap("mouth_frame:150")
	var shift := Vector3(-(float(span[0]) + float(span[1])) * 0.5 * scale.x, -float(o.get("sill", 0.0)) * scale.y, FRAME_FRONT - float(box_z[0]) * scale.z)
	LapSpy_mouth_frame.lap("mouth_frame:151")
	var piece: MeshInstance3D = icon.add_piece(mesh, Transform3D(Basis.from_scale(scale) * turn, shift),
		mesh.surface_get_material(0) if bool(frame.get(OWN_COLOUR, false)) else own_material(mesh, tone) if bool(row.get("own", false)) \
			else Palette.as_colour(mesh, 0, tone, Palette.DETAIL_ROCK), "Frame")
	LapSpy_mouth_frame.lap("mouth_frame:154")
	piece.set_meta(FLOOR_CLIP, true)
	LapSpy_mouth_frame.lap("mouth_frame:155")
	var wide: float = (float(span[1]) - float(span[0])) * scale.x
	LapSpy_mouth_frame.lap("mouth_frame:156")
	var clear: float = minf(float(o.get("clear", span[1] - span[0])) * scale.x, wide)
	LapSpy_mouth_frame.lap("mouth_frame:157")
	var high: float = (float(o.get("top", 0.0)) - float(o.get("sill", 0.0))) * scale.y
	LapSpy_mouth_frame.lap("mouth_frame:158")
	var deep: float = float(o.get("depth", 1.0)) * scale.z
	LapSpy_mouth_frame.lap("mouth_frame:159")
	var spring: float = maxf(high - wide * 0.5, 0.2)
	LapSpy_mouth_frame.lap("mouth_frame:160")
	var at: float = clampf(FRAME_FRONT + deep * FRAME_DARK_SHARE, FRAME_DARK_LEAST, FRAME_DARK_MOST)
	LapSpy_mouth_frame.lap("mouth_frame:161")
	if o.has("dark"):
		LapSpy_mouth_frame.lap("mouth_frame:162")
		at = minf(FRAME_FRONT + float(o["dark"]) * scale.z, FRAME_DARK_MOST)
	LapSpy_mouth_frame.lap("mouth_frame:163")
	if not bool(row.get("hollow", false)):      # a model whose hollow is black itself needs no panel (the panel stood grey in it)
		LapSpy_mouth_frame.lap("mouth_frame:164")
		dark(icon, wide * 0.5, spring, at, tone, DARK_MARGIN, clear * 0.5)
	LapSpy_mouth_frame.lap("mouth_frame:165")
	icon.set_meta("frame_model", id)
	LapSpy_mouth_frame.lap("mouth_frame:166")
	icon.set_meta(FRAME_OPENING, Vector2(wide, high))
	LapSpy_mouth_frame.lap("mouth_frame:167")
	return true

## A frame's key: drawn in the model's own painted colours, untinted (a hand's own model, CaveMouth.knob_frame(): MAPEDIT.1049's dark rock).
const OWN_COLOUR: String = "own_colour"

## How much of the model's own colour an `own` row keeps against the place's rock (own_material()).
const OWN_KEEP: float = 0.35

## The material of an `own` row (a model in its own painted stone, the closed free rock): its own texture, its hue pulled toward the
## place's rock `tone` (tone_of()) at its own brightness, so a grey-brown mossy rock reads as the rock round it, never a contrast (the
## user, 2026-11-17: "bad colour pick for the entrance!"); muted as the region rocks are.
static func own_material(mesh: Mesh, tone: Color) -> Material:
	LapSpy_mouth_frame.lap("mouth_frame:179")
	var source := mesh.surface_get_material(0) as StandardMaterial3D
	LapSpy_mouth_frame.lap("mouth_frame:180")
	if source == null:
		LapSpy_mouth_frame.lap("mouth_frame:181")
		return mesh.surface_get_material(0)
	LapSpy_mouth_frame.lap("mouth_frame:182")
	var top: float = maxf(maxf(tone.r, tone.g), maxf(tone.b, 0.01))
	LapSpy_mouth_frame.lap("mouth_frame:183")
	var hue := Color(tone.r / top, tone.g / top, tone.b / top)
	LapSpy_mouth_frame.lap("mouth_frame:184")
	return Palette.shade(source, hue.lerp(Color.WHITE, OWN_KEEP), MUTED_MOST)

## Draws a bare frame (`frame`'s "bare": [width, height], bake/planes/mouth_frames.py bare(): every model stood proud of the knoll round the
## pocket, Fable M1): no model, the knoll's own earth round the opening; only the opening's dark, as the plain frame's.
## The opening (`frame`'s "open", its [width, height] from bake/planes/mouth_frames.py open_height(): never taller than the face behind it) has a
## flat sill at the room's floor (y = 0), the dark's arch springing from that height (round where the opening is wider than tall).
## The meta a bare opening's icon carries: its opening's height over the floor (the bake fitted it under the face behind, BARE_UNDER
## of land over it: bake/planes/mouth_frames.py open_height()).
const BARE_HIGH: StringName = &"bare_high"
## Units of land the bake leaves over a bare opening's top (bake/planes/mouth_frames.py BARE_UNDER).
const BARE_UNDER: float = 0.3

static func bare(icon: PortalIcon, frame: Dictionary, tone: Color) -> bool:
	LapSpy_mouth_frame.lap("mouth_frame:197")
	var size: Array = frame["bare"]
	LapSpy_mouth_frame.lap("mouth_frame:198")
	if size.size() < 2:
		LapSpy_mouth_frame.lap("mouth_frame:199")
		return false
	LapSpy_mouth_frame.lap("mouth_frame:200")
	var wide: float = float(size[0])
	LapSpy_mouth_frame.lap("mouth_frame:201")
	var high: float = float(size[1])
	LapSpy_mouth_frame.lap("mouth_frame:202")
	var spring: float = maxf(high - wide * 0.5, 0.2)
	LapSpy_mouth_frame.lap("mouth_frame:203")
	dark(icon, wide * 0.5, spring, PortalIcon.INSET_DARK, tone, 1.0, -1.0, high - spring)
	LapSpy_mouth_frame.lap("mouth_frame:204")
	icon.set_meta("frame_model", "bare")
	LapSpy_mouth_frame.lap("mouth_frame:205")
	icon.set_meta(BARE_HIGH, high)
	LapSpy_mouth_frame.lap("mouth_frame:206")
	return true

## A piece whose rock may reach under the door's floor (a frame model set to its sill, build()): ModelFooting.bounds() reads it from the floor up.
const FLOOR_CLIP: StringName = &"floor_clip"

static func dark(icon: PortalIcon, half: float, spring: float, z: float, tone: Color, margin: float, clear_half: float = -1.0,
		crown: float = -1.0) -> void:
	LapSpy_mouth_frame.lap("mouth_frame:213")
	var material: ShaderMaterial = OpeningDark.arch(clear_half if clear_half > 0.0 else half, spring, tone)
	LapSpy_mouth_frame.lap("mouth_frame:214")
	icon.add_piece(dark_panel(half, spring, z, margin, crown), Transform3D.IDENTITY, material, "Mouth")

static func warm_drawn() -> Array[Dictionary]:
	LapSpy_mouth_frame.lap("mouth_frame:217")
	var entries: Array[Dictionary] = []
	LapSpy_mouth_frame.lap("mouth_frame:218")
	for faded: bool in [false, true]:
		LapSpy_mouth_frame.lap("mouth_frame:219")
		var icon := PortalIcon.new()
		LapSpy_mouth_frame.lap("mouth_frame:220")
		dark(icon, 1.0, 1.0, 0.0, OpeningDark.ROCK, 1.0)
		LapSpy_mouth_frame.lap("mouth_frame:221")
		icon.set_faded(faded)
		LapSpy_mouth_frame.lap("mouth_frame:222")
		entries.append({"piece": icon})
	LapSpy_mouth_frame.lap("mouth_frame:223")
	return entries

static func dark_panel(half: float, spring: float, z: float, margin: float, crown: float = -1.0) -> ArrayMesh:
	LapSpy_mouth_frame.lap("mouth_frame:226")
	var outline := PackedVector2Array()
	LapSpy_mouth_frame.lap("mouth_frame:227")
	var big: float = half * margin
	LapSpy_mouth_frame.lap("mouth_frame:228")
	var rise: float = minf(crown * margin, big) if crown > 0.0 else big
	LapSpy_mouth_frame.lap("mouth_frame:229")
	outline.append(Vector2(-big, -DARK_UNDER))
	LapSpy_mouth_frame.lap("mouth_frame:230")
	outline.append(Vector2(-big, spring))
	LapSpy_mouth_frame.lap("mouth_frame:231")
	for i: int in range(1, 16):
		LapSpy_mouth_frame.lap("mouth_frame:232")
		var a: float = PI - PI * float(i) / 16.0
		LapSpy_mouth_frame.lap("mouth_frame:233")
		outline.append(Vector2(cos(a) * big, spring + sin(a) * rise))
	LapSpy_mouth_frame.lap("mouth_frame:234")
	outline.append(Vector2(big, spring))
	LapSpy_mouth_frame.lap("mouth_frame:235")
	outline.append(Vector2(big, -DARK_UNDER))
	LapSpy_mouth_frame.lap("mouth_frame:236")
	var middle := Vector3(0.0, (spring + rise) * 0.45, z)
	LapSpy_mouth_frame.lap("mouth_frame:237")
	var vertices := PackedVector3Array()
	LapSpy_mouth_frame.lap("mouth_frame:238")
	var uvs := PackedVector2Array()
	LapSpy_mouth_frame.lap("mouth_frame:239")
	for i: int in range(outline.size()):
		LapSpy_mouth_frame.lap("mouth_frame:240")
		var a: Vector2 = outline[i]
		LapSpy_mouth_frame.lap("mouth_frame:241")
		var b: Vector2 = outline[(i + 1) % outline.size()]
		LapSpy_mouth_frame.lap("mouth_frame:242")
		vertices.append_array([middle, Vector3(a.x, a.y, z), Vector3(b.x, b.y, z)])
		LapSpy_mouth_frame.lap("mouth_frame:243")
		uvs.append_array([Vector2(middle.x, middle.y), a, b])
	LapSpy_mouth_frame.lap("mouth_frame:244")
	var arrays: Array = []
	LapSpy_mouth_frame.lap("mouth_frame:245")
	arrays.resize(Mesh.ARRAY_MAX)
	LapSpy_mouth_frame.lap("mouth_frame:246")
	arrays[Mesh.ARRAY_VERTEX] = vertices
	LapSpy_mouth_frame.lap("mouth_frame:247")
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	LapSpy_mouth_frame.lap("mouth_frame:248")
	var panel := ArrayMesh.new()
	LapSpy_mouth_frame.lap("mouth_frame:249")
	GpuReadback.add_held(panel, Mesh.PRIMITIVE_TRIANGLES, arrays)
	LapSpy_mouth_frame.lap("mouth_frame:250")
	return panel
