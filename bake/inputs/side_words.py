from __future__ import annotations

import re

DIRECTION_WORDS = {"north": ("north", "northern"), "south": ("south", "southern"), "east": ("east", "eastern"), "west": ("west", "western")}
ALL_SIDES = re.compile(r"\b(?:on (?:either|both|all|every) sides?|(?:either|both|all|every) sides? of|all (?:a)?round|on all hands)\b")
CLAUSE_SPLIT = re.compile(r";|,\s*(?:and|but|while)\b|\swhile\s")


def side_sentences(text, side, whole=None):
    names = DIRECTION_WORDS.get(side, ())
    named = [re.compile(r"\b%s\b" % n) for n in names]
    out = []
    for sent in re.split(r"(?<=[.!?])\s+", (text or "").lower()):
        if (whole is not None and whole.search(sent)) or ALL_SIDES.search(sent):
            out.append(sent)
        elif any(rx.search(sent) for rx in named):
            out.extend(c.strip() for c in CLAUSE_SPLIT.split(sent) if any(rx.search(c) for rx in named))
    return " ".join(out)
