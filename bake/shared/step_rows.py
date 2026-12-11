import json
import os

FOLDERS = os.path.join("bake", "folders.json")


def read(project):
    with open(os.path.join(project, FOLDERS), encoding="utf-8") as handle:
        return json.load(handle)


def codes(doc):
    return {name: record for step in doc["steps"].values() for name, record in (step.get("code") or {}).items()}


def rows(doc):
    return {name: record for step in doc["steps"].values() for name, record in (step.get("rows") or {}).items()}


def row_of(record, code):
    if "code" in record:
        python, extra = code[record["code"]]["python"], code[record["code"]].get("stop", [])
    else:
        python, extra = record["python"], record.get("stop", [])
    return tuple(python), tuple(extra)


def runner(doc):
    return tuple(doc.get("runner", {}).get("modules", ()))
