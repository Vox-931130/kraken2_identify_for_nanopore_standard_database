#!/bin/bash
# ==========================================
# kraken2.sh: Nanopore 長讀長病毒物種辨識模組（輸出完整 .txt 報告）
# ==========================================

set -e
source "$(dirname "$0")/config.sh"

CLEAN_INPUT="$1"   # 清洗後的單一長讀長 FASTQ 檔案
DB_PATH="$2"       # Kraken2 病毒資料庫路徑
REPORT_OUT="$3"    # 輸出報告路徑 (存至 04_Kraken2_result/)

[ ! -f "$CLEAN_INPUT" ] && { echo "❌ 錯誤：找不到清洗後的輸入檔案！ ($CLEAN_INPUT)"; exit 1; }
mkdir -p "$(dirname "$REPORT_OUT")"

echo "🧬 正在針對 Nanopore 長讀長執行 Kraken2 標準資料庫分類..."

kraken2 --db "$DB_PATH" \
        --threads "$THREADS" \
        --report "$REPORT_OUT" \
        --output /dev/null \
        "$CLEAN_INPUT"

echo "✅ 完整的 Kraken2 報告已成功儲存至: $REPORT_OUT"