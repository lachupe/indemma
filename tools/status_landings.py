"""Where an unlanded branch is (FIX.1430): planned, handed over, in a package or not handed over.

`where` answers it from origin's commits, the coordinator's plan and the requests on the board; the board and the page show it.
"""
import datetime
import re
from pathlib import Path

import landing_kind
import status_messages
import status_store

ROOT = Path(__file__).resolve().parent.parent
RECENT_HOURS = 48
PACKAGE_HOURS = 6
ENDED = ("LANDED", "FAILED", "next package", "report:", "feed:")
OPEN = ("pending", "working")
STATES = ("open", "closed")
MAX_TEXT = 300
SHA = re.compile(r"(?<![0-9A-Za-z])[0-9a-f]{7,40}(?![0-9A-Za-z])", re.I)
MARK = r"[`'\"*]*"
VERB = re.compile(r"\b(?:(?P<back>withdr(?:awn|aws?|ew))\b(?:\W+(?:(?:my|the|this)\W+)?PLEASE\s+LAND\b)?|PLEASE\s+LAND\b|LAND\s+PLEASE\b)", re.I)
STOP = re.compile(r"[.;!?](?=\s|$)|\n")
ITEM = re.compile(r"(?:^|(?<=\s))(?:\(?[A-Za-z0-9]{1,2}\)|\d{1,2}\.|[-*•])\s+")
JOINED = re.compile(r"[\s,;+&]*(?:\([^()]*\))?[\s,;+&]*(?:and\b)?(?:\s*then\b)?\s*", re.I)
HELD = re.compile(r"\b(?:not|never|don't|until|once|unless|before|will|(?:I|we|to)\s+send)\b", re.I)
LATER = re.compile(r"\bnot\s+(?:yet|ready|now|for\s+landing|before|the\s+final)\b|\bonly\s+(?:after|once|when)\b|\b(?-i:OUT)\b", re.I)
GONE = re.compile(r"[\s,:-]*(?:is\s+|are\s+)?(?:now\s+)?withdrawn\b", re.I)
ELSEWHERE = re.compile(r"\b(?:indemma-libs|libs|mmapper)\W+$", re.I)
LEAD_CHARS = 60
NAMED_CHARS = 60
EXCERPT_CHARS = 180
MERGING = ("STARTED", "room prints", "merged ")
OPTIONS = {"plan": {"bake", "no-bake", "window", "order", "note", "add", "drop"}, "landings": {"why", "send"}}

class Unlanded:
    def __init__(self, board: dict):
        self.tips = {branch["name"]: branch for branch in board["branches"]}
        self.graph = board.get("unlanded") or {}
        self.order = {sha: at for at, sha in enumerate(self.graph)}
        self.reached: dict[str, list[str]] = {}
        names = "|".join(re.escape(name) for name in sorted(self.tips, key=len, reverse=True))
        self.named = re.compile(rf"(?<![\w/.-])(?:origin/)?({names})(?![\w/-]|\.\w)") if names else None
        self.paired = re.compile(rf"(?<![\w/.-]){MARK}(?:origin/)?(?P<name>{names}){MARK}\s*(?:@|,|:|\(|\bat\b)?\s*{MARK}"
                                 rf"(?P<sha>[0-9a-f]{{7,40}})(?![0-9A-Za-z]){MARK}\)?") if names else None

    def commits(self, sha: str) -> list[str]:
        if sha not in self.graph:
            return [sha]
        if sha not in self.reached:
            seen, pending = {sha}, [sha]
            while pending:
                for parent in self.graph[pending.pop()]:
                    if parent in self.graph and parent not in seen:
                        seen.add(parent)
                        pending.append(parent)
            self.reached[sha] = sorted(seen, key=self.order.__getitem__)
        return self.reached[sha]

    def commit(self, name: str, sha: str) -> str:
        if name not in self.tips:
            return ""
        return next((full for full in self.commits(self.tips[name]["sha"]) if full.startswith(sha.lower())), "")

    def pairs(self, text: str) -> dict[str, str]:
        named = [(match.start(), match[1]) for match in self.named.finditer(text)] if self.named else []
        found: dict[str, str] = {}
        for match in SHA.finditer(text) if named else ():
            fits = [(at, name) for at, name in named if abs(match.start() - at - len(name)) <= NAMED_CHARS and self.commit(name, match[0])]
            if fits:
                name = next((name for at, name in reversed(fits) if at < match.start()), fits[0][1])
                found[name] = self.newer(name, self.commit(name, match[0]), found.get(name))
        return found

    def newer(self, name: str, one: str, other: str | None) -> str:
        commits = self.commits(self.tips[name]["sha"])
        return one if other is None or commits.index(one) <= commits.index(other) else other


