#!/usr/bin/env bash
# Fetches the 10 adhan recordings and 7 spoken salawat clips from their original
# public sources (archive.org) and processes them into the app's audio assets.
# Personal-use build: the recordings are NOT stored in this repo.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p assets/audio android/app/src/main/res/raw /tmp/mithan-src
python3 - <<'PY'
import json, urllib.request, urllib.parse, os, subprocess, socket
socket.setdefaulttimeout(120)
AUD, SRC = "assets/audio", "/tmp/mithan-src"
# name: (archive item, exact file or None=smallest/largest mp3, start, duration or None, pick)
ADHAN = {
  "adhan_alafasy": "AthanAlafasyHighQuality",
  "adhan_qatami": "AthanQatami",
  "adhan_ali_mulla": "athan__201409",
  "adhan_makkah_isha": "AlharamAlmakki_20150129_1734",
  "adhan_madinah_surayhi": "MadinahAsrAdhan2913SheikhSurayhi",
  "adhan_makkah_fajr_khoja": "MakkahAdhanAl-fajr5-9-13SheikhYunusKhoja",
  "adhan_makkah_maghrib": "2913MakkahMaghribAdhanSheikhKhoja",
  "adhan_makkah_esam": "3913MakkahDuhurAdhanBySheikhEsamAliKhan",
  "adhan_serihi": "AthanAlSerihi",
  "adhan_kaaba": "azan-makka-kaaba",
}
# spoken salawat, cut at the verified phrase boundaries (checked by speech-to-text)
SAL = {
  "rem_mishari": ("zakrny_20190306", None, 0, 6.8),
  "rem_naqshbandi": ("20251209_20251209_2027", None, 0, 9.7),
  "rem_bisha": ("20251213_20251213_2129", None, 0, 5.9),
  "rem_soft": ("y-2-mate-mp-3cut.net-28", None, 0, 5.9),
  "rem_dhakirin": ("mp-3cut.net_202512", None, 0, 5.3),
  "rem_nabina": ("a12_20260820", "a1.mp3", 7.6, 2.6),
  "rem_sayyidina": ("20251209_20251209_2018", None, 0, 10.0),
}
def pick(item, exact, smallest):
    m = json.load(urllib.request.urlopen(f"https://archive.org/metadata/{item}", timeout=30))
    fs = [f for f in m["files"] if f["name"].lower().endswith(".mp3") and int(f.get("size", 0) or 0) > 20000]
    if exact: fs = [f for f in fs if f["name"] == exact]
    f = sorted(fs, key=lambda x: int(x["size"]))[0 if smallest else -1]
    s = f"{SRC}/{item}.src"
    urllib.request.urlretrieve(f"https://archive.org/download/{item}/" + urllib.parse.quote(f["name"]), s)
    return s
failed = []
def enc(src, dst, ss, t):
    cmd = ["ffmpeg", "-loglevel", "error", "-y"]
    if ss: cmd += ["-ss", str(ss)]
    cmd += ["-i", src]
    af = "loudnorm=I=-16:TP=-1.5:LRA=11"
    if t:
        cmd += ["-t", str(t)]; af += f",afade=t=out:st={max(t-0.25,0)}:d=0.25"
    else:
        cmd += ["-t", "340"]
    subprocess.run(cmd + ["-af", af, "-ac", "1", "-ar", "44100", "-b:a", "64k", dst], check=True)
for name, item in ADHAN.items():
    dst = f"{AUD}/{name}.mp3"
    if os.path.getsize(dst) > 0 if os.path.exists(dst) else False: continue
    try:
        enc(pick(item, None, True), dst, 0, None); print("ok", name)
    except Exception as e:
        print("FAILED", name, e); failed.append(name)
for name, (item, exact, ss, t) in SAL.items():
    dst = f"{AUD}/{name}.mp3"
    if os.path.exists(dst) and os.path.getsize(dst) > 0: continue
    try:
        enc(pick(item, exact, False), dst, ss, t); print("ok", name)
    except Exception as e:
        print("FAILED", name, e); failed.append(name)
# Regular (non-Fajr) Alafasy: the recording is a Fajr adhan. Cut out the two
# "as-salatu khayrun minan-nawm" phrases (202.0 s to 237.0 s, inside the silences
# on both sides, verified by speech-to-text) so it is correct for the other prayers.
reg = f"{AUD}/adhan_alafasy_reg.mp3"
if not (os.path.exists(reg) and os.path.getsize(reg) > 0):
    try:
        src = f"{SRC}/AthanAlafasyHighQuality.src"
        if not os.path.exists(src): src = pick("AthanAlafasyHighQuality", None, True)
        fc = "[0:a]atrim=0:202,asetpts=PTS-STARTPTS[a];[0:a]atrim=237,asetpts=PTS-STARTPTS[b];[a][b]concat=n=2:v=0:a=1,loudnorm=I=-16:TP=-1.5:LRA=11[o]"
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", src, "-filter_complex", fc, "-map", "[o]",
                        "-t", "340", "-ac", "1", "-ar", "44100", "-b:a", "64k", reg], check=True)
        print("ok adhan_alafasy_reg")
    except Exception as e:
        print("FAILED adhan_alafasy_reg", e); failed.append("adhan_alafasy_reg")
if failed:
    print("FAILED SOURCES:", ",".join(failed)); raise SystemExit(7)
PY
echo "audio ready: $(ls assets/audio/adhan_*.mp3 | wc -l) adhan, $(ls assets/audio/rem_*.mp3 | wc -l) salawat"
