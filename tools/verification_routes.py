from __future__ import annotations

import hashlib
import json
import os
import re
import subprocess
from pathlib import Path

import indemma_libs
from request_cameras import request_cameras

METHODS = ("test", "scenario", "measurement", "live", "visual", "judgement")
OBSERVED = ("scenario", "measurement", "live")
EVIDENCE_FIELDS = ("review", "user_word", "visual_proof", "checked", "proven", "proof_landing", "landed_work")
READY = ("in-progress", "handed-over", "fixing", "gate", "package", "baking", "shots", "user")


def parse(items: list[str]) -> dict:
    plan = {}
    for item in items:
        method, _, check = item.partition("=")
        if method not in METHODS or not check.strip() or method in plan or "---" in check:
            raise ValueError(f"use --verify METHOD=observable-result once per method ({', '.join(METHODS)})")
        plan[method] = " ".join(check.split())
    return plan


def visual_rooms(text: str) -> list[str]:
    import accept
    named = accept.named_rooms(text)
    if named:
        return list(dict.fromkeys(named))
    request = accept.request_block(text)
    room = accept.room_of(request)[0]
    rooms = [room] if room else []
    rooms.extend(str(r.get("map_id", "")) for r in request.get("rooms") or [] if isinstance(r, dict))
    return list(dict.fromkeys(r for r in rooms if re.fullmatch(r"[0-9]{1,6}", r)))


def problem(row: dict, text: str) -> str:
    plan = row.get("verification")
    if not isinstance(plan, dict) or not plan:
        return "set a verification method and pass condition with task_index.py route"
    if any(k not in METHODS or not isinstance(v, str) or not v.strip() for k, v in plan.items()):
        return "invalid verification method or empty pass condition"
    if "test" in plan and (len(plan) != 1 or row["kind"] == "mapedit"):
        return "test alone is for tools, tests or records only"
    if "test" in plan and not re.search(r"\b(test_[a-z0-9_]+\.py|[a-z0-9_]+_smoke)\b", section(text, "Validation")):
        return "name the test-only checks in ## Validation"
    if row["kind"] == "mapedit" and "visual" not in plan:
        import accept
        if accept.request_block(text).get("kind") != "bug":
            return "a map edit needs visual verification"
    if "visual" in plan and not visual_rooms(text):
        return "visual verification needs a reported room or a Capture rooms: line"
    return ""


def pending(row: dict) -> list[str]:
    plan = row.get("verification") or {}
    passed = row.get("checked") or {}
    return [method for method in METHODS if method in plan and
            not (method in OBSERVED and row.get("landed") and passed.get(method, {}).get("landed") == row.get("landed")
                 and passed.get(method, {}).get("condition") == plan[method] and passed[method].get("evidence"))]


def waiting(rows: list[dict]) -> list[dict]:
    return [r for r in rows if "verification" in r and r.get("stage") in ("shots", "live")
            and r["status"] not in ("done", "superseded")]


def section(text: str, heading: str) -> str:
    match = re.search(rf"^## {heading}[ \t]*$\n(.*?)(?=^## |\Z)", text, re.M | re.S)
    return match[1].strip() if match else ""


def criteria(text: str, heading: str) -> list[str]:
    return [" ".join(s.split()) for s in re.split(r"^[-*] +", section(text, heading), flags=re.M)[1:] if s.strip()]


def requirements(root, row: dict, text: str) -> dict[str, str]:
    items = criteria(text, "Acceptance")
    if not items or any(s.startswith("<") or re.match(r"^\[.\]\s*<", s) for s in items):
        raise ValueError("write concrete bullet points under ## Acceptance")
    result = {f"ticket-{i}": item for i, item in enumerate(items, 1)}
    plan = row.get("topic_plan", "")
    if plan != "self":
        if row.get("status") == "done" and row.get("review"):
            result.update(row["review"].get("topic", {}))
        else:
            file = Path(os.path.normpath(Path(root).absolute() / plan))
            if not file.is_relative_to(Path(root).absolute() / "docs") or file.suffix != ".md" or not file.is_file():
                raise ValueError("name the shared docs plan with --topic-plan or use self for standalone work")
            topic = criteria(file.read_text(), "Topic acceptance")
            if not topic or any(s.startswith("<") for s in topic):
                raise ValueError(f"{plan} needs bullet points under ## Topic acceptance")
            result.update({f"topic-{i}": item for i, item in enumerate(topic, 1)})
    for field in ("fast_check", "deep_check"):
        if not str(row.get(field, "")).strip():
            raise ValueError("specify --fast and --deep (or give the reason a deeper check adds no value)")
        result[field] = row[field]
    result.update(row["verification"])
    result["regression"] = "Inspect the diff and affected callers. What existing behaviour could break and what protects it?"
    return result


