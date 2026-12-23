#!/usr/bin/env python3
"""The status board (FEAT.583, docs/manual/status-board.md): who works on what, what waits and what got lost.

    tools/status.py brief [ID] [--topic=NAME] [--no-fetch]
                                      goal order, latest topic handover, local ticket and decision links
    tools/status.py handoff --topic=NAME [--about=ID] [--continue] --done=TEXT --next=TEXT --blocked=TEXT
                                      publish the current topic handover as a board note
    tools/status.py capacity          provider limits from local usage reports, missing windows stay unknown
    tools/status.py board [--no-fetch] [--rows=N]
                                      the board: what waits on the user, ticket counts, machines, and each session's
                                      machine, topic, ticket and backlog
    tools/status.py page [--port=N] [--bind=ADDRESS] [--out=FILE]
                                      the board as a page: served on this machine (127.0.0.1:8583), or written once
    tools/status.py open [--port=N] [--browser]
                                      the page, served in the background when it is not running: prints the URL, and
                                      opens a window only with --browser
    tools/status.py answers           what the user answered, left to you or judged on the status page, that this
                                      session has not acknowledged
    tools/status.py priorities [--apply]
                                      the priorities the user set on the page that the records here do not carry yet;
                                      --apply writes them with `tools/task_index.py set ID --priority=PN`, published on
                                      the records branch at once
    tools/status.py event KIND [KEY=VALUE ...]
                                      one event of this machine (the tools call it; the branch and commit of the folder
                                      it runs in are added)
    tools/status.py hello [--role=ROLE] [--topics=A,B]
                                      what this session is: its role and the topics it leads
    tools/status.py session --state=STATE [--doing=TEXT] [--next=TEXT] [--blocked=TEXT]
                                      provider-neutral session heartbeat and explicit progress
    tools/status.py topic --topic=NAME --state=STATE [--done=TEXT] [--next=TEXT] [--blocked=TEXT]
                                      publish the current topic report
    tools/status.py resolve ID --state=done|blocked|working|superseded [TEXT]
                                      update an actionable request; acknowledgement only means read
    tools/status.py plan NAME [--bake|--no-bake] [--window=TEXT] [--order=N] [--note=TEXT] [--add] BRANCH[@SHA]...
    tools/status.py plan --drop NAME [BRANCH...] | plan --list
                                      the coordinator's planned packages; a branch leaves the plan when it lands
    tools/status.py landings [open|closed --why=TEXT --send=TEXT]
                                      whether landings are open, why, and what a session must send (the coordinator sets it)
    tools/status.py workers status | ready --topic=NAME | limit 0..10 | queue ID --topic=NAME
    tools/status.py service install|status|start|restart|stop [--root=CHECKOUT]
                                      persistent board service, independent of agent chats
    tools/status.py coordinator enable|pause|retry|status [--adapter=codex|command] [--root=CHECKOUT]
                                      explicitly assign or pause bounded coordinator dispatch
    tools/status.py serve [--port=N]
                                      serve the board and refresh shared state continuously
    tools/status.py say --to=WHO [--topic=TOPIC] [--about=ID] [--request] TEXT   (WHO: one session, a role or a machine;
                                      --to=all only with --alert, for main red or a gate freeze)
                                      a message to a session (its name), a role, a machine or `all`
    tools/status.py ask --to=WHO [--options='A|B|C'] [--topic=TOPIC] [--about=ID] TEXT
                                      ask a question; the first option is recommended
    tools/status.py answer ID TEXT     answer a question addressed to you
    tools/status.py decided ID TEXT    close a question to the user with the user's own words given elsewhere
                                      (a chat or another session); TEXT quotes them and says where
    tools/status.py reply ID TEXT      reply in the conversation
    tools/status.py comms [--no-fetch] [--topic=TOPIC] [--session=WHO]
                                      open questions, status reports and conversations
    tools/status.py inbox [--all]     open questions and recent unread messages (--all shows older broadcasts)
    tools/status.py ack ID... | --all this session has read its messages
    tools/status.py note --topic=TOPIC [--about=ID] TEXT
                                      this session's state note on a topic: what is done, what is next, what blocks
                                      (written at a clean point and before the session ends)
    tools/status.py notes [TOPIC]     the last note of each topic, or a topic's last five
    tools/status.py beat [--force]    this machine's snapshot: sessions, memory, disk, jobs, the package, the queue and
                                      the worktrees (the session hooks call it; at most once in two minutes); it
                                      prints this session's unread messages
    tools/status.py wait [--minutes=110]
                                      wait until a message addressed to this session arrives (not a broadcast), print
                                      it and end; this poll alone does not wake an idle agent
    tools/status.py sync [--quiet]    bring the state store in step with origin
    tools/status.py setup [--hooks]   clone the state store beside this checkout; --hooks adds the session hooks to the
                                      settings of the folder the sessions start in

The state store is the checkout of indemma-status beside this one (INDEMMA_STATUS_REPO names another). A tool that
runs in a repository whose origin is not the project's writes nothing.
"""
import datetime
import json
import os
import re
import select
import shutil
import socket
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(ROOT / "tools"))
import status_store as store  # noqa: E402
import status_messages  # noqa: E402
import status_wake  # noqa: E402
import status_harnesses
import status_capacity
import status_runtime
import ticket_ids

BEAT_SECONDS = 120
WORKTREES_SECONDS = 1800
HOOKS = ("SessionStart", "UserPromptSubmit", "Stop")
LISTS = ("branches", "topics", "of")
README = "# Indemma status\n\nEvents and machine snapshots written by the tools of the game's repository (tools/status.py there).\n"


def options(words: list[str]) -> tuple[dict, list[str]]:
    named, rest = {}, []
    for at, word in enumerate(words):
        if word == "--":
            rest.extend(words[at + 1:])
            break
        if word.startswith("--"):
            key, _, value = word[2:].partition("=")
            named[key] = value or True
        else:
            rest.append(word)
    return named, rest


