"""One way to match plain words for every search over our assets (tools/assets.py find, made, used and request, tools/asset_find.py):
a word stands whole in the text, in the singular or the plural, whichever of the two was asked. `cat` finds a cat and cats, never
a location; `wolves` finds a wolf."""
from __future__ import annotations

import functools
import re

IRREGULAR = {"men": "man", "women": "woman", "children": "child", "mice": "mouse", "geese": "goose", "feet": "foot", "teeth": "tooth", "oxen": "ox"}
PLURAL = {one: many for many, one in IRREGULAR.items()}


def spoken(text: str) -> str:
    """The text as words: file names, ids and paths taken apart (Fish_Tripo.glb is fish tripo glb), lower case."""
    return re.sub(r"[_/.:-]+", " ", re.sub(r"(?<=[a-z])(?=[A-Z0-9])", " ", str(text))).lower()


def singulars(word: str) -> list[str]:
    """What a word may be the plural of, itself first."""
    out = [word]
    for many, one in IRREGULAR.items():
        if word == many or (word.endswith(many) and many in ("men", "women", "children")):
            out.append(word[:-len(many)] + one)
    if len(word) > 3 and word.endswith("s") and not word.endswith("ss"):
        out.append(word[:-1])
        if word.endswith("ves"):
            out += [word[:-3] + "f", word[:-3] + "fe"]
        elif word.endswith("ies"):
            out.append(word[:-3] + "y")
        elif word.endswith(("ses", "xes", "zes", "ches", "shes", "oes")):
            out.append(word[:-2])
    return out


def plurals(word: str) -> list[str]:
    out = [word + "s", word + "es"]
    if word.endswith("y"):
        out.append(word[:-1] + "ies")
    if word.endswith("f"):
        out.append(word[:-1] + "ves")
    if word.endswith("fe"):
        out.append(word[:-2] + "ves")
    out += [word[:-len(one)] + many for one, many in PLURAL.items() if word == one or (word.endswith(one) and one in ("man", "woman", "child"))]
    return out


@functools.lru_cache(maxsize=4096)
def pattern(word: str) -> re.Pattern[str]:
    """The word, or a phrase whose last word may be singular or plural, standing whole."""
    said = spoken(word).split() or [""]
    forms = {form for one in singulars(said[-1]) for form in (one, *plurals(one))}
    first = "".join(re.escape(w) + " +" for w in said[:-1])
    return re.compile(r"(?<!\w)%s(?:%s)(?!\w)" % (first, "|".join(sorted(map(re.escape, forms), key=len, reverse=True))))


def says(text: str, words) -> bool:
    """Whether every one of the words stands in the text."""
    clean = spoken(text)
    return all(pattern(w).search(clean) for w in words)
