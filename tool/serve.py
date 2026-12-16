"""Serve the compiled Flutter app on a stable, local-only origin."""
from http.client import HTTPConnection
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from functools import partial
from pathlib import Path
import webbrowser

ROOT = Path(__file__).resolve().parents[1] / "build" / "web"
HOST, PORT = "127.0.0.1", 8765
URL = f"http://{HOST}:{PORT}/"


def already_running():
    # Keep the origin stable and avoid a second Windows socket on the same port.
    client = HTTPConnection(HOST, PORT, timeout=3)
    try:
        client.request("GET", "/")
        if client.getresponse().read(8192) != (ROOT / "index.html").read_bytes():
            raise SystemExit("Port 8765 is already in use by another app.")
        return True
    except ConnectionRefusedError:
        return False
    finally:
        client.close()


def main():
    if not (ROOT / "main.dart.js").is_file():
        raise SystemExit("Build the web app with flutter build web --no-web-resources-cdn.")
    if already_running():
        webbrowser.open(URL)
        return
    handler = partial(SimpleHTTPRequestHandler, directory=str(ROOT))
    with ThreadingHTTPServer((HOST, PORT), handler) as server:
        print(f"diAIry  {URL}   (Ctrl+C to stop)")
        webbrowser.open(URL)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass


if __name__ == "__main__":
    main()
