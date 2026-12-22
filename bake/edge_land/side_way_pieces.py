from __future__ import annotations

KIND = "side_way"
BY = "edge_land"
EDGE_ROW = "side_row"
PROSE = ("by", "disagree")


def row_of(row):
    return {name: value for name, value in row.items() if name not in PROSE}


def put(tx, rows):
    from bake.shared import step_pieces
    return step_pieces.put_sections(tx, KIND, rows, BY)
