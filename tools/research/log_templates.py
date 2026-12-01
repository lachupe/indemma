#!/usr/bin/env python3
"""Survey MUME game logs into message templates (Indemma TODO 9.7b, "important log" filter).

Usage:
    python3 log_templates.py --out OUTDIR FOLDER [FOLDER ...]

Reads every text/html log under the folders (skips videos, images, binaries, *.comments.txt), strips ANSI, HTML and
prompt lines, normalises each line into a template (names -> <N>, quoted speech -> '<Q>', numbers -> <#>, item and
mob short descriptions -> <O>), counts templates and writes OUTDIR/templates.tsv, stats.txt and categories.txt.
Local only; no network, no API.
"""
from __future__ import annotations

import argparse
import hashlib
import html
import json
import os
import re
import sys
from collections import Counter

SKIP_EXT = {
    ".mov", ".mp4", ".mov_", ".avi", ".jpg", ".jpeg", ".png", ".gif", ".rar", ".zip", ".gz", ".bz2", ".7z", ".exe",
    ".pdf", ".ico", ".swf", ".wav", ".mp3", ".ogg", ".bmp",
}

ANSI = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]|\x1b[()][A-Z0-9]|\x1b[=>]")
TAGS = re.compile(r"<[^>]*>")
# prompt prefix: "*+ CR HP:Wounded Mana:Warm Mount:Slow>", "![ CW>", "!f cSHW XP:844k TP:0 Mana:Hot Move:Tired>"
PROMPT = re.compile(r"^[*!.+?o]\S{0,3} ?[A-Za-z]{0,8}>|^[*!.+?o]\S{0,3} [^>']{0,100}?:[^>']{0,60}>")
CMD_ECHO = re.compile(r"^[a-z0-9*][a-z0-9 *'\-]{0,40}$")  # a typed command left after the prompt ("hit balrog")
PROMPT_ONLY_ECHO = re.compile(r"^(?:\[.*\]|\d?(?://|##).*)$")  # powwow echoes "[tell group ..]", log comments "## ..."

SPEECH = re.compile(
    r"^(?:(?P<you>You) (?P<yv>\w+)(?P<yt>(?: the group| [A-Z]\S*| to \S+)?)|(?P<who>[^'\"<>]{1,60}?) (?P<verb>[a-z]+s)(?P<tgt> you| the group| to \S+)?)"
    r" '(?P<q>.*)$"
)
NAME_TOKEN = re.compile(r"\b[A-ZÀ-Þ][\w'’-]+")
ARTICLE_PHRASE = re.compile(
    r"\b(?P<art>[Aa]n?|[Tt]he|[Ss]ome|[Tt]wo|[Tt]hree|[Ff]our|[Ff]ive|<#>) "
    r"(?P<body>[a-zà-ÿ][a-zà-ÿ'’-]*(?: [a-zà-ÿ][a-zà-ÿ'’-]*){0,4}?)"
    r"(?= (?:is|are|was|were|stands|stand|lies|lie|has|have|had|here|on|in|at|from|to|of|with|and|falls|fall|hits|hit|"
    r"misses|miss|bleeds|flies|arrives|leaves|seems|looks|appears|sits|rests|sleeps|enters|attacks|just|then|but|"
    r"for|by|as|into|onto|towards|before|after)\b|[.,!?;:)]|$)"
)
# phrases that carry meaning for the classes we care about: never collapse them
KEEP_FIRST = {"sun", "moon", "night", "day", "group", "door", "gate", "exit", "darkness", "sky", "stars", "rain", "wind",
              "dawn", "dusk", "sunrise", "sunset", "east", "west", "north", "south", "up", "down", "water", "river"}
NUM = re.compile(r"\d+")


def listing(folders):
    files = []
    for root in folders:
        if os.path.isfile(root):
            files.append(root)
            continue
        for dp, dns, fns in os.walk(root):
            dns.sort()
            for fn in sorted(fns):
                low = fn.lower()
                ext = os.path.splitext(low)[1]
                if ext in SKIP_EXT or low.endswith(".comments.txt") or "html_c=" in low:
                    continue
                files.append(os.path.join(dp, fn))
    return files


def read_text(path):
    with open(path, "rb") as fh:
        raw = fh.read()
    if not raw or b"\x00" in raw[:4096]:
        return None
    try:
        text = raw.decode("utf-8")
    except UnicodeDecodeError:
        text = raw.decode("latin-1")
    return text


