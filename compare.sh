#!/bin/bash
# Compare JS bundle size for abort() and panic().
set -euo pipefail
export LC_ALL=C

minified_dir=$(mktemp -d)
trap 'rm -rf -- "$minified_dir"' EXIT

moon version
moon build --target js --release src/with_abort
moon build --target js --release src/with_panic

ABORT_JS=_build/js/release/build/with_abort/with_abort.js
PANIC_JS=_build/js/release/build/with_panic/with_panic.js
ABORT_BUNDLE="$minified_dir/abort_min.js"
PANIC_BUNDLE="$minified_dir/panic_min.js"

printf '\n=== Raw JS output ===\n'
printf '  abort: %d bytes\n' "$(wc -c < "$ABORT_JS")"
printf '  panic: %d bytes\n' "$(wc -c < "$PANIC_JS")"

npx --yes esbuild@0.28.2 "$ABORT_JS" --bundle --minify --outfile="$ABORT_BUNDLE"
npx --yes esbuild@0.28.2 "$PANIC_JS" --bundle --minify --outfile="$PANIC_BUNDLE"

ABORT_MIN=$(wc -c < "$ABORT_BUNDLE")
PANIC_MIN=$(wc -c < "$PANIC_BUNDLE")
ABORT_GZ=$(gzip -c "$ABORT_BUNDLE" | wc -c)
PANIC_GZ=$(gzip -c "$PANIC_BUNDLE" | wc -c)

printf '\n=== Minified (esbuild --bundle --minify) ===\n'
printf '  abort: %d bytes\n  panic: %d bytes\n' "$ABORT_MIN" "$PANIC_MIN"
printf '  diff:  %+d bytes (%+d%%)\n' "$((ABORT_MIN - PANIC_MIN))" "$(((ABORT_MIN - PANIC_MIN) * 100 / PANIC_MIN))"

printf '\n=== Gzipped ===\n'
printf '  abort: %d bytes\n  panic: %d bytes\n' "$ABORT_GZ" "$PANIC_GZ"
printf '  diff:  %+d bytes\n' "$((ABORT_GZ - PANIC_GZ))"

printf '\n=== Function names found only in the abort bundle ===\n'
comm -13 \
  <(awk '/function [a-zA-Z_$]/ {print $2}' "$PANIC_JS" | cut -d '(' -f 1 | sort -u) \
  <(awk '/function [a-zA-Z_$]/ {print $2}' "$ABORT_JS" | cut -d '(' -f 1 | sort -u)
