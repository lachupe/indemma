class_name LandRock
extends RefCounted

const KEY: String = "land_rock"

static func under(view: MapRoomView) -> Color:
	return view.built_facts.land_rock if view != null else Color.TRANSPARENT

static func at(catalogue: MapCatalogue, view: MapRoomView) -> Color:
	if catalogue == null or catalogue.land_inputs == null or catalogue.layout == null or view.in_rock() or catalogue.layout.space_of(view.id) != MapLayout.WORLD:
		return Color.TRANSPARENT
	return catalogue.land_inputs.rock_at(view.ground_facts.cell() if view.ground_facts.has_cell() else catalogue.layout.cell_of(view.id))

static func lit(rock: Color, tone: Color) -> Color:
	var cliff: Color = NatureKit.ROCK_TONES["cliff"]
	var full: float = RoomCliffs.CLIFF_LIGHT_MOST / RoomCliffs.CLIFF_SHADE_MEAN
	return Color(rock.r * full * tone.r / cliff.r, rock.g * full * tone.g / cliff.g, rock.b * full * tone.b / cliff.b)

static func material(view: MapRoomView, tone: Color, country: bool, family: String = "") -> ShaderMaterial:
	var said: Color = tone * family_tone(family)
	var rock: Color = under(view)
	if rock.a > 0.0:
		return Palette.shade(null, lit(rock, said), Palette.SATURATION, 0.0, Palette.DETAIL_ROCK)
	var muted: float = Palette.SATURATION if country else view.kit_saturation
	var dirt: Color = Palette.toned(Color(str(Palette.TONES["dirt"])), muted)
	return Palette.shade(null, (Palette.COUNTRY if country else view.kit_tint) * said * dirt, muted, 0.0, Palette.DETAIL_ROCK)

static func skin_of(rock: Color) -> ShaderMaterial:
	return RockSkin.shared(lit(rock, NatureKit.ROCK_TONES["cliff"])) if rock.a > 0.0 else RockSkin.country()

static func skin_for(model: Dictionary, room: MapRoomView) -> ShaderMaterial:
	return skin_of(under(room)) if TypedRead.flag(model, KEY) or not TypedRead.arr(model, KEY).is_empty() else null

static func wears(model: Dictionary, source: Material) -> bool:
	return TypedRead.flag(model, KEY) or source != null and source.resource_name in TypedRead.arr(model, KEY)

static func clothe(built: Node3D, skin: ShaderMaterial) -> void:
	for found: Node in built.find_children("*", "MeshInstance3D", true, false):
		var piece := found as MeshInstance3D
		if piece.material_override == RockSkin.country():
			piece.material_override = skin

static func family_tone(family: String) -> Color:
	match family:
		"chalk":
			var cliff: Color = NatureKit.ROCK_TONES["cliff"]
			return Color(SeaCliffs.CHALK_TONE.r / cliff.r, SeaCliffs.CHALK_TONE.g / cliff.g, SeaCliffs.CHALK_TONE.b / cliff.b)
		"clay", "bank":
			return FaceDressing.TONES["clay"]
		"sandstone":
			return FaceDressing.TONES["sandstone"]
	return Color.WHITE

static func family_of(view: MapRoomView, points: PackedVector3Array) -> String:
	var catalogue: MapCatalogue = view.catalogue_of()
	if catalogue == null or catalogue.layout == null or points.is_empty():
		return ""
	var side: int = side_of((points[0] + points[points.size() - 1]) * 0.5)
	return str(FaceDressing.face_of(catalogue.layout.story, view.id, side).get("family", ""))

static func side_of(at: Vector3) -> int:
	var best: int = 0
	for side: int in range(1, FaceInput.NORMALS.size()):
		if FaceInput.NORMALS[side].dot(at) > FaceInput.NORMALS[best].dot(at):
			best = side
	return best
