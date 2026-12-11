#!/usr/bin/env python3
"""Seeds MMapper's default rules for the prioritised Log (spec section 37.4, TODO 9.7b).

Writes <mmapper>/src/resources/log/rules.json from three sources:

1. section 37's priority table, as tag rules (comm.tell 10, narrate 8, say 6, room 0, ...);
   plus a short list of MUME's plain acknowledgements ("Ok.") at 0;
2. storage/logs-survey/situation-rules.json: the situation rules, priority kept, their states
   mapped to `when` (grouped, in_fight -> inFight, race:x, outdoors, not_no_sundeath ->
   outdoors, hp>=bad -> hpBelow 0.5); a state MMapper does not know stays as an unknown `when`
   key, so MMapper loads the rule inactive. Their `pattern` is a regex. The six "modifier" rules
   (pseudo patterns such as "category:damage") are skipped, and so are the rules about speech
   (tell, gtell, say, emote, narrate, yell, song): the table's comm tags rank those lines higher,
   and a regex rule would win over a tag rule within the defaults; so is `enemy_arrive` (any
   "has arrived from" at 2), which would keep every mob's arrival in the Log (the user,
   2026-10-11: "mobs coming and going shouldn't be displayed in important logs");
3. the triage in storage/logs-survey/review/page/data.json: "hide" rows (and the duplicate or
   specific rows whose ref is a hide row) at priority 0, "must" rows at 3 (route screen where
   the triage said screen), as templates. Templates that look like prompt fragments, wrapped
   continuations or client markup are dropped.

Every text rule but the acknowledgements gets notTags so that it never demotes speech, the
prompt or the pager; the situation regexes also stay off room displays and quiet replies.

Stdlib only. Prints a short report. Run:
    python3 tools/research/log_rules_seed.py [--mmapper DIR] [--survey DIR]
"""

import argparse
import json
import os
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent.parent))
from bake.shared import paths as store_paths  # noqa: E402

VERSION = 1

# Section 37.1's tags, as MMapper's LineTags.h spells them (with backstab and self, which
# MMapper's fight reader also gives).
KNOWN_TAGS = {
    "prompt", "pager", "quiet", "room", "room.desc", "combat", "combat.blow", "combat.flee",
    "combat.refused", "combat.bash", "combat.backstab", "combat.condition", "combat.death",
    "combat.cast", "combat.self", "combat.affect", "combat.rescue", "combat.assist",
    "combat.hit", "combat.parry", "combat.dodge", "combat.miss", "login", "account",
    "container", "door", "refused", "items", "item", "stat", "score", "info", "followers",
    "shop", "guild", "inn", "trophies", "comm", "comm.tell", "comm.gtell", "comm.narrate",
    "comm.yell", "comm.shout", "comm.say", "comm.song", "comm.pray", "comm.emote",
    "comm.social", "move", "magic", "achievement", "weather", "text",
}

RULE_FIELDS = {"id", "text", "regex", "tags", "notTags", "when", "priority", "route",
               "created", "note", "source"}
WHEN_KNOWN = {"inFight", "grouped", "outdoors", "race", "hpBelow", "hpDrop", "who"}

# Section 37's table.
TAG_RULES = [
    ("comm.tell", 10, "log"),
    ("comm.gtell", 10, "screen"),
    ("comm.narrate", 8, "log"),
    ("comm.yell", 8, "log"),
    ("comm.shout", 8, "log"),
    ("comm.say", 6, "log"),
    ("comm.song", 6, "log"),
    ("comm.emote", 6, "log"),
    ("comm.social", 1, "log"),
    ("comm.pray", 1, "log"),
    ("door", 4, "log"),
    ("followers", 4, "log"),
    ("refused", 4, "log"),
] + [(tag, 0, "log") for tag in (
    "prompt", "pager", "quiet", "room", "room.desc", "combat.blow", "combat.hit",
    "combat.miss", "combat.parry", "combat.dodge", "shop", "guild", "inn", "stat", "score",
    "info", "items", "trophies", "login", "account", "container",
    # Coming and going, and other creatures fleeing: not for the Log (the user, 2026-10-11).
    # The player's own flee stays at 4 (d.tag.combat.you), a groupmate's moves at 2 below.
    "move", "combat.flee",
    # Every other combat line (blows, kills, death cries, an enemy's condition, assists) and the
    # equipment and inventory chatter (wear, hold, light, get, drop, "already holding too much")
    # are not for the Log either (the user, 2026-10-11); the who rules below raise what happens
    # to the player or the group, and "gives you" keeps the situation rule gift_received.
    "combat", "item")]

