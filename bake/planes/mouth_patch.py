"""The land of the mouths hidden on their face, kept apart from the baked land (FIX.2069, beside bake/planes/mouth_land.py): the baked land
stays as if there were no way, and what the mouth's laying changes in it is stored in mouth_seats.json `hidden_patch`, {"room:side": {"h",
"c", "r"}}, for the game to write in once the way is known. `h`: height_fine points as found, "j:i=v,v;..." (a run of values from fine
column i of fine row j); `c`: cuts.bin bytes, the same form; `r`: rock.bin texels, "t:u=share/step,...". The values are the found ones,
never differences. bake/planes/mouth_faces.py adds `f` and `fw` (the faces). The footprint and the door's threshold are found as laid;
past them a point a later pass moved is that pass's (finish()). `hidden_laid`, `hidden_raised`, `hidden_stood` and `hidden_canyon` stand beside `laid`, `raised`, `stood` and `canyon`,
so a reader of those sees the open mouths alone; found() and found_doc() are the found state, what the mouths' checks read."""
from __future__ import annotations

import numpy as np

from bake.planes.mouth_held import stored
from bake.shared import land_mask, secret_faces

KEY = "hidden_patch"
PIECES = "mouth_land.hidden"
BY = "land.world"
HIDDEN = secret_faces.HIDDEN
APART = ("laid", "raised", "stood", "canyon")


def put_pieces(store, doc):
    patches = doc.get(KEY) or {}
    with store.tx() as tx:
        for name, patch in sorted(patches.items()):
            tx.put(PIECES, name, patch, BY)
        for old in tx.keys(PIECES):
            if old not in patches:
                tx.remove(PIECES, old, BY)
    return len(patches)


def apart(name):
    return HIDDEN + "_" + name


def texts(mask, values, j0, i0):
    """The points of a window's `mask` with their `values` (a window of whole numbers or half floats; a last axis: channels) as the text
    form, the window at (j0, i0) of the whole grid. Pure."""
    out = []
    for j in np.nonzero(mask.any(axis=1))[0]:
        row = np.concatenate(([False], mask[j], [False])).astype(np.int8)
        for a, b in zip(np.nonzero(np.diff(row) == 1)[0], np.nonzero(np.diff(row) == -1)[0], strict=True):
            got = values[j, a:b]
            words = ["/".join(map(str, v)) for v in got.tolist()] if got.ndim == 2 else \
                ["%.6g" % v for v in got.astype(np.float64)]
            out.append("%d:%d=%s" % (j0 + j, i0 + a, ",".join(words)))
    return ";".join(out)


def points(text):
    """(rows, columns, values) of a patch text; values float64, a row a point where the text has channels. Pure."""
    rows, columns, values = [], [], []
    for run in filter(None, (text or "").split(";")):
        at, words = run.split("=")
        j, i = (int(v) for v in at.split(":"))
        for k, word in enumerate(words.split(",")):
            rows.append(j)
            columns.append(i + k)
            values.append([float(v) for v in word.split("/")] if "/" in word else float(word))
    return np.array(rows, int), np.array(columns, int), np.array(values, np.float64)


def write(grid, text):
    """A patch text written into `grid` (in place): points finished when the patch was made, so they go in as they are."""
    j, i, v = points(text)
    if j.size:
        win = j0, j1, i0, i1 = int(j.min()), int(j.max()) + 1, int(i.min()), int(i.max()) + 1
        patched = grid[j0:j1, i0:i1].copy()
        patched[j - j0, i - i0] = v
        land_mask.lay_window(grid, win, patched)


def reach(win, text):
    """The window `win` (j0, j1, i0, i1) grown to hold every point of the patch `text`. Pure."""
    j, i, _v = points(text)
    if not j.size:
        return win
    return (min(win[0], int(j.min())), max(win[1], int(j.max()) + 1), min(win[2], int(i.min())), max(win[3], int(i.max()) + 1))


def found_land(fine, doc):
    """`fine` with every hidden mouth's heights written in (a copy; `fine` itself where `doc` holds none)."""
    patches = doc.get(KEY) or {}
    if not patches:
        return fine
    out = np.array(fine)
    for name in sorted(patches):
        write(out, patches[name].get("h"))
    return out


def found_doc(doc):
    """mouth_seats.json `doc` with the hidden mouths' land listed beside the open ones' (`laid`, `raised`, `stood`, `canyon`)."""
    out = dict(doc)
    for name in APART:
        if doc.get(apart(name)):
            out[name] = {**(doc.get(name) or {}), **doc[apart(name)]}
    return out


def masked(shape, runs):
    """Bool over the grid of `shape`: the points of footprint runs "j:i_from-i_to ...". Pure."""
    mask = np.zeros(shape, bool)
    for run in (runs or "").split():
        j, span = run.split(":")
        a, b = (int(v) for v in span.split("-"))
        mask[int(j), a:b] = True
    return mask


