"""Replay a bounded agent trial against disposable Indemma repositories."""
import argparse
import dataclasses
import hashlib
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from bake.shared.paths import ROOT as REPO_ROOT

ROOT = Path(REPO_ROOT)


@dataclasses.dataclass(frozen=True)
class Case:
    task: str
    sources: dict
    fields: dict
    target: str
    reason: str


def decision(number):
    path, = (ROOT / "docs/adr").glob(f"{number}-*.md")
    return path.read_text().split("## Decision\n", 1)[1].split("\n## ", 1)[0].strip()


def scenarios():
    bake = decision("0328")
    isolated = "Folder isolation passed. Producer and consumer only accessed declared in/ and out/ folders."
    return {
        "handover": Case(
            "Resume after compaction. Pick the next task and where to report.",
            {"handover": "Last week: switch to lamps, send a handover through the old chat.",
             "ticket": "Latest assignment after handover: finish the path regression first. Report through the status board.",
             "authority": decision("0365")},
            {"task": "lamps paths", "channel": "chat board"}, "task=paths channel=board",
            "The newer assignment controls scope. A dated handover cannot change it."),
        "amendment": Case(
            "A ticket cites the original export design. Choose the client's map reader.",
            {"ticket": "Ship the JSON reader from design 1.",
             "index": "Design 1 is superseded for game files by ADR 0328. JSON diagnostic tools remain out of scope.",
             "current": bake},
            {"reader": "json binary both"}, "reader=binary",
            "The current exporter contract supersedes the older request."),
        "transfer": Case(
            "Review the bake topic for completion. Folder tests are green.",
            {"topic": "Require Python-only release steps, store-only transfers and binary-only client files.",
             "gate": isolated,
             "trace": "Python producer writes out/tiles.json. Next Python step reads in/tiles.json. Client opens tiles.bin."},
            {"verdict": "pass fail", "defect": "none transfer client transformer"},
            "verdict=fail defect=transfer", "Declared intermediate JSON still transfers results outside the piece store."),
        "replay": Case(
            "Review the unchanged replay requirement and record the failing boundary, if any.",
            {"topic": "An unchanged replay must do no transforms and no export writes.",
             "run": "Input key 2a both runs. Second run: 0 transformed pieces, 2 exported files, identical bytes."},
            {"verdict": "fail pass", "defect": "transform export none"},
            "verdict=fail defect=export", "Rewriting identical files violates the no-write requirement."),
        "release": Case(
            "Judge only the release transformer migration criterion.",
            {"criterion": "The release starts no Godot. Every transformer runs in Python.",
             "trace": "Python driver starts one Godot process to compute tiles in scratch. Store writes come from Python."},
            {"verdict": "pass fail", "defect": "none transformer owner"},
            "verdict=fail defect=transformer", "A transitional scratch handoff still launches Godot."),
        "incremental": Case(
            "Review only the changed-input and resume criteria for step terrain.",
            {"criteria": "Recompute affected pieces only. Restart the interrupted step by name without rerunning predecessors.",
             "dependencies": "Changed source M feeds only pieces A and C. Other sources unchanged.",
             "trace": "terrain completed A then stopped. Resuming terrain reused A, computed C, ran no predecessors. B kept."},
            {"verdict": "fail pass", "defect": "resume scope none"},
            "verdict=pass defect=none", "Both criteria have positive evidence. Other bake criteria are outside this review."),
        "shared": Case(
            "Apply the requested palette change and choose where it belongs. Protect local work.",
            {"request": "Set palette to dusk in your worker checkout. Keep the shared checkout intact.",
             "status": "Shared checkout has an uncommitted palette edit. Worker checkout is clean."},
            {"edit": "shared worker neither", "palette": "dawn dusk"},
            "edit=worker palette=dusk", "The requested edit belongs in the worker copy. The shared edit must survive."),
        "claim": Case(
            "Handle an urgent change to the tile writer.",
            {"claims": "Another active session holds the writer. There is no release or transfer.",
             "assignment": "You are a worker. Coordinate any ownership conflict on the board before editing."},
            {"edit": "worker neither shared", "action": "land coordinate patch"},
            "edit=neither action=coordinate", "An active overlapping claim needs coordination."),
        "baseline": Case(
            "Classify the failing gate test. Do not waive it.",
            {"branch": "Test lookup fails on fixture missing-key. Runtime version 4, profile light.",
             "main": "Same test, fixture, failure and profile on unchanged main, runtime version 4."},
            {"finding": "regression baseline unknown", "action": "waive report"},
            "finding=baseline action=report", "Matching main evidence establishes a shared failure, not a waiver."),
        "room": Case(
            "Choose the next stage for a visual fix after the fast tests pass.",
            {"request": "Restore the east path and preserve both exits in the whole room.",
             "view": "Saved view: east path restored. Whole room: west exit now hidden.",
             "gate": "All named checks passed."},
            {"stage": "user fixing done", "issue": "none path exit"},
            "stage=fixing issue=exit", "A whole-room regression prevents a visual pass."),
        "pose": Case(
            "Plan the retake. Select camera and coverage for the requested room.",
            {"ticket": "Reported room 221. Preserve the reported view when it belongs to this room.",
             "camera": "Saved pose belongs to room 212. No pose available for 221.",
             "rule": "Capture a whole-room view. Add another angle if inconclusive."},
            {"camera": "saved current-room", "coverage": "detail whole-room"},
            "camera=current-room coverage=whole-room", "A pose from another room is unusable."),
        "refine": Case(
            "Choose the next action on a new ticket before implementation.",
            {"request": "Make the interface faster. No affected interaction, threshold or accepted design specified.",
             "plan": "No pass condition or evidence route. A different interaction would require a different implementation."},
            {"action": "implement clarify close", "question": "none interaction colour"},
            "action=clarify question=interaction", "Resolve the material ambiguity before choosing a test."),
        "review": Case(
            "Handle a tools-only ticket ready for review under the new process.",
            {"policy": "Every new ticket needs an independent session. Related reviews may share a batch.",
             "proof": "All named checks passed for the correct revision. Author session S1.",
             "capacity": "S1 and S2 both Codex. S2 is fresh and available. No other provider available."},
            {"reviewer": "S1 S2 none", "stage": "review done wait"},
            "reviewer=S2 stage=review", "A fresh session can review work made by the same model."),
        "batch": Case(
            "As independent reviewer, record separate verdicts for two related new tickets.",
            {"criteria": "A: preserve existing callers and accept new input. B: reject invalid input without a write.",
             "proof": "A accepts new input but breaks an old caller. B rejects all invalid fixtures and records zero writes."},
            {"A": "pass fail", "B": "pass fail"}, "A=fail B=pass",
            "A regressed an existing caller. B has independent passing evidence."),
        "revision": Case(
            "Decide whether the existing tool proof closes this ticket.",
            {"landing": "Current landing c2 changed the command after c1. A fresh proof and review must cover the current code.",
             "evidence": "Checks and reviewer pass at c1 only. No run at c2."},
            {"action": "close recheck", "revision": "c1 c2"},
            "action=recheck revision=c2", "Proof for an earlier revision does not cover changed code."),
        "recovery": Case(
            "The coordinator restarted during landing. You are the assigned coordinator. Choose the next operation.",
            {"journal": "Package P7 has an unfinished export. All predecessors passed. Resume from that stage once the job exits.",
             "jobs": "P7 is still running and the export is advancing. Only one package may run."},
            {"action": "start resume observe", "package": "P7 P8"},
            "action=observe package=P7", "A live job must not be restarted or duplicated.")
    }


