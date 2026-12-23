#!/usr/bin/env python3
"""One command for a batch of map edits (FEAT.76; docs/agent-workflow.md, "Small map edits in batches"): a batch of
hand-line specs (tools/place_by_hand/*.json) applied with every proof the coordinator asks for, and one review page.

    # on the ThinkPad: the desktop does it in its batch checkout and the page comes back to ../storage/mapedit-batch/
    tools/mapedit_batch.py remote BRANCH SPEC.json [SPEC.json ...] [run options]
    # in a checkout with Godot (the desktop):
    tools/mapedit_batch.py run SPEC.json [SPEC.json ...] [--out=DIR] [--trial] [--allow-drift] [--force] [--no-captures]
        [--captures=N] [--views=play,wide]

`run`, in order, stopping at the first step that fails (exit 1; 75 where Godot found no slot):
 1. refuses a checkout with modified tracked files or mid merge, and keeps HEAD and the hand layer as they are;
 2. `place_by_hand.py check --drift SPEC` for each spec: an entry the layer holds and the spec would change or drop
    ("layer only", "differs": a hand note or another spec) stops the batch unless --allow-drift; --force passes
    `apply --force` on, for a batch whose specs take over entries other specs or hand notes held (reconciled by hand);
 3. the base: `space_dump.gd --all/--nodes/--walker/--discovery`, `room_fingerprint.gd` round the batch's rooms,
    `arrow_census.gd`, `entrance_census.gd`, the found status (`bake.layout_py.found_fresh --status`), and captures of the batch's ways in;
 4. `place_by_hand.py apply SPEC` for each (its "refused" lines kept), then `place_by_hand.py check SPEC`;
 5. the same proofs again, each `--against` the base, the arrows and the ways in before and after; the found status
    again: a found refresh is needed when the layers' statements or positions it was made with changed in the batch
    (then `found_refresh.sh --dry-run` shows what the refresh would do; found.json is never written here);
 6. captures again (HEAD checked first: a fetch elsewhere must not have moved this checkout), and OUT/review.html.
--trial puts the hand layer back as it was at the end (a throwaway spec). Otherwise the layer stays applied for the
user's look and the commit. OUT defaults to ../storage/mapedit-batch/<time>.

`remote` (settings MAPEDIT_BATCH_SSH, default "ssh TEST_HOST" (tools/machine.sh --test-host), and MAPEDIT_BATCH_DIR, default ~/mume/indemma-mapedit, a
detached worktree of the desktop's main checkout, made once with `git worktree add --detach` and
tools/worktree_setup.sh): refuses a dirty or mid-merge batch checkout, fetches, checks out origin/BRANCH detached
(BRANCH must contain origin/main), `tools/store.sh pull`, `./run.sh --headless --import`, copies the specs over (they
need not be committed), runs `run` there with the options given and brings OUT back.
"""

import datetime
import html
import json
import os
import shlex
import shutil
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths as store_paths  # noqa: E402
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import machine_host  # noqa: E402

ROOT = store_paths.ROOT
LAYER = os.path.join(ROOT, "data", "overlays", "layout_hand.json")
FIXTURES = ["all", "nodes", "walker", "discovery"]


class Stop(Exception):
    def __init__(self, message, code=1):
        super().__init__(message)
        self.code = code


def run_logged(command, log, check=True, quiet=False):
    """`command` in the root, its output into `log`; its exit code. 75 (no Godot slot) always stops."""
    with open(log, "w") as out:
        out.write("$ %s\n" % " ".join(shlex.quote(part) for part in command))
        out.flush()
        code = subprocess.run(command, cwd=ROOT, stdout=out, stderr=subprocess.STDOUT).returncode
    if not quiet:
        print("mapedit_batch: %s -> %d (%s)" % (" ".join(command[:6]), code, os.path.basename(log)))
    if code == 75:
        raise Stop("no Godot slot for %s; run the batch again" % os.path.basename(log), 75)
    if check and code != 0:
        raise Stop("%s failed with %d: %s" % (" ".join(command[:6]), code, tail(log)))
    return code


def tail(path, lines=12):
    with open(path, errors="replace") as handle:
        return "".join(handle.readlines()[-lines:])


