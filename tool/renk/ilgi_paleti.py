#!/usr/bin/env python3
"""İlgi alanı paletinin kontrast tablosu (ADR-0038).

lib/core/tema/tayfam_ilgi_renkleri.dart'taki iki temanın çiftlerini okur ve
her renk için WCAG 2.x kontrastlarını yazar:

  * metin: dolgu üzerindeki metin/ikon (ink #1B1036 ya da beyaz), eşik 4.5
  * kart:  dolgu / temanın kart zemini (açık #FFFFFF, koyu #261A47), eşik 3
  * mor:   dolgu / mor marka yüzeyi (#5B2BE0; bilgi, eşik yok; mor yüzeyde
           iki temada koyu tonlar kullanılır)

ve iki temada en yakın renk çiftlerini (OKLab uzaklığı) listeler. Çıktı
Markdown'dır (PR ve ADR tablosu). Bir eşik tutmazsa çıkış kodu 1'dir;
asıl denetim test/core/tema/kontrast_test.dart'tadır.

Kullanım: python3 tool/renk/ilgi_paleti.py
"""

import itertools
import math
import pathlib
import re
import sys

KOK = pathlib.Path(__file__).resolve().parents[2]
DOSYA = KOK / "lib/core/tema/tayfam_ilgi_renkleri.dart"

# Panelin adları (Tayfam-Api internal/core/app/catalog/colors.go) ve
# seed'deki eşleme (Tayfam-Api 00077); yalnızca tablo için.
ADLAR = {
    "mango": ("Mango", "Mango", "automotive"),
    "orman": ("Orman yeşili", "Forest green", "nature"),
    "deniz": ("Deniz mavisi", "Sea blue", "water"),
    "nar": ("Nar", "Pomegranate", "sports"),
    "mor": ("Mor", "Purple", "games"),
    "turkuaz": ("Turkuaz", "Turquoise", "travel"),
    "fistik": ("Fıstık yeşili", "Pistachio", "environment"),
    "tarcin": ("Tarçın", "Cinnamon", "animals"),
    "bordo": ("Bordo", "Burgundy", "books"),
    "fusya": ("Fuşya", "Fuchsia", "arts"),
    "limon": ("Limon", "Lemon", "learning"),
    "mandalina": ("Mandalina", "Tangerine", "food"),
    "civit": ("Çivit", "Indigo", "faith"),
    "petrol": ("Petrol mavisi", "Petrol blue", "education"),
    "lavanta": ("Lavanta gri", "Lavender grey", "general (Genel)"),
}
KART = {"acik": "FFFFFF", "koyu": "261A47"}
MOR_YUZEY = "5B2BE0"


def rgb(h):
    return tuple(int(h[i : i + 2], 16) / 255 for i in (0, 2, 4))


def lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def parlaklik(h):
    r, g, b = map(lin, rgb(h))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def oran(a, b):
    la, lb = parlaklik(a), parlaklik(b)
    return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)


def oklab(h):
    r, g, b = map(lin, rgb(h))
    l = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b
    m = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b
    s = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b
    l, m, s = (x ** (1 / 3) for x in (l, m, s))
    return (
        0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
        1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
        0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
    )


def oku():
    metin = DOSYA.read_text(encoding="utf-8")
    palet = dict(re.findall(r"static const Color (\w+) = Color\(0xFF([0-9A-F]{6})\);", metin))
    temalar = {}
    for tema in ("acik", "koyu"):
        govde = re.search(
            rf"static const TayfamIlgiRenkleri {tema} = TayfamIlgiRenkleri\(\{{(.*?)\}}\);",
            metin,
            re.S,
        ).group(1)
        temalar[tema] = {
            k: (palet[d], palet[u])
            for k, d, u in re.findall(
                r"IlgiRengi\.(\w+): IlgiRenkCifti\(\s*dolgu: _Palet\.(\w+),\s*ustu: _Palet\.(\w+),?\s*\)",
                govde,
            )
        }
    return temalar


def main():
    temalar = oku()
    hata = False
    print(
        "| Anahtar | Ad (tr / en) | İlgi alanı (seed) | Açık dolgu | Açık metin | "
        "Açık: metin · kart | Koyu dolgu | Koyu metin | Koyu: metin · kart | Mor yüzeyde (bilgi) |"
    )
    print("|---|---|---|---|---|---|---|---|---|---|")
    for k, (tr, en, ilgi) in ADLAR.items():
        hucre = []
        for tema in ("acik", "koyu"):
            d, u = temalar[tema][k]
            m, c = oran(u, d), oran(d, KART[tema])
            hata |= m < 4.5 or c < 3
            ad = "ink" if u == "1B1036" else "beyaz"
            hucre += [f"#{d}", ad, f"{m:.2f} · {c:.2f}"]
        mor = oran(temalar["koyu"][k][0], MOR_YUZEY)
        print(f"| `{k}` | {tr} / {en} | {ilgi} | " + " | ".join(hucre) + f" | {mor:.2f} |")
    for tema in ("acik", "koyu"):
        ciftler = sorted(
            (math.dist(oklab(temalar[tema][a][0]), oklab(temalar[tema][b][0])), a, b)
            for a, b in itertools.combinations(ADLAR, 2)
        )
        yakin = ", ".join(f"{a}–{b} {d:.3f}" for d, a, b in ciftler[:4])
        print(f"\nEn yakın çiftler ({tema}, OKLab ΔE): {yakin}")
    if hata:
        print("\nEŞİK TUTMADI", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
