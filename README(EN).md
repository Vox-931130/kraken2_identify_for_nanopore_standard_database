# 🧬 Nanopore Viral Detection Automated Workflow (ONT Viral Detection Pipeline)

This repository provides an automated bioinformatics pipeline specifically designed for **Oxford Nanopore Technologies (ONT) long-read sequencing data** to perform viral detection and taxonomic classification. By integrating long-read quality assessment, sequence filtering/trimming, and rapid taxonomic classification tools, this workflow enables researchers to generate comprehensive quality reports and Kraken2 taxonomic profiles directly from raw FASTQ files with a single command.

## 📋 Table of Contents

* [Pipeline Architecture](#-pipeline-architecture)
* [Project Directory Structure](#-project-directory-structure)
* [Prerequisites & Dependencies](#-prerequisites--dependencies)
* [Configuration (`config.sh`)](#-configuration-configsh)
* [Quick Start & Usage](#-quick-start--usage)
* [Output Description](#-output-description)
* [Module Scripts Overview](#-module-scripts-overview)

## 🔄 Pipeline Architecture

When executed, the pipeline sequentially processes all samples placed in `01_Data_FASTQ/` through the following automated steps:

```mermaid
graph TD
    A[01_Data_FASTQ Raw Long-read FASTQ] --> B(check_env.sh Environment & DB Check)
    B --> C(qc_analysis.sh Raw Data NanoPlot QC)
    C --> D(clean_data.sh chopper Quality & Length Filtering)
    D --> E(qc_analysis.sh Clean Data NanoPlot QC)
    E --> F(kraken2.sh Kraken2 Viral/Standard DB Classification)
    F --> G[Taxonomic Reports, QC Metrics & Execution Logs]
```

1. **Environment & Input Validation (`check_env.sh`)**: Verifies that required CLI tools, Kraken2 database indexes, numeric parameters, and input FASTQ files are properly configured.
2. **Raw Data Quality Control (`qc_analysis.sh`)**: Uses `NanoPlot` to evaluate raw read counts, N50 read length, and mean quality scores (Q-score).
3. **Long-Read Filtering & Trimming (`clean_data.sh`)**: Uses `chopper` to filter reads based on quality thresholds, minimum/maximum read lengths, and fixed head/tail cropping.
4. **Post-Filtering Quality Control (`qc_analysis.sh`)**: Re-runs `NanoPlot` on cleaned reads to verify improvements in read quality and length distribution.
5. **Taxonomic Classification (`kraken2.sh`)**: Classifies cleaned long reads against a Kraken2 database and outputs a complete taxonomic report (`.txt`).

## 📁 Project Directory Structure

Upon running the main script, the pipeline automatically creates and maintains the following standardized directory layout (all scripts are stored under `06_Code/`):

```text
Project_Root/
├── 01_Data_FASTQ/                  # [Input] Raw Nanopore sequencing files (.fastq / .fq / .gz)
├── 02_QC/
│   ├── 02-1_raw/                   # [Output] NanoPlot QC reports for raw reads
│   └── 02-2_clean/                 # [Output] NanoPlot QC reports & chopper stats for cleaned reads
├── 03_Clean_FASTQ/                 # [Output] Filtered long-read FASTQ files (*_cleaned.fastq)
├── 04_Kraken2_result/              # [Output] Complete Kraken2 taxonomic reports (*_report.txt)
├── 05_Report/
│   ├── 05-1_All_sample_location/   # [Record] Sample input/output path inventory (sample_inventory.txt)
│   ├── 05-2_Version_History/       # [Record] Tool versions & parameter snapshot (pipeline_version.txt)
│   └── 05-3_Logs/                  # [Record] Full terminal execution logs (pipeline_nanopore_*.log)
└── 06_Code/                        # [Scripts] Core automated pipeline scripts
    ├── main.sh                     # Main controller script
    ├── config.sh                   # Global parameters and database path configuration
    ├── check_env.sh                # Environment, tool, and input validation script
    ├── qc_analysis.sh              # NanoPlot long-read QC module
    ├── clean_data.sh               # chopper sequence filtering and trimming module
    └── kraken2.sh                  # Kraken2 taxonomic classification module
```

## 🛠 Prerequisites & Dependencies

### 1. Required Command-Line Tools

Ensure the following bioinformatics tools are installed (recommended via Conda / Mamba) and available in your system `PATH`:

* **chopper**: For quality and length filtering of Nanopore long reads.
* **NanoPlot**: For long-read sequencing quality statistics and interactive HTML visualization.
* **kraken2**: For rapid metagenomic and viral taxonomic classification.

### 2. Kraken2 Database

* A pre-built or downloaded Kraken2 database (e.g., `k2_standard` or a viral-specific database) must be available locally, containing valid `.k2d` index files (`taxo.k2d`, `hash.k2d`, `opts.k2d`).

## ⚙️ Configuration (`config.sh`)

Before running the workflow, edit `06_Code/config.sh` to match your hardware resources and experimental requirements:

| Parameter | Default Value | Description |
| :--- | :--- | :--- |
| `THREADS` | `4` | Number of CPU threads allocated to `chopper`, `NanoPlot`, and `Kraken2`. |
| `MIN_QUAL` | `12` | Minimum mean Q-score threshold (recommended `10`–`15` for ONT R10.4.1 SUP). |
| `MIN_LEN` | `200` | Minimum read length (bp) to exclude short fragments/free adapters (`200`–`500` common for viral studies). |
| `MAX_LEN` | `0` | Maximum read length limit (bp); set to `0` for no upper limit. |
| `HEAD_CROP` | `0` | Number of bases (bp) to trim from the 5' end (set to `0` if already trimmed by Dorado/MinKNOW). |
| `TAIL_CROP` | `0` | Number of bases (bp) to trim from the 3' end. |
| `DB_VIRAL` | `/mnt/c/.../k2_standard_08` | **Required**. Absolute path to the Kraken2 database directory. |

## 🚀 Quick Start & Usage

### Step 1: Place Raw Sequencing Data

Copy or move your Nanopore FASTQ files into the `01_Data_FASTQ/` directory (supports `.fastq`, `.fastq.gz`, `.fq`, and `.fq.gz`):

```bash
cp /path/to/your_samples/*.fastq.gz 01_Data_FASTQ/
```

### Step 2: Validate Environment & Configuration (Optional)

After updating `DB_VIRAL` and filtering thresholds in `06_Code/config.sh`, run the environment check script to verify all dependencies:

```bash
bash 06_Code/check_env.sh
```

### Step 3: Run the Automated Pipeline

Execute `main.sh` to automatically run QC, filtering, classification, and report generation for all samples:

```bash
bash 06_Code/main.sh
```

## 📊 Output Description

Once the pipeline finishes, results can be found in their respective directories:

* **Taxonomic Classification Reports (`04_Kraken2_result/<sample_name>_report.txt`)**: Standard Kraken2 hierarchical report detailing the percentage of fragments covered, number of fragments covered by the clade, directly assigned reads, taxonomic rank code, NCBI TaxID, and scientific name.
* **Quality Control Metrics & Plots (`02_QC/02-1_raw/` & `02_QC/02-2_clean/`)**:
  * `<sample_name>_NanoStats.txt`: Summary statistics including total reads, total bases, read length N50, and mean/median Q-scores.
  * `<sample_name>_NanoPlot-report.html`: Interactive HTML quality control report.
  * `<sample_name>_chopper_summary.txt`: Records filtering parameters along with retained read and base counts post-filtering.
* **Reproducibility & Audit Logs (`05_Report/`)**:
  * `sample_inventory.txt`: Master table mapping raw input file paths to their corresponding Kraken2 output reports.
  * `pipeline_version.txt`: Snapshot of tool versions, parameters, and database paths used during the run.
  * `pipeline_nanopore_YYYYMMDD_HHMMSS.log`: Complete stdout/stderr execution log for troubleshooting and auditing.

## 🧩 Module Scripts Overview

| Script | Role | Standalone Execution Syntax |
| :--- | :--- | :--- |
| `main.sh` | Master workflow controller for batch sample processing | `bash 06_Code/main.sh` |
| `config.sh` | Centralized configuration for threads, thresholds, and DB paths | Sourced internally by other scripts |
| `check_env.sh` | Validates dependencies, DB indexes, parameters, and input files | `bash 06_Code/check_env.sh` |
| `qc_analysis.sh` | Runs `NanoPlot` to generate long-read stats and HTML reports | `bash 06_Code/qc_analysis.sh <input.fq> <out_dir>` |
| `clean_data.sh` | Runs `chopper` for quality/length filtering and logs retention stats | `bash 06_Code/clean_data.sh <raw.fq> <out_dir> [stats.txt]` |
| `kraken2.sh` | Runs `kraken2` for taxonomic classification and report generation | `bash 06_Code/kraken2.sh <clean.fq> <db_path> <report.txt>` |
