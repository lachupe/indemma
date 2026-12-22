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
PAIR = r"\s*[ :,-]\s*(?:origin/)?([^\s@]+)\s*@\s*([0-9a-f]{7,40})\b"
ASKED = re.compile(r"\b(?:PLEASE\s+LAND|LAND\s+PLEASE)\b" + PAIR, re.I)
WITHDRAWN = re.compile(r"\bWITHDRAW\b(?:\s+PLEASE\s+LAND\b)?" + PAIR, re.I)


class Unlanded:
    def __init__(self, board: dict):
        self.tips = {branch["name"]: branch for branch in board["branches"]}
        self.graph = board.get("unlanded") or {}
        self.order = {sha: at for at, sha in enumerate(self.graph)}
        self.reached: dict[str, list[str]] = {}
        names = "|".join(re.escape(name) for name in sorted(self.tips, key=len, reverse=True))
        self.named = re.compile(rf"(?<![\w/.-])(?:origin/)?({names})(?![\w/-]|\.\w)") if names else None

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
            fits = [(at, name) for at, name in named if self.commit(name, match[0])]
            if fits:
                name = next((name for at, name in reversed(fits) if at < match.start()), fits[0][1])
                found[name] = self.newer(name, self.commit(name, match[0]), found.get(name))
        return found

    def exact(self, pattern: re.Pattern, text: str) -> dict[str, str]:
        return {match[1]: full for match in pattern.finditer(text) if (full := self.commit(match[1], match[2]))}

    def newer(self, name: str, one: str, other: str | None) -> str:
        commits = self.commits(self.tips[name]["sha"])
        return one if other is None or commits.index(one) <= commits.index(other) else other


def requests(board: dict, unlanded: Unlanded) -> dict[str, dict]:
    routes = {"coordinator"} | {event["session"].casefold() for event in board["events"]
                                if event.get("session") and event.get("role") == "coordinator"}
    asked: dict[str, list[tuple[str, dict]]] = {}
    for entry in status_messages.Messages(board["events"]).entries:
        if status_messages.recipient(entry) not in routes:
            continue
        text = entry.get("text", "")
        withdrawn = unlanded.exact(WITHDRAWN, text)
        for name in withdrawn:
            asked.pop(name, None)
        for name, sha in (unlanded.pairs(text) if entry.get("request") else unlanded.exact(ASKED, text)).items():
            if name not in withdrawn:
                asked.setdefault(name, []).append((sha, entry))
    found = {}
    for name, said in asked.items():
        newest = said[0][0]
        for sha, _ in said:
            newest = unlanded.newer(name, sha, newest)
        entries = [entry for sha, entry in said if sha == newest]
        found[name] = {"sha": newest, "entries": entries}
    return found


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


def planned_commits(events: list[dict]) -> list[str]:
    return list(dict.fromkeys(one["sha"] for package in plan(events) for one in package["entries"]))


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


