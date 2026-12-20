from __future__ import annotations

import hashlib
import json
import os
import re
from pathlib import Path

METHODS = ("test", "scenario", "measurement", "live", "visual", "judgement")
OBSERVED = ("scenario", "measurement", "live")
EVIDENCE_FIELDS = ("review", "visual_proof", "checked", "proven", "proof_landing")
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


def destination(row: dict) -> tuple[str, str]:
    waiting = pending(row)
    if not waiting or waiting == ["judgement"]:
        return "live", await_review(row)
    method = waiting[0]
    condition = row["verification"][method]
    if method == "visual":
        return "shots", f"Verifier · visual · {condition} · capture --queue"
    if method == "test":
        return "live", "Coordinator · test-only proof unavailable, check scope and named tests in Validation"
    return "live", f"Coordinator · {method} · {condition}"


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
            result.update(row["review"]["topic"])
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


def proof_matches(root, row: dict) -> bool:
    if not review_ready(row):
        return False
    text = (root / row["path"]).read_text()
    if "visual" in row["verification"]:
        import finds
        kept = [f"<keep>/{name}" for name in finds.kept_names(text)["after"]]
        return row["visual_proof"].get("scope") == visual_scope(text) and row["visual_proof"]["pictures"] == kept
    if "test" in row["verification"]:
        import task_index
        import land_stages
        match = task_index.PROVEN_FIELD.fullmatch(row["proven"])
        return bool(match and task_index.proven(root, row) and match[3] == ",".join(land_stages.tests_of(text))
                    and task_index.is_ancestor(root, row["landed"].split()[0], match[1]) is not False)
    return True


def reviewed(root, row: dict) -> bool:
    review = row.get("review") or {}
    try:
        expected = requirements(root, row, (root / row["path"]).read_text())
        checks = review.get("checks", {})
        return bool(proof_matches(root, row) and row.get("implementers") and review.get("model")
                    and set(checks) == set(expected) and all(c[0] == "pass" and c[1] for c in checks.values())
                    and row.get("landed") and review.get("reviewer") and review.get("reviewer") not in row.get("implementers", [])
                    and review.get("scope") == fingerprint(root, row))
    except (ValueError, TypeError, IndexError, KeyError, AttributeError):
        return False


def review_ready(row: dict) -> bool:
    waiting = pending(row)
    if any(k in waiting for k in OBSERVED):
        return False
    if "visual" in waiting:
        proof = row.get("visual_proof") or {}
        return bool(proof.get("pictures") and row.get("landed") and proof.get("landed") == row["landed"]
                    and proof.get("condition") == row["verification"]["visual"])
    if "test" in waiting:
        return bool(row.get("proven") and row.get("proof_landing") == row.get("landed") and row.get("landed"))
    return True


def await_review(row: dict) -> str:
    return f"Fresh reviewer · verify all criteria and regressions · tools/ticket_review.py prepare {row['id']}"
