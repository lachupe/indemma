class_name MoneyView
extends HBoxContainer

# Money as numbers with coin pictures: "4 [gold] 17 [silver] 3 [copper]" for 8,703 copper (FEAT.185, the user, 2026-11-02:
# "money as X gold coin icon, Y silver coin icon, Z copper coin icon, everywhere we show money"). One widget for every place that
# shows money (the shop's purse, the inn's rent, the character sheet's purse); the places that can hold no control (a Tree cell, a
# button's caption, a Log line) use coin_texture() as their icon and TradeState.money() as their text. Nothing else breaks copper into
# coins: TradeState.coin_parts() does, and tests/money_view_smoke.gd keeps it that way.
#
# The coins are drawn here in code, small flat discs in the HUD's muted tones (no shine): a rim, a body and a soft highlight.
# Zero denominations are left out; nothing at all is a single copper coin with 0; an unknown amount (negative) is a dash. A price
# ceiling ("up to") keeps its mark, "≤".

const COIN_PX: int = 12
## The body and the rim of each coin, muted like the rest of the HUD (hud_style.gd).
const COIN_TONES: Dictionary = {
	"gold": [Color(0.722, 0.592, 0.286), Color(0.455, 0.357, 0.153)],
	"silver": [Color(0.675, 0.686, 0.694), Color(0.408, 0.420, 0.435)],
	"copper": [Color(0.667, 0.435, 0.306), Color(0.412, 0.247, 0.165)],
}

## The amount last shown, in copper (-1 unknown), and whether it is a ceiling.
var copper: int = -1
var ceiling: bool = false
var tone: Color = HudStyle.ink(null, &"text")
var font_px: int = HudStyle.SMALL_SIZE

func _init() -> void:
	add_theme_constant_override("separation", HudStyle.GAP_ROW)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## Shows `amount` copper (negative: unknown, a dash); `up_to` puts the "≤" mark before it.
func set_copper(amount: int, up_to: bool = false) -> void:
	copper = amount
	ceiling = up_to
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	if up_to and amount >= 0:
		add_child(HudStyle.label("≤", font_px, tone))
	if amount < 0:
		add_child(HudStyle.label("—", font_px, tone))
		tooltip_text = ""
		return
	for part: Dictionary in TradeState.coin_parts(amount):
		add_coin(str(part["coin"]), int(part["count"]))
	tooltip_text = TradeState.money(amount)

## Shows coins as they are carried, not normalised: the gold, silver and copper counts a character sheet states (null: not said).
## Counts of none are left out; none of any, or none said at all, is a dash.
func set_coins(gold: Variant, silver: Variant, copper_count: Variant) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	var shown: bool = false
	for pair: Array in [["gold", gold], ["silver", silver], ["copper", copper_count]]:
		var count: int = TradeState.whole(pair[1], 0)
		if count <= 0:
			continue
		shown = true
		add_coin(str(pair[0]), count)
	if not shown:
		var any: bool = gold != null or silver != null or copper_count != null
		if any:
			add_coin("copper", 0)
		else:
			add_child(HudStyle.label("—", font_px, tone))
	copper = TradeState.copper_of(gold, silver, copper_count)
	ceiling = false

func add_coin(kind: String, count: int) -> void:
	var number := HudStyle.label(str(count), font_px, tone)
	number.name = "Count%s" % kind.capitalize()
	add_child(number)
	var picture := TextureRect.new()
	picture.name = "Coin%s" % kind.capitalize()
	picture.texture = coin_texture(kind)
	picture.custom_minimum_size = Vector2(COIN_PX, COIN_PX)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture)

## The words the widget shows, for a test or a place that wants text: the one money text, with the mark.
func words() -> String:
	return ("≤ " if ceiling and copper >= 0 else "") + TradeState.money(copper)

## A coin's picture: a flat disc, drawn when asked (twelve pixels square, cheap; no cache to keep).
static func coin_texture(kind: String) -> ImageTexture:
	var tones: Array = COIN_TONES.get(kind, COIN_TONES["copper"])
	var body: Color = tones[0]
	var rim: Color = tones[1]
	var image := Image.create(COIN_PX, COIN_PX, false, Image.FORMAT_RGBA8)
	var middle: float = (COIN_PX - 1) / 2.0
	var radius: float = COIN_PX / 2.0 - 0.5
	for y: int in range(COIN_PX):
		for x: int in range(COIN_PX):
			var distance: float = Vector2(x - middle, y - middle).length()
			if distance > radius:
				continue
			var colour: Color = rim if distance > radius - 1.4 else body
			# A soft highlight in the upper left, nothing flashy.
			if colour == body and x + y < COIN_PX - 2 and distance < radius * 0.6:
				colour = body.lightened(0.12)
			image.set_pixel(x, y, colour)
	return ImageTexture.create_from_image(image)

## The coin that stands for `amount` in a cell with room for one picture: the largest denomination in it.
static func leading_coin(amount: int) -> String:
	var parts: Array[Dictionary] = TradeState.coin_parts(amount)
	return str(parts[0]["coin"]) if not parts.is_empty() else ""
