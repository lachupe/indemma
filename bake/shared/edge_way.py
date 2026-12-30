"""Whether an edge of the side plan is a way: the one answer the side steps share (bake/side_plan, bake/side_pieces)."""

OPEN_CLASSES = ("land", "city")
WATER_CLASSES = ("water",)
UNSEEN_LOOK = "unseen"


def is_way(e, face=None):
    """Whether edge `e` is a way at face `face` ("a", "b"; None either): an exit on that face, or an opening or drawn way (WAY's proof)."""
    if e is None:
        return False
    if face is not None:
        return bool(e.get("exit_" + face)) or (bool(e.get("exit_across")) and e.get("kind") in ("opening", "drawn"))
    return bool(e.get("exit_a") or e.get("exit_b") or e.get("exit_across")) or e.get("kind") in ("opening", "drawn")


def unseen_face(e):
    portal = (e or {}).get("portal") or {}
    return str(portal.get("face", "")) if portal.get("look") == UNSEEN_LOOK else ""


def class_of(edge, face):
    """The class of the room on `face` of `edge` (its `class_pair` "a>b/passage"): land, city, water, indoors, under, underwater."""
    pair = str(edge.get("class_pair", "")).split("/")[0].split(">")
    return pair[0 if face == "a" else 1] if len(pair) == 2 else ""
