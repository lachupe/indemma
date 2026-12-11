def faces_across(rect, side, other, gap):
    """Whether the rect `other` lies across `rect`'s `side` (at most `gap` cells off it, over a stretch of it)."""
    w, s, ww, hh = rect[:4]
    ow, os_, oww, ohh = other[:4]
    if side in ("west", "east"):
        edge = w if side == "west" else w + ww
        far = ow + oww if side == "west" else ow
        return abs(far - edge) <= gap + 1e-6 and min(s + hh, os_ + ohh) - max(s, os_) > 0.1
    edge = s if side == "south" else s + hh
    far = os_ + ohh if side == "south" else os_
    return abs(far - edge) <= gap + 1e-6 and min(w + ww, ow + oww) - max(w, ow) > 0.1
