#!/usr/bin/env bash

# Цвета для красивого вывода в терминал
CYAN='\033[0;36m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # Сброс цвета

show_help() {
    echo "Usage: converter <input_file> [-o <output_file>]"
    echo ""
    echo "Simple CLI wrapper around FFmpeg to convert MP3/MP4 into WMA/WMV."
    echo "  -o <file>   Optional output file path."
    echo "  -h, --help  Show this help message."
}

# Проверка флага справки до парсинга
if [[ "$1" == "-h" || "$1" == "--help" || -z "$1" ]]; then
    show_help
    exit 0
fi

# 1. Проверяем, установлен ли FFmpeg
if ! command -v ffmpeg &> /dev/null; then
    echo -e "${RED}Error: FFmpeg not found! Install it via apt, brew, or pacman.${NC}" >&2
    exit 1
fi

INPUT_FILE="$1"
shift # Сдвигаем аргументы, чтобы getopts разобрал оставшиеся флаги (например, -o)

OUTPUT_FILE=""

# Разбираем флаг -o (аналог блока param в PowerShell)
while getopts ":o:" opt; do
    case $opt in
        o) OUTPUT_FILE="$OPTARG" ;;
        \?) echo -e "${RED}Invalid option: -$OPTARG${NC}" >&2; exit 1 ;;
        :) echo -e "${RED}Option -$OPTARG requires an argument.${NC}" >&2; exit 1 ;;
    esac
done

# 2. Проверяем существование входного файла
if [[ ! -f "$INPUT_FILE" ]]; then
    echo -e "${RED}Error: File '$INPUT_FILE' not found!${NC}" >&2
    exit 1
fi

# Извлекаем имя без расширения и само расширение в нижнем регистре
BASENAME="${INPUT_FILE%.*}"
EXT="${INPUT_FILE##*.}"
EXT_LOWER="${EXT,,}"

# 3. Определяем выходной файл, если не задан через -o
if [[ -z "$OUTPUT_FILE" ]]; then
    case "$EXT_LOWER" in
        mp3) OUTPUT_FILE="${BASENAME}.wma" ;;
        mp4) OUTPUT_FILE="${BASENAME}.wmv" ;;
        *)
            echo -e "${RED}Error: Unsupported format '.$EXT_LOWER'. Expected .mp3 or .mp4${NC}" >&2
            exit 1
            ;;
    esac
fi

# 4. Запускаем конвертацию
if [[ "$EXT_LOWER" == "mp3" ]]; then
    echo -e "${CYAN}Converting audio: $(basename "$INPUT_FILE") -> $OUTPUT_FILE${NC}"
    ffmpeg -y -i "$INPUT_FILE" -c:a wmav2 -b:a 192k "$OUTPUT_FILE" -loglevel error
elif [[ "$EXT_LOWER" == "mp4" ]]; then
    echo -e "${GREEN}Converting video: $(basename "$INPUT_FILE") -> $OUTPUT_FILE${NC}"
    ffmpeg -y -i "$INPUT_FILE" -c:v wmv2 -q:v 4 -c:a wmav2 -b:a 192k "$OUTPUT_FILE" -loglevel error
else
    echo -e "${RED}Error: Unsupported format '.$EXT_LOWER'${NC}" >&2
    exit 1
fi

# 5. Проверяем код возврата ($? — аналог $LASTEXITCODE)
if [[ $? -eq 0 ]]; then
    echo -e "${YELLOW}Done!${NC}"
else
    echo -e "${RED}Error during conversion.${NC}" >&2
    exit 1
fi