def orders(text: str, unlanded: Unlanded) -> tuple[list[tuple[str, str]], list[tuple[str, str]]]:
    """The branch and commit pairs a text hands over, and those it withdraws."""
    pairs = [match for match in unlanded.paired.finditer(text) if not ELSEWHERE.search(text[: match.start()])] if unlanded.paired else []
    handed, back = [], []

    def sentence_before(at: int) -> str:
        return text[max((stop.end() for stop in STOP.finditer(text, 0, at)), default=0):at]

    def later(match: re.Match) -> bool:
        end = min((other.start() for other in [*pairs, *verbs] if other.start() >= match.end()), default=len(text))
        stops = [stop.end() for stop in STOP.finditer(text, match.end(), end)]
        return bool(LATER.search(text[match.end(): stops[1] if len(stops) > 1 else end]))

    def listed(verb: re.Match, end: int) -> list[re.Match]:
        marks = [mark.end() for mark in ITEM.finditer(text, verb.end(), end)]
        firsts = [next((match for match in pairs if match.start() >= mark), None) for mark in marks]
        return [match for mark, match in zip(marks, firsts, strict=True) if match and match.end() <= end
                and match.start() - mark <= LEAD_CHARS and not STOP.search(text, mark, match.start())
                and not unlanded.named.search(text[mark:match.start()])]

    def governed(verb: re.Match, end: int) -> list[re.Match]:
        found: list[re.Match] = []
        for match in pairs:
            if not verb.end() <= match.start() < end:
                continue
            lead = text[found[-1].end() if found else verb.end():match.start()]
            joined = JOINED.fullmatch(lead) if found else (
                len(lead) <= LEAD_CHARS and not re.search(r"[()]", lead) and not STOP.search(lead)
                and not HELD.search(lead) and not unlanded.named.search(lead))
            if not joined:
                break
            found.append(match)
        return found

    verbs = [verb for verb in VERB.finditer(text) if not verb["back"] or governed(verb, len(text))]
    for at, verb in enumerate(verbs):
        end = verbs[at + 1].start() if at + 1 < len(verbs) else len(text)
        if HELD.search(sentence_before(verb.start())):
            continue
        if verb["back"]:
            back += governed(verb, end)
        else:
            handed += [match for match in governed(verb, end) or listed(verb, end) if not later(match)]
    back += [match for match in pairs if GONE.match(text, match.end())]
    return ([(match["name"], match["sha"]) for match in handed if match not in back], [(match["name"], match["sha"]) for match in back])


def excerpt(text: str, name: str, sha: str) -> str:
    text = " ".join(text.split())
    near = max(0, next((match.start() for match in SHA.finditer(text) if sha.startswith(match[0].lower())), text.find(name)))
    start = max(0, min(near, text.find(name) if abs(text.find(name) - near) < EXCERPT_CHARS else near) - 40)
    cut = text[start:start + EXCERPT_CHARS]
    return ("…" if start else "") + cut + ("…" if start + EXCERPT_CHARS < len(text) else "")


def requests(board: dict, unlanded: Unlanded, landed) -> tuple[dict[str, dict], dict[str, dict]]:
    """By branch: the newest hand-over that stands or was withdrawn, and the last request that only names a commit."""
    routes = {"coordinator"} | {event["session"].casefold() for event in board["events"]
                                if event.get("session") and event.get("role") == "coordinator"}
    asked: dict[str, dict] = {}
    named: dict[str, dict] = {}
    for entry in status_messages.Messages(board["events"]).entries:
        text = entry.get("text", "")
        if status_messages.recipient(entry) not in routes or not (entry.get("request") or VERB.search(text)):
            continue
        handed, back = orders(text, unlanded)
        for name, said in back:
            now, sha = asked.get(name), unlanded.commit(name, said)
            if now and (now["sha"].startswith(said.lower()) or (sha and now["sha"] in unlanded.commits(sha))):
                now["withdrawn"] = entry
        for name, said in handed:
            now, sha = asked.get(name), unlanded.commit(name, said)
            if landed(sha or said.lower()):
                continue
            sha = sha or said.lower()
            if now and not now["withdrawn"] and now["sha"] == sha:
                now["entries"].append(entry)
            elif not now or now["withdrawn"] or not unlanded.commit(name, now["sha"]) or not unlanded.commit(name, sha) \
                    or unlanded.newer(name, sha, now["sha"]) == sha:
                asked[name] = {"sha": sha, "entries": [entry], "withdrawn": None}
        spoken = {name for name, _ in [*handed, *back]}
        for name, sha in unlanded.pairs(text).items():
            if name not in spoken and (entry.get("request") or not spoken):
                named[name] = {"sha": sha, "entry": entry, "excerpt": excerpt(text, name, sha)}
    return asked, named


