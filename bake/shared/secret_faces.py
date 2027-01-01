"""The bake's one reading of whether a way is unfound from one of its faces: the stored answer of Doors.covers() (bake/edges/doors.py), a
secret the face's own room does not describe openly (ADR 0504, FIX.1508)."""


HIDDEN = "hidden"


def hidden_ways(doc):
    """The keys "room:side" of mouth_seats.json `doc` that are unfound: the hidden mouths (`hidden`) and the ways `drawn` marks hidden."""
    drawn = doc.get("drawn") or {}
    return set(doc.get(HIDDEN) or ()) | {key for key, row in drawn.items() if row.get(HIDDEN)}


def shown(doc, name):
    """mouth_seats.json `doc`'s table `name` less the unfound ways: what a pass of the bake may read of a way's seat or drawing."""
    hidden = hidden_ways(doc)
    return {key: row for key, row in (doc.get(name) or {}).items() if key not in hidden}


def covered_on(e, face):
    disc = e.get("discovery") or {}
    return bool(disc.get("covered_" + face, disc.get("secret_" + face, disc.get("secret"))))
