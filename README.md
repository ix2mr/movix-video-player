# MOVIX – Premium Local Video & Movie Player

**MOVIX Video Player** is a cinematic, high-performance local Android video player built with **Flutter**, **Dart**, **media_kit (libmpv)**, **SQLite**, and a native **Kotlin Android bridge** using **Clean Architecture**.

## Key Features
- **Cinematic Dark Identity**: Original MOVIX emblem, obsidian dark UI (`#080A0F`) with coral-crimson to warm amber accents, smooth transitions, and full **Arabic (RTL) & English (LTR)** localization.
- **8 Library Sections**:
  1. Home (Hero Continue Watching banner, Quick Access hub, Carousels)
  2. All Videos (Search, 4K/1080p+/720p quality filters, Sort by Date/Name/Duration/Size/Quality, Grid/List toggle)
  3. Folders (Grouped local storage folders with video counts & sizes)
  4. Continue Watching (Auto-saved resume progress & Watch History)
  5. Favorites & Watch Later
  6. Custom Playlists (Create, rename, delete, add/remove videos)
  7. Recently Added
  8. Settings
- **Cinema Player**:
  - Hardware Acceleration (`libmpv` / `media_kit`) for 4K/MKV/MP4/AVI/WebM/TS files
  - Double-tap ±10s seek, horizontal swipe seek, vertical swipe Brightness (left) & Volume (right)
  - Playback speed (0.25x–3.0x), Aspect Ratios (Fit, Fill, Stretch, 16:9, 4:3, 21:9 Cinema), Screen Lock, Orientation toggle, Auto-hide controls
  - **Subtitles**: Embedded & external (`SRT`, `ASS`, `SSA`, `VTT`), font size, color, background opacity, bold toggle, and sync delay (`-10s` to `+10s`)
  - **Audio & Equalizer**: Multi-audio track switcher + 5-band Equalizer with presets (Normal, Cinema, Bass Boost, Vocal, Night, Custom)
  - **Advanced**: Cinema Mode, Picture-in-Picture (PiP), Background Playback, Sleep Timer, A-B Loop Repeat, Headset Disconnect Auto-Pause, Cast/Wireless Display launcher, Local Network / LAN Stream player (`HTTP/RTSP/HLS/WebDAV`).

## Build & Test Locally
```bash
flutter pub get
flutter test
flutter build apk --release
```

The GitHub Actions workflow `.github/workflows/build-apk.yml` also builds `MOVIX-Video-Player-v1.0.0.apk` automatically on every push.
