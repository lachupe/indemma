CLEAR_WAY = 2.6
NATURAL = ("cleft", "ford", "gap")


def natural(edge):
    return edge.get("way_kind") in NATURAL and not (edge.get("door") or edge.get("portal"))


def require_width(edge, width):
    if natural(edge) and not width >= CLEAR_WAY:
        raise ValueError(f"{edge.get('key')}: {edge['way_kind']} width {width} below walk clearance {CLEAR_WAY}")