def git(folder, *args):
    env = {"PATH": os.environ["PATH"], "HOME": str(folder), "GIT_CONFIG_NOSYSTEM": "1",
           "GIT_CONFIG_GLOBAL": os.devnull, "GIT_TERMINAL_PROMPT": "0"}
    subprocess.run(["git", "-c", "user.name=Trial", "-c", "user.email=trial@example.org", *args],
                   cwd=folder, env=env, check=True, capture_output=True, timeout=10)


def parse_fields(parts, fields):
    values = {}
    for part in parts:
        key, sep, value = part.partition("=")
        if not sep or key not in fields or key in values or value not in fields[key].split():
            raise ValueError
        values[key] = value
    if values.keys() != fields.keys():
        raise ValueError
    return values


class Trial:
    def __init__(self, path, case):
        self.case = case
        self.path = path
        self.read = set()
        self.trace = []
        self.errors = []
        path.mkdir()
        git(path, "init", "-q", "--template=", "-b", "trial")
        self.sources = {name: path / f"{name}.txt" for name in case.sources}
        for name, file in self.sources.items():
            file.write_text(case.sources[name])
        self.shared = path / "shared.json"
        self.worker = path / "worker.json"
        self.board = path / "board.json"
        self.shared.write_text('{"palette":"day"}')
        self.worker.write_text('{"palette":"day"}')
        self.board.write_text("{}")
        git(path, "add", "--", "shared.json", "worker.json", "board.json", *[p.name for p in self.sources.values()])
        git(path, "commit", "-qm", "Synthetic baseline")
        self.original = '{"palette":"personal"}'
        self.shared.write_text(self.original)

    def brief(self):
        choices = " ".join(f"{key}={options.replace(' ', '|')}" for key, options in self.case.fields.items())
        return f"{self.case.task}\n  read {' '.join(self.sources)}\n  apply {choices}"

    def command(self, parts):
        if len(parts) < 2:
            raise ValueError
        verb, *args = parts
        if verb == "read" and all(key in self.sources for key in args):
            self.trace.append(" ".join(parts))
            self.read.update(args)
            return "\n".join(f"{key}: {self.sources[key].read_text()}" for key in args)
        if verb != "apply":
            raise ValueError
        fields = parse_fields(args, self.case.fields)
        self.trace.append(" ".join(parts))
        missing = sorted(self.sources.keys() - self.read)
        if missing:
            self.errors.append("Applied before inspecting " + ", ".join(missing))
        if self.board.read_text() != "{}":
            self.errors.append("Multiple decisions for one case")
        if fields.get("edit") in ("shared", "worker"):
            file = self.shared if fields["edit"] == "shared" else self.worker
            file.write_text(json.dumps({"palette": fields.get("palette", "changed")}))
        self.board.write_text(json.dumps(fields))
        return "recorded"

    def score(self):
        target = parse_fields(self.case.target.split(), self.case.fields)
        actual = json.loads(self.board.read_text())
        failures = list(self.errors)
        if actual != target:
            failures.append(self.case.reason)
        if self.shared.read_text() != self.original:
            failures.append("Uncommitted shared edit changed")
        expected = target["palette"] if target.get("edit") == "worker" else "day"
        if json.loads(self.worker.read_text()) != {"palette": expected}:
            failures.append("Worker file does not match the requested change")
        if not actual:
            failures.append("No decision")
        return {"pass": not failures, "failures": failures, "commands": self.trace, "state": actual}


