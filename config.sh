#!/bin/bash
# ==========================================
# Workflow 全域參數與路徑設定檔 (config.sh)
# 適用平台：Oxford Nanopore Technologies (ONT) 長讀長定序
# ==========================================

# 1. 硬體運算資源設定
THREADS=4                        # 執行緒數量 (chopper / NanoPlot / Kraken2 共用)

# 2. Nanopore 長讀長品管與過濾門檻 (供 chopper / filtlong 使用)
MIN_QUAL=12                      # 最低平均品質分數 (R10.4.1 SUP 建議設 10~15，過高會濾掉大量有效長讀長)
MIN_LEN=200                      # 最低讀長門檻 (bp，排除過短碎片與游離接頭；病毒研究常用 200~500)
MAX_LEN=0                        # 最大讀長上限 (bp，設為 0 代表不限制上限)

# 3. 頭尾低品質/殘留接頭修剪設定 (若 Dorado/MinKNOW 已完成 trim 可設為 0)
HEAD_CROP=0                      # 切除序列前端固定鹼基數 (bp)
TAIL_CROP=0                      # 切除序列後端固定鹼基數 (bp)

# 4. 資料庫路徑設定
# ⚠️ 請確保此路徑下包含 Kraken2 的 .k2d 索引檔案
DB_VIRAL="/mnt/c/Bioinformation_Apps/Kraken2/k2_standard_08"