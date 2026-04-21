#!/usr/bin/env bash

set -euo pipefail

# === Activate environment ===
mamba activate /storage/brno2/home/rychlik/nacebivet_env

# === Paths ===
BASE_DIR="$(pwd)"
INPUT_DIR="$BASE_DIR/input"
DB_DIR="$BASE_DIR/db"
ANNOT_DIR="$BASE_DIR/annot_db"
RESULTS_DIR="$BASE_DIR/results"

# === Functions ===
run_prokka() {
    local SRC_DIR="$1"
    local DEST_DIR="$2"

    mkdir -p "$DEST_DIR"

    for FILE in "$SRC_DIR"/*.fasta; do
        [[ ! -f "$FILE" ]] && continue

        local BASE
        BASE=$(basename "$FILE" .fasta)

        prokka "$FILE" \
            --outdir "$DEST_DIR/$BASE" \
            --prefix "$BASE" \
            --centre X \
            --compliant
    done
}

merge_ffn() {
    local SRC_DIR="$1"
    local OUTPUT_FILE="$2"

    > "$OUTPUT_FILE"

    for DIR in "$SRC_DIR"/*; do
        local FFN_FILE="$DIR/$(basename "$DIR").ffn"
        [[ -f "$FFN_FILE" ]] && cat "$FFN_FILE" >> "$OUTPUT_FILE"
    done
}

# === Annotation prompt ===
read -rp "Are the input files already annotated (y/n)? " ANNOTATED

if [[ "$ANNOTATED" != "y" ]]; then
    echo "Ì†ΩÌ¥¨ Running Prokka annotation..."

    run_prokka "$INPUT_DIR" "$ANNOT_DIR/input"
    run_prokka "$DB_DIR" "$ANNOT_DIR/db"

    echo "‚úÖ Annotation completed."
fi

# === Redirect to annotated directories ===
INPUT_DIR="$ANNOT_DIR/input"
DB_DIR="$ANNOT_DIR/db"

# === Merge FASTA sequences ===
echo "Ì†æÌ∑© Merging FASTA sequences..."

merge_ffn "$INPUT_DIR" "query_genes.fasta"
merge_ffn "$DB_DIR" "db_genes.fasta"

# === Output validation ===
[[ ! -s "query_genes.fasta" ]] && { echo "‚ùå query_genes.fasta is empty!"; exit 1; }
[[ ! -s "db_genes.fasta" ]] && { echo "‚ùå db_genes.fasta is empty!"; exit 1; }

# === Deactivate environment ===
mamba deactivate