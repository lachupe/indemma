from __future__ import annotations

import re

DIRECTION_WORDS = {"north": ("north", "northern"), "south": ("south", "southern"), "east": ("east", "eastern"), "west": ("west", "western")}
ALL_SIDES = re.compile(r"\b(?:on (?:either|both|all|every) sides?|(?:either|both|all|every) sides? of|all (?:a)?round|on all hands)\b")
CLAUSE_SPLIT = re.compile(r";|,\s*(?:and|but|while)\b|\swhile\s")


def side_sentences(text, side, whole=None):
    """The words of `text` (lower case) about compass side `side`: of each sentence that names it, only the clauses that do, so that "A sturdy
    wooden fence stands to the south, while dense thorny bushes grow in abundance to the north" (Grazing Land 110579) gives its south the fence
    and not the thorns; a sentence `whole` (a compiled pattern) matches is kept whole, and so is one about every side at once (ALL_SIDES: "huge
    cliff walls on either side of you", Nan Duin 297)."""
    names = DIRECTION_WORDS.get(side, ())
    named = [re.compile(r"\b%s\b" % n) for n in names]
    out = []
    for sent in re.split(r"(?<=[.!?])\s+", (text or "").lower()):
        if (whole is not None and whole.search(sent)) or ALL_SIDES.search(sent):
            out.append(sent)
        elif any(rx.search(sent) for rx in named):
            out.extend(c.strip() for c in CLAUSE_SPLIT.split(sent) if any(rx.search(c) for rx in named))
    return " ".join(out)