def readiness(root, row: dict, text: str) -> str:
    issue = problem(row, text)
    if issue:
        return issue
    try:
        requirements(root, row, text)
    except ValueError as error:
        return str(error)
    return ""


def fingerprint(root, row: dict) -> str:
    text = (root / row["path"]).read_text()
    scope = {k: row.get(k) for k in ("id", "landed", "proof_landing", "topic_plan", "checked", "proven", "visual_proof", "implementers")}
    scope["criteria"] = requirements(root, row, text)
    scope["request"] = [section(text, heading) for heading in ("Goal and scope", "Request", "Request and captured context", "Validation")]
    scope["request"].extend(part.strip() for part in re.split(r"(?=^## )", text, flags=re.M)
                            if re.match(r"## (?:Answer\b|Acceptance [^\n]+: broken\b)", part))
    return hashlib.sha256(json.dumps(scope, sort_keys=True).encode()).hexdigest()


def visual_scope(text: str) -> str:
    body = text.split("---", 2)[-1]
    parts = re.split(r"(?=^## )", body, flags=re.M)
    source = "".join(p for p in parts if not p.startswith(("## Independent review ", "## Verification ", "## Acceptance ")))
    return hashlib.sha256(source.strip().encode()).hexdigest()


def proof_problem(root, row: dict) -> str:
    text = (root / row["path"]).read_text()
    if row.get("visual_proof"):
        import finds
        kept = [f"<keep>/{name}" for name in finds.kept_names(text)["after"]]
        proof = row["visual_proof"]
        if proof.get("landed") != row.get("landed") or proof.get("scope") != visual_scope(text) or proof.get("pictures") != kept:
            return "missing proof: the pictures do not show this landing and request"
    if row.get("proven") and "test" in (row.get("verification") or {}):
        import land_stages
        import task_index
        match = task_index.PROVEN_FIELD.fullmatch(row["proven"])
        if not match or match[3] != ",".join(land_stages.tests_of(text)):
            return "missing proof: the named tests changed since they ran"
    return ""


MEASURED = ("perf", "bake")
PICTURES = "the picture check (the request stores a camera)"
CHECK_NAME = re.compile(rf"(?:test_[a-z0-9_]+\.py|[a-z0-9_]+_smoke|{indemma_libs.SUITE})")
WORKING = ("in-progress", "handed-over", "package", "baking")
FINDING = re.compile(r"^## (?:(?P<failed>Verification)\b[^\n]*\bfailed\b|(?P<broken>Acceptance)\b[^\n]*: broken\b|"
                     r"(?P<reopened>Reopened)\b|(?P<cases>Acceptance)\b[^\n]*: cases\b|(?P<answer>Answer(?:s|ed)?)\b)[^\n]*$", re.M)
QUESTION = re.compile(r"^## (?:Open )?Questions?\b(?![^\n]*\banswered\b)[^\n]*\n(.*?)(?=^## |\Z)", re.M | re.S | re.I)
DAY = re.compile(r"\b20\d\d-\d\d-\d\d\b")


def pictured(root, row: dict, text: str) -> bool:
    return "verification" not in row or "visual" in row["verification"] or bool(request_cameras(root, row, text).cameras)


def unproven_cameras(row: dict, cameras: list) -> list:
    proof = row.get("visual_proof") or {}
    if not proof.get("pictures") or not row.get("landed") or proof.get("landed") != row["landed"]:
        return cameras
    return [c for c in cameras if not (c.pose and c.room) or (c.key not in proof["cameras"] if "cameras" in proof else c.source != row["id"])]


