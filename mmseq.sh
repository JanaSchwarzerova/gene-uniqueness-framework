#!/usr/bin/env bash
#PBS -N mmseqs_pipeline
#PBS -l select=1:ncpus=4:mem=16gb
#PBS -l walltime=2:00:00
#PBS -j oe

set -euo pipefail

# ===============================================================
# MMSeqs2 pipeline (via Conda/Mamba environment)
# ===============================================================

# === 0. Activate environment ===
conda activate /storage/brno2/home/rychlik/nacebivet_env

# === 1. Working directories ===
BASE_DIR="$(pwd)"
RESULTS_DIR="$BASE_DIR/results"
TMP_DIR="$BASE_DIR/mmseqs_tmp"

mkdir -p "$RESULTS_DIR" "$TMP_DIR"

QUERY="$BASE_DIR/query_genes.fasta"
DB_FASTA="$BASE_DIR/db_genes.fasta"

# === 2. Input validation ===
rm -f resultDB*

[[ ! -s "$QUERY" ]] && { echo "âŒ Missing or empty file: $QUERY"; exit 1; }
[[ ! -s "$DB_FASTA" ]] && { echo "âŒ Missing or empty file: $DB_FASTA"; exit 1; }

# === 3. Run MMSeqs2 pipeline ===
echo "í ½íº€ Running MMSeqs2 pipeline..."
START_MM=$(date +%s)

mmseqs createdb "$QUERY" queryDB
mmseqs createdb "$DB_FASTA" dbDB

mmseqs search \
    queryDB dbDB resultDB "$TMP_DIR" \
    --search-type 3 \
    --min-seq-id 0.99 \
    -c 0.9 \
    --cov-mode 1 \
    --threads 4

mmseqs convertalis \
    queryDB dbDB resultDB \
    "$RESULTS_DIR/result_mmseqs.m8"

# === 4. Extract unique genes ===
echo "í ¾í·¬ Extracting unique genes..."

grep "^>" "$QUERY" | sed 's/^>//' | awk '{print $1}' > "$RESULTS_DIR/all_query_ids.txt"

cut -f1 "$RESULTS_DIR/result_mmseqs.m8" | sort -u \
    > "$RESULTS_DIR/matched_query_ids.txt"

grep -Fvxf "$RESULTS_DIR/matched_query_ids.txt" \
    "$RESULTS_DIR/all_query_ids.txt" \
    > "$RESULTS_DIR/unique_genes_mm.txt"

awk '
  /^>/ {if (seq) print seq; print; seq=""; next}
  {seq=seq $0}
  END {print seq}
' "$QUERY" \
  | grep -A1 -Ff "$RESULTS_DIR/unique_genes_mm.txt" | grep -v "^--$" \
  > "$RESULTS_DIR/unique_mm.fasta"

# === 5. Statistics ===
END_MM=$(date +%s)
TIME_MM=$((END_MM - START_MM))
COUNT_MM=$(grep -c "^>" "$RESULTS_DIR/unique_mm.fasta" || echo 0)

echo "âœ… MMSeqs2 pipeline completed ($TIME_MM s, $COUNT_MM unique genes)"