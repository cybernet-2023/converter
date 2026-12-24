#!/usr/bin/env bash

# Цвета для терминала
CYAN='\033[0;36m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

show_help() {
    echo "Usage: converter <input_file> [-o <output_file>]"
    echo ""
    echo "Bidirectional CLI wrapper around FFmpeg to convert MP3/MP4 <-> WMA/WMV."
    echo "  -o <file>   Optional output file path."
    echo "  -h, --help  Show this help message."
}

if [[ "$1" == "-h" || "$1" == "--help" || -z "$1" ]]; then
    show_help
    exit 0
fi

# 1. Проверяем наличие FFmpeg
if ! command -v ffmpeg &> /dev/null; then
    echo -e "${RED}Error: FFmpeg not found! Install it via apt, brew, or pkg.${NC}" >&2
    exit 1
fi

INPUT_FILE="$1"
shift

OUTPUT_FILE=""

# Разбираем флаг -o
while getopts ":o:" opt; do
    case $opt in
        o) OUTPUT_FILE="$OPTARG" ;;
        \?) echo -e "${RED}Invalid option: -$OPTARG${NC}" >&2; exit 1 ;;
        :) echo -e "${RED}Option -$OPTARG requires an argument.${NC}" >&2; exit 1 ;;
    esac
done

# 2. Проверяем входной файл
if [[ ! -f "$INPUT_FILE" ]]; then
    echo -e "${RED}Error: File '$INPUT_FILE' not found!${NC}" >&2
    exit 1
fi

BASENAME="${INPUT_FILE%.*}"
EXT="${INPUT_FILE##*.}"
# Переводим в нижний регистр способом, который работает и в Linux, и в macOS/FreeBSD
EXT_LOWER=$(echo "$EXT" | tr '[:upper:]' '[:lower:]')

# 3. Определяем выходной файл, если -o не указан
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

# 4. Запускаем двустороннюю конвертацию
case "$EXT_LOWER" in
    mp3)
        echo -e "${CYAN}Converting audio: $(basename "$INPUT_FILE") -> $OUTPUT_FILE${NC}"
        ffmpeg -y -i "$INPUT_FILE" -c:a wmav2 -b:a 192k "$OUTPUT_FILE" -loglevel error
        ;;
    wma)
        echo -e "${CYAN}Converting audio: $(basename "$INPUT_FILE") -> $OUTPUT_FILE${NC}"
        ffmpeg -y -i "$INPUT_FILE" -c:a libmp3lame -b:a 192k "$OUTPUT_FILE" -loglevel error
        ;;
    mp4)
        echo -e "${GREEN}Converting video: $(basename "$INPUT_FILE") -> $OUTPUT_FILE${NC}"
        ffmpeg -y -i "$INPUT_FILE" -c:v wmv2 -q:v 4 -c:a wmav2 -b:a 192k "$OUTPUT_FILE" -loglevel error
        ;;
    wmv)
        echo -e "${GREEN}Converting video: $(basename "$INPUT_FILE") -> $OUTPUT_FILE${NC}"
        ffmpeg -y -i "$INPUT_FILE" -c:v libx264 -crf 23 -c:a aac -b:a 192k "$OUTPUT_FILE" -loglevel error
        ;;
    *)
        echo -e "${RED}Error: Unsupported format '.$EXT_LOWER'${NC}" >&2
        exit 1
        ;;
esac

# 5. Проверяем результат
if [[ $? -eq 0 ]]; then
    echo -e "${YELLOW}Done!${NC}"
else
    echo -e "${RED}Error during conversion.${NC}" >&2
    exit 1
fi
