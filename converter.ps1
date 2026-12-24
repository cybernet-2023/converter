<#
.SYNOPSIS
    Bidirectional CLI wrapper around FFmpeg to convert MP3/MP4 <-> WMA/WMV.
.DESCRIPTION
    Converts .mp3 <-> .wma and .mp4 <-> .wmv using FFmpeg.
    Supports portable ffmpeg.exe next to the script, system PATH, or auto-install via winget.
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

# 1. Ищем FFmpeg: сначала рядом со скриптом (portable-режим), затем в системе
$LocalFfmpeg = Join-Path -Path $PSScriptRoot -ChildPath "ffmpeg.exe"
if (Test-Path -Path $LocalFfmpeg) {
    $FfmpegPath = $LocalFfmpeg
} else {
    $FfmpegPath = "ffmpeg"
}

# 2. Если FFmpeg не найден нигде — предлагаем автоустановку через winget
if (-not (Get-Command $FfmpegPath -ErrorAction SilentlyContinue)) {
    Write-Warning "FFmpeg is not installed or not found in PATH."
    $Choice = Read-Host "Do you want to install FFmpeg automatically via winget now? [Y/N]"
    
    if ($Choice -match '^[Yy]') {
        if (Get-Command "winget" -ErrorAction SilentlyContinue) {
            Write-Host "Installing FFmpeg via winget... Please wait." -ForegroundColor Cyan
            winget install -e --id Gyan.FFmpeg --accept-source-agreements --accept-package-agreements
            
            # Обновляем PATH в текущем окне терминала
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

# 3. Получаем полный путь к входному файлу
$ResolvedInput = Resolve-Path -Path $InputFile -ErrorAction SilentlyContinue
if (-not $ResolvedInput) {
    Write-Error "File '$InputFile' not found!"
    exit 1
}

$FileInfo = Get-Item -Path $ResolvedInput.Path
$Ext = $FileInfo.Extension.ToLower()

# 4. Определяем имя и расширение выходного файла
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

# 5. Запускаем двустороннюю конвертацию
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

# 6. Проверяем результат
if ($LASTEXITCODE -eq 0) {
    Write-Host "Done!" -ForegroundColor Yellow
} else {
    Write-Error "Error during conversion."
}