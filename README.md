# 🎬 Media Converter CLI (PowerShell & Bash)

![PowerShell](https://shields.io)
![Bash](https://shields.io)
![Dependency](https://shields.io)
![License: GPL v3](https://shields.io)

> *"Why use shady online converters when you can run it locally under your own control?"*

A lightweight, fast, cross-platform CLI wrapper around **FFmpeg** for **bidirectional** media conversion:
* **Video:** `MP4` ⇄ `WMV`
* **Audio:** `MP3` ⇄ `WMA`

Designed to be dropped into your system `PATH` so you can convert media offline from any folder in seconds.

---

## ✨ Features

* **Bidirectional:** Converts `MP4/MP3` to `WMV/WMA` and back (`WMV/WMA` to `MP4/MP3`).
* **Custom or Auto Bitrate:** Specify audio/video bitrates manually (`-b`, `-vb` / `-v`), or let the script choose optimal quality presets automatically.
* **Zero-hassle FFmpeg setup:**
  * **Portable mode:** Automatically detects `ffmpeg.exe` (or `ffmpeg`) placed in the same directory as the script — works straight from a USB drive without admin rights.
  * **Auto-install:** If FFmpeg is missing, prompts `[Y/N]` to install it automatically via `winget` (Windows) or `apt` / `brew` / `pacman` / `dnf` / `pkg` (Unix-like).
* **Smart defaults:** Omit `-o` to automatically generate the opposite format in the same directory.
* **Cross-platform:** Includes native scripts for both Windows (`converter.ps1`) and Linux / macOS / FreeBSD (`converter`).

---

## 🚀 Setup & Usage

### Windows (PowerShell)

1. Drop `converter.ps1` into any folder included in your `PATH` (e.g., `C:\Tools` or `C:\mingw64\bin`).
2. Run from any directory:
   ```powershell
   converter video.mp4 -o video.wmv            # MP4 -> WMV (auto bitrate)
   converter video.wmv                          # WMV -> MP4 (auto-named & auto bitrate)
   converter video.mp4 -vb 2M -b 256k           # Custom video & audio bitrates
   converter audio.mp3 -b 320k -o audio.wma     # MP3 -> WMA at 320 kbps
   converter audio.wma                          # WMA -> MP3 (auto 192 kbps)
   ```

#### ⚠️ Troubleshooting: If PowerShell blocks script execution
Run one of the following commands:
```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser # Permanent for current user (recommended)
Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process          # Temporary for current terminal session only
```

---

### Linux / macOS / FreeBSD (Bash)

1. Make the script executable and optionally move it to `/usr/local/bin`:
   ```bash
   chmod +x ./converter
   sudo mv ./converter /usr/local/bin/
   ```
2. Run from any directory:
   ```bash
   converter video.mp4 -o video.wmv             # MP4 -> WMV (auto bitrate)
   converter video.wmv                          # WMV -> MP4 (auto-named & auto bitrate)
   converter video.mp4 -v 2M -b 256k            # Custom video & audio bitrates
   converter audio.mp3 -b 320k -o audio.wma     # MP3 -> WMA at 320 kbps
   converter audio.wma                          # WMA -> MP3 (auto 192 kbps)
   ```

---

## ⚙️ Default Encoding Presets (Auto Mode)

When `-b` and `-vb` / `-v` flags are omitted:
* **MP4 ➔ WMV:** `wmv2` video (`-q:v 4`) + `wmav2` audio (`192k`)
* **WMV ➔ MP4:** `libx264` video (`-crf 23`) + `aac` audio (`192k`)
* **MP3 ➔ WMA:** `wmav2` audio (`192k`)
* **WMA ➔ MP3:** `libmp3lame` audio (`192k`)

---

## 📄 License

This project is licensed under the **GNU General Public License v3.0** — see the [LICENSE](LICENSE) file for details.
