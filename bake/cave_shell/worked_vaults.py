"""The roof cut over a room of worked stone (worked.py): a barrel over a passage, over a chamber two of them that cross, the lower one's face standing.

VAULTS are the heights a wall ends at (its spring) and the roof's crown stands at where nothing else is told, CURVE the roof's line between them. A told
height is the crown; a room above, or a low roof told, brings the spring down before the crown. mesh.heights() takes over() into the one ceiling
that the walls close to and all that hangs or lies there reads."""
from __future__ import annotations

from typing import NamedTuple

import numpy as np

CURVE = ((0.0, 0.0), (0.10, 0.38), (0.29, 0.73), (0.62, 0.94), (1.0, 1.0))
VAULTS = {"chamber": (4.30, 5.60), "passage": (3.50, 4.20)}
SPRING_LEAST = {"chamber": 3.40, "passage": 3.00}
HEAD_OVER = 0.12
HEAD_BACK = 0.60


def curve(share):
    """What share of its rise a roof has made at `share` of the way from its wall to its middle."""
    return np.interp(share, *np.array(CURVE).T)


def kind(room):
    return "chamber" if room.chamber or room.small else "passage"


def sprung(kind, crown, cap=np.inf):
    """(where the walls end, the crown) over the floor of a roof of `kind` told to be `crown` high, None where nothing is told, under `cap`."""
    spring, top = VAULTS[kind]
    rise = top - spring
    crown = min(top if crown is None else crown, cap)
    return min(max(crown - rise, min(spring, SPRING_LEAST[kind])), crown), crown


class Vault(NamedTuple):
    """One room's: its middle, half its clear width and depth, which of the two its barrels span, its walls' height and its crown's over the floor."""
    x: float
    y: float
    across: float
    deep: float
    spans: tuple
    spring: float
    crown: float
    ring: bool

    def shares(self, x, y):
        x, y = np.abs(x - self.x), np.abs(y - self.y)
        if self.ring:
            return [1.0 - np.hypot(x, y) / self.across]
        return [1.0 - off / half for off, half, spanned in ((x, self.across, self.spans[0]), (y, self.deep, self.spans[1])) if spanned]

    def rise(self, x, y):
        """Units the roof stands over its walls' heads at plan points."""
        return (self.crown - self.spring) * np.minimum.reduce([curve(np.clip(share, 0.0, 1.0)) for share in self.shares(x, y)])


def spans(room, steps):
    """Which of a room's two widths (east to west, north to south) its barrels span: a chamber's both, a passage's the one across the way
    through it (`steps` the sides its level ways leave by), across its length where they turn or there are none."""
    if kind(room) == "chamber":
        return True, True
    along = {0 if step[0] else 1 for step in steps}
    if len(along) != 1:
        along = {0} if room.half[0] > room.half[1] else {1} if room.half[1] > room.half[0] else set()
    return (True, True) if not along else (along == {1}, along == {0})


class Reserve(NamedTuple):
    """The roof kept up over a way through a room's side: its plan box from the room's middle through the wall, its axis along the wall, and how high."""
    box: tuple
    axis: int
    height: float

    def over(self, x, y, spring):
        """Units over the floor the roof stands at least: `height` over the opening, down to the wall's own head HEAD_BACK past its jambs."""
        x0, y0, x1, y1 = self.box
        along, lo, hi = (y, y0, y1) if self.axis else (x, x0, x1)
        through, near, far = (x, x0, x1) if self.axis else (y, y0, y1)
        past = np.maximum(np.maximum(lo - along, along - hi), 0.0)
        return np.where((through > near) & (through < far) & (past < HEAD_BACK), self.height + (spring - self.height) * past / HEAD_BACK, 0.0)


class Roofs:
    """The roofs of the storey's rooms, `vaults` {its place among the members: Vault} and `reserves` {the same: [Reserve]}; `tall` every room's height."""

    def __init__(self, tall, vaults, reserves):
        self.tall, self.vaults, self.reserves = np.array(tall, float), vaults, reserves

    def height(self, i, x, y):
        """How high over its floor room `i`'s roof stands at plan points."""
        vault = self.vaults.get(i)
        if vault is None:
            return np.full(np.shape(x), self.tall[i])
        out = vault.spring + vault.rise(x, y)
        for reserve in self.reserves.get(i, ()):
            out = np.maximum(out, reserve.over(x, y, vault.spring))
        return out

    def heights(self, room, x, y):
        out = np.zeros(np.shape(x))
        for i in np.unique(room).tolist():
            mine = room == i
            out[mine] = self.height(i, x[mine], y[mine])
        return out
