#!/bin/bash
# make.sh [ADDON [from step]]: the inside maps from nothing to the finished files of the addon, in order (README.md says what it needs).
#   EMBER_WORK  a folder of your own for all that is fetched and made     PARTS  how many processes at once (4; each wants about 1 GB)
#   ADDON       the addon folder whose ground is put right and read, and where the maps go (the repository's own)
set -u; I=$(cd "$(dirname "$0")" && pwd); R=$(cd "$I/../../.." && pwd); : "${EMBER_WORK:?name a folder of your own, outside the repository}"
mkdir -p "$EMBER_WORK"; A=$(cd "${1:-$R/addon}" && pwd) || exit 1; W=$(cd "$EMBER_WORK" && pwd); export EMBER_WORK=$W GROUND_ADDON=$A OMP_NUM_THREADS=1; n=${PARTS:-4}; from=${2:-1}; t0=$(date +%s); mkdir -p "$W/log" "$W/r" "$W/recast"; cd "$I"
say() { echo "$(( $(date +%s)-t0 )) s: $*"; }
step() { k=$1; shift; [ $k -ge $from ] || return 0; say "step $k: $*"; "$@" || { say "step $k failed: see $W/log"; exit 1; }; }
par() { s=$1; b=$(basename $s .py); pids=(); for ((k=0;k<n;k++)); do python3 -W ignore $s $k $n > "$W/log/$b.$k" 2>&1 & pids+=($!); done; r=0; for q in ${pids[@]}; do wait $q || r=1; done; tail -qn1 "$W/log/$b".*; return $r; }
one() { b=$(basename $1 .py); python3 -W ignore "$@" > "$W/log/$b" 2>&1; r=$?; tail -n1 "$W/log/$b" | cut -c1-300; return $r; }
fresh() { for d; do rm -rf "$W/r/$d"; done; }
recast() { cp mesh.mjs "$W/recast/"; [ -d "$W/recast/node_modules/@recast-navigation/core" ] || npm install --prefix "$W/recast" --no-save recast-navigation@0.44.0; }
# the ground before our squares: what questdb/tools/build_ground.py makes. Squares are put right on that, never twice on the same file
before() { for p in 0:East 1:West; do d=$W/before/NakisEmber_Ground${p#*:}; [ -f "$d/Ground_${p%:*}.lua" ] || { mkdir -p "$d"; GROUND_WORK=$W/bake python3 -W ignore ../build_ground.py ${p%:*} --out "$d" > "$W/log/build_ground.${p%:*}" 2>&1 || return 1; }; done; }
ground() { for p in 0:East 1:West; do c=${p%:*}; GROUND_ADDON=$W/before KEEP=40 PIECES=1 one patch_ground.py squares_$c.json "$W/ground" $c && cp "$W/ground/Ground_$c.lua" "$A/NakisEmber_Ground${p#*:}/" || return 1; done; }
dump() { python3 -c 'import here; print(here.dump())'; }
step 1 one casc.py "$W"; step 1 one here.py; step 1 recast; step 1 one truth_db.py; step 1 one make_stops.py "$W" "$(dump)"
step 2 before; step 2 ground
step 3 one allwmo.py; step 3 one liftfacts.py; step 3 fresh kinds35; step 3 par kinds.py; step 3 one bend.py
step 4 one liftstops.py first; step 4 fresh places35; step 4 par places.py; step 4 one mesh.py
step 5 fresh solid35; step 5 par solid.py
step 6 fresh skin35; step 6 par skin.py; step 6 one doors4.py prep
step 7 fresh shut35 hop35; step 7 par shutsides.py; step 7 par hopsides.py; step 7 one bits.py
step 8 one roadkind.py; step 8 one liftstops.py; step 8 one marks.py
step 9 one floors/make.py; step 9 one spotsmake.py
step 10 one nextto.py "$W/r/next35.pkl"; step 10 fresh leaps35; step 10 par leaps.py; step 10 one leapsjoin.py
step 11 one pack.py "$A"; say "the maps lie in $A"
