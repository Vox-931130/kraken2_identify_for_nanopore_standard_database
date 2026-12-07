# 🧬 Nanopore 病毒檢測自動化分析管線 (ONT Viral Detection Workflow)

本專案是一套專為 **Oxford Nanopore Technologies (ONT) 長讀長定序資料**設計的自動化病毒檢測與物種分類生物資訊管線（Pipeline）。透過整合長讀長品質評估、序列過濾修剪與快速物種分類工具，協助研究人員從原始 FASTQ 檔案一鍵產出完整的品質報告與 Kraken2 物種分類結果。

---

## 📋 目錄

- [分析流程架構](#-分析流程架構)
- [專案目錄結構](#-專案目錄結構)
- [環境需求與前置準備](#-環境需求與前置準備)
- [參數設定說明 (`config.sh`)](#-參數設定說明-configsh)
- [快速開始與執行方式](#-快速開始與執行方式)
- [輸出結果說明](#-輸出結果說明)
- [模組腳本總覽](#-模組腳本總覽)

---

## 🔄 分析流程架構

管線執行時會依序針對 `01_Data_FASTQ/` 中的所有樣本執行以下自動化步驟：

```mermaid
graph TD
    A[01_Data_FASTQ 原始長讀長 FASTQ] --> B(check_env.sh 環境與資料庫檢查)
    B --> C(qc_analysis.sh 原始資料 NanoPlot QC)
    C --> D(clean_data.sh chopper 品質與長度過濾)
    D --> E(qc_analysis.sh 清洗後資料 NanoPlot QC)
    E --> F(kraken2.sh Kraken2 病毒/標準資料庫分類)
    F --> G[產出物種分類報告、QC 報表與執行紀錄]
```

1. **環境與資料完整性檢查 (`check_env.sh`)**：確認所需軟體、Kraken2 資料庫索引、數值參數及輸入檔案皆已就緒。
2. **原始資料品質評估 (`qc_analysis.sh`)**：使用 `NanoPlot` 統計原始長讀長的 Reads 數量、N50 長度與平均品質分數（Q-score）。
3. **長讀長過濾與修剪 (`clean_data.sh`)**：使用 `chopper` 依據設定的品質門檻、最小/最大讀長與頭尾裁切長度進行序列清洗。
4. **清洗後品質複檢 (`qc_analysis.sh`)**：再次執行 `NanoPlot` 驗證過濾後的序列品質分布。
5. **物種分類鑑定 (`kraken2.sh`)**：透過 `Kraken2` 比對資料庫並輸出完整分類報告（`.txt`）。

---

## 📁 專案目錄結構

執行主程式後，系統會自動建立並維護以下標準化資料夾結構（所有腳本預設放置於 `06_Code/` 目錄下）：

```text
Project_Root/
├── 01_Data_FASTQ/                  # [輸入] 放置原始 Nanopore 定序檔 (.fastq / .fq / .gz)
├── 02_QC/
│   ├── 02-1_raw/                   # [輸出] 原始資料 NanoPlot 品管報告
│   └── 02-2_clean/                 # [輸出] 清洗後 NanoPlot 品管報告與 chopper 統計摘要
├── 03_Clean_FASTQ/                 # [輸出] 經 chopper 過濾後的乾淨長讀長檔案 (*_cleaned.fastq)
├── 04_Kraken2_result/              # [輸出] Kraken2 完整物種分類報告 (*_report.txt)
├── 05_Report/
│   ├── 05-1_All_sample_location/   # [紀錄] 樣本輸入與輸出路徑對照清單 (sample_inventory.txt)
│   ├── 05-2_Version_History/       # [紀錄] 執行當下的工具版本與參數紀錄 (pipeline_version.txt)
│   └── 05-3_Logs/                  # [紀錄] 完整終端機執行日誌 (pipeline_nanopore_*.log)
└── 06_Code/                        # [程式] 核心自動化管線腳本
    ├── main.sh                     # 主控執行腳本
    ├── config.sh                   # 全域參數與資料庫路徑設定檔
    ├── check_env.sh                # 環境、工具與輸入資料檢查腳本
    ├── qc_analysis.sh              # NanoPlot 長讀長 QC 模組
    ├── clean_data.sh               # chopper 序列過濾與修剪模組
    └── kraken2.sh                  # Kraken2 物種辨識模組
```

---

## 🛠 環境需求與前置準備

### 1. 必備命令列工具
請確保以下生物資訊工具已安裝（建議透過 Conda / Mamba 管理）並已加入系統 `PATH` 環境變數中：
* **chopper**：用於 Nanopore 長讀長品質與長度過濾。
* **NanoPlot**：用於長讀長定序品質統計與視覺化報表生成。
* **kraken2**：用於快速宏基因體與病毒物種序列分類。

### 2. Kraken2 資料庫
* 需預先下載或建置 Kraken2 資料庫（如 `k2_standard` 或病毒專用庫），並確保目錄內包含完整的 `.k2d` 索引檔（例如 `taxo.k2d`、`hash.k2d`、`opts.k2d`）。

---

## ⚙️ 參數設定說明 (`config.sh`)

在執行管線前，請依據您的硬體規格與實驗需求編輯 `06_Code/config.sh`：

| 參數名稱 | 預設值 | 說明 |
| :--- | :--- | :--- |
| `THREADS` | `4` | 分配給 `chopper`、`NanoPlot` 與 `Kraken2` 的 CPU 執行緒數量。 |
| `MIN_QUAL` | `12` | 最低平均品質分數門檻（ONT R10.4.1 SUP 建議設 `10`–`15`）。 |
| `MIN_LEN` | `200` | 最低保留讀長（bp），用於排除過短碎片與游離接頭（病毒研究常用 `200`–`500`）。 |
| `MAX_LEN` | `0` | 最大保留讀長上限（bp），設為 `0` 代表不限制上限。 |
| `HEAD_CROP` | `0` | 切除序列前端固定鹼基數（bp）；若已於 Dorado/MinKNOW 完成 trim 可設為 `0`。 |
| `TAIL_CROP` | `0` | 切除序列後端固定鹼基數（bp）。 |
| `DB_VIRAL` | `/mnt/c/.../k2_standard_08` | **必填**，Kraken2 資料庫所在資料夾的絕對路徑。 |

---

## 🚀 快速開始與執行方式

### 步驟 1：放入原始定序資料
將待分析的 Nanopore 定序檔案放入 `01_Data_FASTQ/` 資料夾中（支援 `.fastq`、`.fastq.gz`、`.fq`、`.fq.gz` 格式）：
```bash
cp /path/to/your_samples/*.fastq.gz 01_Data_FASTQ/
```

### 步驟 2：確認設定檔與執行環境檢查（選用）
修改 `06_Code/config.sh` 中的 `DB_VIRAL` 路徑與過濾參數後，可先單獨執行環境檢查腳本確認無誤：
```bash
bash 06_Code/check_env.sh
```

### 步驟 3：啟動自動化分析主程式
執行 `main.sh` 即可自動完成所有樣本的 QC、清洗、分類與報表彙整：
```bash
bash 06_Code/main.sh
```

---

## 📊 輸出結果說明

分析完成後，可至對應資料夾檢視結果：

* **物種分類報告 (`04_Kraken2_result/<樣本名稱>_report.txt`)**：標準 Kraken2 階層式分類報告，包含各分類階層的序列佔比、累計 Reads 數、直接指派 Reads 數、分類層級代碼（Rank code）、NCBI TaxID 與學名。
* **品管統計與圖表 (`02_QC/02-1_raw/` 與 `02_QC/02-2_clean/`)**：
  * `<樣本名稱>_NanoStats.txt`：包含總 Reads 數、總鹼基數、Read Length N50、平均/中位數品質分數等詳細數據。
  * `<樣本名稱>_NanoPlot-report.html`：互動式網頁品質分析報告。
  * `<樣本名稱>_chopper_summary.txt`：記錄過濾參數與清洗後保留的 Reads 與鹼基總數。
* **溯源與紀錄檔案 (`05_Report/`)**：
  * `sample_inventory.txt`：所有分析樣本的原始輸入路徑與對應輸出報告路徑總表。
  * `pipeline_version.txt`：記錄分析當下的工具版本號與參數設定，確保實驗可重複性。
  * `pipeline_nanopore_YYYYMMDD_HHMMSS.log`：完整的標準輸出與錯誤日誌，便於除錯與追蹤。

---

## 🧩 模組腳本總覽

| 腳本名稱 | 功能定位 | 單獨呼叫語法範例 |
| :--- | :--- | :--- |
| `main.sh` | 主控管線，串接全流程並批次處理所有樣本 | `bash 06_Code/main.sh` |
| `config.sh` | 集中管理執行緒、過濾門檻與資料庫路徑變數 | 由其他腳本透過 `source` 載入 |
| `check_env.sh` | 檢查工具安裝、資料庫索引、參數格式與輸入檔案 | `bash 06_Code/check_env.sh` |
| `qc_analysis.sh` | 呼叫 `NanoPlot` 產出長讀長統計摘要與網頁報告 | `bash 06_Code/qc_analysis.sh <input.fq> <out_dir>` |
| `clean_data.sh` | 呼叫 `chopper` 執行品質與長度過濾並統計保留量 | `bash 06_Code/clean_data.sh <raw.fq> <out_dir> [stats.txt]` |
| `kraken2.sh` | 呼叫 `kraken2` 進行物種比對並產出分類報告 | `bash 06_Code/kraken2.sh <clean.fq> <db_path> <report.txt>` |