def after_passes(laid, plain, fine, kept):
    """The patch text `laid` past `kept` (bool over the grid) moved with the land: `plain` the text of the plain heights it was laid
    on, `fine` the land as the last pass left it (finish()'s rule). Pure."""
    j, i, v = points(laid)
    was = stored(points(plain)[2])
    last = stored(fine[j, i])
    past = ~kept[j, i]
    v = np.where(past & (last > was), np.maximum(v, last), v)
    v = np.where(past & (last < was), np.minimum(v, last), v)
    j0, i0 = int(j.min()), int(i.min())
    mask = np.zeros((int(j.max()) - j0 + 1, int(i.max()) - i0 + 1), bool)
    values = np.zeros(mask.shape)
    mask[j - j0, i - i0] = True
    values[j - j0, i - i0] = v
    return texts(mask, stored(values), j0, i0)


def finish(doc, fine, roof=None, held=None):
    """The patches of `doc` (in place) held to the finished land `fine`: what is open keeps its land (the points of `laid`: the open
    mouths, the building fronts, the pieces), a hidden mouth's footprint keeps its own against another's patch, the heights stay under a
    deck (`roof`: mouth_deck.deck_roof()), and a point that already is as found is left out. A hidden mouth is then as an open one: its
    footprint and the doors' thresholds (`held`, bool over the grid) keep the land as laid. Past them, where the passes after the
    laying moved the plain land from `b` (the land it was laid on), the found land is the higher of laid and last where they raised
    it, the lower where they let it down: what a pass raising or lowering to a level gives an open mouth's land (`b` is left out of the
    finished patch). Returns the points dropped."""
    patches = doc.get(KEY) or {}
    if not patches:
        return 0
    open_ = np.zeros(fine.shape, bool)
    for runs in (doc.get("laid") or {}).values():
        open_ |= masked(fine.shape, runs)
    hidden = doc.get(apart("laid")) or {}
    owners = {}
    for name, runs in hidden.items():
        for at in zip(*np.nonzero(masked(fine.shape, runs)), strict=True):
            owners.setdefault(at, set()).add(name)
    dropped = 0
    for name, patch in patches.items():
        if "b" in patch:
            kept = masked(fine.shape, hidden.get(name)) if held is None else masked(fine.shape, hidden.get(name)) | held
            patch["h"] = after_passes(patch["h"], patch.pop("b"), fine, kept)
        for part in ("h", "c"):
            j, i, v = points(patch.get(part))
            if not j.size:
                continue
            keep = ~open_[j, i] & np.array([name in owners.get(at, (name,)) for at in zip(j, i, strict=True)], bool)
            if part == "h":
                if roof is not None:
                    from bake.planes.mouth_deck import under_roof
                    v = under_roof(v, roof[j, i])
                keep &= stored(v) != stored(fine[j, i])
            dropped += int((~keep).sum())
            if not keep.any():
                patch.pop(part)
                continue
            j0, i0 = int(j.min()), int(i.min())
            shape = (int(j.max()) - j0 + 1, int(i.max()) - i0 + 1)
            mask, values = np.zeros(shape, bool), np.zeros(shape, np.float64 if part == "h" else np.uint8)
            mask[j[keep] - j0, i[keep] - i0] = True
            values[j[keep] - j0, i[keep] - i0] = v[keep]
            patch[part] = texts(mask, stored(values) if part == "h" else values, j0, i0)
    doc[KEY] = {name: patch for name, patch in patches.items() if patch}
    return dropped


class Window:
    """One hidden mouth's window laid on the grids and taken out again: kept() before, patch() after, which leaves the grids as before."""

    def __init__(self, win, fine, cuts, rock):
        j0, j1, i0, i1 = self.win = win
        self.fine, self.cuts, self.rock = fine, cuts, rock
        t0, t1, u0, u1 = (j0 + 3) // 4, j1 // 4, (i0 + 3) // 4, i1 // 4
        self.tex = (slice(t0, max(t1, t0)), slice(u0, max(u1, u0)))
        self.land = fine[j0:j1, i0:i1].copy()
        self.bits = None if cuts is None else cuts[j0:j1, i0:i1].copy()
        self.stone = None if rock is None else rock[self.tex].copy()

    def patch(self, footprint=""):
        """`footprint`: runs whose points `h` holds though the laying left them; `b`: the plain heights of `h`'s points."""
        j0, j1, i0, i1 = self.win
        sub = self.fine[j0:j1, i0:i1]
        found, out = stored(sub).copy(), {}
        moved = (found != stored(self.land)) | masked(self.fine.shape, footprint)[j0:j1, i0:i1]
        if moved.any():
            out["h"] = texts(moved, found, j0, i0)
            out["b"] = texts(moved, stored(self.land), j0, i0)
        if self.cuts is not None:
            bits = self.cuts[j0:j1, i0:i1]
            changed = bits != self.bits
            if changed.any():
                out["c"] = texts(changed, bits.copy(), j0, i0)
            bits[...] = self.bits
        if self.rock is not None:
            stone = self.rock[self.tex]
            changed = (stone != self.stone).any(axis=2)
            if changed.any():
                out["r"] = texts(changed, stone.copy(), self.tex[0].start, self.tex[1].start)
            stone[...] = self.stone
        land_mask.lay_window(self.fine, self.win, self.land)
        return out
