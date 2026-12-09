"""The board as a page (tools/status_page.py, FEAT.583): every block of the board is a section, what the events say
is shown as text, and the server answers with the page."""
import sys
import threading
import unittest
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import status_board  # noqa: E402
import status_page  # noqa: E402
import status_store  # noqa: E402

NOW = status_store.moment("2026-12-09T12:00:00Z")


def board(text: str = "plain") -> dict:
    return {"main": "abc", "notes": ["origin could not be fetched"], "records": [], "branches": [], "machines": [],
            "events": [{"at": "2026-12-09T11:00:00Z", "machine": "one", "kind": "note", "topic": "board", "text": text}]}


class Page(unittest.TestCase):
    def test_every_block_of_the_board_is_a_section_of_the_page(self):
        text = status_page.page(board(), NOW)
        titles = [title for title, _ in status_board.blocks(board(), NOW, None, 12)[1:]]
        self.assertGreater(len(titles), 4)
        self.assertEqual(text.count("<section"), len(titles))
        for title in titles:
            self.assertIn(f'id="{status_page.anchor(title)}"', text)
        self.assertIn("origin could not be fetched", text)

    def test_the_blocks_are_the_boards_own_lines(self):
        found = status_board.blocks(board(), NOW, None, 8)
        joined = "\n".join([*found[0][1], *(line for title, said in found[1:] for line in (f"\n== {title}", *said))])
        self.assertEqual(joined, status_board.render(board(), NOW))

    def test_words_from_an_event_are_shown_as_text_never_as_markup(self):
        text = status_page.page(board("<script>alert(1)</script>"), NOW)
        self.assertNotIn("<script>", text)
        self.assertIn("&lt;script&gt;", text)


class Served(unittest.TestCase):
    def setUp(self):
        self.calls = 0

        def collect():
            self.calls += 1
            return board()

        self.served = status_page.server(status_page.Source(collect=collect), "127.0.0.1", 0)
        self.addCleanup(self.served.server_close)
        self.addCleanup(self.served.shutdown)
        threading.Thread(target=self.served.serve_forever, daemon=True).start()
        self.url = f"http://127.0.0.1:{self.served.server_address[1]}"

    def test_the_server_answers_with_the_page_and_collects_once_while_it_is_fresh(self):
        for _ in range(2):
            with urllib.request.urlopen(self.url + "/", timeout=10) as answer:
                self.assertIn("Indemma status", answer.read().decode())
        self.assertEqual(self.calls, 1)

    def test_any_other_path_is_not_found(self):
        with self.assertRaises(urllib.error.HTTPError) as refused:
            urllib.request.urlopen(self.url + "/events", timeout=10)
        self.assertEqual(refused.exception.code, 404)


if __name__ == "__main__":
    unittest.main()
