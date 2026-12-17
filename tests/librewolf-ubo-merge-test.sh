#!/usr/bin/env bash
# Prueba el merge aditivo de uBlock sobre storage.js con perfiles falsos.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
script="$repo/home/pkgconf/librewolf-ubo-merge.py"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

export HOME="$tmp/home"
profile_dir="$HOME/.librewolf/default/browser-extension-data/uBlock0@raymondhill.net"
mkdir -p "$profile_dir"

declared='{"default":{"advancedUserEnabled":true,"selectedFilterLists":["user-filters","ublock-filters"],"dynamicFilteringString":"* ads.example * block\n","hostnameSwitchesString":"no-large-media: * true\n","newKey":"set"}}'

cat > "$profile_dir/storage.js" <<'JSON'
{"advancedUserEnabled":false,"selectedFilterLists":["user-filters","custom"],"dynamicFilteringString":"* custom.example * block\n","hostnameSwitchesString":"no-scripting: * true\n","extra":"keep"}
JSON

python3 "$script" "$declared"
python3 - "$profile_dir/storage.js" <<'PY'
import json
import sys

data = json.load(open(sys.argv[1]))
assert data["advancedUserEnabled"] is True
assert data["extra"] == "keep"
assert data["newKey"] == "set"
assert data["selectedFilterLists"] == ["user-filters", "custom", "ublock-filters"], data
assert data["dynamicFilteringString"].splitlines() == [
    "* ads.example * block",
    "* custom.example * block",
], data
assert data["dynamicFilteringString"].endswith("\n")
assert data["hostnameSwitchesString"].splitlines() == [
    "no-large-media: * true",
    "no-scripting: * true",
], data
PY

# Archivo ilegible: avisa, no lo toca y termina bien.
printf 'not json\n' > "$profile_dir/storage.js"
out=$(python3 "$script" "$declared" 2>&1)
[ "$(cat "$profile_dir/storage.js")" = "not json" ]
grep -Fq 'archivo ilegible' <<< "$out"

# Perfil sin storage.js: lo crea con los ajustes declarados.
rm -f "$profile_dir/storage.js"
python3 "$script" "$declared"
python3 - "$profile_dir/storage.js" "$declared" <<'PY'
import json
import sys

data = json.load(open(sys.argv[1]))
expected = json.loads(sys.argv[2])["default"]
assert data == expected, (data, expected)
PY

echo "librewolf ubo merge test OK"
