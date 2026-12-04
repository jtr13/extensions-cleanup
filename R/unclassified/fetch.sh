#!/bin/sh
# R/unclassified/fetch.sh — called by run_all.sh.
# fetch.sh PKGLIST OUTDIR MODE — download from the CRAN GitHub mirror (raw.githubusercontent.com/cran/<pkg>/master).
# MODE: code = DESCRIPTION, NAMESPACE, MD5, README.md, R/, demo/, inst/*.R (not inst/doc)
#       docs = man/*.Rd, inst/doc/*.R|Rmd|qmd, vignettes/*.Rmd|qmd|Rnw   (needs MD5 already fetched)
#       all  = both
L=$1; O=$2; M=${3:-all}; mkdir -p "$O"
if [ "$M" != docs ]; then
cat "$L" | xargs -P 32 -I{} sh -c 'mkdir -p '"$O"'/{}; for f in DESCRIPTION NAMESPACE MD5 README.md; do curl -sf -m 30 -o '"$O"'/{}/$f https://raw.githubusercontent.com/cran/{}/master/$f; done'
# retry the files every CRAN package has (DESCRIPTION, NAMESPACE, MD5); a transient miss here would hide all R code
for i in 1 2 3; do
  miss=$(for p in $(cat "$L"); do for f in DESCRIPTION NAMESPACE MD5; do [ -e "$O/$p/$f" ] || echo "$p $f"; done; done)
  [ -z "$miss" ] && break
  sleep 5; echo "$miss" | xargs -P 8 -n 2 sh -c 'curl -sf -m 60 -o "'"$O"'/$0/$1" "https://raw.githubusercontent.com/cran/$0/master/$(printf %s "$1" | sed s/%/%25/g)"'
done
fi
case $M in
  code) RE=' \*(R/[^ ]*|demo/[^ ]*\.[Rr]|inst/[^ ]*\.R)$' ;;
  docs) RE=' \*(man/[^ ]*\.Rd|inst/doc/[^ ]*\.(R|Rmd|qmd)|vignettes/[^ ]*\.(Rmd|qmd|Rnw))$' ;;
  *)    RE=' \*(R/[^ ]*|man/[^ ]*\.Rd|inst/doc/[^ ]*\.(R|Rmd|qmd)|vignettes/[^ ]*\.(Rmd|qmd|Rnw)|demo/[^ ]*\.[Rr]|inst/[^ ]*\.R)$' ;;
esac
for p in $(cat "$L"); do grep -oE "$RE" "$O/$p/MD5" 2>/dev/null | sed "s|^ \*|$p |"; done > "$O.files.$M.txt"
[ "$M" = code ] && { grep -v ' inst/doc/' "$O.files.$M.txt" > "$O.tmp" ; mv "$O.tmp" "$O.files.$M.txt"; }
cat "$O.files.$M.txt" | xargs -P 32 -n 2 sh -c 'mkdir -p "'"$O"'/$0/$(dirname "$1")"; curl -sf -m 30 -o "'"$O"'/$0/$1" "https://raw.githubusercontent.com/cran/$0/master/$(printf %s "$1" | sed s/%/%25/g)"'
# retry files that failed (timeouts / rate limits), up to 3 more passes; leftovers go to $O.failed.$M.txt
for i in 1 2 3; do
  while read p f; do [ -e "$O/$p/$f" ] || echo "$p $f"; done < "$O.files.$M.txt" > "$O.failed.$M.txt"
  [ -s "$O.failed.$M.txt" ] || break
  sleep 5; cat "$O.failed.$M.txt" | xargs -P 8 -n 2 sh -c 'curl -sf -m 60 -o "'"$O"'/$0/$1" "https://raw.githubusercontent.com/cran/$0/master/$(printf %s "$1" | sed s/%/%25/g)"'
done
