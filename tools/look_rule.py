import re

WORDS = re.compile(r"low[\s-]?poly|faceted|kenney|quaternius", re.I)
LIGHT = re.compile(r"\blight\s+$", re.I)
REFUSED_BY = re.compile(r"\b(not|no|never|without|avoid|nor)\b[\w\s,'-]{0,40}$", re.I)
RULE = ("the user's look rule (2026-11-19, 2026-12-21): close to reality, muted and worn, never low-poly, faceted or Kenney/Quaternius-like "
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
