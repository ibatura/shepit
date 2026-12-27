#!/usr/bin/env python3
"""Serves this Mac's models to Shepit Check (scripts/try.sh --check) as Hugging Face does: under the same paths, through a
redirect, whole or from where a Range says. Only this Mac can ask. Reads the models, writes nothing.

  tests/model-server.py [--slow MB_PER_SECOND] [--cut BYTES] [--damage] [--models FOLDER] [--port 8750]

  --cut     every answer stops after so many bytes, as when a connection is lost
  --damage  the first byte of every answer is wrong
"""
import argparse, os, re, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

# A repository's path on the server, up to the file's own, and where the file is here (ModelSources in ModelDownloader.swift).
FOLDERS = [
    (r"/(?:ggerganov/whisper\.cpp|ggml-org/whisper-vad)/resolve/main/", ""),
    (r"/argmaxinc/whisperkit-coreml/resolve/\w+/openai_whisper-large-v3-v20240930/", "whisperkit/large-v3-turbo"),
    (r"/argmaxinc/whisperkit-coreml/resolve/\w+/openai_whisper-large-v3/", "whisperkit/large-v3"),
    (r"/openai/whisper-large-v3/resolve/\w+/", "whisperkit/tokenizer"),
    (r"/FluidInference/parakeet-tdt-0\.6b-v3-coreml/resolve/\w+/", "parakeet/parakeet-tdt-0.6b-v3"),
    (r"/FluidInference/silero-vad-coreml/resolve/\w+/", "silero-vad"),
    (r"/FluidInference/speaker-diarization-coreml/resolve/\w+/", "diarization"),
]
PIECE = 256 * 1024


class Models(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def do_GET(self):
        if not self.path.startswith("/cdn/"):
            self.send_response(302)
            self.send_header("Location", "/cdn" + self.path)
            self.send_header("Content-Length", "0")
            return self.end_headers()
        file = self.file(self.path.removeprefix("/cdn"))
        if not file:
            return self.send_error(404)
        size = os.path.getsize(file)
        asked = re.fullmatch(r"bytes=(\d+)-", self.headers.get("Range", ""))
        start = int(asked[1]) if asked else 0
        if start and start >= size:
            return self.send_error(416)
        self.send_response(206 if asked else 200)
        if asked:
            self.send_header("Content-Range", f"bytes {start}-{size - 1}/{size}")
        self.send_header("Content-Type", "application/octet-stream")
        self.send_header("Content-Length", str(size - start))
        self.end_headers()
        self.send(file, start, size)

    def file(self, path):
        for pattern, folder in FOLDERS:
            found = re.match(pattern, path)
            if found and ".." not in path and "//" not in path:  # join would take what follows "//" for a full path
                file = os.path.join(options.models, folder, path[found.end():])
                return file if os.path.isfile(file) else None

    def send(self, file, start, size):
        left = min(size - start, options.cut or size)
        with open(file, "rb") as source:
            source.seek(start)
            first = options.damage
            while left > 0:
                piece = source.read(min(PIECE, left))
                left -= len(piece)
                if first:
                    piece, first = bytes([piece[0] ^ 255]) + piece[1:], False
                try:
                    self.wfile.write(piece)
                except (BrokenPipeError, ConnectionResetError):  # Cancel, or Shepit was quit
                    break
                if options.slow:
                    time.sleep(len(piece) / (options.slow * 1e6))
        if options.cut:
            self.close_connection = True


parser = argparse.ArgumentParser(usage=__doc__)
parser.add_argument("--slow", type=float)
parser.add_argument("--cut", type=int)
parser.add_argument("--damage", action="store_true")
parser.add_argument("--models", default=os.path.expanduser("~/.local/share/dictation/models"))
parser.add_argument("--port", type=int, default=8750)
options = parser.parse_args()
ThreadingHTTPServer(("127.0.0.1", options.port), Models).serve_forever()
