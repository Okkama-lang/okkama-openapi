#!/usr/bin/env bash
# Builds a clean Blade project that depends on a copy of this repository (as
# pkg/openapi) with the notes example as its program, prints the example's
# document with `blade run -- --openapi` and compares it with
# examples/notes.openapi.json, then runs the suites (WebTestClient, no
# sockets). Needs `okkama` and `blade` (0.7.5) on PATH.
#
# OKKAMA_OPENAPI_CHECK_ONLY=1 stops after `blade sync` and type-checks and
# lints every program against the installed package.
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
work="${OKKAMA_OPENAPI_TEST_DIR:-$here/.test}/blade"
rm -rf "$work"
mkdir -p "$work/openapi" "$work/app/src" "$work/app/tests"
(cd "$here" && git ls-files -co --exclude-standard | grep -v '^\.test/' | rsync -a --files-from=- ./ "$work/openapi/")
cd "$work/app"
cat > blade.toml <<TOML
[module]
name = "suite"
version = "1.0.0"

[build]
entry = "src/main.ok"
output = "target/notes.spb"

[dependencies]
openapi = { path = "../openapi", version = "0.1.0" }
TOML
cp "$here/examples/notes.ok" src/main.ok
cp "$here/examples/notes_api.ok" src/notes_api.ok
cp "$here"/tests/*.ok tests/
blade sync
if [[ "${OKKAMA_OPENAPI_CHECK_ONLY:-}" == 1 ]]; then
    for f in src/main.ok src/notes_api.ok tests/*.ok; do
        echo "== okkama check + lint $f"
        okkama check "$f"
        okkama lint "$f"
    done
    exit 0
fi
blade build
blade run -- --openapi > "$work/notes.openapi.json"
diff -u "$here/examples/notes.openapi.json" "$work/notes.openapi.json"
status=0
for f in tests/*.ok; do
    echo "== $(basename "$f" .ok)"
    okkama run -t "$f" || status=1
done
exit $status
