"""Wandelt die offizielle BLS-4.0-Excel-Datei in src/data/catalog.json um.

Aufruf:  python3 tools/build-catalog.py PFAD/BLS_4_0_Daten_2025_DE.xlsx
Quelle:  https://blsdb.de/download (Max Rubner-Institut, CC BY 4.0)
Format:  [Code, Name, kcal, Protein, Fett, Kohlenhydrate] pro 100 g
"""
import json, pathlib, sys
import openpyxl

COLUMNS = {"ENERCC Energie": "kcal", "PROT625 Protein": "p", "FAT Fett": "f", "CHO Kohlenhydrate, verfügbar": "c"}
# Spuren bzw. unter der Nachweis-/Bestimmungsgrenze: praktisch 0. Alles andere Unbekannte bleibt null.
TRACE = {"TR", "<LOD", "<LOQ", "<LOD or <LOQ"}

def value(raw, digits):
    if isinstance(raw, (int, float)):
        return round(raw, digits) if digits else round(raw)
    if raw in TRACE:
        return 0
    if raw in (None, "-"):
        return None
    sys.exit(f"Unbekannter Wert in der BLS-Datei: {raw!r}")

rows = openpyxl.load_workbook(sys.argv[1], read_only=True).active.iter_rows(values_only=True)
header = next(rows)
index = {}
for prefix, key in COLUMNS.items():
    hits = [i for i, h in enumerate(header) if str(h).startswith(prefix) and "/100g]" in str(h)]
    if len(hits) != 1:
        sys.exit(f"Spalte nicht eindeutig gefunden: {prefix}")
    index[key] = hits[0]

foods = []
for r in rows:
    kcal = value(r[index["kcal"]], 0)
    if kcal is None:
        sys.exit(f"Ohne Kalorienwert: {r[1]}")
    foods.append([r[0], r[1].strip(), kcal, *(value(r[index[k]], 1) for k in ("p", "f", "c"))])

out = pathlib.Path(__file__).parent.parent / "src/data/catalog.json"
out.write_text("[\n" + ",\n".join(json.dumps(f, ensure_ascii=False, separators=(",", ":")) for f in foods) + "\n]\n", encoding="utf-8")
print(len(foods), "Lebensmittel,", out.stat().st_size // 1024, "KB")
