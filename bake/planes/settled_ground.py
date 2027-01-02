"""The ground cells a settlement's model stands on alone (FIX.2520): the cells on the land of a camp, village or town entered from its front
(SETTLED_ICONS, the models the game drapes over the land), less every cell a room's rect takes. Their land stays as it was laid, and a wall a
neighbouring room's words state beside one stands in that room's own cell, as beside a deck up a tree (bake/land/aloft_deck.py)."""
import math

from bake.layout_py.settled_icons import SETTLED_ICONS


def cells(entrances, specs):
    """The cells (x, y), the cell c spanning [c - 0.5, c + 0.5)."""
    own = {(int(cell[0]), int(cell[1])) for row in entrances or () if row["main"] and row["display"] == "portal" and row["icon"] in SETTLED_ICONS
           for cell in row["cells"] if len(cell) < 3 or not cell[2]}
    if not own:
        return own
    taken = set()
    for spec in specs:
        west, south, wide, deep = (float(value) for value in spec["rect"][:4])
        taken.update((x, y) for x in range(math.floor(west + 0.5), math.ceil(west + wide + 0.5))
                     for y in range(math.floor(south + 0.5), math.ceil(south + deep + 0.5)))
    return own - taken