def main_ref(root) -> str:
    done = subprocess.run(["git", "-C", str(root), "rev-parse", "-q", "--verify", "origin/main^{commit}"], capture_output=True)
    return "origin/main" if done.returncode == 0 else "HEAD"


def check_on_main(root, name: str) -> bool | None:
    if indemma_libs.named(name):
        return indemma_libs.has_suite(name)
    path = f"tests/{name}" if name.endswith(".py") else f"tests/{name}.gd"
    inside = subprocess.run(["git", "-C", str(root), "rev-parse", "-q", "--verify", "HEAD"], capture_output=True)
    if inside.returncode:
        return (Path(root) / path).is_file()
    return subprocess.run(["git", "-C", str(root), "cat-file", "-e", f"{main_ref(root)}:{path}"], capture_output=True).returncode == 0


def user_word(row: dict) -> bool:
    word = row.get("user_word")
    return isinstance(word, dict) and all(str(word.get(k) or "").strip() for k in ("quote", "day", "source"))


def has_number(text: str) -> bool:
    return bool(re.search(r"\d", re.sub(r"\b(?:20\d\d-\d\d-\d\d|[0-9a-f]{7,40}|[A-Z]+\.\d+)\b", "", text or "")))


def measured(row: dict) -> bool:
    seen = (row.get("checked") or {}).get("measurement") or {}
    current = row.get("landed") and seen.get("landed") == row["landed"]
    return has_number(review_of(row).get("measured", "")) or bool(current and has_number(seen.get("evidence", "")))


def builders(row: dict) -> list[str]:
    assignment = row.get("assignment") if isinstance(row.get("assignment"), dict) else {}
    named = [*(row.get("implementers") or []), assignment.get("session"), assignment.get("name"), row.get("owner")]
    return sorted({str(v) for v in named if v and v != "unassigned"})


def implemented_by(row: dict, reviewer: str) -> bool:
    def words(name: str) -> str:
        return " " + " ".join(re.findall(r"\w+", name.casefold())) + " "

    said = words(reviewer)
    parts = re.findall(r"\b[0-9a-f]{8,}\b", reviewer.casefold())
    return any(words(b).strip() and (words(b) in said or any(w.startswith(p) for p in parts for w in words(b).split()))
               for b in builders(row))


def unreviewed(root, judged: str, work: str) -> int | None:
    import task_index
    if task_index.is_ancestor(root, work, judged) is not False:
        return 0
    if not task_index.is_ancestor(root, judged, work):
        return None
    where = indemma_libs.repo() if indemma_libs.named(work) else Path(root)
    log = task_index.git_out(where, "log", "--no-merges", "--ancestry-path", "--format=%x00", "--name-only",
                             f"{indemma_libs.bare(judged)}..{indemma_libs.bare(work)}")
    if log.returncode:
        return None
    return sum(any(not name.endswith(".md") for name in commit.split("\n") if name) for commit in log.stdout.split("\0"))


def review_of(row: dict) -> dict:
    return row["review"] if isinstance(row.get("review"), dict) else {}


def outdated(row: dict, kept: tuple = ()) -> list[str]:
    held = review_of(row).get("verdict") == "hold"
    return [f for f in EVIDENCE_FIELDS if f not in kept and not (f == "review" and held)]


def holders(row: dict) -> list[str]:
    review = review_of(row)
    return list(review.get("holders") or [review["reviewer"]]) if review.get("verdict") == "hold" and review.get("reviewer") else []


def hold_problem(row: dict, reviewer: str, answers: str) -> str:
    others = [h for h in holders(row) if " ".join(h.casefold().split()) != " ".join(reviewer.casefold().split())]
    if others and not re.search(r"\w", answers or ""):
        return f"the HOLD of {', '.join(others)} stands: he says land himself, or --answers says how it was met"
    return ""


