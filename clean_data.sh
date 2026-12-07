#!/bin/bash
# ==========================================
# clean_data.sh: Nanopore 長讀長品質與長度過濾模組 (chopper)
# ==========================================

set -e
source "$(dirname "$0")/config.sh"

RAW_FASTQ="$1"
CLEAN_OUT_DIR="$2"
STATS_OUT_PATH="$3"   # 選填：若傳入則輸出清洗前後摘要紀錄檔 (.txt)

[ ! -f "$RAW_FASTQ" ] && { echo "❌ 錯誤：找不到原始輸入檔案！ ($RAW_FASTQ)"; exit 1; }

mkdir -p "$CLEAN_OUT_DIR"

# 萃取乾淨的基底檔名 (支援 .fastq / .fastq.gz / .fq / .fq.gz)
BASE_NAME=$(basename "$RAW_FASTQ")
BASE_NAME="${BASE_NAME%.fastq.gz}"
BASE_NAME="${BASE_NAME%.fq.gz}"
BASE_NAME="${BASE_NAME%.fastq}"
BASE_NAME="${BASE_NAME%.fq}"

CLEANED_OUT="$CLEAN_OUT_DIR/${BASE_NAME}_cleaned.fastq"

echo "🧹 正在使用 chopper 清洗 Nanopore 長讀長: $BASE_NAME"
echo "   參數設定 -> MIN_QUAL: ${MIN_QUAL} | MIN_LEN: ${MIN_LEN} bp | MAX_LEN: ${MAX_LEN} | HEAD: ${HEAD_CROP} | TAIL: ${TAIL_CROP}"

# 組合 chopper 參數
CHOPPER_ARGS=(
    "--quality" "$MIN_QUAL"
    "--minlength" "$MIN_LEN"
    "--threads" "$THREADS"
)

if [ -n "$MAX_LEN" ] && [ "$MAX_LEN" -gt 0 ] 2>/dev/null; then
    CHOPPER_ARGS+=("--maxlength" "$MAX_LEN")
fi

if [ -n "$HEAD_CROP" ] && [ "$HEAD_CROP" -gt 0 ] 2>/dev/null; then
    CHOPPER_ARGS+=("--headcrop" "$HEAD_CROP")
fi

if [ -n "$TAIL_CROP" ] && [ "$TAIL_CROP" -gt 0 ] 2>/dev/null; then
    CHOPPER_ARGS+=("--tailcrop" "$TAIL_CROP")
fi

# 執行過濾（chopper 預設從 stdin 讀取、輸出至 stdout；支援 gzip 壓縮輸入）
if [[ "$RAW_FASTQ" == *.gz ]]; then
    gzip -dc "$RAW_FASTQ" | chopper "${CHOPPER_ARGS[@]}" > "$CLEANED_OUT"
else
    chopper "${CHOPPER_ARGS[@]}" < "$RAW_FASTQ" > "$CLEANED_OUT"
fi

# 統計清洗後 Read 數與鹼基總量
CLEAN_READS=$(awk 'NR%4==1' "$CLEANED_OUT" | wc -l)
CLEAN_BASES=$(awk 'NR%4==2 {sum+=length($0)} END {print sum+0}' "$CLEANED_OUT")

echo "✅ 長讀長清洗完成: $CLEANED_OUT (保留 Reads: $CLEAN_READS, 總鹼基: $CLEAN_BASES bp)"

# 若有指定第三個參數，寫入簡單摘要紀錄檔
if [ -n "$STATS_OUT_PATH" ]; then
    mkdir -p "$(dirname "$STATS_OUT_PATH")"
    cat << EOF > "$STATS_OUT_PATH"
Sample: $BASE_NAME
Input_File: $RAW_FASTQ
Output_File: $CLEANED_OUT
MIN_QUAL: $MIN_QUAL
MIN_LEN: $MIN_LEN
MAX_LEN: $MAX_LEN
HEAD_CROP: $HEAD_CROP
TAIL_CROP: $TAIL_CROP
Retained_Reads: $CLEAN_READS
Retained_Bases: $CLEAN_BASES
EOF
fi