def plan(events: list[dict]) -> list[dict]:
    found: dict[str, dict] = {}
    for event in events:
        if event["kind"] != "plan":
            continue
        if event.get("drop"):
            found.pop(event["package"], None)
        else:
            found[event["package"]] = event
    return sorted(found.values(), key=lambda event: (event.get("order", 0), event["at"]))


def commits_to_check(board: dict) -> list[str]:
    unlanded = Unlanded(board)
    said = [one["sha"] for package in plan(board["events"]) for one in package["entries"] if one["sha"] not in unlanded.graph]
    for entry in status_messages.Messages(board["events"]).entries:
        text = entry.get("text", "")
        if VERB.search(text) and unlanded.paired:
            said += [match["sha"] for match in unlanded.paired.finditer(text) if not unlanded.commit(match["name"], match["sha"])]
    return list(dict.fromkeys(said))


def running(events: list[dict], now: datetime.datetime) -> dict[str, dict]:
    last = {event.get("package", ""): event for event in events if event["kind"] == "package"}
    horizon = now - datetime.timedelta(hours=PACKAGE_HOURS)
    return {name: event for name, event in last.items()
            if not event.get("step", "").startswith(ENDED) and status_store.moment(event["at"]) >= horizon}


def owner(board: dict, name: str, history: dict, request: dict | None) -> dict:
    said = [event for kind, event in history.items() if isinstance(event, dict) and event.get("session")
            and kind not in ("last", "package", "queue", "landed")]
    last = request or max(said, key=lambda event: event["at"], default={})
    trees = [tree["name"] for machine in board["machines"] for tree in machine.get("worktrees", []) if tree.get("branch") == name]
    return {"event": last, "worktree": trees[0] if trees else ""}


def pending(entry: dict) -> bool:
    return entry.get("resolution", {}).get("state", "pending") in OPEN


def ended_request(said: dict | None) -> str:
    if not said:
        return ""
    if said["withdrawn"]:
        return f"withdrawn by {status_messages.sender_of(said['withdrawn'])}"
    return "" if any(map(pending, said["entries"])) else f"request {said['entries'][-1]['resolution']['state']}"


class Packages:
    def __init__(self, board: dict, unlanded: Unlanded, now: datetime.datetime):
        self.unlanded, self.active = unlanded, running(board["events"], now)
        self.landing = {branch["name"].removeprefix("land/"): branch["sha"] for branch in board.get("local_branches", [])
                        if branch["name"].startswith("land/")}
        self.started = {event.get("package", ""): event["at"] for event in reversed(board["events"])
                        if event["kind"] == "package"}
        self.started.update({event.get("package", ""): event["at"] for event in board["events"]
                             if event["kind"] == "package" and event.get("step", "").startswith("STARTED")})
        done = {event.get("package") for event in board["events"] if event["kind"] == "package"
                and event.get("step", "").startswith("LANDED")} - set(self.active)
        self.done = [self.landing[name] for name in done if name in self.landing]
        self.known = set(board.get("landed", ()))

    def landed(self, sha: str) -> bool:
        return sha in self.known or any(sha in self.unlanded.commits(tip) for tip in self.done)

    def of(self, name: str, sha: str, at: str) -> str:
        for package, event in self.active.items():
            tip = self.landing.get(package)
            if tip and sha in self.unlanded.commits(tip):
                return package
            if tip and not event.get("step", "").startswith(MERGING):
                continue
            for carrier in (one.removeprefix("origin/") for one in event.get("branches", [])):
                held = carrier in self.unlanded.tips and sha in self.unlanded.commits(self.unlanded.tips[carrier]["sha"])
                if at <= self.started[package] and (carrier == name or held):
                    return package or "without a name"
        return ""


