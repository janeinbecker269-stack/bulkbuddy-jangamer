"""Schreibt verkleinerte Bildschirmfotos aus dem Testergebnis als Text ins Protokoll.

So lassen sie sich auch dort ansehen, wo der Download von Build-Dateien gesperrt ist.
"""
import base64, json, pathlib, subprocess, sys, tempfile

# Jedes Mal ein neuer Ordner, denn ein Lauf kann mehrere Testergebnisse haben.
out = pathlib.Path(tempfile.mkdtemp())
subprocess.run(["xcrun", "xcresulttool", "export", "attachments", "--path", sys.argv[1], "--output-path", str(out)], check=True, stdout=subprocess.DEVNULL)
seen = set()
for test in json.loads((out / "manifest.json").read_text()):
    for a in test["attachments"]:
        name = a["suggestedHumanReadableName"].split("_")[0]
        file = out / a["exportedFileName"]
        if file.suffix.lower() != ".png" or (name in seen and name != "fehler"):
            continue
        seen.add(name)
        jpg = file.with_suffix(".jpg")
        subprocess.run(["sips", "-Z", "1100", "-s", "format", "jpeg", "-s", "formatOptions", "60", str(file), "--out", str(jpg)], check=True, stdout=subprocess.DEVNULL)
        data = base64.b64encode(jpg.read_bytes()).decode()
        key = f"{name}-{len(seen)}-{jpg.stem[:6]}"
        for i in range(0, len(data), 4000):
            print(f"SHOT {key} {data[i:i + 4000]}")
