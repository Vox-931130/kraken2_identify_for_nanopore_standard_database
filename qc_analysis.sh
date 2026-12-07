#!/bin/bash
# ==========================================
# qc_analysis.sh: Nanopore 長讀長品管統計模組 (NanoPlot)
# ==========================================

set -e
source "$(dirname "$0")/config.sh"

FASTQ_IN="$1"
QC_OUT="$2"

[ ! -f "$FASTQ_IN" ] && { echo "❌ 錯誤：找不到輸入檔案！ ($FASTQ_IN)"; exit 1; }
mkdir -p "$QC_OUT"

BASE_NAME=$(basename "$FASTQ_IN")
BASE_NAME="${BASE_NAME%.fastq.gz}"
BASE_NAME="${BASE_NAME%.fq.gz}"
BASE_NAME="${BASE_NAME%.fastq}"
BASE_NAME="${BASE_NAME%.fq}"

SAMPLE_QC_DIR="$QC_OUT/${BASE_NAME}_nanoplot"
mkdir -p "$SAMPLE_QC_DIR"

echo "📊 正在使用 NanoPlot 分析長讀長品質與長度分布: $BASE_NAME"

NanoPlot --fastq "$FASTQ_IN" \
         --outdir "$SAMPLE_QC_DIR" \
         --prefix "${BASE_NAME}_" \
         --threads "$THREADS" \
         --no_static

STATS_FILE="$SAMPLE_QC_DIR/${BASE_NAME}_NanoStats.txt"

if [ -f "$STATS_FILE" ]; then
    echo " ✅ 已生成 NanoPlot 統計報告: $STATS_FILE"
    # 若存在 mean_qual 與 read_length_n50，順便摘要顯示
    MEAN_Q=$(awk -F':' '/mean_qual/ {gsub(/^[ \t]+/, "", $2); print $2; exit}' "$STATS_FILE")
    N50_LEN=$(awk -F':' '/read_length_n50/ {gsub(/^[ \t]+/, "", $2); print $2; exit}' "$STATS_FILE")
    TOTAL_READS=$(awk -F':' '/number_of_reads/ {gsub(/^[ \t]+/, "", $2); print $2; exit}' "$STATS_FILE")
    [ -n "$TOTAL_READS" ] && echo "    - 總 Reads 數: $TOTAL_READS | N50: ${N50_LEN:-N/A} bp | 平均 Q 值: ${MEAN_Q:-N/A}"
else
    echo " ⚠️ 警告：未找到預期的 NanoStats.txt 報告，請檢查 $SAMPLE_QC_DIR"
fi