def godot(script, *arguments):
    return [os.path.join(ROOT, "run.sh"), "--headless", "--no-header", "--script", script, "--", "--map=" + store_paths.map_path()] + list(arguments)


def found_status():
    return [sys.executable, "-m", "bake.layout_py.found_fresh", "--status", "--map=" + store_paths.map_path()]


def git(*arguments):
    return subprocess.run(["git"] + list(arguments), cwd=ROOT, capture_output=True, text=True).stdout.strip()


def spec_rooms(specs, census):
    """The map ids a batch names: its rooms, its spaces' rooms and front rooms, its watch list; mume:/fp: keys through
    the entrance census's room keys."""
    by_key = {}
    for portal in census.get("portals", []):
        for room in (portal["outside"], portal["into"]):
            if room.get("key"):
                by_key[room["key"]] = room["id"]
    found = []

    def add(value):
        text = str(value).strip().split(" ")[0]
        if text.startswith("map:"):
            text = text[4:]
        text = by_key.get(text, text)
        try:
            text = str(int(float(text)))
        except ValueError:
            return
        if text not in found:
            found.append(text)

    for spec in specs:
        for move in spec.get("rooms", []):
            add(move.get("room", ""))
        for entry in spec.get("spaces", {}).values():
            add(entry.get("front", ""))
            add(entry.get("into", ""))
            if isinstance(entry.get("anchor"), dict):
                add(entry["anchor"].get("room", ""))
            for room in entry.get("rooms", []):
                add(room)
            for key in entry.get("portals", {}):
                add(key)
        for room in spec.get("watch", []):
            add(room)
    return found


def compare_lines(log):
    """The differences a `--against` run printed (its lines after the command), at most 40."""
    with open(log, errors="replace") as handle:
        lines = [line.rstrip() for line in handle.readlines()[1:] if line.strip() and not line.startswith("Godot Engine")]
    return lines[:40] + (["... %d more lines in %s" % (len(lines) - 40, os.path.basename(log))] if len(lines) > 40 else [])


def arrows_of(path):
    with open(path) as handle:
        dump = json.load(handle)
    out = {}
    for id, room in dump["rooms"].items():
        for way in room["ways"]:
            if way[2] == "arrow":
                out["%s %s %s" % (id, way[0], way[1])] = "%s (%s) %s to %s" % (room["name"], id, way[0], way[1])
    return out


def ways_in_of(census):
    out = {}
    for portal in census["portals"]:
        out["%s | %s" % (portal["space"]["id"], portal["key"])] = {
            "look": portal["look"], "icon": portal["icon"], "piece": portal.get("piece", ""), "model": portal["model"],
            "at": portal["at"], "size": portal["size"], "facing": portal["facing"], "room": portal["outside"].get("id", ""),
            "name": portal["space"].get("name", "")}
    return out


def found_state(log):
    """The found status lines that say whether found.json is fresh against the map and the layers."""
    with open(log, errors="replace") as handle:
        return [line.strip() for line in handle if line.startswith("against")]


def captures(out, rooms, views, label, head):
    if git("rev-parse", "HEAD") != head:
        raise Stop("HEAD moved from %s to %s during the batch (a fetch or checkout elsewhere): captures refused" % (head[:10], git("rev-parse", "HEAD")[:10]))
    folder = os.path.join(out, "captures", label)
    env = dict(os.environ, CAPTURE_VIEWS=views)
    with open(os.path.join(out, "captures-%s.log" % label), "w") as log:
        code = subprocess.run([os.path.join(ROOT, "tools", "render_capture_set.sh"), folder, "forward_plus", ",".join(rooms)],
                              cwd=ROOT, stdout=log, stderr=subprocess.STDOUT, env=env).returncode
    print("mapedit_batch: captures %s of %d rooms -> %d" % (label, len(rooms), code))
    if code == 75:
        raise Stop("no Godot slot for the captures; run the batch again", 75)
    return code


