#!/usr/bin/env bash
#PBS -N blast_pipeline
#PBS -l select=1:ncpus=8:mem=16gb
#PBS -l walltime=2:00:00
#PBS -j oe

set -euo pipefail

# ===============================================================
# BLAST pipeline (blastn / blastp / blastx / tblastn / tblastx)
# ===============================================================

# === 0. Load BLAST module ===
module purge
module load blast/2.10.0   # adjust to available version on your cluster

# === 1. Select BLAST mode ===
# OPTIONS: blastn | blastp | blastx | tblastn | tblastx
BLAST_MODE="blastn"  # set the command you want to run

# === 2. Working directories ===
BASE_DIR="$(pwd)"
RESULTS_DIR="$BASE_DIR/results"
BLAST_DIR="$RESULTS_DIR/blast"
mkdir -p "$BLAST_DIR"

QUERY="$BASE_DIR/query_genes.fasta"
DB_FASTA="$BASE_DIR/db_genes.fasta"

THREADS=8
EVALUE="1e-5"
MAX_HITS=10

# === 3. Input validation ===
[[ ! -s "$QUERY" ]] && { echo "âŒ Missing query FASTA file"; exit 1; }
[[ ! -s "$DB_FASTA" ]] && { echo "âŒ Missing database FASTA file"; exit 1; }

# === 4. Determine database type ===
case "$BLAST_MODE" in
  blastn|tblastx)
    DBTYPE="nucl"
    ;;
  blastp|blastx|tblastn)
    DBTYPE="prot"
    ;;
  *)
    echo "âŒ Unknown BLAST mode: $BLAST_MODE"
    exit 1
    ;;
esac

# === 5. Create BLAST database ===
echo "í ¾í·± Creating BLAST database ($DBTYPE)..."
makeblastdb \
  -input_type fasta \
  -in "$DB_FASTA" \
  -dbtype "$DBTYPE" \
  -title blast_db \
  -out "$BLAST_DIR/db"

# === 6. Run BLAST ===
echo "í ½íº€ Running $BLAST_MODE..."
START_BLAST=$(date +%s)

$BLAST_MODE \
  -task blastn \
  -db "$BLAST_DIR/db" \
  -query "$QUERY" \
  -out "$BLAST_DIR/result.tsv" \
  -outfmt "6 qseqid sseqid pident length qlen qstart qend evalue bitscore" \
  -max_target_seqs "$MAX_HITS" \
  -evalue "$EVALUE" \
  -num_threads "$THREADS" \
  -dust no

# === 7. Extract unique genes ===
echo "í ¾í·¬ Filtering unique genes..."

grep "^>" "$QUERY" | sed 's/^>//' | awk '{print $1}' > "$BLAST_DIR/all_query_ids.txt"
cut -f1 "$BLAST_DIR/result.tsv" | sort -u > "$BLAST_DIR/matched_query_ids.txt"

grep -Fvxf "$BLAST_DIR/matched_query_ids.txt" \
  "$BLAST_DIR/all_query_ids.txt" \
  > "$BLAST_DIR/unique_genes_blast.txt"

awk '
  /^>/ {if (seq) print seq; print; seq=""; next}
  {seq=seq $0}
  END {print seq}
' "$QUERY" \
  | grep -A1 -Ff "$BLAST_DIR/unique_genes_blast.txt" | grep -v "^--$" \
  > "$BLAST_DIR/unique_blast.fasta"

# === 8. Statistics ===
END_BLAST=$(date +%s)
TIME_BLAST=$((END_BLAST - START_BLAST))
COUNT_BLAST=$(grep -c "^>" "$BLAST_DIR/unique_blast.fasta" || echo 0)

echo "âœ… BLAST pipeline completed ($TIME_BLAST s, $COUNT_BLAST unique genes)"