# Tags raised for the player ("you") or a groupmate ("group") over the tag rules at 0. A
# groupmate's coming, going and fleeing stays at the unknown line's 2.
WHO_RULES = [
    ("combat.flee", "you", 4),
    ("combat.bash", "you", 4),
    ("combat.backstab", "you", 4),
    ("combat.condition", "you", 4),
    ("combat.rescue", "you", 4),
    ("combat.death", "group", 4),
    ("combat.condition", "group", 4),
    ("combat.flee", "group", 2),
    ("move", "group", 2),
    # Someone else's equipment or inventory, read with examine, look or a peek: the reply the
    # player asked for, ranked with its condition and description lines (unknown, 2). The
    # player's own listings stay at d.tag.items's 0: the inventory window shows them (FIX.189).
    ("items", "other", 2, "FIX.189, 2026-10-15"),
    ("items", "group", 2, "FIX.189, 2026-10-15"),
]

# MUME's plain acknowledgements of the player's own successful command: nothing to read in the
# Log. Failures ("Huh?!", "They aren't here.") are left at 2: the player wants to see those.
PLAIN_REPLIES = [
    "Ok.",
    "You stand up.",
    "You sit down.",
    "You go to sleep.",
    "You wake, and sit up.",
    "You begin to search...",
    "You stop searching.",
    "You stop scouting.",
    # Routine notices after a kill and at practice (the user, 2026-10-11: combat chatter reached
    # the Log).
    "You receive your share of experience.",
    "Yes! You're beginning to get the idea.",
]

# Situation rules that would keep every mob's arrival or departure in the Log.
MOVE_RULES = {"enemy_arrive"}

# Situation rules about routine fighting (the player's and the mobs' ordinary blows, parries and
# dodges, kills and death cries, an enemy dying or fleeing, the share of experience): a regex rule
# wins over the tag rules, so these kept blow-by-blow combat in the Log (the user, 2026-10-11:
# "Combat is also not filtered out of the logs"). The combat tags rank those lines instead; what
# is dangerous to the player stays with its own rules (hit_shatter, pain_overwhelming, bleed_you,
# near_death_you, death_you, bashed_you, flee_*, the sun, drowning, ...).
COMBAT_RULES = {"hit_on_you", "parry_dodge", "your_hit_tickle", "kill_confirm",
                "enemy_nearly_dead", "death_group", "flee_enemy", "xp"}

SPEECH_CATEGORIES = {"tell", "gtell", "say", "emote", "narrate", "yell", "song"}
STATE_WHEN = {
    "grouped": ("grouped", True),
    "in_fight": ("inFight", True),
    "outdoors": ("outdoors", True),
    "not_no_sundeath": ("outdoors", True),
    "hp>=bad": ("hpBelow", 0.5),
}

TRIAGE_NOT_TAGS = ["comm", "prompt", "pager"]
SITUATION_NOT_TAGS = ["comm", "room", "prompt", "pager", "quiet"]


def template_regex(text):
    """The anchored expression MMapper compiles a template to (LogRules.cpp), or None."""
    text = text.strip()
    if not text:
        return None
    out = ["^"]
    i = 0
    literal = []

    def flush():
        if literal:
            out.append(re.escape("".join(literal)))
            literal.clear()

    while i < len(text):
        c = text[i]
        if c == "\\":
            literal.append(text[i + 1] if i + 1 < len(text) else c)
            i += 2
            continue
        if c == "<" and i + 2 < len(text) and text[i + 2] == ">" and text[i + 1] in "NOQ#":
            flush()
            out.append({"N": "(.+?)", "O": "(.+?)", "Q": "([^']*)",
                        "#": r"(-?\d+(?:[.,]\d+)*)"}[text[i + 1]])
            i += 3
            continue
        if c == "*":
            flush()
            out.append(".*")
            i += 1
            continue
        if c.isspace():
            flush()
            while i < len(text) and text[i].isspace():
                i += 1
            out.append(r"\s+")
            continue
        literal.append(c)
        i += 1
    flush()
    out.append("$")
    return "".join(out)


PLACEHOLDER = re.compile(r"<[NOQ#]>")
ODD = re.compile(r"[\\|\[\]{}~=^@$%&<>#\t]|//|\d+;\d+m")
PROMPT_WORDS = re.compile(r"\b(HP|Mana|Mv|Moves|XP|TP):", re.IGNORECASE)


def triage_template(raw):
    """The triage's template as a rule template, or (None, why) when it is dropped."""
    t = raw.strip()
    if not t:
        return None, "empty"
    if ODD.search(PLACEHOLDER.sub("N", t)) or "<#>m" in t:
        return None, "markup"
    if PROMPT_WORDS.search(t):
        return None, "prompt"
    first = PLACEHOLDER.sub("N", t)[0]
    if first.islower() or first in "(.,;:!?-":
        return None, "fragment"
    letters = sum(ch.isalpha() for ch in PLACEHOLDER.sub("", t))
    if letters < 6:
        return None, "too short"
    # A star in the triage is MUME's own (*an Orc*); a rule's * is "anything".
    return t.replace("*", "\\*"), None


