from __future__ import annotations

from bake.shared import keyed_table


def versions():
    found = {}
    for rel in keyed_table.RECORDERS:
        path = keyed_table.path_of(rel)
        found[rel] = (keyed_table._stamp(path), keyed_table._held(path))
    return found


def moved(begun):
    return any(keyed_table._stamp(keyed_table.path_of(rel)) != stamp for rel, (stamp, _held) in begun.items())


def hand(names, begun):
    for name in names:
        rel, selector = keyed_table.parted(name)
        held = begun[rel][1]
        held.read(keyed_table.NAMES if held.state else selector)
