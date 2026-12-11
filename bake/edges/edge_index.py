import collections


def edges_by_room(table):
    """{room: [index into table["edges"]]} of every edge's faces: edges_of_rows()'s index, built once for many frames."""
    out = collections.defaultdict(list)
    for i, e in enumerate(table.get("edges") or ()):
        for f in ("a", "b"):
            if e.get(f) is not None:
                out[e[f]].append(i)
    return out


def edges_of_rows(table, index, rows):
    """The table's edges of `rows` in the table's order (frame_rooms()'s `mine`), from edges_by_room()'s `index`."""
    return [table["edges"][i] for i in sorted({i for rid in rows for i in index.get(rid, ())})]
