# converter
PowerShell CLI script for convertation from MP4/MP3 to WMV/WMA

Starting in Powershell:
```powershell
C:\> .\converter.ps1 "<name input file>.mp4" -o "<name output file>.wmv" #for video files
C:\> .\converter.ps1 "<name input file>.mp3" -o "<name output file>.wma" #for audio files
```

Starting in Terminal (for Linux, macOS, FreeBAD and etc):
```bash
$ chmod +x ./converter #it execute ONE MOMENT
$ ./convert "<name input file>.mp4" -o "<name input file>.wmv" #for video files
$ ./convert "<name input file>.mp3" -o "<name input file>.wma" #for audio files
```

If PowerShell denied executing scripts:
```powershell
C:\> Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process #for your current session terminal
C:\> Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser #for current user
```