def where(board: dict, found: dict[str, dict], now: datetime.datetime) -> dict:
    unlanded = Unlanded(board)
    packages = Packages(board, unlanded, now)
    asked, named = requests(board, unlanded, packages.landed)
    places: dict[str, dict] = {}

    def place(name: str, state: str, sha: str, **more) -> dict:
        tip = unlanded.tips.get(name, {}).get("sha", "")
        after = unlanded.commits(tip or sha)
        return {"branch": name, "state": state, "sha": sha, "tip": tip, "moved": bool(tip) and tip != sha,
                "ahead": after.index(sha) if sha in after else None, "commits": len(after),
                "owner": owner(board, name, found.get(name, {}), more.get("request")), **more}

    planned, since = [], {}
    for event in plan(board["events"]):
        rows = []
        for one in event["entries"]:
            name, sha = one["branch"], one["sha"]
            if packages.landed(sha):
                continue
            said = asked.get(name)
            blocked = named[name]["entry"].get("resolution", {}).get("state") == "blocked" if name in named and not said else False
            rows.append(place(name, "planned", sha, request=said["entries"][0] if said else None, package=event["package"],
                              running=packages.of(name, sha, event["at"]), ended="request blocked" if blocked else ended_request(said)))
            places.setdefault(name, rows[-1])
            since[name] = event["at"]
        if rows:
            planned.append({**event, "rows": rows})
    for name, said in asked.items():
        if name in places or said["withdrawn"] or not (entries := list(filter(pending, said["entries"]))):
            continue
        package = packages.of(name, said["sha"], entries[0]["at"])
        places[name] = place(name, "in a package" if package else "handed over", said["sha"], request=entries[0], package=package)
        since[name] = entries[-1]["at"]
    for name, tip in unlanded.tips.items():
        if name not in places and (package := packages.of(name, tip["sha"], status_store.stamp(
                datetime.datetime.fromtimestamp(tip["committed"], datetime.UTC)))):
            places[name] = place(name, "in a package", tip["sha"], package=package)
    carriers = [(name, set(unlanded.commits(one["sha"]))) for name, one in places.items()]
    to_read = []
    for name, said in named.items():
        entry = said["entry"]
        if pending(entry) and not packages.landed(said["sha"]) and entry["at"] > since.get(name, ""):
            to_read.append(place(name, "named in a request", said["sha"], request=entry, excerpt=said["excerpt"]))
            places.setdefault(name, to_read[-1])
    left, older = [], 0
    unpushed = {branch["name"]: branch for branch in board.get("local_branches", []) if branch["name"] not in unlanded.tips}
    for name, tip in {**unlanded.tips, **unpushed}.items():
        if name in places:
            continue
        if inside := next((carrier for carrier, commits in carriers if tip["sha"] in commits), ""):
            places[name] = place(name, "inside", tip["sha"], inside=inside)
        elif (now.timestamp() - tip["committed"]) / 3600 <= RECENT_HOURS:
            places[name] = place(name, "not handed over", tip["sha"], committed=tip["committed"], ended=ended_request(asked.get(name)),
                                 pushed=name not in unpushed)
            left.append(places[name])
        else:
            older += 1
    return {"places": places, "plan": planned, "named": to_read, "older": older,
            "handed over": [one for one in places.values() if one["state"] == "handed over"],
            "not handed over": sorted(left, key=lambda one: -one["committed"])}


def moved(one: dict) -> str:
    if not one["tip"]:
        return "not on origin"
    if not one["moved"]:
        return ""
    if one["ahead"] is None:
        return f"{'planned' if one['state'] == 'planned' else 'handed-over'} commit rewritten, send the new SHA"
    return f"tip moved since: {one['tip'][:10]} (+{one['ahead']})"


def gate(events: list[dict]) -> dict:
    return next((event for event in reversed(events) if event["kind"] == "landings"), {})


def gate_line(board: dict, now: datetime.datetime) -> str:
    said = gate(board["events"])
    bits = [f"Landings {said['state']}" if said else "Landings: not set by the coordinator"]
    if said.get("why"):
        bits.append(said["why"])
    if active := sorted(filter(None, running(board["events"], now))):
        bits.append("running " + ", ".join(active))
    bits.append(f"next bake window {landing_kind.window(now)['label']}")
    if said.get("send"):
        bits.append(f"send: {said['send']}")
    return " · ".join(bits)


