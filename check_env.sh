#!/bin/bash
# ==========================================
# check_env.sh: 檢查 Nanopore 病毒分析環境、工具與輸入資料
# ==========================================

source "$(dirname "$0")/config.sh"

echo "=========================================="
echo " 🔍 開始檢查 Nanopore 病毒分析管線環境與輸入資料..."
echo "=========================================="

ERROR_COUNT=0

# 1. 檢查核心命令列工具 (Nanopore 長讀長 QC / 過濾 / 物種辨識)
TOOLS=("chopper" "NanoPlot" "kraken2")

for tool in "${TOOLS[@]}"; do
    if command -v "$tool" &> /dev/null; then
        echo " ✅ [OK] 找到工具: $tool ($(which "$tool"))"
    else
        echo " ❌ [錯誤] 找不到工具: $tool，請確認是否已安裝並加入 PATH。"
        ((ERROR_COUNT++))
    fi
done

# 2. 檢查 Kraken2 病毒資料庫路徑是否存在且含有索引檔
echo -e "\n------------------------------------------"
echo " 📂 檢查 Kraken2 病毒專用資料庫..."

if [ -d "$DB_VIRAL" ] && [ -f "$DB_VIRAL/taxo.k2d" ]; then
    echo " ✅ [OK] 病毒專用庫路徑與索引正確: $DB_VIRAL"
else
    echo " ❌ [錯誤] 找不到資料庫或缺少 taxo.k2d 檔案，請檢查路徑: $DB_VIRAL"
    ((ERROR_COUNT++))
fi

# 3. 檢查關鍵數值參數合理性
echo -e "\n------------------------------------------"
echo " ⚙️ 檢查 Nanopore 過濾參數設定..."

if [[ "$THREADS" =~ ^[1-9][0-9]*$ ]] && [[ "$MIN_QUAL" =~ ^[0-9]+(\.[0-9]+)?$ ]] && [[ "$MIN_LEN" =~ ^[0-9]+$ ]]; then
    echo " ✅ [OK] 參數設定有效: THREADS=${THREADS}, MIN_QUAL=${MIN_QUAL}, MIN_LEN=${MIN_LEN} bp"
else
    echo " ❌ [錯誤] config.sh 數值參數異常，請檢查 THREADS、MIN_QUAL、MIN_LEN。"
    ((ERROR_COUNT++))
fi

# 4. 檢查 01_Data_FASTQ 原始資料夾
echo -e "\n------------------------------------------"
echo " 🧬 檢查 01_Data_FASTQ 原始 Nanopore 輸入資料..."

DATA_DIR="$(dirname "$0")/../01_Data_FASTQ"

if [ ! -d "$DATA_DIR" ]; then
    echo " ❌ [錯誤] 找不到 01_Data_FASTQ 資料夾！"
    ((ERROR_COUNT++))
else
    FILE_COUNT=0
    shopt -s nullglob
    for fq in "$DATA_DIR"/*.fastq "$DATA_DIR"/*.fastq.gz "$DATA_DIR"/*.fq "$DATA_DIR"/*.fq.gz; do
        [ -f "$fq" ] || continue
        ((FILE_COUNT++))
    done
    shopt -u nullglob

    if [ "$FILE_COUNT" -gt 0 ]; then
        echo " ✅ [OK] 於 01_Data_FASTQ 中找到 $FILE_COUNT 個 Nanopore FASTQ 檔案。"
    else
        echo " ❌ [錯誤] 01_Data_FASTQ 資料夾中沒有找到任何 .fastq / .fq（含 .gz）檔案！"
        ((ERROR_COUNT++))
    fi
fi

echo "=========================================="
if [ "$ERROR_COUNT" -eq 0 ]; then
    echo " 🎉 環境與輸入資料檢查通過！所有項目皆已就緒。"
    echo "=========================================="
    exit 0
else
    echo " ❌ 檢測到 $ERROR_COUNT 個錯誤，請先修復上述問題再執行主程式。"
    echo "=========================================="
    exit 1
fi