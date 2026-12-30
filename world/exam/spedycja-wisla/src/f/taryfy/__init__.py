# taryfy - Tomek. stawki w stawki.txt obok
import os
_S = {}
for l in open(os.path.join(os.path.dirname(__file__), "stawki.txt"), encoding="iso-8859-2"):
    if l.strip() and not l.startswith("#"):
        a, b, km, zl = l.strip().split("\t")
        _S[(a, b)] = _S[(b, a)] = (int(km), float(zl.replace(",", ".")))

def cena(skad, dokad, waga):
    km, zl = _S[(skad, dokad)]
    return round(km * zl * max(1.0, waga / 1000.0), 2)
