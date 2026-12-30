#!/bin/sh
set -eu
for t in native wasm wasm-gc js; do
  echo "$t"
  moon test . --target "$t"
done
moon build cmd --target native --release
exe=_build/native/release/build/cmd/cmd.exe
for name in go sample errors fail broken; do
  "$exe" < "fixtures/$name.jsonl" | cmp - "fixtures/$name.expected.json"
  sed '$d' "fixtures/$name.jsonl" | "$exe" | grep -q '"status":"INCOMPLETE"'
done
for name in errors broken; do
  "$exe" --html < "fixtures/$name.jsonl" | cmp - "reports/$name.html"
done
head -n 6 fixtures/go.jsonl | "$exe" --html | cmp - reports/truncated.html
head -c 1048577 /dev/zero | "$exe" | grep -q '"error":"size"'
head -c 1048576 /dev/zero | "$exe" | grep -q '"badLine":1'
printf '\377' | "$exe" | grep -q '"error":"utf8"'
grep -q 'undefined: missingSymbol' reports/broken.html
grep -q 'close failed' reports/errors.html
grep -q '未关闭' reports/truncated.html
echo '5 JSON snapshots + truncations, 3 HTML reports, size and UTF-8 checks passed'
moon build bridge --target js --release
cmp _build/js/release/build/bridge/bridge.js dist/tracefold.mjs
node check-node.mjs --native --offline
