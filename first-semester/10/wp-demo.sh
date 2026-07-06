#!/usr/bin/env bash
# Chapter 10 demo: static annotation checking with Frama-C/WP.
# Requires Docker. Runs all passing examples, then reproduces the two
# failure cases shown in the slides (missing loop invariant / missing assigns).
set -eu
cd "$(dirname "$0")"

IMG=framac/frama-c:32.1
run() { docker run --rm -v "$PWD":/work -w /work "$IMG" frama-c -wp "$@"; }

echo "=== swap: passes ==="
run example-wp-swap.c

echo
echo "=== thirdPower: passes ==="
run example-wp-thirdpower.c

echo
echo "=== search: passes ==="
run example-wp-search.c

echo
echo "=== frame (Point/Line): passes ==="
run example-wp-frame.c

echo
echo "=== thirdPower without 'loop invariant u == k*k*k': ensures times out ==="
sed '/loop invariant u == k \* k \* k;/d' example-wp-thirdpower.c > thirdpower-noinv.c
run thirdpower-noinv.c || true
rm -f thirdpower-noinv.c

echo
echo "=== frame without 'assigns ex;' on moveHorizontal: caller times out ==="
# drop only the first "assigns ex;" clause (the one in moveHorizontal's
# contract); anchor to whole line so the header comment doesn't match
sed '0,/^\s*assigns ex;\s*$/{/^\s*assigns ex;\s*$/d}' example-wp-frame.c > frame-noassigns.c
run frame-noassigns.c || true
rm -f frame-noassigns.c
