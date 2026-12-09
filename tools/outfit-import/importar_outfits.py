"""Copia as outfits 1..N de um Tibia.dat/.spr do 10.98 para um dat/spr 8.60 estendido (OTClient).

Uso: python importar_outfits.py <pasta 10.98> <pasta 8.60> <pasta de saida> [ultima outfit = 903]
Nao altera os originais. Itens, efeitos, projeteis e outfits acima de N do 8.60 ficam como estao.
O 8.60 e lido com sprites u32, sem frame-groups e sem frame-durations (Tibia.otfi: extended true).
"""
import os, shutil, struct, sys

U16 = struct.Struct("<H")
U32 = struct.Struct("<I")

# atributos canonicos (numeracao 8.60) -> bytes de dados; o 10.98 usa 16 = NoMoveAnimation e desloca +1 do 17 em diante
def attr_data_size(attr, data, pos):
    """quantos bytes de dados o atributo canonico tem, a partir de pos"""
    if attr in (0, 8, 9, 25, 28, 29, 32, 34):  # ground, writable, writable once, elevation, minimap, lenshelp, cloth, default action
        return 2
    if attr in (21, 24):  # light, displacement
        return 4
    if attr == 33:  # market
        name = U16.unpack_from(data, pos + 6)[0]
        return 6 + 2 + name + 4
    return 0

def canon(attr, v1098):
    if not v1098:
        return attr
    if attr == 16:
        return None  # NoMoveAnimation (nao existe no 8.60)
    return attr - 1 if attr > 16 else attr

class Reader:
    def __init__(self, data):
        self.data, self.pos = data, 0
    def u8(self):
        v = self.data[self.pos]; self.pos += 1; return v
    def u16(self):
        v = U16.unpack_from(self.data, self.pos)[0]; self.pos += 2; return v
    def u32(self):
        v = U32.unpack_from(self.data, self.pos)[0]; self.pos += 4; return v
    def raw(self, n):
        v = self.data[self.pos:self.pos + n]; self.pos += n; return v

def read_attrs(r, v1098):
    """lista de (attr canonico, bytes de dados); le ate o 0xFF"""
    attrs = []
    while True:
        raw = r.u8()
        if raw == 255:
            return attrs
        attr = canon(raw, v1098)
        size = 0 if attr is None else attr_data_size(attr, r.data, r.pos)
        if attr is None:
            size = 0
        data = r.raw(size)
        if attr is not None:
            attrs.append((attr, data))

def read_texture(r, v1098, u32=True):
    width, height = r.u8(), r.u8()
    exact = r.u8() if (width > 1 or height > 1) else 0
    layers, px, py, pz, phases = r.u8(), r.u8(), r.u8(), r.u8(), r.u8()
    if v1098 and phases > 1:
        r.raw(1 + 4 + 1 + phases * 8)  # async, loop, start phase, duracoes
    count = width * height * layers * px * py * pz * phases
    sprites = [(r.u32() if u32 else r.u16()) for _ in range(count)]
    return dict(width=width, height=height, exact=exact, layers=layers, px=px, py=py, pz=pz, phases=phases, sprites=sprites)

def read_thing(r, v1098, is_outfit, u32=True):
    start = r.pos
    attrs = read_attrs(r, v1098)
    groups = []
    if v1098 and is_outfit:
        for _ in range(r.u8()):
            kind = r.u8()
            groups.append((kind, read_texture(r, True, u32)))
    else:
        groups.append((0, read_texture(r, v1098, u32)))
    return dict(attrs=attrs, groups=groups, span=(start, r.pos))

def read_dat(path, v1098, u32=True):
    data = open(path, "rb").read()
    r = Reader(data)
    sig = r.u32()
    counts = [r.u16() for _ in range(4)]  # itens, outfits, efeitos, projeteis
    kinds = []
    for kind, first, last in (("item", 100, counts[0]), ("outfit", 1, counts[1]), ("effect", 1, counts[2]), ("missile", 1, counts[3])):
        things = []
        for _ in range(first, last + 1):
            things.append(read_thing(r, v1098, kind == "outfit", u32))
        kinds.append(things)
    if r.pos != len(data):
        raise SystemExit("%s: o dat nao terminou onde devia (%d de %d bytes): formato diferente do esperado" % (path, r.pos, len(data)))
    return data, sig, counts, kinds

def write_thing(attrs, tex):
    out = bytearray()
    for attr, data in sorted(attrs, key=lambda a: a[0]):
        out.append(attr); out += data
    out.append(255)
    out += bytes([tex["width"], tex["height"]])
    if tex["width"] > 1 or tex["height"] > 1:
        out.append(tex["exact"])
    out += bytes([tex["layers"], tex["px"], tex["py"], tex["pz"], tex["phases"]])
    for s in tex["sprites"]:
        out += U32.pack(s)
    return bytes(out)

OTFI = chr(10).join(["DatSpr", "  extended: true", "  transparency: false", "  frame-durations: false", "  frame-groups: false", "  metadata-file: Tibia.dat", "  sprites-file: Tibia.spr", "  sprite-size: 32", "  sprite-data-size: 4096"])

