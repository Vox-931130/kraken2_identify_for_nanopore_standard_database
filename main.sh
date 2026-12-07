#!/bin/bash
# ==========================================
# 主控腳本 main.sh：Nanopore 病毒檢測自動化 Workflow
# ==========================================

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")"/.. && pwd)"
cd "$BASE_DIR"

source "06_Code/config.sh"

# 1. 建立所需目錄結構
mkdir -p 01_Data_FASTQ \
         02_QC/02-1_raw \
         02_QC/02-2_clean \
         03_Clean_FASTQ \
         04_Kraken2_result \
         05_Report/05-1_All_sample_location \
         05_Report/05-2_Version_History \
         05_Report/05-3_Logs \
         06_Code

# 2. 啟動完整過程日誌記錄
LOG_FILE="05_Report/05-3_Logs/pipeline_nanopore_$(date +%Y%m%d_%H%M%S).log"
exec > >(tee -a "$LOG_FILE") 2>&1

echo "=========================================="
echo " 🔍 開始檢查 Nanopore 病毒分析管線環境..."
echo "=========================================="

bash 06_Code/check_env.sh
if [ $? -ne 0 ]; then
    echo "❌ 終止執行：環境與資料庫檢查未通過。"
    exit 1
fi

DB_PATH="$DB_VIRAL"

# 3. 記錄版本與參數資訊
CHOPPER_VER=$(chopper --version 2>&1 | head -n 1 || echo "unknown")
NANOPLOT_VER=$(NanoPlot --version 2>&1 | head -n 1 || echo "unknown")
KRAKEN2_VER=$(kraken2 --version 2>&1 | head -n 1 || echo "unknown")

VERSION_TXT="05_Report/05-2_Version_History/pipeline_version.txt"
cat << EOF > "$VERSION_TXT"
==================================================
 🧬 Nanopore 病毒檢測自動化 Workflow - 版本紀錄
==================================================
- 建立日期: $(date)
- 定序平台: Oxford Nanopore Technologies (Long-read)
- 核心工具版本:
  * chopper:  $CHOPPER_VER
  * NanoPlot: $NANOPLOT_VER
  * Kraken2:  $KRAKEN2_VER
- 過濾參數: MIN_QUAL=$MIN_QUAL | MIN_LEN=${MIN_LEN}bp | MAX_LEN=${MAX_LEN}bp | HEAD_CROP=${HEAD_CROP}bp | TAIL_CROP=${TAIL_CROP}bp
- 資料庫路徑: $DB_VIRAL
- 執行緒設定: $THREADS 核心
EOF
echo "✅ 已成功生成版本紀錄檔: $VERSION_TXT"

# 4. 初始化樣本路徑清單
INVENTORY_TXT="05_Report/05-1_All_sample_location/sample_inventory.txt"
cat << EOF > "$INVENTORY_TXT"
====================================================================================================================
 🧬 Nanopore 標準資料庫檢測管線 - 樣本路徑清單紀錄表 ($(date))
====================================================================================================================
EOF
printf "%-28s | %-12s | %-42s | %-42s\n" "Sample_Name" "Type" "Raw_Input" "Kraken2_Report" >> "$INVENTORY_TXT"
echo "--------------------------------------------------------------------------------------------------------------------" >> "$INVENTORY_TXT"

echo "=========================================="
echo " 🚀 開始批次處理 Nanopore 樣本..."
echo "=========================================="

SAMPLE_COUNT=0
shopt -s nullglob
for fq in 01_Data_FASTQ/*.fastq 01_Data_FASTQ/*.fastq.gz 01_Data_FASTQ/*.fq 01_Data_FASTQ/*.fq.gz; do
    [ -f "$fq" ] || continue
    ((SAMPLE_COUNT++))

    FILENAME=$(basename "$fq")
    SAMPLE_NAME="${FILENAME%.fastq.gz}"
    SAMPLE_NAME="${SAMPLE_NAME%.fq.gz}"
    SAMPLE_NAME="${SAMPLE_NAME%.fastq}"
    SAMPLE_NAME="${SAMPLE_NAME%.fq}"

    CLEAN_FQ="03_Clean_FASTQ/${SAMPLE_NAME}_cleaned.fastq"
    CLEAN_STATS="02_QC/02-2_clean/${SAMPLE_NAME}_chopper_summary.txt"
    REPORT_PATH="04_Kraken2_result/${SAMPLE_NAME}_report.txt"

    echo "----------------------------------------------------------"
    echo " 🧬 正在處理樣本: $SAMPLE_NAME [類型: Nanopore Long-read]"
    echo "----------------------------------------------------------"

    # (1) 原始資料長讀長 QC
    bash 06_Code/qc_analysis.sh "$fq" "02_QC/02-1_raw"

    # (2) 長讀長品質/長度過濾與修剪
    bash 06_Code/clean_data.sh "$fq" "03_Clean_FASTQ" "$CLEAN_STATS"

    # (3) 清洗後資料長讀長 QC
    bash 06_Code/qc_analysis.sh "$CLEAN_FQ" "02_QC/02-2_clean"

    # (4) Kraken2 標準資料庫分類
    bash 06_Code/kraken2.sh "$CLEAN_FQ" "$DB_VIRAL" "$REPORT_PATH"

    # (5) 寫入樣本清單
    printf "%-28s | %-12s | %-42s | %-42s\n" "$SAMPLE_NAME" "Nanopore" "$fq" "$REPORT_PATH" >> "$INVENTORY_TXT"

    echo "✅ 樣本 $SAMPLE_NAME 標準資料庫分類管線執行完畢。"
    echo ""
done
shopt -u nullglob

echo "=========================================="
echo " 🎉 共處理 $SAMPLE_COUNT 個 Nanopore 樣本，分析全數完畢！"
echo " 📁 執行日誌: $LOG_FILE"
echo " 📁 樣本清單: $INVENTORY_TXT"
echo " 📁 版本紀錄: $VERSION_TXT"
echo "=========================================="