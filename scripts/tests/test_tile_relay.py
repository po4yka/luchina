"""Check that the tile relay gives the exact bytes of a range when the server loses connections."""

import contextlib
import http.client
import http.server
import importlib.util
import io
import re
import threading
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest import mock

SCRIPT = Path(__file__).resolve().parents[1] / "tile-relay.py"
spec = importlib.util.spec_from_file_location("tile_relay", SCRIPT)
tool = importlib.util.module_from_spec(spec)
spec.loader.exec_module(tool)

FILE = bytes(range(256)) * 5


class Server:
    """Each second request is cut short or fails."""

    calls = 0

    def __init__(self, *_, **__):
        pass

    def request(self, _, path, headers):
        self.path, (self.first, self.last) = path, map(int, re.findall(r"\d+", headers["Range"]))

    def getresponse(self):
        Server.calls += 1
        if self.path != "/a.pmtiles":
            return SimpleNamespace(status=404, read=lambda: b"", headers={})
        if Server.calls % 4 == 2:
            raise http.client.RemoteDisconnected("closed")
        data = FILE[self.first:self.last + 1]
        return SimpleNamespace(status=206, read=lambda: data[:-1] if Server.calls % 4 == 0 else data,
                               headers={"Content-Range": f"bytes {self.first}-{self.last}/{len(FILE)}", "ETag": '"1"'})

    def close(self):
        pass


class TileRelayTests(unittest.TestCase):
    def ask(self, path, span):
        line = REAL("127.0.0.1", self.server.server_port, timeout=10)
        self.addCleanup(line.close)
        line.request("GET", path, headers={"Range": f"bytes={span}"})
        answer = line.getresponse()
        return answer.status, answer.read(), answer.headers

    def setUp(self):
        for patch in (mock.patch.object(tool, "PART", 100), mock.patch.object(tool.time, "sleep"),
                      mock.patch.object(tool.http.client, "HTTPSConnection", Server), contextlib.redirect_stderr(io.StringIO())):
            patch.__enter__()
            self.addCleanup(patch.__exit__, None, None, None)
        self.server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), tool.Relay)
        threading.Thread(target=self.server.serve_forever, daemon=True).start()
        self.addCleanup(self.server.server_close)
        self.addCleanup(self.server.shutdown)

    def test_lost_connections_do_not_change_the_data(self):
        for first, last in ((0, 0), (7, 1006), (1200, 5000)):
            status, data, headers = self.ask("/a.pmtiles", f"{first}-{last}")
            self.assertEqual((status, data), (206, FILE[first:last + 1]))
            self.assertEqual(headers["Content-Range"], f"bytes {first}-{min(last, len(FILE) - 1)}/{len(FILE)}")
        self.assertGreater(Server.calls, 12)

    def test_a_missing_file_stays_missing(self):
        self.assertEqual(self.ask("/b.pmtiles", "0-9")[:2], (404, b""))


REAL = http.client.HTTPConnection

if __name__ == "__main__":
    unittest.main()
