# tier: fast
import json
import re
import subprocess
import unittest
from html.parser import HTMLParser
from http.client import HTTPResponse
from io import BytesIO
from pathlib import Path
from types import SimpleNamespace
from urllib.parse import urljoin

from tools.layout_editor.server import LayoutEditorHandler

ASSETS = Path(__file__).resolve().parents[1] / "tools/layout_editor"
IMPORT = re.compile(r"""(?:^|;)\s*import\s*(?:[\w*$,\s{}]+?\s+from\s*)?["']([^"']+)["']""", re.MULTILINE)


class MemoryConnection:
    def __init__(self, data):
        self.data = data
        self.output = bytearray()

    def makefile(self, mode, *args):
        assert mode == "rb"
        return BytesIO(self.data)

    def sendall(self, data):
        self.output.extend(data)


class PageFiles(HTMLParser):
    def __init__(self):
        super().__init__()
        self.modules = []
        self.styles = []
        self.imports = {}
        self.in_import_map = False

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if tag == "link" and attrs.get("rel") == "stylesheet":
            self.styles.append(attrs["href"])
        if tag == "script":
            self.in_import_map = attrs.get("type") == "importmap"
            if attrs.get("type") == "module":
                self.modules.append(attrs["src"])

    def handle_endtag(self, tag):
        if tag == "script":
            self.in_import_map = False

    def handle_data(self, data):
        if self.in_import_map:
            self.imports = json.loads(data)["imports"]


class LayoutEditorPage(unittest.TestCase):
    def test_page_javascript_syntax_and_description_excerpt(self):
        for path in sorted((ASSETS / "page").glob("*.js")):
            with self.subTest(path=path.name):
                subprocess.run(["node", "--check", str(path)], check=True)
        subprocess.run(["node", "tests/layout_editor_details.test.mjs"], cwd=ASSETS.parents[1], check=True)

    def get_asset(self, route):
        connection = MemoryConnection(f"GET {route} HTTP/1.1\r\nHost: localhost\r\n\r\n".encode())
        LayoutEditorHandler(connection, ("127.0.0.1", 0), SimpleNamespace(assets=ASSETS))
        response = HTTPResponse(MemoryConnection(connection.output))
        response.begin()
        self.assertEqual(response.status, 200, route)
        return response.headers.get_content_type(), response.read().decode("utf-8")

    def test_layout_editor_page_and_import_graph(self):
        mime, html = self.get_asset("/")
        self.assertEqual(mime, "text/html")
        self.assertEqual(self.get_asset("/index.html"), (mime, html))
        page = PageFiles()
        page.feed(html)
        self.assertEqual(page.modules, ["/editor.js"])
        self.assertEqual(page.styles, ["/editor.css"])
        self.assertEqual(self.get_asset(page.styles[0])[0], "text/css")
        self.assertEqual(page.imports, {
            "three": "/vendor/three.module.min.js",
            "three/addons/controls/OrbitControls.js": "/vendor/OrbitControls.js",
        })

        pending = page.modules.copy()
        modules = {}
        while pending:
            route = pending.pop()
            if route in modules:
                continue
            mime, source = self.get_asset(route)
            self.assertIn(mime, {"text/javascript", "application/javascript"}, route)
            modules[route] = IMPORT.findall(source)
            for name in modules[route]:
                if name in page.imports:
                    pending.append(page.imports[name])
                else:
                    self.assertTrue(name.startswith(("./", "../", "/")), (route, name))
                    pending.append(urljoin(route, name))

        self.assertLessEqual(set(page.imports.values()), modules.keys())
        self.assertIn("three", modules[page.imports["three/addons/controls/OrbitControls.js"]])