def where(board: dict, found: dict[str, dict], now: datetime.datetime) -> dict:
    unlanded = Unlanded(board)
    asked, active = requests(board, unlanded), running(board["events"], now)
    landed = set(board.get("landed_plan", ()))
    places: dict[str, dict] = {}

    def place(name: str, state: str, sha: str, **more) -> dict:
        tip = unlanded.tips.get(name, {}).get("sha", "")
        after = unlanded.commits(tip or sha)
        history = found.get(name, {})
        return {"branch": name, "state": state, "sha": sha, "tip": tip, "moved": bool(tip) and tip != sha,
                "ahead": after.index(sha) if sha in after else None, "commits": len(after),
                "owner": owner(board, name, history, more.get("request")), **more}

    def package_of(name: str, sha: str) -> str:
        for package, event in active.items():
            for carrier in event.get("branches", []):
                carrier = carrier.removeprefix("origin/")
                if carrier == name or (carrier in unlanded.tips and sha in unlanded.commits(unlanded.tips[carrier]["sha"])):
                    return package or "without a name"
        return ""

    packages = []
    for event in plan(board["events"]):
        rows = []
        for one in event["entries"]:
            if one["sha"] in landed:
                continue
            request = next(iter(asked.get(one["branch"], {}).get("entries", [])), None)
            row = place(one["branch"], "planned", one["sha"], request=request, package=event["package"],
                        running=package_of(one["branch"], one["sha"]))
            rows.append(row)
            places.setdefault(one["branch"], row)
        if rows:
            packages.append({**event, "rows": rows})
    closed = {}
    for name, said in asked.items():
        if name in places:
            continue
        history = found.get(name, {})
        entries = [entry for entry in said["entries"] if entry.get("resolution", {}).get("state", "pending") in OPEN
                   and history.get("landed", {}).get("at", "") < entry["at"]]
        if not entries:
            closed[name] = said["entries"][-1].get("resolution", {}).get("state", "landed")
            continue
        package = package_of(name, said["sha"])
        if package:
            places[name] = place(name, "in a package", said["sha"], request=entries[0], package=package)
        else:
            last = history.get("package", {})
            fresh = [entry for entry in entries if entry["at"] > last.get("at", "")] or entries
            places[name] = place(name, "handed over", said["sha"], request=fresh[0])
    for name, tip in unlanded.tips.items():
        if name not in places and (package := package_of(name, tip["sha"])):
            places[name] = place(name, "in a package", tip["sha"], package=package)
    carriers = [(name, set(unlanded.commits(one["sha"]))) for name, one in places.items()]
    left = []
    unpushed = {branch["name"]: branch for branch in board.get("local_branches", []) if branch["name"] not in unlanded.tips}
    for name, tip in {**unlanded.tips, **unpushed}.items():
        if name in places:
            continue
        if inside := next((carrier for carrier, commits in carriers if tip["sha"] in commits), ""):
            places[name] = place(name, "inside", tip["sha"], inside=inside)
        elif (now.timestamp() - tip["committed"]) / 3600 <= RECENT_HOURS:
            places[name] = place(name, "not handed over", tip["sha"], committed=tip["committed"], closed=closed.get(name, ""),
                                 pushed=name not in unpushed)
            left.append(places[name])
    return {"places": places, "plan": packages, "running": sorted(filter(None, active)),
            "handed over": [one for one in places.values() if one["state"] == "handed over"],
            "not handed over": sorted(left, key=lambda one: -one["committed"])}


def moved(one: dict) -> str:
    if not one["tip"]:
        return "not on origin"
    if not one["moved"]:
        return ""
    more = f" (+{one['ahead']})" if one["ahead"] else " (rewritten)"
    return f"tip moved since: {one['tip'][:10]}{more}"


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


def set_plan(named: dict, words: list[str], root: Path = ROOT, write=status_store.append) -> dict | None:
    name, branches = (words[0], words[1:]) if words else ("", [])
    if not name or "@" in name or "/" in name:
        raise ValueError("name the package first: plan NAME BRANCH@SHA...")
    if "bake" in named and "no-bake" in named:
        raise ValueError("--bake or --no-bake, not both")
    dropping = bool(named.get("drop"))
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
        if not kept:
            raise ValueError("a planned package names at least one branch")
        last = max((event.get("order", 0) for event in packages.values()), default=0)
        order = int(named["order"]) if str(named.get("order", "")).isdigit() else old.get("order", last + 1)
        bake = True if named.get("bake") else False if named.get("no-bake") else old.get("bake", False)
        return {"package": name, "entries": list(kept.values()), "order": order, "bake": bake,
                "window": texts["window"] or old.get("window", ""), "note": texts["note"] or old.get("note", "")}

    return write("plan", fields, root=root)


def set_gate(named: dict, state: str, root: Path = ROOT, write=status_store.append) -> dict | None:
    if state not in STATES:
        raise ValueError("landings open|closed --why=TEXT --send=TEXT")
    texts = {key: said_text(named, key) for key in ("why", "send")}
    if not all(texts.values()):
        raise ValueError("say --why and what a session must --send")

    def fields(events: list[dict]) -> dict:
        coordinating(events)
        return {"state": state, **texts}

    return write("landings", fields, root=root)
