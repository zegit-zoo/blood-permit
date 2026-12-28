#!/bin/sh
# Tries each attack inside the shop example and fails if Blood's answer is not the expected one.
cd "$(dirname "$0")/.." || exit 1
target=examples/shop/attack.blood
trap 'rm -f "$target"' EXIT
bad=0
# A package with `ffi` in its manifest can write to raw memory, and so forge a grant.
if grep -l 'ffi' lib/package.blood examples/*/package.blood; then
  echo 'FAIL these manifests mention ffi, and none should'
  bad=1
fi
for a in attacks/*.txt; do
  want=$(sed -n '1s/^\/\/ expect: //p' "$a")
  cp "$a" "$target"
  if out=$(blood check </dev/null 2>&1); then got=compiles
  else got=$(printf '%s\n' "$out" | sed -n 's/.*rejected \([a-z_]*\):.*/\1/p' | head -n 1); fi
  if [ "$got" = "$want" ]; then verdict=ok; else verdict=FAIL; bad=1; fi
  printf '%-5s%-28s%s\n' "$verdict" "$(basename "$a" .txt)" "$got"
done
exit $bad
