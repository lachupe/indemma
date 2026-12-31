class_name EdgeContext
extends RefCounted
const LapSpy_edge_context = preload("res://tools/lap_spy.gd")
## What EdgeLayer.owns_side() reads of the window it stands in: the map, the overlay, the rooms built and the window's two questions
## about a pair (scales and buildings: shows_over; a hobbit-house model: turf_walled). The window makes one (MapWindow.edge_context()),
## so that the rooms' rule does not name the window above it.

var catalogue: MapCatalogue = null
var overlay: MapOverlay = null
var views: Dictionary = {}
## (id: String, other: String) -> bool
var shows_over: Callable
## (id: String) -> bool
var turf_walled: Callable
