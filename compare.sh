#!/bin/bash
# Compare JS bundle size: abort() vs panic()
set -e

echo "Moon version: $(moon version 2>&1 | head -1)"
echo ""

moon build --target js --release src/with_abort 2>/dev/null
moon build --target js --release src/with_panic 2>/dev/null

ABORT_JS=_build/js/release/build/with_abort/with_abort.js
PANIC_JS=_build/js/release/build/with_panic/with_panic.js

echo "=== Raw JS output ==="
echo "  abort: $(wc -c < $ABORT_JS | tr -d ' ') bytes ($(grep -c 'function ' $ABORT_JS) functions)"
echo "  panic: $(wc -c < $PANIC_JS | tr -d ' ') bytes ($(grep -c 'function ' $PANIC_JS) functions)"
echo ""

npx esbuild $ABORT_JS --bundle --minify --outfile=/tmp/abort_min.js 2>/dev/null
npx esbuild $PANIC_JS --bundle --minify --outfile=/tmp/panic_min.js 2>/dev/null

ABORT_MIN=$(wc -c < /tmp/abort_min.js | tr -d ' ')
PANIC_MIN=$(wc -c < /tmp/panic_min.js | tr -d ' ')
ABORT_GZ=$(gzip -c /tmp/abort_min.js | wc -c | tr -d ' ')
PANIC_GZ=$(gzip -c /tmp/panic_min.js | wc -c | tr -d ' ')

echo "=== Minified (esbuild --bundle --minify) ==="
echo "  abort: ${ABORT_MIN} bytes"
echo "  panic: ${PANIC_MIN} bytes"
echo "  diff:  +$(( ABORT_MIN - PANIC_MIN )) bytes ($(( (ABORT_MIN - PANIC_MIN) * 100 / PANIC_MIN ))x overhead)"
echo ""
echo "=== Gzipped ==="
echo "  abort: ${ABORT_GZ} bytes"
echo "  panic: ${PANIC_GZ} bytes"
echo "  diff:  +$(( ABORT_GZ - PANIC_GZ )) bytes"
echo ""

echo "=== Extra functions pulled in by abort() ==="
diff \
  <(grep -oE 'function [a-zA-Z_$][a-zA-Z0-9_$]*' $PANIC_JS | sort -u) \
  <(grep -oE 'function [a-zA-Z_$][a-zA-Z0-9_$]*' $ABORT_JS | sort -u) \
  | grep "^>" | sed 's/^> /  /' || true
