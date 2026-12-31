from __future__ import annotations

import re

from bake.shared import words

PLACE_WORDS = {side: (side, side + "ern") for side in ("north", "south", "east", "west")}
DIRECTION_WORDS = {side: (*place, side + "ward", side + "wards") for side, place in PLACE_WORDS.items()}
STANDS = re.compile(r"\bmountains?\s+(?:walls?|ris(?:e|es|ing))\b")
ALL_SIDES = re.compile(r"\b(?:on (?:either|both|all|every) sides?|(?:either|both|all|every) sides? of|all (?:a)?round|on all hands)\b")


def side_sentences(text, side, whole=None, without=None, directions=DIRECTION_WORDS):
    names = directions.get(side, ())
    named = [re.compile(r"\b%s\b" % n) for n in names]
    out = []
    for sent in re.split(r"(?<=[.!?])\s+", (text or "").lower()):
        if (whole is not None and whole.search(sent)) or ALL_SIDES.search(sent):
            out.append(sent)
        elif any(rx.search(sent) for rx in named):
            out.extend(c for c in words.clauses_of(sent) if any(rx.search(c) for rx in named))
    if without is not None:
        out = [" ".join(c for c in words.clauses_of(piece) if not without.search(c)) if without.search(piece) else piece for piece in out]
    return " ".join(piece for piece in out if piece)


def raised_sentences(text, side):
    base = side_sentences(text, side, directions=PLACE_WORDS)
    heading = re.compile(r"\b%swards?\b" % side)
    stands = [c for sent in re.split(r"(?<=[.!?])\s+", (text or "").lower()) if heading.search(sent) for c in words.clauses_of(sent)
              if heading.search(c) and STANDS.search(c) and not words.ELSEWHERE.search(c) and c not in base]
    return " ".join([base] + stands).strip()


def near_sentences(text, side):
    return words.STUFF_WALL.sub("", side_sentences(text, side, without=words.ELSEWHERE))


def without_clauses(text, without):
    """`text`, lower case, without the clauses `without` matches; what stays of a sentence still ends as one."""
    kept = (" ".join(c for c in words.clauses_of(sent) if not without.search(c)) for sent in re.split(r"(?<=[.!?])\s+", (text or "").lower()))
    return " ".join(sent.rstrip(".!?") + "." for sent in kept if sent)
