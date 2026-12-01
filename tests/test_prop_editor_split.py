"""FEAT.364: the geometry editor is gone, and nothing names it again.

The prop editor (OverlayEditor, its panel, SelectionMarker, OverlayRelayout) is all that is left under src/runtime/editor/.
This forbids the old way across the tree: no src/ or tools/ GDScript file names a deleted editor class or file, and the
editor's folder holds only the prop editor and its two shared pieces. Held at 0, no allowance.

    python3 -m unittest tests.test_prop_editor_split
"""
# guards: src/**/*.gd tools/**/*.gd src/runtime/editor/
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
EDITOR = ROOT / "src/runtime/editor"

# The deleted editor's classes and files, and the extension seam and typed help that went with it.
DELETED = ["GeometryEditor", "GeometryPointer", "GeometryFields", "GeometryNear", "ReviewViews", "ClashMarks", "PointerDrop",
           "PortalMarks", "LostMarks", "EditorHelp", "EditorExtension", "geometry_editor", "geometry_pointer", "geometry_fields",
           "geometry_near", "review_views", "clash_marks", "pointer_drop", "portal_marks", "lost_marks", "editor_help",
           "editor_extension", "editor_move_probe"]
PATTERN = re.compile(r"\b(" + "|".join(DELETED) + r")\b")

# What the editor's folder may hold: the prop editor (props/), the selection marker and the shared relayout.
ALLOWED = {"props", "selection_marker.gd", "selection_marker.gd.uid", "overlay_relayout.gd", "overlay_relayout.gd.uid"}


def gd_files():
    return sorted(list((ROOT / "src").rglob("*.gd")) + list((ROOT / "tools").rglob("*.gd")))


class GeometryEditorIsGone(unittest.TestCase):
    def test_the_tree_has_files_to_scan(self):
        names = {p.name for p in gd_files()}
        self.assertTrue({"overlay_editor.gd", "overlay_relayout.gd", "geometry_ops.gd"} <= names)

    def test_no_file_names_the_deleted_editor(self):
        found = []
        for path in gd_files():
            for number, line in enumerate(path.read_text().splitlines(), 1):
                if PATTERN.search(line):
                    found.append(f"{path.relative_to(ROOT)}:{number}: {line.strip()[:100]}")
        self.assertEqual(found, [], "the geometry editor is gone: edits go through GeometryOps / tools/geo_tool.gd")

    def test_the_editor_folder_holds_only_the_prop_editor(self):
        extra = sorted(p.name for p in EDITOR.iterdir() if p.name not in ALLOWED)
        self.assertEqual(extra, [], "src/runtime/editor/ holds only props/, selection_marker.gd and overlay_relayout.gd")


if __name__ == "__main__":
    unittest.main()
