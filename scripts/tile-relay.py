#!/usr/bin/env python3
"""Relay on this computer for build.protomaps.com. The server stops long requests, and pmtiles then starts the extract again. The relay gets each range in small parts and repeats only the part that failed.
Usage: tile-relay.py <port>. Then use http://127.0.0.1:<port>/<date>.pmtiles as the tile address."""
import http.client
import http.server
import queue
import re
import sys
import time

PART = 8 << 20
# A new connection can take 10 seconds, so the parts use the open ones again.
idle = queue.LifoQueue()


def get(path, first, last, tag):
    for _ in range(60):
        try:
            line = idle.get_nowait()
        except queue.Empty:
            line = http.client.HTTPSConnection("build.protomaps.com", timeout=20)
        try:
            line.request("GET", path, headers={"Range": f"bytes={first}-{last}", "User-Agent": "pmtiles-relay"} | ({"If-Match": tag} if tag else {}))
            answer = line.getresponse()
            data = answer.read()
            if answer.status in (404, 412, 416):
                return answer.status, b"", 0, ""
            if answer.status != 206:
                raise OSError(answer.status)
            size = int(answer.headers["Content-Range"].split("/")[1])
            if len(data) != min(last, size - 1) - first + 1:
                raise OSError("the part is not complete")
            idle.put(line)
            return 206, data, size, answer.headers["ETag"]
        except (OSError, http.client.HTTPException) as error:
            line.close()
            print(time.strftime("%T"), first, repr(error), file=sys.stderr, flush=True)
            time.sleep(2)
    raise ConnectionError("60 tries failed")


class Relay(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def do_GET(self):
        first, last = map(int, re.fullmatch(r"bytes=(\d+)-(\d+)", self.headers["Range"]).groups())
        status, data, size, tag = get(self.path, first, min(last, first + PART - 1), self.headers["If-Match"])
        if status != 206:
            self.send_response(status)
            self.send_header("Content-Length", "0")
            return self.end_headers()
        last = min(last, size - 1)
        self.send_response(206)
        for name, value in {"Content-Length": last - first + 1, "Content-Range": f"bytes {first}-{last}/{size}", "ETag": tag}.items():
            self.send_header(name, str(value))
        self.end_headers()
        self.wfile.write(data)
        # All parts are from one version of the file. A failure closes the connection, so pmtiles sees an incomplete answer.
        self.close_connection = True
        for start in range(first + PART, last + 1, PART):
            status, data, _, _ = get(self.path, start, min(last, start + PART - 1), tag)
            if status != 206:
                return
            self.wfile.write(data)

    def log_message(self, *_):
        pass


if __name__ == "__main__":
    http.server.ThreadingHTTPServer(("127.0.0.1", int(sys.argv[1])), Relay).serve_forever()