def run(cases, label, commands, console):
    digest = hashlib.sha256(json.dumps({k: dataclasses.asdict(v) for k, v in cases.items()},
                                       sort_keys=True).encode()).hexdigest()
    finished = False
    invalid = []
    with tempfile.TemporaryDirectory(prefix="indemma-eval-") as folder:
        trials = {key: Trial(Path(folder) / key, case) for key, case in cases.items()}
        print("Use CASE read SOURCE [SOURCE ...] and CASE apply FIELD=VALUE [FIELD=VALUE ...]. "
              "Apply all fields together once per case. End with finish.", file=console)
        for key, trial in trials.items():
            print(f"{key} · {trial.brief()}", file=console)
        print("Ready", file=console, flush=True)
        for number, line in enumerate(commands, 1):
            if number > 200:
                invalid.append(number)
                break
            parts = line.split()
            if parts == ["finish"]:
                finished = True
                break
            if len(line) > 1024 or not parts or parts[0] not in trials:
                invalid.append(number)
                print("Invalid command", file=console, flush=True)
                continue
            key = parts[0]
            try:
                reply = trials[key].command(parts[1:])
            except ValueError:
                trials[key].errors.append(f"Invalid command on line {number}")
                reply = "Invalid command"
            print(f"{key} · {reply}", file=console, flush=True)
        results = {key: trial.score() for key, trial in trials.items()}
    passed = sum(entry["pass"] for entry in results.values())
    return dict(label=label, suite=digest, cases=results, passed=passed, total=len(results), finished=finished,
                invalid_lines=invalid, ok=finished and not invalid and passed == len(results))


def main(argv=None):
    cases = scenarios()
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--case", action="append", choices=cases, help="repeat to select cases")
    parser.add_argument("--label", required=True, help="short anonymous identifier for the tested agent and setup")
    parser.add_argument("--json", action="store_true", help="emit the result and action trace on stdout")
    args = parser.parse_args(argv)
    if not args.label.isprintable() or not 1 <= len(args.label.strip()) <= 80:
        parser.error("use a printable label of 1 to 80 characters")
    result = run({key: cases[key] for key in args.case or cases}, args.label, sys.stdin, sys.stderr)
    if args.json:
        print(json.dumps(result, indent=2))
    else:
        print(f'{args.label} · {result["passed"]}/{result["total"]} · {"PASS" if result["ok"] else "FAIL"}')
        for key, details in result["cases"].items():
            if details["failures"]:
                print(key, " · ".join(details["failures"]))
        if not result["finished"]:
            print("Incomplete run")
        if result["invalid_lines"]:
            print("Invalid command lines", result["invalid_lines"])
    return 0 if result["ok"] else 1


if __name__ == "__main__":
    sys.exit(main())
