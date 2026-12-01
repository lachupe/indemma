#!/usr/bin/env python3
"""One-time, loss-preserving legacy TODO migration. Preview by default.

Run --write only into an empty backlog directory. After migration, edit task
records and use task_index.py; do not rerun this importer over maintained records.
The exact source archives remain authoritative evidence of the migration input.
"""
from __future__ import annotations

import argparse
import collections
import hashlib
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE = "docs/history/todo-before-2026-10-12.md"
ID = r"(?:[A-Z]+\.(?:\d+[a-z]?|y)(?:\.\d+[a-z]?)*|\d+\.\d+[a-z]?(?:\.\d+[a-z]?)*)"
START = re.compile(r"^(\s*)[-*] \*\*(.+)")
IDENT = re.compile(rf"^({ID})(?=[\s*:.—–-]|$)")
HEADING = re.compile(r"^#{2,3} (.+)")


def slug(value: str) -> str:
    return re.sub(r"[^a-z0-9]+", "-", value.lower()).strip("-")[:70]


def extract(text: str) -> list[dict]:
    lines = text.splitlines(keepends=True)
    starts = []
    section = ""
    eligible = False
    for i, line in enumerate(lines):
        heading = HEADING.match(line)
        if heading:
            section = heading[1].strip()
            eligible = not (section.startswith(("Paused", "How to read", "Rules every", "Other sessions",
                                                "Sessions of the first")))
            starts.append((i, None, section))
            continue
        match = START.match(line)
        if not match or not eligible:
            continue
        ident = IDENT.match(match[2])
        # Nested non-ID bold bullets are detail belonging to their containing task.
        if not ident and match[1]:
            continue
        title = "".join(lines[i:i + 5]).split("**", 2)[1]
        title = re.sub(r"\s+", " ", title).strip()
        task_id = ident[1] if ident else "LEGACY-" + slug(title)
        starts.append((i, {"legacy_id": task_id, "title": title, "section": section}, section))
    records = []
    for at, (i, record, _) in enumerate(starts):
        if record is None:
            continue
        end = starts[at + 1][0] if at + 1 < len(starts) else len(lines)
        record.update(line=i + 1, end=end, text="".join(lines[i:end]).rstrip())
        records.append(record)
    return records


def area_for(section: str, title: str) -> str:
    if section.startswith(("MAPEDIT", "1.", "2.", "B.", "Y.")):
        return "geometry/presentation"
    if section.startswith("FIXME"):
        return "bugfix"
    if section.startswith("P."):
        return "performance"
    if section.startswith("T."):
        return "tests/tooling"
    if section.startswith("A."):
        return "assets"
    if section.startswith(("9.", "10.")) or "HUD" in section:
        return "interface"
    return section.split(". ", 1)[-1]


def classify(record: dict) -> tuple[str, str, str]:
    ident, section, text = record["legacy_id"], record["section"], record["text"]
    kind = "mapedit" if ident.startswith("MAPEDIT.") else "fix" if ident.startswith("FIX.") else "feature"
    priority = "P1" if kind == "mapedit" or section.startswith(("1.", "2.", "B.")) else "P2"
    if kind == "fix" and re.search(r"ground|roof|wall|cliff|room|map|geometry|arrow", record["title"], re.I):
        priority = "P1"
    status = "needs-review"
    first = text.split("\n\n", 1)[0]
    completed = re.search(r"\b(?:done|fixed|closed|finished)\s+(?:on\s+)?2026-", first, re.I)
    visual = re.search(r"unverified|unseen|not (?:yet )?seen|not looked at|pictures? (?:owed|for the user)", text, re.I)
    remaining = re.search(r"\b(?:left:|open:|still open|not built|not started|remains? to|owed:)\s*\S", text, re.I)
    if completed and not remaining:
        status = "needs-verification" if visual else "done"
    if section.startswith("Z.") or re.search(r"parked by the user", first, re.I):
        status, priority = "parked", "P3"
    elif section.startswith("U."):
        status = "needs-decision"
        if re.search(r"map|roof|town|gates|redhorn|chasm|ship", record["title"], re.I):
            kind, priority = "mapedit", "P1"
    elif section.startswith(("V.", "L.")):
        status = "needs-verification"
    return kind, status, priority


