#!/usr/bin/env bash
# Runs every playtest suite in parallel. Usage: LUNE=path/to/lune tests/run.sh [deferred] [suite...]
cd "$(dirname "$0")/.."
LUNE=${LUNE:-lune}; mode=""; [ "$1" = deferred ] && { mode=deferred; shift; }
out=$(mktemp -d); suites=${*:-soak captures reveals1 reveals2 outage weapons biomes skip multi persist core menus locked server touch gamepad}
printf '%s\n' $suites | xargs -P "$(nproc)" -I{} sh -c "timeout 300 '$LUNE' run tests/playtest.luau {} $mode > $out/{}.log 2>&1; echo \$? > $out/{}.code"
bad=0
for s in $suites; do
	c=$(cat "$out/$s.code"); [ "$c" = 0 ] || bad=1
	echo "== $s (exit $c): $(grep -E 'passed,' "$out/$s.log" || echo 'did not finish')"
	[ -n "$VERBOSE" ] && cat "$out/$s.log" || grep -vE '^  ok |^$|passed,|^remote calls|^[A-Z ,:-]+$' "$out/$s.log" | cut -c1-900
done
rm -rf "$out"; exit $bad
