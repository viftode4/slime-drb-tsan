#!/bin/bash
# compile+run each DRB micro-benchmark under clang TSan(+Archer); emit label,observed
set -u
D=dataracebench/micro-benchmarks
ARCH=$(find /usr -name 'libarcher*.so*' 2>/dev/null | head -1)
echo "archer=$ARCH" >&2
[ -n "$ARCH" ] && export OMP_TOOL_LIBRARIES=$ARCH
export OMP_NUM_THREADS=4 TSAN_OPTIONS="exitcode=66 report_signal_unsafe=0"
echo "file,label,compile,races_of_5,rc" > out.csv
for f in $D/DRB*.c; do
  b=$(basename $f .c); lab=no; [[ $b == *-yes ]] && lab=yes
  inc="-I$D -Idataracebench/utils"
  if ! clang -g -O0 -fopenmp -fsanitize=thread $inc $f -o /tmp/$b -lm 2>/tmp/$b.cerr; then echo "$b,$lab,fail,,"; continue; fi
  n=0
  for i in 1 2 3 4 5; do timeout 60 /tmp/$b >/dev/null 2>/tmp/$b.err; rc=$?; grep -q "WARNING: ThreadSanitizer: data race" /tmp/$b.err && n=$((n+1)); done
  echo "$b,$lab,ok,$n,$rc"
done >> out.csv
