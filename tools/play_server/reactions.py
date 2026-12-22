from __future__ import annotations

import json
import re
import time

SHAPE = re.compile(r"^([a-z0-9-]{1,40})\s+(?:from=([a-z]+)\s+)?/(.+)/\s+do\s+(.+)$")
LIVE = ("note", "state", "look", "engine", "log", "shot", "hold")
EVERY_S, MOST = 1.0, 50


class Reactions:
    def __init__(self, live, clock=time.monotonic):
        self.live, self.clock, self.rules = live, clock, {}

    def add(self, words):
        found = SHAPE.match(words)
        if not found:
            return "react NAME [from=mume|core|client] /PATTERN/ do COMMAND"
        name, who, pattern, command = found.groups()
        word = command.split()[0]
        if self.live and word not in LIVE:
            return ("on the real MUME a reaction only watches (%s): a character that answers by itself is a robot, which MUME forbids"
                    % ", ".join(LIVE))
        if word in ("react", "unreact", "stop"):
            return "a reaction cannot %s" % word
        try:
            self.rules[name] = {"from": who or "mume", "pattern": re.compile(pattern, re.IGNORECASE), "do": command, "at": -EVERY_S, "times": 0}
        except re.error as error:
            return "not a pattern: %s" % error
        return ""

    def remove(self, name):
        return "" if self.rules.pop(name, None) else "no reaction named %s" % name

    def due(self, entry):
        found = []
        for name, rule in self.rules.items():
            if entry["from"] != rule["from"] or rule["times"] >= MOST or self.clock() - rule["at"] < EVERY_S:
                continue
            if rule["pattern"].search(entry["text"] if "text" in entry else json.dumps(entry, ensure_ascii=False)):
                rule["at"] = self.clock()
                rule["times"] += 1
                found.append((name, rule["do"]))
        return found

    def told(self):
        return {name: {"from": r["from"], "pattern": r["pattern"].pattern, "do": r["do"], "times": r["times"]} for name, r in self.rules.items()}
