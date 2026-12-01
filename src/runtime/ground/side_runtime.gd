class_name SideRuntime
extends RefCounted

## The one seam for a runtime layer over the bake's closed-side answer (BAKE.5 S3 step 3; the user, 2026-11-02: "leave room for a
## runtime layer later (doors, levers, ferries may open or close sides on top of the baked answer)"). CliffSide.of() passes the bake's
## classification of an edge through apply(); today it returns it unchanged. A later feature answers here (OPEN a gate a lever raised,
## CLOSED a door that was shut) and nowhere else: the client has no other place that opens or closes a side.

## What the layer says of an edge: BAKED keeps the bake's letter, OPEN opens a closed side, CLOSED closes an open one.
enum Answer { BAKED, OPEN, CLOSED }

## The layer's answer for side `side` (0..3) of room `id`, in the frame the edge is read from. No behaviour yet.
static func answer(_catalogue: MapCatalogue, _id: String, _side: int) -> Answer:
	return Answer.BAKED

## `baked` (the bake's classification of the edge, read from `id`'s side) with the layer's answer on top.
static func apply(catalogue: MapCatalogue, id: String, side: int, baked: CliffSide) -> CliffSide:
	match answer(catalogue, id, side):
		Answer.OPEN:
			return CliffSide.new(CliffSide.Kind.NONE, &"runtime")
		Answer.CLOSED:
			return baked if baked.cliff() else CliffSide.new(CliffSide.top_of(catalogue, id, side), &"runtime")
	return baked
