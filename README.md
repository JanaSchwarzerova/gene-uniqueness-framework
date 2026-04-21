# 🧬 Gene Comparison Pipelines (Prokka, BLAST, CD-HIT, MMSeqs2)

This repository contains a set of modular Bash pipelines for gene annotation and sequence comparison.
The workflows are designed for HPC environments (PBS scheduler) and rely on Conda/Mamba environments.

---

## 📦 Overview

The repository provides four independent scripts:

| Script      | Description                                      |
| ----------- | ------------------------------------------------ |
| `prokka.sh` | Genome annotation using Prokka                   |
| `BLASTp.sh` | Sequence similarity search using BLAST           |
| `cd-hit.sh` | Clustering and redundancy reduction using CD-HIT |
| `mmseq.sh`  | Fast sequence search using MMSeqs2               |

Each script can be run independently or combined into a full pipeline.

---

## ⚙️ Requirements

* Linux / HPC environment with PBS scheduler
* Conda or Mamba
* Installed tools:

  * Prokka
  * BLAST+
  * CD-HIT
  * MMSeqs2

Make sure your environment is initialized:

```bash
conda activate /path/to/your/env
```

---

## 📁 Directory Structure

Expected project layout:

```
project/
├── input/              # input FASTA files
├── db/                 # database FASTA files
├── annot_db/           # annotation output (generated)
├── results/            # results (generated)
├── prokka.sh
├── BLASTp.sh
├── cd-hit.sh
├── mmseq.sh
```

---

## 🚀 Usage

### 1. Annotation (Prokka)

```bash
qsub prokka.sh
```

* Annotates input and database FASTA files
* Produces `.ffn` files used in downstream analysis

---

### 2. BLAST Search

```bash
qsub BLASTp.sh
```

* Creates BLAST database
* Runs selected BLAST mode (blastn, blastp, etc.)
* Outputs:

  * `result.tsv`
  * `unique_blast.fasta`

---

### 3. CD-HIT Clustering

```bash
qsub cd-hit.sh
```

* Clusters sequences based on identity threshold
* Extracts unique (non-redundant) genes

---

### 4. MMSeqs2 Search

```bash
qsub mmseq.sh
```

* High-performance alternative to BLAST
* Outputs:

  * `result_mmseqs.m8`
  * `unique_mm.fasta`

---

## 🔁 Pipeline Logic

Typical workflow:

1. **Prokka** → annotate genomes
2. Generate:

   * `query_genes.fasta`
   * `db_genes.fasta`
3. Run one or more comparison methods:

   * BLAST
   * CD-HIT
   * MMSeqs2
4. Extract **unique genes** from each method

---

## 📊 Output

Each method produces:

* Tabular results (`.tsv` / `.m8`)
* List of matched gene IDs
* FASTA file with **unique genes**

---

## 🧪 Notes

* Scripts use:

  ```bash
  set -euo pipefail
  ```

  for safer execution

* All paths are relative to the working directory

* Designed for reproducibility and modular usage

---

## ⚠️ Important

* Ensure correct environment paths in scripts:

  ```bash
  conda activate /storage/.../nacebivet_env
  ```

* Check available modules on your HPC system (e.g. BLAST version)

---

## 🧠 Future Improvements

* Integration into Snakemake / Nextflow
* Parallel execution optimization
* Benchmarking between BLAST / CD-HIT / MMSeqs2
* Logging and reporting

---

## 📄 License

MIT License (or specify your preferred license)

---
