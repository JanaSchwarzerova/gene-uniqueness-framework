#!/usr/bin/env bash
#PBS -N cdhit_pipeline
#PBS -l select=1:ncpus=4:mem=16gb
#PBS -l walltime=2:00:00
#PBS -j oe

set -euo pipefail

# ===============================================================
# CD-HIT-EST-2D pipeline (via Conda/Mamba environment)
# ===============================================================

# === 0. Activate environment ===
# Note: conda/mamba init must be done on the login node beforehand
conda activate /storage/brno2/home/rychlik/nacebivet_env

# === 1. Working directories ===
BASE_DIR="$(pwd)"
INPUT_DIR="$BASE_DIR/annot_db/input"
DB_DIR="$BASE_DIR/annot_db/db"
RESULTS_DIR="$BASE_DIR/results"
mkdir -p "$RESULTS_DIR"

QUERY="$BASE_DIR/query_genes.fasta"
DB_FASTA="$BASE_DIR/db_genes.fasta"

# === 2. Input validation ===
[[ ! -f "$QUERY" ]] && { echo "âŒ Missing file: $QUERY"; exit 1; }
[[ ! -f "$DB_FASTA" ]] && { echo "âŒ Missing file: $DB_FASTA"; exit 1; }

# === 3. Run CD-HIT-EST-2D ===
echo "í ½íº€ Running CD-HIT-EST-2D..."
START_CD=$(date +%s)

cd-hit-est-2d \
  -i "$QUERY" \
  -i2 "$DB_FASTA" \
  -o "$RESULTS_DIR/clustered_genes" \
  -c 0.99 \
  -n 8 \
  -T 4 \
  -M 0 \
  -r 1 \
  -G 0 \
  -g 1 \
  -aS 0.9 \
  -d 0

# === 4. Output validation ===
CLSTR_FILE="$RESULTS_DIR/clustered_genes.clstr"
[[ ! -f "$CLSTR_FILE" ]] && { echo "âŒ CD-HIT did not produce $CLSTR_FILE"; exit 1; }

# === 5. Extract unique genes ===
echo "í ¾í·¬ Extracting unique genes..."

grep -B1 "^>Cluster" "$CLSTR_FILE" | grep "^0" \
  | sed -n 's/.*>\(.*\)\.\.\..*/\1/p' > "$RESULTS_DIR/unique_genes_cd.txt"

awk '
  /^>/ {if (seq) print seq; print; seq=""; next}
  {seq=seq $0}
  END {print seq}
' "$QUERY" \
  | grep -A1 -Ff "$RESULTS_DIR/unique_genes_cd.txt" | grep -v "^--$" \
  > "$RESULTS_DIR/unique_cd.fasta"

# === 6. Statistics ===
END_CD=$(date +%s)
TIME_CD=$((END_CD - START_CD))
COUNT_CD=$(grep -c "^>" "$RESULTS_DIR/unique_cd.fasta" || echo 0)

echo "âœ… CD-HIT pipeline completed ($TIME_CD s, $COUNT_CD unique genes)"