def coordinating(events: list[dict]) -> None:
    who = status_messages.me(events)
    if who["session"] and who["role"] != "coordinator":
        raise ValueError("only the coordinator sets the landing plan (tools/status.py hello --role=coordinator)")


def said_text(named: dict, key: str) -> str:
    value = " ".join(named[key].split()) if isinstance(named.get(key), str) else ""
    if len(value) > MAX_TEXT:
        raise ValueError(f"--{key} is over {MAX_TEXT} characters")
    return value


def pinned(word: str, root: Path = ROOT) -> dict:
    name, _, sha = word.removeprefix("origin/").partition("@")
    tip = status_store.git(root, "rev-parse", "--verify", "-q", f"refs/remotes/origin/{name}").stdout.strip()
    if not tip:
        raise ValueError(f"{name} is not a branch on origin")
    commits = status_store.git(root, "rev-list", f"origin/main..{tip}").stdout.split()
    full = next((one for one in commits if one.startswith(sha.lower())), "")
    if not full or 0 < len(sha) < 7:
        raise ValueError(f"{sha or tip[:10]} is no unlanded commit of {name} (its tip is {tip[:10]})")
    return {"branch": name, "sha": full}


def known(command: str, named: dict) -> None:
    if wrong := sorted(set(named) - OPTIONS[command] - {"no-fetch"}):
        raise ValueError(f"{command} has no --{' --'.join(wrong)}")


def set_plan(named: dict, words: list[str], root: Path = ROOT, write=status_store.append) -> dict | None:
    known("plan", named)
    name, branches = (words[0], words[1:]) if words else ("", [])
    if not name or "@" in name or "/" in name:
        raise ValueError("name the package first: plan NAME BRANCH@SHA...")
    if "bake" in named and "no-bake" in named:
        raise ValueError("--bake or --no-bake, not both")
    if "order" in named and not str(named["order"]).isdigit():
        raise ValueError("--order=N is a whole number")
    if isinstance(named.get("drop"), str):
        raise ValueError("plan --drop NAME [BRANCH...]")
    dropping = "drop" in named
    if dropping:
        entries = [{"branch": word.removeprefix("origin/").partition("@")[0]} for word in branches]
    else:
        status_store.git(root, "fetch", "-q", "origin", timeout=90)
        entries = [pinned(word, root) for word in branches]
    texts = {key: said_text(named, key) for key in ("window", "note")}

    def fields(events: list[dict]) -> dict:
        coordinating(events)
        packages = {event["package"]: event for event in plan(events)}
        old = packages.get(name, {})
        kept = {one["branch"]: one for one in old.get("entries", [])}
        if dropping:
            missing = [name] if not old else [one["branch"] for one in entries if one["branch"] not in kept]
            if missing:
                raise ValueError(f"not in the plan: {', '.join(missing)}")
            for one in entries:
                del kept[one["branch"]]
            if not entries or not kept:
                return {"package": name, "drop": True}
        elif entries:
            kept = {**(kept if named.get("add") else {}), **{one["branch"]: one for one in entries}}
        for other in packages.values():
            if twice := [one["branch"] for one in other["entries"] if one["branch"] in kept and other["package"] != name]:
                raise ValueError(f"{', '.join(twice)} already in {other['package']}: plan --drop {other['package']} {' '.join(twice)}")
        if not kept:
            raise ValueError("a planned package names at least one branch")
        last = max((event.get("order", 0) for event in packages.values()), default=0)
        order = int(named["order"]) if "order" in named else old.get("order", last + 1)
        bake = True if named.get("bake") else False if named.get("no-bake") else old.get("bake", False)
        return {"package": name, "entries": list(kept.values()), "order": order, "bake": bake,
                "window": texts["window"] or old.get("window", ""), "note": texts["note"] or old.get("note", "")}

    return write("plan", fields, root=root)


def set_gate(named: dict, state: str, root: Path = ROOT, write=status_store.append) -> dict | None:
    known("landings", named)
    if state not in STATES:
        raise ValueError("landings open|closed --why=TEXT --send=TEXT")
    texts = {key: said_text(named, key) for key in ("why", "send")}
    if not all(texts.values()):
        raise ValueError("say --why and what a session must --send")

    def fields(events: list[dict]) -> dict:
        coordinating(events)
        return {"state": state, **texts}

    return write("landings", fields, root=root)