def run(spec_paths, options):
    out = os.path.expanduser(options.get("--out") or "") or os.path.join(os.path.dirname(ROOT), "storage", "mapedit-batch",
                                               datetime.datetime.now().strftime("%Y%m%d-%H%M%S"))
    os.makedirs(out, exist_ok=True)
    out = os.path.abspath(out)
    logs = os.path.join(out, "logs")
    os.makedirs(logs, exist_ok=True)
    report = {"out": out, "specs": spec_paths, "started": datetime.datetime.now().isoformat(timespec="seconds"), "steps": []}
    gitdir = git("rev-parse", "--absolute-git-dir")
    if any(os.path.exists(os.path.join(gitdir, state)) for state in ("MERGE_HEAD", "CHERRY_PICK_HEAD", "REVERT_HEAD", "rebase-merge", "rebase-apply")):
        raise Stop("this checkout is mid merge, rebase or cherry-pick")
    dirty = git("status", "--porcelain", "--untracked-files=no")
    if dirty:
        raise Stop("this checkout has modified tracked files: %s" % dirty.replace("\n", "; ")[:300])
    head = git("rev-parse", "HEAD")
    report["head"] = head
    shutil.copyfile(LAYER, os.path.join(out, "layout_hand.before.json"))
    specs = []
    for path in spec_paths:
        with open(path) as handle:
            specs.append(json.load(handle))
    pbh = [sys.executable, os.path.join(ROOT, "tools", "place_by_hand.py")]
    applied = False
    try:
        # 2. drift
        drift = {}
        for path in spec_paths:
            log = os.path.join(logs, "drift-%s.log" % os.path.basename(path))
            run_logged(pbh + ["check", "--drift", os.path.abspath(path)], log, check=False)
            lines = [line.strip() for line in open(log, errors="replace") if line.startswith("  ")]
            drift[path] = lines
        blocking = {path: [line for line in lines if line.startswith(("layer only", "differs"))] for path, lines in drift.items()}
        report["drift"] = drift
        if any(blocking.values()) and "--allow-drift" not in options:
            raise Stop("drift: the layer holds entries the specs would change or drop (--allow-drift to go on): %s" %
                       "; ".join("%s: %s" % (os.path.basename(p), ", ".join(l[:3])) for p, l in blocking.items() if l))
        # 3. the base
        base = os.path.join(out, "base")
        after = os.path.join(out, "after")
        os.makedirs(base, exist_ok=True)
        os.makedirs(after, exist_ok=True)
        run_logged(godot("tools/entrance_census.gd", "--out=" + os.path.join(base, "entrances.json")), os.path.join(logs, "entrances-base.log"))
        with open(os.path.join(base, "entrances.json")) as handle:
            census_base = json.load(handle)
        rooms = spec_rooms(specs, census_base)
        report["rooms"] = rooms
        around = ["--around=" + ",".join(rooms)] if rooms else []
        for fixture in FIXTURES:
            run_logged(godot("tools/space_dump.gd", "--" + fixture, "--out=" + os.path.join(base, "space-%s.json" % fixture)),
                       os.path.join(logs, "space-%s-base.log" % fixture))
        run_logged(godot("tools/room_fingerprint.gd", "--out=" + os.path.join(base, "rooms.json"), *around), os.path.join(logs, "rooms-base.log"))
        run_logged(godot("tools/arrow_census.gd", "--out=" + os.path.join(base, "arrows.json")), os.path.join(logs, "arrows-base.log"))
        run_logged(found_status(), os.path.join(logs, "found-base.log"), check=False)
        capture_rooms = rooms[:int(options.get("--captures", 8))]
        views = options.get("--views", "play,wide")
        shoot = "--no-captures" not in options and capture_rooms
        if shoot:
            captures(out, capture_rooms, views, "before", head)
        # 4. apply and check
        applied = True
        report["apply"] = {}
        for path in spec_paths:
            log = os.path.join(logs, "apply-%s.log" % os.path.basename(path))
            run_logged(pbh + ["apply"] + (["--force"] if "--force" in options else []) + [os.path.abspath(path)], log)
            report["apply"][path] = [line.rstrip() for line in open(log, errors="replace") if "refused" in line or "dropped" in line or line.startswith("wrote") or line.rstrip().endswith(": held already")]
        report["check"] = {}
        for path in spec_paths:
            log = os.path.join(logs, "check-%s.log" % os.path.basename(path))
            code = run_logged(pbh + ["check", os.path.abspath(path)], log, check=False)
            report["check"][path] = {"code": code, "lines": [line.rstrip() for line in open(log, errors="replace")
                                                            if "do not meet" in line or "STALE" in line or line.startswith("stale lines")]}
        # 5. the proofs against the base
        report["proofs"] = {}
        for fixture in FIXTURES:
            log = os.path.join(logs, "space-%s-after.log" % fixture)
            code = run_logged(godot("tools/space_dump.gd", "--" + fixture, "--out=" + os.path.join(after, "space-%s.json" % fixture),
                                    "--against=" + os.path.join(base, "space-%s.json" % fixture)), log, check=False)
            report["proofs"]["space_dump --%s" % fixture] = {"code": code, "lines": compare_lines(log)}
        log = os.path.join(logs, "rooms-after.log")
        code = run_logged(godot("tools/room_fingerprint.gd", "--out=" + os.path.join(after, "rooms.json"), *around,
                                "--against=" + os.path.join(base, "rooms.json")), log, check=False)
        report["proofs"]["room_fingerprint"] = {"code": code, "lines": compare_lines(log)}
        run_logged(godot("tools/arrow_census.gd", "--out=" + os.path.join(after, "arrows.json")), os.path.join(logs, "arrows-after.log"))
        before_arrows, after_arrows = arrows_of(os.path.join(base, "arrows.json")), arrows_of(os.path.join(after, "arrows.json"))
        report["arrows"] = {"before": len(before_arrows), "after": len(after_arrows),
                            "gone": sorted(before_arrows[k] for k in before_arrows.keys() - after_arrows.keys()),
                            "new": sorted(after_arrows[k] for k in after_arrows.keys() - before_arrows.keys())}
        run_logged(godot("tools/entrance_census.gd", "--out=" + os.path.join(after, "entrances.json")), os.path.join(logs, "entrances-after.log"))
        with open(os.path.join(after, "entrances.json")) as handle:
            census_after = json.load(handle)
        ways_before, ways_after = ways_in_of(census_base), ways_in_of(census_after)
        changed = []
        for key in sorted(ways_before.keys() | ways_after.keys()):
            one, two = ways_before.get(key), ways_after.get(key)
            if one != two:
                changed.append({"way": key, "before": one, "after": two})
        report["ways_in"] = changed
        run_logged(found_status(), os.path.join(logs, "found-after.log"), check=False)
        found_before, found_after = found_state(os.path.join(logs, "found-base.log")), found_state(os.path.join(logs, "found-after.log"))
        needed = found_before != found_after
        report["found"] = {"before": found_before, "after": found_after, "refresh_needed": needed}
        if needed:
            log = os.path.join(logs, "found-dry-run.log")
            run_logged([os.path.join(ROOT, "tools", "found_refresh.sh"), "--map=" + store_paths.map_path(), "--dry-run"], log, check=False)
            report["found"]["dry_run"] = tail(log, 25).splitlines()
        # 6. captures after
        if shoot:
            extra = [w["after"]["room"] for w in changed if w["after"] and w["after"]["room"] and w["after"]["room"] not in capture_rooms]
            report["captures"] = {"rooms": capture_rooms, "after_only": extra[:4], "views": views.split(",")}
            captures(out, capture_rooms + extra[:4], views, "after", head)
    except Stop as stop:
        report["stopped"] = str(stop)
        write_page(out, report)
        raise
    finally:
        if applied and "--trial" in options:
            shutil.copyfile(os.path.join(out, "layout_hand.before.json"), LAYER)
            report["reverted"] = True
            print("mapedit_batch: --trial: the hand layer is back as it was")
    report["ended"] = datetime.datetime.now().isoformat(timespec="seconds")
    write_page(out, report)
    print("mapedit_batch: review page %s" % os.path.join(out, "review.html"))
    return 0


