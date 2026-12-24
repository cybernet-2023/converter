#!/usr/bin/env bash

CYAN='\033[0;36m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

show_help() {
    echo "Usage: converter <input_file> [-o <output_file>] [-b <audio_bitrate>] [-v <video_bitrate>]"
    echo ""
    echo "Bidirectional CLI wrapper around FFmpeg to convert MP3/MP4 <-> WMA/WMV."
    echo "  -o <file>     Optional output file path."
    echo "  -b <bitrate>  Optional audio bitrate (e.g., 320k, 128k, or 256). Defaults to auto (192k)."
    echo "  -v <bitrate>  Optional video bitrate (e.g., 2M, 1500k). Defaults to auto quality."
    echo "  -h, --help    Show this help message."
}

if [[ "$1" == "-h" || "$1" == "--help" || -z "$1" ]]; then
    show_help
    exit 0
fi

# 1. Ищем FFmpeg
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [[ -x "$SCRIPT_DIR/ffmpeg" ]]; then
    FFMPEG_BIN="$SCRIPT_DIR/ffmpeg"
elif command -v ffmpeg &> /dev/null; then
    FFMPEG_BIN="ffmpeg"
else
    echo -e "${YELLOW}Warning: FFmpeg is not installed or not found in PATH.${NC}"
    read -r -p "Do you want to install FFmpeg automatically now? [Y/N]: " choice
    
    if [[ "$choice" =~ ^[Yy]$ ]]; then
        echo -e "${CYAN}Detecting package manager and installing FFmpeg...${NC}"
        if command -v apt-get &> /dev/null; then
            sudo apt-get update && sudo apt-get install -y ffmpeg
        elif command -v brew &> /dev/null; then
            brew install ffmpeg
        elif command -v pacman &> /dev/null; then
            sudo pacman -S --noconfirm ffmpeg
        elif command -v dnf &> /dev/null; then
            sudo dnf install -y ffmpeg
        elif command -v pkg &> /dev/null; then
            sudo pkg install -y ffmpeg
        else
            echo -e "${RED}Error: Supported package manager not found! Install FFmpeg manually or place 'ffmpeg' next to this script.${NC}" >&2
            exit 1
        fi

        if command -v ffmpeg &> /dev/null; then
            FFMPEG_BIN="ffmpeg"
            echo -e "${GREEN}FFmpeg installed successfully! Continuing...${NC}"
        else
            echo -e "${RED}Error: FFmpeg installation failed.${NC}" >&2
            exit 1
        fi
    else
        echo -e "${RED}Aborted. FFmpeg is required to run this script.${NC}" >&2
        exit 1
    fi
fi

INPUT_FILE="$1"
shift

OUTPUT_FILE=""
AUDIO_BITRATE=""
VIDEO_BITRATE=""

# Разбираем флаги -o, -b, -v
while getopts ":o:b:v:" opt; do
    case $opt in
        o) OUTPUT_FILE="$OPTARG" ;;
        b) AUDIO_BITRATE="$OPTARG" ;;
        v) VIDEO_BITRATE="$OPTARG" ;;
        \?) echo -e "${RED}Invalid option: -$OPTARG${NC}" >&2; exit 1 ;;
        :) echo -e "${RED}Option -$OPTARG requires an argument.${NC}" >&2; exit 1 ;;
    esac
done

if [[ ! -f "$INPUT_FILE" ]]; then
    echo -e "${RED}Error: File '$INPUT_FILE' not found!${NC}" >&2
    exit 1
fi

BASENAME="${INPUT_FILE%.*}"
EXT="${INPUT_FILE##*.}"
EXT_LOWER=$(echo "$EXT" | tr '[:upper:]' '[:lower:]')

if [[ -z "$OUTPUT_FILE" ]]; then
    case "$EXT_LOWER" in
        mp3) OUTPUT_FILE="${BASENAME}.wma" ;;
        wma) OUTPUT_FILE="${BASENAME}.mp3" ;;
        mp4) OUTPUT_FILE="${BASENAME}.wmv" ;;
        wmv) OUTPUT_FILE="${BASENAME}.mp4" ;;
        *)
            echo -e "${RED}Error: Unsupported format '.$EXT_LOWER'. Expected .mp3, .wma, .mp4, or .wmv${NC}" >&2
            exit 1
            ;;
    esac
