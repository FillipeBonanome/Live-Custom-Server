"""Copia os itens do 10.98 (do id inicial ate o ultimo) para um dat/spr 8.60 ESTENDIDO (otfi com extended: true).

Uso: python importar_itens.py <pasta 10.98> <pasta 8.60 estendido> <pasta de saida> [id inicial = 10478]
NADA do 8.60 e substituido: os itens do 10.98 (id inicial..ultimo) sao ACRESCENTADOS depois do ultimo item do 8.60.
Id novo = ultimo id do 8.60 + 1 + (id do 10.98 - id inicial). A tabela id 10.98 -> id novo vai para mapa-itens-<inicial>.csv (ao lado do script). Atributos que o 8.60 nao tem (mercado, acao padrao...) sao descartados.
"""
import os, shutil, struct, sys
from importar_outfits import U16, U32, read_dat, write_thing

MAX_ATTR = 32  # o 8.60 vai ate cloth (32)

def main():
    if len(sys.argv) < 4:
        raise SystemExit(__doc__)
    src, dst, out = sys.argv[1:4]
    first = int(sys.argv[4]) if len(sys.argv) > 4 else 10478

    otfi = os.path.join(dst, "Tibia.otfi")
    if not (os.path.exists(otfi) and "extended: true" in open(otfi).read()):
        raise SystemExit("o destino precisa ser estendido (Tibia.otfi com extended: true)")

    print("lendo os dats...")
    data86, sig86, c86, k86 = read_dat(os.path.join(dst, "Tibia.dat"), False, True)
    data98, sig98, c98, k98 = read_dat(os.path.join(src, "Tibia.dat"), True)
    last = c98[0]
    base = c86[0] + 1 - first  # id novo = id do 10.98 + base
    if first < 100 or first > last:
        raise SystemExit("id inicial invalido (10.98 vai de 100 a %d)" % last)

    print("lendo os spr...")
    spr98 = open(os.path.join(src, "Tibia.spr"), "rb").read()
    n98 = U32.unpack_from(spr98, 4)[0]
    spr86 = open(os.path.join(dst, "Tibia.spr"), "rb").read()
    n86 = U32.unpack_from(spr86, 4)[0]

    newid, blobs, items = {}, [], {}
    for item_id in range(first, last + 1):
        th = k98[0][item_id - 100]
        tex = dict(th["groups"][0][1])
        sprites = []
        for sid in tex["sprites"]:
            if sid == 0:
                sprites.append(0); continue
            if sid not in newid:
                if sid > n98:
                    raise SystemExit("item %d usa o sprite %d que nao existe" % (item_id, sid))
                off = U32.unpack_from(spr98, 8 + 4 * (sid - 1))[0]
                if off == 0:
                    newid[sid] = 0
                else:
                    blobs.append(spr98[off:off + 5 + U16.unpack_from(spr98, off + 3)[0]])
                    newid[sid] = n86 + len(blobs)
            sprites.append(newid[sid])
        tex["sprites"] = sprites
        items[item_id + base] = ([a for a in th["attrs"] if a[0] <= MAX_ATTR], tex)
    print("%d itens do 10.98 (ids %d a %d) viram os ids %d a %d; %d sprites novos (o 8.60 tem %d)" % (len(items), first, last, first + base, last + base, len(blobs), n86))

    os.makedirs(out, exist_ok=True)
    new = bytearray(U32.pack(sig86) + U16.pack(last + base) + U16.pack(c86[1]) + U16.pack(c86[2]) + U16.pack(c86[3]))
    for item_id in range(100, last + base + 1):
        if item_id in items:
            new += write_thing(*items[item_id])
        else:
            t = k86[0][item_id - 100]
            new += write_thing(t["attrs"], t["groups"][0][1])
    for things in k86[1:]:
        for t in things:
            new += write_thing(t["attrs"], t["groups"][0][1])
    open(os.path.join(out, "Tibia.dat"), "wb").write(bytes(new))

    total = n86 + len(blobs)
    table_old = spr86[8:8 + 4 * n86]
    data_start_old = 8 + 4 * n86
    shift = 4 * len(blobs)
    offsets = bytearray()
    for i in range(n86):
        off = U32.unpack_from(table_old, 4 * i)[0]
        offsets += U32.pack(off + shift if off else 0)
    cursor = len(spr86) + shift
    for b in blobs:
        offsets += U32.pack(cursor)
        cursor += len(b)
    with open(os.path.join(out, "Tibia.spr"), "wb") as f:
        f.write(spr86[:4]); f.write(U32.pack(total)); f.write(offsets)
        f.write(memoryview(spr86)[data_start_old:])
        for b in blobs:
            f.write(b)
    for name in ("Tibia.otfi", "Tibia.pic"):
        if os.path.exists(os.path.join(dst, name)):
            shutil.copy(os.path.join(dst, name), os.path.join(out, name))
    here = os.path.dirname(os.path.abspath(__file__))
    with open(os.path.join(here, "mapa-itens-%d.csv" % first), "w") as f:
        f.write("id_1098,id_novo" + chr(10))
        for item_id in range(first, last + 1):
            f.write("%d,%d" % (item_id, item_id + base) + chr(10))
    print("pronto:", out)

if __name__ == "__main__":
    main()
