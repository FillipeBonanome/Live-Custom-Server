#!/usr/bin/env python3
"""Monta a pasta/zip de distribuição inicial do client (primeira instalação).

O updater do OTClientV8 só funciona quando o client roda a partir de um data.zip,
então o pacote para os jogadores é: executáveis + DLLs + data.zip.
Uso: python build_client.py [pasta_de_saida]   (padrão: ./dist)
"""
import json
import os
import shutil
import sys
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(HERE, "config.json"), encoding="utf-8") as f:
    cfg = json.load(f)
src = os.path.abspath(os.path.join(HERE, cfg["source"]))
out = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else os.path.join(HERE, "dist")
skip_ext = tuple(cfg.get("exclude_ext", []))

os.makedirs(out, exist_ok=True)
zpath = os.path.join(out, "data.zip")
count = 0
with zipfile.ZipFile(zpath, "w", zipfile.ZIP_DEFLATED) as z:
    for entry in cfg["include"]:
        base = os.path.join(src, entry)
        walk = [(os.path.dirname(base), [], [os.path.basename(base)])] if os.path.isfile(base) else os.walk(base)
        for root, _d, names in walk:
            for n in names:
                if n.lower().endswith(skip_ext):
                    continue
                full = os.path.join(root, n)
                arc = os.path.relpath(full, src).replace(os.sep, "/")
                if arc == "init.lua":  # troca o placeholder pela URL real (o IP não vai para o git)
                    url = (cfg["public_url"].rstrip("/") + cfg["api_path"]).encode("utf-8")
                    z.writestr(arc, open(full, "rb").read().replace(b"__UPDATER_URL__", url))
                else:
                    z.write(full, arc)
                count += 1

for name in os.listdir(src):
    if name.lower().endswith((".dll", ".exe")):
        shutil.copy2(os.path.join(src, name), os.path.join(out, name))

print("%d arquivos em %s (%.1f MB)" % (count, zpath, os.path.getsize(zpath) / 1048576))
print("Pasta pronta para zipar e distribuir: " + out)
