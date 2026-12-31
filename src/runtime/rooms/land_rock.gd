class_name LandRock
extends RefCounted
const LapSpy_land_rock = preload("res://tools/lap_spy.gd")

static func under(view: MapRoomView) -> Color:
	LapSpy_land_rock.lap("land_rock:5")
	return view.built_facts.land_rock if view != null else Color.TRANSPARENT

static func at(catalogue: MapCatalogue, view: MapRoomView) -> Color:
	LapSpy_land_rock.lap("land_rock:8")
	if catalogue == null or catalogue.land_inputs == null or catalogue.layout == null or view.in_rock() or catalogue.layout.space_of(view.id) != MapLayout.WORLD:
		LapSpy_land_rock.lap("land_rock:9")
		return Color.TRANSPARENT
	LapSpy_land_rock.lap("land_rock:10")
	return catalogue.land_inputs.rock_at(view.ground_facts.cell() if view.ground_facts.has_cell() else catalogue.layout.cell_of(view.id))

static func lit(rock: Color, tone: Color) -> Color:
	LapSpy_land_rock.lap("land_rock:13")
	var cliff: Color = NatureKit.ROCK_TONES["cliff"]
	LapSpy_land_rock.lap("land_rock:14")
	var full: float = RoomCliffs.CLIFF_LIGHT_MOST / RoomCliffs.CLIFF_SHADE_MEAN
	LapSpy_land_rock.lap("land_rock:15")
	return Color(rock.r * full * tone.r / cliff.r, rock.g * full * tone.g / cliff.g, rock.b * full * tone.b / cliff.b)

static func material(view: MapRoomView, tone: Color, country: bool, family: String = "") -> ShaderMaterial:
	LapSpy_land_rock.lap("land_rock:18")
	var said: Color = tone * family_tone(family)
	LapSpy_land_rock.lap("land_rock:19")
	var rock: Color = under(view)
	LapSpy_land_rock.lap("land_rock:20")
	if rock.a > 0.0:
		LapSpy_land_rock.lap("land_rock:21")
		return Palette.shade(null, lit(rock, said), Palette.SATURATION, 0.0, Palette.DETAIL_ROCK)
	LapSpy_land_rock.lap("land_rock:22")
	var muted: float = Palette.SATURATION if country else view.kit_saturation
	LapSpy_land_rock.lap("land_rock:23")
	var dirt: Color = Palette.toned(Color(str(Palette.TONES["dirt"])), muted)
	LapSpy_land_rock.lap("land_rock:24")
	return Palette.shade(null, (Palette.COUNTRY if country else view.kit_tint) * said * dirt, muted, 0.0, Palette.DETAIL_ROCK)

static func skin_of(rock: Color) -> ShaderMaterial:
	LapSpy_land_rock.lap("land_rock:27")
	return RockSkin.shared(lit(rock, NatureKit.ROCK_TONES["cliff"])) if rock.a > 0.0 else RockSkin.country()

static func clothe(built: Node3D, skin: ShaderMaterial) -> void:
	LapSpy_land_rock.lap("land_rock:30")
	for found: Node in built.find_children("*", "MeshInstance3D", true, false):
		LapSpy_land_rock.lap("land_rock:31")
		var piece := found as MeshInstance3D
		LapSpy_land_rock.lap("land_rock:32")
		if piece.material_override == RockSkin.country():
			LapSpy_land_rock.lap("land_rock:33")
			piece.material_override = skin

static func family_tone(family: String) -> Color:
	LapSpy_land_rock.lap("land_rock:36")
	match family:
		"chalk":
			LapSpy_land_rock.lap("land_rock:38")
			var cliff: Color = NatureKit.ROCK_TONES["cliff"]
			LapSpy_land_rock.lap("land_rock:39")
			return Color(SeaCliffs.CHALK_TONE.r / cliff.r, SeaCliffs.CHALK_TONE.g / cliff.g, SeaCliffs.CHALK_TONE.b / cliff.b)
		"clay", "bank":
			LapSpy_land_rock.lap("land_rock:41")
			return FaceDressing.TONES["clay"]
		"sandstone":
			LapSpy_land_rock.lap("land_rock:43")
			return FaceDressing.TONES["sandstone"]
	LapSpy_land_rock.lap("land_rock:44")
	return Color.WHITE

static func family_of(view: MapRoomView, points: PackedVector3Array) -> String:
	LapSpy_land_rock.lap("land_rock:47")
	var catalogue: MapCatalogue = view.catalogue_of()
	LapSpy_land_rock.lap("land_rock:48")
	if catalogue == null or catalogue.layout == null or points.is_empty():
		LapSpy_land_rock.lap("land_rock:49")
		return ""
	LapSpy_land_rock.lap("land_rock:50")
	var side: int = side_of((points[0] + points[points.size() - 1]) * 0.5)
	LapSpy_land_rock.lap("land_rock:51")
	return str(FaceDressing.face_of(catalogue.layout.story, view.id, side).get("family", ""))

static func side_of(at: Vector3) -> int:
	LapSpy_land_rock.lap("land_rock:54")
	var best: int = 0
	LapSpy_land_rock.lap("land_rock:55")
	for side: int in range(1, FaceInput.NORMALS.size()):
		LapSpy_land_rock.lap("land_rock:56")
		if FaceInput.NORMALS[side].dot(at) > FaceInput.NORMALS[best].dot(at):
			LapSpy_land_rock.lap("land_rock:57")
			best = side
	LapSpy_land_rock.lap("land_rock:58")
	return best
