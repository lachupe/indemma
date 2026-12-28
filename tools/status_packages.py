"""Which handed-over branches travel together (FEAT.839): git says which commit holds another, by ancestry or by content.

`read` asks git once per pair of commits and keeps the answer beside the repository; `group` nests the waiting hand-overs.
"""
import json
import os
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from typing import NamedTuple

import status_store

JOINING = ("integration/", "prep/")
JOINED_LEAST = 2
RANK = ("planned", "handed over", "assembling")
READERS = 4
STORE = "board-contents.json"


class Carrier(NamedTuple):
    state: str
    name: str
    shas: tuple[str, ...]


def joining(name: str) -> bool:
    return name.startswith(JOINING)


def group(carriers: list[Carrier], holds, width) -> dict[str, str]:
    """By handed-over or assembling branch, the name of the outermost carrier that holds all of its commit."""
    ranked = sorted(carriers, key=lambda one: (RANK.index(one.state), -max(map(width, one.shas), default=0), one.name))
    order = {one: at for at, one in enumerate(ranked)}

    def inside(child: Carrier, one: Carrier) -> bool:
        return all(any(holds(tip, sha) for tip in one.shas) for sha in child.shas)

    parent = {}
    for child in ranked:
        if child.state != "planned":
            over = next((one for one in ranked if one is not child and inside(child, one)
                         and (order[one] < order[child] or not inside(one, child))), None)
            if over:
                parent[child] = over
    found = {}
    for child in ranked:
        path = [child]
        while path[-1] in parent:
            over = parent[path[-1]]
            if over in path:
                del parent[min(path[path.index(over):], key=order.__getitem__)]
                path = [child]
            else:
                path.append(over)
        if path[-1] is not child:
            found[child] = path[-1]
    counted = [root for child, root in found.items() if child.state == "handed over"]
    return {child.name: root.name for child, root in found.items()
            if root.state != "assembling" or counted.count(root) >= JOINED_LEAST}


def merge_changes_nothing(root, into: str, sha: str) -> bool:
    merged = status_store.git(root, "merge-tree", "--write-tree", into, sha)
    tree = status_store.git(root, "rev-parse", "--verify", "-q", f"{into}^{{tree}}").stdout.strip()
    return merged.returncode == 0 and bool(tree) and merged.stdout.split("\n", 1)[0].strip() == tree


def names_changed(root, *span: str) -> set[str] | None:
    said = status_store.git(root, "diff", "--name-only", "--no-renames", "-z", *span)
    return set(filter(None, said.stdout.split("\0"))) if said.returncode == 0 else None


def kept_file(root) -> Path | None:
    folder = status_store.git(root, "rev-parse", "--path-format=absolute", "--git-common-dir").stdout.strip()
    return Path(folder) / STORE if folder else None


def load(path: Path | None) -> dict[str, bool]:
    try:
        kept = json.loads(path.read_text()) if path else {}
    except (OSError, ValueError):
        return {}
    return kept if isinstance(kept, dict) else {}


def save(path: Path | None, answers: dict[str, bool]) -> None:
    if not path:
        return
    part = path.with_name(f"{path.name}.{os.getpid()}")
    try:
        part.write_text(json.dumps(answers, sort_keys=True))
        part.replace(path)
    except OSError:
        part.unlink(missing_ok=True)


def read(root, waiting: list[str], carriers: list[str], holds, main: str = "origin/main") -> tuple[list[str], dict[str, list[str]]]:
    """The waiting commits whose merge into main changes nothing, and by waiting commit the carriers a merge of it leaves as they are."""
    top = status_store.git(root, "rev-parse", "--verify", "-q", main).stdout.strip()
    path = kept_file(root)
    before = load(path)
    answers: dict[str, bool] = {}
    with ThreadPoolExecutor(READERS) as pool:
        def ask(pairs: list[tuple[str, str]], fits=lambda pair: True) -> None:
            fresh = []
            for pair in pairs:
                key = " ".join(pair)
                if key in before:
                    answers[key] = before[key]
                else:
                    fresh.append(pair)
            said = pool.map(lambda pair: fits(pair) and merge_changes_nothing(root, *pair), fresh)
            answers.update({" ".join(pair): one for pair, one in zip(fresh, said, strict=True)})

        if top:
            ask([(top, sha) for sha in waiting])
        landed = [sha for sha in waiting if answers.get(f"{top} {sha}")]
        left = [sha for sha in waiting if sha not in landed]
        pairs = [(into, sha) for sha in left for into in carriers if into != sha and not holds(into, sha)]
        fresh = [pair for pair in pairs if " ".join(pair) not in before]
        own_of = dict.fromkeys(sha for pair in fresh for sha in pair)
        own = dict(zip(own_of, pool.map(lambda sha: names_changed(root, f"{top}...{sha}"), own_of), strict=True))
        apart_of = dict.fromkeys(sha for _, sha in fresh)
        apart = dict(zip(apart_of, pool.map(lambda sha: names_changed(root, top, sha), apart_of), strict=True))

        def could_hold(pair: tuple[str, str]) -> bool:
            into, sha = pair
            return None not in (own[into], own[sha], apart[sha]) and own[sha] & apart[sha] <= own[into]

        ask(pairs, could_hold)
    if answers != before:
        save(path, answers)
    contents: dict[str, list[str]] = {}
    for into, sha in pairs:
        if answers[f"{into} {sha}"]:
            contents.setdefault(sha, []).append(into)
    return landed, contents
