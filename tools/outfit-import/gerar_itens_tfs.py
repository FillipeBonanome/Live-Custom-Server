"""Acrescenta ao items.otb e ao items.xml do servidor os itens 10.98 do TFS 1.4.x (client id >= inicial), nos client ids novos do Tibia.dat.

Uso: python gerar_itens_tfs.py <pasta data/items do TFS 1.4> <items.otb ORIGINAL (sem os itens novos)> <items.xml> <saida otb> <saida xml> [client id inicial = 10478] [base = 1226]
Cada item do TFS com client id >= inicial vira um server id novo (ultimo server id + 1 em diante, pulando 20001-20099) com client id = id + base
(o mesmo deslocamento do importar_itens.py). Flags, grupo, velocidade, luz e ordem vem do otb do TFS; nome e atributos do items.xml dele
(so os atributos que o servidor conhece, e com os ids de decayTo, transformTo, rotateTo... remapeados). Nada existente e alterado.
Gera tfs-novos-itens.csv (server id novo, client id novo, server id do TFS, client id do 10.98) ao lado do script.
"""
import os, re, struct, sys
import xml.etree.ElementTree as ET
from gerar_itens_otb import START, END, ESC, node, attr, parse_items

SERVER_KEYS = set("""absorbpercentall absorbpercentdeath absorbpercentdrown absorbpercentearth absorbpercentelements absorbpercentenergy absorbpercentfire
absorbpercenthealing absorbpercentholy absorbpercentice absorbpercentlifedrain absorbpercentmagic absorbpercentmanadrain absorbpercentphysical
absorbpercentpoison absorbpercentundefined allowpickupable ammoaction ammosave ammotype armor armorpierce article attack attackspeed basedamage
blockprojectile bonusarmor bonusdefense breakchance charges containersize corpsetype criticalchance criticaldamage damage decayto defense description
duration effect elementdeath elementearth elementenergy elementfire elementholy elementice elementphysical extradef extradefense femaletransformto
field floorchange fluidsource forcesave forceserialization forceserialize hitchance leveldoor magiclevelpoints magicpoints maletransformto maxhitchance
maxtextlen maxtextlength minlevel moveable movable name partnerdirection plural range readable replaceable replacable rotateto runespellname shoottype
showattributes showcharges showcount showduration skillaxe skillclub skilldist skillfish skillfist skillshield skillsword slottype speed start stopduration
suppressdrunk suppressdrown ticks transformdeequipto transformequipto transformto type walkstack weapontype weight writeable writeonceitemid
healthgain healthticks managain manaticks manashield invisible level count maxhitpoints""".split())

ID_KEYS = {"decayto", "transformto", "transformequipto", "transformdeequipto", "rotateto", "maletransformto", "femaletransformto", "writeonceitemid"}

def parse_full(data):
    """lista de dicts (tipo, flags, sid, cid, attrs{codigo: bytes}) dos nos de item de um otb"""
    items, i, depth = [], 4, 0
    while i < len(data):
        b = data[i]
        if b == START:
            depth += 1
            kind = data[i + 1]; i += 2
            props = bytearray()
            while i < len(data) and data[i] not in (START, END):
                if data[i] == ESC:
                    props.append(data[i + 1]); i += 2
                else:
                    props.append(data[i]); i += 1
            if depth == 2:
                flags = struct.unpack_from("<I", props, 0)[0]
                p, attrs = 4, {}
                while p < len(props):
                    code, length = props[p], struct.unpack_from("<H", props, p + 1)[0]
                    attrs[code] = bytes(props[p + 3:p + 3 + length]); p += 3 + length
                items.append(dict(kind=kind, flags=flags, sid=struct.unpack("<H", attrs[0x10])[0],
                                  cid=struct.unpack("<H", attrs[0x11])[0] if 0x11 in attrs else 0, attrs=attrs))
        elif b == END:
            depth -= 1; i += 1
        else:
            i += 1
    return items

