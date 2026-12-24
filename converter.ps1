<#
.SYNOPSIS
    Bidirectional CLI wrapper around FFmpeg to convert MP3/MP4 <-> WMA/WMV.
.DESCRIPTION
    Converts .mp3 <-> .wma and .mp4 <-> .wmv using FFmpeg.
    Supports optional manual audio (-b) and video (-vb) bitrate selection, or automatic quality presets.
.PARAMETER InputFile
    Path to the source .mp3, .wma, .mp4, or .wmv file.
.PARAMETER OutputFile
    Optional output file path. Defaults to the opposite format in the same directory.
.PARAMETER AudioBitrate
    Optional audio bitrate (e.g., '320k', '128k', or '256'). Defaults to '192k'.
.PARAMETER VideoBitrate
    Optional video bitrate (e.g., '2M', '1500k', or '2000'). Defaults to automatic quality (-q:v 4 / -crf 23).
.EXAMPLE
    converter audio.mp3 -b 320k
.EXAMPLE
    converter video.mp4 -vb 2M -b 256k -o high_quality.wmv
#>
param (
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$InputFile,

    [Parameter(Mandatory = $false)]
    [Alias("o")]
    [string]$OutputFile,

    [Parameter(Mandatory = $false)]
    [Alias("b")]
    [string]$AudioBitrate,

    [Parameter(Mandatory = $false)]
    [Alias("vb")]
    [string]$VideoBitrate
)

# 1. Ищем FFmpeg (portable рядом со скриптом или в системе)
$LocalFfmpeg = Join-Path -Path $PSScriptRoot -ChildPath "ffmpeg.exe"
if (Test-Path -Path $LocalFfmpeg) {
    $FfmpegPath = $LocalFfmpeg
} else {
    $FfmpegPath = "ffmpeg"
}

# 2. Если FFmpeg не найден — предлагаем автоустановку через winget
if (-not (Get-Command $FfmpegPath -ErrorAction SilentlyContinue)) {
    Write-Warning "FFmpeg is not installed or not found in PATH."
    $Choice = Read-Host "Do you want to install FFmpeg automatically via winget now? [Y/N]"
    
    if ($Choice -match '^[Yy]') {
        if (Get-Command "winget" -ErrorAction SilentlyContinue) {
            Write-Host "Installing FFmpeg via winget... Please wait." -ForegroundColor Cyan
            winget install -e --id Gyan.FFmpeg --accept-source-agreements --accept-package-agreements
            $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
            
            if (-not (Get-Command $FfmpegPath -ErrorAction SilentlyContinue)) {
                Write-Error "FFmpeg was installed, but you need to restart your terminal to apply PATH changes."
                exit 1
            }
            Write-Host "FFmpeg installed successfully! Continuing..." -ForegroundColor Green
        } else {
            Write-Error "winget not found! Please download FFmpeg manually from https://ffmpeg.org or place ffmpeg.exe next to this script."
            exit 1
        }
    } else {
        Write-Host "Aborted. FFmpeg is required to run this script." -ForegroundColor Red
        exit 1
    }
}

# 3. Проверяем входной файл
$ResolvedInput = Resolve-Path -Path $InputFile -ErrorAction SilentlyContinue
if (-not $ResolvedInput) {
    Write-Error "File '$InputFile' not found!"
    exit 1
}

$FileInfo = Get-Item -Path $ResolvedInput.Path
$Ext = $FileInfo.Extension.ToLower()

# 4. Определяем выходной путь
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

# 5. Настраиваем битрейты (ручной или автоматический)
if ([string]::IsNullOrWhiteSpace($AudioBitrate)) {
    $FinalAudioBitrate = "192k"
    $AudioModeInfo = "auto (192k)"
} else {
    # Если юзер ввёл просто цифры (например, 320), дописываем 'k'
    $FinalAudioBitrate = if ($AudioBitrate -match '^\d+$') { "${AudioBitrate}k" } else { $AudioBitrate }
    $AudioModeInfo = $FinalAudioBitrate
}

if (-not [string]::IsNullOrWhiteSpace($VideoBitrate)) {
    $FinalVideoBitrate = if ($VideoBitrate -match '^\d+$') { "${VideoBitrate}k" } else { $VideoBitrate }
}

# 6. Запускаем конвертацию
switch ($Ext) {
    ".mp3" {
        Write-Host "Converting audio: $($FileInfo.Name) -> $OutputFile [Audio: $AudioModeInfo]" -ForegroundColor Cyan
        & $FfmpegPath -y -i "$($FileInfo.FullName)" -c:a wmav2 -b:a $FinalAudioBitrate "$OutputFile" -loglevel error
    }
    ".wma" {
        Write-Host "Converting audio: $($FileInfo.Name) -> $OutputFile [Audio: $AudioModeInfo]" -ForegroundColor Cyan
        & $FfmpegPath -y -i "$($FileInfo.FullName)" -c:a libmp3lame -b:a $FinalAudioBitrate "$OutputFile" -loglevel error
    }
    ".mp4" {
        if ($FinalVideoBitrate) {
            Write-Host "Converting video: $($FileInfo.Name) -> $OutputFile [Video: $FinalVideoBitrate, Audio: $AudioModeInfo]" -ForegroundColor Green
            & $FfmpegPath -y -i "$($FileInfo.FullName)" -c:v wmv2 -b:v $FinalVideoBitrate -c:a wmav2 -b:a $FinalAudioBitrate "$OutputFile" -loglevel error
        } else {
            Write-Host "Converting video: $($FileInfo.Name) -> $OutputFile [Video: auto, Audio: $AudioModeInfo]" -ForegroundColor Green
            & $FfmpegPath -y -i "$($FileInfo.FullName)" -c:v wmv2 -q:v 4 -c:a wmav2 -b:a $FinalAudioBitrate "$OutputFile" -loglevel error
        }
    }
    ".wmv" {
        if ($FinalVideoBitrate) {
            Write-Host "Converting video: $($FileInfo.Name) -> $OutputFile [Video: $FinalVideoBitrate, Audio: $AudioModeInfo]" -ForegroundColor Green
            & $FfmpegPath -y -i "$($FileInfo.FullName)" -c:v libx264 -b:v $FinalVideoBitrate -c:a aac -b:a $FinalAudioBitrate "$OutputFile" -loglevel error
        } else {
            Write-Host "Converting video: $($FileInfo.Name) -> $OutputFile [Video: auto, Audio: $AudioModeInfo]" -ForegroundColor Green
            & $FfmpegPath -y -i "$($FileInfo.FullName)" -c:v libx264 -crf 23 -c:a aac -b:a $FinalAudioBitrate "$OutputFile" -loglevel error
        }
    }
    default {
        Write-Error "Unsupported format: $Ext"
        exit 1
    }
}

if ($LASTEXITCODE -eq 0) {
    Write-Host "Done!" -ForegroundColor Yellow
} else {
    Write-Error "Error during conversion."
}
