extends RefCounted

## Delivered portraits only. Profile identity and portrait artwork remain separate choices.
const INDEX := "res://assets/ui/avatars/index.json"
const CLASS_ALIASES := {"healer": "cleric", "ranger": "scout"}
## Whether the creation form sorts and filters bodies and portraits by the chosen class. Off for now (the user,
## 2026-10-25: "hide class based filtering for now"); the class itself is still chosen and kept.
const CLASS_FILTERS := false
var entries: Array[Dictionary] = []
var _by_id: Dictionary = {}
var _textures: Dictionary = {}

func _init(path: String = INDEX) -> void:
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JsonFile.read(path)
	if not parsed is Dictionary:
		return
	var table: Dictionary = parsed
	for item: Variant in TypedRead.arr(table, "avatars"):
		if not item is Dictionary:
			continue
		var avatar: Dictionary = item
		var id: String = str(avatar.get("id", ""))
		var image: String = str(avatar.get("image", ""))
		if id.is_empty() or not image.begins_with("assets/ui/avatars/") or ".." in image:
			continue
		if not FileAccess.file_exists("res://" + image) and not ResourceLoader.exists("res://" + image):
			continue
		entries.append(item)
		_by_id[id] = item

func entry(id: String) -> Dictionary:
	return _by_id.get(id, {})

## The portrait drawn from the same individual as a player body (its `body`, FEAT.110), or "". Where two share a body
## (the Beorning bear, one for both sexes), the one that fits `profile` first.
func for_body(path: String, profile: Dictionary = {}) -> String:
	var found: String = ""
	for item: Dictionary in entries:
		if path.is_empty() or str(item.get("body", "")) != path:
			continue
		if profile.is_empty() or compatible(item, profile):
			return str(item.get("id", ""))
		if found.is_empty():
			found = str(item.get("id", ""))
	return found

func compatible(item: Dictionary, profile: Dictionary) -> bool:
	var race: String = str(profile.get("race", ""))
	var artwork_race: String = str(item.get("race", ""))
	var subrace: String = str(profile.get("subrace", ""))
	var matches: bool = artwork_race == race
	if race == "half-elf":
		matches = artwork_race in ["man", "elf"]
	elif race == "orc" and subrace == "zaugurz":
		matches = artwork_race == "zaugurz"
	elif race == "man" and subrace == "beorning":
		matches = artwork_race in ["man", "beorning-bear"]
	return matches and str(item.get("sex", "")) == str(profile.get("sex", "male"))

func choices(profile: Dictionary) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for item: Dictionary in entries:
		if compatible(item, profile):
			found.append(item)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return score(a, profile) > score(b, profile))
	return found

func score(item: Dictionary, profile: Dictionary) -> int:
	var wanted: String = str(profile.get("class", ""))
	wanted = str(CLASS_ALIASES.get(wanted, wanted))
	var value: int = 10 if str(item.get("class", "")) == wanted else 0
	if wanted in str(item.get("class", "")).split("-"):
		value += 3
	var subrace: String = str(profile.get("subrace", ""))
	if (subrace == "sinda" and item.get("subrace", "") == "sindarin") or (subrace == "silvan" and item.get("subrace", "") == "lorien"):
		value += 2
	if item.get("style", "") != "hardened":
		value += 1
	return value

func texture(id: String) -> Texture2D:
	if _textures.has(id):
		return _textures[id]
	var item: Dictionary = entry(id)
	if item.is_empty():
		return null
	var path: String = "res://" + str(item["image"])
	var result: Texture2D
	# Imported resources also work in exported PCKs. Raw images support an unimported worktree.
	if ResourceLoader.exists(path):
		result = load(path) as Texture2D
	# A picture whose import is stale (the .import file changed by a merge, the cache not remade) exists but does not
	# load: the raw file stands in, as for an unimported worktree, instead of falling back to the silhouette.
	if result == null:
		var image := Image.load_from_file(path)
		if image != null and not image.is_empty():
			image.resize(256, 256, Image.INTERPOLATE_LANCZOS)
			result = ImageTexture.create_from_image(image)
	if result != null:
		_textures[id] = result
	return result

static func caption(item: Dictionary) -> String:
	var style: String = str(item.get("style", ""))
	return "%s · %s%d" % [str(item.get("class", "")).replace("-", " ").capitalize(),
		(style.capitalize() + " · ") if not style.is_empty() else "", TypedRead.int_of(item, "variation", 1)]
