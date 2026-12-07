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
        self.base = dict(answers or {})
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

    def bank(self, w, rid, side, neighbours):
        return str(self.ask("%s|%s|%d|%s" % (BANK, rid, side, ",".join(str(n) for n in neighbours)), ""))

    def land_at(self, w, rid, side, cell):
        return bool(self.ask("%s|%s|%d|%d,%d" % (LAND, rid, side, cell[0], cell[1]), False))

    def sea_at(self, w, rid, side, cell):
        return bool(self.ask("%s|%s|%d|%d,%d" % (SEA, rid, side, cell[0], cell[1]), False))

    def face(self, w, rid, side):
        none = bool(w.layout.raised_face(rid, side))
        return bool(self.ask("%s|%s|%d|%d" % (FACE, rid, side, 1 if none else 0), none))
