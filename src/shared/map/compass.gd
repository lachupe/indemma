class_name Compass
extends RefCounted
const LapSpy = preload("res://tools/lap_spy.gd")

static func yaw_of(bearing: float) -> float:
	LapSpy.lap("compass:5")
	return deg_to_rad(180.0 - bearing)

static func bearing_of(yaw: float) -> float:
	LapSpy.lap("compass:8")
	return fposmod(180.0 - rad_to_deg(yaw), 360.0)
