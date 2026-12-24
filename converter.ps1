<#
.SYNOPSIS
    Bidirectional CLI wrapper around FFmpeg to convert MP3/MP4 <-> WMA/WMV.
.DESCRIPTION
    Converts .mp3 <-> .wma and .mp4 <-> .wmv using FFmpeg.
    Designed to be placed in a directory included in the system PATH.
.PARAMETER InputFile
    Path to the source .mp3, .wma, .mp4, or .wmv file.
.PARAMETER OutputFile
    Optional output file path. Defaults to the opposite format in the same directory.
.EXAMPLE
    converter video.mp4 -o video.wmv
.EXAMPLE
    converter video.wmv
.EXAMPLE
    converter audio.wma -o audio.mp3
#>
param (
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$InputFile,

    [Parameter(Mandatory = $false)]
    [Alias("o")]
    [string]$OutputFile
)

$FfmpegPath = "ffmpeg"

# 1. Проверяем наличие FFmpeg
if (-not (Get-Command $FfmpegPath -ErrorAction SilentlyContinue)) {
    Write-Error "FFmpeg not found! Please install it (e.g., 'winget install Gyan.FFmpeg') and ensure it is in your PATH."
    exit 1
}

# 2. Получаем полный путь к входному файлу
$ResolvedInput = Resolve-Path -Path $InputFile -ErrorAction SilentlyContinue
if (-not $ResolvedInput) {
    Write-Error "File '$InputFile' not found!"
    exit 1
}

$FileInfo = Get-Item -Path $ResolvedInput.Path
$Ext = $FileInfo.Extension.ToLower()

# 3. Определяем имя и расширение выходного файла
if ([string]::IsNullOrWhiteSpace($OutputFile)) {
    $TargetExt = switch ($Ext) {
        ".mp3" { ".wma" }
        ".wma" { ".mp3" }
        ".mp4" { ".wmv" }
        ".wmv" { ".mp4" }
        default { 
            Write-Error "Unsupported format: $Ext. Expected .mp3, .wma, .mp4, or .wmv"
            exit 1
        }
    }
    $OutputFile = Join-Path -Path $FileInfo.DirectoryName -ChildPath ($FileInfo.BaseName + $TargetExt)
} else {
    if (-not [System.IO.Path]::IsPathRooted($OutputFile)) {
        $OutputFile = Join-Path -Path (Get-Location).Path -ChildPath $OutputFile
    }
}

# 4. Запускаем конвертацию в нужную сторону
switch ($Ext) {
    ".mp3" {
        Write-Host "Converting audio: $($FileInfo.Name) -> $OutputFile" -ForegroundColor Cyan
        & $FfmpegPath -y -i "$($FileInfo.FullName)" -c:a wmav2 -b:a 192k "$OutputFile" -loglevel error
    }
    ".wma" {
        Write-Host "Converting audio: $($FileInfo.Name) -> $OutputFile" -ForegroundColor Cyan
        & $FfmpegPath -y -i "$($FileInfo.FullName)" -c:a libmp3lame -b:a 192k "$OutputFile" -loglevel error
    }
    ".mp4" {
        Write-Host "Converting video: $($FileInfo.Name) -> $OutputFile" -ForegroundColor Green
        & $FfmpegPath -y -i "$($FileInfo.FullName)" -c:v wmv2 -q:v 4 -c:a wmav2 -b:a 192k "$OutputFile" -loglevel error
    }
    ".wmv" {
        Write-Host "Converting video: $($FileInfo.Name) -> $OutputFile" -ForegroundColor Green
        & $FfmpegPath -y -i "$($FileInfo.FullName)" -c:v libx264 -crf 23 -c:a aac -b:a 192k "$OutputFile" -loglevel error
    }
    default {
        Write-Error "Unsupported format: $Ext"
        exit 1
    }
}

# 5. Проверяем результат
if ($LASTEXITCODE -eq 0) {
    Write-Host "Done!" -ForegroundColor Yellow
} else {
    Write-Error "Error during conversion."
}
