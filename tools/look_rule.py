"""The house look in every prompt that leaves the tools (FIX.685): the user, 2026-11-19, "stylised, detailed, hand-painted, never
low-poly, faceted or Kenney-like". About ten picture batches of 11-07 to 11-23 asked for "hand-painted low-poly game art ... like a
Kenney or Quaternius kit piece"; a session copying one of their preambles would buy the wrong look. So the senders refuse it here:
tools/meshy/meshy.py call(), tools/tripo/tripo.py call() and tools/images/bulk_images.py (the ChatGPT batch file).

A word is allowed only as a refusal ("not low-poly", "no faceting", "never Kenney") or in a negative prompt (a key with
"negative" in its name), which is how the house preamble (tools/meshy/family.json) says it. One exception by the user's word
(2026-11-21, "we need special very light lowpoly images for light versions"): the light versions of models (the far and laptop
stand-ins, `light:*` things) ask for a "very light low-poly version"; "low-poly" right after "light" is allowed. Kenney and
Quaternius never are."""
import re

WORDS = re.compile(r"low[\s-]?poly|faceted|kenney|quaternius", re.I)
LIGHT = re.compile(r"\blight\s+$", re.I)          # "a very light low-poly version": the light set only (2026-11-21)
REFUSED_BY = re.compile(r"\b(not|no|never|without|avoid|nor)\b[\w\s,'-]{0,40}$", re.I)
RULE = ("the user's look rule (2026-11-19): stylised, detailed, hand-painted, never low-poly, faceted or Kenney/Quaternius-like "
        "(docs/current/model-process.md)")


def faults(text):
    """The asking uses of a banned look word in `text`: each match not inside a refusal (\"not ...\") in the same clause."""
    found = []
    for match in WORDS.finditer(text or ""):
        clause = re.split(r"[.;:!?]", text[:match.start()])[-1]
        light_version = LIGHT.search(clause) and not match.group(0).lower().startswith(("kenney", "quaternius"))
        if not REFUSED_BY.search(clause) and not light_version:
            found.append(text[max(0, match.start() - 30):match.end() + 10].strip())
    return found


def check_body(body, where):
    """SystemExit naming the rule when a request body's prompt text asks for a banned look; prompt-like keys only (a field
    such as Tripo's smart_low_poly switch is a setting, not a look asked for), never the negative prompt."""
    if not isinstance(body, dict):
        return
    for key, value in body.items():
        if isinstance(value, str) and "prompt" in key.lower() and "negative" not in key.lower():
            check_text(value, "%s %s" % (where, key))


def check_text(text, where):
    bad = faults(text)
    if bad:
        raise SystemExit("%s: refused: the prompt asks for %s (\"%s\"); %s" % (where, ", ".join(sorted({WORDS.search(b).group(0).lower() for b in bad})), bad[0], RULE))
