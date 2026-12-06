class_name RectCut
extends RefCounted
## Rectangles cut from rectangles: a floor, a slab or a deck drawn round a way down's opening (the one cut, FIX.879 B; it was
## LocalSpaceRoot.less(), moved down here so the rooms' floors, slabs and decks share it without reaching up into the world layer).

## `whole` less `hole`: up to four rectangles round the hole (west, east, then north and south between them); `whole` itself where the two
## do not overlap.
static func less(whole: Rect2, hole: Rect2) -> Array[Rect2]:
	var cut: Rect2 = whole.intersection(hole)
	if cut.get_area() <= 0.0:
		return [whole]
	var left: Array[Rect2] = []
	if cut.position.x > whole.position.x:
		left.append(Rect2(whole.position.x, whole.position.y, cut.position.x - whole.position.x, whole.size.y))
	if cut.end.x < whole.end.x:
		left.append(Rect2(cut.end.x, whole.position.y, whole.end.x - cut.end.x, whole.size.y))
	if cut.position.y > whole.position.y:
		left.append(Rect2(cut.position.x, whole.position.y, cut.size.x, cut.position.y - whole.position.y))
	if cut.end.y < whole.end.y:
		left.append(Rect2(cut.position.x, cut.end.y, cut.size.x, whole.end.y - cut.end.y))
	return left