def setup(named: dict) -> int:
    target = store.store_root()
    if not store.ready(target):
        done = subprocess.run(["git", "clone", "-q", store.store_url(), str(target)])
        if done.returncode != 0:
            return 1
    empty = not store.git(target, "rev-parse", "--verify", "-q", "HEAD").stdout.strip()
    if empty:
        (target / "README.md").write_text(README)
        store.git(target, "checkout", "-q", "-B", "main")
        store.commit(target, "README.md", "the state store")
    with store.locked(target):
        store.union_merge(target)
        store.union_tracked(target)
    if empty:
        pushed = store.git(target, "push", "-q", "-u", "origin", "main", timeout=90)
        if pushed.returncode != 0:
            print(f"status: the first push failed: {pushed.stderr.strip()}", file=sys.stderr)
            return 1
    print(f"status: the state store is at {target}")
    if named.get("service"):
        import status_service
        return status_service.install(named)
    if named.get("hooks"):
        settings = store.beside() / ".claude" / "settings.json"
        data = json.loads(settings.read_text()) if settings.is_file() else {}
        command = f"python3 {ROOT / 'tools/status.py'} beat"
        for name in HOOKS:
            entries = data.setdefault("hooks", {}).setdefault(name, [])
            if not any(command == h.get("command") for e in entries for h in e.get("hooks", [])):
                entries.append({"hooks": [{"type": "command", "command": command, "timeout": 20}]})
        settings.parent.mkdir(parents=True, exist_ok=True)
        settings.write_text(json.dumps(data, indent=2) + "\n")
        print(f"status: the session hooks {' and '.join(HOOKS)} are in {settings}")
    return 0


def event(words: list[str]) -> int:
    if not words or "=" in words[0]:
        print(__doc__, file=sys.stderr)
        return 2
    fields = dict(store.place())
    for word in words[1:]:
        key, _, value = word.partition("=")
        if value != "":
            fields[key] = [part for part in value.split(",") if part] if key in LISTS else value
    written = store.append(words[0], fields, root=os.getcwd())
    if written:
        print(f"status: {words[0]} noted")
    return 0


def alive(pid) -> bool:
    return str(pid).isdigit() and Path(f"/proc/{pid}").exists()


def sessions_here() -> list[dict]:
    now = store.now()
    found, issues = status_harnesses.discover(store.sessions_dir(), store.ours, alive, now.timestamp())
    for issue in issues:
        print(f"status: {issue}", file=sys.stderr)
    return status_runtime.sessions(store.read_events(), store.machine(), found, now)


def memory_free_gb() -> float | None:
    for line in Path("/proc/meminfo").read_text().splitlines():
        if line.startswith("MemAvailable:"):
            return round(int(line.split()[1]) / 1048576, 1)
    return None


def memory_total_gb() -> float | None:
    for line in Path("/proc/meminfo").read_text().splitlines():
        if line.startswith("MemTotal:"):
            return round(int(line.split()[1]) / 1048576, 1)
    return None


def boot() -> str:
    seconds = float(Path("/proc/uptime").read_text().split()[0])
    return store.stamp(store.now() - datetime.timedelta(seconds=seconds))


def started(pid: str) -> str:
    try:
        return Path(f"/proc/{pid}/stat").read_text().rsplit(")", 1)[1].split()[19]
    except (OSError, IndexError):
        return ""


def log_tail(path: Path) -> list[str]:
    try:
        with path.open("rb") as source:
            source.seek(max(0, os.fstat(source.fileno()).st_size - 32768))
            return source.read().decode(errors="replace").splitlines()
    except OSError:
        return []


def bake_step(lines):
    step = next((match for line in reversed(lines) if (match := BAKE_STEP.match(line))), None)
    return f"Baking · step {step[1]} {step[2]}" if step else ""


def package_phase(folder):
    steps = log_tail(folder / "steps.log")
    step = next((line for line in reversed(steps) if line.startswith("== ")), "")
    if "preflight:" in step:
        return "Preflight checks"
    if "land.sh --gate" not in step:
        return "Package preparation" if step else ""
    labels = {"land.sh: a bake is needed": "World bake requested",
              "land.sh: no bake needed": "No world bake needed",
              "quick_gate: landing selection": "Landing checks",
              "quick_gate: tests:": "Godot checks finished · gate continues",
              "quick_gate: python:": "Python checks reported",
              "quick_gate: PASSED": "Gate passed",
              "quick_gate: FAILED": "Gate failed",
              "land.sh: landed ": "Landed"}
    log = log_tail(folder / "land.log")
    phase = next((label for line in reversed(log) for marker, label in labels.items()
                  if line.startswith(marker)), "Landing checks")
    if phase == "World bake requested" or (phase == "Landing checks" and not any(line.startswith("quick_gate:") for line in log)):
        phase = bake_step(log) or phase
    if phase.startswith(("Godot", "Landing", "Python")) and any(line.startswith("land.sh: no bake needed") for line in log):
        phase += " · no world bake needed"
    return phase


BAKE_STEP = re.compile(r"^\[(\w+)\] ([^(]+?)\s*(?:\(|$)")
JOB_SHA = re.compile(r"--sha=([0-9a-f]{7,40})")
USUAL = {"package-": "package", "land-": "landing"}


def last_said(path: Path) -> str:
    try:
        with path.open("rb") as source:
            source.seek(max(0, os.fstat(source.fileno()).st_size - 4096))
            lines = source.read().decode(errors="replace").splitlines()
    except OSError:
        return ""
    return next((line.strip()[:200] for line in reversed(lines) if line.strip()), "")


def package_kind(home: Path) -> str:
    try:
        baked = "land.sh: a bake is needed" in (home / "land.log").read_text(errors="replace")
    except OSError:
        return "package without a bake"
    return "package with a bake" if baked else "package without a bake"


def package_began(home: Path) -> float:
    return min((one.stat().st_mtime for one in home.iterdir()), default=home.stat().st_mtime)


