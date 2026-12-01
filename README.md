# مِئذان | MITHAN

Offline-first Islamic app in Flutter: prayer times (12 methods), adhan notifications with 15 bundled voices,
Qibla compass, full Quran (Uthmani text, translation, tafsir, audio, offline download), adhkar, tasbih,
prayer tracker, Hijri calendar, Ramadan mode, Android home widget, backup/restore.

## Setup
1. Install Flutter (3.x) and Android SDK (platform 36), JDK 17.
2. `flutter pub get`
3. Android: `flutter run` on a device. iOS: open `ios/Runner.xcworkspace` on a Mac, set your team, `flutter run`.

## Test
- `flutter analyze`
- `flutter test` (prayer-time engine checked against Aladhan for Cairo, Makkah, Alexandria, London)
- On device: More > Self-check runs permission, scheduler, database, Quran, adhkar, GPS and compass checks;
  Settings > Notifications > Per-prayer > Preview fires a real alert.

## Production
- Create a keystore and add a `signingConfigs.release` in `android/app/build.gradle.kts` (currently debug-signed).
- `flutter build apk --release` or `flutter build appbundle --release`
- iOS: `flutter build ipa` (needs macOS, Apple developer account). Custom adhan sounds on iOS must be added to the
  Runner target as .caf/.aiff/.wav files (iOS limit 30s); iOS notifications currently use the default sound.
- Android reliability: allow exact alarms and disable battery optimisation (Settings has a shortcut).

## Data and credits
- Quran text: alquran.cloud (Uthmani); translation Sahih International; tafsir al-Muyassar. Never generated.
- Adhkar: HisnElMuslim data (asellam/HisnElMuslim).
- Quran audio streamed from cdn.islamic.network (Alafasy, Husary, Minshawi, Muaiqly, Hudhaify, Ayyoub, Shatri).
- Adhan voices: Wikimedia Commons (CC0 / CC BY-SA 4.0 Aaqib Azeez) and archive.org recordings (personal use,
  no license stated; see credits in the Adhan library).
- Fonts: Cairo, Amiri, Amiri Quran, Reem Kufi (SIL OFL).

## Audio assets

The 15 adhan recordings are not stored in this repo (personal-use build; several upstream uploads do not grant redistribution). Run `bash tool/fetch_audio.sh` once before building - it downloads them from their original public sources (Wikimedia Commons and archive.org) and processes them into `assets/audio/` and `android/app/src/main/res/raw/`. Sources: "Beautiful adhan" and "Adhan" (Wikimedia Commons, CC0), "The Adhan - Muslim Call to Prayer" by Aaqib Azeez (Wikimedia Commons, CC BY-SA, credit: Aaqib Azeez), and twelve recordings from public archive.org uploads (Makkah/Madinah Haram, Al-Aqsa, Ali Mulla, Esam Khan, Khoja, Surayhi, Serihi, and others, personal use). The notification `chime` and all `rem_*` reminder sounds are synthesized by `tool/make_chime.py` / `tool/make_rem_sounds.py` and are committed.

## CI build

`.github/workflows/build.yml` runs `tool/ci.sh`: fetch audio, pub get, analyze, test, `flutter build apk --release`, then uploads `mithan-v1.0.0.apk` to the GitHub release `v1.0.0`.
