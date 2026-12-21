from __future__ import annotations

import json
from pathlib import Path

from tools.house_lab import parts as P

PATH = Path(__file__).resolve().parents[2] / "data" / "house_kit" / "materials.json"
SCHEMA = "house-materials-1"


def load(path: Path = PATH) -> dict:
    doc = json.loads(path.read_text(encoding="utf-8"))
    if doc.get("schema") != SCHEMA:
        raise ValueError(f"{path}: schema {doc.get('schema')!r}, want {SCHEMA}")
    return doc


def layer_ids(doc: dict) -> list[str]:
    return [str(layer["id"]) for layer in doc["layers"]]


def layer_index(doc: dict, key: str) -> int | None:
    entry = doc["materials"][key]
    return layer_ids(doc).index(entry["layer"]) if "layer" in entry else None


def kit_keys() -> set[str]:
    return set(P.MATERIALS.values()) | {c.material for c in P.COVERINGS.values()} | {P.material("")}
