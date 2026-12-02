# convert

Readers and writers of FASTA, FASTQ, GFF3, GTF and BED for bio's types

## Installation

Install Morloc, build an environment if you do not have one, then enter a
shell in it and install this module and its Rust implementation:

```sh
curl -fsSL https://morloc.io/install.sh | sh
mim new      # build the environment
mim shell    # enter the environment
morloc install morloc-bio/convert
morloc install morloc-bio/convert-rust
```

Details on Morloc and its installation are in the
[documentation](https://morloc-project.github.io/docs/).

## Examples

Import convert with an implementation (`convert-rust` or `convert-cpp`) and build a tool from it:

```sh
cat > tools.loc << 'EOF'
module tools (names, toFasta, genes, splice)

import root
import bio/bio
import bio/convert
import bio/convert-rust

--' Names of the sequences in a FASTA file
names :: Str -> <IO> [Str]
names = fastaNames

--' Convert FASTQ to FASTA
toFasta :: Str -> Str -> <IO> ()
toFasta fq fa = writeFasta fa (mapSource (map readBases) (readFastq fq))

--' Gene IDs, names and transcripts of a GTF
genes :: Str -> <IO> [?GeneInfo]
genes gtf = do
  roots <- collectSource (readGtf gtf)
  map gffGeneInfo roots

--' Write the spliced transcripts of an annotation as FASTA
splice :: Str -> Str -> Str -> <IO> [Str]
splice genome gtf out = do
  seqs <- fastaNames genome
  es <- collectSource (readGtfEntries gtf)
  let models = concat (zipWith entryTxModels (seqIndices seqs (map entrySeq es)) es)
  writeTranscriptFasta genome seqs models out
EOF
morloc make -o tools tools.loc

printf '>chr1 test genome\nACGTACGTACGGGGCCCCAATTTTAAAACC\n' > genome.fa
printf '@r1\nACGT\n+\nIIII\n@r2\nGGCC\n+\nIIII\n' > reads.fq
printf 'chr1\t.\texon\t%s\t%s\t.\t%s\t.\tgene_id "%s"; transcript_id "%s"; gene_name "%s";\n' \
  3 6 + g1 t1 Alpha  11 14 + g1 t1 Alpha  20 27 - g2 t2 Beta > genes.gtf
```

List the sequences of a FASTA file:

```sh
./tools names genome.fa
["chr1"]
```

Convert FASTQ to FASTA:

```sh
./tools toFasta reads.fq reads.fa && cat reads.fa
>r1
ACGT
>r2
GGCC
```

Read the genes of a GTF, one row per gene:

```sh
./tools genes genes.gtf
[{"id":"g1","name":"Alpha","biotype":"","txs":["t1"]},{"id":"g2","name":"Beta","biotype":"","txs":["t2"]}]
```

Splice transcripts out of a genome, reverse complementing the minus strand:

```sh
./tools splice genome.fa genes.gtf tx.fa && cat tx.fa
["t1","t2"]
>t1
GTACGGGG
>t2
TTTAAAAT
```
