from http.server import BaseHTTPRequestHandler, HTTPServer
import json

class BridgeHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path != "/status":
            self.send_error(404)
            return

        response = {
            "service": "Bionic Bridge",
            "status": "online",
            "version": "0.1.0"
        }

        data = json.dumps(response).encode("utf-8")

        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def log_message(self, format, *args):
        print(f"[HTTP] {format % args}")

server = HTTPServer(("127.0.0.1", 8765), BridgeHandler)

print("Bionic Bridge test server listening on http://127.0.0.1:8765")
server.serve_forever()