def main():
    if len(sys.argv) < 6:
        raise SystemExit(__doc__)
    tfs_dir, otb_in, xml_in, otb_out, xml_out = sys.argv[1:6]
    first = int(sys.argv[6]) if len(sys.argv) > 6 else 10478
    base = int(sys.argv[7]) if len(sys.argv) > 7 else 1226

    tfs = parse_full(open(os.path.join(tfs_dir, "Items.otb"), "rb").read()) if os.path.exists(os.path.join(tfs_dir, "Items.otb")) else parse_full(open(os.path.join(tfs_dir, "items.otb"), "rb").read())
    otb = open(otb_in, "rb").read()
    old = parse_items(otb)
    last_server = max(s for _, _, s, _ in old)
    old_by_client = {}
    for _, _, sid, cid in old:
        if cid and cid not in old_by_client:
            old_by_client[cid] = sid

    # server ids novos
    selected = [t for t in tfs if t["cid"] >= first]
    new_sid, server = {}, last_server
    for t in selected:
        server += 1
        if 20000 < server < 20100:
            server = 20100
        new_sid[t["sid"]] = server
    tfs_client = {t["sid"]: t["cid"] for t in tfs}

    def remap(tfs_id):
        if tfs_id in new_sid:
            return new_sid[tfs_id]
        cid = tfs_client.get(tfs_id)
        return old_by_client.get(cid) if cid else None

    # otb
    nodes = bytearray()
    rows = []
    for t in selected:
        sid, cid = new_sid[t["sid"]], t["cid"] + base
        props = struct.pack("<I", t["flags"]) + attr(0x10, struct.pack("<H", sid)) + attr(0x11, struct.pack("<H", cid))
        for code in (0x14, 0x2A, 0x2B):
            if code in t["attrs"]:
                props += attr(code, t["attrs"][code])
        nodes += node(t["kind"], props)
        rows.append((sid, cid, t["sid"], t["cid"]))
    with open(otb_out, "wb") as f:
        f.write(otb[:-1]); f.write(bytes(nodes)); f.write(bytes([END]))

    # xml
    root = ET.parse(os.path.join(tfs_dir, "items.xml")).getroot()
    elements = {}
    for el in root.findall("item"):
        if "id" in el.attrib:
            elements[int(el.get("id"))] = el
        else:
            for i in range(int(el.get("fromid")), int(el.get("toid")) + 1):
                elements[i] = el
    out, dropped, no_xml = [], 0, 0
    for t in selected:
        el = elements.get(t["sid"])
        if el is None:
            no_xml += 1
            continue
        new = ET.Element("item", {"id": str(new_sid[t["sid"]])})
        for key in ("article", "name", "plural"):
            if el.get(key) is not None:
                new.set(key, el.get(key))
        for a in el.findall("attribute"):
            key, value = a.get("key"), a.get("value")
            low = key.lower()
            if low not in SERVER_KEYS:
                dropped += 1
                continue
            if low in ID_KEYS:
                mapped = remap(int(value)) if value.isdigit() else None
                if mapped is None:
                    dropped += 1
                    continue
                value = str(mapped)
            ET.SubElement(new, "attribute", {"key": key, "value": value})
        ET.indent(new, space="\t", level=1)
        out.append("\t" + ET.tostring(new, encoding="unicode").strip() + "\n")
    text = open(xml_in, encoding="utf-8-sig").read()
    cut = text.rindex("</items>")
    open(xml_out, "w", encoding="utf-8-sig", newline="").write(text[:cut] + "".join(out) + text[cut:])

    here = os.path.dirname(os.path.abspath(__file__))
    with open(os.path.join(here, "tfs-novos-itens.csv"), "w") as f:
        f.write("server_id_novo,client_id_novo,server_id_tfs,client_id_1098" + chr(10))
        for r in rows:
            f.write("%d,%d,%d,%d" % r + chr(10))
    print("itens novos:", len(rows), "| server ids", rows[0][0], "a", rows[-1][0], "| client ids", min(r[1] for r in rows), "a", max(r[1] for r in rows))
    print("no xml:", len(out), "| sem entrada no xml do TFS:", no_xml, "| atributos descartados (desconhecidos ou id sem equivalente):", dropped)

if __name__ == "__main__":
    main()
