from __future__ import annotations


def fault(row):
    """Why a row's `bed_cells` is refused ("" when it has none or it is sound)."""
    if "bed_cells" not in row:
        return ""
    given, cells = row["bed_cells"], row.get("cells")
    if not isinstance(given, list) or not given or any(
            not isinstance(c, list) or len(c) != 2 or any(not isinstance(v, int) or isinstance(v, bool) for v in c) for c in given):
        return "bed_cells is not a list of [x, y] cells"
    if not (isinstance(cells, list) and cells and isinstance(cells[0], list)):
        return "bed_cells needs `cells` as a list of [x, y] cells"
    if any(c not in given for c in cells):
        return "bed_cells leaves out a cell of `cells`"
    return ""
