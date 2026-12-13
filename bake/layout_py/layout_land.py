from __future__ import annotations

from bake.layout_py.map_layout import put


def clear_elevation(layout):
    land = layout.land
    for name in ("elevation", "elevation_records", "border_ways", "ledge_rooms"):
        land.props[name].clear()
    layout.elevation_groups.clear()
    put(layout, "elevation_counts", {})
    put(layout, "elevation_version", layout.elevation_version + 1)
