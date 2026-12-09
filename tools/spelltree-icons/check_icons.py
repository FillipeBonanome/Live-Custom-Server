"""Checks that the three places that name the icons of the spell trees agree:
  1. SpellTree.validIcons in data/lib/403-spelltree.lua (what the server accepts),
  2. ICONS in make_icons.py (what is drawn),
  3. the icon_<name>.png files in <client>/data/images/game/spelltree.
Also lists the icons the trees use. Run:  python check_icons.py "<path to otclientv8-master>"
Exit code 1 when something does not match."""
import os
import re
import sys

here = os.path.dirname(os.path.abspath(__file__))
server = os.path.abspath(os.path.join(here, "..", ".."))
client = sys.argv[1] if len(sys.argv) > 1 else None

lua = open(os.path.join(server, "data", "lib", "403-spelltree.lua"), encoding="utf-8").read()
valid = set(re.findall(r'"(\w+)"', re.search(r'validIcons = \{\}\nfor _, name in ipairs\(\{(.*?)\}\) do', lua, re.S).group(1)))

py = open(os.path.join(here, "make_icons.py"), encoding="utf-8").read()
drawn = set(re.findall(r'"(\w+)": \w+', re.search(r"ICONS = \{(.*?)\}", py, re.S).group(1)))

used = set()
for name in ("403-spelltree.lua", "403-strikes-trees.lua", "403-wave-trees.lua"):
    text = open(os.path.join(server, "data", "lib", name), encoding="utf-8").read()
    used |= set(re.findall(r'node\("\w+", "(\w+)"', text))
    used |= set(re.findall(r'icon = "(\w+)"', text))

problems = []
if valid != drawn:
    problems.append("server validIcons and make_icons.py differ: only in server %s, only drawn %s" % (sorted(valid - drawn), sorted(drawn - valid)))
if used - valid:
    problems.append("icons used by trees that the server does not accept: %s" % sorted(used - valid))
if client:
    folder = os.path.join(client, "data", "images", "game", "spelltree")
    files = set(f[5:-4] for f in os.listdir(folder) if f.startswith("icon_")) if os.path.isdir(folder) else set()
    if valid - files:
        problems.append("icons without a file in the client (run make_icons.py): %s" % sorted(valid - files))

print("icons accepted:", len(valid), "| drawn:", len(drawn), "| used by the trees:", len(used))
for text in problems:
    print("PROBLEM:", text)
if problems:
    sys.exit(1)
print("ok")
