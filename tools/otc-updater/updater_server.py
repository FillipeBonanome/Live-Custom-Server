#!/usr/bin/env python3
"""Servidor de atualização do OTClientV8 (sem dependências externas).

- POST /api/updater  -> JSON no formato que modules/updater/updater.lua espera
- GET  /files/<path> -> arquivos listados no manifest (nada fora dele é servido)
- GET  /status       -> texto simples, para testar no navegador

Checksum = CRC32 em hex minúsculo de 8 dígitos (igual a g_resources.fileChecksum).
Chaves do manifest têm barra inicial (/data/..., /modules/...), como o client espera.
"""
import json
import os
import sys
import threading
import time
import zlib
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import unquote, urlsplit

HERE = os.path.dirname(os.path.abspath(__file__))
SCAN_INTERVAL = 5  # segundos entre re-varreduras da pasta (só relê o que mudou)


def load_config():
    path = os.environ.get("OTC_UPDATER_CONFIG") or os.path.join(HERE, "config.json")
    with open(path, encoding="utf-8") as f:
        cfg = json.load(f)
    cfg["source"] = os.path.abspath(os.path.join(HERE, cfg["source"]))
    return cfg


PLACEHOLDER = b"__UPDATER_URL__"  # no init.lua do repositório; o IP real fica só no config.json local


def patched_init(path, cfg):
    """init.lua com o placeholder trocado pela URL real do updater (em memória)."""
    with open(path, "rb") as f:
        data = f.read()
    url = (cfg["public_url"].rstrip("/") + cfg["api_path"]).encode("utf-8")
    return data.replace(PLACEHOLDER, url)


def crc32_file(path):
    crc = 0
    with open(path, "rb") as f:
        while True:
            chunk = f.read(1 << 20)
            if not chunk:
                break
            crc = zlib.crc32(chunk, crc)
    return format(crc & 0xFFFFFFFF, "08x")


class Manifest:
    def __init__(self, cfg):
        self.cfg = cfg
        self.lock = threading.Lock()
        self.cache = {}      # caminho absoluto -> (mtime_ns, size, crc)
        self.files = {}      # "/data/x.png" -> (caminho absoluto, crc)
        self.binaries = {}   # nome do exe -> (caminho absoluto, crc)
        self.last_scan = 0

    def _crc(self, path):
        st = os.stat(path)
        key = (st.st_mtime_ns, st.st_size)
        hit = self.cache.get(path)
        if hit and hit[0] == key:
            return hit[1]
        crc = crc32_file(path)
        self.cache[path] = (key, crc)
        return crc

    def refresh(self, force=False):
        with self.lock:
            if not force and time.time() - self.last_scan < SCAN_INTERVAL:
                return
            src = self.cfg["source"]
            skip_ext = tuple(e.lower() for e in self.cfg.get("exclude_ext", []))
            files = {}
            for entry in self.cfg["include"]:
                base = os.path.join(src, entry)
                if os.path.isfile(base):
                    walk = [(os.path.dirname(base), [], [os.path.basename(base)])]
                else:
                    walk = os.walk(base)
                for root, _dirs, names in walk:
                    for name in names:
                        if name.lower().endswith(skip_ext):
                            continue
                        full = os.path.join(root, name)
                        rel = "/" + os.path.relpath(full, src).replace(os.sep, "/")
                        if any(c in rel for c in ' #?%&+"\'<>\\'):
                            print("AVISO: ignorado (nome com caractere problemático em URL): " + rel)
                            continue
                        if rel == "/init.lua":
                            data = patched_init(full, self.cfg)
                            files[rel] = (full, format(zlib.crc32(data) & 0xFFFFFFFF, "08x"), data)
                        else:
                            files[rel] = (full, self._crc(full), None)
            binaries = {}
            for name in self.cfg["binaries"].values():
                full = os.path.join(src, name)
                if os.path.isfile(full):
                    binaries[name] = (full, self._crc(full))
            self.files = files
            self.binaries = binaries
            self.last_scan = time.time()

    def response_for(self, platform):
        self.refresh()
        out = {
            "url": self.cfg["public_url"].rstrip("/") + "/files",
            "files": {k: v[1] for k, v in self.files.items()},
            "keepFiles": False,
        }
        exe = None
        for token, name in self.cfg["binaries"].items():
            if token.upper() in (platform or "").upper():
                exe = name
                break
        if exe and exe in self.binaries:
            out["binary"] = {"file": "/" + exe, "checksum": self.binaries[exe][1]}
        return out

    def resolve(self, rel):
        """Devolve (caminho, bytes_em_memoria_ou_None) ou None."""
        self.refresh()
        if rel in self.files:
            return self.files[rel][0], self.files[rel][2]
        name = rel.lstrip("/")
        if name in self.binaries and "/" not in name:
            return self.binaries[name][0], None
        return None


