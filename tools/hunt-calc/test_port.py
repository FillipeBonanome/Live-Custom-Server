"""Checks that the JS maths in report_template.html gives the same numbers as the Python model (needs node)."""
import json
import subprocess
import sys
import tempfile
from pathlib import Path

import build_report
import huntlib as H
import huntmap as HM
import route as RT

payload = build_report.build_payload()
tpl = Path(__file__).with_name("report_template.html").read_text(encoding="utf-8")
js = tpl[tpl.index("function classDps"):tpl.index("/* ----------------------------------------------------------------\n   Monsters") if False else tpl.index("/* ---------------------------------------------------------------- Monsters tab")]
cases = [("Knight", 100, 4), ("Druid", 37, 2.5), ("Paladin", 300, 7), ("Hydromancer", 150, 9)]
sel_h = [h for i, h in enumerate(payload["hunts"]) if i % 25 == 0 and h["rt"]]

runner = f"""
const D = {json.dumps({"model": payload["model"], "cfg": payload["cfg"], "monsters": payload["monsters"]})};
const HUNTS = {json.dumps(sel_h)};
const M = D.model, MON = D.monsters, RATE_HP = D.cfg.rateMonsterHealth;
{js}
const out = [];
for (const [cls, lvl] of {json.dumps([[c, l] for c, l, _ in cases])}) {{
  out.push({{hunts: HUNTS.map(h => evalRoute(cls, lvl, h)), mons: MON.filter((x, i) => i % 97 === 0).map(m => monsterHour(cls, lvl, 4, m))}});
}}
console.log(JSON.stringify(out));
"""
with tempfile.TemporaryDirectory() as tmp:
    f = Path(tmp) / "run.js"
    f.write_text(runner, encoding="utf-8")
    res = subprocess.run(["node", str(f)], capture_output=True, text=True, check=True)
got_all = json.loads(res.stdout)

cfgd, stages, monsters, prices = H.build_data()
keys = sorted(monsters)
mons_by_idx = {i: monsters[k] for i, k in enumerate(keys)}
model = payload["model"]
bad = 0
for (cls, lvl, pull), got in zip(cases, got_all):
    for h, g in zip(sel_h, got["hunts"]):
        e = RT.evaluate_route(model, cfgd, cls, lvl, h["rt"], mons_by_idx)
        for kp, kj in (("kills_h", "kills"), ("xp_h", "xp"), ("gold_h", "gold"), ("net_h", "net"), ("hunt_level", "hl"), ("lap", "lap"), ("period", "period")):
            if abs(e[kp] - g[kj]) > 2e-4 * max(1, abs(e[kp])):
                bad += 1
                print("MISMATCH hunt", cls, lvl, h["id"], kp, e[kp], g[kj])
    names = [keys[i] for i in range(0, len(keys), 97)]
    for key, g in zip(names, got["mons"]):
        e = H.monster_hour(model, cfgd, cls, lvl, 4, monsters[key])
        if abs(e["xp_h"] - g["xp"]) > 1e-6 * max(1, abs(e["xp_h"])):
            bad += 1
            print("MISMATCH monster", key)
print("OK: JS port matches Python" if not bad else f"{bad} mismatches")
sys.exit(1 if bad else 0)
