class_name Compass
extends RefCounted

# Compass bearings and the yaws that turn a piece to them. Pure arithmetic that the overlay (a prop's
# `facing`) and the editors read as much as the prop builder, so it lives in map/ where the model can
# use it without reaching MapProps (docs/current/architecture.md, "Layers"). Moved from MapProps as
# it was; MapProps keeps one-line forwarders for one round.

## The yaw that turns a piece's front to a compass bearing, in degrees clockwise from north.
## A piece's front is its local +Z, which is south, so an unturned piece faces 180.
static func yaw_of(bearing: float) -> float:
	return deg_to_rad(180.0 - bearing)

## The compass bearing a piece turned by `yaw` faces; the inverse of yaw_of().
static func bearing_of(yaw: float) -> float:
	return fposmod(180.0 - rad_to_deg(yaw), 360.0)
