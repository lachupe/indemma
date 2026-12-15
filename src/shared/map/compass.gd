class_name Compass
extends RefCounted

static func yaw_of(bearing: float) -> float:
	return deg_to_rad(180.0 - bearing)

static func bearing_of(yaw: float) -> float:
	return fposmod(180.0 - rad_to_deg(yaw), 360.0)