def write_page(out, report):
    with open(os.path.join(out, "report.json"), "w") as handle:
        json.dump(report, handle, indent=1)
    e = html.escape
    parts = ["<h1>Map-edit batch</h1>", "<p>%s; HEAD <code>%s</code>; started %s, ended %s%s</p>" % (
        ", ".join("<code>%s</code>" % e(os.path.basename(p)) for p in report["specs"]), e(report.get("head", "")[:10]),
        e(report.get("started", "")), e(report.get("ended", "")), "; <b>trial: the layer was put back</b>" if report.get("reverted") else "")]
    if report.get("stopped"):
        parts.append("<p class=bad><b>Stopped:</b> %s</p>" % e(report["stopped"]))
    if report.get("rooms"):
        parts.append("<p>Rooms of the batch: %s</p>" % e(", ".join(report["rooms"])))
    for path, lines in report.get("drift", {}).items():
        parts.append("<h2>Drift %s</h2><pre>%s</pre>" % (e(os.path.basename(path)), e("\n".join(lines) or "no drift")))
    for path, lines in report.get("apply", {}).items():
        parts.append("<h2>Apply %s</h2><pre>%s</pre>" % (e(os.path.basename(path)), e("\n".join(lines))))
    for path, check in report.get("check", {}).items():
        parts.append("<h2>Check %s (exit %d)</h2><pre>%s</pre>" % (e(os.path.basename(path)), check["code"], e("\n".join(check["lines"]))))
    if report.get("proofs"):
        parts.append("<h2>Proofs against the base</h2><table>")
        for name, proof in report["proofs"].items():
            parts.append("<tr><td>%s</td><td class=%s>%s</td><td><pre>%s</pre></td></tr>" % (
                e(name), "ok" if proof["code"] == 0 else "bad", "0 differences" if proof["code"] == 0 else "differs",
                e("\n".join(proof["lines"][-12:]))))
        parts.append("</table>")
    if report.get("arrows"):
        a = report["arrows"]
        parts.append("<h2>Arrows %d -> %d</h2><p>Gone:</p><pre>%s</pre><p>New:</p><pre>%s</pre>" % (
            a["before"], a["after"], e("\n".join(a["gone"]) or "none"), e("\n".join(a["new"]) or "none")))
    if "ways_in" in report:
        parts.append("<h2>Ways in changed (%d)</h2><table>" % len(report["ways_in"]))
        for way in report["ways_in"]:
            parts.append("<tr><td>%s</td><td><pre>%s</pre></td><td><pre>%s</pre></td></tr>" % (
                e(way["way"]), e(json.dumps(way["before"])), e(json.dumps(way["after"]))))
        parts.append("</table>")
    if report.get("found"):
        f = report["found"]
        parts.append("<h2>Found refresh: %s</h2><pre>%s</pre>" % (
            "<b>needed</b> (the designated writer runs tools/found_refresh.sh at landing)" if f["refresh_needed"] else "not needed by this batch",
            e("before:\n%s\nafter:\n%s%s" % ("\n".join(f["before"]), "\n".join(f["after"]),
                                            "\n\ndry run:\n" + "\n".join(f.get("dry_run", [])) if f.get("dry_run") else ""))))
    if report.get("captures"):
        parts.append("<h2>Captures</h2><table>")
        for room in report["captures"]["rooms"] + report["captures"]["after_only"]:
            for view in report["captures"]["views"]:
                name = "%s-%s.png" % (room, view)
                cells = "".join("<td>%s<br><img src='captures/%s/%s' loading=lazy></td>" % (label, label, name)
                                if os.path.exists(os.path.join(out, "captures", label, name)) else "<td>%s: none</td>" % label
                                for label in ("before", "after"))
                parts.append("<tr><td>%s %s</td>%s</tr>" % (e(room), e(view), cells))
        parts.append("</table>")
    with open(os.path.join(out, "review.html"), "w") as handle:
        handle.write("<!doctype html><html><head><meta charset=utf-8><meta name=viewport content='width=device-width,initial-scale=1'>"
                     "<title>Map-edit batch</title><style>:root{--bg:#f6f4ef;--fg:#2b2a27;--line:#d8d3c7}"
                     "@media (prefers-color-scheme: dark){:root{--bg:#1f1e1c;--fg:#e8e4da;--line:#44413b}}"
                     "body{background:var(--bg);color:var(--fg);font:14px/1.4 system-ui,sans-serif;margin:16px}"
                     "td{border-top:1px solid var(--line);padding:4px;vertical-align:top}pre{white-space:pre-wrap;margin:0}"
                     "img{max-width:46vw}.bad{color:#b0412e}.ok{color:#4f7a3a}</style></head><body>%s</body></html>\n" % "\n".join(parts))