fi

# Настраиваем битрейты
if [[ -z "$AUDIO_BITRATE" ]]; then
    FINAL_AUDIO_BITRATE="192k"
    AUDIO_INFO="auto (192k)"
else
    [[ "$AUDIO_BITRATE" =~ ^[0-9]+$ ]] && FINAL_AUDIO_BITRATE="${AUDIO_BITRATE}k" || FINAL_AUDIO_BITRATE="$AUDIO_BITRATE"
    AUDIO_INFO="$FINAL_AUDIO_BITRATE"
fi

if [[ -n "$VIDEO_BITRATE" ]]; then
    [[ "$VIDEO_BITRATE" =~ ^[0-9]+$ ]] && FINAL_VIDEO_BITRATE="${VIDEO_BITRATE}k" || FINAL_VIDEO_BITRATE="$VIDEO_BITRATE"
fi

# Запускаем конвертацию
case "$EXT_LOWER" in
    mp3)
        echo -e "${CYAN}Converting audio: $(basename "$INPUT_FILE") -> $OUTPUT_FILE [Audio: $AUDIO_INFO]${NC}"
        "$FFMPEG_BIN" -y -i "$INPUT_FILE" -c:a wmav2 -b:a "$FINAL_AUDIO_BITRATE" "$OUTPUT_FILE" -loglevel error
        ;;
    wma)
        echo -e "${CYAN}Converting audio: $(basename "$INPUT_FILE") -> $OUTPUT_FILE [Audio: $AUDIO_INFO]${NC}"
        "$FFMPEG_BIN" -y -i "$INPUT_FILE" -c:a libmp3lame -b:a "$FINAL_AUDIO_BITRATE" "$OUTPUT_FILE" -loglevel error
        ;;
    mp4)
        if [[ -n "$FINAL_VIDEO_BITRATE" ]]; then
            echo -e "${GREEN}Converting video: $(basename "$INPUT_FILE") -> $OUTPUT_FILE [Video: $FINAL_VIDEO_BITRATE, Audio: $AUDIO_INFO]${NC}"
            "$FFMPEG_BIN" -y -i "$INPUT_FILE" -c:v wmv2 -b:v "$FINAL_VIDEO_BITRATE" -c:a wmav2 -b:a "$FINAL_AUDIO_BITRATE" "$OUTPUT_FILE" -loglevel error
        else
            echo -e "${GREEN}Converting video: $(basename "$INPUT_FILE") -> $OUTPUT_FILE [Video: auto, Audio: $AUDIO_INFO]${NC}"
            "$FFMPEG_BIN" -y -i "$INPUT_FILE" -c:v wmv2 -q:v 4 -c:a wmav2 -b:a "$FINAL_AUDIO_BITRATE" "$OUTPUT_FILE" -loglevel error
        fi
        ;;
    wmv)
        if [[ -n "$FINAL_VIDEO_BITRATE" ]]; then
            echo -e "${GREEN}Converting video: $(basename "$INPUT_FILE") -> $OUTPUT_FILE [Video: $FINAL_VIDEO_BITRATE, Audio: $AUDIO_INFO]${NC}"
            "$FFMPEG_BIN" -y -i "$INPUT_FILE" -c:v libx264 -b:v "$FINAL_VIDEO_BITRATE" -c:a aac -b:a "$FINAL_AUDIO_BITRATE" "$OUTPUT_FILE" -loglevel error
        else
            echo -e "${GREEN}Converting video: $(basename "$INPUT_FILE") -> $OUTPUT_FILE [Video: auto, Audio: $AUDIO_INFO]${NC}"
            "$FFMPEG_BIN" -y -i "$INPUT_FILE" -c:v libx264 -crf 23 -c:a aac -b:a "$FINAL_AUDIO_BITRATE" "$OUTPUT_FILE" -loglevel error
        fi
        ;;
    *)
        echo -e "${RED}Error: Unsupported format '.$EXT_LOWER'${NC}" >&2
        exit 1
        ;;
esac

if [[ $? -eq 0 ]]; then
    echo -e "${YELLOW}Done!${NC}"
else
    echo -e "${RED}Error during conversion.${NC}" >&2
    exit 1
fi
