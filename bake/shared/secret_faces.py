"""The bake's one reading of whether a way is unfound from one of its faces: the stored answer of Doors.covers() (bake/edges/doors.py), a
secret the face's own room does not describe openly (ADR 0504, FIX.1508)."""


def covered_on(e, face):
    disc = e.get("discovery") or {}
    return bool(disc.get("covered_" + face, disc.get("secret_" + face, disc.get("secret"))))
