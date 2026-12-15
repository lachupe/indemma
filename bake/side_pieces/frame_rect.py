def rect_of(row):
    """A room row's rectangle on side_compose's lattice [west, south, east, north] (a cell c of the layout spans [c - 0.5, c + 0.5); the
    lattice corner of cell c is c's south-west)."""
    w, s = float(row[0]) + 0.5, float(row[1]) + 0.5
    return (w, s, w + float(row[2]), s + float(row[3]))