def make_handler(manifest, cfg):
    api_path = urlsplit(cfg["public_url"] + cfg["api_path"]).path

    class Handler(BaseHTTPRequestHandler):
        protocol_version = "HTTP/1.1"
        server_version = "otc-updater"

        def log_message(self, fmt, *args):
            sys.stdout.write("%s %s %s\n" % (time.strftime("%H:%M:%S"), self.client_address[0], fmt % args))
            sys.stdout.flush()

        def _send(self, code, body=b"", ctype="text/plain; charset=utf-8"):
            self.send_response(code)
            self.send_header("Content-Type", ctype)
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            if self.command != "HEAD":
                self.wfile.write(body)

        def do_POST(self):
            path = urlsplit(self.path).path
            length = int(self.headers.get("Content-Length") or 0)
            raw = self.rfile.read(min(length, 65536)) if length else b""
            if path != api_path:
                return self._send(404, b"not found")
            try:
                req = json.loads(raw.decode("utf-8")) if raw else {}
            except ValueError:
                req = {}
            platform = req.get("platform", "") if isinstance(req, dict) else ""
            data = manifest.response_for(platform)
            print("   update check: platform=%s version=%s build=%s -> %d arquivos"
                  % (platform, req.get("version"), req.get("build"), len(data["files"])))
            self._send(200, json.dumps(data).encode("utf-8"), "application/json")

        def do_GET(self):
            self._serve_get()

        def do_HEAD(self):
            self._serve_get()

        def _serve_get(self):
            path = unquote(urlsplit(self.path).path)
            if path == "/status":
                manifest.refresh()
                return self._send(200, ("ok\n%d arquivos\n" % len(manifest.files)).encode())
            if not path.startswith("/files/"):
                return self._send(404, b"not found")
            found = manifest.resolve(path[len("/files"):])
            if not found:
                return self._send(404, b"not found")
            full, mem = found
            if mem is not None:
                return self._send(200, mem, "application/octet-stream")
            try:
                size = os.path.getsize(full)
                self.send_response(200)
                self.send_header("Content-Type", "application/octet-stream")
                self.send_header("Content-Length", str(size))
                self.end_headers()
                if self.command == "HEAD":
                    return
                with open(full, "rb") as f:
                    while True:
                        chunk = f.read(1 << 18)
                        if not chunk:
                            break
                        self.wfile.write(chunk)
            except (OSError, ConnectionError):
                self.close_connection = True

    return Handler


def main():
    cfg = load_config()
    manifest = Manifest(cfg)
    manifest.refresh(force=True)
    print("Fonte: %s" % cfg["source"])
    print("%d arquivos no manifest; executáveis: %s" % (len(manifest.files), ", ".join(manifest.binaries) or "nenhum"))
    print("Endpoint do updater: %s%s" % (cfg["public_url"], cfg["api_path"]))
    server = ThreadingHTTPServer((cfg.get("bind", "0.0.0.0"), int(cfg["port"])), make_handler(manifest, cfg))
    print("Escutando na porta %s (Ctrl+C para parar)" % cfg["port"])
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
