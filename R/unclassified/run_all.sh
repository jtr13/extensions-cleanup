#!/bin/bash
# R/unclassified/run_all.sh [BATCH_SIZE] [PKG_LIST] [RESULTS_SUBDIR]
# Classifies the unclassified packages in batches (R1-2). Run from anywhere; works from the repo root.
# Resumable: a batch whose $WORK/<RESULTS_SUBDIR>/batch_NN.csv exists is skipped, so rerun after an interruption.
# Downloads go to $WORK/work/bNN and are deleted after each batch. WORK defaults to unclassified-work/ (gitignored).
# Pass a package list (one per line) and a results subdir to re-run a subset, e.g. the re-check of categories 3/4.
# Needs: sh R/unclassified/sample_unclassified.R run first (writes generated-data/unclassified_all.csv); curl; R.
cd "$(dirname "$0")/../.."; S=R/unclassified
B=${1:-500}; LIST=${2:-}; WORK=${WORK:-unclassified-work}; R=$WORK/${3:-results}; mkdir -p $R $WORK/work
if [ -n "$LIST" ]; then cp $LIST $WORK/pkgs_$(basename $R).txt; else tail -n +2 generated-data/unclassified_all.csv | cut -d, -f1 | tr -d '"' > $WORK/pkgs_$(basename $R).txt; fi
P=$WORK/pkgs_$(basename $R).txt
N=$(( ($(wc -l < $P) + B - 1) / B ))
for i in $(seq 1 $N); do
  id=$(printf "%02d" $i); res=$R/batch_$id.csv
  [ -s "$res" ] && { echo "batch $id/$N already done"; continue; }
  w=$WORK/work/b$id; rm -rf $w; mkdir -p $w
  sed -n "$(( (i-1)*B + 1 )),$(( i*B ))p" $P > $w/pkgs.txt
  # 1. code only (DESCRIPTION, NAMESPACE, MD5, README, R/, demo/, inst/*.R) -> criteria 1 and 2
  sh $S/fetch.sh $w/pkgs.txt $w/pk code >/dev/null 2>&1
  Rscript $S/classify.R $w/pkgs.txt $w/pk $w/raw1.csv 2>/dev/null || { echo "batch $id FAILED classify(code)"; exit 1; }
  # 2. help pages and vignettes only for packages meeting neither 1 nor 2 (they only separate 3 from 4)
  Rscript -e 'd<-read.csv(commandArgs(TRUE)[1]); writeLines(d$package[which(!d$c1 & !d$c2 & d$on_mirror)], commandArgs(TRUE)[2])' $w/raw1.csv $w/docs_pkgs.txt
  sh $S/fetch.sh $w/docs_pkgs.txt $w/pk docs >/dev/null 2>&1
  Rscript $S/classify.R $w/docs_pkgs.txt $w/pk $w/raw2.csv 2>/dev/null || { echo "batch $id FAILED classify(docs)"; exit 1; }
  Rscript -e 'a<-read.csv(commandArgs(TRUE)[1]); b<-read.csv(commandArgs(TRUE)[2]); a[match(b$package,a$package),]<-b; write.csv(a,commandArgs(TRUE)[3],row.names=FALSE)' $w/raw1.csv $w/raw2.csv $w/raw.csv
  Rscript $S/final.R $w/raw.csv $w/final.csv 1 || { echo "batch $id FAILED final"; exit 1; }
  cat $w/pk.failed.code.txt $w/pk.failed.docs.txt 2>/dev/null > $R/failed_files_$id.txt
  mv $w/final.csv $res; rm -rf $w
  echo "batch $id/$N done: $(Rscript -e 'd<-read.csv(commandArgs(TRUE)[1]); cat(nrow(d),"pkgs; cats", paste(names(table(d$category,useNA="ifany")),table(d$category,useNA="ifany"),sep="=",collapse=" "))' $res); $(wc -l < $R/failed_files_$id.txt) failed files"
done
echo "ALL DONE"
