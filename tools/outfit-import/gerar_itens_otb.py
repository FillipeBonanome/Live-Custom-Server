"""Acrescenta ao items.otb do servidor os itens que importar_itens.py colocou no Tibia.dat (ids do client 11704 em diante).

Uso: python gerar_itens_otb.py <Tibia.dat do 10.98> <items.otb> <items.otb de saida> [id inicial do 10.98 = 10478]
Nada do otb existente e alterado: so ha nos novos no fim. Server ids = ultimo server id + 1 em diante, pulando 20001-20099 (o loader do
servidor trata esses ids como "20000 + id baixo"). Flags, grupo, velocidade, luz e ordem vem dos atributos do dat do 10.98.
Gera tambem otb-novos-itens.csv (server id, client id, id do 10.98) ao lado do script.
"""
import os, struct, sys
from importar_outfits import read_dat

START, END, ESC = 0xFE, 0xFF, 0xFD

def escape(b):
    out = bytearray()
    for x in b:
        if x in (START, END, ESC):
            out.append(ESC)
        out.append(x)
    return bytes(out)

def node(kind, props):
    return bytes([START, kind]) + escape(props) + bytes([END])

def attr(code, data):
    return bytes([code]) + struct.pack("<H", len(data)) + data

def convert(attrs):
    """atributos canonicos do dat -> (grupo, flags, speed, light, top order)"""
    a = {k: v for k, v in attrs}
    has = lambda n: n in a
    group = 0
    if has(0): group = 1            # ground
    elif has(4): group = 2          # container
    elif has(11): group = 11        # splash
    elif has(10): group = 12        # fluid container
    flags = 0
    def setf(bit, cond):
        nonlocal flags
        if cond: flags |= 1 << bit
    setf(0, has(12)); setf(1, has(14)); setf(2, has(15)); setf(3, has(25))
    setf(4, has(7)); setf(5, has(16)); setf(6, not has(13)); setf(7, has(5))
    top = 1 if has(1) else 2 if has(2) else 3 if has(3) else 0
    setf(13, top != 0); setf(14, has(8) or has(9)); setf(15, has(20)); setf(16, has(17))
    setf(17, has(18)); setf(18, has(19)); setf(23, has(23))
    speed = struct.unpack("<H", a[0])[0] if has(0) else None
    light = struct.unpack("<HH", a[21]) if has(21) else None
    return group, flags, speed, light, top

def parse_items(data):
    """lista de (tipo, flags, server id, client id) dos nos de item de um otb"""
    items, i = [], 4
    depth = 0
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
                p, sid, cid = 4, None, None
                while p < len(props):
                    code, length = props[p], struct.unpack_from("<H", props, p + 1)[0]
                    value = bytes(props[p + 3:p + 3 + length]); p += 3 + length
                    if code == 0x10: sid = struct.unpack("<H", value)[0]
                    if code == 0x11: cid = struct.unpack("<H", value)[0]
                items.append((kind, flags, sid, cid))
        elif b == END:
            depth -= 1; i += 1
        else:
            i += 1
    return items

def main():
    if len(sys.argv) < 4:
        raise SystemExit(__doc__)
    dat98, otb_in, otb_out = sys.argv[1:4]
    first = int(sys.argv[4]) if len(sys.argv) > 4 else 10478
    data = open(otb_in, "rb").read()
    if data[-1] != END:
        raise SystemExit("o otb nao termina com o fim do no raiz")
    existing = parse_items(data)
    last_server = max(s for _, _, s, _ in existing)
    last_client = max(c for _, _, _, c in existing if c)
    _, _, c98, k98 = read_dat(dat98, True)
    things = k98[0]

    # confere o mapeamento nos itens que ja existem (id do client igual no 10.98 e no 8.60)
    agree = total = 0
    bits = {}
    for kind, flags, sid, cid in existing:
        if cid and 100 <= cid < first and cid - 100 < len(things):
            g, f, _, _, _ = convert(things[cid - 100]["attrs"])
            mask = 0xFF | (1 << 13) | (1 << 14) | (1 << 15) | (1 << 16) | (1 << 17) | (1 << 18) | (1 << 23)
            total += 1
            agree += ((f & mask) == (flags & mask)) and (g == kind or kind in (0,))
            for bit in (0, 1, 2, 3, 4, 5, 6, 7, 13, 14, 15, 16, 17, 18, 23):
                bits.setdefault(bit, [0, 0])
                bits[bit][1] += 1
                bits[bit][0] += ((f >> bit) & 1) == ((flags >> bit) & 1)
    print("itens existentes comparados:", total, "| flags e grupo iguais ao otb atual:", agree, "(%d%%)" % (100 * agree // max(total, 1)))
    print("por flag:", {b: "%d%%" % (100 * v[0] // v[1]) for b, v in bits.items()})

    new_nodes, rows = bytearray(), []
    server = last_server
    client = last_client
    for item_id in range(first, c98[0] + 1):
        client += 1
        server += 1
        if 20000 < server < 20100:
            server = 20100
        group, flags, speed, light, top = convert(things[item_id - 100]["attrs"])
        props = struct.pack("<I", flags) + attr(0x10, struct.pack("<H", server)) + attr(0x11, struct.pack("<H", client))
        if speed is not None:
            props += attr(0x14, struct.pack("<H", speed))
        if light:
            props += attr(0x2A, struct.pack("<HH", *light))
        if top:
            props += attr(0x2B, bytes([top]))
        new_nodes += node(group, props)
        rows.append((server, client, item_id))

    with open(otb_out, "wb") as f:
        f.write(data[:-1]); f.write(bytes(new_nodes)); f.write(bytes([END]))
    here = os.path.dirname(os.path.abspath(__file__))
    with open(os.path.join(here, "otb-novos-itens.csv"), "w") as f:
        f.write("server_id,client_id,id_1098" + chr(10))
        for r in rows:
            f.write("%d,%d,%d" % r + chr(10))
    print("%d itens novos: server ids %d..%d, client ids %d..%d" % (len(rows), rows[0][0], rows[-1][0], rows[0][1], rows[-1][1]))

if __name__ == "__main__":
    main()
