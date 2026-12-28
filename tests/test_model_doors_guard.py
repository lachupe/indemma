import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from tools import model_doors  # noqa: E402


class Guard(unittest.TestCase):
    def test_a_rebuild_that_lacks_an_asset_models_row_is_refused_and_a_deleted_kit_design_is_not(self):
        kept = {"town/meshy-shire/House": {}, "res://data/house_kit/plain/gone.json": {}, "res://data/house_kit/plain/stays.json": {}}
        made = {"res://data/house_kit/plain/stays.json": {}}
        self.assertEqual(model_doors.vanishing(kept, made), ["town/meshy-shire/House"])
        self.assertEqual(model_doors.vanishing(kept, kept), [])

    def test_the_stored_table_never_holds_fewer_rows_than_the_models_it_names_and_the_writer_refuses_to_shrink_it(self):
        import io
        import json
        from contextlib import redirect_stdout
        with open(os.path.join(ROOT, "data", "model_doors.json"), encoding="utf-8") as handle:
            kept = json.load(handle)["models"]
        lacking = [k for k in model_doors.names() if k not in kept]
        if not model_doors.names():
            out = io.StringIO()
            with redirect_stdout(out):
                code = model_doors.main(["--check"])
            self.assertEqual(code, 2, out.getvalue())
        else:
            self.assertEqual(lacking, [])


if __name__ == "__main__":
    unittest.main()
