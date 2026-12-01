#!/usr/bin/env bash
# Fetches the 15 adhan recordings from their original public sources
# (Wikimedia Commons + archive.org) and processes them into the app's
# audio assets. The recordings are NOT stored in this repo: this is a
# personal-use build and the upstream uploads do not all grant
# redistribution. Run once before `flutter build`. Idempotent.
set -euo pipefail
cd "$(dirname "$0")/.."
AUD=assets/audio
RAW=android/app/src/main/res/raw
SRC=/tmp/mithan-adhan-src
mkdir -p "$AUD" "$RAW" "$SRC"

fetch_wm() { # url, outname
  local url="$1" name="$2"
  if [ ! -s "$AUD/$name.mp3" ]; then
    curl -sSL -m 180 -o "$SRC/$name.src" "$url"
    ffmpeg -loglevel error -y -i "$SRC/$name.src" -ac 1 -b:a 80k "$AUD/$name.mp3"
  fi
}

# --- Wikimedia Commons (CC0; Aaqib Azeez is CC BY-SA, credit in README) ---
fetch_wm "https://upload.wikimedia.org/wikipedia/commons/b/b0/Beautiful_adhan.ogg" adhan_beautiful
fetch_wm "https://upload.wikimedia.org/wikipedia/commons/e/e7/Adhan.ogg" adhan_short
fetch_wm "https://upload.wikimedia.org/wikipedia/commons/7/7d/The_Adhan_-_Muslim_Call_to_Prayer_-_Aaqib_Azeez.mp3" adhan_aaqib

# --- archive.org originals (personal use; pulled from the source uploads) ---
python3 - <<'PY'
import json, urllib.request, urllib.parse, os, subprocess, sys, socket
socket.setdefaulttimeout(120)
items = {
  "AlharamAlmakki_20150129_1734": "adhan_makkah_isha",
  "MadinahAsrAdhan2913SheikhSurayhi": "adhan_madinah_surayhi",
  "MakkahAdhanAl-fajr5-9-13SheikhYunusKhoja": "adhan_makkah_fajr_khoja",
  "3913MakkahDuhurAdhanBySheikhEsamAliKhan": "adhan_makkah_esam",
  "2913MakkahMaghribAdhanSheikhKhoja": "adhan_makkah_maghrib",
  "28-1445-13-10-2023": "adhan_aqsa_qazzaz",
  "AthanAlSerihi": "adhan_serihi",
  "athan__201409": "adhan_ali_mulla",
  "ABeautifulAzanSheikhEsamKhan": "adhan_esam_beautiful",
  "Peaseathan_aljumoah": "adhan_khoja_jumoah",
  "beautiful-azan-from-iran": "adhan_iran",
  "azan-makka-kaaba": "adhan_kaaba",
}
aud, src = "assets/audio", "/tmp/mithan-adhan-src"
failed = []
for item, name in items.items():
    dst = f"{aud}/{name}.mp3"
    if os.path.exists(dst) and os.path.getsize(dst) > 0:
        continue
    try:
        m = json.load(urllib.request.urlopen(f"https://archive.org/metadata/{item}", timeout=30))
        files = [f for f in m.get("files", []) if f["name"].lower().endswith((".mp3", ".ogg", ".m4a", ".wav", ".flac"))]
        files = [f for f in files if int(f.get("size", 0) or 0) > 20000]
        mp3 = [f for f in files if f["name"].lower().endswith(".mp3")] or files
        f = sorted(mp3, key=lambda x: int(x.get("size", 0)))[0]
        url = f"https://archive.org/download/{item}/" + urllib.parse.quote(f["name"])
        s = f"{src}/{item}.src"
        urllib.request.urlretrieve(url, s)
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", s, "-t", "200",
                        "-af", "afade=t=out:st=195:d=5", "-ac", "1", "-b:a", "56k", dst], check=True)
        print("ok", name)
    except Exception as e:
        print("FAILED", item, name, e)
        failed.append(name)
if failed:
    print("WARNING: some adhan sources failed, continuing without them:", ",".join(failed))
PY

for f in "$AUD"/adhan_*.mp3; do
  b=$(basename "$f")
  [ -s "$RAW/$b" ] || cp "$f" "$RAW/$b"
done
echo "adhan assets ready: $(ls "$AUD"/adhan_*.mp3 | wc -l) files"