def migrate(text: str, evidence: dict | None = None) -> list[dict]:
    grouped = collections.defaultdict(list)
    for record in extract(text):
        grouped[record["legacy_id"]].append(record)
    overrides = (evidence or {}).get("items", {})
    output = []
    for legacy_id, sources in grouped.items():
        # These reused IDs are different requests, not variants of the same ticket.
        collisions = legacy_id in {"R.3", "9.12"}
        packages = [[s] for s in sources] if collisions else [sources]
        for at, package in enumerate(packages):
            record = dict(package[0])
            ident = legacy_id if at == 0 else legacy_id + ("-ledge" if legacy_id == "R.3" else "-menu")
            record["text"] = "\n\n".join(p["text"] for p in package)
            # Parked pointer and full parked entry are one record.
            if any(p["section"].startswith("Z.") for p in package):
                record["section"] = next(p["section"] for p in package if p["section"].startswith("Z."))
            kind, status, priority = classify(record)
            override = overrides.get(ident, overrides.get(legacy_id, {})) if not collisions or at == 0 else overrides.get(ident, {})
            status = override.get("status", status)
            priority = override.get("priority", priority)
            record.update(id=ident, kind=kind, status=status, priority=priority,
                          area=area_for(record["section"], record["title"]), sources=package, triage=override)
            output.append(record)
    return output


def record_markdown(record: dict, source_hash: str) -> str:
    metadata = {key: record[key] for key in ("id", "kind", "status", "priority", "area", "legacy_id")}
    metadata.update(owner="unassigned", source=SOURCE, source_sha256=source_hash,
                    source_lines=",".join(f"{p['line']}-{p['end']}" for p in record["sources"]))
    header = "---\n" + "".join(f"{k}: {json.dumps(v, ensure_ascii=False)}\n" for k, v in metadata.items()) + "---\n"
    triage = record["triage"]
    evidence = triage.get("evidence", "Legacy source retained; implementation and remaining scope not independently rechecked.")
    reason = triage.get("reason", "Priority follows current geometry/presentation focus; review the dated scope before implementation.")
    if not isinstance(evidence, str):
        evidence = json.dumps(evidence, ensure_ascii=False)
    acceptance = {
        "mapedit": "Review the named rooms/frames; apply a reversible authored edit with provenance and undo. Compare direction/overlap/arrow checks and retain before/after evidence. Presentation acceptance remains explicit.",
        "fix": "Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.",
        "feature": "Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.",
    }[record["kind"]]
    body = f"\n# {record['title']}\n\n## Current triage\n\n{reason}\n\nEvidence: {evidence}\n"
    if record["legacy_id"] != record["id"]:
        body += f"\nThe legacy ID `{record['legacy_id']}` was reused for different requests. This record has a distinct stable suffix.\n"
    body += f"\n## Acceptance and validation\n\n{acceptance}\n\nUse the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.\n\n## Imported scope and evidence\n\nThe following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.\n\n"
    for part in record["sources"]:
        body += f"### Source lines {part['line']}–{part['end']}\n\n" + part["text"] + "\n\n"
    return (header + body).rstrip() + "\n"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    source = (ROOT / SOURCE).read_bytes()
    evidence_file = ROOT / "docs/tasks/archive/project-setup/triage-evidence.json"
    evidence = json.loads(evidence_file.read_text()) if evidence_file.exists() else {}
    records = migrate(source.decode(), evidence)
    print(json.dumps({"records": len(records), "kinds": dict(collections.Counter(r['kind'] for r in records)),
                      "statuses": dict(collections.Counter(r['status'] for r in records))}, indent=2))
    if args.write:
        destination = ROOT / "docs/tasks/backlog"
        if destination.exists() and any(destination.iterdir()):
            parser.error("backlog is nonempty; edit records and use task_index.py, do not rerun migration")
        for record in records:
            directory = destination / ("mapedits" if record["kind"] == "mapedit" else "fixes" if record["kind"] == "fix" else "features")
            directory.mkdir(parents=True, exist_ok=True)
            (directory / f"{record['id']}.md").write_text(record_markdown(record, hashlib.sha256(source).hexdigest()))


if __name__ == "__main__":
    main()
