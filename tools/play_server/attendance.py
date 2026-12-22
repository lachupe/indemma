from __future__ import annotations

import contextlib
import json
import os
import re
import sys
import time

LONGEST_MINUTES = 120
SESSION = "play"
NAME = re.compile(r"^[A-Za-z]{2,20}$")


def folder():
    base = os.environ.get("INDEMMA_PLAY_RUN") or os.path.join(os.environ.get("XDG_RUNTIME_DIR") or os.path.expanduser("~/.cache"), "indemma-play")
    os.makedirs(base, mode=0o700, exist_ok=True)
    return base


def path():
    return os.path.join(folder(), "attended.json")


def read(session=SESSION, now=None):
    try:
        with open(path(), encoding="utf-8") as handle:
            record = json.load(handle)
    except (OSError, ValueError):
        return None
    if record.get("session", SESSION) != session:
        return None
    return record if float(record.get("until", 0)) > (time.time() if now is None else now) else None


def write(character, minutes, allow=(), session=SESSION, now=None):
    record = {"session": session, "character": character, "until": (time.time() if now is None else now) + 60 * minutes, "allow": sorted(allow)}
    handle = os.fdopen(os.open(path(), os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w", encoding="utf-8")
    with handle:
        json.dump(record, handle)
    return record


def clear():
    with contextlib.suppress(FileNotFoundError):
        os.remove(path())


def ask(character, minutes, allow, session=SESSION):
    if not sys.stdin.isatty() or not sys.stdout.isatty():
        return "attend is for the player, typed in their own terminal; an agent or a script cannot attend"
    if not NAME.match(character):
        return "name the character: attend --character=NAME"
    if not 1 <= minutes <= LONGEST_MINUTES:
        return "minutes: 1 to %d" % LONGEST_MINUTES
    print("MUME's rules forbid a character that acts while its player is not directly involved (https://mume.org/rules/robots).")
    print("You stay here and watch while the test plays %s in the session `%s`, for at most %d minutes." % (character, session, minutes))
    if input("Type the character's name to say you are here: ").strip().lower() != character.lower():
        return "not attended"
    write(character, minutes, allow, session)
    return ""
