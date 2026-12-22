class_name CourseHeights
extends RefCounted

# How tall a built course (a fence, a palisade) stands along a side and beside its gate: the game's reader of
# res://data/course_heights.json, the one home of the fact (docs/contracts/facts.json `course.height`). bake/shared/course_heights.py reads the
# same file for the bake's courses; neither holds a number of its own, so a gate's fence stands as tall as the side's (MAPEDIT.901).

const PATH: String = "res://data/course_heights.json"

## How tall a course of `kind` ("fence", "palisade") stands; 0 and an error where the file does not name it.
static func of(kind: String) -> float:
	var heights: Dictionary = TypedRead.dict(TypedRead.dict_of(JsonFile.cached(PATH)), "heights")
	if not heights.has(kind):
		push_error("CourseHeights: %s names no %s" % [PATH, kind])
		return 0.0
	return float(heights[kind])
