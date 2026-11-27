#!/usr/bin/env bash
# Time, peak memory and storage of convert's text readers and writers, per
# implementation (convert-cpp, convert-rust): ingesting FASTA, paired FASTQ,
# GFF3 and GTF into zstd morloc stream files, and writing pairs and gene
# models back out as text. Inputs come from the bioprojects synth and trimmer
# programs (BIOPROJECTS, default /work/tests/bioprojects), so they match
# earlier runs exactly.
#
#   GENOME_SIZE   genome size in bases (default 100000000)
#   COVERAGE      read coverage (default 3; 3 of 100 Mb is 1M pairs)
#   IMPLS         implementations (default "cpp rust")
#
# Columns: impl, step, input_mib, seconds, peak_rss_mib, peak_disk_mib,
# written_mib (see bioprojects/tools/measure.py).
set -euo pipefail
cd "$(dirname "$0")"
P=${BIOPROJECTS:-/work/tests/bioprojects}
W=work
RES=results.tsv
HIST=history.tsv
MEASURE="python3 $P/tools/measure.py"
export MEASURE_DIRS="$PWD/$W/out"
mkdir -p "$W/out"
SIZE=${GENOME_SIZE:-100000000}
COV=${COVERAGE:-3}
for x in "$P/synth/synth" "$P/trimmer/trimmer"; do
  [ -x "$x" ] || { echo "bench: $x not built; run make in its directory" >&2; exit 1; }
done
for impl in ${IMPLS:-cpp rust}; do
  [ -x "./convert-bench-$impl" ] || morloc make -o "convert-bench-$impl" "$impl.loc"
done
$P/synth/synth genome -n 20 -s "$SIZE" --seed 3 --fasta="$W/g.fa" --no-stdout
$P/synth/synth -f packet -z 3 -o "$W/g.mlc" genome -n 20 -s "$SIZE" --seed 3
$P/synth/synth genes -n 20 -s "$SIZE" --seed 3 --gff3="$W/g.gff3" --no-stdout
$P/synth/synth genes -n 20 -s "$SIZE" --seed 3 --gtf="$W/g.gtf" --no-stdout
$P/trimmer/trimmer simulate "$W/g.mlc" -c "$COV" --r1="$W/r1.fq" --r2="$W/r2.fq" --no-stdout
mib() { python3 -c "import os,sys; print('%.1f' % (sum(os.path.getsize(p) for p in sys.argv[1:]) / 2**20))" "$@"; }
row() { local IFS=$'\t'; echo "$*" >> "$RES"; }
printf 'impl\tstep\tinput_mib\tseconds\tpeak_rss_mib\tpeak_disk_mib\twritten_mib\n' > "$RES"
for impl in ${IMPLS:-cpp rust}; do
  b="./convert-bench-$impl"
  rm -rf "$W/out"/*
  row "$impl" ingest-fasta "$(mib "$W/g.fa")" "$($MEASURE $b ingestFasta --compression-level 3 "$W/g.fa" "$W/out/g.mlc")"
  row "$impl" ingest-fastq-pairs "$(mib "$W/r1.fq" "$W/r2.fq")" "$($MEASURE $b ingestFastqPairs --compression-level 3 "$W/r1.fq" "$W/r2.fq" "$W/out/r.mlc")"
  row "$impl" ingest-gff3 "$(mib "$W/g.gff3")" "$($MEASURE $b ingestGff3Entries --compression-level 3 "$W/g.gff3" "$W/out/m.mlc")"
  row "$impl" ingest-gtf "$(mib "$W/g.gtf")" "$($MEASURE $b ingestGtf --compression-level 3 "$W/g.gtf" "$W/out/l.mlc")"
  row "$impl" write-fastq-pairs "$(mib "$W/out/r.mlc")" "$($MEASURE $b writePairs "$W/out/r.mlc" "$W/out/o1.fq" "$W/out/o2.fq")"
  cmp "$W/r1.fq" "$W/out/o1.fq"
  row "$impl" write-gff3 "$(mib "$W/out/m.mlc")" "$($MEASURE $b writeModels "$W/out/m.mlc" "$W/out/m.gff3")"
done
commit=$(git -C /work/morloc-workspace/compiler/morloc rev-parse --short HEAD 2>/dev/null || echo NA)
[ -f "$HIST" ] || printf 'date\tcompiler\tlabel\t%s\n' "$(head -n 1 "$RES")" > "$HIST"
tail -n +2 "$RES" | while IFS= read -r line; do
  printf '%s\t%s\t%s\t%s\n' "$(date +%F)" "$commit" "${BENCH_LABEL:-run}" "$line" >> "$HIST"
done
rm -rf "$W"
cat "$RES"