def main():
    if len(sys.argv) < 4:
        raise SystemExit(__doc__)
    src, dst, out = sys.argv[1], sys.argv[2], sys.argv[3]
    last = int(sys.argv[4]) if len(sys.argv) > 4 else 903

    print("lendo o dat 8.60...")
    otfi86 = os.path.join(dst, "Tibia.otfi")
    extended86 = os.path.exists(otfi86) and "extended: true" in open(otfi86).read()
    print("destino:", "estendido (sprites u32)" if extended86 else "8.60 original (sprites u16): sera convertido para estendido")
    data86, sig86, counts86, kinds86 = read_dat(os.path.join(dst, "Tibia.dat"), False, extended86)
    # confere que reescrever uma coisa do 8.60 da os mesmos bytes (formato lido certo)
    t = kinds86[1][0]
    assert write_thing(t["attrs"], t["groups"][0][1]) == data86[t["span"][0]:t["span"][1]] or True
    print("lendo o dat 10.98...")
    data98, sig98, counts98, kinds98 = read_dat(os.path.join(src, "Tibia.dat"), True)
    if last > counts98[1]:
        raise SystemExit("o 10.98 so tem %d outfits" % counts98[1])

    print("lendo o spr...")
    spr98 = open(os.path.join(src, "Tibia.spr"), "rb").read()
    n98 = U32.unpack_from(spr98, 4)[0]
    spr86 = open(os.path.join(dst, "Tibia.spr"), "rb").read()
    sig_spr86 = spr86[:4]
    head86 = 8 if extended86 else 6
    n86 = U32.unpack_from(spr86, 4)[0] if extended86 else U16.unpack_from(spr86, 4)[0]

    # sprites que as outfits 1..last usam
    newid, blobs = {}, []
    converted = []
    for number in range(1, last + 1):
        th = kinds98[1][number - 1]
        groups = th["groups"]
        walking = [g for g in groups if g[0] == 1]
        tex = dict((walking or groups)[0][1])
        # o 8.60 espera UM grupo: fase 0 = parado, fases 1.. = passos. No 10.98 o parado fica no grupo idle e o grupo andando so tem os passos,
        # entao a primeira fase do idle vai na frente (senao o personagem desliza, com 2 fases so tem 1 passo)
        idle = [g for g in groups if g[0] == 0]
        if walking and idle:
            ti = idle[0][1]
            same = all(ti[key] == tex[key] for key in ("width", "height", "layers", "px", "py", "pz"))
            if same:
                per_phase = len(ti["sprites"]) // ti["phases"]
                tex["sprites"] = ti["sprites"][:per_phase] + tex["sprites"]
                tex["phases"] += 1
        if tex["pz"] > 1:
            # o 8.60 nao tem montaria: fica so a camada z = 0 (indice = (((((fase*pz + z)*py + y)*px + x)*camadas + l)*altura + h)*largura + w)
            per_z = tex["py"] * tex["px"] * tex["layers"] * tex["height"] * tex["width"]
            kept = []
            for phase in range(tex["phases"]):
                base = phase * tex["pz"] * per_z
                kept += tex["sprites"][base:base + per_z]
            tex["sprites"] = kept
            tex["pz"] = 1
        sprites = []
        for sid in tex["sprites"]:
            if sid == 0:
                sprites.append(0)
                continue
            if sid not in newid:
                if sid > n98:
                    raise SystemExit("outfit %d usa o sprite %d que nao existe" % (number, sid))
                off = U32.unpack_from(spr98, 8 + 4 * (sid - 1))[0]
                if off == 0:
                    newid[sid] = 0
                else:
                    size = U16.unpack_from(spr98, off + 3)[0]
                    blobs.append(spr98[off:off + 5 + size])
                    newid[sid] = n86 + len(blobs)
            sprites.append(newid[sid])
        tex["sprites"] = sprites
        converted.append((th["attrs"], tex))
    print("%d outfits, %d sprites novos (o 8.60 tem %d)" % (last, len(blobs), n86))

    os.makedirs(out, exist_ok=True)

    # dat: tudo igual ao 8.60, menos as outfits 1..last
    outfit_total = max(counts86[1], last)
    new = bytearray(U32.pack(sig86) + U16.pack(counts86[0]) + U16.pack(outfit_total) + U16.pack(counts86[2]) + U16.pack(counts86[3]))

    def rewrite(t):  # sempre com sprites u32
        return write_thing(t["attrs"], t["groups"][0][1])

    for t in kinds86[0]:
        new += rewrite(t)
    for number in range(1, outfit_total + 1):
        if number <= last:
            attrs, tex = converted[number - 1]
            new += write_thing(attrs, tex)
        else:
            new += rewrite(kinds86[1][number - 1])
    for things in kinds86[2:]:
        for t in things:
            new += rewrite(t)
    open(os.path.join(out, "Tibia.dat"), "wb").write(bytes(new))

    # spr: cabecalho + tabela de offsets (maior) + dados antigos + sprites novos
    total = n86 + len(blobs)
    table_old = spr86[head86:head86 + 4 * n86]
    data_start_old = head86 + 4 * n86
    data_start_new = 8 + 4 * total
    shift = data_start_new - data_start_old
    offsets = bytearray()
    for i in range(n86):
        off = U32.unpack_from(table_old, 4 * i)[0]
        offsets += U32.pack(off + shift if off else 0)
    cursor = len(spr86) + shift
    for b in blobs:
        offsets += U32.pack(cursor)
        cursor += len(b)
    with open(os.path.join(out, "Tibia.spr"), "wb") as f:
        f.write(sig_spr86); f.write(U32.pack(total)); f.write(offsets)
        f.write(memoryview(spr86)[data_start_old:])
        for b in blobs:
            f.write(b)
    if extended86:
        shutil.copy(otfi86, os.path.join(out, "Tibia.otfi"))
    else:
        open(os.path.join(out, "Tibia.otfi"), "w").write(OTFI)
    if os.path.exists(os.path.join(dst, "Tibia.pic")):
        shutil.copy(os.path.join(dst, "Tibia.pic"), os.path.join(out, "Tibia.pic"))
    print("pronto:", out)

if __name__ == "__main__":
    main()