def review_problem(root, row: dict) -> str:
    import task_index
    review = review_of(row)
    if not all(review.get(k) for k in ("reviewer", "day", "sha", "verdict")):
        return "an independent review"
    if implemented_by(row, review["reviewer"]):
        return "a review by someone who did not implement it"
    if review["verdict"] != "land":
        return f"a closing verdict (the review of {review['day']} by {', '.join(holders(row)) or review['reviewer']} says {review['verdict']})"
    if review.get("landed") != row.get("landed"):
        return f"a review of this landing (the last one, of {review['day']}, judged another round)"
    work = str(row.get("landed_work") or row.get("landed") or "").split(" ")[0]
    if not work:
        return ""
    later = unreviewed(root, review["sha"], work)
    if later is None or task_index.is_ancestor(root, review["sha"], main_ref(root)) is False:
        return f"a review of what landed (it judged {review['sha']}, the work is {work})"
    if later:
        return f"a review of what landed ({later} commit(s) with changes after the judged {review['sha']})"
    return ""


def newer_findings(row: dict, text: str) -> list[str]:
    review = review_of(row)
    since = review.get("day") or str(row.get("landed") or "").partition(" ")[2]
    last = max((m.start() for m in re.finditer(r"^## Independent review\b", text, re.M)), default=-1) if review else -1
    found = []
    for match in FINDING.finditer(text):
        day = DAY.search(match[0])
        if (day and day[0] < since) or ((not day or day[0] == since) and match.start() < last):
            continue
        when = f" of {day[0]}" if day else ""
        if match["answer"] or match["cases"]:
            if review:
                found.append(f"a review that knows the user's {'answer' if match['answer'] else 'words on its cases'}{when}")
        elif match["reopened"]:
            found.append(f"a review that knows why it was reopened{when}")
        else:
            found.append(f"an answer to the failed check{when}")
    return list(dict.fromkeys(found))


def missing(root, row: dict) -> list[str]:
    import task_index
    text = (Path(root) / row["path"]).read_text()
    review = review_of(row)
    found = []
    stage = task_index.canonical_stage(row.get("stage"))
    if row.get("blocked_on") or any(m[1].strip() for m in QUESTION.finditer(text)):
        found.append("the answer to its open question")
    if stage == "user" or task_index.asked_user_sealed(row):
        found.append("the user's verdict (he was asked to judge it)")
    if row.get("hold"):
        found.append("the end of its hold")
    if stage in WORKING:
        found.append(f"the end of the work (stage {stage})")
    elif row["status"] != "needs-verification":
        found.append(f"finished work (status {row['status']})")
    if review.get("remaining"):
        found.append(f"the rest of the work: {review['remaining']}")
    ref = main_ref(root)
    reviewed = review_problem(root, row)
    problem = task_index.landed_problem(root, row, ref) if row.get("landed") else "has no `landed:`"
    if problem:
        found.append(f"a landing ({problem})")
    if reviewed:
        found.append(reviewed)
    if review and not builders(row):
        found.append(f"the builder's name, to know the review is independent (ticket_review.py attribute {row['id']} --session=NAME)")
    stored = request_cameras(root, row, text)
    found += stored.unclear
    if stored.cameras:
        if unproven_cameras(row, stored.cameras):
            found.append(PICTURES)
    elif row["kind"] in MEASURED and measured(row):
        pass
    elif row["kind"] == "perf":
        found.append("the measured number")
    else:
        proven = task_index.PROVEN_FIELD.match(str(row.get("proven", "")))
        names = review.get("check") or (proven[3].split(",") if proven else [])
        held = {n: check_on_main(root, n) for n in names}
        gone = [n if there is not None else f"{n}: unknown, no indemma-libs checkout on this machine" for n, there in held.items() if not there]
        if not names:
            found.append("a named check (a test_*.py, *_smoke or indemma-libs:TestName that proves it)"
                         + (" or the measured number" if row["kind"] in MEASURED else ""))
        elif row.get("landed") and not indemma_libs.named(row["landed"]) and all(indemma_libs.named(n) for n in names):
            found.append(f"a named check of this repository beside {', '.join(names)}")
        elif gone:
            found.append(f"the named check on main ({', '.join(gone)})")
    return found + newer_findings(row, text)


def to_close(row: dict, gaps: list[str]) -> str:
    planned = [f"{m} · {row['verification'][m]}" for m in pending(row) if m in OBSERVED]
    note = "Missing to close: " + "; ".join(gaps)
    if planned:
        note += " · planned: " + "; ".join(planned)
    if "verification" in row and not row.get("implementers") and not row.get("review"):
        note += f" · name the builder with ticket_review.py attribute {row['id']} --session=ID"
    return note
