#!/bin/sh
set -eu
moon build bridge --target js --release
cp _build/js/release/build/bridge/bridge.js dist/tracefold.mjs