HP_RANK = {"fine": 0, "healthy": 0, "hurt": 1, "wounded": 2, "bad": 3, "awful": 4, "dying": 5}
HP_RX = re.compile(r"HP:(\w+)")
MOBOBJ = re.compile(
    r"\b(?:is|are) (?:here|standing|sitting|resting|sleeping|lying|riding|fighting|floating|flying|swimming|trying)"
    r"|\b(?:stands?|sits?|lies?|lie|rests?|sleeps?) (?:here|on the ground|nearby)|\bhere\b[.!]?(?: \(.*\))?$|wielding|^(?:On|You see) ")
TITLE_OK = re.compile(r"^[A-ZÀ-Þ][^.!?'\"]{1,49}$")


def events(text):
    """Cleaned events of one file: ('P', hp_rank|None) per prompt, ('B',) per blank line, ('L', line) per game line."""
    text = ANSI.sub("", text).replace("\r", "")
    text = re.sub(r"(?:[|\\/-]\x08)+", "", text)  # client spinner "|\b-\b"
    text = re.sub(r"[\x00-\x08\x0b-\x1f\x7f]", "", text)
    if re.search(r"<(?:font|pre|html|br)\b", text[:20000], re.I):
        text = re.sub(r"<br\s*/?>", "\n", text, flags=re.I)
        text = html.unescape(TAGS.sub("", text))
    for line in text.split("\n"):
        for _ in range(3):
            m = PROMPT.match(line)
            if not m:
                break
            hp = HP_RX.search(m.group(0))
            yield ("P", HP_RANK.get(hp.group(1).lower()) if hp else None)
            line = line[m.end():]
            if CMD_ECHO.match(line.strip()):
                line = ""
        line = " ".join(line.split())
        if not line:
            yield ("B",)
            continue
        if len(line) < 3 or len(line) > 400 or PROMPT_ONLY_ECHO.match(line) or re.fullmatch(r"[-=_*#~. ]+", line):
            continue
        if CMD_ECHO.match(line) and " " not in line and len(line) <= 12:
            continue  # bare typed command / direction echo
        yield ("L", line)


def classify_lines(evs):
    """Return [(kind, text|rank)]: 'P' prompts, 'T' room titles (context only), 'D' room prose (dropped noise), 'L' lines."""
    out, seg = [], []

    def flush():
        i_exit = next((i for i, x in enumerate(seg) if x[0] == "L" and x[1].startswith("Exits:")), None)
        if i_exit is not None:
            for i in range(i_exit):
                x = seg[i]
                nxt = seg[i + 1] if i + 1 <= i_exit else None
                if TITLE_OK.match(x[1]) and nxt and (nxt is seg[i_exit] or len(nxt[1]) >= 45):
                    seg[i] = ("T", x[1])
                    j = i + 1
                    while j < i_exit and not MOBOBJ.search(seg[j][1]):
                        seg[j] = ("D", seg[j][1])
                        j += 1
                    break
        out.extend(seg)
        seg.clear()

    for e in evs:
        if e[0] == "L":
            seg.append(e)
        else:
            flush()
            out.append(e)
    flush()
    return out


class Normaliser:
    def __init__(self, lowercase_vocab):
        self.vocab = lowercase_vocab

    def is_name(self, tok):
        low = re.sub(r"['’]s$", "", tok.lower())
        return self.vocab.get(low, 0) < 5

    def __call__(self, line):
        speech = SPEECH.match(line)
        if speech:
            if speech.group("you"):
                return "You %s%s '<Q>'" % (speech.group("yv"), "".join(
                    " the group" if t == " the group" else (" <N>" if t.startswith(" ") and t != " the group" and not t.startswith(" to") else t)
                    for t in [speech.group("yt") or ""]))
            who = speech.group("who")
            if who and who[0].isupper() and len(who.split()) <= 6:
                return "<N> %s%s '<Q>'" % (speech.group("verb"), speech.group("tgt") or "")
        out = NAME_TOKEN.sub(lambda m: "<N>" if self.is_name(m.group(0)) else m.group(0), line)
        out = re.sub(r"<N>(?: the [A-Z][\w'-]*(?: [A-Z][\w'-]*)*)+", "<N>", out)
        out = re.sub(r"<N>(?:[ ,-]+<N>)+", "<N>", out)
        out = NUM.sub("<#>", out)
        out = ARTICLE_PHRASE.sub(self._obj, out)
        out = re.sub(r"<O>(?:, <O>)+(?:,? and <O>)?", "<O>", out)
        return out

    @staticmethod
    def _obj(m):
        body = m.group("body")
        if body.split()[0] in KEEP_FIRST:
            return m.group(0)
        return "<O>"