def usual_minutes(folder: Path) -> dict[str, int]:
    found: dict[str, list[float]] = {}
    for done in sorted(folder.glob("land-*.status"), key=lambda f: f.stat().st_mtime)[-50:]:
        try:
            said = done.read_text().split()
            start = int(done.with_suffix(".job").read_text().split()[2])
        except (OSError, ValueError, IndexError):
            continue
        if len(said) >= 3 and said[0] == "DONE" and said[1] == "0":
            found.setdefault("landing", []).append((int(said[2]) - start) / 60)
    packages = folder.parent / "packages"
    landed = [home for home in packages.glob("*/land.log") if "land.sh: landed" in home.read_text(errors="replace")[-20000:]]
    for log in sorted(landed, key=lambda f: f.stat().st_mtime)[-30:]:
        found.setdefault(package_kind(log.parent), []).append((log.stat().st_mtime - package_began(log.parent)) / 60)
    return {kind: int(sorted(values[-10:])[len(values[-10:]) // 2]) for kind, values in found.items() if values}


FIXES_SEEN: dict[tuple[str, str], list[str]] = {}


def fixes_of(revisions: list[str]) -> list[str]:
    def sha(revision: str) -> str:
        said = store.git(ROOT, "rev-parse", "--verify", "-q", f"{revision}^{{commit}}", timeout=5)
        return said.stdout.strip() if said.returncode == 0 else ""
    main = sha("origin/main") if revisions else ""
    ids: list[str] = []
    for tip in filter(None, map(sha, revisions if main else [])):
        if (main, tip) not in FIXES_SEEN:
            said = store.git(ROOT, "log", "--format=%(trailers:key=Fixes,valueonly,separator=%x20)", f"{main}..{tip}",
                             timeout=5)
            if said.returncode != 0:
                continue
            FIXES_SEEN[(main, tip)] = ticket_ids.TICKET.findall(said.stdout)
        ids += FIXES_SEEN[(main, tip)]
    return list(dict.fromkeys(ids))


def preview_phase(job, log, began):
    said = job.get("said", "")
    if said.startswith("[land]"):
        output = next((line.split(" (the client", 1)[0].removeprefix("preview_bake: output ")
                       for line in log_tail(log) if line.startswith("preview_bake: output ")), "")
        if output:
            land = Path(output) / "logs/land.log"
            try:
                if land.is_file() and land.stat().st_mtime >= began:
                    return bake_step(log_tail(land)) or "Baking · preview land"
            except OSError:
                pass
    if said.startswith("[capture]"):
        return "Preview capture"
    if said.startswith(("[verify]", "[world_verify]", "[smoke]")):
        return "Testing preview"
    if not said.startswith(("preview_bake: timings:", "preview_bake: VERDICT:")) and any(
        line.startswith("[verify]") for line in log_tail(log)
    ):
        return "Testing preview"
    if said.startswith(("    done in ", "done in ", "preview_bake: timings:", "preview_bake: VERDICT:")):
        return "Finishing preview"
    if match := BAKE_STEP.match(said):
        return f"Baking · preview {match[1]}"
    return "Preparing preview"


def preview_launcher(pid, launchers):
    seen = set()
    while pid not in seen and pid not in ("0", "1"):
        seen.add(pid)
        try:
            pid = Path(f"/proc/{pid}/stat").read_text().rsplit(")", 1)[1].split()[1]
        except (OSError, IndexError):
            return None
        if pid in launchers:
            return launchers[pid]
    return None


def jobs_here() -> list[dict]:
    folder = Path(os.environ["JOBS_DIR"]) if os.environ.get("JOBS_DIR") else store.storage() / "jobs"
    running = []
    preview_launchers = {}
    previews = []
    for record in sorted(folder.glob("*.job")):
        if record.with_suffix(".status").exists():
            continue
        try:
            words = record.read_text().split(None, 4)
        except (OSError, UnicodeError):
            continue
        if len(words) < 3 or not words[0].isdecimal() or not words[2].isdecimal() or started(words[0]) != words[1]:
            continue
        job = {"name": record.stem, "minutes": int((store.now().timestamp() - int(words[2])) // 60),
               "what": (words[4].strip() if len(words) > 4 else "").replace(str(Path.home()), "~"), "waiting": False}
        try:
            owner = record.with_suffix(".who").read_text().splitlines()
        except (OSError, UnicodeError):
            owner = []
        if len(owner) == 3 and owner[0].split() == words[:3] and owner[1]:
            job.update(session=owner[1], folder=owner[2])
        try:
            queued = (folder / "queue" / record.stem).read_text().split()
        except (OSError, UnicodeError):
            queued = []
        if len(queued) == 4 and queued[0].isdecimal() and queued[1:3] == words[:2]:
            job["waiting"] = queued[3] == "waiting"
            if len(queued[0]) == 19:
                queued_at = int(queued[0]) / 1e9
                try:
                    running_at = (folder / "queue" / record.stem).stat().st_mtime
                except OSError:
                    running_at = None
                if job["waiting"]:
                    job["wait_seconds"] = max(0, int(store.now().timestamp() - queued_at))
                elif running_at and running_at >= queued_at:
                    job["wait_seconds"] = int(running_at - queued_at)
                    job["run_seconds"] = max(0, int(store.now().timestamp() - running_at))
        if job.get("folder") == "mume3d":
            try:
                cwd = os.readlink(f"/proc/{words[0]}/cwd")
                if Path(cwd).name == job["folder"] and store.ours(cwd):
                    branch = store.git(cwd, "branch", "--show-current", timeout=3).stdout.strip()
                    if branch:
                        job["branch"] = branch
            except OSError:
                pass
        if re.fullmatch(r"package-[A-Za-z0-9][A-Za-z0-9_.-]*", record.stem) and "land_package" in job["what"]:
            job["phase"] = package_phase(folder.parent / "packages" / record.stem[8:])
            try:
                job["branches"] = (folder.parent / "packages" / record.stem[8:] / "merged").read_text().split()
            except OSError:
                pass
            job["fixes"] = fixes_of([f"origin/{branch}" for branch in job.get("branches", [])])
        if len(words) > 3 and (said := last_said(Path(words[3]))):
            job["said"] = said.replace(str(Path.home()), "~")
        if sha := JOB_SHA.search(job["what"]):
            job["sha"] = sha[1]
            job["fixes"] = fixes_of([sha[1]])
        if re.search(r"(?:^|[/ ])preview_bake[.]sh(?: |$)", job["what"]):
            preview_launchers[words[0]] = job
            job["phase"] = preview_phase(job, Path(words[3]), int(words[2]))
        elif record.stem.startswith("preview-") and job["what"].partition(" ")[0] == "preview_bake":
            previews.append((words[0], job))
        running.append(job)
    for pid, child in previews:
        parent = preview_launcher(pid, preview_launchers)
        if parent:
            parent["preview_job"] = child["name"]
            running.remove(child)
    usual = usual_minutes(folder)
    for job in running:
        if job.get("phase") and job["name"].startswith("package-"):
            home = folder.parent / "packages" / job["name"][8:]
            if home.is_dir():
                job["minutes"] = int((store.now().timestamp() - package_began(home)) // 60)
            kind = package_kind(home)
        else:
            kind = "landing" if job["name"].startswith("land-") else ""
        if kind in usual:
            job["usual_minutes"] = usual[kind]
            job["usual_kind"] = kind
    return sorted(running, key=lambda j: j["minutes"])


def godot_kind(words: list[str]) -> str:
    line = " ".join(words)
    script = next((words[i + 1] for i, word in enumerate(words[:-1]) if word == "--script"), "")
    if "--import" in words:
        return "import"
    if "capture" in line or "shots" in line:
        return "screenshots"
    if "bake" in script or "found" in script:
        return "bake"
    return "tests" if script.startswith("tests/") else "game" if not script else "tool"


def godots_here() -> list[dict]:
    found = []
    ticks = os.sysconf("SC_CLK_TCK")
    up = float(Path("/proc/uptime").read_text().split()[0])
    for folder in Path("/proc").iterdir():
        if not folder.name.isdigit():
            continue
        try:
            if not os.path.basename(os.readlink(folder / "exe")).startswith("Godot"):
                continue
            words = (folder / "cmdline").read_bytes().decode(errors="replace").split("\0")
            pages = int((folder / "statm").read_text().split()[1])
            began = int((folder / "stat").read_text().rsplit(")", 1)[1].split()[19]) / ticks
        except (OSError, IndexError, ValueError):
            continue
        named = {word: words[i + 1] for i, word in enumerate(words[:-1]) if word in ("--path", "--script")}
        tests = next((Path(word.split("=", 1)[1]).parent.parent.name for word in words if word.startswith("--tests=")), "")
        found.append({"kind": godot_kind(words), "folder": Path(named.get("--path", "")).name, "what": Path(named.get("--script", "")).name or tests,
                      "run": tests, "minutes": int((up - began) // 60), "gb": round(pages * os.sysconf("SC_PAGE_SIZE") / 2**30, 1)})
    return sorted(found, key=lambda g: -g["minutes"])


def age_minutes(pid: str) -> int:
    ticks = os.sysconf("SC_CLK_TCK")
    try:
        began = int(Path(f"/proc/{pid}/stat").read_text().rsplit(")", 1)[1].split()[19]) / ticks
    except (OSError, IndexError, ValueError):
        return 0
    return int((float(Path("/proc/uptime").read_text().split()[0]) - began) // 60)


def command_of(pid: str) -> str:
    try:
        words = Path(f"/proc/{pid}/cmdline").read_bytes().decode(errors="replace").split("\0")
    except OSError:
        return ""
    return " ".join(Path(word).name if word.startswith("/") else word for word in words if word)[:110]


def age_of(pid: str) -> int:
    try:
        ticks = int(started(pid)) / os.sysconf("SC_CLK_TCK")
        return max(0, int(float(Path("/proc/uptime").read_text().split()[0]) - ticks))
    except (OSError, ValueError):
        return 0


def slot_ids(folder: Path, locks: str) -> list[int]:
    return sorted(slot_holds(folder, locks))


def slot_holds(folder: Path, locks: str) -> dict[int, str]:
    slots = {}
    for path in folder.glob("slot.*"):
        if not path.suffix[1:].isdigit():
            continue
        try:
            file = path.stat()
        except OSError:
            continue
        slots[(os.major(file.st_dev), os.minor(file.st_dev), file.st_ino)] = int(path.suffix[1:])
    held = {}
    for line in locks.splitlines():
        words = line.split()
        if len(words) < 6 or words[1] != "FLOCK":
            continue
        try:
            major, minor, inode = words[5].split(":")
            held[(int(major, 16), int(minor, 16), int(inode))] = words[4]
        except ValueError:
            continue
    return {slots[key]: held[key] for key in slots.keys() & held.keys()}


def slot_occupancy(folder: Path, locks: str) -> int:
    return len(slot_ids(folder, locks))


def slot_command(pid):
    command = command_of(pid)
    return command.partition("godot_slot.sh ")[2].removeprefix("-- ") or command or "Command unavailable"


def recent_slot_runs(folder: Path) -> list[dict]:
    try:
        with (folder / "runs.log").open("rb") as stream:
            stream.seek(max(0, stream.seek(0, os.SEEK_END) - 8192))
            lines = stream.read().decode(errors="replace").splitlines()
    except OSError:
        return []
    runs = []
    for line in reversed(lines):
        match = re.fullmatch(r"(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d) waited=\S+ ran=(\d+(?:\.\d+)?) code=(\d+) .* cmd=(.+)", line)
        if match:
            runs.append({"at": match[1], "seconds": float(match[2]), "code": int(match[3]), "what": match[4]})
            if len(runs) == 5:
                break
    return runs


def slots_here() -> dict:
    folder = Path(store.git(ROOT, "rev-parse", "--path-format=absolute", "--git-common-dir").stdout.strip()) / "godot-slots"
    try:
        said = subprocess.run([str(ROOT / "tools/godot_slot.sh"), "--limit"], capture_output=True, text=True, timeout=10).stdout.split()
    except subprocess.TimeoutExpired:
        said = []
    holders, waits = [], []
    holds = slot_holds(folder, Path("/proc/locks").read_text())
    held = sorted(holds)
    limit = int(said[0]) if said and said[0].isdigit() else None
    now = store.now().timestamp()
    for charge in sorted(folder.glob("charge.*")):
        try:
            if not charge.suffix[1:].isdigit() or int(charge.suffix[1:]) not in held:
                continue
            words = charge.read_text().split()
            began = charge.stat().st_mtime
        except OSError:
            continue
        if len(words) >= 2 and started(words[0]) == words[1]:
            seconds = max(0, int(now - began))
            holders.append({"slot": int(charge.suffix[1:]), "minutes": seconds // 60, "seconds": seconds,
                            "gb": float(words[2]) if len(words) > 2 else 0.0, "what": slot_command(words[0])})
    charged = {holder["slot"] for holder in holders}
    for index in held:
        if index not in charged:
            seconds = age_of(holds[index])
            holders.append({"slot": index, "minutes": seconds // 60, "seconds": seconds, "gb": 0.0,
                            "what": slot_command(holds[index]), "exclusive": True})
    if limit:
        held = [index for index in held if index < limit]
        holders = [holder for holder in holders if holder["slot"] < limit]
    queue = folder / "queue"
    for ticket in queue.iterdir() if queue.is_dir() else []:
        try:
            if ticket.name.startswith("."):
                continue
            words = ticket.read_text().split()
            entered = ticket.stat().st_mtime
        except OSError:
            continue
        if len(words) >= 2 and started(words[0]) == words[1]:
            waits.append({"seconds": max(0, int(now - entered)), "what": slot_command(words[0])})
    waits.sort(key=lambda w: -w["seconds"])
    return {"limit": limit, "occupied": len(held), "held": held, "recent": recent_slot_runs(folder),
            "waiting": len(waits), "waiters": waits, "longest_wait": waits[0]["seconds"] // 60 if waits else 0,
            "holders": sorted(holders, key=lambda h: -h["minutes"])}


def worktrees_here() -> list[dict]:
    listed = store.git(ROOT, "worktree", "list", "--porcelain").stdout.split("\n\n")
    found = []
    for block in listed:
        fields = dict(line.split(" ", 1) for line in block.splitlines() if " " in line)
        if "worktree" not in fields or not Path(fields["worktree"]).is_dir():
            continue
        folder = fields["worktree"]
        dirty = len(store.git(folder, "status", "--porcelain", "--untracked-files=no").stdout.splitlines())
        committed = store.git(folder, "log", "-1", "--format=%ct").stdout.strip()
        found.append({"name": Path(folder).name, "branch": fields.get("branch", "").removeprefix("refs/heads/") or "detached",
                      "sha": fields.get("HEAD", "")[:10], "dirty": dirty, "committed": int(committed or 0)})
    return found


def unread_here(target: Path) -> list[dict]:
    now = store.now()
    events = store.read_events(target)
    return status_messages.unread(events, status_messages.me(events), now)


def inbox(target: Path, brief: bool = False) -> int:
    found = unread_here(target)
    if brief and found:
        for line in status_wake.turn_lines(found, store.now(), None):
            print(line)
        return 0
    questions = [m for m in found if m.get("type") == "question"]
    unread = [m for m in found if m.get("type") != "question"]
    if questions:
        print(f"status: {len(questions)} open question(s); use `tools/status.py answer ID TEXT`")
        for question in questions:
            print(f"  {status_messages.line(question)}")
            for choice in status_messages.option_lines(question):
                print(f"    {choice}")
    if unread:
        print(f"status: {len(unread)} unread message(s); use `tools/status.py ack ID...` after reading")
        for message in unread:
            print(f"  {status_messages.line(message)}")
    elif not questions:
        print("status: no unread message")
    return 0


def field(named: dict, key: str) -> str:
    value = named.get(key)
    return value.strip() if isinstance(value, str) else ""


def say(named: dict, rest: list[str], question: bool = False) -> int:
    text = " ".join(rest).strip()
    to = field(named, "to")
    if not text or not to:
        print(__doc__, file=sys.stderr)
        return 2
    choices = None
    if question:
        choices = [choice.strip() for choice in field(named, "options").split("|")] if "options" in named else []
        if any(not choice for choice in choices):
            print("status: use --options='A|B|C' with nonempty options", file=sys.stderr)
            return 2
    if named.get("alert") and to.casefold() != status_messages.EVERYONE:
        print("status: --alert goes with --to=all only", file=sys.stderr)
        return 2
    if to.casefold() == status_messages.EVERYONE and not named.get("alert") and store.session()["session"]:
        print("status: no broadcasts (ADR 0411). Status and landing news: `tools/status.py note --topic=TOPIC TEXT`; "
              "news for a ticket or branch: --to its owner session; main red or a gate freeze only: --to=all --alert", file=sys.stderr)
        return 2
    try:
        send_to, label = status_messages.route(to)
    except LookupError:
        print(f"status: no session, role or machine is called {to!r} now; receivers: {', '.join(status_messages.receivers())}, "
              "or a session id (8 characters or whole)", file=sys.stderr)
        return 2
    except ValueError as error:
        print(f"status: {error}", file=sys.stderr)
        return 2
    written = status_messages.post(send_to, text, field(named, "topic"), field(named, "about"), choices, root=ROOT,
                                   request=bool(named.get("request")), named=label, alert=bool(named.get("alert")))
    if not written:
        return 1
    print(f"status: {'question' if question else 'message'} {written['id']} to {to}{f' ({send_to})' if label else ''}")
    return 0


def respond(kind: str, rest: list[str]) -> int:
    parent, *words = rest or [""]
    text = " ".join(words).strip()
    if not parent or not text:
        print(__doc__, file=sys.stderr)
        return 2
    try:
        written = status_messages.respond(kind, parent, text, root=ROOT)
    except ValueError as error:
        print(f"status: {error}", file=sys.stderr)
        return 1
    if not written:
        return 1
    print(f"status: {kind} {written['id']} to {parent}")
    return 0


def answers(target: Path) -> int:
    found = status_messages.answers_of(unread_here(target))
    if not found:
        print("status: no unread answer")
        return 0
    print(f"status: {len(found)} unread answer(s) of the user; act on them, then `tools/status.py ack ID...`")
    for one in found:
        print(f"  {status_messages.line(one)}")
    return 0


def priorities(named: dict) -> int:
    import status_priority
    import task_index

    store.sync()
    rows = task_index.load()
    found = status_priority.to_apply(task_index.by_id(rows).events(store.read_events(store.store_root())), rows)
    if not found:
        print("status: every priority the user set on the page is in the records here")
        return 0
    print(f"status: {len(found)} priority(ies) the user set on the page, not in the records here")
    for one in found:
        print(f"  {one['ticket']} {one['from']} -> {one['priority']} ({one['id']})")
    if not named.get("apply"):
        print("status: `tools/status.py priorities --apply` writes them into the records")
        return 0
    sys.stdout.flush()
    for one in found:
        done = subprocess.run([sys.executable, str(ROOT / "tools/task_index.py"), "set", one["ticket"], f"--priority={one['priority']}"])
        if done.returncode:
            return done.returncode
    status_messages.ack([one["id"] for one in found if one["id"]], root=ROOT)
    print("status: written on the records branch")
    return 0


def reachable(bind: str, port: int) -> bool:
    with socket.socket() as probe:
        probe.settimeout(1)
        return probe.connect_ex((bind, port)) == 0


def open_page(named: dict) -> int:
    import status_page
    import time
    port = int(named.get("port", status_page.PORT))
    url = f"http://{status_page.BIND}:{port}/"
    if not reachable(status_page.BIND, port):
        import status_service
        installed = subprocess.run(["systemctl", "--user", "is-enabled", status_service.UNIT], capture_output=True).returncode == 0
        if installed:
            if status_service.command("start", named):
                return 1
        else:
            print("status: install the persistent board first: tools/status.py service install", file=sys.stderr)
            return 1
        for _ in range(40):
            if reachable(status_page.BIND, port):
                break
            time.sleep(0.25)
        else:
            print(f"status: the page did not start; see the service journal", file=sys.stderr)
            return 1
    print(url)
    if named.get("browser"):
        subprocess.Popen(["xdg-open", url], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return 0


def comms(named: dict) -> int:
    if not named.get("no-fetch"):
        ok, message = store.sync()
        if not ok:
            print(f"status: {message}", file=sys.stderr)
    messages = status_messages.Messages(store.read_events())
    topic, session = field(named, "topic").casefold(), field(named, "session").casefold()
    for label, entries in (("open questions", messages.open_questions()), ("status reports", messages.reports()),
                           ("conversations", messages.conversations())):
        selected = [e for e in entries if (not topic or status_messages.topic_of(e).casefold() == topic)
                    and (not session or session in {status_messages.sender_of(e).casefold(), e.get("session", "").casefold()})]
        print(f"== {label}: {len(selected)}")
        for entry in selected:
            print(f"  [{status_messages.topic_of(entry)}]")
            print("\n".join(status_messages.thread_lines(entry)))
    return 0


def handoff(named: dict, rest: list[str]) -> int:
    import session_brief
    import status_board
    keys = ("topic", "done", "next", "blocked")
    if rest or set(named) - {*keys, "about", "continue"} or not all(field(named, key) for key in keys):
        print("usage: tools/status.py handoff --topic=NAME [--about=ID] [--continue] --done=TEXT --next=TEXT --blocked=TEXT", file=sys.stderr)
        return 2
    try:
        tracks = status_board.tracks((ROOT / status_board.GOALS).read_text(), [])
        topic = session_brief.topic_name(tracks, field(named, "topic"))
    except ValueError as error:
        print(error, file=sys.stderr)
        return 2
    about = field(named, "about")
    if "about" in named and not status_board.TICKET.fullmatch(about):
        print("status: --about needs one ticket ID", file=sys.stderr)
        return 2
    text = " · ".join(f"{key.title()} — {field(named, key)}" for key in keys[1:])
    if len(text) > 600:
        print("status: shorten the handover to 600 characters including labels. Put evidence in the ticket.", file=sys.stderr)
        return 2
    fields = {**store.place(ROOT), **status_messages.author(), "id": status_messages.ident(),
              "topic": topic, "about": about, "text": text, "handoff": True,
              **{key: field(named, key) for key in keys[1:]}}
    if named.get("continue"):
        if named["continue"] is not True or status_board.blocker(fields):
            print("status: --continue requires an unblocked handover", file=sys.stderr)
            return 2
        fields["resume"] = True
    if not store.append("note", fields, root=ROOT):
        return 1
    print(f"Recorded {topic} handover {fields['id']}")
    return 0


def landings(command: str, named: dict, rest: list[str]) -> int:
    import status_board
    import status_landings
    if not rest and not set(named) - {"list", "no-fetch"}:
        data, now = status_board.collect(fetch=not named.get("no-fetch")), store.now()
        shown = status_board.plan_lines(status_board.named_places(data, now), now) if command == "plan" else [status_landings.gate_line(data, now)]
        print("\n".join(shown))
        return 0
    try:
        written = status_landings.set_plan(named, rest) if command == "plan" else status_landings.set_gate(named, " ".join(rest))
    except ValueError as error:
        print(f"status: {error}", file=sys.stderr)
        return 2
    return 0 if written else 1


def note(named: dict, rest: list[str]) -> int:
    text = " ".join(rest).strip()
    topic = field(named, "topic")
    if not text or not topic:
        print(__doc__, file=sys.stderr)
        return 2
    fields = {**status_messages.author(), "id": status_messages.ident(), "topic": topic, "text": text, "about": field(named, "about")}
    return 0 if store.append("note", fields, root=ROOT) else 1


def notes(rest: list[str]) -> int:
    import status_board
    events = store.read_events(store.store_root())
    found = status_board.notes_of(events)
    chosen = {rest[0]: found.get(rest[0], [])} if rest else found
    for topic, said in sorted(chosen.items()):
        print(topic)
        for one in said[-5:] if rest else said[-1:]:
            print(f"  {status_board.clock(one['at'])} {one.get('name') or one.get('session', '')[:8] or one['machine']}: {one.get('text', '')}")
    if not any(chosen.values()):
        print("status: no note yet")
    return 0


def ack(named: dict, rest: list[str]) -> int:
    target = store.store_root()
    ids = [m["id"] for m in unread_here(target) if m.get("type") != "question"] if named.get("all") else rest
    if not ids:
        print("status: nothing to acknowledge")
        return 0
    return 0 if status_messages.ack(ids, root=ROOT) else 1


def hook_input() -> dict:
    if sys.stdin.isatty() or not select.select([sys.stdin], [], [], 0)[0]:
        return {}
    try:
        said = json.loads(sys.stdin.read() or "{}")
    except ValueError:
        return {}
    if not isinstance(said, dict):
        return {}
    if said.get("session_id") and not os.environ.get("CLAUDE_CODE_SESSION_ID"):
        os.environ["CLAUDE_CODE_SESSION_ID"] = str(said["session_id"])
    return said


def beat(named: dict) -> int:
    said = hook_input()
    target = store.store_root()
    if not store.live(ROOT) or not store.ready(target):
        return 0
    session = store.session()["session"]
    if session:
        status_runtime.report({key: value for key, value in named.items() if key in status_runtime.FIELDS}, root=ROOT, write=store.append)
    found = unread_here(target)
    waiting = True if status_wake.controller_wakes() else status_wake.waiting(target, session) if session else None
    if said.get("hook_event_name") == "Stop":
        reason = "" if said.get("stop_hook_active") else status_wake.stop_reason(found, bool(waiting))
        if reason:
            print(json.dumps({"decision": "block", "reason": reason}))
    else:
        now = store.now()
        for text in status_wake.turn_lines(found, now, waiting):
            print(text)
        shown = [one["id"] for one in status_wake.recent_broadcasts(found, now) if one.get("type") != "question"]
        if session and shown:
            status_messages.ack(shown, root=ROOT)
    mine = target / "machines" / f"{store.machine()}.json"
    last = json.loads(mine.read_text()) if mine.is_file() else {}
    since = (store.now() - store.moment(last["at"])).total_seconds() if last.get("at") else None
    if since is not None and since < BEAT_SECONDS and not named.get("force"):
        return 0
    store.put_machine(complete_snapshot(last, bool(named.get("force"))), target)
    return 0


def complete_snapshot(last: dict | None = None, force: bool = False) -> dict:
    if last is None:
        mine = store.store_root() / "machines" / f"{store.machine()}.json"
        last = json.loads(mine.read_text()) if mine.is_file() else {}
    snapshot = snapshot_now()
    stale = not last.get("worktrees_at") or (store.now() - store.moment(last["worktrees_at"])).total_seconds() > WORKTREES_SECONDS
    if stale or force:
        snapshot["worktrees"], snapshot["worktrees_at"] = worktrees_here(), snapshot["at"]
    else:
        snapshot["worktrees"], snapshot["worktrees_at"] = last.get("worktrees", []), last["worktrees_at"]
    return snapshot


def place() -> str:
    from bake.shared import paths
    return "the edit machine" if paths.machine("TEST_HOST", "") else "the test machine"


def snapshot_now() -> dict:
    storage = store.storage()
    package = subprocess.run([str(ROOT / "tools/godot_slot.sh"), "--package-status"], capture_output=True, text=True)
    import landing_queue
    jobs = jobs_here()
    sessions = status_runtime.sessions(store.read_events(), store.machine(), sessions_here(), store.now(), jobs)
    return {"at": store.stamp(), "machine": store.machine(), "place": place(), "boot": boot(), "memory_free_gb": memory_free_gb(),
                "disk_free_gb": round(shutil.disk_usage(storage).free / 2**30),
                "memory_total_gb": memory_total_gb(), "disk_total_gb": round(shutil.disk_usage(storage).total / 2**30),
                "load": round(os.getloadavg()[0], 1), "cores": os.cpu_count() or 1,
                "godots": godots_here(), "slots": slots_here(), "capacity": status_capacity.snapshot(store.ours), "sessions": sessions, "jobs": jobs,
                "package": package.stdout.strip().splitlines()[0] if package.returncode == 0 and package.stdout.strip() else "",
                "queue": landing_queue.waiting(storage / "landing-queue.txt")}


def board(named: dict, only_lost: bool = False) -> int:
    if only_lost:
        return 0
    import status_board
    data = status_board.collect(fetch=not named.get("no-fetch"))
    print(status_board.render(data, store.now(), rows=int(named.get("rows", 8))))
    return 0


def page(named: dict) -> int:
    import status_accept
    import status_board
    import status_page
    import status_priority
    import status_transcript
    from bake.shared import paths

    rows = int(named.get("rows", 12))

    def collect() -> dict:
        board = status_board.collect(fetch=not named.get("no-fetch"))
        board["main_graph"] = store.git(ROOT, "rev-list", "--parents", "origin/main").stdout
        return {**board, "accept": status_accept.collect(ROOT, board["records"])}

    if isinstance(named.get("out"), str):
        data = collect()
        Path(named["out"]).write_text(status_page.page(data, store.now(), rows), encoding="utf-8")
        return 0
    bind, port = str(named.get("bind", status_page.BIND)), int(named.get("port", status_page.PORT))
    def live(board: dict) -> dict:
        if named.get("service"):
            import status_service
            target = store.store_root() / "machines" / f"{store.machine()}.json"
            mine = json.loads(target.read_text()) if target.is_file() else {}
            if mine:
                mine.update(slots=slots_here(), slots_at=store.stamp(), jobs=jobs_here())
            machines = [mine, *(m for m in board["machines"] if m["machine"] != mine.get("machine"))] if mine else board["machines"]
            return {**board, "machines": machines, "events": ticket_ids.ById(board["records"]).events(store.read_events()), "service": status_service.health()}
        mine = snapshot_now()
        kept = next((m for m in board["machines"] if m["machine"] == mine["machine"]), {})
        mine["worktrees"], mine["worktrees_at"] = kept.get("worktrees", []), kept.get("worktrees_at", "")
        return {**board, "machines": [mine, *(m for m in board["machines"] if m["machine"] != mine["machine"])]}

    storage = store.storage()
    cache = storage / "status-pictures"
    pictures = lambda name: status_accept.picture_bytes(name, Path(paths.keep()), cache, paths.machine("TEST_HOST", ""))
    acting = lambda data, accepted, write: status_accept.act(data, accepted, storage, write=write)
    transcripts = status_transcript.Transcripts(store.machine(), store.sessions_dir().parent, paths.machine("TEST_HOST", ""))
    import status_service
    import status_dispatch
    run_folder = status_dispatch.folder() if named.get("service") and bind == "127.0.0.1" else None
    source = status_page.Source(run_folder=run_folder, collect=collect, rows=rows, live=live, act=acting, pictures=pictures, say=status_page.send,
                                prioritize=status_priority.request, transcripts=transcripts, health=status_service.health)
    served = status_page.server(source, bind, port)
    print(f"status: the board is at http://{bind}:{served.server_address[1]}/ (Ctrl-C ends it)", flush=True)
    try:
        served.serve_forever()
    except KeyboardInterrupt:
        pass
    return 0


def main(argv: list[str]) -> int:
    if not argv:
        print(__doc__, file=sys.stderr)
        return 2
    command, words = argv[0], argv[1:]
    named, rest = options(words)
    if command not in ("event", "beat"):
        import records
        records.fresh(ROOT)
    if command == "report":
        print("status: journal reports are disabled")
        return 0
    if command == "workers":
        import status_workers
        try:
            return status_workers.command(rest[0] if rest else "status", named, rest[1:])
        except (ValueError, OSError) as error:
            print(f"status: {error}", file=sys.stderr)
            return 1
    if command == "capacity":
        import status_providers
        for name, data in status_providers.scan().items():
            print(status_capacity.describe(name, data, store.now().timestamp()))
        return 0
    if command == "coordinator":
        import status_dispatch
        try:
            return status_dispatch.configure(rest[0] if rest else "status", named)
        except (ValueError, OSError) as error:
            print(f"status: {error}", file=sys.stderr)
            return 2
    if command in ("service", "serve"):
        import status_service
        try:
            return status_service.serve(named) if command == "serve" else status_service.command(rest[0] if rest else "status", named)
        except (ValueError, OSError, subprocess.CalledProcessError) as error:
            print(f"status: {error}", file=sys.stderr)
            return 1
    if command == "session":
        try:
            written = status_runtime.report(named)
        except ValueError as error:
            print(f"status: {error}", file=sys.stderr)
            return 2
        return 0 if written else 1
    if command == "topic":
        topic = field(named, "topic")
        if not topic or named.get("state", "unknown") not in status_runtime.TOPIC_STATES:
            print("status: topic requires --topic=NAME and a valid --state", file=sys.stderr)
            return 2
        fields = {key: named[key] for key in ("topic", "state", "done", "doing", "next", "blocked", "about") if key in named}
        if any(len(str(value)) > 600 for value in fields.values()):
            print("status: each report field must fit in 600 characters", file=sys.stderr)
            return 2
        fields.update(id=status_messages.ident(), text="\n".join(f"{key.capitalize()}: {fields[key]}" for key in
                      ("state", "done", "doing", "next", "blocked") if fields.get(key)), **store.place())
        return 0 if store.append("topic", fields, root=ROOT) else 1
    if command == "resolve":
        try:
            written = status_messages.resolve(rest[0] if rest else "", field(named, "state"), " ".join(rest[1:]), root=ROOT)
        except ValueError as error:
            print(f"status: {error}", file=sys.stderr)
            return 2
        return 0 if written else 1
    if command in ("plan", "landings"):
        return landings(command, named, rest)
    if command == "notify":
        if len(rest) != 2 or not all(rest) or set(named) - {"report"}:
            print("usage: tools/status.py notify [--report] TOPIC TEXT", file=sys.stderr)
            return 2
        return 0 if status_messages.notify(*rest, root=ROOT, report=bool(named.get("report"))) else 1
    if command == "event":
        return event(words)
    if command == "hello":
        fields = {"role": named.get("role", ""), "topics": [t.strip() for t in str(named.get("topics", "")).split(",") if t.strip() and t != "True"],
                  "name": named.get("name", ""), "harness": named.get("harness") or status_harnesses.current(),
                  "wake": named.get("wake", "manual")}
        store.append("hello", fields, root=ROOT)
        return 0
    if command in ("say", "ask"):
        return say(named, rest, question=command == "ask")
    if command in ("answer", "reply", "decided"):
        return respond(command, rest)
    if command == "comms":
        return comms(named)
    if command == "handoff":
        return handoff(named, rest)
    if command == "note":
        return note(named, rest)
    if command == "notes":
        store.sync()
        return notes(rest)
    if command == "brief":
        import session_brief
        if set(named) - {"topic", "no-fetch"} or len(rest) > 1 or ("topic" in named and not field(named, "topic")):
            print("usage: tools/status.py brief [ID] [--topic=NAME] [--no-fetch]", file=sys.stderr)
            return 2
        events = []
        if rest or "topic" in named:
            if "no-fetch" not in named:
                ok, reason = store.sync()
                if not ok:
                    print(f"status: local handovers only ({reason})", file=sys.stderr)
            else:
                print("status: local handovers only", file=sys.stderr)
            events = store.read_events()
        try:
            print("\n".join(session_brief.brief(ROOT, *rest, topic=field(named, "topic"), events=events)))
        except ValueError as error:
            print(error, file=sys.stderr)
            return 1
        return 0
    if command == "inbox":
        ok, reason = store.sync()
        if not ok:
            print(f"status: showing local messages only ({reason})", file=sys.stderr)
        return inbox(store.store_root(), brief=not named.get("all"))
    if command == "answers":
        store.sync()
        return answers(store.store_root())
    if command == "open":
        return open_page(named)
    if command == "priorities":
        return priorities(named)
    if command == "ack":
        return ack(named, rest)
    if command == "beat":
        return beat(named)
    if command == "wait":
        minutes = named.get("minutes", status_wake.WAIT_MINUTES)
        return status_wake.wait(float(minutes))
    if command == "sync":
        ok, said = store.sync()
        if not named.get("quiet") or not ok:
            print(f"status: {said}", file=sys.stderr if not ok else sys.stdout)
        return 0 if ok else 1
    if command == "setup":
        return setup(named)
    if command == "page":
        return page(named)
    if command in ("board", "lost"):
        return board(named, only_lost=command == "lost")
    print(__doc__, file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
