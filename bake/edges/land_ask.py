from __future__ import annotations

from contextlib import contextmanager

BANK = "bank"
LAND = "land"
SEA = "sea"
FACE = "face"
BANKS = ("", "cut", "bar")


def answers_of(question):
    if question.startswith(BANK + "|"):
        return list(BANKS)
    if question.startswith(FACE + "|"):
        return [True, False] if question.endswith("|1") else [False, True]
    return [False, True]


def no_land(question):
    return answers_of(question)[0]


class Asked:
    def __init__(self, answers=None):
        self.base = answers.copy() if isinstance(answers, dict) else dict(answers or {})
        self.supposed = self.base
        self.stack = []

    def begin(self):
        self.stack.append(set())

    def end(self):
        asked = self.stack.pop()
        if self.stack:
            self.stack[-1].update(asked)
        return sorted(asked)

    @contextmanager
    def supposing(self, answers):
        before = self.supposed
        self.supposed = dict(answers)
        try:
            yield self
        finally:
            self.supposed = before

    @contextmanager
    def alone(self):
        stack, supposed = self.stack, self.supposed
        self.stack, self.supposed = [], self.base
        try:
            yield self
        finally:
            self.stack, self.supposed = stack, supposed

    def ask(self, question, otherwise):
        if self.stack:
            self.stack[-1].add(question)
        return self.supposed.get(question, otherwise)

    def has_elevation(self, w):
        return w.layout.has_elevation

    def bank(self, w, rid, side):
        return str(self.ask("%s|%s|%d" % (BANK, rid, side), ""))

    def land_at(self, w, rid, side, cell):
        return bool(self.ask("%s|%s|%d|%d,%d" % (LAND, rid, side, cell[0], cell[1]), False))

    def sea_at(self, w, rid, side, cell):
        return bool(self.ask("%s|%s|%d|%d,%d" % (SEA, rid, side, cell[0], cell[1]), False))

    def face(self, w, rid, side):
        if w.layout.never_raised(rid):
            return False
        none = bool(w.layout.raised_face(rid, side))
        return bool(self.ask("%s|%s|%d|%d" % (FACE, rid, side, 1 if none else 0), none))


class Live(Asked):
    """The land's answers read from the live layout state as the layout lays it out on its land (LandRead.side_bank, cell_land,
    cell_sea; the face from the world's layout): the vertical seat's way rules, where Godot's WayRules read the land live. No land
    answers as no_land does."""

    def __init__(self, layout):
        Asked.__init__(self)
        self.layout = layout

    def bank(self, w, rid, side):
        from bake.layout_py import land_read
        return str(self.ask("%s|%s|%d" % (BANK, rid, side), land_read.side_bank(self.layout, rid, side)))

    def land_at(self, w, rid, side, cell):
        from bake.layout_py import land_read
        return bool(self.ask("%s|%s|%d|%d,%d" % (LAND, rid, side, cell[0], cell[1]), land_read.cell_land(self.layout, cell)))

    def sea_at(self, w, rid, side, cell):
        from bake.layout_py import land_read
        return bool(self.ask("%s|%s|%d|%d,%d" % (SEA, rid, side, cell[0], cell[1]), land_read.cell_sea(self.layout, cell)))