def scan(files, workdir_note=print):
    """Pass 0: de-duplicate by content hash and build a lowercase-word vocabulary from a sample."""
    seen, unique, dupes, bad = set(), [], 0, 0
    vocab = Counter()
    sample_stride = max(1, len(files) // 120)
    for i, p in enumerate(files):
        text = read_text(p)
        if text is None:
            bad += 1
            continue
        h = hashlib.sha1(text.encode("utf-8", "replace")).hexdigest()
        if h in seen:
            dupes += 1
            continue
        seen.add(h)
        unique.append(p)
        if i % sample_stride == 0:
            for ev in events(text):
                if ev[0] == "L":
                    vocab.update(re.findall(r"\b[a-zà-ÿ][a-zà-ÿ'’]+\b", ev[1]))
    workdir_note("files listed %d, unique text %d, duplicates %d, empty/binary %d" % (len(files), len(unique), dupes, bad))
    return unique, dupes, bad, vocab


CATEGORIES = [
    # (name, regex on the template, case-insensitive); the first match wins
    ("sun", r"\bthe sun\b.*\b(ris|rose|slowly|disappear|set|sink|climb)|\b(night|day) has begun\b|\bdawn\b.*\b(break|come)|\bsun is (ris|set)|\bthe (moon|stars)\b.*\b(ris|set|appear|vanish)|\bdarkness (falls|settles)|\bit (is|has) (getting|become) (dark|light)"),
    ("gift", r"\bgives you\b|\bhands you\b"),
    ("block", r"\bblocks your way\b|\bblocks you\b|\bstands in your way\b|\bwill not let you\b|\bprevents you from\b|\bwon't let you (pass|leave|go)\b"),
    ("door", r"\bdoor\b.*\b(locked|blocked|broke|broken|destroy|shatter|splinter|bash|crash|stuck|jammed)|\b(locked|broke|broken|destroyed)\b.*\bdoor\b|\bit seems to be locked\b|\bthe \w+ (is|seems) locked\b|\bis locked\b"),
    ("comms/tell", r"^<N> tells you '|^you tell <N> '|^you tell \w+ '"),
    ("comms/gtell", r"tells the group '|^you tell the group"),
    ("comms/narrate", r" narrates? '"),
    ("comms/yell", r"\byells '|^you yell"),
    ("comms/sing", r"\bsings '|^you sing"),
    ("comms/say", r"\bsays? '|^you say |\bsays to you '"),
    ("comms/emote", r"^<N> (smiles|grins|nods|bows|laughs|waves|shrugs|sighs|giggles|chuckles|frowns|winks|cheers|growls|snickers|"
                    r"smirks|grumbles|cries|hugs|kisses|salutes|ponders|cackles|beams|blushes|clap|spits|curtsies|yawns|stares|"
                    r"glares|bursts|snorts|sniffs|whistles|thanks|points|comforts|hums|dances|jumps|grunts|sulks|snarls)"),
    ("death", r"r\.i\.p|you are dead|you have been killed|\bis dead\b|you died|you feel your life (slip|fade)|death cry|\bslain\b|\bdies\b|\bhas been (killed|slain)"),
    ("attacked/flee/bash/disarm", r"\b(attacks|ambushes|charges|lunges at|jumps) you\b|\bbashes you\b|\bbash(ed)? you\b|\bdisarm|\bflees\b|\byou flee\b|\bpanic|\byou are (bashed|disarmed|stunned)\b|\bknocks you\b|\bstarts? (to )?(attack|fight)|\bfleeing\b|\bwimpy\b"),
    ("light", r"\b(torch|lantern|lamp|candle|light)\b.*\b(flicker|goes out|burn(s|ed)? out|dim|die|extinguish)|\bflickers\b|\bgoes out\b|\bburns? out\b|\byou (can't|cannot) see (a thing|anything)|\bit is pitch black\b"),
    ("trap/hazard", r"boulder|\brocks?\b.*\b(fall|roll|crash|tumble|hit|strike)|\b(fall|roll|crash)\w*\b.*\brocks?\b|\bpit\b|\btrap|collaps|cave-?in|crumbl|\bgas\b|\bdarts?\b|\barrows? (flies|fly|shoots|whistles|from)|you are hit by|crushes you|falls? (on|onto) you|rolls? (down|over|towards)|scalding|freezing|\bicy\b|heat of|\bscorch|\bsearing|\bacid\b|\blava\b|\bcurrent (sweeps|carries|drags|pulls)|\bsweeps you\b|\bhits you\b(?!.* and )|\bfalling (rocks?|stones?|debris|ceiling)|\bceiling\b.*\b(fall|collaps|crash)|\bfloor\b.*\b(give|collaps|crumbl|vanish)"),
    ("drown/fall", r"\bdrown|\byou fall\b|\bfalls\b.*\b(down|into)|\bplummet|\btumble|\byou (are|have) (swept|washed)|\bslips? and falls\b|\byou lose your footing\b"),
    ("poison/bleed", r"\bpoison|\bbleed|\bvenom|\byou feel (very )?(sick|ill)\b|\bblood (gushes|flows|streams)\b|\bwound.*\bbegins? to\b"),
    ("blind", r"\bblind|\byou can't see\b|\byour eyes (burn|sting|water)"),
    ("charm", r"\bcharm|\bunder the influence\b|\bmesmeri|\bhypnoti|\bcompell"),
    ("group", r"\bjoins your group\b|\bleaves your group\b|\byou (now )?follow\b|\bstops? following\b|\bstarts? following\b|\bfollows you\b|\bgroup\b|\bis no longer (following|in your group)\b|\byou are now (the )?(leader|following)"),
    ("mount", r"\bbolts\b|\brears\b|\bbucks\b|\bthrows you\b|\bpanics\b|\byour (horse|pony|mount|steed|warhorse)\b|\byou (mount|dismount)\b|\byou fall (from|off)\b"),
    ("help/assist", r"\bhelp\b|\bassist|\brescue|\bto arms\b|\bbackup\b|\bneed (a )?(heal|healer|help)\b"),
    ("system", r"\breboot|\bshutdown\b|\bwill be down\b|\bconnection (closed|lost|reset)\b|\bdisconnect|\blinkless\b|\bgoodbye\b|\bcopyover\b|\bquit\b|\bsaving\b|\bmud (is|will)\b|\bgame (is|will) (be )?(going|shut|reboot)"),
    ("level/xp", r"\bgain(ed)? a level\b|\byou (feel|have) (more )?(experienced|advanced|raised)|\blevel (up|gained)\b|\bnew level\b|\byou advance\b|\bdings?\b|\byou (gain|learn)\b.*\b(practice|skill)"),
]
CATEGORIES = [(n, re.compile(r, re.I)) for n, r in CATEGORIES]


def classify(template):
    for name, rx in CATEGORIES:
        if rx.search(template):
            return name
    return None


def esc(s):
    return s.replace("\\", "\\\\").replace("\t", "\\t").replace("\n", "\\n")


LADDER_ADV = re.compile(r"\b(barely|lightly|strongly|very hard|extremely hard|hard|mightily|fiercely|brutally|viciously|savagely|"
                        r"fully|powerfully|furiously) (?:hits|slashes|pierces|cleaves|crushes|pounds|stabs|smites|shoots|whips|"
                        r"punches|kicks|bashes|bites|claws|stings)\b")
LADDER_EFF = re.compile(r"\band (\w+) (?:it|him|her)\b")
LADDER_PHRASES = [re.compile(x, re.I) for x in (
    r"that really hurt", r"\bouch\b", r"you are hit by", r"you (feel|are) (stunned|dazed)", r"bleeds? from open wounds",
    r"you might hurt yourself", r"\bcrushes you\b", r"\bknocks you\b")]
MELEE = re.compile(r"\b(hits|slashes|pierces|cleaves|crushes|pounds|stabs|smites|shoots|whips|punches|kicks|bashes|bites|claws|stings|"
                   r"misses|tickles|wounds|injures|shatters|dismembers)\b.*\byou(r)?\b|^you (hit|miss|slash|pierce|bash|kick|stab)\b|"
                   r"\b(parr|dodg|block)(ies|es|ed)\b|\bis dead\b|\bflee")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("folders", nargs="+")
    ap.add_argument("--out", required=True, help="output directory")
    ap.add_argument("--contexts", type=int, default=3, help="occurrences with context kept per template (different files)")
    args = ap.parse_args()
    os.makedirs(args.out, exist_ok=True)

    files = listing(args.folders)
    unique, dupes, bad, vocab = scan(files, lambda s: print(s, file=sys.stderr, flush=True))
    norm = Normaliser(vocab)

    total_lines = dropped_prose = titles = prompts = 0
    table = {}      # template -> [count, files, example]
    ctxs = {}       # template -> [{file, before, line, after}]
    hp = {}         # template -> [intervals, drop_intervals, drop_sum, example]
    ladder = {}     # key -> [intervals, drop_intervals, drop_sum]
    per_corpus_lines = Counter()
    for n, path in enumerate(unique):
        text = read_text(path)
        corpus = next((i for i, f in enumerate(args.folders) if path.startswith(f.rstrip(os.sep) + os.sep) or path == f), 0)
        rel = os.path.relpath(path, args.folders[corpus]) if os.path.isdir(args.folders[corpus]) else os.path.basename(path)
        rel = "%d/%s" % (corpus, rel)
        seq = classify_lines(events(text))
        titles += sum(1 for x in seq if x[0] == "T")
        dropped_prose += sum(1 for x in seq if x[0] == "D")
        prompts += sum(1 for x in seq if x[0] == "P")
        ctx_seq = [x for x in seq if x[0] in ("L", "T")]   # context: lines and room names, no prompts or room prose
        pos = {id(x): i for i, x in enumerate(ctx_seq)}
        local, ex = Counter(), {}
        cur, buf = None, []
        for x in seq:
            if x[0] == "P":
                r = x[1]
                if r is not None and cur is not None and buf and len(buf) <= 8:
                    d = max(0, r - cur)
                    for t in {b[0] for b in buf}:
                        h = hp.setdefault(t, [0, 0, 0, ""])
                        h[0] += 1
                        if d:
                            h[1] += 1
                            h[2] += d
                            if not h[3]:
                                h[3] = next(b[1] for b in buf if b[0] == t)[:160]
                    keys = set()
                    for _, raw in buf:
                        m = LADDER_ADV.search(raw)
                        if m:
                            keys.add("adverb:" + m.group(1).lower())
                        m = LADDER_EFF.search(raw)
                        if m and re.search(r"\byour\b", raw):
                            keys.add("effect:" + m.group(1).lower())
                        for rx in LADDER_PHRASES:
                            if rx.search(raw):
                                keys.add("phrase:" + rx.pattern)
                    for k in keys:
                        l = ladder.setdefault(k, [0, 0, 0])
                        l[0] += 1
                        l[1] += 1 if d else 0
                        l[2] += d
                cur, buf = r, []
            elif x[0] == "L":
                t = norm(x[1])
                local[t] += 1
                if t not in ex:
                    ex[t] = x[1]
                buf.append((t, x[1]))
                i = pos[id(x)]
                lst = ctxs.setdefault(t, [])
                if len(lst) < args.contexts and (not lst or lst[-1]["file"] != rel):
                    lst.append({"file": rel, "before": [y[1][:160] for y in ctx_seq[max(0, i - 4):i]], "line": x[1][:200],
                                "after": [y[1][:160] for y in ctx_seq[i + 1:i + 3]]})
        total_lines += sum(local.values())
        per_corpus_lines[corpus] += sum(local.values())
        for t, c in local.items():
            row = table.get(t)
            if row is None:
                table[t] = [c, 1, ex[t][:200]]
            else:
                row[0] += c
                row[1] += 1
        if n % 200 == 0:
            print("file %d/%d, templates %d" % (n, len(unique), len(table)), file=sys.stderr, flush=True)

    rows = sorted(table.items(), key=lambda kv: (-kv[1][0], -kv[1][1], kv[0]))
    ids = {t: "t%06d" % i for i, (t, _) in enumerate(rows, 1)}
    with open(os.path.join(args.out, "templates.tsv"), "w", encoding="utf-8") as fh:
        fh.write("id\tcount\tfiles\trare\tcategory\ttemplate\texample\n")
        for t, (c, f, e) in rows:
            rare = "once" if c == 1 else ("onefile" if f == 1 else "")
            fh.write("%s\t%d\t%d\t%s\t%s\t%s\t%s\n" % (ids[t], c, f, rare, classify(t) or "", esc(t), esc(e)))
    with open(os.path.join(args.out, "contexts.jsonl"), "w", encoding="utf-8") as fh:
        for t, (c, f, e) in rows:
            fh.write(json.dumps({"id": ids[t], "template": t, "count": c, "files": f, "examples": ctxs.get(t, [])},
                                ensure_ascii=False) + "\n")

    # hp_drops.tsv
    with open(os.path.join(args.out, "hp_drops.tsv"), "w", encoding="utf-8") as fh:
        fh.write("id\ttemplate\tintervals\tbefore_drop\tdrop_rate\tmean_drop_steps\tmelee_like\texample\n")
        hrows = [(t, h) for t, h in hp.items() if h[0] >= 3 and h[1] >= 1]
        hrows.sort(key=lambda kv: -kv[1][1])
        for t, h in hrows:
            fh.write("%s\t%s\t%d\t%d\t%.3f\t%.2f\t%s\t%s\n" % (ids[t], esc(t), h[0], h[1], h[1] / h[0], h[2] / h[1],
                                                                   "y" if MELEE.search(t) else "", esc(h[3])))
    # damage_ladder.tsv
    with open(os.path.join(args.out, "damage_ladder.tsv"), "w", encoding="utf-8") as fh:
        fh.write("key\tintervals\tdrop_rate\tmean_drop_steps_per_interval\n")
        for k, (n_i, n_d, s_d) in sorted(ladder.items(), key=lambda kv: -kv[1][2] / max(1, kv[1][0])):
            if n_i >= 5:
                fh.write("%s\t%d\t%.3f\t%.3f\n" % (k, n_i, n_d / n_i, s_d / n_i))

    cum, n90, n99 = 0, None, None
    for i, (t, (c, f, e)) in enumerate(rows, 1):
        cum += c
        if n90 is None and cum >= 0.9 * total_lines:
            n90 = i
        if n99 is None and cum >= 0.99 * total_lines:
            n99 = i
    multi = [(t, v) for t, v in rows if v[1] >= 2]
    multi_lines = sum(v[0] for _, v in multi)
    singles = sum(1 for _, v in rows if v[0] == 1)
    onefile = sum(1 for _, v in rows if v[1] == 1 and v[0] > 1)
    with open(os.path.join(args.out, "stats.txt"), "w", encoding="utf-8") as fh:
        fh.write("folders: %d\nfiles listed: %d\nunique text files: %d (exact duplicates skipped %d, empty/binary %d)\n"
                 % (len(args.folders), len(files), len(unique), dupes, bad))
        for i, f in enumerate(args.folders):
            fh.write("kept lines in corpus %d (%s): %d\n" % (i, os.path.basename(f.rstrip(os.sep)), per_corpus_lines[i]))
        fh.write("prompts seen: %d\nroom-description prose lines dropped as noise: %d\nroom titles (context only, not templates): %d\n"
                 % (prompts, dropped_prose, titles))
        fh.write("kept lines (all templated): %d\nunique templates (ALL kept): %d\n" % (total_lines, len(rows)))
        fh.write("  seen once: %d\n  seen >1 time but in one file: %d\n  in >=2 files: %d (cover %d lines = %.1f%%)\n"
                 % (singles, onefile, len(multi), multi_lines, 100.0 * multi_lines / max(1, total_lines)))
        fh.write("templates covering 90%% of lines: %s\ntemplates covering 99%% of lines: %s\n" % (n90, n99))
        for k in (3, 5, 10):
            fh.write("templates in >=%d files: %d\n" % (k, sum(1 for _, v in rows if v[1] >= k)))
        fh.write("templates with an HP-drop link (>=3 intervals, >=1 drop): %d\n" % len(hrows))

    cats = {}
    for t, v in rows:
        c = classify(t)
        if c:
            d = cats.setdefault(c, [0, 0, 0, []])
            d[0] += v[0]
            d[1] += 1
            d[2] += 1 if v[1] >= 2 else 0
            if len(d[3]) < 3:
                d[3].append((t, v[0]))
    with open(os.path.join(args.out, "categories.txt"), "w", encoding="utf-8") as fh:
        fh.write("category\toccurrences\ttemplates\ttemplates_in_2plus_files\texamples (first match wins; top by count)\n")
        for name, _ in CATEGORIES:
            d = cats.get(name, [0, 0, 0, []])
            fh.write("%s\t%d\t%d\t%d\t%s\n" % (name, d[0], d[1], d[2], " || ".join("%s (%d)" % (t, c) for t, c in d[3])))
    print(open(os.path.join(args.out, "stats.txt"), encoding="utf-8").read())


if __name__ == "__main__":
    main()
