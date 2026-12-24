# converter
PowerShell CLI script for conversion from MP4/MP3 to WMV/WMA

Starting in Powershell:
```powershell
.\converter.ps1 "<name input file>.mp4" -o "<name output file>.wmv" #for video files
.\converter.ps1 "<name input file>.mp3" -o "<name output file>.wma" #for audio files
```

Starting in Terminal (for Linux, macOS, FreeBSD and etc):
```bash
chmod +x ./converter #run once to make the script executable
./converter "<name input file>.mp4" -o "<name input file>.wmv" #for video files
./converter "<name input file>.mp3" -o "<name input file>.wma" #for audio files
```

If PowerShell block script executing:
```powershell
Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process #for your current session terminal
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser #for current user
```
