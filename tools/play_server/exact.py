from __future__ import annotations

import base64
import json
import os
import re
import time

FROM_MUME, TO_MUME = "mume", "sent"
PLACEHOLDERS = re.compile(rb"<account>|<pass phrase>")
SECRET_MOST = 64
UNSEEN_MOST = 200


class Exact:
    def __init__(self, path):
        self.handle = os.fdopen(os.open(path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w", encoding="utf-8")
        self.path, self.passed = path, {}

    def connected(self):
        self.passed = {}

    def add(self, way, data, shown=None):
        if not data:
            return
        entry = {"from": way, "at": self.passed.get(way, 0), "t": round(time.time(), 3), "bytes": base64.b64encode(data if shown is None else shown).decode("ascii")}
        if shown is not None and shown != data:
            entry |= {"masked": True, "size": len(data)}
        self.passed[way] = entry["at"] + len(data)
        self.keep(entry)

    def keep(self, entry):
        if self.handle is None:
            return
        self.handle.write(json.dumps(entry, ensure_ascii=False) + "\n")
        self.handle.flush()

    def close(self):
        if self.handle is not None:
            self.handle.close()
            self.handle = None


def read(path, way):
    pieces, end = [], 0
    with open(path, encoding="utf-8") as handle:
        for line in handle:
            entry = json.loads(line)
            if entry["from"] != way:
                continue
            at, data = int(entry["at"]), base64.b64decode(entry["bytes"])
            size = int(entry.get("size", len(data)))
            if at < end:
                pieces = []
            pieces.append((at, size, data, bool(entry.get("masked"))))
            end = at + size
    return pieces


def laid_out(pieces):
    known, hidden, end = bytearray(), bytearray(), 0
    for at, size, data, masked in pieces:
        if at > end:
            break
        known += bytes(size) if masked else data
        hidden += (b"\x01" if masked else b"\x00") * size
        end = at + size
    return known, hidden, end


def fits(shown, true):
    pattern = (b".{1,%d}" % SECRET_MOST).join(re.escape(part) for part in PLACEHOLDERS.split(shown))
    return re.fullmatch(pattern, true, re.DOTALL) is not None


def compare(ours, games):
    told, wrong = {}, ""
    for way in (FROM_MUME, TO_MUME):
        our_pieces, game_pieces = read(ours, way), read(games, way)
        (one, hidden, end), (other, also_hidden, reached) = laid_out(our_pieces), laid_out(game_pieces)
        same, unseen = min(end, reached), 0
        differs = next((at for at in range(same) if one[at] != other[at] and not hidden[at] and not also_hidden[at]), None)
        for at, size, data, masked in game_pieces:
            if not masked or at + size > same:
                continue
            if any(hidden[at:at + size]):
                unseen += size
            elif differs is None and not fits(data, bytes(one[at:at + size])):
                differs = at
        unseen += sum(1 for at in range(same) if hidden[at] and not also_hidden[at])
        told[way] = {"bytes": end, "game": reached, "masked": sum(also_hidden[:same]), "not_compared": unseen}
        if differs is not None:
            wrong = wrong or "%s differs at byte %d: %r here, %r in the game" % (way, differs, bytes(one[differs:differs + 20]), bytes(other[differs:differs + 20]))
        elif end != reached:
            wrong = wrong or "%s: %d bytes here, %d in the game" % (way, end, reached)
        elif not end:
            wrong = wrong or "%s: nothing passed yet" % way
        elif unseen > UNSEEN_MOST:
            wrong = wrong or "%s: %d bytes were masked on both sides, too many to call it the same" % (way, unseen)
    return told, wrong
