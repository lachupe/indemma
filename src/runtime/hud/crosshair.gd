class_name Crosshair
extends Control

# The mark in the middle of the window while looking out of the character's eyes: where the
# first-person camera points, which is also what a click picks as the target.
#
# Four short strokes around an open middle, so that it never covers the figure it is on, light
# with a dark edge so that it reads on snow and in a cave alike. It is small and stays small: it is
# drawn over the world and the world is the point. While the pointer is free -- Escape gave it back
# to reach the menu -- it is drawn faint, since the mouse no longer turns the view and a click on
# the world takes the pointer back rather than picking.

## Across, in pixels, and the gap left open in the middle.
const SIZE: float = 18.0
const GAP: float = 4.0
const WIDTH: float = 1.5
const LIGHT := Color(0.94, 0.93, 0.88, 0.85)
const EDGE := Color(0.0, 0.0, 0.0, 0.55)
## How strongly it shows while the pointer is free.
const FAINT: float = 0.35

## Whether the mouse is turning the view, and a click picks what is under the mark.
var active: bool = true

func _init() -> void:
	name = "Crosshair"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2.ONE * SIZE
	visible = false

func set_active(on: bool) -> void:
	active = on
	modulate.a = 1.0 if on else FAINT

## Stands it on `point`, the middle of the window.
func centre_on(point: Vector2) -> void:
	size = Vector2.ONE * SIZE
	position = (point - size * 0.5).round()

func _draw() -> void:
	var middle: Vector2 = size * 0.5
	var reach: float = SIZE * 0.5
	for direction: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var start: Vector2 = middle + direction * GAP
		var end: Vector2 = middle + direction * reach
		draw_line(start, end, EDGE, WIDTH + 2.0)
		draw_line(start, end, LIGHT, WIDTH)
	draw_circle(middle, 1.2, LIGHT)