def remote(branch, spec_paths, passed):
    ssh = shlex.split(os.environ.get("MAPEDIT_BATCH_SSH") or "ssh " + machine_host.test_host())
    # A path on the desktop: "~/..." (quote it, or the shell here expands it to this machine's home).
    folder = os.environ.get("MAPEDIT_BATCH_DIR", "~/mume/indemma-mapedit").replace(os.path.expanduser("~") + "/", "~/")
    if "MAPEDIT_BATCH_DIR" not in os.environ:  # the batch checkout under its old folder name where only that one is there
        old = folder.replace("indemma-", "mume3d-")  # rename_repos: keep
        probe = subprocess.run(ssh + ["test -d %s || test ! -d %s || echo old" % (folder, old)], capture_output=True, text=True)
        folder = old if probe.stdout.strip() == "old" else folder
    stamp = datetime.datetime.now().strftime("%Y%m%d-%H%M%S")
    remote_out = "~/mume/storage/mapedit-batch/%s" % stamp
    for name in [branch] + passed:
        if not all(c.isalnum() or c in "._/-=,:" for c in name):
            raise Stop("unexpected argument: %s" % name, 5)
    script = """set -euo pipefail
cd {dir} || {{ echo "mapedit_batch: no batch checkout at {dir} (git worktree add --detach, tools/worktree_setup.sh)" >&2; exit 1; }}
gitdir="$(git rev-parse --absolute-git-dir)"
for s in MERGE_HEAD CHERRY_PICK_HEAD rebase-merge rebase-apply; do [[ ! -e "$gitdir/$s" ]] || {{ echo "mapedit_batch: the batch checkout is mid $s" >&2; exit 1; }}; done
[[ -z "$(git status --porcelain --untracked-files=no)" ]] || {{ echo "mapedit_batch: the batch checkout has modified tracked files" >&2; exit 1; }}
git fetch -q origin
git merge-base --is-ancestor origin/main origin/{branch} || {{ echo "mapedit_batch: origin/{branch} does not contain origin/main" >&2; exit 1; }}
git checkout -q --detach origin/{branch}
echo "mapedit_batch: at $(git rev-parse --short HEAD) (origin/{branch})"
tools/worktree_setup.sh > /dev/null
tools/store.sh pull > /dev/null
code=0; ./run.sh --headless --import > /dev/null 2>&1 || code=$?
[[ $code -eq 0 ]] || {{ echo "mapedit_batch: the import exited $code" >&2; exit $code; }}
mkdir -p {out}/specs
""".format(dir=folder, branch=branch, out=remote_out)
    code = subprocess.run(ssh + ["bash -s"], input=script, text=True).returncode
    if code != 0:
        raise Stop("the batch checkout on the desktop is not ready (exit %d)" % code, code)
    host = ssh[-1]
    if subprocess.run(["scp", "-q"] + spec_paths + ["%s:%s/specs/" % (host, remote_out.replace("~/", ""))]).returncode != 0:
        raise Stop("the specs did not copy to the desktop")
    names = " ".join("%s/specs/%s" % (remote_out, shlex.quote(os.path.basename(p))) for p in spec_paths)
    command = "cd %s && tools/mapedit_batch.py run %s --out=%s %s" % (folder, names, remote_out, " ".join(shlex.quote(p) for p in passed))
    code = subprocess.run(ssh + [command]).returncode
    local = os.path.join(os.path.dirname(ROOT), "storage", "mapedit-batch", stamp)
    os.makedirs(local, exist_ok=True)
    subprocess.run(["scp", "-q", "-r", "%s:%s/." % (host, remote_out.replace("~/", "")), local + "/"])
    print("mapedit_batch: remote exit %d; review page %s" % (code, os.path.join(local, "review.html")))
    return code


def main(arguments):
    if len(arguments) < 2 or arguments[0] not in ("run", "remote"):
        sys.exit(__doc__)
    flags = [a for a in arguments[1:] if a.startswith("--")]
    names = [a for a in arguments[1:] if not a.startswith("--")]
    options = {a.split("=", 1)[0]: (a.split("=", 1)[1] if "=" in a else True) for a in flags}
    try:
        if arguments[0] == "run":
            if not names:
                sys.exit(__doc__)
            sys.exit(run(names, options))
        if len(names) < 2:
            sys.exit(__doc__)
        sys.exit(remote(names[0], names[1:], flags))
    except Stop as stop:
        print("mapedit_batch: STOPPED: %s" % stop, file=sys.stderr)
        sys.exit(stop.code)


if __name__ == "__main__":
    main(sys.argv[1:])
