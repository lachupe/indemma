import pathlib
import re
import unittest

SOURCE = pathlib.Path(__file__).resolve().parent.parent / "src"
CLIENT = re.compile(r"\bHTTP(Client|Request)\.new\(\)")


class HttpsClients(unittest.TestCase):
    def test_every_https_client_dials_through_the_connector(self):
        without = [str(path.relative_to(SOURCE)) for path in sorted(SOURCE.rglob("*.gd"))
                   if CLIENT.search(path.read_text(encoding="utf-8")) and "HttpsDialer" not in path.read_text(encoding="utf-8")]
        self.assertEqual(without, [], "an HTTPClient or HTTPRequest that dials a name itself waits on a dead IPv6 address")


if __name__ == "__main__":
    unittest.main()