def situation_rule(r):
    when = {}
    for state in r["when"]["state"]:
        if state in STATE_WHEN:
            key, value = STATE_WHEN[state]
            when[key] = value
        elif state.startswith("race:"):
            when.setdefault("race", []).append(state[len("race:"):].lower())
        else:
            # Unknown to MMapper: the rule is loaded inactive (`inactive` in MMapper.Log.Rules).
            when[state] = True
    rule = {
        "id": "d.s." + r["id"],
        "regex": r["when"]["pattern"],
        "notTags": SITUATION_NOT_TAGS,
        "priority": int(r["priority"]),
        "note": r.get("reason", ""),
        "source": "situation-rules.json",
    }
    if when:
        rule["when"] = when
    return rule


def build(survey):
    rules = []
    report = {}

    for tag, priority, route in TAG_RULES:
        rule = {"id": "d.tag." + tag, "tags": [tag], "priority": priority, "source": "section 37"}
        if route != "log":
            rule["route"] = route
        rules.append(rule)
    # What the fight does to the player or the group: these win over the combat tags at 0 above
    # by their who condition. A blow on the player is not among them: an ordinary hit is noise,
    # a bad one has its own rules (hit_shatter, pain_overwhelming, the HP drop).
    for tag, who, priority, *source in WHO_RULES:
        rules.append({"id": "d.tag.%s.%s" % (tag, who), "tags": [tag], "when": {"who": who},
                      "priority": priority, "source": source[0] if source else "the user, 2026-10-11"})
    for n, text in enumerate(PLAIN_REPLIES, 1):
        rules.append({"id": "d.ok.%d" % n, "text": text.replace("*", "\\*"), "priority": 0,
                      "source": "plain reply"})
    report["tag rules"] = len(TAG_RULES) + len(WHO_RULES)
    report["plain replies"] = len(PLAIN_REPLIES)

    rows = json.loads((survey / "review" / "page" / "data.json").read_text())
    by_gid = {row["g"]: row for row in rows}
    dropped = {}
    seen = {}
    hide, must = [], []
    for row in rows:
        cls = row["c"]
        if cls in ("duplicate", "specific") and by_gid.get(row["ref"], {}).get("c") == "hide":
            cls = "hide"
        if cls not in ("hide", "must"):
            continue
        template, why = triage_template(row["t"])
        if template is None:
            dropped[why] = dropped.get(why, 0) + 1
            continue
        if template in seen:
            # "must" wins over "hide" for the same template: never hide what someone wanted.
            if cls == "must" and seen[template]["priority"] == 0:
                seen[template].update(priority=3)
            dropped["same template"] = dropped.get("same template", 0) + 1
            continue
        rule = {"id": "d.t." + row["g"], "text": template, "notTags": TRIAGE_NOT_TAGS,
                "priority": 3 if cls == "must" else 0, "source": "triage"}
        if cls == "must" and row["r"] == "screen":
            rule["route"] = "screen"
        if row.get("note"):
            rule["note"] = row["note"]
        seen[template] = rule
        (must if cls == "must" else hide).append(rule)
    rules.extend(hide)
    rules.extend(must)
    report["triage hide (0)"] = sum(1 for r in hide + must if r["priority"] == 0)
    report["triage must (3)"] = sum(1 for r in hide + must if r["priority"] == 3)
    report["triage dropped"] = dropped

    situations = json.loads((survey / "situation-rules.json").read_text())
    skipped = []
    inactive = []
    kept = 0
    for r in situations:
        if r["category"] == "modifier":
            skipped.append((r["id"], "modifier: pseudo pattern"))
            continue
        if r["category"] in SPEECH_CATEGORIES:
            skipped.append((r["id"], "speech: the comm tags rank it"))
            continue
        if r["id"] in MOVE_RULES:
            skipped.append((r["id"], "coming and going: the move tag ranks it"))
            continue
        if r["id"] in COMBAT_RULES:
            skipped.append((r["id"], "routine combat: the combat tags rank it"))
            continue
        rule = situation_rule(r)
        unknown = sorted(set(rule.get("when", {})) - WHEN_KNOWN)
        if unknown:
            inactive.append((rule["id"], unknown))
        rules.append(rule)
        kept += 1
    report["situation rules kept"] = kept
    report["situation rules inactive"] = inactive
    report["situation rules skipped"] = skipped
    return {"version": VERSION, "rules": rules}, report


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--mmapper", default=os.path.join(store_paths.beside_checkout(), "MMapper"))
    parser.add_argument("--survey", default=os.path.join(store_paths.storage(), "logs-survey"))
    parser.add_argument("--out", help="the rules file (default: <mmapper>/src/resources/log/rules.json)")
    args = parser.parse_args()
    doc, report = build(Path(args.survey))
    out = Path(args.out) if args.out else Path(args.mmapper) / "src/resources/log/rules.json"
    out.parent.mkdir(parents=True, exist_ok=True)
    with out.open("w", encoding="utf-8") as f:
        json.dump(doc, f, ensure_ascii=False, indent=1)
        f.write("\n")
    print("wrote %s: %d rules" % (out, len(doc["rules"])))
    for key, value in report.items():
        if isinstance(value, list):
            print("%s: %d" % (key, len(value)))
            for item in value:
                print("   ", *item)
        else:
            print("%s: %s" % (key, value))
    return 0


if __name__ == "__main__":
    sys.exit(main())
