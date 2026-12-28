import json
import os
import sys
import tempfile
from pathlib import Path

tree, world, out = (Path(a).resolve() for a in sys.argv[1:4])
sys.path[:0] = [str(tree), str(tree / "tools")]
import house_drawers
from tools.house_lab import elven_roofs

with tempfile.TemporaryDirectory() as held:
    root = Path(held)
    (root / "data").mkdir()
    (root / "data" / "world").symlink_to(world)
    for entry in (tree / "data").iterdir():
        if entry.name != "world":
            (root / "data" / entry.name).symlink_to(entry)
    elven_roofs.ROOT = root
    doc = elven_roofs.build("", house_drawers.Baked(str(root)))
out.write_text(json.dumps(doc, separators=(",", ":")), encoding="utf-8")
old = json.loads((tree / "data/house_kit/elven_roofs.json").read_text())
for part in ("roofs", "homes"):
    a, b = old[part], doc[part]
    print(part, len(a), "->", len(b), "new", sorted(set(b) - set(a), key=int), "gone", sorted(set(a) - set(b), key=int),
          "changed", sorted((r for r in set(a) & set(b) if a[r] != b[r]), key=int))
