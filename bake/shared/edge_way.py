"""Whether an edge of the side plan is a way: the one answer the side steps share (bake/side_plan, bake/side_pieces)."""


def is_way(e, face=None):
    """Whether edge `e` is a way at face `face` ("a", "b"; None either): an exit on that face, or an opening or drawn way (WAY's proof)."""
    if e is None:
        return False
    if face is not None:
        return bool(e.get("exit_" + face)) or (bool(e.get("exit_across")) and e.get("kind") in ("opening", "drawn"))
    return bool(e.get("exit_a") or e.get("exit_b") or e.get("exit_across")) or e.get("kind") in ("opening", "drawn")
